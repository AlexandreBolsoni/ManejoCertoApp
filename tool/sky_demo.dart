import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/shared/widgets/app_card.dart';
import 'package:manejo_certo/shared/widgets/volumetric_sky_layer.dart';
import 'package:manejo_certo/shared/widgets/weather_sky_background.dart';

/// Demonstracao do ceu em aparelho real, sem login nem internet:
/// `flutter run --profile -t tool/sky_demo.dart`. Toque para trocar de cena.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final watch = Stopwatch()..start();
  await SkySceneAssets.load();
  debugPrint('CEU preparo=${watch.elapsedMilliseconds} ms');
  runApp(const _SkyDemo());
}

/// Impede a queda automatica de qualidade, para comparar niveis.
const _lock = bool.fromEnvironment('MC_LOCK_TIER');

class _SkyDemo extends StatefulWidget {
  const _SkyDemo();

  @override
  State<_SkyDemo> createState() => _SkyDemoState();
}

class _SkyDemoState extends State<_SkyDemo> {
  static const _scenes = [
    ('Sol', 0, 10, 8.0),
    ('Entre nuvens', 2, 9, 12.0),
    ('Nublado', 3, 14, 18.0),
    ('Neblina', 45, 6, 4.0),
    ('Chuva', 63, 15, 22.0),
    ('Tempestade', 95, 15, 34.0),
    ('Granizo', 96, 16, 40.0),
    ('Entardecer', 2, 18, 12.0),
    ('Noite', 0, 22, 5.0),
    ('Noite com chuva', 63, 22, 20.0),
  ];

  int _index = 0;
  AtmosphereQualityTier _tier = AtmosphereQualityTier.high;
  final List<double> _raster = [];
  final List<double> _build = [];

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback((timings) {
      for (final t in timings) {
        _raster.add(t.rasterDuration.inMicroseconds / 1000);
        _build.add(t.buildDuration.inMicroseconds / 1000);
      }
    });
    Timer.periodic(const Duration(seconds: 4), (_) {
      if (_raster.isEmpty) return;
      String stats(List<double> v) {
        v.sort();
        return '${v[v.length ~/ 2].toStringAsFixed(1)}/'
            '${v[(v.length * .95).floor()].toStringAsFixed(1)}';
      }

      debugPrint(
        'CEU ${_scenes[_index].$1} nivel=${_tier.label} '
        'quadros=${_raster.length} raster=${stats(_raster)} '
        'build=${stats(_build)} (mediana/p95 ms)',
      );
      _raster.clear();
      _build.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final (title, code, hour, wind) = _scenes[_index];
    final now = DateTime(2026, 12, 23, hour);
    final clock = SolarClockState.resolve(now: now);
    final atmosphere = WeatherAtmosphereState.resolve(
      solarClock: clock,
      weatherCode: code,
      windSpeedKmh: wind,
    );
    final glass = SolarGlassPalette.resolve(
      phase: clock.phase,
      condition: atmosphere.condition,
      isDark: true,
      volumetricSky: true,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: SolarAtmosphereScope(
        palette: glass,
        phase: clock.phase,
        condition: atmosphere.condition,
        child: Scaffold(
          body: WeatherSkyBackground(
            solarPhase: clock.phase,
            atmosphere: atmosphere,
            tierConfig: AtmosphereQualityTierConfig.high,
            debugNow: now,
            lockTier: _lock,
            onActiveTierChanged: (t) => setState(() => _tier = t),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(
                () => _index = (_index + 1) % _scenes.length,
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 120, 16, 24),
                children: [
                  for (final (text, size) in [
                    ('Santa Teresa, ES', 26.0),
                    ('24°', 72.0),
                    (title, 15.0),
                  ])
                    Text(
                      text,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: size,
                        height: 1.15,
                        fontWeight: FontWeight.w600,
                        color: glass.heroTitleColor,
                        shadows: glass.heroShadows,
                      ),
                    ),
                  const SizedBox(height: 260),
                  for (var i = 0; i < 6; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: AppCard(
                        child: SizedBox(
                          height: 110,
                          child: Text('Cartão ${i + 1}'),
                        ),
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
}
