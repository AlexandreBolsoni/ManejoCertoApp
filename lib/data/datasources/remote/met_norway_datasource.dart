import 'dart:io';

import 'package:dio/dio.dart';

import '../../../core/agronomy/psychrometrics.dart';
import '../../../core/config/cache_policies.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/alert_time_parser.dart';
import '../../../core/utils/input_sanitizer.dart';
import '../../../core/utils/result.dart';
import '../../models/weather_models.dart';
import '../../sync/weather_triangulation_service.dart';

/// Resultado normalizado do fallback MET Norway Locationforecast 2.0.
class MetNorwayParsedForecast {
  const MetNorwayParsedForecast({
    required this.hourlySlots,
    required this.currentTempC,
    required this.humidityPct,
    required this.dewPointC,
    required this.pressureHpa,
    required this.windSpeedKmh,
    required this.windDirectionDeg,
    required this.cloudCoverPct,
    required this.todayRainMm,
    required this.tomorrowRainMm,
    required this.modelUpdatedAtUtc,
    required this.expiresAtUtc,
    this.elevationM,
  });

  final List<HourlyWeatherSlot> hourlySlots;
  final double currentTempC;
  final int humidityPct;
  final double dewPointC;
  final int? pressureHpa;
  final double windSpeedKmh;
  final int windDirectionDeg;
  final int cloudCoverPct;
  final double todayRainMm;
  final double tomorrowRainMm;
  final DateTime? modelUpdatedAtUtc;
  final DateTime? expiresAtUtc;
  final double? elevationM;
}

class _MetNorwayCacheMeta {
  const _MetNorwayCacheMeta({
    required this.nextAllowedFetchUtc,
    this.lastModifiedHeader,
    this.lastPayload,
  });

  final DateTime nextAllowedFetchUtc;
  final String? lastModifiedHeader;
  final Map<String, dynamic>? lastPayload;
}

/// Cliente exclusivo de **fallback de contingencia** para MET Norway Locationforecast 2.0.
///
/// Regras obrigatorias auditadas em `EC-2026-01` (2026-12-26):
/// 1. Nao entra na soma ponderada principal (fora dos nordicos utiliza ECMWF global →
///    evita dupla contagem e incompatibilidade horaria apos ~62h);
/// 2. Trunca `lat`/`lon` para no maximo **4 casas decimais**;
/// 3. Envia `User-Agent` identificavel com contato/URL (evita HTTP 403);
/// 4. Respeita header HTTP `Expires` e intervalo minimo >= 3h fora dos nordicos,
///    enviando `If-Modified-Since` para revalidacao `304 Not Modified`;
/// 5. Converte `wind_speed` de `m/s` para `km/h` (`* 3.6`) e trata `wind_speed_of_gust`
///    como ausente (`null`) quando nao fornecido;
/// 6. Nunca mistura blocos `next_6_hours` em slots horarios (apenas `next_1_hours`).
class MetNorwayDataSource {
  MetNorwayDataSource(this._client);

  static const String userAgent =
      'ManejoCertoApp/2.24.5 (https://github.com/AlexandreBolsoni/ManejoCertoApp)';

  final AppDioClient _client;
  final Map<String, _MetNorwayCacheMeta> _cacheByCoord = {};

  Future<Result<MetNorwayParsedForecast>> fetchFallbackForecast({
    required double latitude,
    required double longitude,
    DateTime? nowUtc,
    CancelToken? cancelToken,
  }) async {
    final now = (nowUtc ?? DateTime.now()).toUtc();
    final latStr = latitude.toStringAsFixed(4);
    final lonStr = longitude.toStringAsFixed(4);
    final coordKey = '${latStr}_$lonStr';

    final cachedMeta = _cacheByCoord[coordKey];
    if (cachedMeta != null &&
        now.isBefore(cachedMeta.nextAllowedFetchUtc) &&
        cachedMeta.lastPayload != null) {
      return Success(
        parseCompleteResponse(
          cachedMeta.lastPayload!,
          nowUtc: now,
          expiresAtUtc: cachedMeta.nextAllowedFetchUtc,
        ),
      );
    }

    final url =
        'https://api.met.no/weatherapi/locationforecast/2.0/complete?lat=$latStr&lon=$lonStr';
    final headers = <String, String>{
      'User-Agent': userAgent,
      'Accept': 'application/json',
      if (cachedMeta?.lastModifiedHeader != null)
        'If-Modified-Since': cachedMeta!.lastModifiedHeader!,
    };

    try {
      final response = await _client.raw.get<Object?>(
        url,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.json,
          sendTimeout: const Duration(seconds: 9),
          receiveTimeout: const Duration(seconds: 9),
          headers: headers,
          validateStatus: (status) =>
              status != null && ((status >= 200 && status < 300) || status == 304),
        ),
      );

      final expiresHeader = response.headers.value('expires');
      final lastModHeader = response.headers.value('last-modified');
      final parsedExpires = _parseHttpDate(expiresHeader);
      final minFloor = now.add(CachePolicies.metNorwayMinFallbackTtl);
      final nextAllowed = (parsedExpires != null && parsedExpires.isAfter(minFloor))
          ? parsedExpires
          : minFloor;

      if (response.statusCode == 304 && cachedMeta?.lastPayload != null) {
        _cacheByCoord[coordKey] = _MetNorwayCacheMeta(
          nextAllowedFetchUtc: nextAllowed,
          lastModifiedHeader: lastModHeader ?? cachedMeta!.lastModifiedHeader,
          lastPayload: cachedMeta!.lastPayload,
        );
        return Success(
          parseCompleteResponse(
            cachedMeta.lastPayload!,
            nowUtc: now,
            expiresAtUtc: nextAllowed,
          ),
        );
      }

      if (response.data is! Map<String, dynamic>) {
        return const Failure(
          AppFailure(
            kind: AppFailureKind.server,
            message: 'Resposta inesperada do fallback MET Norway.',
          ),
        );
      }

      final raw = response.data as Map<String, dynamic>;
      final parsed = parseCompleteResponse(
        raw,
        nowUtc: now,
        expiresAtUtc: nextAllowed,
      );
      _cacheByCoord[coordKey] = _MetNorwayCacheMeta(
        nextAllowedFetchUtc: nextAllowed,
        lastModifiedHeader: lastModHeader,
        lastPayload: raw,
      );

      return Success(parsed);
    } catch (error) {
      return Failure(_client.mapError(error));
    }
  }

  /// Parser puro e deterministico do payload `/complete` do MET Norway.
  /// Exposto como `static` para testes de contrato sem rede.
  static MetNorwayParsedForecast parseCompleteResponse(
    Map<String, dynamic> raw, {
    required DateTime nowUtc,
    DateTime? expiresAtUtc,
  }) {
    final geometry = raw['geometry'] is Map<String, dynamic>
        ? raw['geometry'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final coords = geometry['coordinates'];
    final elevationM = (coords is List && coords.length >= 3)
        ? InputSanitizer.parseDouble(coords[2])
        : null;

    final properties = raw['properties'] is Map<String, dynamic>
        ? raw['properties'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final meta = properties['meta'] is Map<String, dynamic>
        ? properties['meta'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final modelUpdatedAtUtc = meta['updated_at'] is String
        ? DateTime.tryParse(meta['updated_at'] as String)?.toUtc()
        : null;

    final timeseries = properties['timeseries'] is List
        ? (properties['timeseries'] as List)
            .whereType<Map<String, dynamic>>()
            .toList(growable: false)
        : const <Map<String, dynamic>>[];

    final nowBrt = nowUtc.subtract(const Duration(hours: 3));
    final todayDateUtc = DateTime.utc(nowBrt.year, nowBrt.month, nowBrt.day);

    final slots = <HourlyWeatherSlot>[];
    double currentTempC = 0;
    int currentHumidityPct = 0;
    double currentDewPointC = 0;
    int? currentPressureHpa;
    double currentWindKmh = 0;
    int currentWindDir = 0;
    int currentCloudCover = 0;
    var hasCurrent = false;
    var todayRainMm = 0.0;
    var tomorrowRainMm = 0.0;

    for (final entry in timeseries) {
      final isoUtcStr = (entry['time'] ?? '').toString();
      final tsUtc = DateTime.tryParse(isoUtcStr)?.toUtc();
      if (tsUtc == null) continue;

      final data = entry['data'] is Map<String, dynamic>
          ? entry['data'] as Map<String, dynamic>
          : const <String, dynamic>{};
      final instant = data['instant'] is Map<String, dynamic>
          ? data['instant'] as Map<String, dynamic>
          : const <String, dynamic>{};
      final details = instant['details'] is Map<String, dynamic>
          ? instant['details'] as Map<String, dynamic>
          : const <String, dynamic>{};

      final tempC = InputSanitizer.parseDouble(details['air_temperature']);
      final rhRaw = InputSanitizer.parseDouble(details['relative_humidity']);
      if (tempC == null || rhRaw == null) continue;

      final rh = rhRaw.round().clamp(0, 100);
      final windMs = InputSanitizer.parseDouble(details['wind_speed']) ?? 0.0;
      final windKmh = ((windMs * 3.6) * 10).round() / 10;
      final gustMs = InputSanitizer.parseDouble(details['wind_speed_of_gust']);
      final gustKmh = gustMs != null ? ((gustMs * 3.6) * 10).round() / 10 : null;
      final windDir =
          InputSanitizer.parseDouble(details['wind_from_direction'])?.round() ?? 0;
      final dewPointC =
          InputSanitizer.parseDouble(details['dew_point_temperature']) ??
              Psychrometrics.calculateDewPointC(tempC, rh.toDouble());
      final pressure =
          InputSanitizer.parseDouble(details['air_pressure_at_sea_level'])?.round();
      final cloud =
          (InputSanitizer.parseDouble(details['cloud_area_fraction']) ?? 0)
              .round()
              .clamp(0, 100);

      if (!hasCurrent) {
        hasCurrent = true;
        currentTempC = (tempC * 10).round() / 10;
        currentHumidityPct = rh;
        currentDewPointC = (dewPointC * 10).round() / 10;
        currentPressureHpa = pressure;
        currentWindKmh = windKmh;
        currentWindDir = windDir;
        currentCloudCover = cloud;
      }

      // Somente entradas com `next_1_hours` entram na serie horaria.
      // Blocos de 6h (`next_6_hours` apos ~62h) NUNCA sao misturados como horarios!
      final next1h = data['next_1_hours'];
      if (next1h is! Map<String, dynamic>) continue;

      final next1hDetails = next1h['details'] is Map<String, dynamic>
          ? next1h['details'] as Map<String, dynamic>
          : const <String, dynamic>{};
      final rainMm =
          ((InputSanitizer.parseDouble(next1hDetails['precipitation_amount']) ?? 0.0) *
                      10)
                  .round() /
              10;
      final summary = next1h['summary'] is Map<String, dynamic>
          ? next1h['summary'] as Map<String, dynamic>
          : const <String, dynamic>{};
      final symbolCode = (summary['symbol_code'] ?? '').toString();

      final tsBrt = tsUtc.subtract(const Duration(hours: 3));
      final slotDateUtc = DateTime.utc(tsBrt.year, tsBrt.month, tsBrt.day);
      final dayOffset = slotDateUtc.difference(todayDateUtc).inDays;
      if (dayOffset < 0 || dayOffset > 6) continue;

      if (dayOffset == 0) todayRainMm += rainMm;
      if (dayOffset == 1) tomorrowRainMm += rainMm;

      final localIso =
          '${tsBrt.year}-${tsBrt.month.toString().padLeft(2, '0')}-${tsBrt.day.toString().padLeft(2, '0')}'
          'T${tsBrt.hour.toString().padLeft(2, '0')}:00';
      final isNight = AlertTimeParser.isHourNightTime(tsBrt.hour);
      final vpdKpa = Psychrometrics.tryCalculateVpdKpa(tempC, rh.toDouble());

      slots.add(
        HourlyWeatherSlot(
          isoTime: localIso,
          hour24: tsBrt.hour,
          dayOffset: dayOffset,
          tempC: (tempC * 10).round() / 10,
          humidityPct: rh,
          rainMm: rainMm,
          // A fonte nao publica probabilidade de chuva fora da regiao nordica.
          rainProbPct: null,
          windKmh: windKmh,
          windGustKmh: gustKmh,
          windDirectionDeg: windDir,
          dewPointC: (dewPointC * 10).round() / 10,
          vpdKpa: vpdKpa != null ? (vpdKpa * 100).round() / 100 : null,
          weatherCode: WeatherTriangulationService.resolveConsistentWmoCode(
            code: _symbolToWmoCode(symbolCode, rainMm: rainMm, cloudPct: cloud),
            rainMm: rainMm,
            cloudCoverPct: cloud,
          ),
          isNight: isNight,
          cloudCoverPct: cloud,
          modelsCount: 1,
          rainModelsWetCount: rainMm >= 0.3 ? 1 : 0,
        ),
      );
    }

    if (!hasCurrent) {
      throw const FormatException('MET Norway sem leituras utilizaveis.');
    }

    return MetNorwayParsedForecast(
      hourlySlots: slots,
      currentTempC: currentTempC,
      humidityPct: currentHumidityPct,
      dewPointC: currentDewPointC,
      pressureHpa: currentPressureHpa,
      windSpeedKmh: currentWindKmh,
      windDirectionDeg: currentWindDir,
      cloudCoverPct: currentCloudCover,
      todayRainMm: (todayRainMm * 10).round() / 10,
      tomorrowRainMm: (tomorrowRainMm * 10).round() / 10,
      modelUpdatedAtUtc: modelUpdatedAtUtc,
      expiresAtUtc: expiresAtUtc,
      elevationM: elevationM,
    );
  }

  static int _symbolToWmoCode(
    String symbol, {
    required double rainMm,
    required int cloudPct,
  }) {
    final s = symbol.toLowerCase();
    if (s.contains('thunder')) return 95;
    if (s.contains('heavyrain')) return 65;
    if (s.contains('rainshowers')) return 80;
    if (s.contains('lightrain') || s.contains('drizzle')) return 51;
    if (s.contains('rain') || rainMm >= 0.4) return 61;
    if (s.contains('fog')) return 45;
    if (s.contains('partlycloudy') || s.contains('fair')) return 2;
    if (s.contains('cloudy') || cloudPct >= 80) return 3;
    if (s.contains('clearsky')) return 0;
    return 2;
  }

  static DateTime? _parseHttpDate(String? header) {
    if (header == null || header.trim().isEmpty) return null;
    try {
      return HttpDate.parse(header).toUtc();
    } catch (_) {
      return DateTime.tryParse(header)?.toUtc();
    }
  }
}
