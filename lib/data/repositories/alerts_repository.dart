import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/config/cache_policies.dart';
import '../../core/network/cached_resource.dart';
import '../../core/utils/input_sanitizer.dart';
import '../../core/utils/result.dart';
import '../datasources/remote/firestore_remote_datasource.dart';
import '../datasources/remote/official_alerts_datasource.dart';
import '../local/app_database.dart';
import '../models/alert_models.dart';
import '../models/geo_models.dart';
import '../sync/conflict_resolver.dart';
import '../sync/outbox_sync_coordinator.dart';
import 'postal_geo_repository.dart';

/// Repositorio offline-first de Alertas Oficiais + classificacao por proximidade IBGE
/// + acoes sincronizadas (`users/{uid}/alert_actions/{id}` com tombstone 3 dias — Q6).
class AlertsRepository {
  AlertsRepository({
    required this._db,
    required this._alertsRemote,
    required this._postalGeo,
    required this._outbox,
    required this._remoteSync,
    required this._isOnline,
    required this._isDataSaverActive,
  });

  final AppDatabase _db;
  final OfficialAlertsDataSource _alertsRemote;
  final PostalGeoRepository _postalGeo;
  final OutboxSyncCoordinator _outbox;
  final RemoteSyncGateway _remoteSync;
  final bool Function() _isOnline;
  final bool Function() _isDataSaverActive;

  Future<CachedResource<List<OfficialCivilDefenseAlert>>> getAlertsForUf(
    String stateUf, {
    bool forceRefresh = false,
    DateTime? nowUtc,
  }) async {
    final uf = InputSanitizer.normalizeBrazilianUf(stateUf);
    if (uf.isEmpty) {
      return const CachedResource(data: [], origin: DataOrigin.unavailable);
    }

    final now = nowUtc ?? DateTime.now().toUtc();
    final ttl = CachePolicies.effectiveAlertsTtl(
      dataSaver: _isDataSaverActive(),
    );

    final cachedRows = await _db.alertsDao.getAlertsForUf(uf);
    final cachedAlerts = _decodeAndFilter(cachedRows, uf, now);
    final latestFetch = cachedRows.isEmpty
        ? null
        : cachedRows
            .map((e) => e.fetchedAtUtc)
            .reduce((a, b) => a.isAfter(b) ? a : b);

    final cacheFresh =
        latestFetch != null && now.difference(latestFetch) < ttl;

    if (!forceRefresh && cacheFresh) {
      return CachedResource(
        data: cachedAlerts,
        origin: DataOrigin.cache,
        fetchedAtUtc: latestFetch,
        validUntilUtc: latestFetch.add(ttl),
      );
    }

    if (!_isOnline()) {
      if (latestFetch != null) {
        return CachedResource(
          data: cachedAlerts,
          origin: DataOrigin.staleCache,
          fetchedAtUtc: latestFetch,
          validUntilUtc: latestFetch.add(ttl),
        );
      }
      return const CachedResource(
        data: null,
        origin: DataOrigin.unavailable,
        lastError: AppFailure(
          kind: AppFailureKind.offline,
          message: 'Sem conexão para consultar alertas oficiais.',
        ),
      );
    }

    final res = await _alertsRemote.fetchAlertsForUf(uf, nowUtc: now);
    if (res is Failure<List<OfficialCivilDefenseAlert>>) {
      if (latestFetch != null) {
        return CachedResource(
          data: cachedAlerts,
          origin: DataOrigin.staleCache,
          fetchedAtUtc: latestFetch,
          validUntilUtc: latestFetch.add(ttl),
          lastError: res.error,
        );
      }
      return CachedResource(
        data: null,
        origin: DataOrigin.unavailable,
        lastError: res.error,
      );
    }

    final rawList = (res as Success<List<OfficialCivilDefenseAlert>>).value;
    final filtered = filterAndSortForUf(rawList, uf, nowUtc: now);

    final rows = filtered
        .map(
          (a) => OfficialAlertsTableCompanion.insert(
            id: a.id,
            stateUf: uf,
            issuerOrg: a.issuerOrg,
            event: a.event,
            severity: a.severity,
            level: a.level,
            startsAtUtc: Value(a.startsAtUtc),
            endsAtUtc: Value(a.endsAtUtc),
            fetchedAtUtc: now,
            isOfficialSource: const Value(true),
            payloadJson: jsonEncode(a.toJson()),
          ),
        )
        .toList(growable: false);

    await _db.alertsDao.replaceAlertsForUf(stateUf: uf, rows: rows);
    await _db.syncStateDao.recordSuccess(
      accountId: 'public',
      aggregateKey: 'alerts_$uf',
      atUtc: now,
    );

    return CachedResource(
      data: filtered,
      origin: DataOrigin.live,
      fetchedAtUtc: now,
      validUntilUtc: now.add(ttl),
    );
  }

  /// Filtro estadual estrito + descarte de avisos expirados (BRT -03:00).
  List<OfficialCivilDefenseAlert> filterAndSortForUf(
    List<OfficialCivilDefenseAlert> alerts,
    String stateUf, {
    DateTime? nowUtc,
  }) {
    final uf = InputSanitizer.normalizeBrazilianUf(stateUf);
    if (uf.isEmpty || alerts.isEmpty) return const [];
    final now = nowUtc ?? DateTime.now().toUtc();

    final valid = alerts.where((alert) {
      if (alert.isExpiredAt(now)) return false;
      if (alert.states.isNotEmpty) {
        final normStates =
            alert.states.map(InputSanitizer.normalizeBrazilianUf).toSet();
        if (!normStates.contains(uf)) return false;
      }
      return true;
    }).map((a) => a.copyWith(isFuture: a.isFutureAt(now))).toList();

    valid.sort((a, b) {
      if (a.isFuture != b.isFuture) return a.isFuture ? 1 : -1;
      if (b.level != a.level) return b.level.compareTo(a.level);
      final aMs = a.startsAtUtc?.millisecondsSinceEpoch ?? (1 << 52);
      final bMs = b.startsAtUtc?.millisecondsSinceEpoch ?? (1 << 52);
      return aMs.compareTo(bMs);
    });
    return valid;
  }

  /// Classificacao por proximidade em 4 niveis (`alertProximity.ts`).
  List<ClassifiedOfficialAlert> classifyAlerts(
    List<OfficialCivilDefenseAlert> alerts, {
    required String stateUf,
    String? city,
    String? ibgeCode,
    AlertGeoScope geoScope = AlertGeoScope.microregion,
    IbgeUfTerritoryRecord? ufRecordOverride,
    DateTime? nowUtc,
  }) {
    final uf = InputSanitizer.normalizeBrazilianUf(stateUf);
    final valid = filterAndSortForUf(alerts, uf, nowUtc: nowUtc);
    if (valid.isEmpty) return const [];

    final ufRecord =
        ufRecordOverride ?? _postalGeo.getCachedUfTerritorySync(uf);
    var resolvedCode = _postalGeo.resolveOfflineIbgeCode(
      city: city,
      stateUf: uf,
      explicitIbgeCode: ibgeCode,
    );

    IbgeMunicipalityTerritory? territory;
    if (ufRecord != null) {
      if (resolvedCode != null && ufRecord.byIbge.containsKey('$resolvedCode')) {
        territory = ufRecord.byIbge['$resolvedCode'];
      } else if (city != null && city.trim().isNotEmpty) {
        final matched =
            ufRecord.byNormalizedName[InputSanitizer.normalizeSearchText(city)];
        if (matched != null && ufRecord.byIbge.containsKey('$matched')) {
          resolvedCode = matched;
          territory = ufRecord.byIbge['$matched'];
        }
      }
    }

    final microMembers = (ufRecord != null && territory?.microregionId != null)
        ? (ufRecord.microregionMembers['${territory!.microregionId}']?.toSet())
        : null;
    final mesoMembers = (ufRecord != null && territory?.mesoregionId != null)
        ? (ufRecord.mesoregionMembers['${territory!.mesoregionId}']?.toSet())
        : null;
    final cityLabel = territory?.name ?? city ?? 'seu município';

    final classified = valid.map((alert) {
      final geocodes = alert.geocodes.where((c) => c > 0).toSet();
      if (geocodes.isEmpty || resolvedCode == null) {
        return ClassifiedOfficialAlert(
          alert: alert,
          proximityLevel: AlertProximityLevel.statewideFallback,
          proximityLabel: 'Abrangência estadual ($uf)',
        );
      }

      if (geocodes.contains(resolvedCode)) {
        return ClassifiedOfficialAlert(
          alert: alert,
          proximityLevel: AlertProximityLevel.municipality,
          proximityLabel: 'Seu município ($cityLabel)',
          matchedMunicipalitiesCount: 1,
        );
      }

      if (microMembers != null && territory?.microregionName != null) {
        final matches = geocodes.intersection(microMembers).length;
        if (matches > 0) {
          return ClassifiedOfficialAlert(
            alert: alert,
            proximityLevel: AlertProximityLevel.microregion,
            proximityLabel: 'Microrregião de ${territory!.microregionName}',
            matchedMunicipalitiesCount: matches,
          );
        }
      }

      if (mesoMembers != null && territory?.mesoregionName != null) {
        final matches = geocodes.intersection(mesoMembers).length;
        if (matches > 0) {
          return ClassifiedOfficialAlert(
            alert: alert,
            proximityLevel: AlertProximityLevel.mesoregion,
            proximityLabel: 'Mesorregião ${territory!.mesoregionName}',
            matchedMunicipalitiesCount: matches,
          );
        }
      }

      if (ufRecord == null &&
          (geoScope == AlertGeoScope.microregion ||
              geoScope == AlertGeoScope.mesoregion)) {
        return ClassifiedOfficialAlert(
          alert: alert,
          proximityLevel: AlertProximityLevel.statewideFallback,
          proximityLabel: 'Abrangência estadual ($uf)',
        );
      }

      return ClassifiedOfficialAlert(
        alert: alert,
        proximityLevel: AlertProximityLevel.state,
        proximityLabel: 'Outras regiões de $uf',
      );
    }).where((item) {
      if (item.proximityLevel == AlertProximityLevel.statewideFallback) {
        return true;
      }
      return switch (geoScope) {
        AlertGeoScope.state => true,
        AlertGeoScope.municipality => item.proximityRank == 1,
        AlertGeoScope.microregion => item.proximityRank <= 2,
        AlertGeoScope.mesoregion => item.proximityRank <= 3,
      };
    }).toList();

    classified.sort((a, b) {
      if (a.proximityRank != b.proximityRank) {
        return a.proximityRank.compareTo(b.proximityRank);
      }
      if (a.alert.isFuture != b.alert.isFuture) {
        return a.alert.isFuture ? 1 : -1;
      }
      if (b.alert.level != a.alert.level) {
        return b.alert.level.compareTo(a.alert.level);
      }
      final aMs = a.alert.startsAtUtc?.millisecondsSinceEpoch ?? (1 << 52);
      final bMs = b.alert.startsAtUtc?.millisecondsSinceEpoch ?? (1 << 52);
      return aMs.compareTo(bMs);
    });
    return classified;
  }

  /// Grava acao de alerta (lido/resolvido/apagado com tombstone 3 dias) em transacao
  /// SQLite + outbox para sincronizacao entre dispositivos (Q6).
  Future<AlertActionRecord> recordAlertAction({
    required String accountId,
    required String alertId,
    bool? isRead,
    bool? isResolved,
    bool? isDeleted,
  }) async {
    final now = DateTime.now().toUtc();
    final existingRow = await _db.alertsDao.getAction(accountId, alertId);

    final next = AlertActionRecord(
      accountId: accountId,
      alertId: alertId,
      isRead: (existingRow?.isRead ?? false) || (isRead ?? false),
      isResolved: (existingRow?.isResolved ?? false) || (isResolved ?? false),
      isDeleted: isDeleted ?? (existingRow?.isDeleted ?? false),
      deletedAtUtc: (isDeleted == true)
          ? now
          : (isDeleted == false ? null : existingRow?.deletedAtUtc),
      updatedAtUtc: now,
      syncStatus: accountId == 'guest' ? 'local' : 'pending',
    );

    await _db.transaction(() async {
      await _db.alertsDao.upsertAction(
        AlertActionsTableCompanion.insert(
          accountId: accountId,
          alertId: alertId,
          isRead: Value(next.isRead),
          isResolved: Value(next.isResolved),
          isDeleted: Value(next.isDeleted),
          deletedAtUtc: Value(next.deletedAtUtc),
          updatedAtUtc: next.updatedAtUtc,
          syncStatus: Value(next.syncStatus),
        ),
      );

      if (accountId != 'guest') {
        await _outbox.enqueueUpsert(
          accountId: accountId,
          aggregateType: 'alert_action',
          aggregateId: alertId,
          collectionPath: 'users/$accountId/alert_actions',
          documentId: alertId,
          payload: next.toFirestorePayload(uid: accountId),
        );
      }
    });

    return next;
  }

  /// Pull remoto e merge por uniao de conjuntos (`users/{uid}/alert_actions`).
  Future<void> pullAndMergeRemoteActions(String accountId) async {
    if (accountId == 'guest' || !_isOnline()) return;
    final res = await _remoteSync.fetchCollection(
      collectionPath: 'users/$accountId/alert_actions',
    );
    if (res is! Success<List<MapEntry<String, Map<String, dynamic>>>>) return;

    for (final entry in res.value) {
      final remote = AlertActionRecord.fromJson(
        entry.value,
        accountId: accountId,
        alertId: entry.key,
      );
      final localRow = await _db.alertsDao.getAction(accountId, entry.key);
      if (localRow == null) {
        await _db.alertsDao.upsertAction(
          AlertActionsTableCompanion.insert(
            accountId: accountId,
            alertId: remote.alertId,
            isRead: Value(remote.isRead),
            isResolved: Value(remote.isResolved),
            isDeleted: Value(remote.isDeleted),
            deletedAtUtc: Value(remote.deletedAtUtc),
            updatedAtUtc: remote.updatedAtUtc,
            syncStatus: const Value('synced'),
          ),
        );
        continue;
      }

      final merged = ConflictResolver.mergeAlertActions(
        local: AlertActionRecord(
          accountId: localRow.accountId,
          alertId: localRow.alertId,
          isRead: localRow.isRead,
          isResolved: localRow.isResolved,
          isDeleted: localRow.isDeleted,
          deletedAtUtc: localRow.deletedAtUtc,
          updatedAtUtc: localRow.updatedAtUtc,
          syncStatus: localRow.syncStatus,
        ),
        remote: remote,
      );
      await _db.alertsDao.upsertAction(
        AlertActionsTableCompanion.insert(
          accountId: accountId,
          alertId: merged.alertId,
          isRead: Value(merged.isRead),
          isResolved: Value(merged.isResolved),
          isDeleted: Value(merged.isDeleted),
          deletedAtUtc: Value(merged.deletedAtUtc),
          updatedAtUtc: merged.updatedAtUtc,
          syncStatus: Value(merged.syncStatus),
        ),
      );
    }
  }

  List<OfficialCivilDefenseAlert> _decodeAndFilter(
    List<OfficialAlertsTableData> rows,
    String uf,
    DateTime nowUtc,
  ) {
    final alerts = <OfficialCivilDefenseAlert>[];
    for (final row in rows) {
      try {
        final map = jsonDecode(row.payloadJson);
        if (map is Map<String, dynamic>) {
          alerts.add(OfficialCivilDefenseAlert.fromJson(map));
        }
      } catch (_) {
        // Ignora registro corrompido sem quebrar lista
      }
    }
    return filterAndSortForUf(alerts, uf, nowUtc: nowUtc);
  }
}
