import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:manejo_certo/core/agronomy/crop_decision_engine.dart';
import 'package:manejo_certo/core/agronomy/crop_knowledge_base.dart';
import 'package:manejo_certo/core/agronomy/crop_models.dart';
import 'package:manejo_certo/core/firebase/firebase_runtime.dart';
import 'package:manejo_certo/core/home_widget/home_widget_bridge.dart';
import 'package:manejo_certo/core/home_widget/widget_snapshot.dart';
import 'package:manejo_certo/core/network/cached_resource.dart';
import 'package:manejo_certo/core/notifications/alert_resolution_store.dart';
import 'package:manejo_certo/core/notifications/push_notification_service.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/core/update/app_update_service.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/models/account_models.dart';
import 'package:manejo_certo/data/models/alert_models.dart';
import 'package:manejo_certo/data/models/weather_models.dart';
import 'package:manejo_certo/data/repositories/weather_repository.dart';
import 'package:manejo_certo/shared/widgets/brand_logo.dart';

IntegratedWeatherSnapshot _buildTestSnapshot({
  int weatherCode = 2,
  double todayRainMm = 0,
  List<DailyForecastItem>? daily,
  List<HourlyWeatherSlot>? hourlySlots,
}) {
  final nowUtc = DateTime.utc(2026, 12, 24, 15);
  final defaultSlots = hourlySlots ??
      <HourlyWeatherSlot>[
        for (var d = 0; d < 7; d++)
          for (var h = 0; h < 24; h++)
            HourlyWeatherSlot(
              isoTime:
                  '2026-12-${(24 + d).toString().padLeft(2, '0')}T${h.toString().padLeft(2, '0')}:00',
              hour24: h,
              dayOffset: d,
              tempC: (h >= 5 && h <= 8) ? 22 : 29,
              humidityPct: (h >= 5 && h <= 8) ? 72 : 55,
              rainMm: d == 1 ? 1.0 : 0.0,
              rainProbPct: d == 1 ? 80 : 10,
              windKmh: 7.0,
              windGustKmh: 10.0,
              et0Mm: 0.2,
              modelsCount: 3,
              rainModelsWetCount: d == 1 ? 3 : 0,
            ),
      ];
  return IntegratedWeatherSnapshot(
    id: 'test-v220',
    farmName: 'Fazenda Teste',
    city: 'Vitória',
    stateUf: 'ES',
    latitude: -20.31,
    longitude: -40.31,
    syncedAtUtc: nowUtc,
    forecastSource: 'Open-Meteo API',
    currentTempC: 26,
    feelsLikeC: 27,
    conditionText: 'Sol entre nuvens',
    conditionIcon: 'cloudSun',
    weatherCode: weatherCode,
    isDay: true,
    humidityPct: 62,
    dewPointC: 18,
    deltaTStullC: 4.6,
    pressureHpa: 1014,
    windSpeedKmh: 8,
    windGustKmh: 12,
    windDirectionDeg: 90,
    windCardinal: 'L',
    uvIndex: 7,
    visibilityKm: 10,
    todayRainMm: todayRainMm,
    tomorrowRainMm: 2,
    et0Mm: 4.5,
    sunriseTime: '05:30',
    sunsetTime: '18:15',
    highTempC: 30,
    lowTempC: 20,
    hourlySlots: defaultSlots,
    daily: daily ??
        const [
          DailyForecastItem(
            dateIso: '2026-12-24',
            dayLabel: 'Hoje',
            iconName: 'cloudSun',
            rainProbPct: 15,
            rainSumMm: 0,
            minTempC: 20,
            maxTempC: 30,
            rangeStartPct: 10,
            rangeWidthPct: 60,
          ),
          DailyForecastItem(
            dateIso: '2026-12-25',
            dayLabel: 'Sex.',
            iconName: 'cloudRain',
            rainProbPct: 80,
            rainSumMm: 18,
            minTempC: 19,
            maxTempC: 26,
            rangeStartPct: 10,
            rangeWidthPct: 50,
          ),
          DailyForecastItem(
            dateIso: '2026-12-26',
            dayLabel: 'Sáb.',
            iconName: 'sun',
            rainProbPct: 10,
            rainSumMm: 0,
            minTempC: 20,
            maxTempC: 31,
            rangeStartPct: 10,
            rangeWidthPct: 65,
          ),
        ],
    inmetStation: const InmetStationTelemetry(
      stationCode: 'A612',
      stationName: 'Vitória',
      municipality: 'Vitória',
      uf: 'ES',
      latitude: -20.31,
      longitude: -40.31,
      distanceKm: 5,
      temperatureC: 26,
      humidityPct: 62,
      dewPointC: 18,
      pressureHpa: 1014,
      windSpeedKmh: 8,
      windGustKmh: 12,
      windDirectionDeg: 90,
      solarRadiationKj: 1200,
      rainLastHourMm: 0,
      rain24hMm: 0,
      measuredAt: 'agora',
    ),
    nearbyStations: const [],
    anaHydro: const AnaHydroStationTelemetry(
      stationCode: '56990805',
      stationName: 'Vitória',
      riverName: 'Santa Maria',
      basinName: 'Litoral ES',
      municipality: 'Vitória',
      uf: 'ES',
      riverLevelCm: 120,
      alertLevelCm: 350,
      flowRateM3s: 18.4,
      accumulatedRain24hMm: 0,
      accumulatedRain72hMm: 2,
      hydroStatus: 'Normal',
      measuredAt: 'agora',
    ),
    embrapa: const EmbrapaAgritempoTelemetry(
      et0PenmanMm: 4.5,
      waterBalanceMm: -3.0,
      soilMoisturePct: 48,
      driftRiskLabel: 'Baixo',
      agronomicSummary: 'Estável',
      updatedAtIso: '2026-12-24T15:00:00Z',
    ),
    triangulation: const TriangulationReport(
      confidencePct: 92,
      tempSpreadC: 0.5,
      triangulatedTempC: 26,
      triangulatedHumidityPct: 62,
      triangulatedWindKmh: 8,
      triangulatedRainMm: 0,
      triangulatedPressureHpa: 1014,
      methodLabel: 'IDW 3 fontes',
      sources: <TriangulationSourceWeight>[],
    ),
    officialAlerts: const [],
    lightningRisk: const LiveLightningTelemetry(
      activeNow: false,
      upcomingSoon: false,
      wmoCode: 2,
      capeJkg: 200,
      currentRainMmH: 0,
      riskLevel: 'none',
      summary: 'Sem atividade elétrica.',
    ),
    providers: const [],
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  group('v2.20 Refinements', () {
    test('Irrigation 5-day selector defaults to Hoje and flags rainy future day', () {
      final snap = _buildTestSnapshot();
      final crop = CropKnowledgeBase.genericFallback;
      final irr = CropDecisionEngine.evaluateIrrigationToday(
        snap,
        crop,
        nowLocal: DateTime(2026, 12, 24, 9),
        nowUtc: DateTime.utc(2026, 12, 24, 15),
      );

      expect(irr.days.length, 7);
      expect(irr.days.first.dayOffset, 0);
      expect(irr.days.first.dayLabel, 'Hoje');
      expect(irr.days[1].status, AdvisoryTemporalStatus.unfavorable);
      expect(irr.days[1].statusLabel, 'Avaliar solo');
      expect(irr.days[2].status, isNot(AdvisoryTemporalStatus.unfavorable));
    });

    test('classifyDailyCondition distinguishes sunny, overcast, fog, rain and storm', () {
      final sunny = WeatherRepository.classifyDailyCondition(
        dayCode: 1,
        rainProbPct: 10,
        rainSumMm: 0,
        daySlots: const [
          HourlyWeatherSlot(
            isoTime: '2026-12-24T12:00',
            hour24: 12,
            dayOffset: 0,
            tempC: 29,
            humidityPct: 52,
            rainMm: 0,
            rainProbPct: 10,
            windKmh: 7,
            weatherCode: 0,
            cloudCoverPct: 12,
          ),
        ],
        sunshineDurationSec: 38000,
      );
      expect(sunny.icon, 'sun');
      expect(sunny.label, 'Ensolarado');

      final overcast = WeatherRepository.classifyDailyCondition(
        dayCode: 3,
        rainProbPct: 20,
        rainSumMm: 0,
        daySlots: const [
          HourlyWeatherSlot(
            isoTime: '2026-12-24T12:00',
            hour24: 12,
            dayOffset: 0,
            tempC: 23,
            humidityPct: 78,
            rainMm: 0,
            rainProbPct: 20,
            windKmh: 9,
            weatherCode: 3,
            cloudCoverPct: 90,
          ),
        ],
        sunshineDurationSec: 5000,
      );
      expect(overcast.icon, 'cloud');
      expect(overcast.label, 'Nublado');

      final fog = WeatherRepository.classifyDailyCondition(
        dayCode: 45,
        rainProbPct: 15,
        rainSumMm: 0,
        daySlots: const [],
      );
      expect(fog.icon, 'fog');
      expect(fog.label, 'Neblina');

      final storm = WeatherRepository.classifyDailyCondition(
        dayCode: 3,
        rainProbPct: 85,
        rainSumMm: 22,
        daySlots: const [],
        hasStormOfficialAlert: true,
      );
      expect(storm.icon, 'cloudLightning');
      expect(storm.label, 'Tempestade');
    });

    test('WidgetSnapshotV1 preserves solarPhase and fog icon through JSON round-trip', () {
      final snap = _buildTestSnapshot(weatherCode: 45);
      final widgetSnap = WidgetSnapshotV1.fromWeatherSnapshot(
        weather: snap,
        accountId: 'uid-1',
        locationId: 'loc-1',
        origin: DataOrigin.live,
        metricUnits: true,
        isOffline: false,
        solarPhase: 'dusk',
      );
      expect(widgetSnap.conditionIcon, 'fog');
      expect(widgetSnap.solarPhase, 'dusk');

      final parsed = WidgetSnapshotV1.tryFromJsonString(widgetSnap.toJsonString());
      expect(parsed, isNotNull);
      expect(parsed!.conditionIcon, 'fog');
      expect(parsed.solarPhase, 'dusk');
    });

    test('Notification channels & UserPreferencesModel notificationCategories round-trip', () {
      expect(
        PushNotificationService.resolveChannelId('weather'),
        PushNotificationService.channelWeatherId,
      );
      expect(
        PushNotificationService.resolveChannelId('management'),
        PushNotificationService.channelManagementId,
      );

      const prefs = UserPreferencesModel(
        notificationCategories: NotificationCategoriesPreferences(
          officialAlerts: true,
          weatherChanges: true,
          managementWindows: false,
          dailySummary: true,
        ),
      );
      final roundTrip = UserPreferencesModel.fromJson(prefs.toJson());
      expect(roundTrip.notificationCategories.officialAlerts, isTrue);
      expect(roundTrip.notificationCategories.weatherChanges, isTrue);
      expect(roundTrip.notificationCategories.managementWindows, isFalse);
      expect(roundTrip.notificationCategories.dailySummary, isTrue);
    });

    testWidgets('AppLoadingScreen e AppWeatherLoadingCard renderizam sem overflow', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: AppLoadingScreen(solarPhase: SolarPhase.dusk),
          ),
        ),
      );
      expect(find.text('Carregando ManejoCerto...'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: AppWeatherLoadingCard(locationLabel: 'Vitória, ES'),
            ),
          ),
        ),
      );
      expect(find.text('Sincronizando Vitória, ES'), findsOneWidget);
    });

    test('AppUpdateService compara versoes, valida allowlist e extrai SHA-256', () {
      expect(AppUpdateService.compareVersions('v2.23.0', '2.22.0'), greaterThan(0));
      expect(AppUpdateService.compareVersions('2.22.1', '2.22.0'), greaterThan(0));
      expect(AppUpdateService.compareVersions('2.22.0', '2.22.0'), 0);
      expect(AppUpdateService.compareVersions('v2.21.5', '2.22.0'), lessThan(0));
      expect(
        AppUpdateService.isAllowedDownloadUrl(
          'https://github.com/AlexandreBolsoni/ManejoCertoApp/releases/download/v2.23.0/ManejoCerto-Android.apk',
        ),
        isTrue,
      );
      expect(
        AppUpdateService.isAllowedDownloadUrl('https://evil.example.com/app.apk'),
        isFalse,
      );
      expect(
        AppUpdateService.extractSha256Hex(
          '0840ECC917B957ED50E889A0E15C667AD130AEFE20192B59633760577A06738D  ManejoCerto-Android.apk',
        ),
        '0840ecc917b957ed50e889a0e15c667ad130aefe20192b59633760577a06738d',
      );
    });

    test('WidgetVisualStyle usa Tradicional como padrao e preserva round-trip (v2.22.1)', () {
      expect(WidgetVisualStyle.fromStorage(null), WidgetVisualStyle.traditional);
      expect(WidgetVisualStyle.fromStorage('desconhecido'), WidgetVisualStyle.traditional);
      expect(WidgetVisualStyle.fromStorage('atmospheric'), WidgetVisualStyle.atmospheric);
      expect(WidgetVisualStyle.fromStorage('neutral'), WidgetVisualStyle.neutral);
      for (final style in WidgetVisualStyle.values) {
        expect(WidgetVisualStyle.fromStorage(style.storageKey), style);
      }
    });

    test('PushNotificationService gera assinatura semantica estavel para alertas oficiais (v2.22.2)', () {
      final a1 = OfficialCivilDefenseAlert(
        id: 'inmet-001',
        event: 'Onda de Calor',
        severity: 'Perigo',
        level: 2,
        startsAt: '25/12 12:00',
        endsAt: '27/12 18:00',
        issuerOrg: 'INMET',
        risks: const ['Calor extremo'],
        instructions: const ['Hidrate-se'],
        source: 'INMET',
        url: '',
        states: const ['ES'],
        endsAtUtc: DateTime.utc(2026, 12, 27, 18),
      );
      final a2 = OfficialCivilDefenseAlert(
        id: 'inmet-999-regenerated',
        event: '  onda   de calor ',
        severity: 'Perigo',
        level: 2,
        startsAt: '25/12 12:00',
        endsAt: '27/12 21:00',
        issuerOrg: 'INMET',
        risks: const ['Calor extremo'],
        instructions: const ['Hidrate-se'],
        source: 'INMET',
        url: '',
        states: const ['ES'],
        endsAtUtc: DateTime.utc(2026, 12, 27, 21),
      );
      expect(
        PushNotificationService.buildOfficialAlertSignature(a1),
        PushNotificationService.buildOfficialAlertSignature(a2),
      );
    });

    test('PushNotificationService persiste deduplicacao no Drift e nao repete alerta ao reabrir o app (v2.22.2)', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final shownTitles = <String>[];
      final nowUtc = DateTime.utc(2026, 12, 25, 19, 30);

      final alert = OfficialCivilDefenseAlert(
        id: 'inmet-heat-1',
        event: 'Onda de Calor',
        severity: 'Perigo',
        level: 2,
        startsAt: '25/12 12:00',
        endsAt: '27/12 21:00',
        issuerOrg: 'INMET',
        risks: const ['Calor extremo'],
        instructions: const ['Hidrate-se e evite exposição ao sol.'],
        source: 'INMET',
        url: '',
        states: const ['ES'],
        endsAtUtc: DateTime.utc(2026, 12, 27, 21),
      );
      final base = _buildTestSnapshot();
      final snapWithAlert = IntegratedWeatherSnapshot(
        id: base.id,
        farmName: base.farmName,
        city: base.city,
        stateUf: base.stateUf,
        latitude: base.latitude,
        longitude: base.longitude,
        syncedAtUtc: nowUtc,
        forecastSource: base.forecastSource,
        currentTempC: base.currentTempC,
        feelsLikeC: base.feelsLikeC,
        conditionText: base.conditionText,
        conditionIcon: base.conditionIcon,
        weatherCode: base.weatherCode,
        isDay: base.isDay,
        humidityPct: base.humidityPct,
        dewPointC: base.dewPointC,
        deltaTStullC: base.deltaTStullC,
        pressureHpa: base.pressureHpa,
        windSpeedKmh: base.windSpeedKmh,
        windGustKmh: base.windGustKmh,
        windDirectionDeg: base.windDirectionDeg,
        windCardinal: base.windCardinal,
        uvIndex: base.uvIndex,
        visibilityKm: base.visibilityKm,
        todayRainMm: base.todayRainMm,
        tomorrowRainMm: base.tomorrowRainMm,
        et0Mm: base.et0Mm,
        sunriseTime: base.sunriseTime,
        sunsetTime: base.sunsetTime,
        highTempC: base.highTempC,
        lowTempC: base.lowTempC,
        hourlySlots: base.hourlySlots,
        daily: base.daily,
        inmetStation: base.inmetStation,
        nearbyStations: base.nearbyStations,
        anaHydro: base.anaHydro,
        embrapa: base.embrapa,
        triangulation: base.triangulation,
        officialAlerts: [alert],
        lightningRisk: base.lightningRisk,
        providers: base.providers,
      );

      // 1a abertura do app: dispara a notificacao uma unica vez
      final service1 = PushNotificationService(
        FirebaseRuntime(),
        preferencesDao: db.preferencesDao,
        localShowOverride: ({
          required title,
          required body,
          required channelId,
          required route,
        }) async {
          shownTitles.add(title);
        },
      );
      await service1.evaluateAndNotifyLocalConditions(
        snapshot: snapWithAlert,
        prefs: const UserPreferencesModel(notificationsEnabled: true),
        nowUtc: nowUtc,
      );
      await service1.dispose();
      expect(shownTitles, ['INMET: Onda de Calor']);

      // 2a abertura do app (nova instancia em memoria, mesmo Drift): NAO pode repetir!
      final service2 = PushNotificationService(
        FirebaseRuntime(),
        preferencesDao: db.preferencesDao,
        localShowOverride: ({
          required title,
          required body,
          required channelId,
          required route,
        }) async {
          shownTitles.add(title);
        },
      );
      await service2.evaluateAndNotifyLocalConditions(
        snapshot: snapWithAlert,
        prefs: const UserPreferencesModel(notificationsEnabled: true),
        nowUtc: nowUtc.add(const Duration(minutes: 2)),
      );
      await service2.dispose();
      expect(shownTitles.length, 1);
    });

    test('AlertResolutionStore silencia alerta resolvido e reabre/renotifica se o orgao atualizar (v2.22.3)', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final shownTitles = <String>[];
      final nowUtc = DateTime.utc(2026, 12, 25, 20, 0);

      final alertV1 = OfficialCivilDefenseAlert(
        id: 'inmet-heat-99',
        event: 'Onda de Calor',
        severity: 'Perigo',
        level: 2,
        startsAt: '25/12 12:00',
        endsAt: '27/12 18:00',
        issuerOrg: 'INMET',
        risks: const ['Calor extremo'],
        instructions: const ['Hidrate-se.'],
        source: 'INMET',
        url: '',
        states: const ['ES'],
        endsAtUtc: DateTime.utc(2026, 12, 27, 18),
      );
      final fp1 = AlertResolutionStore.fingerprintForModel(alertV1);

      // Usuario resolve o alerta na revisao v1
      await AlertResolutionStore.save(
        db.preferencesDao,
        {
          alertV1.id: AlertResolutionRecord(
            status: AlertUserStatus.resolved,
            revisionFingerprint: fp1,
            updatedAtUtc: nowUtc,
          ),
        },
        nowUtc: nowUtc,
      );

      final base = _buildTestSnapshot();
      IntegratedWeatherSnapshot wrapAlert(OfficialCivilDefenseAlert a) =>
          IntegratedWeatherSnapshot(
            id: base.id,
            farmName: base.farmName,
            city: base.city,
            stateUf: base.stateUf,
            latitude: base.latitude,
            longitude: base.longitude,
            syncedAtUtc: nowUtc,
            forecastSource: base.forecastSource,
            currentTempC: base.currentTempC,
            feelsLikeC: base.feelsLikeC,
            conditionText: base.conditionText,
            conditionIcon: base.conditionIcon,
            weatherCode: base.weatherCode,
            isDay: base.isDay,
            humidityPct: base.humidityPct,
            dewPointC: base.dewPointC,
            deltaTStullC: base.deltaTStullC,
            pressureHpa: base.pressureHpa,
            windSpeedKmh: base.windSpeedKmh,
            windGustKmh: base.windGustKmh,
            windDirectionDeg: base.windDirectionDeg,
            windCardinal: base.windCardinal,
            uvIndex: base.uvIndex,
            visibilityKm: base.visibilityKm,
            todayRainMm: base.todayRainMm,
            tomorrowRainMm: base.tomorrowRainMm,
            et0Mm: base.et0Mm,
            sunriseTime: base.sunriseTime,
            sunsetTime: base.sunsetTime,
            highTempC: base.highTempC,
            lowTempC: base.lowTempC,
            hourlySlots: base.hourlySlots,
            daily: base.daily,
            inmetStation: base.inmetStation,
            nearbyStations: base.nearbyStations,
            anaHydro: base.anaHydro,
            embrapa: base.embrapa,
            triangulation: base.triangulation,
            officialAlerts: [a],
            lightningRisk: base.lightningRisk,
            providers: base.providers,
          );

      final service = PushNotificationService(
        FirebaseRuntime(),
        preferencesDao: db.preferencesDao,
        localShowOverride: ({
          required title,
          required body,
          required channelId,
          required route,
        }) async {
          shownTitles.add(title);
        },
      );
      addTearDown(service.dispose);

      // Mesma revisao -> nao deve notificar
      await service.evaluateAndNotifyLocalConditions(
        snapshot: wrapAlert(alertV1),
        prefs: const UserPreferencesModel(notificationsEnabled: true),
        nowUtc: nowUtc.add(const Duration(minutes: 5)),
      );
      expect(shownTitles, isEmpty);

      // Orgao atualiza o alerta (sobe severidade para Grande Perigo / estende vigencia)
      final alertV2 = OfficialCivilDefenseAlert(
        id: 'inmet-heat-99',
        event: 'Onda de Calor',
        severity: 'Grande Perigo',
        level: 3,
        startsAt: '25/12 12:00',
        endsAt: '28/12 20:00',
        issuerOrg: 'INMET',
        risks: const ['Calor extremo'],
        instructions: const ['Evite atividades ao ar livre.'],
        source: 'INMET',
        url: '',
        states: const ['ES'],
        endsAtUtc: DateTime.utc(2026, 12, 28, 20),
      );
      final records = await AlertResolutionStore.load(db.preferencesDao, nowUtc: nowUtc);
      final stV2 = AlertResolutionStore.evaluate(
        records: records,
        alertId: alertV2.id,
        currentFingerprint: AlertResolutionStore.fingerprintForModel(alertV2),
      );
      expect(stV2.isActive, isTrue);
      expect(stV2.wasUpdatedByAgency, isTrue);

      await service.evaluateAndNotifyLocalConditions(
        snapshot: wrapAlert(alertV2),
        prefs: const UserPreferencesModel(notificationsEnabled: true),
        nowUtc: nowUtc.add(const Duration(minutes: 10)),
      );
      expect(shownTitles, ['Atualizado · INMET: Onda de Calor']);
    });

    test('AppUpdateState exibe pilula flutuante apenas quando minimizado em download/pronto (v2.22.3)', () {
      const release = AppReleaseInfo(
        tagName: 'v2.22.3',
        version: '2.22.3',
        apkDownloadUrl:
            'https://github.com/AlexandreBolsoni/ManejoCertoApp/releases/download/v2.22.3/ManejoCerto-Android.apk',
        releasePageUrl:
            'https://github.com/AlexandreBolsoni/ManejoCertoApp/releases/tag/v2.22.3',
        releaseNotes: 'Notas',
      );
      const openDownloading = AppUpdateState(
        stage: AppUpdateStage.downloading,
        availableRelease: release,
        isMinimized: false,
      );
      expect(openDownloading.showFloatingPill, isFalse);

      final minimizedDownloading = openDownloading.copyWith(isMinimized: true);
      expect(minimizedDownloading.showFloatingPill, isTrue);

      final minimizedReady = minimizedDownloading.copyWith(
        stage: AppUpdateStage.readyToInstall,
      );
      expect(minimizedReady.showFloatingPill, isTrue);
      expect(minimizedReady.hasUpdate, isTrue);
    });

    test('AppUpdateService.parseReleaseJson aceita APK versionado e compara salto direto (v2.24.4)', () {
      final rel = AppUpdateService.parseReleaseJson({
        'tag_name': '2.24.4',
        'draft': false,
        'prerelease': false,
        'html_url': 'https://github.com/AlexandreBolsoni/ManejoCertoApp/releases/tag/2.24.4',
        'body': 'Notas v2.24.4',
        'assets': [
          {
            'name': 'ManejoCerto-v2.24.4.apk',
            'size': 75000000,
            'browser_download_url':
                'https://github.com/AlexandreBolsoni/ManejoCertoApp/releases/download/2.24.4/ManejoCerto-v2.24.4.apk',
          },
          {
            'name': 'ManejoCerto-v2.24.4.apk.sha256',
            'size': 91,
            'browser_download_url':
                'https://github.com/AlexandreBolsoni/ManejoCertoApp/releases/download/2.24.4/ManejoCerto-v2.24.4.apk.sha256',
          },
        ],
      });
      expect(rel, isNotNull);
      expect(rel!.version, '2.24.4');
      expect(rel.apkDownloadUrl, endsWith('ManejoCerto-v2.24.4.apk'));
      expect(rel.sha256DownloadUrl, endsWith('ManejoCerto-v2.24.4.apk.sha256'));
      expect(AppUpdateService.compareVersions(rel.version, '2.23.0'), greaterThan(0));
      expect(AppUpdateService.compareVersions(rel.version, '2.22.3'), greaterThan(0));
    });
  });
}
