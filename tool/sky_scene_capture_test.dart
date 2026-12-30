import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/shared/widgets/volumetric_sky_layer.dart';
import 'package:manejo_certo/shared/widgets/weather_sky_background.dart';

/// Gera folhas de contato do ceu volumetrico e mede o contraste do texto:
/// `flutter test tool/sky_scene_capture_test.dart --dart-define=MC_CAPTURE_DIR=pasta`
const _dir = String.fromEnvironment('MC_CAPTURE_DIR');
const _hours = String.fromEnvironment('MC_HOURS', defaultValue: '9,18');
const _name = String.fromEnvironment('MC_NAME', defaultValue: 'ceu');

const _codes = String.fromEnvironment(
  'MC_CODES',
  defaultValue: '0,2,3,45,63,95',
);

/// Coberturas de nuvem (%) para comparar no lugar das condicoes.
const _covers = String.fromEnvironment('MC_COVERS');

/// Desenha o texto do topo e mede o contraste no lugar de cada letra.
const _text = bool.fromEnvironment('MC_TEXT');

/// Anima por este tempo antes da captura (o primeiro raio sai em 1,5 s).
const _pumpMs = int.fromEnvironment('MC_PUMP_MS');
const _balanced = bool.fromEnvironment('MC_BALANCED');
const _scale = String.fromEnvironment('MC_SCALE', defaultValue: '0.525');

void main() {
  const window = SolarWindow(
    sunriseTime: '05:10',
    sunsetTime: '18:24',
    sunriseMin: 310,
    sunsetMin: 1104,
  );
  final scenes = _covers.isEmpty
      ? [for (final code in _codes.split(',').map(int.parse)) (code, null as int?)]
      : [
          for (final c in _covers.split(',').map(int.parse))
            (c >= 75 ? 3 : (c < 25 ? 0 : 2), c as int?),
        ];
  final hours = _hours.split(',').map(double.parse).toList();
  final cell = const Size(390, 813) * double.parse(_scale);

  Widget scene(double hour, int code, int? cover, Color ink) {
    final now =
        DateTime(2026, 12, 23, hour.floor(), (hour % 1 * 60).round());
    final clock = SolarClockState.resolve(window: window, now: now);
    final atmosphere = WeatherAtmosphereState.resolve(
      solarClock: clock,
      weatherCode: code,
      windSpeedKmh: 12,
      cloudCoverPct: cover,
    );
    final shadows = SolarGlassPalette.resolve(
      phase: clock.phase,
      condition: atmosphere.condition,
      isDark: true,
      volumetricSky: true,
    ).heroShadows;
    return SizedBox.fromSize(
      size: cell,
      child: FittedBox(
        child: SizedBox(
          width: 390,
          height: 813,
          child: WeatherSkyBackground(
            solarPhase: clock.phase,
            solarWindow: window,
            debugNow: now,
            atmosphere: atmosphere,
            tierConfig: _balanced
                ? AtmosphereQualityTierConfig.balanced
                : AtmosphereQualityTierConfig.high,
            child: !_text
                ? const SizedBox.expand()
                : Padding(
                    padding: const EdgeInsets.only(top: 110),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (text, size, weight) in const [
                          ('FAZENDA DO VALE', 11.0, FontWeight.w700),
                          ('Santa Teresa, ES', 26.0, FontWeight.w700),
                          ('28°', 72.0, FontWeight.w400),
                          ('Sol entre nuvens · 30° / 19°', 14.0,
                              FontWeight.w600),
                        ])
                          Text(
                            text,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              inherit: false,
                              fontFamily: 'DM Sans',
                              fontSize: size,
                              fontWeight: weight,
                              height: 1.25,
                              color: ink,
                              shadows: shadows,
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  testWidgets('folha de contato', (tester) async {
    await tester.runAsync(SkySceneAssets.load);
    expect(SkySceneAssets.instance, isNotNull);
    final font = FontLoader('DM Sans')
      ..addFont(rootBundle.load('assets/fonts/DMSans-Variable.ttf'));
    await font.load();
    tester.view.physicalSize =
        Size(cell.width * scenes.length, cell.height * hours.length);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 28);
    addTearDown(tester.view.reset);

    final key = GlobalKey();
    Future<(ui.Image, ByteData)> render(Color ink) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: RepaintBoundary(
            key: key,
            child: Column(
              children: [
                for (final hour in hours)
                  Row(
                    children: [
                      for (final (code, cover) in scenes)
                        scene(hour, code, cover, ink),
                    ],
                  ),
              ],
            ),
          ),
        ),
      );
      for (var ms = 0; ms < _pumpMs; ms += 34) {
        await tester.pump(const Duration(milliseconds: 34));
      }
      late (ui.Image, ByteData) result;
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        result = (image, (await image.toByteData())!);
      });
      return result;
    }

    final (image, inked) = await render(Colors.white);
    if (_text) {
      // Mesma cena com letras invisiveis: sobra o fundo exato de cada letra.
      final (_, bare) = await render(Colors.transparent);
      double lum(ByteData d, int i) => Color.fromARGB(
            255,
            d.getUint8(i),
            d.getUint8(i + 1),
            d.getUint8(i + 2),
          ).computeLuminance();
      for (var row = 0; row < hours.length; row++) {
        final cells = <String>[];
        for (var col = 0; col < scenes.length; col++) {
          final contrasts = <double>[];
          for (var y = 0; y < cell.height * .4; y++) {
            for (var x = 0; x < cell.width; x++) {
              final px = (col * cell.width).floor() + x;
              final py = (row * cell.height).floor() + y;
              final i = (py * image.width + px) * 4;
              if (i + 3 >= inked.lengthInBytes) continue;
              if (inked.getUint8(i) < 250 ||
                  inked.getUint8(i + 1) < 250 ||
                  inked.getUint8(i + 2) < 250 ||
                  bare.getUint8(i + 2) >= 250) {
                continue;
              }
              contrasts.add(1.05 / (lum(bare, i) + .05));
            }
          }
          contrasts.sort();
          double at(double q) => contrasts[(contrasts.length * q).floor()];
          cells.add(
            '${at(.5).toStringAsFixed(1)}/${at(.05).toStringAsFixed(1)}',
          );
        }
        debugPrint('${hours[row]}h contraste mediana/p5: ${cells.join('  ')}');
      }
    }
    await tester.runAsync(() async {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_dir/$_name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    await tester.pumpWidget(const SizedBox());
  }, skip: _dir.isEmpty);
}
