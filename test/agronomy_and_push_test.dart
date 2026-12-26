import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:manejo_certo/core/agronomy/crop_decision_engine.dart';
import 'package:manejo_certo/core/agronomy/crop_knowledge_base.dart';
import 'package:manejo_certo/core/agronomy/crop_models.dart';
import 'package:manejo_certo/core/agronomy/psychrometrics.dart';
import 'package:manejo_certo/core/notifications/push_notification_service.dart';
import 'package:manejo_certo/data/models/weather_models.dart';

IntegratedWeatherSnapshot _sampleSnapshot({
  double tempC = 24,
  int humidityPct = 68,
  double windKmh = 6,
  double windGustKmh = 10,
  double todayRainMm = 0,
}) {
  return IntegratedWeatherSnapshot(
    id: 'test-snap',
    farmName: 'Fazenda Teste',
    city: 'Santa Teresa',
    stateUf: 'ES',
    latitude: -19.9355,
    longitude: -40.6003,
    syncedAtUtc: DateTime.utc(2026, 12, 22, 12, 0),
    forecastSource: 'Open-Meteo API',
    currentTempC: tempC,
    feelsLikeC: tempC,
    conditionText: 'Parcialmente nublado',
    conditionIcon: 'cloudSun',
    weatherCode: 2,
    isDay: true,
    humidityPct: humidityPct,
    dewPointC: Psychrometrics.calculateDewPointC(tempC, humidityPct.toDouble()),
    deltaTStullC:
        Psychrometrics.calculateDeltaTStull(tempC, humidityPct.toDouble()),
    pressureHpa: 1015,
    windSpeedKmh: windKmh,
    windGustKmh: windGustKmh,
    windDirectionDeg: 90,
    windCardinal: 'L',
    uvIndex: 7,
    visibilityKm: 10,
    todayRainMm: todayRainMm,
    tomorrowRainMm: 2,
    et0Mm: 3.8,
    sunriseTime: '05:30',
    sunsetTime: '18:15',
    highTempC: 29,
    lowTempC: 19,
    hourlySlots: const [],
    daily: const [],
    inmetStation: const InmetStationTelemetry(
      stationCode: 'A613',
      stationName: 'Santa Teresa',
      municipality: 'Santa Teresa',
      uf: 'ES',
      latitude: -19.93,
      longitude: -40.60,
      distanceKm: 4,
      temperatureC: 24,
      humidityPct: 68,
      dewPointC: 17.8,
      pressureHpa: 1015,
      windSpeedKmh: 6,
      windGustKmh: 10,
      windDirectionDeg: 90,
      solarRadiationKj: 1500,
      rainLastHourMm: 0,
      rain24hMm: 0,
      measuredAt: 'ref',
    ),
    nearbyStations: const [],
    anaHydro: const AnaHydroStationTelemetry(
      stationCode: '56990805',
      stationName: 'Santa Teresa',
      riverName: 'Timbui',
      basinName: 'Reis Magos',
      municipality: 'Santa Teresa',
      uf: 'ES',
      riverLevelCm: 120,
      alertLevelCm: 350,
      flowRateM3s: 12.4,
      accumulatedRain24hMm: 0,
      accumulatedRain72hMm: 4,
      hydroStatus: 'Normal',
      measuredAt: 'ref',
    ),
    embrapa: const EmbrapaAgritempoTelemetry(
      et0PenmanMm: 3.8,
      waterBalanceMm: -3.8,
      soilMoisturePct: 50,
      driftRiskLabel: 'Baixo',
      agronomicSummary: 'ok',
      updatedAtIso: '2026-12-22T12:00:00Z',
    ),
    triangulation: const TriangulationReport(
      confidencePct: 92,
      tempSpreadC: 0.5,
      triangulatedTempC: 24,
      triangulatedHumidityPct: 68,
      triangulatedWindKmh: 6,
      triangulatedRainMm: 0,
      triangulatedPressureHpa: 1015,
      methodLabel: 'Open-Meteo + ref',
      sources: [],
    ),
    officialAlerts: const [],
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

  setUpAll(() {
    final file = File('assets/data/culturas_parametros_climaticos.json');
    kb = CropKnowledgeBase.fromJsonString(file.readAsStringSync());
  });

  group('CropKnowledgeBase (46 culturas oficiais)', () {
    test('carrega as 46 culturas do JSON oficial', () {
      expect(kb.profiles.length, 46);
      final conilon = kb.resolve('Conilon');
      expect(conilon.isMatched, isTrue);
      expect(conilon.profile.id, 'cafe_conilon');
    });

    test('nao mascara cultura desconhecida como Cafe Conilon', () {
      final unknown = kb.resolve('Cultivo Inexistente XYZ');
      expect(unknown.isMatched, isFalse);
      expect(unknown.isCustomUnknown, isTrue);
      expect(unknown.profile.id, 'generico');
    });
  });

  group('CropDecisionEngine com Delta-T Stull (2011) — Q7', () {
    test('usa Stull (2011) em vez de (100 - UR)/5', () {
      final conilon = kb.resolve('cafe_conilon').profile;
      const slot = HourlyWeatherSlot(
        isoTime: '2026-12-22T07:00',
        hour24: 7,
        dayOffset: 0,
        tempC: 30,
        humidityPct: 50,
        rainMm: 0,
        rainProbPct: 10,
        windKmh: 6,
      );
      final eval = CropDecisionEngine.evaluateSpraySlot(slot, const [], conilon);
      final expectedStull = Psychrometrics.calculateDeltaTStull(30, 50);
      expect(eval.deltaTStullC, expectedStull);
      expect(eval.deltaTStullC, isNot(closeTo((100 - 50) / 5.0, 0.2)));
    });

    test('sinaliza avaliacao de solo quando ha confirmacao local de chuva forte', () {
      final snap = _sampleSnapshot(todayRainMm: 0);
      final digest = CropDecisionEngine.buildCropAdvisoryDigest(
        telemetry: snap,
        knowledgeBase: kb,
        cropNameOrId: 'Café Conilon',
        recentRainConfirmation: LocalRainConfirmationKind.heavyRain,
        nowLocal: DateTime(2026, 12, 22, 7, 0),
        nowUtc: DateTime.utc(2026, 12, 22, 10, 0),
      );
      expect(digest.irrigation.status, AdvisoryTemporalStatus.unfavorable);
      expect(digest.irrigation.statusLabel, 'Avaliar solo');
      expect(digest.spraying.days.length, 5);
      // Sem slots horarios reais, pulverizacao retorna estado explicito Indeterminado
      expect(digest.spraying.decisionState, SprayDecisionState.indeterminate);
    });
  });

  group('PushNotificationService (F11A allowlist e canais)', () {
    test('resolve canais Android por severidade e bloqueia rotas externas', () {
      expect(
        PushNotificationService.resolveChannelId('urgent'),
        PushNotificationService.channelUrgentId,
      );
      expect(
        PushNotificationService.resolveChannelId('warning'),
        PushNotificationService.channelAttentionId,
      );
      expect(
        PushNotificationService.resolveChannelId('info'),
        PushNotificationService.channelGeneralId,
      );
      expect(
        PushNotificationService.resolveSafeRoute({'route': '/radar'}),
        '/radar',
      );
      expect(
        PushNotificationService.resolveSafeRoute({
          'route': 'https://evil.example/phish',
        }),
        '/alertas',
      );
    });
  });
}
