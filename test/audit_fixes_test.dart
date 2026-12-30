import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:manejo_certo/core/firebase/firebase_runtime.dart';
import 'package:manejo_certo/core/home_widget/widget_snapshot.dart';
import 'package:manejo_certo/core/network/cached_resource.dart';
import 'package:manejo_certo/core/network/dio_client.dart';
import 'package:manejo_certo/core/utils/business_days.dart';
import 'package:manejo_certo/core/utils/result.dart';
import 'package:manejo_certo/data/datasources/remote/firestore_remote_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/market_remote_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/met_norway_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/open_meteo_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/rainviewer_datasource.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/models/models.dart';
import 'package:manejo_certo/data/repositories/alerts_repository.dart';
import 'package:manejo_certo/data/repositories/auth_repository.dart';
import 'package:manejo_certo/data/repositories/locations_repository.dart';
import 'package:manejo_certo/data/repositories/market_repository.dart';
import 'package:manejo_certo/data/repositories/postal_geo_repository.dart';
import 'package:manejo_certo/data/repositories/weather_repository.dart';
import 'package:manejo_certo/data/sync/outbox_sync_coordinator.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements RemoteSyncGateway {}

class _MockPostalGeo extends Mock implements PostalGeoRepository {}

class _MockOpenMeteo extends Mock implements OpenMeteoDataSource {}

class _MockRainViewer extends Mock implements RainViewerDataSource {}

class _MockAlerts extends Mock implements AlertsRepository {}

class _MockFirebaseRuntime extends Mock implements FirebaseRuntime {}

class _MockDio extends Mock implements AppDioClient {}

class _MockMarketRemote extends Mock implements MarketRemoteDataSource {}

const _uid = 'uid_teste';

typedef _Write = ({String path, String doc, Map<String, dynamic> payload});

Map<String, dynamic> _location(String id, {required bool active, required String at}) => {
      'id': id,
      'propertyName': 'Sítio $id',
      'city': 'Santa Teresa',
      'state': 'ES',
      'cropName': 'Café Conilon',
      'crops': ['Café Conilon'],
      'areaHa': 10,
      'latitude': -19.93,
      'longitude': -40.60,
      'isActive': active,
      'updatedAtIso': at,
    };

/// Resposta de um modelo so; `current` pode vir incompleta.
Map<String, dynamic> _forecast(Map<String, dynamic> current) => {
      'current': {
        'temperature_2m': 24.0,
        'relative_humidity_2m': 80,
        'wind_speed_10m': 6.0,
        'surface_pressure': 1002.4,
        'weather_code': 2,
        'is_day': 1,
        ...current,
      },
      'hourly': {
        'time': [
          for (var h = 0; h < 24; h++)
            '2026-12-30T${h.toString().padLeft(2, '0')}:00',
        ],
        'temperature_2m': List.filled(24, 24.0),
        'relative_humidity_2m': List.filled(24, 80),
        'wind_speed_10m': List.filled(24, 6.0),
        'precipitation': List.filled(24, 0.0),
        'weather_code': List.filled(24, 2),
      },
      'daily': {
        'time': ['2026-12-30'],
        'weather_code': [2],
        'temperature_2m_min': [20.0],
        'temperature_2m_max': [31.0],
        'precipitation_sum': [0.0],
        'sunrise': ['2026-12-30T05:10'],
        'sunset': ['2026-12-30T18:25'],
      },
    };

void main() {
  setUpAll(() {
    registerFallbackValue(Duration.zero);
    return initializeDateFormatting('pt_BR');
  });

  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<List<_Write>> writes() async {
    final ops = await db.outboxDao.getReadyOperations(
      nowUtc: DateTime.now().toUtc().add(const Duration(minutes: 1)),
      limit: 100,
    );
    return [
      for (final op in ops)
        if (jsonDecode(op.payloadJson) case final Map<String, dynamic> e)
          (
            path: e['collectionPath'] as String,
            doc: e['documentId'] as String,
            payload: (e['payload'] as Map<String, dynamic>?) ?? const {},
          ),
    ];
  }

  OutboxSyncCoordinator outbox(RemoteSyncGateway remote) =>
      OutboxSyncCoordinator(
        db: db,
        remote: remote,
        isOnline: () => false,
        isOfflineSyncEnabled: () => true,
      );

  group('Perfil e propriedades', () {
    late _MockRemote remote;
    late LocationsRepository locations;

    setUp(() {
      remote = _MockRemote();
      final postal = _MockPostalGeo();
      when(() => postal.resolveOfflineIbgeCode(
            city: any(named: 'city'),
            stateUf: any(named: 'stateUf'),
            explicitIbgeCode: any(named: 'explicitIbgeCode'),
          )).thenReturn(3204609);
      locations = LocationsRepository(
        db: db,
        outbox: outbox(remote),
        remoteSync: remote,
        postalGeo: postal,
        deviceId: 'teste',
        isOnline: () => true,
      );
    });

    Future<void> pull(List<Map<String, dynamic>> docs) {
      when(() => remote.fetchCollection(
            collectionPath: 'users/$_uid/locations',
          )).thenAnswer((_) async => Success([
            for (final d in docs) MapEntry(d['id'] as String, d),
          ]));
      return locations.pullFromRemote(_uid);
    }

    test('editar o perfil nao envia propriedade, culturas nem cadastro', () async {
      final auth = AuthRepository(
        db: db,
        firebaseRuntime: _MockFirebaseRuntime(),
        remoteSync: remote,
        outbox: outbox(remote),
        isOnline: () => false,
      );
      await auth.updateProfile(
        current: const AuthUserModel(
          uid: _uid,
          name: 'Antes',
          email: 'produtor@example.com',
          provider: AuthProviderKind.google,
        ),
        name: 'Depois',
      );

      final write = (await writes()).single;
      expect(write.path, 'users');
      expect(write.payload['name'], 'Depois');
      for (final key in ['location', 'crops', 'onboardingCompleted', 'permissions']) {
        expect(write.payload.containsKey(key), isFalse, reason: key);
      }
    });

    test('trocar a propriedade atualiza a principal e desmarca a anterior', () async {
      await pull([
        _location('a', active: true, at: '2026-12-20T10:00:00Z'),
        _location('b', active: false, at: '2026-12-10T10:00:00Z'),
      ]);
      await locations.setActiveLocation(_uid, 'b');

      final sent = await writes();
      final main = sent.singleWhere((w) => w.path == 'users');
      expect(main.doc, _uid);
      expect((main.payload['location'] as Map)['propertyName'], 'Sítio b');
      expect(main.payload['onboardingCompleted'], isTrue);
      expect(main.payload.containsKey('name'), isFalse);

      final old = sent.singleWhere((w) => w.doc == 'a');
      expect(old.payload['isActive'], isFalse);
      expect(old.payload.containsKey('propertyName'), isFalse);
      expect(sent.singleWhere((w) => w.doc == 'b').payload['isActive'], isTrue);
    });

    test('duas ativas na nuvem viram uma: vale a mais recente', () async {
      await pull([
        _location('a', active: true, at: '2026-12-20T10:00:00Z'),
        _location('b', active: true, at: '2026-12-28T10:00:00Z'),
        _location('c', active: false, at: '2026-12-29T10:00:00Z'),
      ]);
      final saved = await locations.getLocations(_uid);
      expect(saved.where((l) => l.isActive).map((l) => l.id), ['b']);
    });

    test('ativa trocada no site desmarca a antiga no aparelho', () async {
      await pull([_location('a', active: true, at: '2026-12-20T10:00:00Z')]);
      await pull([
        _location('a', active: true, at: '2026-12-20T10:00:00Z'),
        _location('b', active: true, at: '2026-12-29T10:00:00Z'),
      ]);
      final saved = await locations.getLocations(_uid);
      expect(saved.where((l) => l.isActive).map((l) => l.id), ['b']);
    });

    test('apagar a ativa passa a principal para a que restou', () async {
      await pull([
        _location('a', active: true, at: '2026-12-20T10:00:00Z'),
        _location('b', active: false, at: '2026-12-10T10:00:00Z'),
      ]);
      await locations.deleteLocation(_uid, 'a');
      final saved = await locations.getLocations(_uid);
      expect(saved.single.id, 'b');
      expect(saved.single.isActive, isTrue);
      final main = (await writes()).singleWhere((w) => w.path == 'users');
      expect((main.payload['location'] as Map)['propertyName'], 'Sítio b');
    });
  });

  group('Clima sem valores inventados', () {
    late _MockOpenMeteo openMeteo;
    late WeatherRepository weather;

    setUp(() {
      openMeteo = _MockOpenMeteo();
      final alerts = _MockAlerts();
      when(() => alerts.getAlertsForUf(
            any(),
            forceRefresh: any(named: 'forceRefresh'),
            nowUtc: any(named: 'nowUtc'),
          )).thenAnswer(
        (_) async => const CachedResource(data: [], origin: DataOrigin.live),
      );
      weather = WeatherRepository(
        db: db,
        openMeteo: openMeteo,
        rainViewer: _MockRainViewer(),
        alertsRepo: alerts,
        postalGeo: _MockPostalGeo(),
        outbox: outbox(_MockRemote()),
        isOnline: () => true,
        isDataSaverActive: () => true,
      );
    });

    Future<CachedResource<IntegratedWeatherSnapshot>> load(
      Map<String, dynamic> raw,
      DateTime now,
    ) {
      when(() => openMeteo.fetchForecast(
            latitude: any(named: 'latitude'),
            longitude: any(named: 'longitude'),
            ecoMode: any(named: 'ecoMode'),
          )).thenAnswer((_) async => Success(raw));
      return weather.getSnapshotForLocation(
        accountId: _uid,
        locationId: 'a',
        farmName: 'Sítio',
        city: 'Santa Teresa',
        stateUf: 'ES',
        latitude: -19.93,
        longitude: -40.60,
        forceRefresh: true,
        nowUtc: now,
      );
    }

    final now = DateTime.utc(2026, 12, 30, 12);

    test('sem temperatura ou umidade, mantem a ultima previsao valida', () async {
      final first = await load(_forecast({}), now);
      expect(first.data!.currentTempC, 24.0);
      expect(first.data!.pressureHpa, 1002);

      for (final key in ['temperature_2m', 'relative_humidity_2m', 'wind_speed_10m']) {
        final res = await load(
          _forecast({key: null}),
          now.add(const Duration(minutes: 40)),
        );
        expect(res.origin, DataOrigin.staleCache, reason: key);
        expect(res.data!.currentTempC, 24.0);
        expect(res.data!.humidityPct, 80);
      }
    });

    test('sem cache, a resposta incompleta vira erro e nao zero grau', () async {
      final res = await load(_forecast({'temperature_2m': null}), now);
      expect(res.data, isNull);
      expect(res.lastError, isNotNull);
    });

    test('pressao, UV, visibilidade e chance ausentes ficam sem valor', () async {
      final snap = (await load(_forecast({'surface_pressure': null}), now)).data!;
      expect(snap.pressureHpa, isNull);
      expect(snap.uvIndex, isNull);
      expect(snap.visibilityKm, isNull);
      expect(snap.daily.first.rainProbPct, isNull);
      expect(snap.hourlySlots.first.rainProbPct, isNull);

      final copy = IntegratedWeatherSnapshot.fromJson(
        jsonDecode(jsonEncode(snap.toJson())) as Map<String, dynamic>,
      );
      expect(copy.pressureHpa, isNull);
      expect(copy.daily.first.rainProbPct, isNull);
    });

    test('MET Norway sem leituras vira erro em vez de 22 graus', () {
      expect(
        () => MetNorwayDataSource.parseCompleteResponse(
          const {'properties': {'timeseries': <Object>[]}},
          nowUtc: now,
        ),
        throwsFormatException,
      );
    });

    test('MET Norway nao inventa UV, visibilidade nem chance de chuva', () {
      final parsed = MetNorwayDataSource.parseCompleteResponse(
        {
          'properties': {
            'timeseries': [
              for (var h = 12; h < 20; h++)
                {
                  'time': '2026-12-30T$h:00:00Z',
                  'data': {
                    'instant': {
                      'details': {
                        'air_temperature': 25.0,
                        'relative_humidity': 70.0,
                        'wind_speed': 2.0,
                        'cloud_area_fraction': 40.0,
                      },
                    },
                    'next_1_hours': {
                      'summary': {'symbol_code': 'partlycloudy_day'},
                      'details': {'precipitation_amount': 0.0},
                    },
                  },
                },
            ],
          },
        },
        nowUtc: now,
      );
      final snap = weather.buildMetNorwayFallbackSnapshot(
        id: 'x',
        parsed: parsed,
        farmName: 'Sítio',
        city: 'Santa Teresa',
        stateUf: 'ES',
        latitude: -19.93,
        longitude: -40.60,
        officialAlerts: const [],
        nowUtc: now,
      );
      expect(snap.uvIndex, isNull);
      expect(snap.visibilityKm, isNull);
      expect(snap.pressureHpa, isNull);
      expect(snap.hourlySlots.map((s) => s.rainProbPct).toSet(), {null});
      expect(snap.daily.first.rainProbPct, isNull);
      expect(snap.hourlySlots.first.weatherCode, 2, reason: 'parcialmente nublado');

      final widget = WidgetHourlyEntry.tryFromJson(
        const WidgetHourlyEntry(
          hourLabel: '12h',
          tempDisplay: '25°',
          rainPct: null,
          icon: 'cloudSun',
        ).toJson(),
      );
      expect(widget!.rainPct, isNull);
    });
  });

  group('Cotacoes do mercado', () {
    final now = DateTime.utc(2026, 12, 30, 15);

    Future<LiveMarketCachePayload> fetch({
      Map<String, dynamic> grains = const {},
      Map<String, dynamic> livestock = const {},
      LiveMarketCachePayload? previous,
    }) async {
      final dio = _MockDio();
      when(() => dio.getJsonWithRetry(
            any(),
            timeout: any(named: 'timeout'),
            maxAttempts: any(named: 'maxAttempts'),
          )).thenAnswer((inv) async {
        final url = inv.positionalArguments.first as String;
        if (url.endsWith('market-grains')) return Success(grains);
        if (url.endsWith('market-livestock')) return Success(livestock);
        return const Failure(
          AppFailure(kind: AppFailureKind.offline, message: 'teste'),
        );
      });
      final res = await MarketRemoteDataSource(dio)
          .fetchMarketPayload(previous: previous);
      return (res as Success<LiveMarketCachePayload>).value;
    }

    MarketOverviewModel overview(LiveMarketCachePayload payload) =>
        MarketRepository(
          db: db,
          remote: _MockMarketRemote(),
          isOnline: () => false,
          isDataSaverActive: () => false,
        ).buildOverview(
          LiveMarketCachePayload.fromJson(
            jsonDecode(jsonEncode(payload.toJson())) as Map<String, dynamic>,
          ),
          nowUtc: now,
        );

    MarketQuoteModel quote(MarketOverviewModel o, String id) =>
        [...o.nationalQuotes, ...o.exteriorQuotes].firstWhere((q) => q.id == id);

    test('cotacao reserva le mediaBrasil, inclusive boi e trigo por tonelada', () async {
      Map<String, dynamic> panel(double v) =>
          {'weekDate': '2026-12-21', 'unit': 'saca 60 kg', 'mediaBrasil': v};
      final o = overview(await fetch(
        grains: {
          'painelFallback': {
            'soja': panel(150),
            'milho': panel(70),
            'trigo': panel(90),
          },
        },
        livestock: {
          'painelFallback': {'weekDate': '2026-12-21', 'mediaBrasil': 380.0},
        },
      ));
      expect(quote(o, 'nat-soja-saca').rawValue, 150);
      expect(quote(o, 'nat-milho-saca').rawValue, 70);
      expect(quote(o, 'nat-trigo-ton').rawValue, closeTo(1500, 0.01));
      final boi = quote(o, 'nat-boi-gordo');
      expect(boi.rawValue, 380);
      expect(boi.badge, startsWith('Ref. semanal de 21/12/2026'));
      expect(boi.variationLabel, 'Semanal · 21/12');
      expect(boi.region, 'Média Brasil');
    });

    test('reserva semanal antiga nao substitui indicador diario mais novo', () async {
      final payload = await fetch(
        grains: {
          'painelFallback': {
            'soja': {'weekDate': '2026-12-21', 'mediaBrasil': 150.0},
          },
        },
        previous: LiveMarketCachePayload(
          syncedAtUtc: now,
          cepeaSojaParanagua: const RawCommoditySeries(
            value: 160,
            sourceLabel: 'CEPEA/ESALQ',
            quoteDate: '2026-12-29',
          ),
        ),
      );
      expect(payload.cepeaSojaParanagua!.value, 160);
    });

    test('"Ao vivo" so no ultimo dia util; antes disso aparece a data', () {
      String badgeFor(String date) {
        final o = overview(LiveMarketCachePayload(
          syncedAtUtc: now,
          cepeaArabica: RawCommoditySeries(
            value: 1700,
            dailyPctChange: 0.5,
            sourceLabel: 'CEPEA/ESALQ',
            quoteDate: date,
          ),
        ));
        return quote(o, 'nat-cafe-arabica').badge;
      }

      expect(badgeFor('2026-12-29'), startsWith('Ao vivo'));
      expect(badgeFor('2026-12-23'), startsWith('Cotação de 23/12/2026'));
    });

    test('dias uteis consideram fim de semana e feriados', () {
      bool current(String quote, DateTime at) =>
          BusinessDays.isCurrentQuote(quote, nowUtc: at);
      // Segunda 28/12: sexta foi Natal, vale a de quinta.
      expect(current('2026-12-24', DateTime.utc(2026, 12, 28, 15)), isTrue);
      expect(current('2026-12-23', DateTime.utc(2026, 12, 28, 15)), isFalse);
      // 01h UTC ainda e a noite anterior em Brasilia.
      expect(current('2026-12-28', DateTime.utc(2026, 12, 30, 1)), isTrue);
      expect(BusinessDays.isBusinessDay(DateTime(2026, 2, 17)), isFalse);
      expect(BusinessDays.isBusinessDay(DateTime(2026, 4, 3)), isFalse);
      expect(BusinessDays.isBusinessDay(DateTime(2026, 6, 4)), isFalse);
      expect(BusinessDays.isBusinessDay(DateTime(2026, 2, 18)), isTrue);
      expect(current('', now), isFalse);
    });

    test('exportacao usa o dolar de cada dia e a praca real da soja', () async {
      final o = overview(await fetch(
        grains: {
          'sojaParana': {
            'value': 132.0,
            'usdValue': 24.0,
            'quoteDate': '2026-12-29',
            'history': [
              {'quoteDate': '2026-12-26', 'value': 120.0},
              {'quoteDate': '2026-12-28', 'value': 126.0, 'usdValue': 21.0},
              {'quoteDate': '2026-12-29', 'value': 132.0, 'usdValue': 24.0},
            ],
          },
        },
      ));
      final exp = quote(o, 'ext-soja-ton');
      expect(exp.region, 'Paraná (PR)');
      expect(quote(o, 'nat-soja-saca').region, 'Paraná (PR)');
      expect(exp.series.map((p) => p.label), ['28/12', '29/12']);
      expect(exp.series.first.value, closeTo(350, 0.01));
      expect(exp.series.last.value, closeTo(exp.rawValue, 0.01));
    });
  });
}
