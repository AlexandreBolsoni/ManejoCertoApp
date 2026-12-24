import 'dart:convert';

import '../../core/utils/result.dart';
import '../datasources/remote/firestore_remote_datasource.dart';
import '../local/app_database.dart';
import '../models/account_models.dart';
import '../sync/conflict_resolver.dart';
import '../sync/outbox_sync_coordinator.dart';

/// Repositorio de preferencias por conta (`account:<uid>` <-> `account_data/{uid}_preferences`).
///
/// Todas as flags de **Q8** (`metricUnits`, `offlineSyncEnabled`, `simpleLanguageAlerts`,
/// `ruralDataSaver`, `alertGeoScope`, `marketVisibility`, etc.) sao persistidas
/// localmente no Drift e sincronizadas via outbox quando autenticado (**Q6**).
/// Tema (`theme_preference`) permanece em escopo `device` (`DevicePreferencesRepository`).
class AccountPreferencesRepository {
  AccountPreferencesRepository({
    required this._db,
    required this._outbox,
    required this._remoteSync,
    required this._deviceId,
    required this._isOnline,
  });

  static const String _prefKey = 'account_preferences_v1';

  final AppDatabase _db;
  final OutboxSyncCoordinator _outbox;
  final RemoteSyncGateway _remoteSync;
  final String _deviceId;
  final bool Function() _isOnline;

  String _scopeFor(String accountId) => 'account:$accountId';

  Future<UserPreferencesModel> readPreferences(String accountId) async {
    final row = await _db.preferencesDao.getEntry(_scopeFor(accountId), _prefKey);
    if (row == null) return const UserPreferencesModel();
    try {
      final decoded = jsonDecode(row.valueJson);
      if (decoded is Map<String, dynamic>) {
        return UserPreferencesModel.fromJson(decoded);
      }
    } catch (_) {
      return const UserPreferencesModel();
    }
    return const UserPreferencesModel();
  }

  Stream<UserPreferencesModel> watchPreferences(String accountId) {
    return _db.preferencesDao
        .watchEntry(_scopeFor(accountId), _prefKey)
        .map((row) {
      if (row == null) return const UserPreferencesModel();
      try {
        final decoded = jsonDecode(row.valueJson);
        if (decoded is Map<String, dynamic>) {
          return UserPreferencesModel.fromJson(decoded);
        }
      } catch (_) {
        return const UserPreferencesModel();
      }
      return const UserPreferencesModel();
    });
  }

  Future<void> savePreferences({
    required String accountId,
    required UserPreferencesModel preferences,
  }) async {
    final now = DateTime.now().toUtc();
    final updated = preferences.copyWith(
      updatedAtUtc: now,
      deviceId: _deviceId,
    );

    await _db.transaction(() async {
      await _db.preferencesDao.upsertEntry(
        scope: _scopeFor(accountId),
        key: _prefKey,
        valueJson: jsonEncode(updated.toJson()),
        revision: 1,
      );

      if (accountId != 'guest') {
        await _outbox.enqueueUpsert(
          accountId: accountId,
          aggregateType: 'preferences',
          aggregateId: '${accountId}_preferences',
          collectionPath: 'account_data',
          documentId: '${accountId}_preferences',
          payload: updated.toJson(uid: accountId),
        );
      }
    });
  }

  /// Hidrata `account_data/{uid}_preferences` respeitando LWW deterministico (Q6).
  Future<UserPreferencesModel> pullAndHydrate(
    String accountId, {
    bool forceOnlineAttempt = false,
  }) async {
    final local = await readPreferences(accountId);
    if (accountId == 'guest') return local;
    if (!forceOnlineAttempt && !_isOnline()) return local;

    final pendingOps = await _outbox.countPendingForAccount(accountId);
    final res = await _remoteSync.fetchDocument(
      collectionPath: 'account_data',
      documentId: '${accountId}_preferences',
    );
    if (res is! Success<Map<String, dynamic>?> || res.value == null) {
      return local;
    }

    final remote = UserPreferencesModel.fromJson(res.value!);
    final apply = ConflictResolver.shouldApplyRemote(
      localHasPendingWrite: pendingOps > 0 && local.updatedAtUtc != null,
      localUpdatedAtUtc: local.updatedAtUtc,
      localDeviceId: local.deviceId,
      remoteUpdatedAtUtc: remote.updatedAtUtc,
      remoteDeviceId: remote.deviceId,
    );
    if (!apply) return local;

    await _db.preferencesDao.upsertEntry(
      scope: _scopeFor(accountId),
      key: _prefKey,
      valueJson: jsonEncode(remote.toJson()),
      revision: 0,
    );
    return remote;
  }
}
