import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/agronomy/psychrometrics.dart';
import '../../core/config/cache_policies.dart';
import '../../core/network/cached_resource.dart';
import '../../core/utils/alert_time_parser.dart';
import '../../core/utils/input_sanitizer.dart';
import '../../core/utils/result.dart';
import '../datasources/local/reference_stations_db.dart';
import '../datasources/remote/met_norway_datasource.dart';
import '../datasources/remote/open_meteo_datasource.dart';
import '../datasources/remote/rainviewer_datasource.dart';
import '../local/app_database.dart';
import '../models/alert_models.dart';
import '../models/weather_models.dart';
import '../sync/outbox_sync_coordinator.dart';
import '../sync/weather_triangulation_service.dart';
import 'alerts_repository.dart';
import 'postal_geo_repository.dart';

/// Repositorio offline-first de Clima, Radar, Grade Espacial e Relatos de Chuva.
///
/// Regras:
/// - Sempre retorna cache local valido com `fetchedAtUtc`/`validUntilUtc`.
/// - Nunca inventa leituras meteorologicas quando sem cache e offline (`DataOrigin.unavailable`).
/// - Unica formula de Delta-T: **Stull (2011)** (Q7).
/// - Relatos de chuva sao append-only e idempotentes por UUID na outbox (Q6).
/// - Sem chave CARTO hardcoded e sem horario fixo `"14:32"` (Q4).
class WeatherRepository {
  WeatherRepository({
    required this._db,
    required this._openMeteo,
    required this._rainViewer,
    required this._alertsRepo,
    required this._postalGeo,
    required this._outbox,
    required this._isOnline,
    required this._isDataSaverActive,
    this._metNorway,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  static const List<String> _shortDaysPt = [
    'Dom.',
    'Seg.',
    'Ter.',
    'Qua.',
    'Qui.',
    'Sex.',
    'Sáb.',
  ];

  final AppDatabase _db;
  final OpenMeteoDataSource _openMeteo;
  final MetNorwayDataSource? _metNorway;
  final RainViewerDataSource _rainViewer;
  final AlertsRepository _alertsRepo;
  final PostalGeoRepository _postalGeo;
  final OutboxSyncCoordinator _outbox;
  final bool Function() _isOnline;
  final bool Function() _isDataSaverActive;
  final Uuid _uuid;

  final Map<String, Future<CachedResource<IntegratedWeatherSnapshot>>>
      _inFlightSnapshots = {};
  LiveRadarTimeline? _memoryRadarTimeline;
  final Map<String, SpatialWeatherGrid> _memoryGrids = {};

  String snapshotCacheId({
    required String accountId,
    required String locationId,
    required double latitude,
    required double longitude,
  }) {
    return 'user_${accountId}_loc_${locationId}_${latitude.toStringAsFixed(2)}_${longitude.toStringAsFixed(2)}';
  }

  Future<CachedResource<IntegratedWeatherSnapshot>> getSnapshotForLocation({
    required String accountId,
    required String locationId,
    required String farmName,
    required String city,
    required String stateUf,
    required double latitude,
    required double longitude,
    String? ibgeCode,
    bool forceRefresh = false,
    DateTime? nowUtc,
  }) async {
    final now = nowUtc ?? DateTime.now().toUtc();
    final cacheId = snapshotCacheId(
      accountId: accountId,
      locationId: locationId,
      latitude: latitude,
      longitude: longitude,
    );
    final forecastTtl = CachePolicies.effectiveForecastTtl(
      dataSaver: _isDataSaverActive(),
    );
    final alertsTtl = CachePolicies.effectiveAlertsTtl(
      dataSaver: _isDataSaverActive(),
    );

    final cached = await _readSnapshotFromDb(cacheId);
    final uf = InputSanitizer.normalizeBrazilianUf(stateUf);

    if (!forceRefresh && cached != null) {
      final age = now.difference(cached.fetchedAtUtc);
      final sameUf = uf.isEmpty || cached.snapshot.stateUf == uf;
      // Invalida cache legado (pre-v2.24) que nao preservava as horas da manha de Hoje
      // ou ainda tinha apenas 1 modelo quando fora do modo economia de dados.
      final hasTodayMorning = cached.snapshot.hourlySlots
          .any((s) => s.dayOffset == 0 && s.hour24 <= 5);
      final needsMultiModelUpgrade = !_isDataSaverActive() &&
          _isOnline() &&
          cached.snapshot.activeModelsCount < 2 &&
          !cached.snapshot.isFallbackProvider;
      final isCacheStructurallyCurrent =
          hasTodayMorning && !needsMultiModelUpgrade;
      if (sameUf && age < forecastTtl && isCacheStructurallyCurrent) {
        final alertsRef =
            cached.snapshot.alertsSyncedAtUtc ?? cached.fetchedAtUtc;
        if (now.difference(alertsRef) >= alertsTtl &&
            _isOnline() &&
            uf.isNotEmpty) {
          final alertsRes = await _alertsRepo.getAlertsForUf(uf, nowUtc: now);
          if (alertsRes.data != null) {
            final updated = cached.snapshot.copyWith(
              officialAlerts: alertsRes.data,
              alertsSyncedAtUtc: now,
            );
            await _persistSnapshot(
              accountId: accountId,
              locationId: locationId,
              snapshot: updated,
              validUntilUtc: cached.fetchedAtUtc.add(forecastTtl),
            );
            return CachedResource(
              data: updated,
              origin: DataOrigin.cache,
              fetchedAtUtc: cached.fetchedAtUtc,
              validUntilUtc: cached.fetchedAtUtc.add(forecastTtl),
            );
          }
        }
        return CachedResource(
          data: cached.snapshot,
          origin: DataOrigin.cache,
          fetchedAtUtc: cached.fetchedAtUtc,
          validUntilUtc: cached.fetchedAtUtc.add(forecastTtl),
        );
      }
    }

    if (!_isOnline()) {
      if (cached != null) {
        return CachedResource(
          data: cached.snapshot,
          origin: DataOrigin.staleCache,
          fetchedAtUtc: cached.fetchedAtUtc,
          validUntilUtc: cached.fetchedAtUtc.add(forecastTtl),
        );
      }
      return const CachedResource(
        data: null,
        origin: DataOrigin.unavailable,
        lastError: AppFailure(
          kind: AppFailureKind.offline,
          message: 'Sem conexão e sem previsão salva para este local.',
        ),
      );
    }

    final inFlight = _inFlightSnapshots[cacheId];
    if (inFlight != null && !forceRefresh) return inFlight;

    final future = _fetchAndAssembleSnapshot(
      cacheId: cacheId,
      accountId: accountId,
      locationId: locationId,
      farmName: farmName,
      city: city,
      stateUf: uf,
      ibgeCode: ibgeCode,
      latitude: latitude,
      longitude: longitude,
      forecastTtl: forecastTtl,
      forceAlerts: forceRefresh,
      fallbackCached: cached,
      nowUtc: now,
    ).whenComplete(() {
      _inFlightSnapshots.remove(cacheId);
    });

    _inFlightSnapshots[cacheId] = future;
    return future;
  }

  Future<CachedResource<IntegratedWeatherSnapshot>> _fetchAndAssembleSnapshot({
    required String cacheId,
    required String accountId,
    required String locationId,
    required String farmName,
    required String city,
    required String stateUf,
    required double latitude,
    required double longitude,
    required Duration forecastTtl,
    required bool forceAlerts,
    required DateTime nowUtc,
    String? ibgeCode,
    _CachedSnapshotEntry? fallbackCached,
  }) async {
    final fetched = await _openMeteo.fetchForecast(
      latitude: latitude,
      longitude: longitude,
      ecoMode: _isDataSaverActive(),
    );
    final forecastRes = fetched is Success<Map<String, dynamic>> &&
            !hasEssentialReadings(fetched.value)
        ? const Failure<Map<String, dynamic>>(
            AppFailure(
              kind: AppFailureKind.server,
              message: 'A previsão chegou incompleta. Tente atualizar de novo.',
            ),
          )
        : fetched;

    if (forecastRes is Failure<Map<String, dynamic>>) {
      // Se ha cache relativamente recente (< 6h), preserva cache antes de acionar fallback
      if (fallbackCached != null &&
          nowUtc.difference(fallbackCached.fetchedAtUtc) < const Duration(hours: 6)) {
        return CachedResource(
          data: fallbackCached.snapshot,
          origin: DataOrigin.staleCache,
          fetchedAtUtc: fallbackCached.fetchedAtUtc,
          validUntilUtc: fallbackCached.fetchedAtUtc.add(forecastTtl),
          lastError: forecastRes.error,
        );
      }

      // Contingencia resiliente via MET Norway 2.0 (apenas fallback, respeitando Expires >= 3h)
      if (_metNorway != null) {
        final metRes = await _metNorway.fetchFallbackForecast(
          latitude: latitude,
          longitude: longitude,
          nowUtc: nowUtc,
        );
        if (metRes is Success<MetNorwayParsedForecast>) {
          final alertsRes = stateUf.isNotEmpty
              ? await _alertsRepo.getAlertsForUf(
                  stateUf,
                  forceRefresh: forceAlerts,
                  nowUtc: nowUtc,
                )
              : const CachedResource<List<OfficialCivilDefenseAlert>>(
                  data: [],
                  origin: DataOrigin.unavailable,
                );
          final officialAlerts = alertsRes.data ?? const <OfficialCivilDefenseAlert>[];
          final resolvedIbge = _postalGeo
              .resolveOfflineIbgeCode(
                city: city,
                stateUf: stateUf,
                explicitIbgeCode: ibgeCode,
              )
              ?.toString();

          final fallbackSnap = buildMetNorwayFallbackSnapshot(
            id: cacheId,
            parsed: metRes.value,
            farmName: farmName,
            city: city,
            stateUf: stateUf,
            ibgeCode: resolvedIbge ?? ibgeCode,
            latitude: latitude,
            longitude: longitude,
            officialAlerts: officialAlerts,
            nowUtc: nowUtc,
          );
          final validUntil = metRes.value.expiresAtUtc ??
              nowUtc.add(CachePolicies.metNorwayMinFallbackTtl);
          await _persistSnapshot(
            accountId: accountId,
            locationId: locationId,
            snapshot: fallbackSnap,
            validUntilUtc: validUntil,
          );
          return CachedResource(
            data: fallbackSnap,
            origin: DataOrigin.live,
            fetchedAtUtc: nowUtc,
            validUntilUtc: validUntil,
            lastError: forecastRes.error,
          );
        }
      }

      if (fallbackCached != null) {
        return CachedResource(
          data: fallbackCached.snapshot,
          origin: DataOrigin.staleCache,
          fetchedAtUtc: fallbackCached.fetchedAtUtc,
          validUntilUtc: fallbackCached.fetchedAtUtc.add(forecastTtl),
          lastError: forecastRes.error,
        );
      }
      return CachedResource(
        data: null,
        origin: DataOrigin.unavailable,
        lastError: forecastRes.error,
      );
    }

    final raw = (forecastRes as Success<Map<String, dynamic>>).value;
    final alertsRes = stateUf.isNotEmpty
        ? await _alertsRepo.getAlertsForUf(
            stateUf,
            forceRefresh: forceAlerts,
            nowUtc: nowUtc,
          )
        : const CachedResource<List<OfficialCivilDefenseAlert>>(
            data: [],
            origin: DataOrigin.unavailable,
          );
    final officialAlerts = alertsRes.data ?? const <OfficialCivilDefenseAlert>[];

    final resolvedIbge = _postalGeo
        .resolveOfflineIbgeCode(
          city: city,
          stateUf: stateUf,
          explicitIbgeCode: ibgeCode,
        )
        ?.toString();

    final snapshot = parseOpenMeteoSnapshot(
      id: cacheId,
      raw: raw,
      farmName: farmName,
      city: city,
      stateUf: stateUf,
      ibgeCode: resolvedIbge ?? ibgeCode,
      latitude: latitude,
      longitude: longitude,
      officialAlerts: officialAlerts,
      nowUtc: nowUtc,
    );

    await _persistSnapshot(
      accountId: accountId,
      locationId: locationId,
      snapshot: snapshot,
      validUntilUtc: nowUtc.add(forecastTtl),
    );
    await _db.syncStateDao.recordSuccess(
      accountId: 'active',
      aggregateKey: 'weather',
      atUtc: nowUtc,
    );

    return CachedResource(
      data: snapshot,
      origin: DataOrigin.live,
      fetchedAtUtc: nowUtc,
      validUntilUtc: nowUtc.add(forecastTtl),
    );
  }

  /// Temperatura, umidade e vento precisam vir na resposta. Sem eles nao ha
  /// previsao valida: um zero no lugar mudaria a tela e as janelas de manejo.
  static bool hasEssentialReadings(Map<String, dynamic> raw) {
    final current = raw['current'];
    return current is Map<String, dynamic> &&
        InputSanitizer.parseDouble(current['temperature_2m']) != null &&
        InputSanitizer.parseInt(current['relative_humidity_2m']) != null &&
        InputSanitizer.parseDouble(current['wind_speed_10m']) != null;
  }

  /// Parsing defensivo completo do JSON Open-Meteo -> `IntegratedWeatherSnapshot`.
  /// Expõe metodo publico para testes unitarios sem rede.
  IntegratedWeatherSnapshot parseOpenMeteoSnapshot({
    required String id,
    required Map<String, dynamic> raw,
    required String farmName,
    required String city,
    required String stateUf,
    required double latitude,
    required double longitude,
    required List<OfficialCivilDefenseAlert> officialAlerts,
    required DateTime nowUtc,
    String? ibgeCode,
  }) {
    final current = raw['current'] is Map<String, dynamic>
        ? raw['current'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final hourly = raw['hourly'] is Map<String, dynamic>
        ? raw['hourly'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final daily = raw['daily'] is Map<String, dynamic>
        ? raw['daily'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final elevationM = InputSanitizer.parseDouble(raw['elevation']);

    const modelSuffixes = [
      'ecmwf_ifs025',
      'gfs_seamless',
      'icon_seamless',
    ];

    /// Le campo numerico de `daily` ou `hourly`, suportando tanto formato simples
    /// (`precipitation_sum`) quanto multi-modelo sufixado (`precipitation_sum_ecmwf_ifs025`),
    /// agregando pela **mediana** entre os modelos validos.
    double? multiNum(Map<String, dynamic> map, String baseKey, int idx) {
      final direct = map[baseKey];
      if (direct is List) {
        return idx >= 0 && idx < direct.length
            ? InputSanitizer.parseDouble(direct[idx])
            : null;
      }
      final vals = <double>[];
      for (final suffix in modelSuffixes) {
        final list = map['${baseKey}_$suffix'];
        if (list is List && idx >= 0 && idx < list.length) {
          final parsed = InputSanitizer.parseDouble(list[idx]);
          if (parsed != null && parsed.isFinite) vals.add(parsed);
        }
      }
      if (vals.isEmpty) return null;
      vals.sort();
      final mid = vals.length ~/ 2;
      return vals.length.isOdd ? vals[mid] : (vals[mid - 1] + vals[mid]) / 2.0;
    }

    double multiNumAt(
      Map<String, dynamic> map,
      String baseKey,
      int idx,
      double fallback,
    ) =>
        multiNum(map, baseKey, idx) ?? fallback;

    String multiStrAt(
      Map<String, dynamic> map,
      String baseKey,
      int idx,
      String fallback,
    ) {
      final direct = map[baseKey];
      if (direct is List && idx >= 0 && idx < direct.length) {
        final v = direct[idx]?.toString() ?? '';
        if (v.isNotEmpty) return v;
      }
      for (final suffix in modelSuffixes) {
        final list = map['${baseKey}_$suffix'];
        if (list is List && idx >= 0 && idx < list.length) {
          final v = list[idx]?.toString() ?? '';
          if (v.isNotEmpty) return v;
        }
      }
      return fallback;
    }

    String extractClock(String iso, String fallback) {
      final parts = iso.split('T');
      if (parts.length < 2 || parts[1].length < 5) return fallback;
      return parts[1].substring(0, 5);
    }

    // Com varios modelos na URL, a Open-Meteo preenche `current` apenas com o
    // primeiro deles (ECMWF). Estes valores servem so de fallback ao consenso.
    if (!hasEssentialReadings(raw)) {
      throw const FormatException('Open-Meteo sem as leituras atuais.');
    }
    final rawTempC = InputSanitizer.parseDouble(current['temperature_2m'])!;
    final rawFeelsLikeC =
        InputSanitizer.parseDouble(current['apparent_temperature']) ?? rawTempC;
    final rawHumidityPct =
        InputSanitizer.parseInt(current['relative_humidity_2m'])!.clamp(0, 100);
    final pressureHpa =
        InputSanitizer.parseDouble(current['surface_pressure'])?.round();
    final rawWindSpeedKmh =
        (InputSanitizer.parseDouble(current['wind_speed_10m'])! * 10)
                .round() /
            10;
    final rawWindGustKmh = ((InputSanitizer.parseDouble(
                        current['wind_gusts_10m'],
                      ) ??
                      rawWindSpeedKmh) *
                  10)
              .round() /
          10;
    final rawWindDirectionDeg =
        InputSanitizer.parseInt(current['wind_direction_10m']) ?? 0;
    final rawCurrentCode = InputSanitizer.parseInt(current['weather_code']) ?? 2;
    final rawCurrentPrecip = InputSanitizer.parseDouble(current['precipitation']);
    final rawCurrentRainMmH =
        rawCurrentPrecip != null ? (rawCurrentPrecip * 10).round() / 10 : null;

    final sunriseTime = extractClock(multiStrAt(daily, 'sunrise', 0, ''), '05:30');
    final sunsetTime = extractClock(multiStrAt(daily, 'sunset', 0, ''), '18:15');
    final nowBrt = nowUtc.subtract(const Duration(hours: 3));
    final isDay = current['is_day'] != null
        ? (InputSanitizer.parseInt(current['is_day']) ?? 1) == 1
        : !AlertTimeParser.isHourNightTime(
            nowBrt.hour,
            sunriseTime: sunriseTime,
            sunsetTime: sunsetTime,
          );

    final dailyRain0 =
        (multiNumAt(daily, 'precipitation_sum', 0, 0) * 10).round() / 10;
    final dailyRain1 =
        (multiNumAt(daily, 'precipitation_sum', 1, 0) * 10).round() / 10;
    final et0DailyOpenMeteo =
        (multiNumAt(daily, 'et0_fao_evapotranspiration', 0, 0) * 10).round() / 10;

    // Triangulacao horaria multi-modelo real (preserva 00h-23h de Hoje!)
    final triResult = WeatherTriangulationService.aggregateOpenMeteoHourly(
      hourly: hourly,
      fallbackTempC: rawTempC,
      fallbackHumidityPct: rawHumidityPct,
      fallbackWindKmh: rawWindSpeedKmh,
      fallbackRainTodayMm: dailyRain0,
      fallbackRainTomorrowMm: dailyRain1,
      fallbackEt0Mm: et0DailyOpenMeteo,
      fallbackPressureHpa: pressureHpa,
      sunriseTime: sunriseTime,
      sunsetTime: sunsetTime,
      nowUtc: nowUtc,
    );
    final slots = triResult.slots;

    // Condicao atual = mesmo horario exibido como "Agora" na previsao de 24 horas.
    final nowSlot = slots
        .where((s) => s.dayOffset == 0 && s.hour24 == nowBrt.hour)
        .firstOrNull;
    final currentCode = nowSlot?.weatherCode ??
        WeatherTriangulationService.resolveConsistentWmoCode(
          code: rawCurrentCode,
          rainMm: rawCurrentRainMmH,
          cloudCoverPct: InputSanitizer.parseInt(current['cloud_cover']),
        );
    final currentRainMmH = nowSlot?.rainMm ?? rawCurrentRainMmH ?? 0.0;
    final wmo = mapWmoCode(currentCode, isNight: !isDay);

    // Com modelo unico, `current` ja e coerente e tem resolucao de 15 minutos.
    final consensusSlot = triResult.activeModelsCount >= 2 ? nowSlot : null;
    final tempC = consensusSlot?.tempC ?? rawTempC;
    // A sensacao termica so existe em `current`: preserva a diferenca do modelo.
    final feelsLikeC = tempC + (rawFeelsLikeC - rawTempC);
    final humidityPct = consensusSlot?.humidityPct ?? rawHumidityPct;
    final windSpeedKmh = consensusSlot?.windKmh ?? rawWindSpeedKmh;
    final windGustKmh = consensusSlot?.windGustKmh ?? rawWindGustKmh;
    final windDirectionDeg =
        consensusSlot?.windDirectionDeg ?? rawWindDirectionDeg;
    final windCardinal =
        InputSanitizer.degToCardinalPt(windDirectionDeg.toDouble());

    final hourlyTimes = hourly['time'] is List
        ? (hourly['time'] as List).map((e) => e.toString()).toList(growable: false)
        : const <String>[];
    final localDatePrefix =
        '${nowBrt.year}-${nowBrt.month.toString().padLeft(2, '0')}-${nowBrt.day.toString().padLeft(2, '0')}';
    final localHourPrefix =
        '${localDatePrefix}T${nowBrt.hour.toString().padLeft(2, '0')}';
    var startIdx = hourlyTimes.indexWhere((t) => t.startsWith(localHourPrefix));
    if (startIdx < 0) startIdx = 0;

    final dailyTimes = daily['time'] is List
        ? (daily['time'] as List).map((e) => e.toString()).toList(growable: false)
        : const <String>[];
    final minTemps = <double>[];
    final maxTemps = <double>[];
    for (var i = 0; i < dailyTimes.length && i < 7; i++) {
      minTemps.add(multiNumAt(daily, 'temperature_2m_min', i, tempC));
      maxTemps.add(multiNumAt(daily, 'temperature_2m_max', i, tempC));
    }
    final globalMin =
        minTemps.isEmpty ? tempC - 4 : minTemps.reduce(math.min);
    final globalMax =
        maxTemps.isEmpty ? tempC + 4 : maxTemps.reduce(math.max);
    final span = math.max(1.0, globalMax - globalMin);

    final dailyItems = <DailyForecastItem>[];
    for (var i = 0; i < dailyTimes.length && i < 7; i++) {
      final dateStr = dailyTimes[i];
      final dt = DateTime.tryParse('${dateStr}T12:00:00');
      final dayLabel = i == 0
          ? 'Hoje'
          : (dt != null ? _shortDaysPt[dt.weekday % 7] : 'Dia');
      final minT = minTemps[i].round();
      final maxT = maxTemps[i].round();
      final rangeStart =
          (((minT - globalMin) / span) * 75).round().clamp(4, 74);
      final rangeWidth = (((maxT - minT) / span) * 75)
          .round()
          .clamp(18, math.max(18, 92 - rangeStart));
      final dotPct = i == 0
          ? (((tempC - globalMin) / span) * 75)
              .round()
              .clamp(rangeStart + 2, math.max(rangeStart + 2, rangeStart + rangeWidth - 2))
          : null;
      final dayCode = multiNumAt(daily, 'weather_code', i, 2).round();
      final dayRainProb =
          multiNum(daily, 'precipitation_probability_max', i)?.round().clamp(0, 100);
      final dayRainSum =
          (multiNumAt(daily, 'precipitation_sum', i, 0) * 10).round() / 10;
      final sunshineSec = multiNumAt(daily, 'sunshine_duration', i, -1);
      final dayWindMax =
          ((multiNumAt(daily, 'wind_speed_10m_max', i, windSpeedKmh)) * 10).round() / 10;
      final daySlots = slots
          .where((s) => s.dayOffset == i)
          .toList(growable: false);
      final dayAlertStorm = officialAlerts.any((a) {
        if (a.isExpiredAt(nowUtc)) return false;
        final matchesStorm = RegExp(
          r'tempestade|raio|descarga|granizo|chuvas intensas',
          caseSensitive: false,
        ).hasMatch('${a.event} ${a.risks.join(' ')}');
        if (!matchesStorm) return false;
        final start = a.startsAtUtc?.subtract(const Duration(hours: 3));
        final end = a.endsAtUtc?.subtract(const Duration(hours: 3));
        if (dt == null) return i == 0;
        final dayStart = DateTime(dt.year, dt.month, dt.day);
        final dayEnd = dayStart.add(const Duration(days: 1));
        if (start != null && !start.isBefore(dayEnd)) return false;
        if (end != null && end.isBefore(dayStart)) return false;
        return true;
      });
      final refined = classifyDailyCondition(
        dayCode: dayCode,
        rainProbPct: dayRainProb ?? 0,
        rainSumMm: dayRainSum,
        daySlots: daySlots,
        sunshineDurationSec: sunshineSec >= 0 ? sunshineSec : null,
        hasStormOfficialAlert: dayAlertStorm,
        liveCurrentCode: i == 0 ? currentCode : null,
        liveCurrentRainMmH: i == 0 ? currentRainMmH : null,
      );
      dailyItems.add(
        DailyForecastItem(
          dateIso: dateStr,
          dayLabel: dayLabel,
          iconName: refined.icon,
          conditionLabel: refined.label,
          cloudCoverPct: refined.cloudCoverPct,
          windMaxKmh: dayWindMax,
          rainProbPct: dayRainProb,
          rainSumMm: dayRainSum,
          minTempC: minT,
          maxTempC: maxT,
          rangeStartPct: rangeStart,
          rangeWidthPct: rangeWidth.toInt(),
          currentDotPct: dotPct?.toInt(),
        ),
      );
    }

    final todayRainMm = triResult.todayRainMm;
    final tomorrowRainMm = triResult.tomorrowRainMm;
    final uvIndex = multiNum(daily, 'uv_index_max', 0)?.round();
    final et0OpenMeteo =
        triResult.todayEt0Mm > 0 ? triResult.todayEt0Mm : et0DailyOpenMeteo;
    final visMeters = multiNum(hourly, 'visibility', startIdx);
    final visibilityKm =
        visMeters != null ? math.max(1, (visMeters / 1000).round()) : null;

    var upcomingThunder = false;
    var maxCape = 0;
    final end2h = math.min(hourlyTimes.length, startIdx + 2);
    final end4h = math.min(hourlyTimes.length, startIdx + 4);
    for (var i = startIdx; i < end4h; i++) {
      final hc = multiNumAt(hourly, 'weather_code', i, 0).round();
      // Considera trovoada iminente apenas nas proximas 2 horas (evita falso
      // aviso visual em ceu nublado quando ha previsao apenas bem mais tarde).
      if (i < end2h && hc >= 95 && hc <= 99) upcomingThunder = true;
      final cape = multiNumAt(hourly, 'cape', i, 0).round();
      if (cape > maxCape) maxCape = cape;
    }

    final isThunderNow = currentCode >= 95 && currentCode <= 99;
    // Trovoada em um unico modelo nao muda o topo, mas segue gerando atencao.
    final singleModelThunder =
        !isThunderNow && rawCurrentCode >= 95 && rawCurrentCode <= 99;
    final hasStormAlert = officialAlerts.any(
      (a) =>
          !a.isFuture &&
          RegExp(r'tempestade|raio|descarga|granizo|chuvas intensas',
                  caseSensitive: false)
              .hasMatch('${a.event} ${a.risks.join(' ')}'),
    );
    final maxRainProbToday =
        (dailyItems.isNotEmpty ? dailyItems.first.rainProbPct : null) ?? 0;
    final riskLevel = (isThunderNow || maxCape >= 1200)
        ? 'urgent'
        : (upcomingThunder ||
                singleModelThunder ||
                maxCape >= 700 ||
                (hasStormAlert && (currentRainMmH >= 0.5 || maxRainProbToday >= 55)))
            ? 'attention'
            : 'none';
    final lightningSummary = isThunderNow
        ? 'Trovoada com raios detectada agora na região.'
        : upcomingThunder
            ? 'Trovoada e raios previstos nas próximas horas.'
            : singleModelThunder
            ? 'Um dos modelos indica trovoada agora, sem consenso dos demais.'
            : maxCape >= 700
                ? 'Instabilidade atmosférica elevada (CAPE $maxCape J/kg).'
                : hasStormAlert
                    ? 'Aviso oficial de tempestade ativo para o estado.'
                    : 'Sem atividade elétrica significativa no momento.';

    final dewPointC = Psychrometrics.calculateDewPointC(tempC, humidityPct.toDouble());
    final deltaTStullC =
        Psychrometrics.calculateDeltaTStull(tempC, humidityPct.toDouble());
    final embrapa = _buildEmbrapaTelemetry(
      tempC: tempC,
      humidityPct: humidityPct,
      windKmh: windSpeedKmh,
      rainTodayMm: todayRainMm,
      et0OpenMeteo: et0OpenMeteo,
      nowUtc: nowUtc,
    );
    // OS-2026-04-R1: TriangulationReport reflete os modelos NWP reais (ECMWF/GFS/ICON),
    // sem clonar leituras Open-Meteo como se fossem leituras de estacoes.
    final triangulation = triResult.report;

    final providers = ReferenceStationsDb.officialDataSources.map((p) {
      if (p.id == 'open_meteo' || p.id == 'official_alerts') {
        return p.copyWith(status: 'online', lastSyncAt: nowUtc.toIso8601String());
      }
      return p;
    }).toList(growable: false);

    return IntegratedWeatherSnapshot(
      id: id,
      farmName: farmName,
      city: city,
      stateUf: stateUf,
      ibgeCode: ibgeCode,
      latitude: latitude,
      longitude: longitude,
      syncedAtUtc: nowUtc,
      alertsSyncedAtUtc: nowUtc,
      dataQuality: triResult.dataQuality,
      consensusLevel: triResult.consensusLevel,
      activeModelsCount: triResult.activeModelsCount,
      isFallbackProvider: false,
      elevationM: elevationM,
      forecastSource: triResult.activeModelsCount >= 2
          ? 'Open-Meteo (${triResult.activeModelsCount} modelos · CC BY 4.0)'
          : 'Open-Meteo API (CC BY 4.0)',
      currentTempC: (tempC * 10).round() / 10,
      feelsLikeC: (feelsLikeC * 10).round() / 10,
      conditionText: wmo.label,
      conditionIcon: wmo.icon,
      weatherCode: currentCode,
      isDay: isDay,
      humidityPct: humidityPct,
      dewPointC: dewPointC,
      deltaTStullC: deltaTStullC,
      pressureHpa: pressureHpa,
      windSpeedKmh: windSpeedKmh,
      windGustKmh: windGustKmh,
      windDirectionDeg: windDirectionDeg,
      windCardinal: windCardinal,
      uvIndex: uvIndex,
      visibilityKm: visibilityKm,
      todayRainMm: todayRainMm,
      tomorrowRainMm: tomorrowRainMm,
      et0Mm: et0OpenMeteo,
      sunriseTime: sunriseTime,
      sunsetTime: sunsetTime,
      highTempC: dailyItems.isNotEmpty ? dailyItems.first.maxTempC : tempC.round(),
      lowTempC: dailyItems.isNotEmpty ? dailyItems.first.minTempC : tempC.round(),
      hourlySlots: slots,
      daily: dailyItems,
      embrapa: embrapa,
      triangulation: triangulation,
      officialAlerts: officialAlerts,
      lightningRisk: LiveLightningTelemetry(
        activeNow: isThunderNow,
        upcomingSoon: upcomingThunder,
        wmoCode: currentCode,
        capeJkg: maxCape,
        currentRainMmH: currentRainMmH,
        riskLevel: riskLevel,
        summary: lightningSummary,
      ),
      providers: providers,
    );
  }

  /// Monta snapshot de contingencia a partir do fallback MET Norway 2.0.
  /// Exposto como publico para testes de contrato sem rede.
  IntegratedWeatherSnapshot buildMetNorwayFallbackSnapshot({
    required String id,
    required MetNorwayParsedForecast parsed,
    required String farmName,
    required String city,
    required String stateUf,
    required double latitude,
    required double longitude,
    required List<OfficialCivilDefenseAlert> officialAlerts,
    required DateTime nowUtc,
    String? ibgeCode,
  }) {
    final nowBrt = nowUtc.subtract(const Duration(hours: 3));
    final isDay = !AlertTimeParser.isHourNightTime(nowBrt.hour);
    final currentCode = parsed.hourlySlots.isNotEmpty
        ? parsed.hourlySlots.first.weatherCode
        : (parsed.cloudCoverPct >= 80 ? 3 : 2);
    final wmo = mapWmoCode(currentCode, isNight: !isDay);
    final deltaT = Psychrometrics.calculateDeltaTStull(
      parsed.currentTempC,
      parsed.humidityPct.toDouble(),
    );
    final windCardinal =
        InputSanitizer.degToCardinalPt(parsed.windDirectionDeg.toDouble());

    final dailyItems = <DailyForecastItem>[];
    final todayWeekday = nowBrt.weekday % 7;
    for (var dayOffset = 0; dayOffset < 5; dayOffset++) {
      final daySlots = parsed.hourlySlots
          .where((s) => s.dayOffset == dayOffset)
          .toList(growable: false);
      if (daySlots.isEmpty) continue;
      final minT = daySlots.map((s) => s.tempC).reduce(math.min).round();
      final maxT = daySlots.map((s) => s.tempC).reduce(math.max).round();
      final rainSum =
          (daySlots.fold<double>(0.0, (a, s) => a + s.rainMm) * 10).round() / 10;
      final maxWind = daySlots.map((s) => s.windKmh).reduce(math.max);
      final dayDt = nowBrt.add(Duration(days: dayOffset));
      final dateIso =
          '${dayDt.year}-${dayDt.month.toString().padLeft(2, '0')}-${dayDt.day.toString().padLeft(2, '0')}';
      dailyItems.add(
        DailyForecastItem(
          dateIso: dateIso,
          dayLabel: dayOffset == 0
              ? 'Hoje'
              : _shortDaysPt[(todayWeekday + dayOffset) % 7],
          iconName: rainSum >= 1.0 ? 'cloudRain' : wmo.icon,
          conditionLabel: rainSum >= 1.0 ? 'Chuva prevista' : wmo.label,
          cloudCoverPct: parsed.cloudCoverPct,
          windMaxKmh: maxWind,
          rainProbPct: null,
          rainSumMm: rainSum,
          minTempC: minT,
          maxTempC: maxT,
          rangeStartPct: 12,
          rangeWidthPct: 60,
          currentDotPct: dayOffset == 0 ? 45 : null,
        ),
      );
    }

    final et0Estimate =
        ((Psychrometrics.calculateVpdKpa(parsed.currentTempC, parsed.humidityPct.toDouble()) *
                    2.6 +
                1.2) *
            10)
            .round() /
        10;
    final embrapa = _buildEmbrapaTelemetry(
      tempC: parsed.currentTempC,
      humidityPct: parsed.humidityPct,
      windKmh: parsed.windSpeedKmh,
      rainTodayMm: parsed.todayRainMm,
      et0OpenMeteo: et0Estimate,
      nowUtc: nowUtc,
    );

    final quality = WeatherTriangulationService.evaluateDataQuality(
      syncedAtUtc: nowUtc,
      modelUpdatedAtUtc: parsed.modelUpdatedAtUtc,
      nowUtc: nowUtc,
      activeModelsCount: 1,
      isFallbackProvider: true,
      hasHighDivergence: false,
      hasHourlyData: parsed.hourlySlots.isNotEmpty,
    );

    return IntegratedWeatherSnapshot(
      id: id,
      farmName: farmName,
      city: city,
      stateUf: stateUf,
      ibgeCode: ibgeCode,
      latitude: latitude,
      longitude: longitude,
      syncedAtUtc: nowUtc,
      alertsSyncedAtUtc: nowUtc,
      modelUpdatedAtUtc: parsed.modelUpdatedAtUtc,
      dataQuality: quality,
      consensusLevel: TriangulationConsensusLevel.singleSource,
      activeModelsCount: 1,
      isFallbackProvider: true,
      elevationM: parsed.elevationM,
      forecastSource: 'MET Norway (Fallback · CC BY 4.0)',
      currentTempC: parsed.currentTempC,
      feelsLikeC: parsed.currentTempC,
      conditionText: wmo.label,
      conditionIcon: wmo.icon,
      weatherCode: currentCode,
      isDay: isDay,
      humidityPct: parsed.humidityPct,
      dewPointC: parsed.dewPointC,
      deltaTStullC: deltaT,
      pressureHpa: parsed.pressureHpa,
      windSpeedKmh: parsed.windSpeedKmh,
      windGustKmh: parsed.windSpeedKmh,
      windDirectionDeg: parsed.windDirectionDeg,
      windCardinal: windCardinal,
      uvIndex: null,
      visibilityKm: null,
      todayRainMm: parsed.todayRainMm,
      tomorrowRainMm: parsed.tomorrowRainMm,
      et0Mm: et0Estimate,
      sunriseTime: '05:30',
      sunsetTime: '18:15',
      highTempC:
          dailyItems.isNotEmpty ? dailyItems.first.maxTempC : parsed.currentTempC.round(),
      lowTempC:
          dailyItems.isNotEmpty ? dailyItems.first.minTempC : parsed.currentTempC.round(),
      hourlySlots: parsed.hourlySlots,
      daily: dailyItems,
      embrapa: embrapa,
      triangulation: TriangulationReport(
        confidencePct: 65,
        tempSpreadC: 0,
        triangulatedTempC: parsed.currentTempC,
        triangulatedHumidityPct: parsed.humidityPct,
        triangulatedWindKmh: parsed.windSpeedKmh,
        triangulatedRainMm: parsed.todayRainMm,
        triangulatedPressureHpa: parsed.pressureHpa,
        methodLabel:
            'Contingência MET Norway Locationforecast 2.0 (horário até ~48h; sem rajadas)',
        sources: [
          TriangulationSourceWeight(
            id: 'met_norway_fallback',
            name: 'MET Norway 2.0 (Fallback)',
            weightPct: 100,
            tempC: parsed.currentTempC,
            humidityPct: parsed.humidityPct,
            windKmh: parsed.windSpeedKmh,
            rainMm: parsed.todayRainMm,
            status: 'live',
          ),
        ],
      ),
      officialAlerts: officialAlerts,
      lightningRisk: const LiveLightningTelemetry(
        activeNow: false,
        upcomingSoon: false,
        wmoCode: 2,
        capeJkg: 0,
        currentRainMmH: 0,
        riskLevel: 'none',
        summary: 'Modo contingência MET Norway (sem telemetria CAPE).',
      ),
      providers: ReferenceStationsDb.officialDataSources,
    );
  }

  Future<CachedResource<LiveRadarTimeline>> getRainViewerTimeline({
    bool forceRefresh = false,
  }) async {
    final now = DateTime.now().toUtc();
    final ttl = CachePolicies.effectiveRainViewerTtl(
      dataSaver: _isDataSaverActive(),
    );

    final cached = _memoryRadarTimeline ??
        await _readRadarTimelineFromDb();
    if (cached != null) _memoryRadarTimeline = cached;

    if (!forceRefresh &&
        cached != null &&
        now.difference(cached.fetchedAtUtc) < ttl) {
      return CachedResource(
        data: cached,
        origin: DataOrigin.cache,
        fetchedAtUtc: cached.fetchedAtUtc,
        validUntilUtc: cached.fetchedAtUtc.add(ttl),
      );
    }

    if (!_isOnline()) {
      return CachedResource(
        data: cached,
        origin: cached != null ? DataOrigin.staleCache : DataOrigin.unavailable,
        fetchedAtUtc: cached?.fetchedAtUtc,
        validUntilUtc: cached?.fetchedAtUtc.add(ttl),
        lastError: const AppFailure(
          kind: AppFailureKind.offline,
          message: 'Sem conexão para atualizar o radar RainViewer.',
        ),
      );
    }

    final res = await _rainViewer.fetchTimeline();
    if (res is Success<LiveRadarTimeline>) {
      _memoryRadarTimeline = res.value;
      await _db.preferencesDao.upsertEntry(
        scope: 'cache',
        key: 'rainviewer_timeline_v1',
        valueJson: jsonEncode(res.value.toJson()),
      );
      return CachedResource(
        data: res.value,
        origin: DataOrigin.live,
        fetchedAtUtc: res.value.fetchedAtUtc,
        validUntilUtc: res.value.fetchedAtUtc.add(ttl),
      );
    }

    return CachedResource(
      data: cached,
      origin: cached != null ? DataOrigin.staleCache : DataOrigin.unavailable,
      fetchedAtUtc: cached?.fetchedAtUtc,
      lastError: (res as Failure<LiveRadarTimeline>).error,
    );
  }

  Future<CachedResource<SpatialWeatherGrid>> getSpatialGrid({
    required SpatialBounds bounds,
    bool forceRefresh = false,
  }) async {
    final ecoMode = _isDataSaverActive();
    final rows = ecoMode ? 3 : 5;
    final key =
        'grid_${bounds.minLat.toStringAsFixed(1)}_${bounds.maxLat.toStringAsFixed(1)}_'
        '${bounds.minLon.toStringAsFixed(1)}_${bounds.maxLon.toStringAsFixed(1)}_${rows}x$rows';
    final ttl = CachePolicies.effectiveSpatialGridTtl(dataSaver: ecoMode);
    final now = DateTime.now().toUtc();

    final cached = _memoryGrids[key] ?? await _readGridFromDb(key);
    if (cached != null) _memoryGrids[key] = cached;

    if (!forceRefresh &&
        cached != null &&
        now.difference(cached.syncedAtUtc) < ttl) {
      return CachedResource(
        data: cached,
        origin: DataOrigin.cache,
        fetchedAtUtc: cached.syncedAtUtc,
        validUntilUtc: cached.syncedAtUtc.add(ttl),
      );
    }

    if (!_isOnline()) {
      return CachedResource(
        data: cached,
        origin: cached != null ? DataOrigin.staleCache : DataOrigin.unavailable,
        fetchedAtUtc: cached?.syncedAtUtc,
        lastError: const AppFailure(
          kind: AppFailureKind.offline,
          message: 'Sem conexão para baixar grade espacial.',
        ),
      );
    }

    final res = await _openMeteo.fetchSpatialGrid(bounds: bounds, ecoMode: ecoMode);
    if (res is Success<SpatialWeatherGrid>) {
      _memoryGrids[key] = res.value;
      await _db.preferencesDao.upsertEntry(
        scope: 'cache',
        key: key,
        valueJson: jsonEncode(res.value.toJson()),
      );
      return CachedResource(
        data: res.value,
        origin: DataOrigin.live,
        fetchedAtUtc: res.value.syncedAtUtc,
        validUntilUtc: res.value.syncedAtUtc.add(ttl),
      );
    }

    return CachedResource(
      data: cached,
      origin: cached != null ? DataOrigin.staleCache : DataOrigin.unavailable,
      fetchedAtUtc: cached?.syncedAtUtc,
      lastError: (res as Failure<SpatialWeatherGrid>).error,
    );
  }

  /// Registra relato de chuva append-only (sem horario fixo `"14:32"` — Q4/Q6).
  Future<RainReportModel> submitRainReport({
    required String accountId,
    required String locationId,
    required bool didRain,
    double? volumeMm,
    DateTime? measuredAtUtc,
  }) async {
    final now = DateTime.now().toUtc();
    final measured = measuredAtUtc?.toUtc() ?? now;
    final clientUuid = _uuid.v4();
    final report = RainReportModel(
      clientUuid: clientUuid,
      accountId: accountId,
      locationId: locationId,
      didRain: didRain,
      volumeMm: volumeMm,
      measuredAtUtc: measured,
      createdAtUtc: now,
      syncStatus: accountId == 'guest' ? 'local' : 'pending',
    );

    await _db.transaction(() async {
      await _db.rainReportsDao.insertReport(
        RainReportsTableCompanion.insert(
          clientUuid: report.clientUuid,
          accountId: report.accountId,
          locationId: report.locationId,
          didRain: report.didRain,
          volumeMm: Value(report.volumeMm),
          measuredAtUtc: report.measuredAtUtc,
          createdAtUtc: report.createdAtUtc,
          syncStatus: Value(report.syncStatus),
        ),
      );

      if (accountId != 'guest') {
        await _outbox.enqueueUpsert(
          accountId: accountId,
          aggregateType: 'rain_report',
          aggregateId: clientUuid,
          collectionPath: 'rain_submissions',
          documentId: '${accountId}_rain_$clientUuid',
          payload: report.toFirestorePayload(uid: accountId),
        );
      }
    });

    return report;
  }

  Stream<List<RainReportsTableData>> watchRainReports(String accountId) {
    return _db.rainReportsDao.watchForAccount(accountId);
  }

  EmbrapaAgritempoTelemetry _buildEmbrapaTelemetry({
    required double tempC,
    required int humidityPct,
    required double windKmh,
    required double rainTodayMm,
    required double et0OpenMeteo,
    required DateTime nowUtc,
  }) {
    // OS-2026-04-R1: usa ET0 FAO-56 diretamente do modelo sem adulteracao por VPD.
    // `soilMoisturePct` mantido apenas por retrocompatibilidade de schema e NAO e
    // usado para vetar irrigacao (nao existe calibracao de textura/solo local).
    final et0Direct = (et0OpenMeteo * 10).round() / 10;
    final waterBalance = ((rainTodayMm - et0Direct) * 10).round() / 10;
    final driftRisk = (windKmh > 15 || humidityPct < 45)
        ? 'Alto'
        : (windKmh > 10 || humidityPct < 55)
            ? 'Moderado'
            : 'Baixo';
    final summary = waterBalance < -1.5
        ? 'Demanda atmosférica estimada de ${et0Direct.toStringAsFixed(1)} mm (modelo NWP).'
        : 'Chuva prevista cobre a demanda evaporativa de referência ($et0Direct mm).';

    return EmbrapaAgritempoTelemetry(
      et0PenmanMm: et0Direct,
      waterBalanceMm: waterBalance,
      soilMoisturePct: 0,
      driftRiskLabel: driftRisk,
      agronomicSummary: summary,
      updatedAtIso: nowUtc.toIso8601String(),
    );
  }

  static ({String icon, String label}) mapWmoCode(
    int code, {
    required bool isNight,
  }) {
    if (code == 0 || code == 1) {
      return (icon: isNight ? 'moon' : 'sun', label: 'Céu limpo');
    }
    if (code == 2) {
      return (
        icon: isNight ? 'cloudMoon' : 'cloudSun',
        label: 'Parcialmente nublado',
      );
    }
    if (code == 3) return (icon: 'cloud', label: 'Nublado');
    if (code == 45 || code == 48) return (icon: 'cloud', label: 'Neblina');
    if (code >= 51 && code <= 57) return (icon: 'cloudRain', label: 'Garoa');
    if (code >= 61 && code <= 67) {
      return (
        icon: 'cloudRain',
        label: code >= 65 ? 'Chuva forte' : 'Chuva moderada',
      );
    }
    if (code >= 80 && code <= 86) {
      return (
        icon: 'cloudRain',
        label: code >= 82 ? 'Chuva forte' : 'Pancadas de chuva',
      );
    }
    if (code >= 95 && code <= 99) {
      return (icon: 'cloudLightning', label: 'Trovoada / Tempestade');
    }
    return (icon: isNight ? 'cloudMoon' : 'cloudSun', label: 'Nublado');
  }

  /// Classificacao fina diaria para os 7 dias combinando TODAS as variaveis e
  /// fontes disponiveis: WMO diario + WMO horario diurno + volume/probabilidade
  /// de chuva + cobertura de nuvens (`cloud_cover`) + insolacao (`sunshine_duration`)
  /// + alertas oficiais INMET/Defesa Civil + telemetria atual (no dia 0).
  static ({String icon, String label, int cloudCoverPct}) classifyDailyCondition({
    required int dayCode,
    required int rainProbPct,
    required double rainSumMm,
    required List<HourlyWeatherSlot> daySlots,
    double? sunshineDurationSec,
    bool hasStormOfficialAlert = false,
    int? liveCurrentCode,
    double? liveCurrentRainMmH,
  }) {
    final daytimeSlots = daySlots
        .where((s) => s.hour24 >= 6 && s.hour24 <= 18)
        .toList(growable: false);
    final refSlots = daytimeSlots.isNotEmpty ? daytimeSlots : daySlots;

    final hasHourlyThunder = daySlots.any((s) => s.weatherCode >= 95 && s.weatherCode <= 99);
    final hasDaytimeFog = refSlots.any((s) => s.weatherCode == 45 || s.weatherCode == 48);
    final rainSlotsCount = daySlots
        .where((s) => s.rainMm >= 0.4 || (s.weatherCode >= 51 && s.weatherCode <= 86))
        .length;
    var peakHourlyRainMm = liveCurrentRainMmH ?? 0.0;
    for (final s in daySlots) {
      if (s.rainMm > peakHourlyRainMm) peakHourlyRainMm = s.rainMm;
    }

    final validClouds = refSlots
        .where((s) => s.cloudCoverPct >= 0)
        .map((s) => s.cloudCoverPct)
        .toList(growable: false);
    final avgCloudCover = validClouds.isNotEmpty
        ? (validClouds.reduce((a, b) => a + b) / validClouds.length).round()
        : (dayCode == 0
            ? 10
            : dayCode == 1
                ? 25
                : dayCode == 2
                    ? 55
                    : dayCode == 3
                        ? 85
                        : 70);

    // Razao de sol real (insolacao diaria / ~12h de fotoperiodo tropical)
    final sunRatio = sunshineDurationSec != null && sunshineDurationSec >= 0
        ? (sunshineDurationSec / 43200.0).clamp(0.0, 1.0)
        : null;

    // 1. Tempestade / Trovoada (apenas com sinal real de trovoada ou alerta + chuva relevante)
    final isStorm = hasHourlyThunder ||
        (dayCode >= 95 && dayCode <= 99) ||
        (liveCurrentCode != null && liveCurrentCode >= 95 && liveCurrentCode <= 99) ||
        (hasStormOfficialAlert && (rainSumMm >= 8.0 || rainProbPct >= 65));
    if (isStorm) {
      return (
        icon: 'cloudLightning',
        label: 'Tempestade',
        cloudCoverPct: math.max(avgCloudCover, 80),
      );
    }

    // 2. Chuva (volume real, pancadas ou probabilidade alta acompanhada de precipitacao)
    final isStrongRain = rainSumMm >= 18.0 || peakHourlyRainMm >= 6.0;
    final isModerateRain = rainSumMm >= 3.5 ||
        peakHourlyRainMm >= 1.8 ||
        (rainProbPct >= 68 && (rainSumMm >= 0.6 || rainSlotsCount >= 2));
    final isIsolatedRain = rainSumMm >= 0.8 ||
        peakHourlyRainMm >= 0.6 ||
        (rainSlotsCount >= 2 && rainProbPct >= 48) ||
        (dayCode >= 51 && dayCode <= 86 && (rainSumMm >= 0.4 || rainProbPct >= 50));

    if (isStrongRain) {
      return (icon: 'cloudRain', label: 'Chuva forte', cloudCoverPct: math.max(avgCloudCover, 80));
    }
    if (isModerateRain) {
      return (icon: 'cloudRain', label: 'Chuva', cloudCoverPct: math.max(avgCloudCover, 72));
    }
    if (isIsolatedRain) {
      return (icon: 'cloudRain', label: 'Chuva isolada', cloudCoverPct: math.max(avgCloudCover, 58));
    }

    // 3. Neblina / Nevoeiro
    if ((dayCode == 45 || dayCode == 48 || hasDaytimeFog) && rainSumMm < 0.8) {
      return (icon: 'fog', label: 'Neblina', cloudCoverPct: math.max(avgCloudCover, 68));
    }

    // 4. Nublado vs Sol entre nuvens vs Ensolarado (usando cloud_cover + sunshine_duration)
    final isOvercast = (validClouds.isNotEmpty && avgCloudCover >= 76) ||
        (sunRatio != null && sunRatio < 0.28) ||
        (validClouds.isEmpty && dayCode == 3);
    if (isOvercast) {
      return (icon: 'cloud', label: 'Nublado', cloudCoverPct: math.max(avgCloudCover, 78));
    }

    final isPartlyCloudy = (validClouds.isNotEmpty && avgCloudCover >= 28) ||
        (sunRatio != null && sunRatio < 0.72) ||
        rainProbPct >= 35 ||
        dayCode == 2;
    if (isPartlyCloudy) {
      return (icon: 'cloudSun', label: 'Sol entre nuvens', cloudCoverPct: avgCloudCover);
    }

    return (icon: 'sun', label: 'Ensolarado', cloudCoverPct: avgCloudCover);
  }

  Future<_CachedSnapshotEntry?> _readSnapshotFromDb(String id) async {
    final row = await _db.weatherDao.getById(id);
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.payloadJson);
      if (decoded is Map<String, dynamic>) {
        return _CachedSnapshotEntry(
          snapshot: IntegratedWeatherSnapshot.fromJson(decoded),
          fetchedAtUtc: row.fetchedAtUtc,
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> _persistSnapshot({
    required String accountId,
    required String locationId,
    required IntegratedWeatherSnapshot snapshot,
    required DateTime validUntilUtc,
  }) {
    return _db.weatherDao.upsertSnapshot(
      WeatherSnapshotsTableCompanion.insert(
        id: snapshot.id,
        accountId: accountId,
        locationId: locationId,
        latitudeRounded: (snapshot.latitude * 100).round() / 100,
        longitudeRounded: (snapshot.longitude * 100).round() / 100,
        sourceName: snapshot.forecastSource,
        fetchedAtUtc: snapshot.syncedAtUtc,
        validUntilUtc: validUntilUtc,
        payloadJson: jsonEncode(snapshot.toJson()),
      ),
    );
  }

  Future<LiveRadarTimeline?> _readRadarTimelineFromDb() async {
    final row = await _db.preferencesDao.getEntry('cache', 'rainviewer_timeline_v1');
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.valueJson);
      if (decoded is Map<String, dynamic>) {
        return LiveRadarTimeline.fromJson(decoded);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<SpatialWeatherGrid?> _readGridFromDb(String key) async {
    final row = await _db.preferencesDao.getEntry('cache', key);
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.valueJson);
      if (decoded is Map<String, dynamic>) {
        return SpatialWeatherGrid.fromJson(decoded);
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}

class _CachedSnapshotEntry {
  const _CachedSnapshotEntry({
    required this.snapshot,
    required this.fetchedAtUtc,
  });

  final IntegratedWeatherSnapshot snapshot;
  final DateTime fetchedAtUtc;
}
