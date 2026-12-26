import 'package:dio/dio.dart';

import '../../../core/config/cache_policies.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/input_sanitizer.dart';
import '../../../core/utils/result.dart';
import '../../models/geo_models.dart';
import '../../models/weather_models.dart';

/// DataSource remoto da Open-Meteo (Forecast, Grade Espacial 5x5/3x3 e Geocoding).
/// Espelha `weatherProviders.api.ts:551-601`, `spatialWeatherGrid.api.ts:183-287`
/// e `postalDatabase.ts:376-398, 616-674`.
class OpenMeteoDataSource {
  OpenMeteoDataSource(this._client);

  final AppDioClient _client;
  DateTime? _forecastCooldownUntil;
  DateTime? _gridCooldownUntil;

  bool get isForecastInCooldown =>
      _forecastCooldownUntil != null &&
      DateTime.now().toUtc().isBefore(_forecastCooldownUntil!);

  bool get isGridInCooldown =>
      _gridCooldownUntil != null &&
      DateTime.now().toUtc().isBefore(_gridCooldownUntil!);

  Future<Result<Map<String, dynamic>>> fetchForecast({
    required double latitude,
    required double longitude,
    bool ecoMode = false,
    CancelToken? cancelToken,
  }) async {
    if (isForecastInCooldown) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.rateLimited,
          message: 'Open-Meteo em pausa temporária após limite de requisições.',
          statusCode: 429,
        ),
      );
    }

    // Trunca para 4 casas decimais (~11m) para alinhamento espacial e melhor cache.
    final latStr = latitude.toStringAsFixed(4);
    final lonStr = longitude.toStringAsFixed(4);

    // OS-2026-04-R1:
    // - Modo normal: 3 modelos NWP distintos (ECMWF IFS 0.25°, NOAA GFS, DWD ICON)
    //   com variaveis verificadas em sonda ao vivo para o ES (`2026-12-26`).
    //   Obs.: `temperature_80m` e retornada por GFS/ICON (ECMWF retorna null, tratado no parser).
    //   `soil_moisture` nao e solicitado para veto por incompatibilidade de profundidades e
    //   ausencia de textura/calibracao local do solo.
    // - Modo Economia de Dados: 1 modelo (`best_match`) para reduzir banda e cota fracionaria.
    final modelsParam =
        ecoMode ? '' : '&models=ecmwf_ifs025,gfs_seamless,icon_seamless';
    final hourlyVars = ecoMode
        ? 'temperature_2m,relative_humidity_2m,dew_point_2m,precipitation_probability,precipitation,weather_code,is_day,wind_speed_10m,wind_gusts_10m,wind_direction_10m,visibility,cape,cloud_cover,vapour_pressure_deficit,et0_fao_evapotranspiration'
        : 'temperature_2m,relative_humidity_2m,dew_point_2m,precipitation_probability,precipitation,weather_code,is_day,wind_speed_10m,wind_gusts_10m,wind_direction_10m,visibility,cape,cloud_cover,shortwave_radiation,vapour_pressure_deficit,et0_fao_evapotranspiration,temperature_80m';

    final url =
        'https://api.open-meteo.com/v1/forecast?latitude=$latStr&longitude=$lonStr'
        '&current=temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,weather_code,is_day,surface_pressure,wind_speed_10m,wind_direction_10m,wind_gusts_10m,cloud_cover'
        '&hourly=$hourlyVars'
        '&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_sum,precipitation_probability_max,et0_fao_evapotranspiration,sunshine_duration,wind_speed_10m_max,wind_gusts_10m_max'
        '$modelsParam&timezone=America%2FSao_Paulo&forecast_days=7';

    final res = await _client.getJsonWithRetry(
      url,
      timeout: Duration(seconds: ecoMode ? 8 : 11),
      cancelToken: cancelToken,
    );

    return switch (res) {
      Success(:final value) when value is Map<String, dynamic> => Success(value),
      Success() => const Failure(
          AppFailure(
            kind: AppFailureKind.server,
            message: 'Resposta inesperada da Open-Meteo.',
          ),
        ),
      Failure(:final error) => _handleCooldown(error, isGrid: false),
    };
  }

  Future<Result<SpatialWeatherGrid>> fetchSpatialGrid({
    required SpatialBounds bounds,
    required bool ecoMode,
    DateTime? nowLocal,
    CancelToken? cancelToken,
  }) async {
    if (isGridInCooldown) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.rateLimited,
          message: 'Grade espacial em pausa temporária após HTTP 429.',
          statusCode: 429,
        ),
      );
    }

    final rows = ecoMode ? 3 : 5;
    final cols = ecoMode ? 3 : 5;
    final forecastDays = ecoMode ? 2 : 4;

    final latDelta = (bounds.maxLat - bounds.minLat).clamp(0.28, 90.0);
    final lonDelta = (bounds.maxLon - bounds.minLon).clamp(0.32, 180.0);
    final minLat =
        (((bounds.minLat - latDelta * 0.12) * 10).round() / 10).clamp(-55.0, 12.0);
    final maxLat =
        (((bounds.maxLat + latDelta * 0.12) * 10).round() / 10).clamp(-55.0, 12.0);
    final minLon =
        (((bounds.minLon - lonDelta * 0.12) * 10).round() / 10).clamp(-85.0, -28.0);
    final maxLon =
        (((bounds.maxLon + lonDelta * 0.12) * 10).round() / 10).clamp(-85.0, -28.0);

    final lats = <double>[];
    final lons = <double>[];
    for (var r = 0; r < rows; r++) {
      final lat =
          ((minLat + (r / (rows - 1)) * (maxLat - minLat)) * 1000).round() / 1000;
      for (var c = 0; c < cols; c++) {
        final lon =
            ((minLon + (c / (cols - 1)) * (maxLon - minLon)) * 1000).round() / 1000;
        lats.add(lat);
        lons.add(lon);
      }
    }

    final url =
        'https://api.open-meteo.com/v1/forecast?latitude=${lats.join(',')}'
        '&longitude=${lons.join(',')}'
        '&hourly=temperature_2m,relative_humidity_2m,precipitation,cloud_cover,cloud_cover_high,wind_speed_10m,wind_gusts_10m,wind_direction_10m,pressure_msl'
        '&daily=precipitation_sum'
        '&forecast_days=$forecastDays&timezone=America%2FSao_Paulo';

    final res = await _client.getJsonWithRetry(
      url,
      timeout: const Duration(seconds: 9),
      cancelToken: cancelToken,
    );

    if (res is Failure<Object?>) {
      return _handleCooldown<SpatialWeatherGrid>(res.error, isGrid: true);
    }

    final raw = (res as Success<Object?>).value;
    final list = raw is List
        ? raw.whereType<Map<String, dynamic>>().toList(growable: false)
        : (raw is Map<String, dynamic> ? [raw] : <Map<String, dynamic>>[]);
    if (list.isEmpty) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.server,
          message: 'Grade espacial vazia retornada pela Open-Meteo.',
        ),
      );
    }

    final first = list.first;
    final firstHourly =
        first['hourly'] is Map<String, dynamic> ? first['hourly'] as Map<String, dynamic> : const <String, dynamic>{};
    final firstDaily =
        first['daily'] is Map<String, dynamic> ? first['daily'] as Map<String, dynamic> : const <String, dynamic>{};

    List<String> strList(Object? value) => value is List
        ? value.map((e) => e.toString()).toList(growable: false)
        : const [];
    List<double> numSlice(Object? value, int start, int end) {
      if (value is! List || value.isEmpty || start >= value.length) return const [];
      final safeEnd = end > value.length ? value.length : end;
      return value
          .sublist(start, safeEnd)
          .map((e) => InputSanitizer.parseDouble(e) ?? 0)
          .toList(growable: false);
    }

    final allHourlyIso = strList(firstHourly['time']);
    final allDailyIso = strList(firstDaily['time']);
    final now = nowLocal ?? DateTime.now();
    final todayPrefix =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final hourStr = now.hour.toString().padLeft(2, '0');
    var startIdx = allHourlyIso.indexWhere((t) => t == '${todayPrefix}T$hourStr:00');
    if (startIdx < 0) {
      startIdx = allHourlyIso.indexWhere((t) => t.endsWith('T$hourStr:00'));
    }
    if (startIdx < 0) startIdx = 0;

    final sliceStart = (startIdx - 4).clamp(0, allHourlyIso.length);
    final sliceEnd = (sliceStart + 24).clamp(sliceStart, allHourlyIso.length);
    final hourlyIso = allHourlyIso.sublist(sliceStart, sliceEnd);

    final points = <List<SpatialGridPoint>>[];
    for (var r = 0; r < rows; r++) {
      final rowPts = <SpatialGridPoint>[];
      for (var c = 0; c < cols; c++) {
        final idx = r * cols + c;
        final item = idx < list.length ? list[idx] : first;
        final h = item['hourly'] is Map<String, dynamic>
            ? item['hourly'] as Map<String, dynamic>
            : const <String, dynamic>{};
        final d = item['daily'] is Map<String, dynamic>
            ? item['daily'] as Map<String, dynamic>
            : const <String, dynamic>{};
        final dailyRain = d['precipitation_sum'] is List
            ? (d['precipitation_sum'] as List)
                .map((e) => InputSanitizer.parseDouble(e) ?? 0)
                .toList(growable: false)
            : const <double>[];

        rowPts.add(
          SpatialGridPoint(
            lat: lats[idx],
            lon: lons[idx],
            hourlyTemp: numSlice(h['temperature_2m'], sliceStart, sliceEnd),
            hourlyHumidity:
                numSlice(h['relative_humidity_2m'], sliceStart, sliceEnd),
            hourlyRain: numSlice(h['precipitation'], sliceStart, sliceEnd),
            hourlyCloudTotal: numSlice(h['cloud_cover'], sliceStart, sliceEnd),
            hourlyCloudHigh:
                numSlice(h['cloud_cover_high'], sliceStart, sliceEnd),
            hourlyWindSpeed: numSlice(h['wind_speed_10m'], sliceStart, sliceEnd),
            hourlyWindGust: numSlice(h['wind_gusts_10m'], sliceStart, sliceEnd),
            hourlyWindDir:
                numSlice(h['wind_direction_10m'], sliceStart, sliceEnd),
            hourlyPressure: numSlice(h['pressure_msl'], sliceStart, sliceEnd),
            dailyRainSum: dailyRain,
          ),
        );
      }
      points.add(rowPts);
    }

    final latSpanKm = (maxLat - minLat).abs() * 111.32;
    final resolutionKm =
        (latSpanKm / (rows - 1)).round().clamp(2, 500);

    return Success(
      SpatialWeatherGrid(
        rows: rows,
        cols: cols,
        minLat: minLat,
        maxLat: maxLat,
        minLon: minLon,
        maxLon: maxLon,
        resolutionKm: resolutionKm,
        hourlyIso: hourlyIso,
        dailyIso: allDailyIso,
        currentHourIndex: (startIdx - sliceStart).clamp(0, hourlyIso.length),
        points: points,
        syncedAtUtc: DateTime.now().toUtc(),
      ),
    );
  }

  Future<Result<List<PostalCodeEntry>>> searchMunicipalities(
    String query, {
    int count = 6,
  }) async {
    final encoded = Uri.encodeQueryComponent(query.trim());
    final url =
        'https://geocoding-api.open-meteo.com/v1/search?name=$encoded&count=$count&language=pt&format=json&countryCode=BR';
    final res = await _client.getJsonWithRetry(
      url,
      timeout: const Duration(milliseconds: 5500),
      maxAttempts: 1,
    );

    if (res is Failure<Object?>) return Failure(res.error);
    final raw = (res as Success<Object?>).value;
    if (raw is! Map<String, dynamic> || raw['results'] is! List) {
      return const Success([]);
    }

    final items = <PostalCodeEntry>[];
    for (final entry in (raw['results'] as List)) {
      if (entry is! Map<String, dynamic>) continue;
      final lat = InputSanitizer.parseDouble(entry['latitude']);
      final lon = InputSanitizer.parseDouble(entry['longitude']);
      if (!InputSanitizer.isValidCoordinates(lat, lon)) continue;
      final city = InputSanitizer.sanitizePlainText(entry['name'], maxLength: 100);
      final admin1 = InputSanitizer.sanitizePlainText(entry['admin1'], maxLength: 80);
      final uf = InputSanitizer.normalizeBrazilianUf(admin1);
      final safeUf = uf.isNotEmpty ? uf : 'BR';
      items.add(
        PostalCodeEntry(
          cep: '',
          city: city.isNotEmpty ? city : query.trim(),
          stateUf: safeUf,
          neighborhood: InputSanitizer.sanitizePlainText(
            entry['admin2'],
            maxLength: 80,
          ),
          street: '$city · ${admin1.isNotEmpty ? admin1 : safeUf}',
          ibgeCode: '',
          latitude: (lat! * 10000).round() / 10000,
          longitude: (lon! * 10000).round() / 10000,
          regionLabel: '$city · $safeUf',
        ),
      );
    }
    return Success(items);
  }

  Failure<T> _handleCooldown<T>(AppFailure error, {required bool isGrid}) {
    if (error.kind == AppFailureKind.rateLimited) {
      final until =
          DateTime.now().toUtc().add(CachePolicies.openMeteoRateLimitCooldown);
      if (isGrid) {
        _gridCooldownUntil = until;
      } else {
        _forecastCooldownUntil = until;
      }
    }
    return Failure(error);
  }
}
