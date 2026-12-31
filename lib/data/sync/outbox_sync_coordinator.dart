import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/cache_policies.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/result.dart';
import '../datasources/remote/firestore_remote_datasource.dart';
import '../local/app_database.dart';

/// Resultado da drenagem da fila offline (`outbox_operations`).
class OutboxDrainSummary {
  const OutboxDrainSummary({
    required this.processed,
    required this.synced,
    required this.scheduledRetry,
    required this.failedPermanent,
    required this.skippedOfflineOrDisabled,
  });

  final int processed;
  final int synced;
  final int scheduledRetry;
  final int failedPermanent;
  final bool skippedOfflineOrDisabled;
}

/// Politica explicita de logout quando existem operacoes pendentes (Q6).
enum LogoutPendingAction {
  syncNow,
  keepPendingForUid,
  discardPending,
}

/// Coordenador canonico da fila transacional `outbox_operations` (Drift -> Firestore).
///
/// Regras:
/// - Nunca depende de `hasPendingWrites` do SDK como unica fila.
/// - Exponential backoff + jitter com respeito a `Retry-After`.
/// - Erros permanentes viram `failed_permanent` (sem loop infinito).
/// - Respeita `offlineSyncEnabled` (Q8).
/// - So envia o que pertence a conta conectada; o resto espera o dono voltar.
class OutboxSyncCoordinator {
  OutboxSyncCoordinator({
    required this._db,
    required this._remote,
    required this._isOnline,
    required this._isOfflineSyncEnabled,
    this._resolveAccountId,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final RemoteSyncGateway _remote;
  final bool Function() _isOnline;
  final bool Function() _isOfflineSyncEnabled;

  /// Conta conectada no Firebase. Sem esta funcao, envia a fila inteira.
  final Future<String?> Function()? _resolveAccountId;
  final Uuid _uuid;

  bool _draining = false;

  Future<void> enqueueUpsert({
    required String accountId,
    required String aggregateType,
    required String aggregateId,
    required String collectionPath,
    required String documentId,
    required Map<String, dynamic> payload,
    String? customOperationId,
    int baseRevision = 0,
  }) async {
    final now = DateTime.now().toUtc();
    final envelope = jsonEncode({
      'collectionPath': collectionPath,
      'documentId': documentId,
      'payload': payload,
    });

    await _db.outboxDao.enqueue(
      OutboxOperationsTableCompanion.insert(
        id: customOperationId ?? _uuid.v4(),
        accountId: accountId,
        aggregateType: aggregateType,
        aggregateId: aggregateId,
        operationType: 'upsert',
        payloadJson: envelope,
        baseRevision: Value(baseRevision),
        nextRetryAtUtc: now,
        createdAtUtc: now,
      ),
    );
  }

  Future<void> enqueueDelete({
    required String accountId,
    required String aggregateType,
    required String aggregateId,
    required String collectionPath,
    required String documentId,
    String? customOperationId,
  }) async {
    final now = DateTime.now().toUtc();
    final envelope = jsonEncode({
      'collectionPath': collectionPath,
      'documentId': documentId,
    });

    await _db.outboxDao.enqueue(
      OutboxOperationsTableCompanion.insert(
        id: customOperationId ?? _uuid.v4(),
        accountId: accountId,
        aggregateType: aggregateType,
        aggregateId: aggregateId,
        operationType: 'delete',
        payloadJson: envelope,
        nextRetryAtUtc: now,
        createdAtUtc: now,
      ),
    );
  }

  /// Drena operacoes prontas da outbox respeitando conectividade e `offlineSyncEnabled`.
  Future<OutboxDrainSummary> drainPending({
    bool force = false,
    int limit = 25,
    DateTime? nowUtc,
  }) async {
    if (_draining) {
      return const OutboxDrainSummary(
        processed: 0,
        synced: 0,
        scheduledRetry: 0,
        failedPermanent: 0,
        skippedOfflineOrDisabled: true,
      );
    }

    if (!_isOnline() || (!force && !_isOfflineSyncEnabled())) {
      return const OutboxDrainSummary(
        processed: 0,
        synced: 0,
        scheduledRetry: 0,
        failedPermanent: 0,
        skippedOfflineOrDisabled: true,
      );
    }

    _draining = true;
    var processed = 0;
    var synced = 0;
    var scheduledRetry = 0;
    var failedPermanent = 0;
    final random = math.Random();
    final refNow = nowUtc ?? DateTime.now().toUtc();

    try {
      final resolveAccountId = _resolveAccountId;
      final accountId = await resolveAccountId?.call();
      if (resolveAccountId != null && accountId == null) {
        return const OutboxDrainSummary(
          processed: 0,
          synced: 0,
          scheduledRetry: 0,
          failedPermanent: 0,
          skippedOfflineOrDisabled: true,
        );
      }

      // Versoes antigas guardavam para sempre o que ja tinha sido enviado.
      await _db.outboxDao.deleteFinishedOperations();
      final ready = await _db.outboxDao.getReadyOperations(
        nowUtc: refNow,
        limit: limit,
        accountId: accountId,
      );

      for (final op in ready) {
        processed++;
        await _db.outboxDao.markStatus(
          id: op.id,
          status: 'sending',
          attemptCount: op.attemptCount + 1,
        );

        Map<String, dynamic> decoded;
        try {
          final parsed = jsonDecode(op.payloadJson);
          if (parsed is! Map<String, dynamic>) {
            throw const FormatException('Envelope inválido');
          }
          decoded = parsed;
        } catch (e) {
          await _db.outboxDao.markStatus(
            id: op.id,
            status: 'failed_permanent',
            lastError: 'Payload inválido na outbox.',
          );
          failedPermanent++;
          continue;
        }

        final collectionPath = (decoded['collectionPath'] ?? '').toString();
        final documentId = (decoded['documentId'] ?? '').toString();
        if (collectionPath.isEmpty || documentId.isEmpty) {
          await _db.outboxDao.markStatus(
            id: op.id,
            status: 'failed_permanent',
            lastError: 'Destino remoto ausente na outbox.',
          );
          failedPermanent++;
          continue;
        }

        final Result<void> result;
        if (op.operationType == 'delete') {
          result = await _remote.deleteDocument(
            collectionPath: collectionPath,
            documentId: documentId,
          );
        } else {
          final payload = decoded['payload'] is Map<String, dynamic>
              ? decoded['payload'] as Map<String, dynamic>
              : const <String, dynamic>{};
          result = await _remote.upsertDocument(
            collectionPath: collectionPath,
            documentId: documentId,
            payload: payload,
          );
        }

        if (result is Success<void>) {
          await _db.outboxDao.deleteOperation(op.id);
          await _markAggregateSynced(op);
          synced++;
          await _db.syncStateDao.recordSuccess(
            accountId: op.accountId,
            aggregateKey: op.aggregateType,
            atUtc: DateTime.now().toUtc(),
          );
        } else {
          final failure = (result as Failure<void>).error;
          final nextAttempt = op.attemptCount + 1;
          if (!failure.isTransient ||
              nextAttempt >= CachePolicies.outboxMaxAttempts) {
            await _db.outboxDao.markStatus(
              id: op.id,
              status: 'failed_permanent',
              lastError: failure.message,
            );
            failedPermanent++;
          } else {
            final delay = computeBackoffDelay(
              attempt: nextAttempt,
              retryAfterSeconds: failure.retryAfterSeconds,
              random: random,
            );
            await _db.outboxDao.markStatus(
              id: op.id,
              status: 'retry',
              nextRetryAtUtc: refNow.add(delay),
              lastError: failure.message,
            );
            scheduledRetry++;
          }
          await _db.syncStateDao.recordFailure(
            accountId: op.accountId,
            aggregateKey: op.aggregateType,
            atUtc: DateTime.now().toUtc(),
            error: failure.message,
          );
        }
      }
    } catch (e) {
      AppLogger.warn('OutboxSync', 'Falha durante drenagem da outbox', error: e);
    } finally {
      _draining = false;
    }

    return OutboxDrainSummary(
      processed: processed,
      synced: synced,
      scheduledRetry: scheduledRetry,
      failedPermanent: failedPermanent,
      skippedOfflineOrDisabled: false,
    );
  }

  Future<void> _markAggregateSynced(OutboxOperationsTableData op) async {
    switch (op.aggregateType) {
      case 'rain_report':
        await _db.rainReportsDao.markSynced(op.aggregateId);
      case 'location':
        final existing = await _db.locationsDao.getById(op.aggregateId);
        if (existing != null) {
          await _db.locationsDao.upsertLocation(
            existing.toCompanion(false).copyWith(syncStatus: const Value('synced')),
          );
        }
      case 'alert_action':
        final existing = await _db.alertsDao.getAction(op.accountId, op.aggregateId);
        if (existing != null) {
          await _db.alertsDao.upsertAction(
            existing.toCompanion(false).copyWith(syncStatus: const Value('synced')),
          );
        }
    }
  }

  static Duration computeBackoffDelay({
    required int attempt,
    int? retryAfterSeconds,
    math.Random? random,
  }) {
    if (retryAfterSeconds != null && retryAfterSeconds > 0) {
      return Duration(seconds: retryAfterSeconds.clamp(1, 300));
    }
    final expSeconds = (2 * (1 << (attempt.clamp(1, 7) - 1))).clamp(2, 180);
    final jitterMs = (random ?? math.Random()).nextInt(1500);
    return Duration(seconds: expSeconds, milliseconds: jitterMs);
  }

  Future<int> countPendingForAccount(String accountId) {
    return _db.outboxDao.getPendingCount(accountId: accountId);
  }

  Future<int> discardFinishedForAccount(String accountId) {
    return _db.outboxDao.deleteFinishedOperations(accountId: accountId);
  }

  Future<int> discardPendingForAccount(String accountId) {
    return _db.outboxDao.deleteAccountOperations(accountId);
  }
}
