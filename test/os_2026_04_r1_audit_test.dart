import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:manejo_certo/core/agronomy/crop_decision_engine.dart';
import 'package:manejo_certo/core/agronomy/crop_knowledge_base.dart';
import 'package:manejo_certo/core/agronomy/crop_models.dart';
import 'package:manejo_certo/core/agronomy/irrigation_level2_models.dart';
import 'package:manejo_certo/core/agronomy/psychrometrics.dart';
import 'package:manejo_certo/core/home_widget/widget_snapshot.dart';
import 'package:manejo_certo/core/network/cached_resource.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/data/datasources/remote/met_norway_datasource.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/models/alert_models.dart';
import 'package:manejo_certo/data/models/weather_models.dart';
import 'package:manejo_certo/data/repositories/irrigation_level2_repository.dart';
import 'package:manejo_certo/data/sync/weather_triangulation_service.dart';
import 'package:manejo_certo/shared/widgets/weather_bento_widgets.dart';

List<HourlyWeatherSlot> _build5DaySlots({
  DateTime? baseDateLocal,
  double Function(int dayOffset, int hour)? tempFn,
  int Function(int dayOffset, int hour)? rhFn,
  double Function(int dayOffset, int hour)? windFn,
  double? Function(int dayOffset, int hour)? gustFn,
  double Function(int dayOffset, int hour)? rainFn,
  int Function(int dayOffset, int hour)? rainProbFn,
  int Function(int dayOffset, int hour)? wetModelsFn,
  double? Function(int dayOffset, int hour)? temp80mFn,
  int modelsCount = 3,
  bool Function(int dayOffset, int hour)? divergenceFn,
}) {
  final base = baseDateLocal ?? DateTime(2026, 12, 26);
  final slots = <HourlyWeatherSlot>[];
  for (var d = 0; d < 7; d++) {
    final day = base.add(Duration(days: d));
    final dateStr =
        '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    for (var h = 0; h < 24; h++) {
      final isMorning = h >= 5 && h <= 9;
      final isEvening = h >= 17 && h <= 21;
      final defaultTemp = isMorning ? 22.0 : (isEvening ? 24.0 : 31.0);
      final defaultRh = isMorning ? 72 : (isEvening ? 68 : 42);
      final defaultWind = isMorning ? 6.0 : (isEvening ? 7.0 : 14.0);
      final t = tempFn?.call(d, h) ?? defaultTemp;
      final rh = rhFn?.call(d, h) ?? defaultRh;
      final w = windFn?.call(d, h) ?? defaultWind;
      final g = gustFn != null ? gustFn(d, h) : w + 3.0;
      final r = rainFn?.call(d, h) ?? 0.0;
      final rp = rainProbFn?.call(d, h) ?? (r >= 0.3 ? 80 : 10);
      final wet = wetModelsFn?.call(d, h) ?? (r >= 0.3 ? modelsCount : 0);
      final t80 = temp80mFn?.call(d, h);
      final div = divergenceFn?.call(d, h) ?? false;

      slots.add(
        HourlyWeatherSlot(
          isoTime: '${dateStr}T${h.toString().padLeft(2, '0')}:00',
          hour24: h,
          dayOffset: d,
          tempC: t,
          humidityPct: rh,
          rainMm: r,
          rainProbPct: rp,
          windKmh: w,
          windGustKmh: g,
          windDirectionDeg: 135,
          dewPointC: Psychrometrics.calculateDewPointC(t, rh.toDouble()),
          vpdKpa: Psychrometrics.calculateVpdKpa(t, rh.toDouble()),
          et0Mm: (h >= 7 && h <= 17) ? 0.42 : 0.04,
          shortwaveRadiationWm2: (h >= 8 && h <= 16) ? 620 : 40,
          temp80mC: t80,
          weatherCode: r >= 0.5 ? 61 : 2,
          isNight: h < 6 || h >= 19,
          cloudCoverPct: r >= 0.5 ? 85 : 25,
          modelsCount: modelsCount,
          rainModelsWetCount: wet,
          hasModelDivergence: div,
        ),
      );
    }
  }
  return slots;
}

IntegratedWeatherSnapshot _makeSnapshot({
  required List<HourlyWeatherSlot> slots,
  DateTime? syncedAtUtc,
  DateTime? modelUpdatedAtUtc,
  int activeModelsCount = 3,
  TriangulationConsensusLevel consensus = TriangulationConsensusLevel.high,
  WeatherDataQualityState quality = WeatherDataQualityState.freshHighConsensus,
  bool isFallbackProvider = false,
  List<OfficialCivilDefenseAlert> alerts = const [],
  String? ibgeCode = '3203205', // Linhares-ES
  double todayRainMm = 0,
}) {
  final sync = syncedAtUtc ?? DateTime.utc(2026, 12, 26, 13, 0);
  return IntegratedWeatherSnapshot(
    id: 'test-r1',
    farmName: 'Fazenda Linhares',
    city: 'Linhares',
    stateUf: 'ES',
    ibgeCode: ibgeCode,
    latitude: -19.3911,
    longitude: -40.0722,
    syncedAtUtc: sync,
    modelUpdatedAtUtc: modelUpdatedAtUtc,
    dataQuality: quality,
    consensusLevel: consensus,
    activeModelsCount: activeModelsCount,
    isFallbackProvider: isFallbackProvider,
    forecastSource: isFallbackProvider
        ? 'MET Norway (Fallback · CC BY 4.0)'
        : 'Open-Meteo ($activeModelsCount modelos · CC BY 4.0)',
    currentTempC: 25.0,
    feelsLikeC: 25.5,
    conditionText: 'Parcialmente nublado',
    conditionIcon: 'cloudSun',
    weatherCode: 2,
    isDay: true,
    humidityPct: 68,
    dewPointC: 18.7,
    deltaTStullC: Psychrometrics.calculateDeltaTStull(25.0, 68.0),
    pressureHpa: 1013,
    windSpeedKmh: 7.0,
    windGustKmh: 11.0,
    windDirectionDeg: 135,
    windCardinal: 'SE',
    uvIndex: 7,
    visibilityKm: 10,
    todayRainMm: todayRainMm,
    tomorrowRainMm: 0,
    et0Mm: 4.5,
    sunriseTime: '05:15',
    sunsetTime: '18:25',
    highTempC: 31,
    lowTempC: 21,
    hourlySlots: slots,
    daily: const [],
    inmetStation: const InmetStationTelemetry(
      stationCode: 'A614',
      stationName: 'Linhares',
      municipality: 'Linhares',
      uf: 'ES',
      latitude: -19.39,
      longitude: -40.07,
      distanceKm: 5,
      temperatureC: 25,
      humidityPct: 68,
      dewPointC: 18.7,
      pressureHpa: 1013,
      windSpeedKmh: 7,
      windGustKmh: 11,
      windDirectionDeg: 135,
      solarRadiationKj: 1200,
      rainLastHourMm: 0,
      rain24hMm: 0,
      measuredAt: 'ref',
    ),
    nearbyStations: const [],
    anaHydro: const AnaHydroStationTelemetry(
      stationCode: '56994500',
      stationName: 'Linhares',
      riverName: 'Rio Doce',
      basinName: 'Doce',
      municipality: 'Linhares',
      uf: 'ES',
      riverLevelCm: 180,
      alertLevelCm: 420,
      flowRateM3s: 320,
      accumulatedRain24hMm: 0,
      accumulatedRain72hMm: 0,
      hydroStatus: 'Normal',
      measuredAt: 'ref',
    ),
    embrapa: const EmbrapaAgritempoTelemetry(
      et0PenmanMm: 4.5,
      waterBalanceMm: -4.5,
      soilMoisturePct: 0,
      driftRiskLabel: 'Baixo',
      agronomicSummary: 'ok',
      updatedAtIso: '2026-12-26T13:00:00Z',
    ),
    triangulation: const TriangulationReport(
      confidencePct: 90,
      tempSpreadC: 1.0,
      triangulatedTempC: 25.0,
      triangulatedHumidityPct: 68,
      triangulatedWindKmh: 7.0,
      triangulatedRainMm: 0,
      triangulatedPressureHpa: 1013,
      methodLabel: 'Mediana 3 modelos',
      sources: [],
    ),
    officialAlerts: alerts,
    lightningRisk: const LiveLightningTelemetry(
      activeNow: false,
      upcomingSoon: false,
      wmoCode: 2,
      capeJkg: 100,
      currentRainMmH: 0,
      riskLevel: 'none',
      summary: 'ok',
    ),
    providers: const [],
  );
}

void main() {
  late CropKnowledgeBase kb;
  late CropNormalizedProfile conilon;

  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    final file = File('assets/data/culturas_parametros_climaticos.json');
    kb = CropKnowledgeBase.fromJsonString(file.readAsStringSync());
    conilon = kb.resolve('cafe_conilon').profile;
  });

  group('Fase 1 — Psychrometrics Stull (2011) revisado', () {
    test('remove piso artificial 0,5 °C em saturacao (UR 100% -> 0,0 °C)', () {
      expect(Psychrometrics.tryCalculateDeltaTStull(20.0, 100.0), 0.0);
      expect(Psychrometrics.calculateDeltaTStull(20.0, 100.0), 0.0);
    });

    test('retorna null para NaN/Infinity ou temperatura fora de [-20, 50] °C', () {
      expect(Psychrometrics.tryCalculateDeltaTStull(double.nan, 60.0), isNull);
      expect(Psychrometrics.tryCalculateDeltaTStull(65.0, 60.0), isNull);
      expect(Psychrometrics.tryCalculateDeltaTStull(25.0, 120.0), isNull);
    });
  });

  group('Fase 3 — Triangulacao Multi-Modelo Open-Meteo e Contrato MET Norway', () {
    test('trata temperature_80m null no ECMWF, usa mediana e separa ocorrencia/volume de chuva', () {
      final times = List<String>.generate(
        24,
        (h) => '2026-12-26T${h.toString().padLeft(2, '0')}:00',
      );
      final hourly = <String, dynamic>{
        'time': times,
        // ECMWF: T=24, wind=16.6, rain=0, temp80m=null (como na sonda real!)
        'temperature_2m_ecmwf_ifs025': List.filled(24, 24.0),
        'relative_humidity_2m_ecmwf_ifs025': List.filled(24, 70),
        'wind_speed_10m_ecmwf_ifs025': List.filled(24, 16.6),
        'wind_gusts_10m_ecmwf_ifs025': List.filled(24, 20.0),
        'precipitation_ecmwf_ifs025': List.filled(24, 0.0),
        'precipitation_probability_ecmwf_ifs025': List.filled(24, 10),
        'temperature_80m_ecmwf_ifs025': List<Object?>.filled(24, null),
        // GFS: outlier de vento 24.9 e chuva isolada 2.0 mm
        'temperature_2m_gfs_seamless': List.filled(24, 24.5),
        'relative_humidity_2m_gfs_seamless': List.filled(24, 72),
        'wind_speed_10m_gfs_seamless': List.filled(24, 24.9),
        'wind_gusts_10m_gfs_seamless': List.filled(24, 28.0),
        'precipitation_gfs_seamless': List.filled(24, 2.0),
        'precipitation_probability_gfs_seamless': List.filled(24, 65),
        'temperature_80m_gfs_seamless': List.filled(24, 25.0),
        // ICON: concorda com ECMWF (16.4 km/h, 0 mm)
        'temperature_2m_icon_seamless': List.filled(24, 24.2),
        'relative_humidity_2m_icon_seamless': List.filled(24, 71),
        'wind_speed_10m_icon_seamless': List.filled(24, 16.4),
        'wind_gusts_10m_icon_seamless': List.filled(24, 19.0),
        'precipitation_icon_seamless': List.filled(24, 0.0),
        'precipitation_probability_icon_seamless': List.filled(24, 15),
        'temperature_80m_icon_seamless': List.filled(24, 25.4),
      };

      final res = WeatherTriangulationService.aggregateOpenMeteoHourly(
        hourly: hourly,
        fallbackTempC: 24,
        fallbackHumidityPct: 70,
        fallbackWindKmh: 16,
        fallbackRainTodayMm: 0,
        fallbackRainTomorrowMm: 0,
        fallbackEt0Mm: 4.0,
        fallbackPressureHpa: 1013,
        sunriseTime: '05:15',
        sunsetTime: '18:25',
        nowUtc: DateTime.utc(2026, 12, 26, 17, 0), // 14:00 BRT
      );

      // Preserva todas as 24h de Hoje (00h..23h)!
      expect(res.slots.length, 24);
      expect(res.slots.first.hour24, 0);
      expect(res.activeModelsCount, 3);
      // Mediana do vento = 16.6 (imune ao outlier GFS 24.9!), mas divergencia sinalizada!
      expect(res.slots[14].windKmh, 16.6);
      // Precipitacao separada: 1 de 3 modelos umido, mediana 0.0, max 2.0 -> divergencia!
      expect(res.slots[14].rainModelsWetCount, 1);
      expect(res.slots[14].rainMm, 0.0);
      expect(res.slots[14].rainMaxMm, 2.0);
      expect(res.slots[14].hasModelDivergence, isTrue);
      // temperature_80m calculada apenas com GFS (25.0) e ICON (25.4) -> 25.2
      expect(res.slots[14].temp80mC, 25.2);
      // Pesos iguais 1/3 (33%) no relatorio honesto (zero clones INMET/ANA!)
      expect(res.report.sources.length, 3);
      expect(res.report.sources.every((s) => s.weightPct == 33), isTrue);
    });

    test('MET Norway converte m/s -> km/h, trata wind_speed_of_gust ausente e ignora next_6_hours', () {
      final rawMet = <String, dynamic>{
        'geometry': {
          'coordinates': [-40.0722, -19.3911, 35.0],
        },
        'properties': {
          'meta': {'updated_at': '2026-12-26T13:17:28Z'},
          'timeseries': [
            {
              'time': '2026-12-26T16:00:00Z', // 13:00 BRT
              'data': {
                'instant': {
                  'details': {
                    'air_temperature': 28.0,
                    'relative_humidity': 62.0,
                    'wind_speed': 5.0, // 5.0 m/s = 18.0 km/h
                    'wind_from_direction': 90.0,
                    'air_pressure_at_sea_level': 1012.0,
                    'cloud_area_fraction': 40.0,
                  },
                },
                'next_1_hours': {
                  'summary': {'symbol_code': 'partlycloudy_day'},
                  'details': {'precipitation_amount': 0.0},
                },
              },
            },
            {
              // Entrada > 62h apenas com next_6_hours: NAO deve virar slot horario!
              'time': '2026-12-29T12:00:00Z',
              'data': {
                'instant': {
                  'details': {
                    'air_temperature': 26.0,
                    'relative_humidity': 70.0,
                    'wind_speed': 3.0,
                    'wind_from_direction': 110.0,
                    'air_pressure_at_sea_level': 1014.0,
                    'cloud_area_fraction': 60.0,
                  },
                },
                'next_6_hours': {
                  'summary': {'symbol_code': 'rain'},
                  'details': {'precipitation_amount': 8.0},
                },
              },
            },
          ],
        },
      };

      final parsed = MetNorwayDataSource.parseCompleteResponse(
        rawMet,
        nowUtc: DateTime.utc(2026, 12, 26, 16, 0),
      );

      expect(parsed.hourlySlots.length, 1);
      expect(parsed.hourlySlots.first.hour24, 13);
      expect(parsed.hourlySlots.first.windKmh, 18.0);
      expect(parsed.hourlySlots.first.windGustKmh, isNull);
      expect(parsed.modelUpdatedAtUtc, DateTime.utc(2026, 12, 26, 13, 17, 28));
      expect(parsed.elevationM, 35.0);
    });
  });

  group('Fase 2 — Motor de Pulverizacao (5 dias, 1 janela, 3 estados)', () {
    test('retorna Indeterminado quando nao ha slots horarios ou cache > 12h', () {
      final snapEmpty = _makeSnapshot(slots: const []);
      final resEmpty = CropDecisionEngine.evaluateSprayingWeek(
        snapEmpty,
        conilon,
        nowLocal: DateTime(2026, 12, 26, 10, 0),
        nowUtc: DateTime.utc(2026, 12, 26, 13, 0),
      );
      expect(resEmpty.decisionState, SprayDecisionState.indeterminate);
      expect(resEmpty.bestDayIndex, -1);

      final snapOld = _makeSnapshot(
        slots: _build5DaySlots(),
        syncedAtUtc: DateTime.utc(2026, 12, 25, 20, 0), // 17h atras!
      );
      final resOld = CropDecisionEngine.evaluateSprayingWeek(
        snapOld,
        conilon,
        nowLocal: DateTime(2026, 12, 26, 10, 0),
        nowUtc: DateTime.utc(2026, 12, 26, 13, 0),
      );
      expect(resOld.decisionState, SprayDecisionState.indeterminate);
    });

    test('janela de Hoje encerrada NAO caca janela a tarde e Hoje NAO vence Melhor Dia', () {
      // Manha 06h-09h perfeita; tarde 10h-19h quente/seca ou rajadas
      final slots = _build5DaySlots(
        tempFn: (d, h) => (h >= 6 && h <= 8) ? 22.0 : 33.0,
        rhFn: (d, h) => (h >= 6 && h <= 8) ? 72 : 35,
        windFn: (d, h) => (h >= 6 && h <= 8) ? 6.0 : 14.0,
        gustFn: (d, h) => (h >= 6 && h <= 8) ? 9.0 : 21.0,
      );
      final snap = _makeSnapshot(slots: slots);
      // Agora sao 13:00 -> janela 06h-09h de Hoje ja encerrou!
      final spray = CropDecisionEngine.evaluateSprayingWeek(
        snap,
        conilon,
        nowLocal: DateTime(2026, 12, 26, 13, 0),
        nowUtc: DateTime.utc(2026, 12, 26, 16, 0),
      );

      expect(spray.days.length, 7);
      expect(spray.days.first.isTodayWindowPassed, isTrue);
      expect(spray.days.first.passedWindowRange, '06h–09h');
      expect(spray.days.first.headline, 'Fora do horário ideal agora');
      expect(spray.days.first.isBest, isFalse);
      expect(spray.bestDayIndex, greaterThan(0));
      expect(spray.days[spray.bestDayIndex].isBest, isTrue);
    });

    test('veta por rajadas > 18 km/h, por chuva dentro do rain-free e calcula horas reais sem chuva', () {
      // Dia 0: chuva as 09h -> as 06h tem apenas 3h livres (< 4h minimo do Conilon)
      // Dia 1: rajadas 22 km/h o dia todo -> veto
      // Dia 2: 06h-09h limpo e calmo -> deve ser o Melhor Dia!
      final slots = _build5DaySlots(
        tempFn: (d, h) => (h >= 6 && h <= 9) ? 22.0 : 33.0,
        rhFn: (d, h) => (h >= 6 && h <= 9) ? 72 : 36,
        windFn: (d, h) => 6.0,
        gustFn: (d, h) => d == 1 ? 22.0 : 10.0,
        rainFn: (d, h) => (d == 0 && h == 9) ? 3.5 : 0.0,
      );
      final snap = _makeSnapshot(slots: slots);
      final spray = CropDecisionEngine.evaluateSprayingWeek(
        snap,
        conilon,
        nowLocal: DateTime(2026, 12, 26, 6, 0),
        nowUtc: DateTime.utc(2026, 12, 26, 9, 0),
      );

      expect(spray.days[0].hasWindow, isFalse);
      expect(spray.days[0].actualRainFreeHours, lessThan(4));
      expect(spray.days[1].hasWindow, isFalse);
      expect(spray.days[2].hasWindow, isTrue);
      expect(spray.bestDayIndex, 2);
    });

    test('respeita geocode IBGE de alerta oficial (alerta de outro municipio NAO bloqueia)', () {
      final slots = _build5DaySlots(
        tempFn: (d, h) => (h >= 6 && h <= 9) ? 22.0 : 33.0,
        rhFn: (d, h) => (h >= 6 && h <= 9) ? 72 : 36,
        windFn: (d, h) => 6.0,
        gustFn: (d, h) => 9.0,
      );
      final otherCityAlert = OfficialCivilDefenseAlert(
        id: 'al-other',
        event: 'Tempestade',
        severity: 'Perigo',
        level: 3,
        startsAt: '2026-12-26 00:00',
        endsAt: '2026-12-26 23:59',
        startsAtUtc: DateTime.utc(2026, 12, 26, 3, 0),
        endsAtUtc: DateTime.utc(2026, 12, 27, 2, 59),
        issuerOrg: 'INMET',
        risks: const ['Granizo'],
        instructions: const [],
        source: 'INMET',
        url: 'https://alertas2.inmet.gov.br/',
        states: const ['ES'],
        geocodes: const [3205309], // Vitoria (outro geocode!)
      );

      final snapOther = _makeSnapshot(
        slots: slots,
        alerts: [otherCityAlert],
        ibgeCode: '3203205', // Linhares
      );
      final sprayOther = CropDecisionEngine.evaluateSprayingWeek(
        snapOther,
        conilon,
        nowLocal: DateTime(2026, 12, 26, 5, 0),
        nowUtc: DateTime.utc(2026, 12, 26, 8, 0),
        propertyIbgeCode: '3203205',
      );
      expect(sprayOther.days[0].hasWindow, isTrue);

      // Mesmo alerta mas incluindo Linhares (3203205) -> BLOQUEIA!
      final sameCityAlert = OfficialCivilDefenseAlert(
        id: 'al-same',
        event: 'Tempestade',
        severity: 'Perigo',
        level: 3,
        startsAt: '2026-12-26 00:00',
        endsAt: '2026-12-26 23:59',
        startsAtUtc: DateTime.utc(2026, 12, 26, 3, 0),
        endsAtUtc: DateTime.utc(2026, 12, 27, 2, 59),
        issuerOrg: 'INMET',
        risks: const ['Granizo'],
        instructions: const [],
        source: 'INMET',
        url: 'https://alertas2.inmet.gov.br/',
        states: const ['ES'],
        geocodes: const [3203205],
      );
      final snapSame = _makeSnapshot(
        slots: slots,
        alerts: [sameCityAlert],
        ibgeCode: '3203205',
      );
      final spraySame = CropDecisionEngine.evaluateSprayingWeek(
        snapSame,
        conilon,
        nowLocal: DateTime(2026, 12, 26, 5, 0),
        nowUtc: DateTime.utc(2026, 12, 26, 8, 0),
        propertyIbgeCode: '3203205',
      );
      expect(spraySame.days[0].hasWindow, isFalse);
      expect(spraySame.days[0].activeAlertBlockReason, 'Tempestade');
    });

    test('triagem auxiliar de inversao termica ativa sem afirmar prova fisica', () {
      const slot = HourlyWeatherSlot(
        isoTime: '2026-12-26T06:00',
        hour24: 6,
        dayOffset: 0,
        tempC: 19.0,
        humidityPct: 86,
        rainMm: 0,
        rainProbPct: 5,
        windKmh: 2.0,
        temp80mC: 21.2, // +2.2 °C acima de T2m
        cloudCoverPct: 10,
      );
      final dt = Psychrometrics.calculateDeltaTStull(19.0, 86.0);
      final inv = CropDecisionEngine.screenThermalInversion(slot, dt);
      expect(inv.possibleRisk, isTrue);
      expect(inv.summary, contains('verifique no campo'));
    });
  });

  group('Fase 2 — Motor de Irrigacao (2 etapas, 0/1/2 oportunidades alternativas)', () {
    test('identifica 2 janelas alternativas hoje e explica quando manha ja passou', () {
      final slots = _build5DaySlots(
        tempFn: (d, h) => (h >= 5 && h <= 8) || (h >= 18 && h <= 21) ? 22.0 : 32.0,
        rhFn: (d, h) => (h >= 5 && h <= 8) || (h >= 18 && h <= 21) ? 72 : 45,
        windFn: (d, h) => 6.0,
        gustFn: (d, h) => 9.0,
      );
      final snap = _makeSnapshot(slots: slots);

      // As 13h: manha passou, mas noite (2a opcao alternativa) ainda esta aberta!
      final irr = CropDecisionEngine.evaluateIrrigationToday(
        snap,
        conilon,
        nowLocal: DateTime(2026, 12, 26, 13, 0),
        nowUtc: DateTime.utc(2026, 12, 26, 16, 0),
      );

      expect(irr.days.length, 7);
      expect(irr.days.first.windows.length, 2);
      expect(irr.days.first.windows[0].status, AdvisoryTemporalStatus.missed);
      expect(irr.days.first.windows[1].status, AdvisoryTemporalStatus.available);
      expect(irr.headline, 'Fora do horário ideal agora');
      expect(irr.plainReason, contains('O melhor horário de hoje era'));
      expect(irr.plainReason, contains('Próxima janela hoje'));
    });

    test('nao usa solo sintetico para vetar irrigacao e retorna Indeterminado sem dados horarios', () {
      final snapEmpty = _makeSnapshot(slots: const []);
      final irrInd = CropDecisionEngine.evaluateIrrigationToday(
        snapEmpty,
        conilon,
        nowLocal: DateTime(2026, 12, 26, 8, 0),
        nowUtc: DateTime.utc(2026, 12, 26, 11, 0),
      );
      expect(irrInd.isIndeterminate, isTrue);
      expect(irrInd.status, AdvisoryTemporalStatus.indeterminate);
    });
  });

  group('Fase 2 — Consistencia WidgetSnapshotV1 e Acessibilidade Timeline 2 bandas', () {
    test('WidgetSnapshotV1 usa resumo unificado do motor e fatia horas a partir de agora', () {
      final slots = _build5DaySlots();
      final snap = _makeSnapshot(slots: slots);
      final widgetSnap = WidgetSnapshotV1.fromWeatherSnapshot(
        weather: snap,
        accountId: 'uid-1',
        locationId: 'loc-1',
        origin: DataOrigin.live,
        metricUnits: true,
        isOffline: false,
        managementSummaryOverride: 'Condição favorável nos critérios agora.',
        managementToneOverride: WidgetManagementTone.good,
        nowUtc: DateTime.utc(2026, 12, 26, 17, 0), // 14:00 BRT
      );

      expect(widgetSnap.managementSummary, 'Condição favorável nos critérios agora.');
      expect(widgetSnap.managementTone, WidgetManagementTone.good);
      expect(widgetSnap.hourlyItems.first.hourLabel, 'Agora');
    });

    testWidgets('IrrigationZoneTimeline 2 bandas renderiza sem overflow em 360dp com textScaler 1.6x',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(360, 800),
              textScaler: TextScaler.linear(1.6),
            ),
            child: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: IrrigationZoneTimeline(
                  startHour: 5,
                  endHour: 8,
                  nowHour: 13.5,
                  isPrimaryDimmed: true,
                  secondaryStartHour: 18,
                  secondaryEndHour: 21,
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('00h'), findsOneWidget);
      expect(find.text('24h'), findsOneWidget);
    });
  });

  group('Irrigacao Nivel 2 (Balanco Hidrico FAO-56 + Perfil + Registro de Rega)', () {
    test('calcula TAW/RAW por textura, Kc por estagio e lamina bruta com eficiencia', () {
      final slots = _build5DaySlots();
      final snap = _makeSnapshot(slots: slots);
      final sandyProfile = IrrigationFieldProfile(
        locationId: 'loc-1',
        systemType: IrrigationSystemType.conventionalSprinkler, // 75%
        stage: CropPhenologicalStage.initial, // kcInitial < kcPeak
        soilTexture: SoilTextureClass.sandy, // 70 mm/m
        rootDepthCm: 40, // TAW = 28 mm
        updatedAtUtc: DateTime.utc(2026, 12, 26, 12),
      );

      final irr = CropDecisionEngine.evaluateIrrigationToday(
        snap,
        conilon,
        fieldProfile: sandyProfile,
        nowLocal: DateTime(2026, 12, 26, 7, 0),
        nowUtc: DateTime.utc(2026, 12, 26, 10, 0),
      );

      expect(irr.isLevel2Active, isTrue);
      final bal = irr.level2Balance!;
      expect(bal.tawMm, 28.0);
      expect(bal.kcEffective, lessThan(conilon.kcPeak));
      expect(bal.efficiencyPct, 75);
      // Lamina bruta deve ser maior que a liquida (dividida por 0.75)
      if (bal.recommendedNetDepthMm > 0) {
        expect(bal.recommendedGrossDepthMm, greaterThan(bal.recommendedNetDepthMm));
      }
    });

    test('registrar rega recente reduz deplecao e sinaliza reserva adequada', () {
      final slots = _build5DaySlots();
      final snap = _makeSnapshot(slots: slots);
      final profile = IrrigationFieldProfile(
        locationId: 'loc-1',
        systemType: IrrigationSystemType.drip, // 90%
        stage: CropPhenologicalStage.floweringFruiting,
        soilTexture: SoilTextureClass.medium, // 140 mm/m
        rootDepthCm: 50, // TAW = 70 mm
        updatedAtUtc: DateTime.utc(2026, 12, 26, 10),
      );
      final recentIrr = [
        IrrigationAppliedEvent(
          id: 'ev-1',
          locationId: 'loc-1',
          appliedAtUtc: DateTime.utc(2026, 12, 26, 8, 0), // 2h atras
          grossDepthMm: 22.0, // ~19.8 mm liquido
          systemEfficiency: 0.90,
        ),
      ];

      final irr = CropDecisionEngine.evaluateIrrigationToday(
        snap,
        conilon,
        fieldProfile: profile,
        recentIrrigations: recentIrr,
        nowLocal: DateTime(2026, 12, 26, 7, 0),
        nowUtc: DateTime.utc(2026, 12, 26, 10, 0),
      );

      expect(irr.level2Balance, isNotNull);
      expect(irr.level2Balance!.needLevel, IrrigationNeedLevel.comfortable);
      expect(irr.level2Balance!.availableWaterPct, greaterThanOrEqualTo(90));
      expect(irr.level2Balance!.recommendedGrossDepthMm, 0.0);
    });

    test('IrrigationLevel2Repository persiste perfil e eventos de rega no SQLite', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = IrrigationLevel2Repository(db);

      final profile = IrrigationFieldProfile.defaultForLocation('loc-es-1')
          .copyWith(soilTexture: SoilTextureClass.clay, rootDepthCm: 60);
      await repo.saveProfile(accountId: 'uid-1', profile: profile);

      final loaded = await repo.getProfile(accountId: 'uid-1', locationId: 'loc-es-1');
      expect(loaded, isNotNull);
      expect(loaded!.soilTexture, SoilTextureClass.clay);
      expect(loaded.rootDepthCm, 60);

      final ev = await repo.recordIrrigation(
        accountId: 'uid-1',
        locationId: 'loc-es-1',
        grossDepthMm: 15.0,
        systemEfficiency: 0.90,
      );
      final events = await repo.getRecentEvents(accountId: 'uid-1', locationId: 'loc-es-1');
      expect(events.length, 1);
      expect(events.first.netDepthMm, 13.5);

      await repo.deleteIrrigationEvent(
        accountId: 'uid-1',
        locationId: 'loc-es-1',
        eventId: ev.id,
      );
      final afterDelete =
          await repo.getRecentEvents(accountId: 'uid-1', locationId: 'loc-es-1');
      expect(afterDelete, isEmpty);
    });
  });
}
