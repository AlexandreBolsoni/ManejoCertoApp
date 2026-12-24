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
import '../datasources/remote/open_meteo_datasource.dart';
import '../datasources/remote/rainviewer_datasource.dart';
import '../local/app_database.dart';
import '../models/alert_models.dart';
import '../models/weather_models.dart';
import '../sync/outbox_sync_coordinator.dart';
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
      if (sameUf && age < forecastTtl) {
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
    final forecastRes = await _openMeteo.fetchForecast(
      latitude: latitude,
      longitude: longitude,
    );

    if (forecastRes is Failure<Map<String, dynamic>>) {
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

    double numAt(Object? list, int idx, double fallback) {
      if (list is! List || idx < 0 || idx >= list.length) return fallback;
      return InputSanitizer.parseDouble(list[idx]) ?? fallback;
    }

    String strAt(Object? list, int idx, String fallback) {
      if (list is! List || idx < 0 || idx >= list.length) return fallback;
      return list[idx]?.toString() ?? fallback;
    }

    String extractClock(String iso, String fallback) {
      final parts = iso.split('T');
      if (parts.length < 2 || parts[1].length < 5) return fallback;
      return parts[1].substring(0, 5);
    }

    final tempC = InputSanitizer.parseDouble(current['temperature_2m']) ?? 0;
    final feelsLikeC =
        InputSanitizer.parseDouble(current['apparent_temperature']) ?? tempC;
    final humidityPct =
        (InputSanitizer.parseInt(current['relative_humidity_2m']) ?? 0)
            .clamp(0, 100);
    final pressureHpa =
        InputSanitizer.parseInt(current['surface_pressure']) ?? 1013;
    final windSpeedKmh =
        ((InputSanitizer.parseDouble(current['wind_speed_10m']) ?? 0) * 10)
                .round() /
            10;
    final windGustKmh =
        ((InputSanitizer.parseDouble(current['wind_gusts_10m']) ?? windSpeedKmh) *
                    10)
                .round() /
            10;
    final windDirectionDeg =
        InputSanitizer.parseInt(current['wind_direction_10m']) ?? 0;
    final windCardinal =
        InputSanitizer.degToCardinalPt(windDirectionDeg.toDouble());
    final currentCode = InputSanitizer.parseInt(current['weather_code']) ?? 2;
    final currentRainMmH =
        ((InputSanitizer.parseDouble(current['precipitation']) ?? 0) * 10)
                .round() /
            10;

    final sunriseTime = extractClock(strAt(daily['sunrise'], 0, ''), '05:30');
    final sunsetTime = extractClock(strAt(daily['sunset'], 0, ''), '18:15');
    final nowBrt = nowUtc.subtract(const Duration(hours: 3));
    final isDay = current['is_day'] != null
        ? (InputSanitizer.parseInt(current['is_day']) ?? 1) == 1
        : !AlertTimeParser.isHourNightTime(
            nowBrt.hour,
            sunriseTime: sunriseTime,
            sunsetTime: sunsetTime,
          );
    final wmo = mapWmoCode(currentCode, isNight: !isDay);

    final hourlyTimes = hourly['time'] is List
        ? (hourly['time'] as List).map((e) => e.toString()).toList(growable: false)
        : const <String>[];
    final localDatePrefix =
        '${nowBrt.year}-${nowBrt.month.toString().padLeft(2, '0')}-${nowBrt.day.toString().padLeft(2, '0')}';
    final localHourPrefix =
        '${localDatePrefix}T${nowBrt.hour.toString().padLeft(2, '0')}';
    var startIdx = hourlyTimes.indexWhere((t) => t.startsWith(localHourPrefix));
    if (startIdx < 0) startIdx = 0;

    final todayDateUtc = DateTime.tryParse('${localDatePrefix}T00:00:00Z');
    final slots = <HourlyWeatherSlot>[];
    for (var i = startIdx; i < hourlyTimes.length; i++) {
      final iso = hourlyTimes[i];
      final datePart = iso.length >= 10 ? iso.substring(0, 10) : localDatePrefix;
      final hourPart =
          iso.length >= 13 ? InputSanitizer.parseInt(iso.substring(11, 13)) : null;
      final slotDate = DateTime.tryParse('${datePart}T00:00:00Z');
      final dayOffset = (slotDate != null && todayDateUtc != null)
          ? math.max(0, slotDate.difference(todayDateUtc).inDays)
          : (i - startIdx) ~/ 24;
      final h24 = hourPart ?? (nowBrt.hour + (i - startIdx)) % 24;
      final slotIsNight = (hourly['is_day'] is List && i < (hourly['is_day'] as List).length)
          ? (InputSanitizer.parseInt((hourly['is_day'] as List)[i]) ?? 1) == 0
          : AlertTimeParser.isHourNightTime(
              h24,
              sunriseTime: sunriseTime,
              sunsetTime: sunsetTime,
            );
      slots.add(
        HourlyWeatherSlot(
          isoTime: iso,
          hour24: h24,
          dayOffset: dayOffset,
          tempC: (numAt(hourly['temperature_2m'], i, tempC) * 10).round() / 10,
          humidityPct:
              numAt(hourly['relative_humidity_2m'], i, humidityPct.toDouble())
                  .round()
                  .clamp(0, 100),
          rainMm: (numAt(hourly['precipitation'], i, 0) * 10).round() / 10,
          rainProbPct:
              numAt(hourly['precipitation_probability'], i, 0).round().clamp(0, 100),
          windKmh: (numAt(hourly['wind_speed_10m'], i, windSpeedKmh) * 10).round() /
              10,
          weatherCode: numAt(hourly['weather_code'], i, 2).round(),
          isNight: slotIsNight,
          cloudCoverPct: numAt(hourly['cloud_cover'], i, -1).round().clamp(-1, 100),
        ),
      );
    }

    final dailyTimes = daily['time'] is List
        ? (daily['time'] as List).map((e) => e.toString()).toList(growable: false)
        : const <String>[];
    final minTemps = <double>[];
    final maxTemps = <double>[];
    for (var i = 0; i < dailyTimes.length && i < 7; i++) {
      minTemps.add(numAt(daily['temperature_2m_min'], i, tempC));
      maxTemps.add(numAt(daily['temperature_2m_max'], i, tempC));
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
      final dayCode = numAt(daily['weather_code'], i, 2).round();
      final dayRainProb =
          numAt(daily['precipitation_probability_max'], i, 0).round().clamp(0, 100);
      final dayRainSum = (numAt(daily['precipitation_sum'], i, 0) * 10).round() / 10;
      final sunshineSec = numAt(daily['sunshine_duration'], i, -1);
      final dayWindMax =
          ((numAt(daily['wind_speed_10m_max'], i, windSpeedKmh)) * 10).round() / 10;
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
        rainProbPct: dayRainProb,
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

    final todayRainMm = (numAt(daily['precipitation_sum'], 0, 0) * 10).round() / 10;
    final tomorrowRainMm =
        (numAt(daily['precipitation_sum'], 1, 0) * 10).round() / 10;
    final uvIndex = numAt(daily['uv_index_max'], 0, 0).round();
    final et0OpenMeteo =
        (numAt(daily['et0_fao_evapotranspiration'], 0, 0) * 10).round() / 10;
    final visMeters = numAt(hourly['visibility'], startIdx, 10000);
    final visibilityKm = math.max(1, (visMeters / 1000).round());

    var upcomingThunder = false;
    var maxCape = 0;
    final end2h = math.min(hourlyTimes.length, startIdx + 2);
    final end4h = math.min(hourlyTimes.length, startIdx + 4);
    for (var i = startIdx; i < end4h; i++) {
      final hc = numAt(hourly['weather_code'], i, 0).round();
      // Considera trovoada iminente apenas nas proximas 2 horas (evita falso
      // aviso visual em ceu nublado quando ha previsao apenas bem mais tarde).
      if (i < end2h && hc >= 95 && hc <= 99) upcomingThunder = true;
      final cape = numAt(hourly['cape'], i, 0).round();
      if (cape > maxCape) maxCape = cape;
    }

    final isThunderNow = currentCode >= 95 && currentCode <= 99;
    final hasStormAlert = officialAlerts.any(
      (a) =>
          !a.isFuture &&
          RegExp(r'tempestade|raio|descarga|granizo|chuvas intensas',
                  caseSensitive: false)
              .hasMatch('${a.event} ${a.risks.join(' ')}'),
    );
    final maxRainProbToday = dailyItems.isNotEmpty ? dailyItems.first.rainProbPct : 0;
    final riskLevel = (isThunderNow || maxCape >= 1200)
        ? 'urgent'
        : (upcomingThunder ||
                maxCape >= 700 ||
                (hasStormAlert && (currentRainMmH >= 0.5 || maxRainProbToday >= 55)))
            ? 'attention'
            : 'none';
    final lightningSummary = isThunderNow
        ? 'Trovoada com raios detectada agora na região.'
        : upcomingThunder
            ? 'Trovoada e raios previstos nas próximas horas.'
            : maxCape >= 700
                ? 'Instabilidade atmosférica elevada (CAPE $maxCape J/kg).'
                : hasStormAlert
                    ? 'Aviso oficial de tempestade ativo para o estado.'
                    : 'Sem atividade elétrica significativa no momento.';

    final dewPointC = Psychrometrics.calculateDewPointC(tempC, humidityPct.toDouble());
    final deltaTStullC =
        Psychrometrics.calculateDeltaTStull(tempC, humidityPct.toDouble());
    final nearbyStations = resolveNearbyInmetStations(
      latitude: latitude,
      longitude: longitude,
      liveTemp: tempC,
      liveHumidity: humidityPct,
      livePressure: pressureHpa,
      liveWind: windSpeedKmh,
      limit: 5,
    );
    final closestInmet = nearbyStations.first;
    final anaHydro = resolveAnaHydroStation(city, rain24hMm: todayRainMm);
    final embrapa = _buildEmbrapaTelemetry(
      tempC: tempC,
      humidityPct: humidityPct,
      windKmh: windSpeedKmh,
      rainTodayMm: todayRainMm,
      et0OpenMeteo: et0OpenMeteo,
      nowUtc: nowUtc,
    );
    final triangulation = _computeIdwTriangulation(
      latitude: latitude,
      longitude: longitude,
      openMeteoTemp: tempC,
      openMeteoHumidity: humidityPct,
      openMeteoWind: windSpeedKmh,
      openMeteoRain: todayRainMm,
      openMeteoPressure: pressureHpa,
      inmet: closestInmet,
      ana: anaHydro,
    );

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
      forecastSource: 'Open-Meteo API',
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
      et0Mm: embrapa.et0PenmanMm,
      sunriseTime: sunriseTime,
      sunsetTime: sunsetTime,
      highTempC: dailyItems.isNotEmpty ? dailyItems.first.maxTempC : tempC.round(),
      lowTempC: dailyItems.isNotEmpty ? dailyItems.first.minTempC : tempC.round(),
      hourlySlots: slots,
      daily: dailyItems,
      inmetStation: closestInmet,
      nearbyStations: nearbyStations,
      anaHydro: anaHydro,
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

  List<InmetStationTelemetry> resolveNearbyInmetStations({
    required double latitude,
    required double longitude,
    double? liveTemp,
    int? liveHumidity,
    int? livePressure,
    double? liveWind,
    int limit = 3,
  }) {
    final mapped = ReferenceStationsDb.inmetStations.map((st) {
      final dist = InputSanitizer.haversineKm(
        latitude,
        longitude,
        st.latitude,
        st.longitude,
      );
      final t = liveTemp ?? st.temperatureC;
      final h = liveHumidity ?? st.humidityPct;
      return st.copyWith(
        distanceKm: dist,
        temperatureC: (t * 10).round() / 10,
        humidityPct: h,
        dewPointC: Psychrometrics.calculateDewPointC(t, h.toDouble()),
        pressureHpa: livePressure ?? st.pressureHpa,
        windSpeedKmh: liveWind != null ? (liveWind * 10).round() / 10 : st.windSpeedKmh,
        measuredAt: 'Referência ${st.stationCode} · $dist km',
      );
    }).toList()
      ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

    return mapped.take(limit).toList(growable: false);
  }

  AnaHydroStationTelemetry resolveAnaHydroStation(
    String city, {
    double? rain24hMm,
  }) {
    final lower = city.toLowerCase();
    const db = ReferenceStationsDb.anaStationsByCode;
    final base = (lower.contains('mateus') ||
            lower.contains('concei') ||
            lower.contains('pinheiros'))
        ? db['56980000']!
        : (lower.contains('colatina') || lower.contains('maril'))
            ? db['56992000']!
            : (lower.contains('linhares') ||
                    lower.contains('aracruz') ||
                    lower.contains('sooretama'))
                ? db['56994500']!
                : db['56990805']!;
    return rain24hMm != null
        ? base.copyWith(accumulatedRain24hMm: (rain24hMm * 10).round() / 10)
        : base;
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
    final vpdKpa = Psychrometrics.calculateVpdKpa(tempC, humidityPct.toDouble());
    final et0Calc =
        ((et0OpenMeteo * 0.7 + (vpdKpa * 2.4 + 1.1) * 0.3) * 10).round() / 10;
    final waterBalance = ((rainTodayMm - et0Calc) * 10).round() / 10;
    final soilMoisture =
        (48 + waterBalance * 2.5 + humidityPct * 0.18).round().clamp(24, 94);
    final driftRisk = (windKmh > 14 || humidityPct < 45)
        ? 'Alto'
        : (windKmh > 9 || humidityPct < 55)
            ? 'Moderado'
            : 'Baixo';
    final summary = waterBalance < -1.5
        ? 'Déficit hídrico estimado de ${waterBalance.abs()} mm (ET₀ $et0Calc mm).'
        : 'Balanço hídrico estimado positivo (+$waterBalance mm).';

    return EmbrapaAgritempoTelemetry(
      et0PenmanMm: et0Calc,
      waterBalanceMm: waterBalance,
      soilMoisturePct: soilMoisture,
      driftRiskLabel: driftRisk,
      agronomicSummary: summary,
      updatedAtIso: nowUtc.toIso8601String(),
    );
  }

  TriangulationReport _computeIdwTriangulation({
    required double latitude,
    required double longitude,
    required double openMeteoTemp,
    required int openMeteoHumidity,
    required double openMeteoWind,
    required double openMeteoRain,
    required int openMeteoPressure,
    required InmetStationTelemetry inmet,
    required AnaHydroStationTelemetry ana,
  }) {
    final ifesDist = InputSanitizer.haversineKm(
      latitude,
      longitude,
      ReferenceStationsDb.ifesSantaTeresaLat,
      ReferenceStationsDb.ifesSantaTeresaLon,
    );
    const wOpenRaw = 0.55;
    final wInmetRaw = 1 / math.pow(math.max(1.0, inmet.distanceKm) + 4, 1.25);
    const wAnaRaw = 0.06;
    final total = wOpenRaw + wInmetRaw + wAnaRaw;

    final wOpen = wOpenRaw / total;
    final wInmet = wInmetRaw / total;
    final wAna = wAnaRaw / total;

    final triTemp =
        ((openMeteoTemp * (wOpen + wAna) + inmet.temperatureC * wInmet) * 10)
                .round() /
            10;
    final triHum =
        (openMeteoHumidity * (wOpen + wAna) + inmet.humidityPct * wInmet).round();
    final triWind =
        ((openMeteoWind * (wOpen + wAna) + inmet.windSpeedKmh * wInmet) * 10)
                .round() /
            10;
    final triRain = ((openMeteoRain * wOpen +
                    inmet.rain24hMm * wInmet +
                    ana.accumulatedRain24hMm * wAna) *
                10)
            .round() /
        10;
    final triPress =
        (openMeteoPressure * (wOpen + wAna) + inmet.pressureHpa * wInmet).round();
    final spread = ((openMeteoTemp - inmet.temperatureC).abs() * 10).round() / 10;

    return TriangulationReport(
      confidencePct: (96 - spread * 2.5).round().clamp(78, 98),
      tempSpreadC: spread,
      triangulatedTempC: triTemp,
      triangulatedHumidityPct: triHum,
      triangulatedWindKmh: triWind,
      triangulatedRainMm: triRain,
      triangulatedPressureHpa: triPress,
      methodLabel:
          'Open-Meteo (ao vivo) + ponderação local de referência (IFES $ifesDist km sem chave no app)',
      sources: [
        TriangulationSourceWeight(
          id: 'open_meteo',
          name: 'Open-Meteo (ECMWF / GFS)',
          weightPct: (wOpen * 100).round(),
          tempC: openMeteoTemp,
          humidityPct: openMeteoHumidity,
          windKmh: openMeteoWind,
          rainMm: openMeteoRain,
          status: 'live',
        ),
        TriangulationSourceWeight(
          id: 'inmet',
          name: 'INMET ${inmet.stationCode} (referência)',
          weightPct: (wInmet * 100).round(),
          tempC: inmet.temperatureC,
          humidityPct: inmet.humidityPct,
          windKmh: inmet.windSpeedKmh,
          rainMm: inmet.rain24hMm,
          distanceKm: inmet.distanceKm,
          status: 'calibrated',
        ),
        TriangulationSourceWeight(
          id: 'ana_hidroweb',
          name: 'ANA HidroWeb ${ana.stationCode} (referência)',
          weightPct: (wAna * 100).round(),
          tempC: openMeteoTemp,
          humidityPct: openMeteoHumidity,
          windKmh: openMeteoWind,
          rainMm: ana.accumulatedRain24hMm,
          status: 'calibrated',
        ),
      ],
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
