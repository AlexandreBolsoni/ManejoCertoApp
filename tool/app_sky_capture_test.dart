import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:manejo_certo/app/app.dart';
import 'package:manejo_certo/app/router/app_router.dart';
import 'package:manejo_certo/app/router/app_routes.dart';
import 'package:manejo_certo/app/shell/app_shell.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/local/database_providers.dart';
import 'package:manejo_certo/data/repositories/device_preferences_repository.dart';
import 'package:manejo_certo/shared/widgets/volumetric_sky_layer.dart';

/// Captura telas inteiras do app com o ceu novo, nos dois temas:
/// `flutter test tool/app_sky_capture_test.dart --dart-define=MC_CAPTURE_DIR=pasta`
const _dir = String.fromEnvironment('MC_CAPTURE_DIR');

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  final cases = [
    for (final theme in [AppThemePreference.light, AppThemePreference.dark])
      for (final (route, code, phase, size) in [
        (AppRoutes.today, 2, SolarPhase.day, const Size(390, 844)),
        (AppRoutes.today, 95, SolarPhase.day, const Size(390, 844)),
        (AppRoutes.today, 0, SolarPhase.dusk, const Size(390, 844)),
        (AppRoutes.locations, 2, SolarPhase.day, const Size(390, 844)),
        (AppRoutes.alerts, 2, SolarPhase.dusk, const Size(390, 844)),
        (AppRoutes.today, 2, SolarPhase.day, const Size(1280, 800)),
      ])
        (theme, route, code, phase, size),
  ];

  for (final (index, (theme, route, code, phase, size)) in cases.indexed) {
    testWidgets('$index ${theme.name} $route $code', (tester) async {
      for (final channel in const [
        'home_widget/updates',
        'dev.fluttercommunity.plus/connectivity_status',
        'dev.fluttercommunity.plus/connectivity',
      ]) {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          MethodChannel(channel),
          (call) async => call.method == 'check' ? ['none'] : null,
        );
      }
      await tester.runAsync(SkySceneAssets.load);
      expect(SkySceneAssets.instance, isNotNull);
      for (final (family, file) in const [
        ('DM Sans', 'DMSans-Variable'),
        ('Manrope', 'Manrope-Variable'),
      ]) {
        final font = FontLoader(family)
          ..addFont(rootBundle.load('assets/fonts/$file.ttf'));
        await font.load();
      }
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 28, bottom: 16);
      addTearDown(tester.view.reset);
      final db = AppDatabase(NativeDatabase.memory());
      await DevicePreferencesRepository(db).saveThemePreference(theme);
      const window = SolarWindow.fallback;
      final minute = switch (phase) {
        SolarPhase.dusk => window.sunsetMin - 9,
        _ => window.sunriseMin + 210,
      };
      final atmosphere = WeatherAtmosphereState.resolve(
        solarClock: SolarClockState.resolve(
          window: window,
          now: DateTime(2026, 12, 23, minute ~/ 60, minute % 60),
        ),
        weatherCode: code,
        windSpeedKmh: 14,
      );
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              appInitialRouteProvider.overrideWithValue(route),
              activeAtmosphereProvider
                  .overrideWithValue(AsyncData(atmosphere)),
            ],
            child: const ManejoCertoApp(),
          ),
        ),
      );
      for (var i = 0; i < 24; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$_dir/app$index.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await db.close();
    }, skip: _dir.isEmpty);
  }
}
