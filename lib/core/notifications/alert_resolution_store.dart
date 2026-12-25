import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/app_database.dart';
import '../../data/local/daos/preferences_dao.dart';
import '../../data/local/database_providers.dart';
import '../../data/models/alert_models.dart';
import '../utils/app_logger.dart';

enum AlertUserStatus {
  read('read'),
  resolved('resolved'),
  deleted('deleted');

  const AlertUserStatus(this.storageKey);
  final String storageKey;

  static AlertUserStatus? tryParse(String? raw) {
    for (final v in AlertUserStatus.values) {
      if (v.storageKey == raw) return v;
    }
    return null;
  }
}

@immutable
class AlertResolutionRecord {
  const AlertResolutionRecord({
    required this.status,
    required this.revisionFingerprint,
    required this.updatedAtUtc,
  });

  final AlertUserStatus status;
  final String revisionFingerprint;
  final DateTime updatedAtUtc;

  Map<String, dynamic> toJson() => {
        'status': status.storageKey,
        'fp': revisionFingerprint,
        'at': updatedAtUtc.toIso8601String(),
      };

  static AlertResolutionRecord? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final status = AlertUserStatus.tryParse(raw['status']?.toString());
    final fp = raw['fp']?.toString() ?? '';
    final at = DateTime.tryParse(raw['at']?.toString() ?? '')?.toUtc();
    if (status == null || fp.isEmpty || at == null) return null;
    return AlertResolutionRecord(
      status: status,
      revisionFingerprint: fp,
      updatedAtUtc: at,
    );
  }
}

@immutable
class AlertEffectiveState {
  const AlertEffectiveState({
    required this.isRead,
    required this.isResolved,
    required this.isDeleted,
    required this.wasUpdatedByAgency,
  });

  final bool isRead;
  final bool isResolved;
  final bool isDeleted;
  final bool wasUpdatedByAgency;

  bool get isActive => !isResolved && !isDeleted;
  bool get isUnread => !isRead || wasUpdatedByAgency;
}

/// Persiste acoes do usuario sobre alertas oficiais (lido / resolvido / apagado)
/// junto do fingerprint de revisao do orgao emissor (INMET / Defesa Civil).
///
/// Regras:
/// - Alerta resolvido ou apagado continua oculto/resolvido ao fechar e reabrir o
///   app e NAO dispara notificacoes novamente enquanto a revisao nao mudar;
/// - Se o orgao emissor atualizar o alerta (nova vigencia, nivel/severidade ou
///   instrucoes), o fingerprint muda -> o alerta reabre automaticamente com selo
///   "Atualizado pelo órgão" e dispara uma nova notificacao unica.
class AlertResolutionStore {
  const AlertResolutionStore._();

  static const String scope = 'device';
  static const String storageKey = 'alert_resolution_state_v1';
  static const Duration _retentionTtl = Duration(days: 14);

  static String _norm(String raw) => raw
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), ' ');

  /// Fingerprint deterministico da revisao oficial de um `OfficialCivilDefenseAlert`.
  static String fingerprintForModel(OfficialCivilDefenseAlert alert) {
    final endKey = alert.endsAtUtc?.toUtc().toIso8601String() ?? _norm(alert.endsAt);
    final startKey =
        alert.startsAtUtc?.toUtc().toIso8601String() ?? _norm(alert.startsAt);
    final instr = alert.instructions.map(_norm).join('|');
    return '${alert.level}|${_norm(alert.severity)}|${_norm(alert.event)}|$startKey|$endKey|$instr';
  }

  /// Fingerprint deterministico a partir da linha salva no SQLite (`OfficialAlertsTableData`).
  static String fingerprintForRow(OfficialAlertsTableData row) {
    try {
      final decoded = jsonDecode(row.payloadJson);
      if (decoded is Map<String, dynamic>) {
        final model = OfficialCivilDefenseAlert.fromJson(decoded);
        return fingerprintForModel(model);
      }
    } catch (_) {
      // Fallback seguro usando colunas indexadas
    }
    final endKey = row.endsAtUtc?.toUtc().toIso8601String() ?? 'open';
    final startKey = row.startsAtUtc?.toUtc().toIso8601String() ?? 'start';
    return '${row.level}|${_norm(row.severity)}|${_norm(row.event)}|$startKey|$endKey|';
  }

  static AlertEffectiveState evaluate({
    required Map<String, AlertResolutionRecord> records,
    required String alertId,
    required String currentFingerprint,
  }) {
    final rec = records[alertId];
    if (rec == null) {
      return const AlertEffectiveState(
        isRead: false,
        isResolved: false,
        isDeleted: false,
        wasUpdatedByAgency: false,
      );
    }
    final revisedByAgency = rec.revisionFingerprint != currentFingerprint;
    if (revisedByAgency) {
      // Orgao emissor atualizou o alerta: reabre automaticamente com destaque!
      return const AlertEffectiveState(
        isRead: false,
        isResolved: false,
        isDeleted: false,
        wasUpdatedByAgency: true,
      );
    }
    return AlertEffectiveState(
      isRead: true,
      isResolved: rec.status == AlertUserStatus.resolved,
      isDeleted: rec.status == AlertUserStatus.deleted,
      wasUpdatedByAgency: false,
    );
  }

  static Future<Map<String, AlertResolutionRecord>> load(
    PreferencesDao? dao, {
    DateTime? nowUtc,
  }) async {
    if (dao == null) return const {};
    final now = (nowUtc ?? DateTime.now()).toUtc();
    try {
      final row = await dao.getEntry(scope, storageKey);
      if (row == null) return const {};
      final decoded = jsonDecode(row.valueJson);
      if (decoded is! Map) return const {};
      final map = <String, AlertResolutionRecord>{};
      for (final entry in decoded.entries) {
        final rec = AlertResolutionRecord.tryFromJson(entry.value);
        if (rec != null && now.difference(rec.updatedAtUtc) <= _retentionTtl) {
          map[entry.key.toString()] = rec;
        }
      }
      return map;
    } catch (error) {
      AppLogger.warn(
        'AlertResolution',
        'Falha ao ler acoes persistidas de alertas.',
        error: error,
      );
      return const {};
    }
  }

  static Future<void> save(
    PreferencesDao? dao,
    Map<String, AlertResolutionRecord> records, {
    DateTime? nowUtc,
  }) async {
    if (dao == null) return;
    final now = (nowUtc ?? DateTime.now()).toUtc();
    final pruned = <String, Map<String, dynamic>>{};
    for (final entry in records.entries) {
      if (now.difference(entry.value.updatedAtUtc) <= _retentionTtl) {
        pruned[entry.key] = entry.value.toJson();
      }
    }
    try {
      await dao.upsertEntry(
        scope: scope,
        key: storageKey,
        valueJson: jsonEncode(pruned),
      );
    } catch (error) {
      AppLogger.warn(
        'AlertResolution',
        'Falha ao salvar acoes persistidas de alertas.',
        error: error,
      );
    }
  }
}

class AlertResolutionController
    extends Notifier<Map<String, AlertResolutionRecord>> {
  @override
  Map<String, AlertResolutionRecord> build() {
    Future.microtask(_hydrate);
    return const <String, AlertResolutionRecord>{};
  }

  Future<void> _hydrate() async {
    final dao = ref.read(appDatabaseProvider).preferencesDao;
    final loaded = await AlertResolutionStore.load(dao);
    if (!ref.mounted) return;
    state = loaded;
  }

  Future<void> markRead(String alertId, String fingerprint) =>
      _setStatus(alertId, AlertUserStatus.read, fingerprint);

  Future<void> markResolved(String alertId, String fingerprint) =>
      _setStatus(alertId, AlertUserStatus.resolved, fingerprint);

  Future<void> reopen(String alertId, String fingerprint) =>
      _setStatus(alertId, AlertUserStatus.read, fingerprint);

  Future<void> markDeleted(String alertId, String fingerprint) =>
      _setStatus(alertId, AlertUserStatus.deleted, fingerprint);

  Future<void> deleteAll(Iterable<OfficialAlertsTableData> rows) async {
    final now = DateTime.now().toUtc();
    final next = Map<String, AlertResolutionRecord>.from(state);
    for (final row in rows) {
      next[row.id] = AlertResolutionRecord(
        status: AlertUserStatus.deleted,
        revisionFingerprint: AlertResolutionStore.fingerprintForRow(row),
        updatedAtUtc: now,
      );
    }
    state = next;
    await AlertResolutionStore.save(
      ref.read(appDatabaseProvider).preferencesDao,
      next,
      nowUtc: now,
    );
  }

  Future<void> _setStatus(
    String alertId,
    AlertUserStatus status,
    String fingerprint,
  ) async {
    final now = DateTime.now().toUtc();
    final next = Map<String, AlertResolutionRecord>.from(state)
      ..[alertId] = AlertResolutionRecord(
        status: status,
        revisionFingerprint: fingerprint,
        updatedAtUtc: now,
      );
    state = next;
    await AlertResolutionStore.save(
      ref.read(appDatabaseProvider).preferencesDao,
      next,
      nowUtc: now,
    );
  }
}

final alertResolutionControllerProvider = NotifierProvider<
    AlertResolutionController, Map<String, AlertResolutionRecord>>(
  AlertResolutionController.new,
);
