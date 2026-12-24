import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../core/theme/solar_cycle.dart';

/// Parametros numericos do shader `shaders/sky.frag`, portados de
/// `ManejoCerto/src/modules/weather/views/WebGLSkyCanvas.tsx`.
@immutable
class SkyShaderParams {
  const SkyShaderParams({
    required this.skyTop,
    required this.skyMid,
    required this.skyLow,
    required this.horizonGlow,
    required this.cloudLit,
    required this.cloudShadow,
    required this.sunColor,
    required this.lightningTint,
    required this.sunX,
    required this.sunY,
    required this.sunIntensity,
    required this.rayStrength,
    required this.horizonStrength,
    required this.cloudCoverage,
    required this.cloudDensity,
    required this.cloudScale,
    required this.fogAmount,
    required this.silverLining,
    required this.stormMood,
  });

  final Color skyTop;
  final Color skyMid;
  final Color skyLow;
  final Color horizonGlow;
  final Color cloudLit;
  final Color cloudShadow;
  final Color sunColor;
  final Color lightningTint;
  final double sunX;
  final double sunY;
  final double sunIntensity;
  final double rayStrength;
  final double horizonStrength;
  final double cloudCoverage;
  final double cloudDensity;
  final double cloudScale;
  final double fogAmount;
  final double silverLining;
  final double stormMood;

  static Color _rgb(int r, int g, int b) => Color.fromARGB(255, r, g, b);

  static double _lerpD(double a, double b, double t) => a + (b - a) * t;

  /// Interpolacao suave de todos os uniforms RGB e fisicos (`dt * 2.4`, doc 09 §7.3).
  static SkyShaderParams lerp(SkyShaderParams a, SkyShaderParams b, double t) {
    if (t <= 0.0) return a;
    if (t >= 1.0) return b;
    final k = t;
    return SkyShaderParams(
      skyTop: Color.lerp(a.skyTop, b.skyTop, k) ?? b.skyTop,
      skyMid: Color.lerp(a.skyMid, b.skyMid, k) ?? b.skyMid,
      skyLow: Color.lerp(a.skyLow, b.skyLow, k) ?? b.skyLow,
      horizonGlow: Color.lerp(a.horizonGlow, b.horizonGlow, k) ?? b.horizonGlow,
      cloudLit: Color.lerp(a.cloudLit, b.cloudLit, k) ?? b.cloudLit,
      cloudShadow: Color.lerp(a.cloudShadow, b.cloudShadow, k) ?? b.cloudShadow,
      sunColor: Color.lerp(a.sunColor, b.sunColor, k) ?? b.sunColor,
      lightningTint:
          Color.lerp(a.lightningTint, b.lightningTint, k) ?? b.lightningTint,
      sunX: _lerpD(a.sunX, b.sunX, k),
      sunY: _lerpD(a.sunY, b.sunY, k),
      sunIntensity: _lerpD(a.sunIntensity, b.sunIntensity, k),
      rayStrength: _lerpD(a.rayStrength, b.rayStrength, k),
      horizonStrength: _lerpD(a.horizonStrength, b.horizonStrength, k),
      cloudCoverage: _lerpD(a.cloudCoverage, b.cloudCoverage, k),
      cloudDensity: _lerpD(a.cloudDensity, b.cloudDensity, k),
      cloudScale: _lerpD(a.cloudScale, b.cloudScale, k),
      fogAmount: _lerpD(a.fogAmount, b.fogAmount, k),
      silverLining: _lerpD(a.silverLining, b.silverLining, k),
      stormMood: _lerpD(a.stormMood, b.stormMood, k),
    );
  }

  /// Verifica se dois snapshots ainda estao visivelmente distantes durante o lerp.
  bool isCloseTo(SkyShaderParams other, {double epsilon = 0.004}) {
    bool closeC(Color a, Color b) =>
        (a.r - b.r).abs() < epsilon &&
        (a.g - b.g).abs() < epsilon &&
        (a.b - b.b).abs() < epsilon;
    return closeC(skyTop, other.skyTop) &&
        closeC(skyMid, other.skyMid) &&
        closeC(skyLow, other.skyLow) &&
        closeC(horizonGlow, other.horizonGlow) &&
        closeC(cloudLit, other.cloudLit) &&
        closeC(cloudShadow, other.cloudShadow) &&
        closeC(sunColor, other.sunColor) &&
        closeC(lightningTint, other.lightningTint) &&
        (sunX - other.sunX).abs() < epsilon &&
        (sunY - other.sunY).abs() < epsilon &&
        (sunIntensity - other.sunIntensity).abs() < epsilon &&
        (cloudCoverage - other.cloudCoverage).abs() < epsilon &&
        (cloudDensity - other.cloudDensity).abs() < epsilon &&
        (fogAmount - other.fogAmount).abs() < epsilon &&
        (stormMood - other.stormMood).abs() < epsilon;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is SkyShaderParams &&
            other.skyTop == skyTop &&
            other.skyMid == skyMid &&
            other.skyLow == skyLow &&
            other.horizonGlow == horizonGlow &&
            other.cloudLit == cloudLit &&
            other.cloudShadow == cloudShadow &&
            other.sunColor == sunColor &&
            other.lightningTint == lightningTint &&
            other.sunX == sunX &&
            other.sunY == sunY &&
            other.sunIntensity == sunIntensity &&
            other.rayStrength == rayStrength &&
            other.horizonStrength == horizonStrength &&
            other.cloudCoverage == cloudCoverage &&
            other.cloudDensity == cloudDensity &&
            other.cloudScale == cloudScale &&
            other.fogAmount == fogAmount &&
            other.silverLining == silverLining &&
            other.stormMood == stormMood);
  }

  @override
  int get hashCode => Object.hash(
        skyTop,
        skyMid,
        skyLow,
        horizonGlow,
        cloudLit,
        cloudShadow,
        sunColor,
        lightningTint,
        sunX,
        sunY,
        sunIntensity,
        rayStrength,
        horizonStrength,
        cloudCoverage,
        cloudDensity,
        cloudScale,
        fogAmount,
        silverLining,
        stormMood,
      );

  /// Calcula a posicao (x, y) do sol em arco real entre `sunriseMin` e `sunsetMin`
  /// (UV com y=1 no topo). Durante a noite retorna a posicao lunar suave (OS-1).
  static (double x, double y) solarArcPosition({
    required SolarPhase phase,
    SolarWindow? window,
    DateTime? now,
  }) {
    if (phase == SolarPhase.night) {
      return (0.82, 0.86);
    }
    if (window == null || now == null) {
      return switch (phase) {
        SolarPhase.dawn => (0.84, 0.76),
        SolarPhase.dusk => (0.12, 0.72),
        SolarPhase.day => (0.86, 0.90),
        SolarPhase.night => (0.82, 0.86),
      };
    }
    final nowMin = now.hour * 60 + now.minute;
    final span = (window.sunsetMin - window.sunriseMin).clamp(60, 1080);
    final rawProgress = (nowMin - window.sunriseMin) / span;
    final p = rawProgress.clamp(0.0, 1.0);
    // Nasce a direita (0.88) e se poe a esquerda (0.12) cruzando o zenite (y=0.92).
    final x = 0.88 - p * 0.76;
    final y = 0.66 + 0.26 * (1.0 - (2 * p - 1) * (2 * p - 1));
    return (x, y);
  }

  static SkyShaderParams resolve({
    required SkyWeatherCondition condition,
    required SolarPhase phase,
    required bool isLightTheme,
    SolarWindow? solarWindow,
    DateTime? now,
  }) {
    final isClear = condition == SkyWeatherCondition.clear;
    final isPartly = condition == SkyWeatherCondition.partlyCloudy;
    final isCloudy = condition == SkyWeatherCondition.cloudy;
    final isFog = condition == SkyWeatherCondition.fog;
    final isPreStorm = condition == SkyWeatherCondition.preStorm;
    final isRain = condition == SkyWeatherCondition.rain;
    final isStorm = condition == SkyWeatherCondition.thunderstorm;

    final cloudCoverage = isClear
        ? 0.08
        : isPartly
            ? 0.42
            : isCloudy
                ? 0.72
                : isPreStorm
                    ? 0.78
                    : isRain
                        ? 0.84
                        : isStorm
                            ? 0.90
                            : 0.25;
    final cloudDensity = isClear || isFog
        ? 0.0
        : isPartly
            ? 0.84
            : isPreStorm
                ? 0.90
                : isCloudy
                    ? 0.92
                    : isRain
                        ? 0.96
                        : 0.98;
    final cloudScale =
        (isRain || isStorm || isPreStorm) ? 2.15 : (isCloudy ? 2.45 : 2.80);
    final fogAmount = isFog ? 0.78 : 0.0;
    final stormMood = isStorm
        ? 1.0
        : (isRain
            ? 0.82
            : (isPreStorm ? 0.68 : (isCloudy ? 0.45 : 0.0)));

    final (sunX, sunY) = solarArcPosition(
      phase: phase,
      window: solarWindow,
      now: now,
    );
    final dawnLightning = _rgb(248, 204, 186); // ambar-lavanda quente (OS-1)
    final duskLightning = _rgb(240, 178, 224); // violeta-carmesim dramatico (OS-1)
    final iceLightning = _rgb(214, 235, 255); // azul-gelo classico

    if (isLightTheme) {
      if (phase == SolarPhase.dawn) {
        return SkyShaderParams(
          skyTop: isStorm
              ? _rgb(66, 78, 102)
              : (isRain || isPreStorm)
                  ? _rgb(96, 116, 142)
                  : isCloudy
                      ? _rgb(123, 145, 173)
                      : isFog
                          ? _rgb(179, 164, 140)
                          : _rgb(72, 134, 212),
          skyMid: isStorm
              ? _rgb(116, 118, 136)
              : (isRain || isPreStorm)
                  ? _rgb(152, 160, 176)
                  : isCloudy
                      ? _rgb(196, 198, 200)
                      : isFog
                          ? _rgb(220, 200, 166)
                          : _rgb(238, 194, 102),
          skyLow: isStorm
              ? _rgb(214, 188, 162)
              : (isRain || isPreStorm)
                  ? _rgb(228, 220, 210)
                  : _rgb(252, 232, 174),
          horizonGlow: isStorm ? _rgb(244, 160, 74) : _rgb(252, 206, 72),
          cloudLit: (isRain || isStorm || isPreStorm)
              ? _rgb(226, 206, 190)
              : _rgb(255, 246, 212),
          cloudShadow: isStorm
              ? _rgb(78, 82, 102)
              : (isRain || isPreStorm)
                  ? _rgb(122, 130, 146)
                  : _rgb(186, 154, 112),
          sunColor: _rgb(255, 224, 92),
          lightningTint: dawnLightning,
          sunX: sunX,
          sunY: sunY,
          sunIntensity: (isClear || isPartly) ? 0.92 : (isCloudy ? 0.48 : 0.28),
          rayStrength: isClear ? 0.88 : (isPartly ? 0.68 : 0.16),
          horizonStrength: isStorm ? 0.64 : (isPreStorm ? 0.56 : (isRain ? 0.42 : 0.84)),
          cloudCoverage: isClear ? 0.22 : cloudCoverage,
          cloudDensity: isClear ? 0.32 : cloudDensity,
          cloudScale: cloudScale,
          fogAmount: fogAmount,
          silverLining: (isClear || isPartly) ? 0.95 : 0.52,
          stormMood: stormMood,
        );
      }
      if (phase == SolarPhase.dusk) {
        return SkyShaderParams(
          skyTop: isStorm
              ? _rgb(54, 62, 88)
              : (isRain || isPreStorm)
                  ? _rgb(76, 90, 116)
                  : isCloudy
                      ? _rgb(102, 115, 142)
                      : _rgb(75, 103, 161),
          skyMid: isStorm
              ? _rgb(112, 88, 114)
              : (isRain || isPreStorm)
                  ? _rgb(132, 118, 136)
                  : isCloudy
                      ? _rgb(162, 138, 142)
                      : _rgb(226, 142, 92),
          skyLow: isStorm
              ? _rgb(214, 156, 138)
              : (isRain || isPreStorm)
                  ? _rgb(220, 200, 194)
                  : _rgb(249, 219, 183),
          horizonGlow: isStorm ? _rgb(236, 110, 68) : _rgb(251, 156, 88),
          cloudLit: (isRain || isStorm || isPreStorm)
              ? _rgb(216, 174, 164)
              : _rgb(255, 224, 192),
          cloudShadow: isStorm
              ? _rgb(66, 62, 86)
              : (isRain || isPreStorm)
                  ? _rgb(100, 96, 116)
                  : _rgb(128, 96, 118),
          sunColor: _rgb(255, 184, 112),
          lightningTint: duskLightning,
          sunX: sunX,
          sunY: sunY,
          sunIntensity: (isClear || isPartly) ? 0.88 : (isCloudy ? 0.45 : 0.26),
          rayStrength: isClear ? 0.56 : (isPartly ? 0.44 : 0.14),
          horizonStrength: isStorm ? 0.66 : (isPreStorm ? 0.58 : (isRain ? 0.42 : 0.82)),
          cloudCoverage: cloudCoverage,
          cloudDensity: cloudDensity,
          cloudScale: cloudScale,
          fogAmount: fogAmount,
          silverLining: (isClear || isPartly) ? 0.90 : 0.50,
          stormMood: stormMood,
        );
      }
      return SkyShaderParams(
        skyTop: isStorm
            ? _rgb(76, 94, 120)
            : (isRain || isPreStorm)
                ? _rgb(96, 124, 156)
                : isCloudy
                    ? _rgb(116, 144, 174)
                    : isFog
                        ? _rgb(202, 178, 134)
                        : isPartly
                            ? _rgb(84, 146, 212)
                            : _rgb(73, 156, 235),
        skyMid: isStorm
            ? _rgb(114, 132, 156)
            : (isRain || isPreStorm)
                ? _rgb(138, 160, 186)
                : isCloudy
                    ? _rgb(164, 184, 206)
                    : isFog
                        ? _rgb(224, 204, 167)
                        : isPartly
                            ? _rgb(144, 188, 232)
                            : _rgb(132, 196, 248),
        skyLow: isStorm
            ? _rgb(212, 220, 232)
            : (isRain || isPreStorm)
                ? _rgb(221, 230, 239)
                : isFog
                    ? _rgb(247, 241, 228)
                    : _rgb(226, 240, 252),
        horizonGlow: _rgb(255, 246, 214),
        cloudLit: isStorm
            ? _rgb(190, 200, 214)
            : (isRain || isPreStorm)
                ? _rgb(210, 220, 232)
                : _rgb(255, 255, 255),
        cloudShadow: isStorm
            ? _rgb(78, 92, 112)
            : (isRain || isPreStorm)
                ? _rgb(106, 126, 148)
                : isCloudy
                    ? _rgb(142, 164, 190)
                    : _rgb(156, 186, 218),
        sunColor: _rgb(255, 248, 212),
        lightningTint: iceLightning,
        sunX: sunX,
        sunY: sunY,
        sunIntensity: isClear ? 0.86 : (isPartly ? 0.72 : (isCloudy ? 0.48 : 0.14)),
        rayStrength: isClear ? 0.56 : (isPartly ? 0.40 : (isCloudy ? 0.20 : 0.0)),
        horizonStrength: isStorm ? 0.24 : 0.12,
        cloudCoverage: cloudCoverage,
        cloudDensity: cloudDensity,
        cloudScale: cloudScale,
        fogAmount: fogAmount,
        silverLining: isPartly ? 0.72 : 0.32,
        stormMood: stormMood,
      );
    }

    // Modo escuro (4 fases solares)
    if (phase == SolarPhase.dawn) {
      return SkyShaderParams(
        skyTop: isStorm
            ? _rgb(14, 18, 34)
            : (isRain || isPreStorm)
                ? _rgb(22, 30, 46)
                : _rgb(19, 38, 77),
        skyMid: isStorm
            ? _rgb(44, 34, 48)
            : (isRain || isPreStorm)
                ? _rgb(54, 52, 66)
                : isCloudy
                    ? _rgb(66, 74, 88)
                    : _rgb(106, 86, 62),
        skyLow: isStorm
            ? _rgb(148, 86, 46)
            : (isRain || isPreStorm)
                ? _rgb(112, 86, 66)
                : _rgb(198, 140, 62),
        horizonGlow: isStorm ? _rgb(245, 142, 54) : _rgb(250, 204, 62),
        cloudLit: isStorm
            ? _rgb(174, 128, 108)
            : (isRain || isPreStorm)
                ? _rgb(138, 124, 114)
                : _rgb(252, 220, 146),
        cloudShadow: isStorm
            ? _rgb(22, 24, 38)
            : (isRain || isPreStorm)
                ? _rgb(38, 44, 56)
                : _rgb(54, 62, 82),
        sunColor: _rgb(254, 226, 118),
        lightningTint: dawnLightning,
        sunX: sunX,
        sunY: sunY,
        sunIntensity: (isClear || isPartly) ? 0.82 : (isCloudy ? 0.38 : 0.24),
        rayStrength: isClear ? 0.64 : (isPartly ? 0.50 : 0.14),
        horizonStrength: isStorm ? 0.68 : (isPreStorm ? 0.54 : (isRain ? 0.38 : 0.76)),
        cloudCoverage: cloudCoverage,
        cloudDensity: cloudDensity,
        cloudScale: cloudScale,
        fogAmount: fogAmount,
        silverLining: (isClear || isPartly) ? 0.95 : 0.55,
        stormMood: stormMood,
      );
    }

    if (phase == SolarPhase.dusk) {
      return SkyShaderParams(
        skyTop: isStorm
            ? _rgb(11, 14, 32)
            : (isRain || isPreStorm)
                ? _rgb(18, 22, 38)
                : _rgb(14, 21, 46),
        skyMid: isStorm
            ? _rgb(56, 28, 48)
            : (isRain || isPreStorm)
                ? _rgb(48, 36, 56)
                : isCloudy
                    ? _rgb(64, 48, 62)
                    : _rgb(108, 50, 46),
        skyLow: isStorm
            ? _rgb(162, 62, 42)
            : (isRain || isPreStorm)
                ? _rgb(110, 58, 52)
                : _rgb(196, 94, 44),
        horizonGlow: isStorm ? _rgb(245, 92, 48) : _rgb(249, 126, 48),
        cloudLit: isStorm
            ? _rgb(182, 108, 92)
            : (isRain || isPreStorm)
                ? _rgb(142, 98, 92)
                : _rgb(248, 166, 114),
        cloudShadow: isStorm
            ? _rgb(18, 18, 34)
            : (isRain || isPreStorm)
                ? _rgb(34, 32, 48)
                : _rgb(46, 36, 58),
        sunColor: _rgb(251, 152, 74),
        lightningTint: duskLightning,
        sunX: sunX,
        sunY: sunY,
        sunIntensity: (isClear || isPartly) ? 0.78 : (isCloudy ? 0.34 : 0.24),
        rayStrength: isClear ? 0.48 : (isPartly ? 0.36 : 0.12),
        horizonStrength: isStorm ? 0.70 : (isPreStorm ? 0.56 : (isRain ? 0.38 : 0.78)),
        cloudCoverage: cloudCoverage,
        cloudDensity: cloudDensity,
        cloudScale: cloudScale,
        fogAmount: fogAmount,
        silverLining: (isClear || isPartly) ? 0.92 : 0.54,
        stormMood: stormMood,
      );
    }

    if (phase == SolarPhase.night) {
      return SkyShaderParams(
        skyTop: isStorm
            ? _rgb(6, 10, 20)
            : isPreStorm
                ? _rgb(8, 13, 28)
                : isRain
                    ? _rgb(11, 19, 30)
                    : isFog
                        ? _rgb(36, 32, 25)
                        : _rgb(6, 11, 24),
        skyMid: isStorm
            ? _rgb(16, 22, 42)
            : isPreStorm
                ? _rgb(20, 28, 54)
                : isRain
                    ? _rgb(20, 34, 52)
                    : isFog
                        ? _rgb(52, 46, 37)
                        : _rgb(14, 26, 54),
        skyLow: isStorm
            ? _rgb(34, 42, 72)
            : isPreStorm
                ? _rgb(38, 48, 86)
                : isRain
                    ? _rgb(36, 55, 77)
                    : isFog
                        ? _rgb(58, 50, 40)
                        : _rgb(29, 51, 97),
        horizonGlow: isPreStorm ? _rgb(108, 128, 204) : _rgb(120, 164, 226),
        cloudLit: isStorm
            ? _rgb(58, 72, 98)
            : isPreStorm
                ? _rgb(68, 84, 122)
                : isRain
                    ? _rgb(72, 92, 118)
                    : _rgb(104, 134, 178),
        cloudShadow: isStorm
            ? _rgb(14, 18, 34)
            : isPreStorm
                ? _rgb(16, 24, 44)
                : isRain
                    ? _rgb(18, 28, 42)
                    : _rgb(20, 34, 62),
        sunColor: _rgb(186, 214, 252),
        lightningTint: isPreStorm ? _rgb(184, 200, 252) : iceLightning,
        sunX: sunX,
        sunY: sunY,
        sunIntensity: (isClear || isPartly) ? 0.26 : 0.08,
        rayStrength: 0.0,
        horizonStrength: isPreStorm ? 0.22 : 0.08,
        cloudCoverage: cloudCoverage,
        cloudDensity: (isRain || isStorm || isPreStorm) ? 0.88 : cloudDensity * 0.62,
        cloudScale: cloudScale,
        fogAmount: isFog ? 0.52 : 0.0,
        silverLining: isPartly ? 0.42 : 0.16,
        stormMood: stormMood,
      );
    }

    return SkyShaderParams(
      skyTop: isStorm
          ? _rgb(20, 28, 43)
          : (isRain || isPreStorm)
              ? _rgb(32, 46, 68)
              : isCloudy
                  ? _rgb(44, 75, 122)
                  : isFog
                      ? _rgb(165, 144, 106)
                      : isPartly
                          ? _rgb(37, 79, 148)
                          : _rgb(20, 92, 184),
      skyMid: isStorm
          ? _rgb(33, 46, 68)
          : (isRain || isPreStorm)
              ? _rgb(48, 68, 94)
              : isCloudy
                  ? _rgb(72, 106, 152)
                  : isFog
                      ? _rgb(142, 120, 84)
                      : isPartly
                          ? _rgb(66, 114, 184)
                          : _rgb(46, 130, 222),
      skyLow: isStorm
          ? _rgb(52, 69, 94)
          : (isRain || isPreStorm)
              ? _rgb(72, 94, 122)
              : isCloudy
                  ? _rgb(111, 142, 181)
                  : isFog
                      ? _rgb(109, 90, 61)
                      : isPartly
                          ? _rgb(104, 147, 206)
                          : _rgb(110, 180, 245),
      horizonGlow: _rgb(255, 244, 208),
      cloudLit: isStorm
          ? _rgb(112, 128, 150)
          : (isRain || isPreStorm)
              ? _rgb(132, 150, 174)
              : _rgb(240, 247, 255),
      cloudShadow: isStorm
          ? _rgb(32, 42, 58)
          : (isRain || isPreStorm)
              ? _rgb(48, 64, 86)
              : _rgb(88, 116, 156),
      sunColor: _rgb(255, 246, 210),
      lightningTint: iceLightning,
      sunX: sunX,
      sunY: sunY,
      sunIntensity: isClear ? 0.82 : (isPartly ? 0.68 : (isCloudy ? 0.44 : 0.12)),
      rayStrength: isClear ? 0.48 : (isPartly ? 0.34 : (isCloudy ? 0.18 : 0.0)),
      horizonStrength: isStorm ? 0.18 : 0.10,
      cloudCoverage: cloudCoverage,
      cloudDensity: cloudDensity,
      cloudScale: cloudScale,
      fogAmount: fogAmount,
      silverLining: isPartly ? 0.68 : 0.28,
      stormMood: stormMood,
    );
  }
}
