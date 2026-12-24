import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/shared/widgets/weather_sky_background.dart';

class _WidgetAtmoScene {
  const _WidgetAtmoScene({
    required this.fileName,
    required this.atmosphere,
    required this.isDark,
    this.advanceMs = 1400,
    this.brightSkyScrim = false,
  });

  final String fileName;
  final WeatherAtmosphereState atmosphere;
  final bool isDark;
  final int advanceMs;
  final bool brightSkyScrim;
}

/// Captura 11 quadros estaticos REAIS diretamente do motor atmosferico
/// `WeatherSkyBackground` (OS-2026-02) para uso como fundo oficial dos widgets
/// Android (`android/app/src/main/res/drawable-nodpi/widget_bg_atmo_*.png`),
/// garantindo fidelidade visual identica a animacao de fundo do aplicativo.
void main() {
  const fallbackWindow = SolarWindow.fallback;

  SolarClockState clockAt(int hour, int minute) => SolarClockState.resolve(
        window: fallbackWindow,
        now: DateTime(2026, 12, 24, hour, minute),
      );

  final scenes = <_WidgetAtmoScene>[
    _WidgetAtmoScene(
      fileName: 'widget_bg_atmo_sun.png',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(11, 30),
        weatherCode: 0,
        windSpeedKmh: 8,
      ),
      isDark: false,
      brightSkyScrim: true,
    ),
    _WidgetAtmoScene(
      fileName: 'widget_bg_atmo_cloud_sun.png',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(14, 0),
        weatherCode: 2,
        windSpeedKmh: 12,
      ),
      isDark: false,
      brightSkyScrim: true,
    ),
    _WidgetAtmoScene(
      fileName: 'widget_bg_atmo_cloudy.png',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(14, 0),
        weatherCode: 3,
        windSpeedKmh: 16,
      ),
      isDark: false,
      brightSkyScrim: true,
    ),
    _WidgetAtmoScene(
      fileName: 'widget_bg_atmo_dawn.png',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(6, 5),
        weatherCode: 2,
        windSpeedKmh: 9,
      ),
      isDark: false,
      brightSkyScrim: true,
    ),
    _WidgetAtmoScene(
      fileName: 'widget_bg_atmo_dusk.png',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(18, 15),
        weatherCode: 2,
        windSpeedKmh: 11,
      ),
      isDark: false,
      brightSkyScrim: true,
    ),
    _WidgetAtmoScene(
      fileName: 'widget_bg_atmo_fog.png',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(7, 15),
        weatherCode: 45,
        windSpeedKmh: 5,
      ),
      isDark: false,
      brightSkyScrim: true,
    ),
    _WidgetAtmoScene(
      fileName: 'widget_bg_atmo_rain.png',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(15, 0),
        weatherCode: 63,
        currentRainMmH: 5.5,
        windSpeedKmh: 22,
      ),
      isDark: true,
    ),
    _WidgetAtmoScene(
      fileName: 'widget_bg_atmo_storm.png',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(16, 0),
        weatherCode: 95,
        lightningActiveNow: true,
        currentRainMmH: 14.0,
        windSpeedKmh: 36,
      ),
      isDark: true,
      advanceMs: 2600,
    ),
    _WidgetAtmoScene(
      fileName: 'widget_bg_atmo_dusk_storm.png',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(18, 15),
        weatherCode: 95,
        lightningActiveNow: true,
        currentRainMmH: 12.0,
        windSpeedKmh: 32,
      ),
      isDark: true,
      advanceMs: 2600,
    ),
    _WidgetAtmoScene(
      fileName: 'widget_bg_atmo_night.png',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(22, 0),
        weatherCode: 0,
        windSpeedKmh: 6,
      ),
      isDark: true,
    ),
    _WidgetAtmoScene(
      fileName: 'widget_bg_atmo_night_cloud.png',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(22, 0),
        weatherCode: 3,
        windSpeedKmh: 12,
      ),
      isDark: true,
    ),
  ];

  testWidgets('render all 11 real OS-2026-02 backgrounds for Android widgets',
      (tester) async {
    final outDir = Directory('android/app/src/main/res/drawable-nodpi');
    if (!outDir.existsSync()) {
      outDir.createSync(recursive: true);
    }

    const renderSize = Size(480, 320);
    tester.view.physicalSize = renderSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    for (final scene in scenes) {
      final key = GlobalKey();
      final glass = SolarGlassPalette.resolve(
        phase: scene.atmosphere.solarPhase,
        condition: scene.atmosphere.condition,
        isDark: scene.isDark,
      );

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: scene.isDark ? ThemeMode.dark : ThemeMode.light,
          home: Scaffold(
            backgroundColor: Colors.transparent,
            body: RepaintBoundary(
              key: key,
              child: SizedBox(
                width: renderSize.width,
                height: renderSize.height,
                child: SolarAtmosphereScope(
                  palette: glass,
                  phase: scene.atmosphere.solarPhase,
                  condition: scene.atmosphere.condition,
                  child: WeatherSkyBackground(
                    condition: scene.atmosphere.condition,
                    solarPhase: scene.atmosphere.solarPhase,
                    atmosphere: scene.atmosphere,
                    tierConfig: AtmosphereQualityTierConfig.high,
                    solarWindow: fallbackWindow,
                    child: DecoratedBox(
                      // Scrim calibrado para contraste AA/AAA mantendo a cena viva
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: scene.brightSkyScrim
                              ? const [
                                  Color(0x36071222),
                                  Color(0x52071222),
                                  Color(0x8E071222),
                                ]
                              : const [
                                  Color(0x16071222),
                                  Color(0x30071222),
                                  Color(0x74071222),
                                ],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      // Avanca o motor atmosferico para posicionar nuvens, gotas e claroes em quadro vivo
      const stepMs = 100;
      final steps = scene.advanceMs ~/ stepMs;
      for (var i = 0; i < steps; i++) {
        await tester.pump(const Duration(milliseconds: stepMs));
      }

      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await boundary.toImage(pixelRatio: 1.5); // 720x480 crisp!
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        img.dispose();
        final file = File('${outDir.path}/${scene.fileName}');
        await file.writeAsBytes(bytes!.buffer.asUint8List(), flush: true);
      });
    }
  });
}
