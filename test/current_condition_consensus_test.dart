import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:manejo_certo/core/home_widget/widget_snapshot.dart';
import 'package:manejo_certo/core/network/cached_resource.dart';
import 'package:manejo_certo/core/theme/solar_cycle.dart';
import 'package:manejo_certo/core/theme/weather_atmosphere.dart';
import 'package:manejo_certo/data/datasources/remote/open_meteo_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/rainviewer_datasource.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/models/models.dart';
import 'package:manejo_certo/data/repositories/alerts_repository.dart';
import 'package:manejo_certo/data/repositories/postal_geo_repository.dart';
import 'package:manejo_certo/data/repositories/weather_repository.dart';
import 'package:manejo_certo/data/sync/outbox_sync_coordinator.dart';
import 'package:manejo_certo/data/sync/weather_triangulation_service.dart';
import 'package:mocktail/mocktail.dart';

class _MockOpenMeteo extends Mock implements OpenMeteoDataSource {}

class _MockRainViewer extends Mock implements RainViewerDataSource {}

class _MockAlerts extends Mock implements AlertsRepository {}

class _MockPostalGeo extends Mock implements PostalGeoRepository {}

class _MockOutbox extends Mock implements OutboxSyncCoordinator {}

const _models = ['ecmwf_ifs025', 'gfs_seamless', 'icon_seamless'];

/// Resposta Open-Meteo com 3 modelos (ordem ECMWF, GFS, ICON) e 24 horas iguais.
/// `current` repete o ECMWF, como a API real faz.
Map<String, dynamic> _payload({
  required List<int> codes,
  required List<double> rains,
  List<int> clouds = const [98, 10, 49],
  List<double> temps = const [27.0, 25.0, 24.6],
  List<int> humidities = const [90, 80, 78],
  List<double> winds = const [9.0, 1.5, 1.2],
}) {
  List<Object> day(Object value) => List.filled(24, value);
  return {
    'current': {
      'temperature_2m': temps[0],
      'apparent_temperature': temps[0] + 2,
      'relative_humidity_2m': humidities[0],
      'precipitation': rains[0],
      'weather_code': codes[0],
      'is_day': 1,
      'wind_speed_10m': winds[0],
      'cloud_cover': clouds[0],
    },
    'hourly': {
      'time': [
        for (var h = 0; h < 24; h++)
          '2026-12-30T${h.toString().padLeft(2, '0')}:00',
      ],
      for (final (i, m) in _models.indexed) ...{
        'temperature_2m_$m': day(temps[i]),
        'relative_humidity_2m_$m': day(humidities[i]),
        'wind_speed_10m_$m': day(winds[i]),
        'precipitation_$m': day(rains[i]),
        'precipitation_probability_$m': day(10),
        'weather_code_$m': day(codes[i]),
        'cloud_cover_$m': day(clouds[i]),
        'is_day_$m': day(1),
      },
    },
    'daily': {
      'time': ['2026-12-30'],
      for (final (i, m) in _models.indexed) ...{
        'weather_code_$m': [codes[i]],
        'temperature_2m_min_$m': [23.0],
        'temperature_2m_max_$m': [35.0],
        'precipitation_sum_$m': [rains[i]],
        'precipitation_probability_max_$m': [20],
        'sunrise_$m': ['2026-12-30T05:10'],
        'sunset_$m': ['2026-12-30T18:25'],
      },
    },
  };
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  late AppDatabase db;
  late WeatherRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = WeatherRepository(
      db: db,
      openMeteo: _MockOpenMeteo(),
      rainViewer: _MockRainViewer(),
      alertsRepo: _MockAlerts(),
      postalGeo: _MockPostalGeo(),
      outbox: _MockOutbox(),
      isOnline: () => true,
      isDataSaverActive: () => false,
    );
  });

  tearDown(() => db.close());

  // 06:57 em Brasilia, horario das capturas de tela do relato.
  IntegratedWeatherSnapshot parse(Map<String, dynamic> raw) =>
      repo.parseOpenMeteoSnapshot(
        id: 'snap',
        raw: raw,
        farmName: 'Sitio Teste',
        city: 'São Roque do Canaã',
        stateUf: 'ES',
        latitude: -19.74,
        longitude: -40.66,
        officialAlerts: const [],
        nowUtc: DateTime.utc(2026, 12, 30, 9, 57),
      );

  HourlyWeatherSlot nowSlot(IntegratedWeatherSnapshot s) =>
      s.hourlySlots.firstWhere((h) => h.dayOffset == 0 && h.hour24 == 6);

  WeatherAtmosphereState atmosphere(IntegratedWeatherSnapshot s) =>
      WeatherAtmosphereState.resolve(
        solarClock: SolarClockState.resolve(now: DateTime(2026, 12, 30, 9)),
        weatherCode: s.weatherCode,
        lightningWmoCode: s.lightningRisk.wmoCode,
        lightningActiveNow: s.lightningRisk.activeNow,
        lightningUpcomingSoon: s.lightningRisk.upcomingSoon,
        currentRainMmH: s.lightningRisk.currentRainMmH,
        conditionIcon: s.conditionIcon,
        conditionText: s.conditionText,
      );

  group('Condicao atual segue o consenso dos 3 modelos', () {
    test('garoa residual so no ECMWF nao aparece no topo nem na animacao', () {
      final snap = parse(
        _payload(codes: [51, 0, 2], rains: [0.07, 0, 0]),
      );

      expect(snap.conditionText, 'Parcialmente nublado');
      expect(snap.conditionIcon, 'cloudSun');
      expect(snap.weatherCode, nowSlot(snap).weatherCode);
      expect(snap.daily.first.iconName, 'cloudSun');
      expect(snap.lightningRisk.currentRainMmH, 0);

      final sky = atmosphere(snap);
      expect(sky.condition, SkyWeatherCondition.partlyCloudy);
      expect(sky.hasRain, isFalse);
    });

    test('temperatura, umidade e vento do topo usam a mediana', () {
      final snap = parse(
        _payload(codes: [51, 0, 2], rains: [0.07, 0, 0]),
      );

      expect(snap.currentTempC, 25.0);
      expect(snap.humidityPct, 80);
      expect(snap.windSpeedKmh, 1.5);
      expect(snap.feelsLikeC, 27.0);
      expect(snap.currentTempC, nowSlot(snap).tempC);
    });

    test('chuva confirmada por 2 modelos continua no topo e na animacao', () {
      final snap = parse(
        _payload(codes: [61, 61, 2], rains: [1.4, 1.1, 0]),
      );

      expect(snap.conditionText, 'Chuva moderada');
      expect(snap.lightningRisk.currentRainMmH, 1.1);
      expect(atmosphere(snap).condition, SkyWeatherCondition.rain);
    });

    test('trovoada em um unico modelo mantem o risco em atencao', () {
      final snap = parse(
        _payload(codes: [95, 0, 2], rains: [0, 0, 0]),
      );

      expect(snap.conditionText, 'Parcialmente nublado');
      expect(snap.lightningRisk.activeNow, isFalse);
      expect(snap.lightningRisk.riskLevel, 'attention');
      expect(snap.lightningRisk.summary, contains('Um dos modelos'));
    });

    test('widget usa o mesmo icone no topo e na lista horaria', () {
      final snap = parse(
        _payload(codes: [3, 3, 2], rains: [0, 0, 0], clouds: [98, 90, 49]),
      );
      final widget = WidgetSnapshotV1.fromWeatherSnapshot(
        weather: snap,
        accountId: 'uid-1',
        locationId: 'loc-1',
        origin: DataOrigin.live,
        metricUnits: true,
        isOffline: false,
        nowUtc: DateTime.utc(2026, 12, 30, 9, 57),
      );

      expect(widget.conditionIcon, 'cloud');
      expect(widget.hourlyItems.first.icon, widget.conditionIcon);
    });
  });

  test('resolveConsistentWmoCode alinha codigo, volume e nuvens', () {
    int resolve(int code, double? rain, int? cloud) =>
        WeatherTriangulationService.resolveConsistentWmoCode(
          code: code,
          rainMm: rain,
          cloudCoverPct: cloud,
        );

    expect(resolve(51, 0.1, 50), 51);
    expect(resolve(51, 0, 10), 1);
    expect(resolve(51, 0, 50), 2);
    expect(resolve(51, 0, 90), 3);
    expect(resolve(51, null, null), 51);
    expect(resolve(51, 0, null), 2);
    expect(resolve(2, 0.4, 50), 51);
    expect(resolve(3, 1.2, 90), 61);
    expect(resolve(45, 0, 90), 45);
    expect(resolve(95, 0, 10), 95);
  });
}
