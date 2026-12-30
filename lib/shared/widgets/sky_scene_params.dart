import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../core/theme/solar_cycle.dart';
import '../../core/theme/weather_atmosphere.dart';

double _lerp(double a, double b, double t) => a + (b - a) * t;

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Traduz a previsao em valores continuos para o ceu volumetrico
/// (`shaders/clouds.frag` e `shaders/sky_scene.frag`).
///
/// Os valores de cada condicao sao os do canvas "Novo ceu do ManejoCerto"; a
/// cobertura, a chuva, a visibilidade e o CAPE reais ajustam a cena em volta
/// deles, sem nunca contradizer a condicao mostrada no topo do app.
@immutable
class SkySceneParams {
  const SkySceneParams({
    required this.elevation,
    required this.night,
    required this.dusk,
    required this.sunX,
    required this.sunY,
    required this.coverage,
    required this.thickness,
    required this.storm,
    required this.rain,
    required this.fog,
    required this.windKmh,
    required this.windSign,
  });

  /// Altura do sol: 0 no horizonte, perto de 1 ao meio-dia, negativa a noite.
  final double elevation;

  /// 0 = dia, 1 = noite fechada.
  final double night;

  /// Forca das cores de nascer e por do sol.
  final double dusk;

  /// Posicao do sol ou da lua na tela (0-1, com y = 1 no topo).
  final double sunX;
  final double sunY;

  final double coverage;
  final double thickness;
  final double storm;
  final double rain;
  final double fog;
  final double windKmh;

  /// +1 empurra nuvens e chuva para a direita; -1, para a esquerda.
  final double windSign;

  double get haze => fog * .4 + rain * .15;

  /// Inclinacao da chuva (tangente), entre 4 e 24 graus.
  double get rainTilt =>
      math.tan((4 + windKmh * .42).clamp(4.0, 24.0) * math.pi / 180) * windSign;

  /// Quanto as nuvens andam por segundo.
  double get driftPerSecond => (.006 + windKmh * .0011) * windSign;

  double get exposure => _lerp(
        _lerp(.70, .80, dusk) * (1 - .12 * storm),
        1.7 + 1.5 * _smooth(.6, .9, coverage),
        night,
      );

  static SkySceneParams resolve({
    required WeatherAtmosphereState atmosphere,
    required SolarWindow window,
    required DateTime now,
  }) {
    final minute = sceneMinute(
      phase: atmosphere.solarPhase,
      window: window,
      now: now,
    );
    final span = (window.sunsetMin - window.sunriseMin).toDouble();
    final p = (minute - window.sunriseMin) / span;
    final elevation = p >= 0 && p <= 1
        ? math.sin(math.pi * p) * .95
        : -math.min(p < 0 ? -p : p - 1, .5) * 2.2;
    final night = 1 - _smooth(-.17, -.04, elevation);
    final dusk =
        _smooth(-.24, -.02, elevation) * (1 - _smooth(.10, .42, elevation));
    final q = p.clamp(0.0, 1.0);

    final (coverage, thickness, storm, rain, fog) =
        switch (atmosphere.condition) {
      SkyWeatherCondition.clear => (0.0, .60, .0, .0, .0),
      SkyWeatherCondition.partlyCloudy => (.46, .85, .0, .0, .0),
      SkyWeatherCondition.cloudy => (.80, .90, .0, .0, .0),
      SkyWeatherCondition.fog => (.30, .60, .0, .0, 1.5),
      SkyWeatherCondition.preStorm => (.88, 1.35, .75, .0, .0),
      SkyWeatherCondition.rain => (.90, 1.10, .55, .62, .0),
      SkyWeatherCondition.thunderstorm => (.93, 1.50, 1.0, 1.0, .0),
    };

    final hasCumulus =
        atmosphere.condition == SkyWeatherCondition.partlyCloudy ||
            atmosphere.condition == SkyWeatherCondition.cloudy;
    final cape = atmosphere.capeJkg;

    return SkySceneParams(
      elevation: elevation,
      night: night,
      dusk: dusk,
      // O sol sobe e desce pelas laterais e cruza a tela acima do texto do
      // topo, para nunca passar atras do nome do lugar e da temperatura.
      sunX: night > .5 ? .84 : .5 + .40 * math.sin((.5 - q) * math.pi),
      sunY: night > .5
          ? .90
          : .66 + .26 * (1 - math.pow((2 * q - 1).abs(), 6.5)),
      coverage: _coverage(
        atmosphere.condition,
        atmosphere.cloudCoverPct,
        coverage,
      ),
      // Energia para trovoada (CAPE) deixa os cumulos mais altos.
      thickness: thickness +
          (hasCumulus ? .35 * ((cape - 800) / 2200).clamp(0.0, 1.0) : 0),
      storm: storm,
      rain: atmosphere.condition == SkyWeatherCondition.rain
          ? _rain(atmosphere.rainMmH, atmosphere.rainIntensity)
          : rain,
      fog: math.max(fog, _haziness(atmosphere.visibilityKm)),
      windKmh: atmosphere.windSpeedKmh,
      windSign: _windSign(atmosphere.windFromDeg),
    );
  }

  /// Minuto do dia que a cena representa. Normalmente e a hora atual; no
  /// simulador (ex.: "Noite" ao meio-dia), usa um horario tipico daquela fase.
  @visibleForTesting
  static double sceneMinute({
    required SolarPhase phase,
    required SolarWindow window,
    required DateTime now,
  }) {
    final minute = now.hour * 60 + now.minute + now.second / 60;
    // A fase do app e atualizada de tempos em tempos: tolera pequeno atraso.
    for (final offset in const [0, -20, 20]) {
      final near = now.add(Duration(minutes: offset));
      if (SolarClockState.resolve(window: window, now: near).phase == phase) {
        return minute;
      }
    }
    return switch (phase) {
      SolarPhase.dawn => window.sunriseMin + 12.0,
      SolarPhase.day => (window.sunriseMin + window.sunsetMin) / 2 - 150,
      SolarPhase.dusk => window.sunsetMin - 9.0,
      SolarPhase.night => 22 * 60.0,
    };
  }

  static double _curve(List<(double, double)> points, double x) {
    if (x <= points.first.$1) return points.first.$2;
    for (var i = 1; i < points.length; i++) {
      final (x1, y1) = points[i];
      final (x0, y0) = points[i - 1];
      if (x <= x1) return _lerp(y0, y1, (x - x0) / (x1 - x0));
    }
    return points.last.$2;
  }

  static double _coverage(
    SkyWeatherCondition condition,
    int? pct,
    double standard,
  ) {
    final (min, max) = switch (condition) {
      SkyWeatherCondition.clear => (.0, .30),
      SkyWeatherCondition.partlyCloudy => (.34, .60),
      SkyWeatherCondition.cloudy => (.70, .84),
      _ => (standard, standard),
    };
    // Zero fora de "ceu limpo" quer dizer dado ausente em previsoes antigas.
    if (pct == null ||
        (pct <= 0 && condition != SkyWeatherCondition.clear)) {
      return standard;
    }
    return _curve(
      const [
        (10, 0),
        (25, .30),
        (50, .46),
        (75, .66),
        (88, .80),
        (100, .84),
      ],
      pct.toDouble(),
    ).clamp(min, max);
  }

  static double _rain(double mmH, RainIntensityLevel level) {
    if (mmH >= .1) {
      return _curve(
        const [(.1, .30), (1, .42), (3, .62), (8, .85), (15, 1)],
        mmH,
      );
    }
    return switch (level) {
      RainIntensityLevel.light || RainIntensityLevel.none => .38,
      RainIntensityLevel.moderate => .62,
      RainIntensityLevel.heavy => .85,
    };
  }

  /// Visibilidade abaixo de 5 km deixa o ar levemente leitoso.
  static double _haziness(int? visibilityKm) => visibilityKm == null
      ? 0
      : .45 * ((5 - visibilityKm) / 4).clamp(0.0, 1.0);

  /// O sol nasce a direita da tela, entao o leste fica a direita: vento que
  /// vem do leste leva as nuvens para a esquerda.
  static double _windSign(int? fromDeg) {
    if (fromDeg == null) return 1;
    return math.sin(fromDeg * math.pi / 180) > .02 ? -1 : 1;
  }

  /// Aproxima a cena da previsao nova aos poucos. O astro so troca de lugar
  /// quando sol e lua estao apagados, para nunca deslizar pelo ceu.
  static SkySceneParams lerp(SkySceneParams a, SkySceneParams b, double t) {
    if (t >= 1) return b;
    final night = _lerp(a.night, b.night, t);
    final sameBody = (a.night > .5) == (b.night > .5);
    final crossed = (night > .5) == (b.night > .5);
    final pos = sameBody
        ? Offset(_lerp(a.sunX, b.sunX, t), _lerp(a.sunY, b.sunY, t))
        : (crossed ? Offset(b.sunX, b.sunY) : Offset(a.sunX, a.sunY));
    return SkySceneParams(
      elevation: _lerp(a.elevation, b.elevation, t),
      night: night,
      dusk: _lerp(a.dusk, b.dusk, t),
      sunX: pos.dx,
      sunY: pos.dy,
      coverage: _lerp(a.coverage, b.coverage, t),
      thickness: _lerp(a.thickness, b.thickness, t),
      storm: _lerp(a.storm, b.storm, t),
      rain: _lerp(a.rain, b.rain, t),
      fog: _lerp(a.fog, b.fog, t),
      windKmh: _lerp(a.windKmh, b.windKmh, t),
      windSign: _lerp(a.windSign, b.windSign, t),
    );
  }

  bool isCloseTo(SkySceneParams o) {
    bool near(double x, double y) => (x - y).abs() < .002;
    return near(elevation, o.elevation) &&
        near(night, o.night) &&
        near(dusk, o.dusk) &&
        near(sunX, o.sunX) &&
        near(sunY, o.sunY) &&
        near(coverage, o.coverage) &&
        near(thickness, o.thickness) &&
        near(storm, o.storm) &&
        near(rain, o.rain) &&
        near(fog, o.fog) &&
        (windKmh - o.windKmh).abs() < .2 &&
        near(windSign, o.windSign);
  }
}
