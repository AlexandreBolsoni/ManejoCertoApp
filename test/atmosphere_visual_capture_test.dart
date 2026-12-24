import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/shared/widgets/animated_weather_hero_icon.dart';
import 'package:manejo_certo/shared/widgets/app_card.dart';
import 'package:manejo_certo/shared/widgets/weather_sky_background.dart';

const _captureDir = String.fromEnvironment('MC_CAPTURE_DIR');

class _VisualCase {
  const _VisualCase({
    required this.fileName,
    required this.title,
    required this.atmosphere,
    required this.isDark,
    this.size = const Size(390, 740),
  });

  final String fileName;
  final String title;
  final WeatherAtmosphereState atmosphere;
  final bool isDark;
  final Size size;
}

Future<void> _exportBoundaryPng(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String fileName,
) async {
  if (_captureDir.isEmpty) return;
  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (byteData != null) {
      final dir = Directory(_captureDir);
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(byteData.buffer.asUint8List());
    }
  });
}

Future<void> _exportStoryboardStrip(
  WidgetTester tester,
  List<ui.Image> frames,
  String fileName,
) async {
  if (_captureDir.isEmpty || frames.isEmpty) {
    for (final f in frames) {
      f.dispose();
    }
    return;
  }
  await tester.runAsync(() async {
    const gap = 8;
    final frameW = frames.first.width;
    final frameH = frames.first.height;
    final totalW = frameW * frames.length + gap * (frames.length - 1);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, totalW.toDouble(), frameH.toDouble()),
      Paint()..color = const Color(0xFF0B1120),
    );
    for (var i = 0; i < frames.length; i++) {
      canvas.drawImage(
        frames[i],
        Offset((i * (frameW + gap)).toDouble(), 0),
        Paint(),
      );
      frames[i].dispose();
    }
    final picture = recorder.endRecording();
    final composed = await picture.toImage(totalW, frameH);
    picture.dispose();
    final byteData = await composed.toByteData(format: ui.ImageByteFormat.png);
    composed.dispose();
    if (byteData != null) {
      final dir = Directory(_captureDir);
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(byteData.buffer.asUint8List());
    }
  });
}

Future<ui.Image?> _grabBoundaryImage(
  WidgetTester tester,
  GlobalKey boundaryKey,
) async {
  if (_captureDir.isEmpty) return null;
  ui.Image? captured;
  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    captured = await boundary.toImage(pixelRatio: 1.0);
  });
  return captured;
}

void main() {
  const fallbackWindow = SolarWindow.fallback;

  SolarClockState clockAt(int hour, int minute) => SolarClockState.resolve(
        window: fallbackWindow,
        now: DateTime(2026, 12, 23, hour, minute),
      );

  final cases = <_VisualCase>[
    _VisualCase(
      fileName: '01_clear_day.png',
      title: 'Sol limpo · 12h',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(12, 0),
        weatherCode: 0,
        windSpeedKmh: 8,
      ),
      isDark: false,
    ),
    _VisualCase(
      fileName: '02_cloudy_day.png',
      title: 'Nublado · 14h',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(14, 0),
        weatherCode: 3,
        windSpeedKmh: 18,
      ),
      isDark: false,
    ),
    _VisualCase(
      fileName: '03_fog_dawn.png',
      title: 'Neblina · Amanhecer',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(5, 40),
        weatherCode: 45,
        windSpeedKmh: 5,
      ),
      isDark: false,
    ),
    _VisualCase(
      fileName: '04_rain_day.png',
      title: 'Chuva forte · Dia',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(15, 0),
        weatherCode: 65,
        currentRainMmH: 9.0,
        windSpeedKmh: 24,
      ),
      isDark: false,
    ),
    _VisualCase(
      fileName: '05_dusk_storm.png',
      title: 'Tempestade · Pôr do sol',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(18, 10),
        weatherCode: 95,
        lightningActiveNow: true,
        windSpeedKmh: 34,
      ),
      isDark: true,
    ),
    _VisualCase(
      fileName: '06_night_clear.png',
      title: 'Noite limpa · 22h',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(22, 0),
        weatherCode: 0,
        windSpeedKmh: 6,
      ),
      isDark: true,
    ),
    _VisualCase(
      fileName: '07_night_cloudy.png',
      title: 'Noite nublada · 22h',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(22, 0),
        weatherCode: 3,
        windSpeedKmh: 16,
      ),
      isDark: true,
    ),
    _VisualCase(
      fileName: '08_night_storm.png',
      title: 'Noite · Tempestade + Raios',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(22, 30),
        weatherCode: 95,
        lightningActiveNow: true,
        windSpeedKmh: 38,
      ),
      isDark: true,
    ),
    _VisualCase(
      fileName: '09_tablet_rain.png',
      title: 'Tablet · Chuva moderada',
      atmosphere: WeatherAtmosphereState.resolve(
        solarClock: clockAt(13, 0),
        weatherCode: 63,
        currentRainMmH: 4.5,
        windSpeedKmh: 20,
      ),
      isDark: false,
      size: const Size(820, 600),
    ),
  ];

  Widget buildSceneWidget({
    required GlobalKey boundaryKey,
    required WeatherAtmosphereState atmosphere,
    required String title,
    required bool isDark,
    Offset? overrideParallaxOffset,
  }) {
    final glass = SolarGlassPalette.resolve(
      phase: atmosphere.solarPhase,
      condition: atmosphere.condition,
      isDark: isDark,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: isDark ? AppTheme.dark() : AppTheme.light(),
      home: RepaintBoundary(
        key: boundaryKey,
        child: Scaffold(
          body: SolarAtmosphereScope(
            palette: glass,
            phase: atmosphere.solarPhase,
            condition: atmosphere.condition,
            child: WeatherSkyBackground(
              solarPhase: atmosphere.solarPhase,
              condition: atmosphere.condition,
              atmosphere: atmosphere,
              tierConfig: AtmosphereQualityTierConfig.high,
              solarWindow: fallbackWindow,
              overrideParallaxOffset: overrideParallaxOffset,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 108),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedWeatherHeroIcon(
                            condition: atmosphere.condition,
                            solarPhase: atmosphere.solarPhase,
                            size: 52,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '26°',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 54,
                              fontWeight: FontWeight.w800,
                              color: glass.heroTitleColor,
                              shadows: glass.heroShadows,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: glass.heroSubtitleColor,
                          shadows: glass.heroShadows,
                        ),
                      ),
                      const Spacer(),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Legibilidade · ${atmosphere.label}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Vento ${atmosphere.windSpeedKmh.round()} km/h · '
                              'Fase ${atmosphere.solarPhase.name}',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  for (final c in cases) {
    testWidgets('matriz visual · ${c.title}', (tester) async {
      tester.view.physicalSize = c.size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        buildSceneWidget(
          boundaryKey: boundaryKey,
          atmosphere: c.atmosphere,
          title: c.title,
          isDark: c.isDark,
        ),
      );

      for (var i = 0; i < 32; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.text(c.title), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _exportBoundaryPng(tester, boundaryKey, c.fileName);
    });
  }

  testWidgets('sequencia multi-quadro: chuva fisica, crossfade, ciclo solar e parallax',
      (tester) async {
    tester.view.physicalSize = const Size(260, 460);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // 1. Sequencia de movimento da chuva fisica (4 quadros cronologicos)
    final rainKey = GlobalKey();
    final rainAtmo = WeatherAtmosphereState.resolve(
      solarClock: clockAt(15, 0),
      weatherCode: 65,
      currentRainMmH: 9.0,
      windSpeedKmh: 28,
    );
    await tester.pumpWidget(
      buildSceneWidget(
        boundaryKey: rainKey,
        atmosphere: rainAtmo,
        title: 'Chuva · Quadros',
        isDark: false,
      ),
    );
    final rainFrames = <ui.Image>[];
    for (var step = 0; step < 4; step++) {
      for (var t = 0; t < 6; t++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      final img = await _grabBoundaryImage(tester, rainKey);
      if (img != null) rainFrames.add(img);
    }
    await _exportStoryboardStrip(tester, rainFrames, 'seq_01_rain_motion.png');

    // 2. Sequencia de crossfade suave: Sol limpo -> Chuva forte
    final crossKey = GlobalKey();
    final clearAtmo = WeatherAtmosphereState.resolve(
      solarClock: clockAt(12, 0),
      weatherCode: 0,
      windSpeedKmh: 8,
    );
    await tester.pumpWidget(
      buildSceneWidget(
        boundaryKey: crossKey,
        atmosphere: clearAtmo,
        title: 'Transicao',
        isDark: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    final crossFrames = <ui.Image>[];
    final f0 = await _grabBoundaryImage(tester, crossKey);
    if (f0 != null) crossFrames.add(f0);

    await tester.pumpWidget(
      buildSceneWidget(
        boundaryKey: crossKey,
        atmosphere: rainAtmo,
        title: 'Transicao',
        isDark: false,
      ),
    );
    for (final waitMs in const [240, 360, 500]) {
      for (var i = 0; i < waitMs ~/ 40; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      final img = await _grabBoundaryImage(tester, crossKey);
      if (img != null) crossFrames.add(img);
    }
    await _exportStoryboardStrip(
      tester,
      crossFrames,
      'seq_02_crossfade_clear_to_rain.png',
    );

    // 3. Sequencia de iluminacao solar (Amanhecer -> Dia -> Entardecer -> Noite)
    final solarKey = GlobalKey();
    final solarStates = [
      (clockAt(5, 45), false, 'Amanhecer'),
      (clockAt(12, 0), false, 'Dia'),
      (clockAt(18, 10), true, 'Entardecer'),
      (clockAt(22, 0), true, 'Noite'),
    ];
    final solarFrames = <ui.Image>[];
    for (final (clk, dark, label) in solarStates) {
      await tester.pumpWidget(
        buildSceneWidget(
          boundaryKey: solarKey,
          atmosphere: WeatherAtmosphereState.resolve(
            solarClock: clk,
            weatherCode: 2,
            windSpeedKmh: 12,
          ),
          title: label,
          isDark: dark,
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      final img = await _grabBoundaryImage(tester, solarKey);
      if (img != null) solarFrames.add(img);
    }
    await _exportStoryboardStrip(
      tester,
      solarFrames,
      'seq_03_solar_lighting_cycle.png',
    );

    // 4. Sequencia de parallax diferencial (-1.0, 0.0, +1.0)
    final parallaxKey = GlobalKey();
    final cloudyAtmo = WeatherAtmosphereState.resolve(
      solarClock: clockAt(14, 0),
      weatherCode: 2,
      windSpeedKmh: 14,
    );
    final parallaxFrames = <ui.Image>[];
    for (final dx in const [-1.0, 0.0, 1.0]) {
      await tester.pumpWidget(
        buildSceneWidget(
          boundaryKey: parallaxKey,
          atmosphere: cloudyAtmo,
          title: 'Parallax $dx',
          isDark: false,
          overrideParallaxOffset: Offset(dx, 0.25),
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      final img = await _grabBoundaryImage(tester, parallaxKey);
      if (img != null) parallaxFrames.add(img);
    }
    await _exportStoryboardStrip(
      tester,
      parallaxFrames,
      'seq_04_parallax_shift.png',
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('isolamento RepaintBoundary: ticks de animacao nao reconstroem filho',
      (tester) async {
    var childBuilds = 0;
    final stormAtmo = WeatherAtmosphereState.resolve(
      solarClock: clockAt(22, 0),
      weatherCode: 95,
      lightningActiveNow: true,
      windSpeedKmh: 30,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: WeatherSkyBackground(
          solarPhase: SolarPhase.night,
          condition: SkyWeatherCondition.thunderstorm,
          atmosphere: stormAtmo,
          tierConfig: AtmosphereQualityTierConfig.high,
          child: Builder(
            builder: (context) {
              childBuilds++;
              return const Text('Conteudo Isolado');
            },
          ),
        ),
      ),
    );
    final initialBuilds = childBuilds;
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    // Os ticks de chuva/nuvens/raios nao podem reconstruir a arvore filha (0 rebuilds extra)
    expect(childBuilds, equals(initialBuilds));
    expect(tester.takeException(), isNull);
  });
}
