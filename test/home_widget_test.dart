import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:manejo_certo/core/home_widget/home_widget_bridge.dart';
import 'package:manejo_certo/core/home_widget/widget_deep_link.dart';
import 'package:manejo_certo/core/home_widget/widget_snapshot.dart';
import 'package:manejo_certo/core/network/cached_resource.dart';
import 'package:manejo_certo/core/theme/weather_atmosphere.dart';
import 'package:manejo_certo/data/models/alert_models.dart';
import 'package:manejo_certo/data/models/market_models.dart';
import 'package:manejo_certo/data/models/weather_models.dart';

class _FakeHomeWidgetAdapter implements HomeWidgetPlatformAdapter {
  final Map<String, Object?> storage = {};
  final List<String> updatedProviders = [];
  final StreamController<Uri?> clickController = StreamController<Uri?>.broadcast();
  Uri? initialLaunchUri;
  FutureOr<void> Function(Uri? uri)? registeredCallback;

  @override
  Future<T?> getWidgetData<T>(String key) async {
    final value = storage[key];
    return value is T ? value : null;
  }

  @override
  Future<Uri?> initiallyLaunchedFromHomeWidget() async => initialLaunchUri;

  @override
  Future<bool?> registerInteractivityCallback(
    FutureOr<void> Function(Uri? uri) callback,
  ) async {
    registeredCallback = callback;
    return true;
  }

  @override
  Future<bool?> saveWidgetData<T>(String key, T? value) async {
    storage[key] = value;
    return true;
  }

  @override
  Future<bool?> updateWidget({required String qualifiedAndroidName}) async {
    updatedProviders.add(qualifiedAndroidName);
    return true;
  }

  @override
  Stream<Uri?> get widgetClicked => clickController.stream;

  void dispose() {
    unawaited(clickController.close());
  }
}

IntegratedWeatherSnapshot _buildSampleWeather({
  double tempC = 26.4,
  int humidityPct = 62,
  double windKmh = 8.5,
  double rainMm = 0.0,
  double deltaTStullC = 4.6,
  List<OfficialCivilDefenseAlert> alerts = const [],
  bool lightningActive = false,
  DateTime? syncedAtUtc,
}) {
  return IntegratedWeatherSnapshot(
    id: 'loc_1',
    farmName: 'Fazenda Boa Vista',
    city: 'Vitoria',
    stateUf: 'ES',
    latitude: -20.3155,
    longitude: -40.3128,
    syncedAtUtc: syncedAtUtc ?? DateTime.utc(2026, 12, 19, 17, 30),
    forecastSource: 'Open-Meteo API',
    currentTempC: tempC,
    feelsLikeC: tempC + 1,
    conditionText: 'Parcialmente nublado',
    conditionIcon: 'cloudSun',
    weatherCode: 2,
    isDay: true,
    humidityPct: humidityPct,
    dewPointC: 18.2,
    deltaTStullC: deltaTStullC,
    pressureHpa: 1014,
    windSpeedKmh: windKmh,
    windGustKmh: windKmh + 5,
    windDirectionDeg: 120,
    windCardinal: 'SE',
    uvIndex: 6,
    visibilityKm: 10,
    todayRainMm: rainMm,
    tomorrowRainMm: 2.0,
    et0Mm: 3.4,
    sunriseTime: '05:10',
    sunsetTime: '18:20',
    highTempC: 30,
    lowTempC: 20,
    hourlySlots: const [],
    daily: const [],
    embrapa: const EmbrapaAgritempoTelemetry(
      et0PenmanMm: 3.4,
      waterBalanceMm: 5,
      soilMoisturePct: 68,
      driftRiskLabel: 'Baixo',
      agronomicSummary: 'Condições adequadas',
      updatedAtIso: '2026-12-19T17:00:00Z',
    ),
    triangulation: const TriangulationReport(
      confidencePct: 90,
      tempSpreadC: 0.4,
      triangulatedTempC: 26.4,
      triangulatedHumidityPct: 62,
      triangulatedWindKmh: 8.5,
      triangulatedRainMm: 0,
      triangulatedPressureHpa: 1014,
      methodLabel: 'Open-Meteo',
      sources: [],
    ),
    officialAlerts: alerts,
    lightningRisk: LiveLightningTelemetry(
      activeNow: lightningActive,
      upcomingSoon: false,
      wmoCode: 2,
      capeJkg: 200,
      currentRainMmH: 0,
      riskLevel: lightningActive ? 'urgent' : 'none',
      summary: lightningActive ? 'Raios ativos' : 'Sem raios',
    ),
    providers: const [],
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  group('WidgetDeepLink', () {
    test('accepts allowlisted widget URIs and sanitizes location id', () {
      expect(
        WidgetDeepLink.resolveRoute(
          Uri.parse('manejocerto://widget/hoje?location=loc_123-abc'),
        ),
        '/hoje?location=loc_123-abc',
      );
      expect(
        WidgetDeepLink.resolveRoute(Uri.parse('manejocerto://widget/alertas')),
        '/alertas',
      );
      expect(
        WidgetDeepLink.resolveRoute(Uri.parse('manejocerto://widget/radar')),
        '/radar',
      );
      expect(
        WidgetDeepLink.resolveRoute(WidgetDeepLink.marketUri),
        '/mercado',
      );
      expect(
        WidgetDeepLink.resolveRoute(
          Uri.parse('manejocerto://widget/hoje?location=../bad'),
        ),
        '/hoje',
      );
      expect(
        WidgetDeepLink.isRefreshUri(Uri.parse('manejocerto://widget/refresh')),
        isTrue,
      );
    });

    test('rejects external, unknown, or traversal URIs', () {
      expect(
        WidgetDeepLink.resolveRoute(Uri.parse('https://evil.example/hoje')),
        isNull,
      );
      expect(
        WidgetDeepLink.resolveRoute(Uri.parse('manejocerto://other/hoje')),
        isNull,
      );
      expect(
        WidgetDeepLink.resolveRoute(Uri.parse('manejocerto://widget/admin')),
        isNull,
      );
      expect(
        WidgetDeepLink.resolveRoute(Uri.parse('manejocerto://widget/hoje#frag')),
        isNull,
      );
      expect(
        WidgetDeepLink.isRefreshUri(Uri.parse('manejocerto://widget/hoje')),
        isFalse,
      );
    });
  });

  group('WidgetSnapshotV1', () {
    test('serializes metric and imperial units and Stull Delta-T faithfully', () {
      final weather = _buildSampleWeather();
      final metric = WidgetSnapshotV1.fromWeatherSnapshot(
        weather: weather,
        accountId: 'uid_secret_123',
        locationId: 'loc_farm_1',
        origin: DataOrigin.live,
        metricUnits: true,
        isOffline: false,
        nowUtc: DateTime.utc(2026, 12, 19, 17, 35),
      );

      expect(metric.status, WidgetSnapshotStatus.ready);
      expect(metric.tempDisplay, '26°C');
      expect(metric.windDisplay, '8,5 km/h');
      expect(metric.deltaTDisplay, '4,6 °C');
      expect(metric.managementTone, WidgetManagementTone.good);
      expect(metric.accountScopeHash, isNot(contains('uid_secret_123')));
      expect(metric.deepLinkUri, 'manejocerto://widget/hoje?location=loc_farm_1');

      final roundTrip = WidgetSnapshotV1.tryFromJsonString(metric.toJsonString());
      expect(roundTrip, isNotNull);
      expect(roundTrip!.locationLabel, metric.locationLabel);
      expect(roundTrip.tempDisplay, '26°C');
      expect(roundTrip.deltaTDisplay, '4,6 °C');

      final imperial = WidgetSnapshotV1.fromWeatherSnapshot(
        weather: weather,
        accountId: 'uid_secret_123',
        locationId: 'loc_farm_1',
        origin: DataOrigin.live,
        metricUnits: false,
        isOffline: false,
        nowUtc: DateTime.utc(2026, 12, 19, 17, 35),
      );
      expect(imperial.tempDisplay, '80°F');
      expect(imperial.windDisplay, endsWith('mph'));
    });

    test('markStale preserves last valid reading and real timestamp', () {
      final initial = WidgetSnapshotV1.fromWeatherSnapshot(
        weather: _buildSampleWeather(tempC: 24.0),
        accountId: 'u1',
        locationId: 'loc_1',
        origin: DataOrigin.live,
        metricUnits: true,
        isOffline: false,
        fetchedAtUtc: DateTime.utc(2026, 12, 19, 14, 0),
        nowUtc: DateTime.utc(2026, 12, 19, 14, 5),
      );

      final stale = initial.markStale(
        isOffline: true,
        nowUtc: DateTime.utc(2026, 12, 19, 18, 0),
      );
      expect(stale.status, WidgetSnapshotStatus.stale);
      expect(stale.isOffline, isTrue);
      expect(stale.tempDisplay, '24°C');
      expect(stale.sourceAsOfUtc, DateTime.utc(2026, 12, 19, 14, 0));
      expect(stale.lastUpdatedLabel, startsWith('Offline · '));
    });

    test('handles active alerts and rejects corrupted JSON safely', () {
      final alert = OfficialCivilDefenseAlert(
        id: 'al_1',
        event: 'Chuvas Intensas',
        severity: 'Perigo',
        level: 3,
        startsAt: '2026-12-19 10:00',
        endsAt: '2026-12-20 23:00',
        startsAtUtc: DateTime.utc(2026, 12, 19, 13, 0),
        endsAtUtc: DateTime.utc(2026, 12, 21, 2, 0),
        issuerOrg: 'INMET',
        risks: const ['Alagamentos'],
        instructions: const ['Evite áreas baixas'],
        source: 'INMET',
        url: 'https://alertas2.inmet.gov.br/',
      );
      final snap = WidgetSnapshotV1.fromWeatherSnapshot(
        weather: _buildSampleWeather(alerts: [alert]),
        accountId: 'u1',
        locationId: 'loc_1',
        origin: DataOrigin.live,
        metricUnits: true,
        isOffline: false,
        nowUtc: DateTime.utc(2026, 12, 19, 17, 35),
      );

      expect(snap.activeAlertsCount, 1);
      expect(snap.topAlertTitle, 'Chuvas Intensas');
      expect(snap.managementTone, WidgetManagementTone.alert);

      expect(WidgetSnapshotV1.tryFromJsonString('not-json'), isNull);
      expect(
        WidgetSnapshotV1.tryFromJsonString('{"schemaVersion":99}'),
        isNull,
      );
    });

    test('persists v2.18 hourly, weekly, and management windows with legacy compatibility', () {
      final snap = WidgetSnapshotV1.fromWeatherSnapshot(
        weather: _buildSampleWeather(),
        accountId: 'u1',
        locationId: 'loc_1',
        origin: DataOrigin.live,
        metricUnits: true,
        isOffline: false,
        irrigationWindow: '06:00–08:30',
        sprayingWindow: 'Amanhã · 06:00',
        nowUtc: DateTime.utc(2026, 12, 19, 17, 35),
      ).toJson();

      snap['hourlyItems'] = [
        {
          'hourLabel': 'Agora',
          'tempDisplay': '26°',
          'rainPct': 15,
          'icon': 'cloudSun',
        },
      ];
      snap['weeklyItems'] = [
        {
          'dayLabel': 'Hoje',
          'minMaxDisplay': '20°/30°',
          'rainPct': 35,
          'icon': 'rain',
        },
      ];

      final decoded = WidgetSnapshotV1.tryFromJson(snap);
      expect(decoded, isNotNull);
      expect(decoded!.irrigationWindow, '06:00–08:30');
      expect(decoded.sprayingWindow, 'Amanhã · 06:00');
      expect(decoded.hourlyItems.single.hourLabel, 'Agora');
      expect(decoded.weeklyItems.single.rainPct, 35);

      final stale = decoded.markStale(isOffline: true);
      expect(stale.irrigationWindow, '06:00–08:30');
      expect(stale.sprayingWindow, 'Amanhã · 06:00');
      expect(stale.hourlyItems.length, 1);
      expect(stale.weeklyItems.length, 1);

      // Legacy v1 payload missing v2.18 optional fields must parse cleanly.
      snap
        ..remove('irrigationWindow')
        ..remove('sprayingWindow')
        ..remove('hourlyItems')
        ..remove('weeklyItems');
      final legacy = WidgetSnapshotV1.tryFromJson(snap);
      expect(legacy, isNotNull);
      expect(legacy!.irrigationWindow, isEmpty);
      expect(legacy.sprayingWindow, isEmpty);
      expect(legacy.hourlyItems, isEmpty);
      expect(legacy.weeklyItems, isEmpty);
    });
  });

  group('WidgetMarketSnapshotV1', () {
    test('builds top 4 quotes, round-trips JSON, and rejects invalid versions', () {
      const overview = MarketOverviewModel(
        currencies: [
          MarketQuoteModel(
            id: 'usd',
            group: MarketGroupKind.currency,
            name: 'Dólar Comercial',
            badge: 'PTAX',
            region: 'Brasil',
            unit: 'R\$',
            price: 'R\$ 5,82',
            rawValue: 5.82,
            variationLabel: '-0,4%',
            trend: 'down',
            plainMeaning: 'Câmbio comercial',
            sourceLabel: 'BCB',
            isLiveApi: true,
            series: [],
          ),
        ],
        nationalQuotes: [
          MarketQuoteModel(
            id: 'coffee',
            group: MarketGroupKind.national,
            name: 'Café Arábica',
            badge: 'CEPEA',
            region: 'SP',
            unit: 'sc 60kg',
            price: 'R\$ 2.150',
            rawValue: 2150,
            variationLabel: '+1,2%',
            trend: 'up',
            plainMeaning: 'Indicador físico',
            sourceLabel: 'CEPEA',
            isLiveApi: true,
            series: [],
          ),
        ],
        exteriorQuotes: [],
        liveFxSynced: true,
        liveAgroSynced: true,
        usdToBrlRate: 5.82,
        lastSyncedLabel: '16:10',
      );

      final market = WidgetMarketSnapshotV1.fromOverview(
        overview,
        isOffline: true,
      );
      expect(market.items.length, 2);
      expect(market.items.first.label, 'Dólar');
      expect(market.items.first.isDown, isTrue);
      expect(market.lastUpdatedLabel, startsWith('Offline · '));
      expect(market.deepLinkUri, 'manejocerto://widget/mercado');

      final decoded = WidgetMarketSnapshotV1.tryFromJsonString(market.toJsonString());
      expect(decoded, isNotNull);
      expect(decoded!.items.length, 2);
      expect(decoded.items[1].label, 'Café Arábica');
      expect(decoded.items[1].isDown, isFalse);

      expect(WidgetMarketSnapshotV1.tryFromJsonString('bad'), isNull);
      expect(
        WidgetMarketSnapshotV1.tryFromJsonString('{"schemaVersion":2}'),
        isNull,
      );
    });
  });

  group('HomeWidgetBridge', () {
    test('updates all 4 resizable Android presets and scrubs data on logout', () async {
      final adapter = _FakeHomeWidgetAdapter();
      addTearDown(adapter.dispose);

      final bridge = HomeWidgetBridge(
        adapter: adapter,
        isAndroidOverride: true,
      );

      await bridge.initializeIfEmpty();
      final emptySnap = await bridge.readSnapshot();
      expect(emptySnap?.status, WidgetSnapshotStatus.empty);
      expect(
        adapter.updatedProviders,
        HomeWidgetBridge.allAndroidProviders,
      );

      adapter.updatedProviders.clear();
      await bridge.saveSnapshot(
        WidgetSnapshotV1.fromWeatherSnapshot(
          weather: _buildSampleWeather(),
          accountId: 'uid_1',
          locationId: 'loc_9',
          origin: DataOrigin.live,
          metricUnits: true,
          isOffline: false,
        ),
      );
      expect(adapter.updatedProviders.length, HomeWidgetBridge.allAndroidProviders.length);

      adapter.updatedProviders.clear();
      await bridge.saveMarketSnapshot(
        const WidgetMarketSnapshotV1(
          items: [
            WidgetMarketEntry(
              label: 'Dólar',
              priceDisplay: 'R\$ 5,80',
              changeDisplay: '+0,2%',
              isDown: false,
            ),
          ],
          lastUpdatedLabel: 'Atual. 16:00',
          isOffline: false,
          deepLinkUri: 'manejocerto://widget/mercado',
        ),
      );
      expect(adapter.updatedProviders, [
        HomeWidgetBridge.qualifiedMarketAndroidProvider,
        HomeWidgetBridge.qualifiedCarouselAndroidProvider,
      ]);

      await bridge.markExistingSnapshotStale(isOffline: true);
      final afterOffline = await bridge.readSnapshot();
      expect(afterOffline?.status, WidgetSnapshotStatus.stale);
      expect(afterOffline?.isOffline, isTrue);
      expect(afterOffline?.tempDisplay, '26°C');

      await bridge.clearOnLogout();
      final loggedOut = await bridge.readSnapshot();
      expect(loggedOut?.status, WidgetSnapshotStatus.loggedOut);
      expect(loggedOut?.tempDisplay, '--');
    });

    test('grava estilo e movimento do ceu e so redesenha quando mudam', () async {
      final adapter = _FakeHomeWidgetAdapter();
      addTearDown(adapter.dispose);
      final bridge = HomeWidgetBridge(adapter: adapter, isAndroidOverride: true);

      await bridge.saveWidgetStyle(WidgetVisualStyle.atmospheric);
      await bridge.saveWidgetMotion(WidgetSkyMotion.off);
      expect(adapter.storage[HomeWidgetBridge.widgetStyleStorageKey], 'atmospheric');
      expect(adapter.storage[HomeWidgetBridge.widgetMotionStorageKey], 'off');
      expect(adapter.updatedProviders.length, HomeWidgetBridge.allAndroidProviders.length * 2);

      adapter.updatedProviders.clear();
      await bridge.saveWidgetMotion(WidgetSkyMotion.off);
      expect(adapter.updatedProviders, isEmpty);

      await bridge.saveWidgetMotion(WidgetSkyMotion.always);
      expect(adapter.updatedProviders, HomeWidgetBridge.allAndroidProviders);
    });
  });

  test('movimento do ceu nos widgets segue as Preferencias', () {
    WidgetSkyMotion motion(AnimationComfortMode mode, {bool ignore = false}) => WidgetSkyMotion.of(
      AtmosphereAccessibilitySettings(comfortMode: mode, ignoreOsReducedMotion: ignore),
    );
    expect(motion(AnimationComfortMode.staticOnly), WidgetSkyMotion.off);
    expect(motion(AnimationComfortMode.staticOnly, ignore: true), WidgetSkyMotion.off);
    for (final mode in AnimationComfortMode.values.where((m) => m != AnimationComfortMode.staticOnly)) {
      expect(motion(mode), WidgetSkyMotion.system);
      expect(motion(mode, ignore: true), WidgetSkyMotion.always);
    }
  });
}
