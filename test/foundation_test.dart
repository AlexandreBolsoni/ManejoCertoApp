import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:manejo_certo/app/app.dart';
import 'package:manejo_certo/app/router/app_router.dart';
import 'package:manejo_certo/app/router/app_routes.dart';
import 'package:manejo_certo/core/network/network_quality_service.dart';
import 'package:manejo_certo/core/responsive/breakpoints.dart';
import 'package:manejo_certo/core/theme/solar_cycle.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/local/database_providers.dart';
import 'package:manejo_certo/data/repositories/device_preferences_repository.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  group('SolarCycle', () {
    test('resolve corretamente as quatro fases solares', () {
      final window = SolarWindow.tryParse(sunrise: '06:00', sunset: '18:00')!;

      expect(
        SolarClockState.resolve(
          window: window,
          now: DateTime(2026, 6, 1, 5, 40),
        ).phase,
        SolarPhase.dawn,
      );
      expect(
        SolarClockState.resolve(
          window: window,
          now: DateTime(2026, 6, 1, 12, 0),
        ).phase,
        SolarPhase.day,
      );
      expect(
        SolarClockState.resolve(
          window: window,
          now: DateTime(2026, 6, 1, 17, 45),
        ).phase,
        SolarPhase.dusk,
      );
      final night = SolarClockState.resolve(
        window: window,
        now: DateTime(2026, 6, 1, 21, 0),
      );
      expect(night.phase, SolarPhase.night);
      expect(night.isNightForTheme, isTrue);
    });

    test('rejeita janela solar invalida', () {
      expect(SolarWindow.tryParse(sunrise: '18:00', sunset: '06:00'), isNull);
      expect(SolarWindow.tryParse(sunrise: 'invalid', sunset: '18:00'), isNull);
    });
  });

  group('NetworkLatencyTracker', () {
    test('ativa sinal lento com media >= 1800ms ou timeout e recupera rapido', () {
      final tracker = NetworkLatencyTracker();

      expect(tracker.record(1900), isFalse); // apenas 1 amostra
      expect(tracker.record(2000), isTrue); // media 1950ms -> lento
      expect(tracker.isSlowDetected, isTrue);

      tracker.resetOnReconnect();
      expect(tracker.isSlowDetected, isFalse);
      expect(tracker.averageLatencyMs, isNull);

      expect(tracker.record(500, timedOut: true), isTrue);
      expect(tracker.isSlowDetected, isTrue);

      tracker.resetOnReconnect();
      expect(tracker.record(400), isFalse);
      expect(tracker.isSlowDetected, isFalse);
    });
  });

  group('AppBreakpoints', () {
    test('classifica mobile, tablet retrato, tablet paisagem e tela grande', () {
      expect(AppBreakpoints.fromWidth(360), WindowSizeClass.compact);
      expect(AppBreakpoints.fromWidth(599), WindowSizeClass.compact);
      expect(AppBreakpoints.fromWidth(600), WindowSizeClass.medium);
      expect(AppBreakpoints.fromWidth(840), WindowSizeClass.expanded);
      expect(AppBreakpoints.fromWidth(1200), WindowSizeClass.large);
    });
  });

  group('AppDatabase (in-memory)', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('persiste tema e Modo Economia Rural via DevicePreferencesRepository',
        () async {
      final repo = DevicePreferencesRepository(db);

      expect(await repo.readThemePreference(), AppThemePreference.system);
      expect(await repo.readManualRuralDataSaver(), isFalse);

      await repo.saveThemePreference(AppThemePreference.dark);
      await repo.saveManualRuralDataSaver(true);

      expect(await repo.readThemePreference(), AppThemePreference.dark);
      expect(await repo.readManualRuralDataSaver(), isTrue);
    });

    test('conta operacoes pendentes na outbox e atualiza ao concluir', () async {
      final now = DateTime.now().toUtc();
      await db.outboxDao.enqueue(
        OutboxOperationsTableCompanion.insert(
          id: 'op-1',
          accountId: 'acc-1',
          aggregateType: 'location',
          aggregateId: 'loc-1',
          operationType: 'upsert',
          payloadJson: '{"name":"Talhão Norte"}',
          nextRetryAtUtc: now,
          createdAtUtc: now,
        ),
      );

      expect(await db.outboxDao.watchPendingCount().first, 1);

      await db.outboxDao.markStatus(id: 'op-1', status: 'synced');
      expect(await db.outboxDao.watchPendingCount().first, 0);
    });
  });

  group('ManejoCertoApp responsive smoke test', () {
    Future<AppDatabase> pumpAtSize(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase(NativeDatabase.memory());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            appInitialRouteProvider.overrideWithValue(AppRoutes.today),
          ],
          child: const ManejoCertoApp(),
        ),
      );
      await tester.pumpAndSettle();
      return db;
    }

    Future<void> disposeTree(WidgetTester tester, AppDatabase db) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await db.close();
    }

    testWidgets('renderiza navegacao inferior no celular compacto',
        (tester) async {
      final db = await pumpAtSize(tester, const Size(390, 844));
      expect(find.text('Hoje'), findsWidgets);
      expect(find.text('Radar'), findsOneWidget);
      expect(find.text('Locais'), findsOneWidget);
      expect(find.text('Choveu?'), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      await disposeTree(tester, db);
    });

    testWidgets('renderiza NavigationRail no tablet retrato', (tester) async {
      final db = await pumpAtSize(tester, const Size(768, 1024));
      expect(find.byType(NavigationRail), findsOneWidget);
      await disposeTree(tester, db);
    });

    testWidgets('renderiza sidebar estendida em tela grande', (tester) async {
      final db = await pumpAtSize(tester, const Size(1280, 800));
      expect(find.text('PAINEL OPERACIONAL'), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      await disposeTree(tester, db);
    });
  });
}
