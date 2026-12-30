import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manejo_certo/core/agronomy/psychrometrics.dart';
import 'package:manejo_certo/core/network/cached_resource.dart';
import 'package:manejo_certo/core/utils/alert_time_parser.dart';
import 'package:manejo_certo/core/utils/input_sanitizer.dart';
import 'package:manejo_certo/core/utils/result.dart';
import 'package:manejo_certo/core/utils/unit_converter.dart';
import 'package:manejo_certo/data/datasources/remote/firestore_remote_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/ibge_remote_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/market_remote_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/official_alerts_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/open_meteo_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/postal_remote_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/rainviewer_datasource.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/models/models.dart';
import 'package:manejo_certo/data/repositories/account_preferences_repository.dart';
import 'package:manejo_certo/data/repositories/alerts_repository.dart';
import 'package:manejo_certo/data/repositories/locations_repository.dart';
import 'package:manejo_certo/data/repositories/market_repository.dart';
import 'package:manejo_certo/data/repositories/postal_geo_repository.dart';
import 'package:manejo_certo/data/repositories/weather_repository.dart';
import 'package:manejo_certo/data/sync/conflict_resolver.dart';
import 'package:manejo_certo/data/sync/outbox_sync_coordinator.dart';
import 'package:manejo_certo/data/sync/weather_spatial_math.dart';
import 'package:mocktail/mocktail.dart';

class MockOpenMeteoDataSource extends Mock implements OpenMeteoDataSource {}

class MockRainViewerDataSource extends Mock implements RainViewerDataSource {}

class MockOfficialAlertsDataSource extends Mock
    implements OfficialAlertsDataSource {}

class MockMarketRemoteDataSource extends Mock
    implements MarketRemoteDataSource {}

class MockPostalRemoteDataSource extends Mock
    implements PostalRemoteDataSource {}

class MockIbgeRemoteDataSource extends Mock implements IbgeRemoteDataSource {}

class MockRemoteSyncGateway extends Mock implements RemoteSyncGateway {}

void main() {
  group('Sanitizer, AlertTimeParser e UnitConverter', () {
    test('normaliza UFs estritamente e bloqueia valores invalidos', () {
      expect(InputSanitizer.normalizeBrazilianUf('Espírito Santo'), 'ES');
      expect(InputSanitizer.normalizeBrazilianUf('BR-MG'), 'MG');
      expect(InputSanitizer.normalizeBrazilianUf('Santa Teresa - ES'), 'ES');
      expect(InputSanitizer.normalizeBrazilianUf('ALL'), '');
      expect(InputSanitizer.normalizeBrazilianUf('XX'), '');
    });

    test('converte timestamps BRT sem offset e aplica allowlist de URL', () {
      final parsedIso = AlertTimeParser.parseAlertTimestampBrtUtc(
        '2026-12-19 14:30',
      );
      expect(parsedIso, DateTime.utc(2026, 12, 19, 17, 30));

      final parsedBr = AlertTimeParser.parseAlertTimestampBrtUtc(
        '19/12/2026 às 23:59',
      );
      expect(parsedBr, DateTime.utc(2026, 12, 20, 2, 59));

      expect(
        AlertTimeParser.resolveOfficialAlertUrl('https://evil.example/alert'),
        'https://alertas2.inmet.gov.br/',
      );
      expect(
        AlertTimeParser.resolveOfficialAlertUrl(
          'https://alertas2.inmet.gov.br/aviso/123',
        ),
        'https://alertas2.inmet.gov.br/aviso/123',
      );
    });

    test('valida fotos compativeis com firestore.rules e converte unidades', () {
      expect(
        InputSanitizer.isValidPhotoField('data:image/jpeg;base64,abc123=='),
        isTrue,
      );
      expect(
        InputSanitizer.isValidPhotoField('data:image/svg+xml;base64,abc'),
        isFalse,
      );
      expect(UnitConverter.formatTemp(25, metricUnits: true), '25°C');
      expect(UnitConverter.formatTemp(25, metricUnits: false), '77°F');
      expect(UnitConverter.formatWind(10, metricUnits: false), '6,2 mph');
      expect(UnitConverter.formatArea(10, metricUnits: false), '24,7 ac');
    });
  });

  group('Psychrometrics (Stull 2011 - Q7)', () {
    test('calcula Delta-T Stull consistente e distinto de (100-UR)/5', () {
      final dtIdeal = Psychrometrics.calculateDeltaTStull(24, 65);
      final dtDry = Psychrometrics.calculateDeltaTStull(34, 35);
      expect(dtIdeal, inInclusiveRange(2.0, 8.0));
      expect(dtDry, greaterThan(8.0));
      expect(dtDry, isNot(equals((100 - 35) / 5)));
    });
  });

  group('Parsing defensivo de modelos/DTOs', () {
    test('SavedLocationModel rejeita coordenadas invalidas e sanitiza campos', () {
      expect(
        SavedLocationModel.tryFromJson(
          {'latitude': 120, 'longitude': -40},
          id: 'bad',
          accountId: 'u1',
        ),
        isNull,
      );

      final loc = SavedLocationModel.tryFromJson(
        {
          'propertyName': '<b>Fazenda Sol</b>',
          'city': 'Santa Teresa',
          'state': 'Espírito Santo',
          'cep': '29650000',
          'latitude': '-19.9356',
          'longitude': '-40.6003',
          'areaHa': '42.5',
          'crops': ['Café Conilon', '  '],
        },
        id: 'loc_1',
        accountId: 'u1',
      );
      expect(loc, isNotNull);
      expect(loc!.propertyName, 'Fazenda Sol');
      expect(loc.stateUf, 'ES');
      expect(loc.cep, '29650-000');
      expect(loc.crops, ['Café Conilon']);
      expect(loc.toFirestorePayload(uid: 'u1').length, lessThanOrEqualTo(28));
    });

    test('OfficialCivilDefenseAlert converte geocodes string e define emissor', () {
      final alert = OfficialCivilDefenseAlert.tryFromApiJson(
        {
          'id': 42,
          'evento': 'Chuvas Intensas',
          'severidade': 'Perigo',
          'nivel': '2',
          'inicio': '2026-12-19 10:00',
          'fim': '2026-12-20 10:00',
          'estados': ['es', 'MG'],
          'geocodes': ['3204609', 'invalid'],
          'orgao': 'Defesa Civil ES',
          'riscos': ['Alagamentos'],
        },
        rootSource: 'INMET',
        rootUpdatedAt: '',
        nowUtc: DateTime.utc(2026, 12, 19, 15, 0),
      );
      expect(alert, isNotNull);
      expect(alert!.issuerOrg, 'Defesa Civil');
      expect(alert.level, 2);
      expect(alert.geocodes, [3204609]);
      expect(alert.states, ['ES', 'MG']);
      expect(alert.isFuture, isFalse);
    });

    test('RawCurrencyQuote aceita strings numericas e rejeita bid <= 0', () {
      expect(RawCurrencyQuote.tryFromAwesomeJson({'bid': '0'}), isNull);
      final q = RawCurrencyQuote.tryFromAwesomeJson({
        'bid': '5.81',
        'high': '5.89',
        'low': '5.75',
        'pctChange': '-0.42',
      });
      expect(q, isNotNull);
      expect(q!.bid, 5.81);
      expect(q.pctChange, -0.42);
    });
  });

  group('ConflictResolver e OutboxSyncCoordinator (Q6)', () {
    late AppDatabase db;
    late MockRemoteSyncGateway remote;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      remote = MockRemoteSyncGateway();
    });

    tearDown(() async {
      await db.close();
    });

    test('mergeAlertActions faz uniao de conjuntos e expira tombstone apos 3 dias',
        () {
      final now = DateTime.utc(2026, 12, 19, 12, 0);
      final mergedActive = ConflictResolver.mergeAlertActions(
        local: AlertActionRecord(
          accountId: 'u1',
          alertId: 'a1',
          isRead: true,
          updatedAtUtc: now,
        ),
        remote: AlertActionRecord(
          accountId: 'u1',
          alertId: 'a1',
          isResolved: true,
          isDeleted: true,
          deletedAtUtc: now.subtract(const Duration(days: 2)),
          updatedAtUtc: now,
        ),
        nowUtc: now,
      );
      expect(mergedActive.isRead, isTrue);
      expect(mergedActive.isResolved, isTrue);
      expect(mergedActive.isDeleted, isTrue);

      final mergedExpired = ConflictResolver.mergeAlertActions(
        local: AlertActionRecord(
          accountId: 'u1',
          alertId: 'a1',
          updatedAtUtc: now,
        ),
        remote: AlertActionRecord(
          accountId: 'u1',
          alertId: 'a1',
          isDeleted: true,
          deletedAtUtc: now.subtract(const Duration(days: 4)),
          updatedAtUtc: now,
        ),
        nowUtc: now,
      );
      expect(mergedExpired.isDeleted, isFalse);
    });

    test('shouldApplyRemote prioriza mutacao local pendente e LWW deterministico',
        () {
      final t1 = DateTime.utc(2026, 12, 19, 12, 0);
      final t2 = DateTime.utc(2026, 12, 19, 12, 5);
      expect(
        ConflictResolver.shouldApplyRemote(
          localHasPendingWrite: true,
          localUpdatedAtUtc: t1,
          localDeviceId: 'a',
          remoteUpdatedAtUtc: t2,
          remoteDeviceId: 'z',
        ),
        isFalse,
      );
      expect(
        ConflictResolver.shouldApplyRemote(
          localHasPendingWrite: false,
          localUpdatedAtUtc: t1,
          localDeviceId: 'a',
          remoteUpdatedAtUtc: t1,
          remoteDeviceId: 'b',
        ),
        isTrue,
      );
    });

    test('drena outbox com ack, retry em erro transitorio e respeito a offlineSyncEnabled',
        () async {
      var syncEnabled = false;
      final coordinator = OutboxSyncCoordinator(
        db: db,
        remote: remote,
        isOnline: () => true,
        isOfflineSyncEnabled: () => syncEnabled,
      );

      await coordinator.enqueueUpsert(
        accountId: 'u1',
        aggregateType: 'rain_report',
        aggregateId: 'r1',
        collectionPath: 'rain_submissions',
        documentId: 'u1_rain_r1',
        payload: {'uid': 'u1', 'response': 'yes', 'volume': '12'},
      );

      final skipped = await coordinator.drainPending();
      expect(skipped.skippedOfflineOrDisabled, isTrue);

      syncEnabled = true;
      when(
        () => remote.upsertDocument(
          collectionPath: 'rain_submissions',
          documentId: 'u1_rain_r1',
          payload: any(named: 'payload'),
        ),
      ).thenAnswer(
        (_) async => const Failure(
          AppFailure(kind: AppFailureKind.timeout, message: 'timeout'),
        ),
      );

      final retrySummary = await coordinator.drainPending();
      expect(retrySummary.scheduledRetry, 1);
      expect(retrySummary.synced, 0);

      when(
        () => remote.upsertDocument(
          collectionPath: 'rain_submissions',
          documentId: 'u1_rain_r1',
          payload: any(named: 'payload'),
        ),
      ).thenAnswer((_) async => const Success(null));

      final ackSummary = await coordinator.drainPending(
        nowUtc: DateTime.now().toUtc().add(const Duration(minutes: 5)),
      );
      expect(ackSummary.synced, 1);
      expect(await db.outboxDao.watchPendingCount().first, 0);
    });
  });

  group('Repositorios offline-first', () {
    late AppDatabase db;
    late MockOpenMeteoDataSource openMeteo;
    late MockRainViewerDataSource rainViewer;
    late MockOfficialAlertsDataSource alertsRemote;
    late MockMarketRemoteDataSource marketRemote;
    late MockPostalRemoteDataSource postalRemote;
    late MockIbgeRemoteDataSource ibgeRemote;
    late MockRemoteSyncGateway remoteSync;
    late bool online;
    late bool dataSaver;
    late OutboxSyncCoordinator outbox;
    late PostalGeoRepository postalRepo;
    late AlertsRepository alertsRepo;
    late MarketRepository marketRepo;
    late WeatherRepository weatherRepo;
    late LocationsRepository locationsRepo;
    late AccountPreferencesRepository prefsRepo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      openMeteo = MockOpenMeteoDataSource();
      rainViewer = MockRainViewerDataSource();
      alertsRemote = MockOfficialAlertsDataSource();
      marketRemote = MockMarketRemoteDataSource();
      postalRemote = MockPostalRemoteDataSource();
      ibgeRemote = MockIbgeRemoteDataSource();
      remoteSync = MockRemoteSyncGateway();
      online = true;
      dataSaver = false;

      outbox = OutboxSyncCoordinator(
        db: db,
        remote: remoteSync,
        isOnline: () => online,
        isOfflineSyncEnabled: () => true,
      );
      postalRepo = PostalGeoRepository(
        db: db,
        postalRemote: postalRemote,
        openMeteo: openMeteo,
        ibgeRemote: ibgeRemote,
        isOnline: () => online,
      );
      alertsRepo = AlertsRepository(
        db: db,
        alertsRemote: alertsRemote,
        postalGeo: postalRepo,
        outbox: outbox,
        remoteSync: remoteSync,
        isOnline: () => online,
        isDataSaverActive: () => dataSaver,
      );
      marketRepo = MarketRepository(
        db: db,
        remote: marketRemote,
        isOnline: () => online,
        isDataSaverActive: () => dataSaver,
      );
      weatherRepo = WeatherRepository(
        db: db,
        openMeteo: openMeteo,
        rainViewer: rainViewer,
        alertsRepo: alertsRepo,
        postalGeo: postalRepo,
        outbox: outbox,
        isOnline: () => online,
        isDataSaverActive: () => dataSaver,
      );
      locationsRepo = LocationsRepository(
        db: db,
        outbox: outbox,
        remoteSync: remoteSync,
        postalGeo: postalRepo,
        deviceId: 'dev-a',
        isOnline: () => online,
      );
      prefsRepo = AccountPreferencesRepository(
        db: db,
        outbox: outbox,
        remoteSync: remoteSync,
        deviceId: 'dev-a',
        isOnline: () => online,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('WeatherRepository retorna unavailable offline sem cache e staleCache apos sync',
        () async {
      online = false;
      final emptyRes = await weatherRepo.getSnapshotForLocation(
        accountId: 'u1',
        locationId: 'loc1',
        farmName: 'Fazenda Teste',
        city: 'Santa Teresa',
        stateUf: 'ES',
        latitude: -19.93,
        longitude: -40.60,
      );
      expect(emptyRes.origin, DataOrigin.unavailable);
      expect(emptyRes.data, isNull);

      online = true;
      when(
        () => openMeteo.fetchForecast(
          latitude: any(named: 'latitude'),
          longitude: any(named: 'longitude'),
        ),
      ).thenAnswer(
        (_) async => const Success({
          'current': {
            'temperature_2m': 26.5,
            'relative_humidity_2m': 68,
            'wind_speed_10m': 9.2,
            'weather_code': 2,
            'is_day': 1,
          },
          'hourly': {
            'time': ['2026-12-19T14:00'],
            'temperature_2m': [26.5],
            'relative_humidity_2m': [68],
            'precipitation': [0.0],
            'precipitation_probability': [15],
            'wind_speed_10m': [9.2],
            'weather_code': [2],
          },
          'daily': {
            'time': ['2026-12-19'],
            'temperature_2m_min': [19.0],
            'temperature_2m_max': [29.0],
            'precipitation_sum': [2.4],
            'precipitation_probability_max': [40],
            'sunrise': ['2026-12-19T05:15'],
            'sunset': ['2026-12-19T18:20'],
          },
        }),
      );
      when(
        () => alertsRemote.fetchAlertsForUf(
          'ES',
          nowUtc: any(named: 'nowUtc'),
        ),
      ).thenAnswer((_) async => const Success([]));

      final liveTime = DateTime.utc(2026, 12, 19, 17, 0);
      final liveRes = await weatherRepo.getSnapshotForLocation(
        accountId: 'u1',
        locationId: 'loc1',
        farmName: 'Fazenda Teste',
        city: 'Santa Teresa',
        stateUf: 'ES',
        latitude: -19.93,
        longitude: -40.60,
        nowUtc: liveTime,
      );
      expect(liveRes.origin, DataOrigin.live);
      expect(liveRes.data!.currentTempC, 26.5);
      expect(
        liveRes.data!.deltaTStullC,
        Psychrometrics.calculateDeltaTStull(26.5, 68),
      );

      online = false;
      final staleRes = await weatherRepo.getSnapshotForLocation(
        accountId: 'u1',
        locationId: 'loc1',
        farmName: 'Fazenda Teste',
        city: 'Santa Teresa',
        stateUf: 'ES',
        latitude: -19.93,
        longitude: -40.60,
        nowUtc: liveTime.add(const Duration(hours: 2)),
      );
      expect(staleRes.origin, DataOrigin.staleCache);
      expect(staleRes.data!.currentTempC, 26.5);
    });

    test('WeatherRepository grava relato de chuva append-only + outbox atomica',
        () async {
      final report = await weatherRepo.submitRainReport(
        accountId: 'u1',
        locationId: 'loc1',
        didRain: true,
        volumeMm: 14.5,
      );
      expect(report.clientUuid, isNotEmpty);
      expect(await db.outboxDao.watchPendingCount().first, 1);
      final saved = await db.rainReportsDao.getForAccount('u1');
      expect(saved.length, 1);
      expect(saved.first.volumeMm, 14.5);
    });

    test('AlertsRepository classifica proximidade por municipio e respeita fallback offline',
        () async {
      final alert = OfficialCivilDefenseAlert(
        id: 'a1',
        event: 'Tempestade',
        severity: 'Perigo',
        level: 3,
        startsAt: '2026-12-19 10:00',
        endsAt: '2026-12-20 18:00',
        startsAtUtc: DateTime.utc(2026, 12, 19, 13, 0),
        endsAtUtc: DateTime.utc(2026, 12, 20, 21, 0),
        issuerOrg: 'INMET',
        risks: const ['Vento forte'],
        instructions: const [],
        source: 'INMET',
        url: 'https://alertas2.inmet.gov.br/',
        states: const ['ES'],
        geocodes: const [3204609],
      );

      final classified = alertsRepo.classifyAlerts(
        [alert],
        stateUf: 'ES',
        city: 'Santa Teresa',
        geoScope: AlertGeoScope.municipality,
        nowUtc: DateTime.utc(2026, 12, 19, 15, 0),
      );
      expect(classified.length, 1);
      expect(classified.first.proximityLevel, AlertProximityLevel.municipality);
      expect(classified.first.proximityRank, 1);
    });

    test('MarketRepository nunca marca cafe/CEASA de referencia como ao vivo',
        () async {
      online = false;
      final res = await marketRepo.getOverview();
      expect(res.origin, DataOrigin.localReference);
      expect(res.data!.liveFxSynced, isFalse);
      expect(
        res.data!.nationalQuotes
            .firstWhere((q) => q.id == 'nat-cafe-conilon')
            .isLiveApi,
        isFalse,
      );
      expect(res.data!.ceasaSnapshot, isNull);
    });

    test('PostalGeoRepository faz lookup local offline e fallback BrasilAPI->ViaCEP',
        () async {
      online = false;
      final local = await postalRepo.lookupPostalCode('29650-000');
      expect(local.origin, DataOrigin.localReference);
      expect(local.data!.city, 'Santa Teresa');

      online = true;
      when(() => postalRemote.fetchBrasilApiCep('01001000')).thenAnswer(
        (_) async => const Failure(
          AppFailure(kind: AppFailureKind.timeout, message: 'timeout'),
        ),
      );
      when(() => postalRemote.fetchViaCep('01001000')).thenAnswer(
        (_) async => const Success({
          'localidade': 'São Paulo',
          'uf': 'SP',
          'bairro': 'Sé',
          'logradouro': 'Praça da Sé',
          'ibge': '3550308',
        }),
      );
      when(() => openMeteo.searchMunicipalities('São Paulo, SP', count: 1))
          .thenAnswer(
        (_) async => const Success([
          PostalCodeEntry(
            cep: '',
            city: 'São Paulo',
            stateUf: 'SP',
            neighborhood: '',
            street: 'São Paulo',
            ibgeCode: '',
            latitude: -23.5505,
            longitude: -46.6333,
            regionLabel: 'São Paulo · SP',
          ),
        ]),
      );

      final viaRes = await postalRepo.lookupPostalCode('01001-000');
      expect(viaRes.origin, DataOrigin.live);
      expect(viaRes.data!.city, 'São Paulo');
    });

    test('LocationsRepository e AccountPreferencesRepository sincronizam via outbox',
        () async {
      final first = await locationsRepo.saveLocation(
        accountId: 'u1',
        propertyName: 'Sítio Verde',
        cep: '29650-000',
        city: 'Santa Teresa',
        stateUf: 'ES',
        neighborhood: 'Centro',
        streetOrReference: 'ES-080',
        cropName: 'Café Conilon',
        crops: const ['Café Conilon'],
        areaHa: 18,
        latitude: -19.9356,
        longitude: -40.6003,
      );
      expect(first, isA<Success<SavedLocationModel>>());

      await prefsRepo.savePreferences(
        accountId: 'u1',
        preferences: const UserPreferencesModel(
          metricUnits: false,
          offlineSyncEnabled: false,
          simpleLanguageAlerts: false,
        ),
      );
      final readPrefs = await prefsRepo.readPreferences('u1');
      expect(readPrefs.metricUnits, isFalse);
      expect(readPrefs.offlineSyncEnabled, isFalse);
      expect(readPrefs.simpleLanguageAlerts, isFalse);
      // Propriedade, propriedade principal do cadastro e preferências.
      expect(await db.outboxDao.watchPendingCount().first, 3);
    });
  });

  group('WeatherSpatialMath', () {
    test('interpola grade 3x3 e extrai isobaras sem NaN', () {
      final points = List.generate(
        3,
        (r) => List.generate(
          3,
          (c) => SpatialGridPoint(
            lat: -20.0 + r * 0.5,
            lon: -41.0 + c * 0.5,
            hourlyTemp: [24.0 + r + c],
            hourlyHumidity: [70.0],
            hourlyRain: [r * 1.5],
            hourlyCloudTotal: [60.0],
            hourlyCloudHigh: [40.0],
            hourlyWindSpeed: [10.0],
            hourlyWindGust: [18.0],
            hourlyWindDir: [135.0],
            hourlyPressure: [1010.0 + r * 1.8 + c * 0.8],
            dailyRainSum: [5.0],
          ),
        ),
      );
      final grid = SpatialWeatherGrid(
        rows: 3,
        cols: 3,
        minLat: -20.0,
        maxLat: -19.0,
        minLon: -41.0,
        maxLon: -40.0,
        resolutionKm: 55,
        hourlyIso: const ['2026-12-19T14:00'],
        dailyIso: const ['2026-12-19'],
        currentHourIndex: 0,
        points: points,
        syncedAtUtc: DateTime.utc(2026, 12, 19, 17, 0),
      );

      final sample = WeatherSpatialMath.samplePoint(
        grid,
        lat: -19.5,
        lon: -40.5,
        hourIdx: 0,
        dayIdx: 0,
      );
      expect(sample, isNotNull);
      expect(sample!.tempC.isFinite, isTrue);

      final isobars = WeatherSpatialMath.extractIsobars(grid, hourIdx: 0);
      expect(isobars.segments, isNotEmpty);
      expect(isobars.centers.length, 2);
    });
  });
}
