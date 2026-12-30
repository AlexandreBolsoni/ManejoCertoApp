import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/shared/widgets/sky_scene_params.dart';
import 'package:manejo_certo/shared/widgets/volumetric_sky_layer.dart';

/// Fotografa o ceu do aplicativo (os mesmos shaders da tela Hoje) para o fundo
/// dos widgets Android: 11 climas, tres momentos de cada um (o sol limpo tem um).
///
/// 1. `flutter test tool/generate_widget_backgrounds_test.dart --dart-define=MC_CAPTURE_DIR=pasta`
/// 2. `node tool/widget_backgrounds_to_webp.mjs pasta`
///
/// O passo 2 grava `res/drawable-nodpi/widget_sky_<clima>_<momento>.webp`.
const _dir = String.fromEnvironment('MC_CAPTURE_DIR');

const _window = SolarWindow(
  sunriseTime: '05:10',
  sunsetTime: '18:24',
  sunriseMin: 310,
  sunsetMin: 1104,
);

/// Clima, codigo WMO, hora e chuva (mm/h).
const _scenes = [
  ('sun', 0, 11.0, 0.0),
  ('cloud_sun', 2, 14.0, 0.0),
  ('cloudy', 3, 14.0, 0.0),
  ('dawn', 2, 5.6, 0.0),
  ('dusk', 2, 18.0, 0.0),
  ('fog', 45, 9.0, 0.0),
  ('rain', 63, 14.0, 3.0),
  ('storm', 95, 14.0, 12.0),
  ('dusk_storm', 95, 18.0, 12.0),
  ('night', 0, 22.0, 0.0),
  ('night_cloud', 2, 22.0, 0.0),
];

void main() {
  testWidgets('fundos dos widgets', (tester) async {
    await tester.runAsync(() async {
      final assets = await SkySceneAssets.load();
      expect(assets, isNotNull);
      const width = 720.0;
      const scene = Size(width, width * 1.15);
      // O widget mostra uma faixa de um ceu mais alto, para o sol e as nuvens
      // terem o tamanho certo.
      const crop = Rect.fromLTWH(0, width * .138, width, width * 2 / 3);

      for (final (name, code, hour, rainMmH) in _scenes) {
        final now = DateTime(2026, 12, 20, hour.floor(), (hour % 1 * 60).round());
        final clock = SolarClockState.resolve(window: _window, now: now);
        final base = SkySceneParams.resolve(
          atmosphere: WeatherAtmosphereState.resolve(
            solarClock: clock,
            weatherCode: code,
            windSpeedKmh: 12,
            currentRainMmH: rainMmH,
            lightningActiveNow: code == 95,
          ),
          window: _window,
          now: now,
        );
        // O astro fica a direita, longe da temperatura, e dentro do recorte
        // tanto do widget quadrado quanto do largo.
        final params = SkySceneParams(
          elevation: base.elevation,
          night: base.night,
          dusk: base.dusk,
          // A direita do texto e ainda dentro do corte quadrado do widget pequeno.
          sunX: .785,
          sunY: .67,
          coverage: base.coverage,
          thickness: base.thickness,
          storm: base.storm,
          rain: base.rain,
          fog: base.fog,
          windKmh: base.windKmh,
          windSign: 1,
        );
        // Sem nuvens os tres momentos seriam iguais: basta um.
        for (var i = 0; i < (name == 'sun' ? 1 : 3); i++) {
          final image = renderSkyStill(
            assets: assets!,
            params: params,
            size: scene,
            crop: crop,
            clock: 40.0 + i * 9,
            driftX: i * .16,
            moonAtUtc: DateTime.utc(2026, 12, 20, 12),
          );
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          File('$_dir/widget_sky_${name}_$i.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        }
      }
    });
  }, skip: _dir.isEmpty);
}
