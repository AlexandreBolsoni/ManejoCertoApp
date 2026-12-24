import 'dart:convert';

import '../../core/config/cache_policies.dart';
import '../../core/network/cached_resource.dart';
import '../../core/utils/input_sanitizer.dart';
import '../../core/utils/result.dart';
import '../datasources/local/postal_reference_db.dart';
import '../datasources/remote/ibge_remote_datasource.dart';
import '../datasources/remote/open_meteo_datasource.dart';
import '../datasources/remote/postal_remote_datasource.dart';
import '../local/app_database.dart';
import '../models/geo_models.dart';

/// Repositorio offline-first de CEP, geocodificacao, busca municipal e malha IBGE.
/// Espelha `postalDatabase.ts` e `ibgeTerritory.service.ts` (TTLs: 30d postal / 90d IBGE).
class PostalGeoRepository {
  PostalGeoRepository({
    required this._db,
    required this._postalRemote,
    required this._openMeteo,
    required this._ibgeRemote,
    required this._isOnline,
  });

  final AppDatabase _db;
  final PostalRemoteDataSource _postalRemote;
  final OpenMeteoDataSource _openMeteo;
  final IbgeRemoteDataSource _ibgeRemote;
  final bool Function() _isOnline;

  final Map<String, IbgeUfTerritoryRecord> _ibgeMemory = {};

  /// Resolve codigo IBGE de 7 digitos sincronamente usando base local embarcada.
  int? resolveOfflineIbgeCode({
    String? city,
    String? stateUf,
    Object? explicitIbgeCode,
  }) {
    if (explicitIbgeCode != null) {
      final parsed = InputSanitizer.parseInt(
        explicitIbgeCode.toString().replaceAll(RegExp(r'\D'), ''),
      );
      if (parsed != null && parsed >= 1000000 && parsed <= 9999999) {
        return parsed;
      }
    }

    final normCity = InputSanitizer.normalizeSearchText(city);
    final normUf = InputSanitizer.normalizeBrazilianUf(stateUf);
    if (normCity.isEmpty) return null;

    for (final entry in PostalReferenceDb.entries) {
      if (entry.ibgeCode.isEmpty) continue;
      if (InputSanitizer.normalizeSearchText(entry.city) == normCity &&
          (normUf.isEmpty || entry.stateUf == normUf)) {
        final code = InputSanitizer.parseInt(entry.ibgeCode);
        if (code != null && code >= 1000000) return code;
      }
    }
    return null;
  }

  List<PostalCodeEntry> searchLocalEntries(String query) {
    final norm = InputSanitizer.normalizeSearchText(query);
    if (norm.isEmpty) return PostalReferenceDb.entries.take(8).toList();
    return PostalReferenceDb.entries.where((entry) {
      final haystack = InputSanitizer.normalizeSearchText(
        '${entry.cep} ${entry.city} ${entry.stateUf} ${entry.neighborhood} ${entry.street} ${entry.regionLabel}',
      );
      return haystack.contains(norm);
    }).toList(growable: false);
  }

  PostalCodeEntry? findNearestLocalEntry(
    double lat,
    double lon, {
    double maxDistanceKm = 55,
  }) {
    PostalCodeEntry? best;
    var minKm = double.infinity;
    for (final entry in PostalReferenceDb.entries) {
      final dist = InputSanitizer.haversineKm(
        lat,
        lon,
        entry.latitude,
        entry.longitude,
      );
      if (dist < minKm) {
        minKm = dist;
        best = entry;
      }
    }
    return minKm <= maxDistanceKm ? best : null;
  }

  Future<CachedResource<PostalCodeEntry>> lookupPostalCode(String rawCep) async {
    final digits = rawCep.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 5) {
      return const CachedResource(
        data: null,
        origin: DataOrigin.unavailable,
        lastError: AppFailure(
          kind: AppFailureKind.validation,
          message: 'Informe um CEP válido.',
        ),
      );
    }

    final formatted = InputSanitizer.sanitizeCep(digits);

    // 1. Base local embarcada (exato ou prefixo 5 digitos)
    for (final entry in PostalReferenceDb.entries) {
      if (entry.cep.replaceAll(RegExp(r'\D'), '') == digits) {
        return CachedResource(data: entry, origin: DataOrigin.localReference);
      }
    }
    PostalCodeEntry? prefixMatch;
    final prefix5 = digits.substring(0, 5);
    for (final entry in PostalReferenceDb.entries) {
      if (entry.cep.replaceAll(RegExp(r'\D'), '').startsWith(prefix5)) {
        prefixMatch = entry.copyWith(cep: formatted);
        break;
      }
    }
    if (prefixMatch != null && digits.length == 8) {
      return CachedResource(
        data: prefixMatch,
        origin: DataOrigin.localReference,
      );
    }
    if (digits.length != 8) {
      return const CachedResource(data: null, origin: DataOrigin.unavailable);
    }

    // 2. Cache Drift (TTL 30 dias)
    final cacheKey = 'cep_$digits';
    final cachedRow = await _db.geoCacheDao.getPostalEntry(cacheKey);
    PostalCodeEntry? cachedEntry;
    DateTime? cachedAt;
    if (cachedRow != null) {
      cachedAt = cachedRow.cachedAtUtc;
      try {
        final decoded = jsonDecode(cachedRow.payloadJson);
        if (decoded is Map<String, dynamic>) {
          cachedEntry = PostalCodeEntry.fromJson(decoded);
        }
      } catch (_) {
        cachedEntry = null;
      }
    }

    final now = DateTime.now().toUtc();
    if (cachedEntry != null &&
        cachedAt != null &&
        (!_isOnline() ||
            now.difference(cachedAt) < CachePolicies.postalGeocodingTtl)) {
      return CachedResource(
        data: cachedEntry,
        origin: now.difference(cachedAt) < CachePolicies.postalGeocodingTtl
            ? DataOrigin.cache
            : DataOrigin.staleCache,
        fetchedAtUtc: cachedAt,
        validUntilUtc: cachedAt.add(CachePolicies.postalGeocodingTtl),
      );
    }

    if (!_isOnline()) {
      return const CachedResource(
        data: null,
        origin: DataOrigin.unavailable,
        lastError: AppFailure(
          kind: AppFailureKind.offline,
          message: 'Sem conexão para consultar este CEP.',
        ),
      );
    }

    // 3. BrasilAPI CEP v2
    final brasilRes = await _postalRemote.fetchBrasilApiCep(digits);
    if (brasilRes is Success<Map<String, dynamic>>) {
      final data = brasilRes.value;
      final city = InputSanitizer.sanitizePlainText(data['city'], maxLength: 100);
      final stateUf = InputSanitizer.normalizeBrazilianUf(data['state']?.toString());
      final loc = data['location'] is Map<String, dynamic>
          ? data['location'] as Map<String, dynamic>
          : null;
      final coords = loc?['coordinates'] is Map<String, dynamic>
          ? loc!['coordinates'] as Map<String, dynamic>
          : null;
      var lat = InputSanitizer.parseDouble(coords?['latitude']);
      var lon = InputSanitizer.parseDouble(coords?['longitude']);

      if (!InputSanitizer.isValidCoordinates(lat, lon) && city.isNotEmpty) {
        final geoRes = await _openMeteo.searchMunicipalities('$city, $stateUf', count: 1);
        if (geoRes is Success<List<PostalCodeEntry>> && geoRes.value.isNotEmpty) {
          lat = geoRes.value.first.latitude;
          lon = geoRes.value.first.longitude;
        }
      }

      if (InputSanitizer.isValidCoordinates(lat, lon)) {
        final resolved = PostalCodeEntry(
          cep: formatted,
          city: city,
          stateUf: stateUf,
          neighborhood: InputSanitizer.sanitizePlainText(
            data['neighborhood'],
            maxLength: 80,
          ),
          street: InputSanitizer.sanitizePlainText(data['street'], maxLength: 160),
          ibgeCode: '',
          latitude: lat!,
          longitude: lon!,
          regionLabel: '$city · $stateUf',
        );
        await _savePostalCache(cacheKey, resolved.toJson(), now);
        return CachedResource(
          data: resolved,
          origin: DataOrigin.live,
          fetchedAtUtc: now,
          validUntilUtc: now.add(CachePolicies.postalGeocodingTtl),
        );
      }
    }

    // 4. Fallback ViaCEP + Open-Meteo Geocoding
    final viaRes = await _postalRemote.fetchViaCep(digits);
    if (viaRes is Success<Map<String, dynamic>>) {
      final data = viaRes.value;
      final city =
          InputSanitizer.sanitizePlainText(data['localidade'], maxLength: 100);
      final stateUf = InputSanitizer.normalizeBrazilianUf(data['uf']?.toString());
      double? lat;
      double? lon;
      if (city.isNotEmpty) {
        final geoRes =
            await _openMeteo.searchMunicipalities('$city, $stateUf', count: 1);
        if (geoRes is Success<List<PostalCodeEntry>> && geoRes.value.isNotEmpty) {
          lat = geoRes.value.first.latitude;
          lon = geoRes.value.first.longitude;
        }
      }
      if (InputSanitizer.isValidCoordinates(lat, lon)) {
        final resolved = PostalCodeEntry(
          cep: formatted,
          city: city,
          stateUf: stateUf,
          neighborhood:
              InputSanitizer.sanitizePlainText(data['bairro'], maxLength: 80),
          street: InputSanitizer.sanitizePlainText(
            data['logradouro'],
            maxLength: 160,
          ),
          ibgeCode: (data['ibge'] ?? '').toString(),
          latitude: lat!,
          longitude: lon!,
          regionLabel: '$city · $stateUf',
        );
        await _savePostalCache(cacheKey, resolved.toJson(), now);
        return CachedResource(
          data: resolved,
          origin: DataOrigin.live,
          fetchedAtUtc: now,
          validUntilUtc: now.add(CachePolicies.postalGeocodingTtl),
        );
      }
    }

    if (cachedEntry != null) {
      return CachedResource(
        data: cachedEntry,
        origin: DataOrigin.staleCache,
        fetchedAtUtc: cachedAt,
        validUntilUtc: cachedAt?.add(CachePolicies.postalGeocodingTtl),
      );
    }

    return const CachedResource(
      data: null,
      origin: DataOrigin.unavailable,
      lastError: AppFailure(
        kind: AppFailureKind.unknown,
        message: 'CEP não localizado nas bases consultadas.',
      ),
    );
  }

  Future<CachedResource<ReverseGeocodeResult>> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    final nearest = findNearestLocalEntry(latitude, longitude, maxDistanceKm: 30);
    final cacheKey =
        'rev_${latitude.toStringAsFixed(3)}_${longitude.toStringAsFixed(3)}';
    final cachedRow = await _db.geoCacheDao.getPostalEntry(cacheKey);
    ReverseGeocodeResult? cachedResult;
    DateTime? cachedAt;
    if (cachedRow != null) {
      cachedAt = cachedRow.cachedAtUtc;
      try {
        final decoded = jsonDecode(cachedRow.payloadJson);
        if (decoded is Map<String, dynamic>) {
          cachedResult = ReverseGeocodeResult.fromJson(decoded);
        }
      } catch (_) {
        cachedResult = null;
      }
    }

    final now = DateTime.now().toUtc();
    if (cachedResult != null &&
        cachedAt != null &&
        (!_isOnline() ||
            now.difference(cachedAt) < CachePolicies.postalGeocodingTtl)) {
      return CachedResource(
        data: cachedResult,
        origin: DataOrigin.cache,
        fetchedAtUtc: cachedAt,
        validUntilUtc: cachedAt.add(CachePolicies.postalGeocodingTtl),
      );
    }

    if (_isOnline()) {
      final res = await _postalRemote.reverseGeocodeNominatim(
        latitude: latitude,
        longitude: longitude,
        nearestLocal: nearest,
      );
      if (res is Success<ReverseGeocodeResult>) {
        await _savePostalCache(cacheKey, res.value.toJson(), now);
        return CachedResource(
          data: res.value,
          origin: DataOrigin.live,
          fetchedAtUtc: now,
          validUntilUtc: now.add(CachePolicies.postalGeocodingTtl),
        );
      }
    }

    if (cachedResult != null) {
      return CachedResource(
        data: cachedResult,
        origin: DataOrigin.staleCache,
        fetchedAtUtc: cachedAt,
      );
    }

    if (nearest != null) {
      return CachedResource(
        data: ReverseGeocodeResult(
          city: nearest.city,
          stateUf: nearest.stateUf,
          neighborhood: nearest.neighborhood,
          street: nearest.street,
          cep: nearest.cep,
          source: 'postal_fallback',
        ),
        origin: DataOrigin.localReference,
      );
    }

    return const CachedResource(
      data: ReverseGeocodeResult(source: 'none'),
      origin: DataOrigin.unavailable,
    );
  }

  Future<List<PostalCodeEntry>> searchMunicipalitiesLive(String query) async {
    final local = searchLocalEntries(query);
    final digits = query.replaceAll(RegExp(r'\D'), '');
    if (query.trim().length < 3 || digits.length >= 5 || !_isOnline()) {
      return local;
    }

    final res = await _openMeteo.searchMunicipalities(query);
    if (res is! Success<List<PostalCodeEntry>>) return local;

    final seen = <String>{};
    final combined = <PostalCodeEntry>[];
    for (final entry in [...local, ...res.value]) {
      final key =
          '${InputSanitizer.normalizeSearchText(entry.city)}-${entry.stateUf}-${entry.cep}';
      if (seen.add(key)) combined.add(entry);
    }
    return combined.take(10).toList(growable: false);
  }

  /// Fallback aproximado por IP — chamar apenas com opt-in explicito do usuario.
  Future<Result<DetectedCoordinatesResult>> detectCoordinatesByIpOptIn() {
    return _postalRemote.detectByIp();
  }

  Future<IbgeUfTerritoryRecord?> ensureUfTerritoryLoaded(String stateUf) async {
    final uf = InputSanitizer.normalizeBrazilianUf(stateUf);
    if (uf.isEmpty) return null;

    final now = DateTime.now().toUtc();
    final mem = _ibgeMemory[uf];
    if (mem != null &&
        now.difference(mem.cachedAtUtc) < CachePolicies.ibgeTerritoryTtl) {
      return mem;
    }

    final row = await _db.geoCacheDao.getIbgeTerritory(uf);
    IbgeUfTerritoryRecord? persisted;
    if (row != null) {
      try {
        final decoded = jsonDecode(row.payloadJson);
        if (decoded is Map<String, dynamic>) {
          persisted = IbgeUfTerritoryRecord.fromJson(decoded);
          _ibgeMemory[uf] = persisted;
        }
      } catch (_) {
        persisted = null;
      }
    }

    if (persisted != null &&
        (!_isOnline() ||
            now.difference(persisted.cachedAtUtc) <
                CachePolicies.ibgeTerritoryTtl)) {
      return persisted;
    }

    if (!_isOnline()) return persisted;

    final res = await _ibgeRemote.fetchUfTerritory(uf);
    if (res is Success<IbgeUfTerritoryRecord>) {
      _ibgeMemory[uf] = res.value;
      await _db.geoCacheDao.putIbgeTerritory(
        stateUf: uf,
        payloadJson: jsonEncode(res.value.toJson()),
        cachedAtUtc: res.value.cachedAtUtc,
      );
      return res.value;
    }
    return persisted;
  }

  IbgeUfTerritoryRecord? getCachedUfTerritorySync(String stateUf) {
    final uf = InputSanitizer.normalizeBrazilianUf(stateUf);
    return uf.isEmpty ? null : _ibgeMemory[uf];
  }

  Future<void> _savePostalCache(
    String cacheKey,
    Map<String, dynamic> json,
    DateTime nowUtc,
  ) {
    return _db.geoCacheDao.putPostalEntry(
      cacheKey: cacheKey,
      payloadJson: jsonEncode(json),
      cachedAtUtc: nowUtc,
    );
  }
}
