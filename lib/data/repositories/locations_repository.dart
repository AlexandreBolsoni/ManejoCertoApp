import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/input_sanitizer.dart';
import '../../core/utils/result.dart';
import '../datasources/remote/firestore_remote_datasource.dart';
import '../local/app_database.dart';
import '../models/auth_models.dart';
import '../sync/conflict_resolver.dart';
import '../sync/outbox_sync_coordinator.dart';
import 'postal_geo_repository.dart';

/// Repositorio unificado de localizacoes/talhoes (`users/{uid}/locations/{id}` — Q6).
///
/// Sem dados demo de `field.repository.ts` para contas autenticadas.
/// Toda mutacao grava em SQLite + `outbox_operations` na mesma transacao.
class LocationsRepository {
  LocationsRepository({
    required this._db,
    required this._outbox,
    required this._remoteSync,
    required this._postalGeo,
    required this._deviceId,
    required this._isOnline,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final OutboxSyncCoordinator _outbox;
  final RemoteSyncGateway _remoteSync;
  final PostalGeoRepository _postalGeo;
  final String _deviceId;
  final bool Function() _isOnline;
  final Uuid _uuid;

  Stream<List<SavedLocationModel>> watchLocations(String accountId) {
    return _db.locationsDao.watchForAccount(accountId).map(
          (rows) => rows.map(_mapRow).toList(growable: false),
        );
  }

  Future<List<SavedLocationModel>> getLocations(String accountId) async {
    final rows = await _db.locationsDao.getForAccount(accountId);
    return rows.map(_mapRow).toList(growable: false);
  }

  Future<Result<SavedLocationModel>> saveLocation({
    required String accountId,
    required String propertyName,
    required String cep,
    required String city,
    required String stateUf,
    required String neighborhood,
    required String streetOrReference,
    required String cropName,
    required List<String> crops,
    required double areaHa,
    required double latitude,
    required double longitude,
    String? id,
    String? ibgeCode,
    bool makeActive = true,
  }) async {
    if (!InputSanitizer.isValidCoordinates(latitude, longitude)) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.validation,
          message: 'Coordenadas geográficas inválidas.',
        ),
      );
    }

    final cleanUf = InputSanitizer.normalizeBrazilianUf(stateUf);
    final cleanCity = InputSanitizer.sanitizePlainText(city, maxLength: 100);
    final safeName =
        InputSanitizer.sanitizePlainText(propertyName, maxLength: 100);
    if (cleanCity.isEmpty || cleanUf.isEmpty) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.validation,
          message: 'Informe município e UF válidos.',
        ),
      );
    }

    final resolvedIbge = _postalGeo.resolveOfflineIbgeCode(
      city: cleanCity,
      stateUf: cleanUf,
      explicitIbgeCode: ibgeCode,
    );
    final now = DateTime.now().toUtc();
    final locId = id != null
        ? InputSanitizer.sanitizeSafeId(id, maxLength: 64)
        : 'loc_${_uuid.v4().substring(0, 12)}';
    final existing = await _db.locationsDao.getById(locId);

    final safeCrops = crops
        .map((c) => InputSanitizer.sanitizePlainText(c, maxLength: 60))
        .where((c) => c.isNotEmpty)
        .take(20)
        .toList(growable: false);

    final model = SavedLocationModel(
      id: locId,
      accountId: accountId,
      propertyName: safeName.isNotEmpty ? safeName : 'Propriedade Rural',
      cep: InputSanitizer.sanitizeCep(cep),
      city: cleanCity,
      stateUf: cleanUf,
      ibgeCode: resolvedIbge?.toString() ?? ibgeCode,
      neighborhood: InputSanitizer.sanitizePlainText(neighborhood, maxLength: 80),
      streetOrReference:
          InputSanitizer.sanitizePlainText(streetOrReference, maxLength: 180),
      cropName: InputSanitizer.sanitizePlainText(cropName, maxLength: 80),
      crops: safeCrops,
      areaHa: areaHa.clamp(0.1, 500000.0),
      latitude: (latitude * 100000).round() / 100000,
      longitude: (longitude * 100000).round() / 100000,
      registeredAtUtc: existing?.registeredAtUtc ?? now,
      updatedAtUtc: now,
      isActive: makeActive,
      revision: (existing?.revision ?? 0) + 1,
      syncStatus: accountId == 'guest' ? 'local' : 'pending',
      deviceId: _deviceId,
    );

    await _db.transaction(() async {
      if (makeActive) {
        await _deactivateOthers(accountId, exceptId: locId, nowUtc: now);
      }
      await _db.locationsDao.upsertLocation(_toCompanion(model));
      if (accountId != 'guest') {
        await _outbox.enqueueUpsert(
          accountId: accountId,
          aggregateType: 'location',
          aggregateId: locId,
          collectionPath: 'users/$accountId/locations',
          documentId: locId,
          payload: model.toFirestorePayload(uid: accountId),
          baseRevision: model.revision,
        );
        if (makeActive) await _enqueueMainLocation(accountId, model);
      }
    });

    return Success(model);
  }

  Future<void> setActiveLocation(String accountId, String locationId) async {
    final target = await _db.locationsDao.getById(locationId);
    if (target == null || target.accountId != accountId || target.isDeleted) {
      return;
    }
    await _db.transaction(() => _activate(accountId, target));
  }

  Future<void> _activate(String accountId, LocationsTableData target) async {
    final now = DateTime.now().toUtc();
    final locationId = target.id;
    await _deactivateOthers(accountId, exceptId: locationId, nowUtc: now);
    final updated = _mapRow(target).copyWith(
      isActive: true,
      updatedAtUtc: now,
      revision: target.revision + 1,
      syncStatus: accountId == 'guest' ? 'local' : 'pending',
      deviceId: _deviceId,
    );
    await _db.locationsDao.upsertLocation(_toCompanion(updated));
    if (accountId != 'guest') {
      await _outbox.enqueueUpsert(
        accountId: accountId,
        aggregateType: 'location',
        aggregateId: locationId,
        collectionPath: 'users/$accountId/locations',
        documentId: locationId,
        payload: updated.toFirestorePayload(uid: accountId),
        baseRevision: updated.revision,
      );
      await _enqueueMainLocation(accountId, updated);
    }
  }

  /// Desmarca as demais propriedades no aparelho e na nuvem. Envia so os campos
  /// alterados para nao sobrescrever edicoes feitas no site.
  Future<void> _deactivateOthers(
    String accountId, {
    required String exceptId,
    required DateTime nowUtc,
  }) async {
    final others = (await _db.locationsDao.getForAccount(accountId))
        .where((row) => row.isActive && row.id != exceptId)
        .toList(growable: false);
    await _db.locationsDao.clearActiveForAccount(accountId, exceptId: exceptId);
    if (accountId == 'guest') return;
    for (final row in others) {
      await _outbox.enqueueUpsert(
        accountId: accountId,
        aggregateType: 'location_flag',
        aggregateId: row.id,
        collectionPath: 'users/$accountId/locations',
        documentId: row.id,
        payload: {
          'uid': accountId,
          'isActive': false,
          'updatedAtIso': nowUtc.toIso8601String(),
        },
      );
    }
  }

  /// Mantem `users/{uid}.location` igual a propriedade ativa (o site le os dois).
  Future<void> _enqueueMainLocation(
    String accountId,
    SavedLocationModel? location,
  ) {
    return _outbox.enqueueUpsert(
      accountId: accountId,
      aggregateType: 'main_location',
      aggregateId: accountId,
      collectionPath: 'users',
      documentId: accountId,
      payload: {
        'uid': accountId,
        'location': location?.toUserDocumentLocation(),
        'crops': location?.crops ?? const <String>[],
        'onboardingCompleted': location != null,
        'updatedAtIso': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }

  Future<void> deleteLocation(String accountId, String locationId) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final target = await _db.locationsDao.getById(locationId);
      await _db.locationsDao.markDeleted(locationId, now);
      if (accountId != 'guest') {
        await _outbox.enqueueDelete(
          accountId: accountId,
          aggregateType: 'location',
          aggregateId: locationId,
          collectionPath: 'users/$accountId/locations',
          documentId: locationId,
        );
      }

      // Sem a ativa, a mais recente assume; sem nenhuma, a principal e limpa.
      if (target == null || !target.isActive) return;
      final remaining = await _db.locationsDao.getForAccount(accountId);
      if (remaining.isNotEmpty) {
        await _activate(accountId, remaining.first);
      } else if (accountId != 'guest') {
        await _enqueueMainLocation(accountId, null);
      }
    });
  }

  /// Pull remoto compativel com o schema Web (`users/{uid}/locations`,
  /// `users/{uid}.location` e `locations/{uid}`), respeitando pendencias locais (Q6).
  Future<void> pullFromRemote(
    String accountId, {
    bool forceOnlineAttempt = false,
  }) async {
    if (accountId == 'guest') return;
    if (!forceOnlineAttempt && !_isOnline()) return;

    final fetched = <SavedLocationModel>[];
    final res = await _remoteSync.fetchCollection(
      collectionPath: 'users/$accountId/locations',
    );
    if (res is Success<List<MapEntry<String, Map<String, dynamic>>>>) {
      for (final entry in res.value) {
        final remote = SavedLocationModel.tryFromJson(
          entry.value,
          id: entry.key,
          accountId: accountId,
        );
        if (remote != null) fetched.add(remote);
      }
    }

    // Fallback Web legado/principal: `locations/{uid}` e `users/{uid}.location`
    // (espelha `ManejoCerto/src/modules/auth/repositories/auth.repository.ts`).
    if (fetched.isEmpty) {
      final rootLocRes = await _remoteSync.fetchDocument(
        collectionPath: 'locations',
        documentId: accountId,
      );
      if (rootLocRes is Success<Map<String, dynamic>?> &&
          rootLocRes.value != null) {
        final parsed = SavedLocationModel.tryFromJson(
          rootLocRes.value!,
          id: 'primary',
          accountId: accountId,
        );
        if (parsed != null) {
          fetched.add(parsed.copyWith(isActive: true));
        }
      }
    }

    if (fetched.isEmpty) {
      final userDocRes = await _remoteSync.fetchDocument(
        collectionPath: 'users',
        documentId: accountId,
      );
      if (userDocRes is Success<Map<String, dynamic>?> &&
          userDocRes.value != null) {
        final embedded = userDocRes.value!['location'];
        if (embedded is Map<String, dynamic>) {
          final parsed = SavedLocationModel.tryFromJson(
            embedded,
            id: 'primary',
            accountId: accountId,
          );
          if (parsed != null) {
            fetched.add(parsed.copyWith(isActive: true));
          }
        }
      }
    }

    if (fetched.isEmpty) return;

    await _db.transaction(() => _applyRemote(accountId, fetched));
  }

  Future<void> _applyRemote(
    String accountId,
    List<SavedLocationModel> fetched,
  ) async {
    for (final remote in fetched) {
      final localRow = await _db.locationsDao.getById(remote.id);
      final shouldApply = ConflictResolver.shouldApplyRemote(
        localHasPendingWrite: localRow?.syncStatus == 'pending',
        localUpdatedAtUtc: localRow?.updatedAtUtc,
        localDeviceId: localRow == null ? null : _deviceId,
        remoteUpdatedAtUtc: remote.updatedAtUtc,
        remoteDeviceId: remote.deviceId,
      );
      if (!shouldApply) continue;

      await _db.locationsDao.upsertLocation(
        _toCompanion(remote.copyWith(syncStatus: 'synced')),
      );
    }

    // So uma propriedade pode ficar ativa: vale a alterada por ultimo, a mesma
    // regra do site. A lista ja vem com as ativas primeiro, da mais nova a mais antiga.
    final rows = await _db.locationsDao.getForAccount(accountId);
    if (rows.isEmpty) return;
    final keep = rows.first;
    await _db.locationsDao.clearActiveForAccount(accountId, exceptId: keep.id);
    if (!keep.isActive) {
      await _db.locationsDao.upsertLocation(
        keep.toCompanion(false).copyWith(isActive: const Value(true)),
      );
    }
  }

  SavedLocationModel _mapRow(LocationsTableData row) {
    List<String> crops = const [];
    try {
      final parsed = jsonDecode(row.cropsJson);
      if (parsed is List) {
        crops = parsed.map((e) => e.toString()).toList(growable: false);
      }
    } catch (_) {
      crops = const [];
    }
    return SavedLocationModel(
      id: row.id,
      accountId: row.accountId,
      cep: row.cep,
      propertyName: row.propertyName,
      city: row.city,
      stateUf: row.stateUf,
      ibgeCode: row.ibgeCode,
      neighborhood: row.neighborhood,
      streetOrReference: row.streetOrReference,
      cropName: row.primaryCrop,
      crops: crops,
      areaHa: row.areaHa,
      latitude: row.latitude,
      longitude: row.longitude,
      registeredAtUtc: row.registeredAtUtc,
      updatedAtUtc: row.updatedAtUtc,
      isActive: row.isActive,
      isDeleted: row.isDeleted,
      revision: row.revision,
      syncStatus: row.syncStatus,
    );
  }

  LocationsTableCompanion _toCompanion(SavedLocationModel model) {
    return LocationsTableCompanion.insert(
      id: model.id,
      accountId: model.accountId,
      propertyName: model.propertyName,
      cep: model.cep,
      city: model.city,
      stateUf: model.stateUf,
      ibgeCode: Value(model.ibgeCode),
      neighborhood: Value(model.neighborhood),
      streetOrReference: Value(model.streetOrReference),
      primaryCrop: model.cropName,
      cropsJson: Value(jsonEncode(model.crops)),
      areaHa: model.areaHa,
      latitude: model.latitude,
      longitude: model.longitude,
      isActive: Value(model.isActive),
      isDeleted: Value(model.isDeleted),
      registeredAtUtc: model.registeredAtUtc,
      updatedAtUtc: model.updatedAtUtc,
      revision: Value(model.revision),
      syncStatus: Value(model.syncStatus),
    );
  }
}
