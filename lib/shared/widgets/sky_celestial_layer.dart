import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/solar_cycle.dart';
import '../../core/theme/weather_atmosphere.dart';
import 'rain_and_lightning_layer.dart';

/// Camada celestial e atmosferica de composicao cinematografica (OS-2.5 + OS-2.10):
/// - **Sol nitido sem halo escuro** (gradientes com alpha 0.0 da propria cor solar,
///   corona pulsante, raios suaves rotativos e luz crepuscular no amanhecer/entardecer);
/// - **Sol/Lua velados atras das nuvens** com *silver/golden rim lighting* vetorial;
/// - **Nuvens organicas em silhuetas unificadas (`Path` + `MaskFilter.blur`)** sem
///   efeito de "bolhas circulares", com sombreamento direcional orientado ao astro
///   e brilho eletrico interno localizado nas nuvens proximas a descargas;
/// - **Faixas de neblina/bruma dinamicas** em `SkyWeatherCondition.fog`;
/// - **Crossfade suave** entre condicoes e cadencia independente por camada (OS-2.1).
class SkyCelestialLayer extends StatefulWidget {
  const SkyCelestialLayer({
    super.key,
    required this.atmosphere,
    required this.sunX,
    required this.sunY,
    required this.isLightTheme,
    required this.animate,
    required this.lightningBridge,
    required this.lightningTint,
    required this.cloudLitColor,
    required this.cloudShadowColor,
    required this.sunColor,
    this.targetFps = 30,
    this.parallaxOffset = Offset.zero,
    this.parallaxListenable,
  });

  final WeatherAtmosphereState atmosphere;
  final double sunX;
  final double sunY;
  final bool isLightTheme;
  final bool animate;
  final ValueNotifier<LightningPulse> lightningBridge;
  final Color lightningTint;
  final Color cloudLitColor;
  final Color cloudShadowColor;
  final Color sunColor;
  final int targetFps;

  /// Deslocamento normalizado (-1..1 em X/Y) fornecido pelo parallax opcional (OS-2.7).
  final Offset parallaxOffset;
  final ValueListenable<Offset>? parallaxListenable;

  @override
  State<SkyCelestialLayer> createState() => _SkyCelestialLayerState();
}

class _CloudBankSpec {
  const _CloudBankSpec({
    required this.baseX,
    required this.yFrac,
    required this.widthFrac,
    required this.heightFrac,
    required this.speedFactor,
    required this.isBackLayer,
    required this.seed,
    required this.profile,
  });

  final double baseX;
  final double yFrac;
  final double widthFrac;
  final double heightFrac;
  final double speedFactor;
  final bool isBackLayer;
  final int seed;
  final int profile; // 0 = cumulus, 1 = stratus largo, 2 = cumulonimbus denso
}

const List<_CloudBankSpec> _partlyClouds = [
  _CloudBankSpec(baseX: 0.14, yFrac: 0.12, widthFrac: 0.50, heightFrac: 0.11, speedFactor: 0.56, isBackLayer: true, seed: 1, profile: 0),
  _CloudBankSpec(baseX: 0.72, yFrac: 0.19, widthFrac: 0.56, heightFrac: 0.12, speedFactor: 0.84, isBackLayer: false, seed: 2, profile: 0),
  _CloudBankSpec(baseX: 0.36, yFrac: 0.25, widthFrac: 0.44, heightFrac: 0.095, speedFactor: 1.05, isBackLayer: false, seed: 3, profile: 0),
];

const List<_CloudBankSpec> _cloudyDeck = [
  _CloudBankSpec(baseX: 0.06, yFrac: 0.08, widthFrac: 0.72, heightFrac: 0.14, speedFactor: 0.50, isBackLayer: true, seed: 4, profile: 1),
  _CloudBankSpec(baseX: 0.64, yFrac: 0.11, widthFrac: 0.76, heightFrac: 0.14, speedFactor: 0.60, isBackLayer: true, seed: 5, profile: 1),
  _CloudBankSpec(baseX: 0.22, yFrac: 0.18, widthFrac: 0.78, heightFrac: 0.15, speedFactor: 0.86, isBackLayer: false, seed: 6, profile: 0),
  _CloudBankSpec(baseX: 0.82, yFrac: 0.21, widthFrac: 0.68, heightFrac: 0.13, speedFactor: 0.98, isBackLayer: false, seed: 7, profile: 1),
  _CloudBankSpec(baseX: 0.50, yFrac: 0.26, widthFrac: 0.62, heightFrac: 0.12, speedFactor: 1.12, isBackLayer: false, seed: 8, profile: 0),
];

const List<_CloudBankSpec> _stormDeck = [
  _CloudBankSpec(baseX: 0.00, yFrac: 0.06, widthFrac: 0.84, heightFrac: 0.17, speedFactor: 0.55, isBackLayer: true, seed: 9, profile: 2),
  _CloudBankSpec(baseX: 0.56, yFrac: 0.08, widthFrac: 0.86, heightFrac: 0.18, speedFactor: 0.66, isBackLayer: true, seed: 10, profile: 2),
  _CloudBankSpec(baseX: 0.18, yFrac: 0.15, widthFrac: 0.82, heightFrac: 0.17, speedFactor: 0.94, isBackLayer: false, seed: 11, profile: 2),
  _CloudBankSpec(baseX: 0.74, yFrac: 0.18, widthFrac: 0.78, heightFrac: 0.16, speedFactor: 1.08, isBackLayer: false, seed: 12, profile: 2),
  _CloudBankSpec(baseX: 0.44, yFrac: 0.23, widthFrac: 0.72, heightFrac: 0.145, speedFactor: 1.22, isBackLayer: false, seed: 13, profile: 1),
];

class _MistRibbonSpec {
  const _MistRibbonSpec({
    required this.baseX,
    required this.yFrac,
    required this.widthFrac,
    required this.heightFrac,
    required this.speedFactor,
    required this.alpha,
  });

  final double baseX;
  final double yFrac;
  final double widthFrac;
  final double heightFrac;
  final double speedFactor;
  final double alpha;
}

const List<_MistRibbonSpec> _mistRibbons = [
  _MistRibbonSpec(baseX: 0.05, yFrac: 0.16, widthFrac: 1.15, heightFrac: 0.18, speedFactor: 0.42, alpha: 0.34),
  _MistRibbonSpec(baseX: 0.58, yFrac: 0.30, widthFrac: 1.25, heightFrac: 0.22, speedFactor: 0.64, alpha: 0.42),
  _MistRibbonSpec(baseX: 0.18, yFrac: 0.48, widthFrac: 1.30, heightFrac: 0.24, speedFactor: 0.86, alpha: 0.38),
  _MistRibbonSpec(baseX: 0.72, yFrac: 0.65, widthFrac: 1.20, heightFrac: 0.22, speedFactor: 1.05, alpha: 0.34),
  _MistRibbonSpec(baseX: 0.34, yFrac: 0.82, widthFrac: 1.35, heightFrac: 0.25, speedFactor: 1.18, alpha: 0.28),
];

class _SkyCelestialLayerState extends State<SkyCelestialLayer>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _CelestialTickSignal _signal;
  Ticker? _ticker;
  Duration _lastElapsed = Duration.zero;
  Duration _lastPaint = Duration.zero;
  double _timeSec = 0.0;
  bool _appActive = true;
  DateTime? _pausedAtUtc;

  // Fatores de mistura interpolados suavemente ao trocar de clima (OS-2.2)
  double _fogMix = 0.0;
  double _cloudMix = 0.0;
  double _sunMix = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _signal = _CelestialTickSignal();
    widget.lightningBridge.addListener(_signal.bump);
    widget.parallaxListenable?.addListener(_signal.bump);
    _fogMix = _targetFogMix(widget.atmosphere);
    _cloudMix = _targetCloudMix(widget.atmosphere);
    _sunMix = _targetSunMix(widget.atmosphere);
    _syncTicker();
  }

  double _targetFogMix(WeatherAtmosphereState atmo) => atmo.hasMist ? 1.0 : 0.0;

  double _targetCloudMix(WeatherAtmosphereState atmo) =>
      atmo.hasClouds ? 1.0 : 0.0;

  double _targetSunMix(WeatherAtmosphereState atmo) {
    if (atmo.solarPhase == SolarPhase.night) return 0.0;
    return switch (atmo.condition) {
      SkyWeatherCondition.clear => 1.0,
      SkyWeatherCondition.partlyCloudy => 0.92,
      SkyWeatherCondition.cloudy => 0.66,
      SkyWeatherCondition.fog => 0.42,
      SkyWeatherCondition.preStorm ||
      SkyWeatherCondition.rain =>
        (atmo.solarPhase == SolarPhase.dawn ||
                atmo.solarPhase == SolarPhase.dusk)
            ? 0.28
            : 0.0,
      SkyWeatherCondition.thunderstorm => 0.0,
    };
  }

  @override
  void didUpdateWidget(covariant SkyCelestialLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lightningBridge != widget.lightningBridge) {
      oldWidget.lightningBridge.removeListener(_signal.bump);
      widget.lightningBridge.addListener(_signal.bump);
    }
    if (oldWidget.parallaxListenable != widget.parallaxListenable) {
      oldWidget.parallaxListenable?.removeListener(_signal.bump);
      widget.parallaxListenable?.addListener(_signal.bump);
    }
    if (!widget.animate) {
      _fogMix = _targetFogMix(widget.atmosphere);
      _cloudMix = _targetCloudMix(widget.atmosphere);
      _sunMix = _targetSunMix(widget.atmosphere);
    }
    if (oldWidget.animate != widget.animate ||
        oldWidget.targetFps != widget.targetFps) {
      _syncTicker();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final nowActive = state == AppLifecycleState.resumed;
    if (nowActive == _appActive) return;
    _appActive = nowActive;
    if (_appActive) {
      final gapSec = AtmosphereContinuityClock.computeResumeGapSeconds(
        pausedAtUtc: _pausedAtUtc,
        resumedAtUtc: DateTime.now().toUtc(),
      );
      _pausedAtUtc = null;
      if (gapSec > 0) {
        _timeSec = (_timeSec + gapSec) % 3600.0;
        _signal.bump();
      }
      _lastElapsed = Duration.zero;
      _lastPaint = Duration.zero;
    } else {
      _pausedAtUtc = DateTime.now().toUtc();
    }
    _syncTicker();
  }

  void _syncTicker() {
    final shouldTick = widget.animate && _appActive && widget.targetFps > 0;
    if (shouldTick) {
      _ticker ??= createTicker(_onTick);
      if (!_ticker!.isActive) {
        _lastElapsed = Duration.zero;
        _lastPaint = Duration.zero;
        _ticker!.start();
      }
    } else {
      _ticker?.stop();
    }
  }

  void _onTick(Duration elapsed) {
    if (!_appActive) return;
    final lightningActive = widget.lightningBridge.value.alpha > 0.015;
    final minFrameMs =
        widget.targetFps > 0 ? 1000.0 / widget.targetFps : 33.0;
    final sincePaintMs = (elapsed - _lastPaint).inMicroseconds / 1000.0;
    if (!lightningActive &&
        _lastPaint != Duration.zero &&
        sincePaintMs < minFrameMs * 0.92) {
      return;
    }
    final dt = _lastElapsed == Duration.zero
        ? 0.033
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.008, 0.08);
    _lastElapsed = elapsed;
    _lastPaint = elapsed;
    _timeSec = (_timeSec + dt) % 3600.0;

    final step = (dt * 2.2).clamp(0.0, 1.0);
    _fogMix += (_targetFogMix(widget.atmosphere) - _fogMix) * step;
    _cloudMix += (_targetCloudMix(widget.atmosphere) - _cloudMix) * step;
    _sunMix += (_targetSunMix(widget.atmosphere) - _sunMix) * step;

    _signal.bump();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.lightningBridge.removeListener(_signal.bump);
    widget.parallaxListenable?.removeListener(_signal.bump);
    _ticker?.dispose();
    _signal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _SkyCelestialPainter(
          repaint: _signal,
          timeGetter: () => _timeSec,
          fogMixGetter: () => _fogMix,
          cloudMixGetter: () => _cloudMix,
          sunMixGetter: () => _sunMix,
          atmosphere: widget.atmosphere,
          sunX: widget.sunX,
          sunY: widget.sunY,
          isLightTheme: widget.isLightTheme,
          lightningGetter: () => widget.lightningBridge.value,
          lightningTint: widget.lightningTint,
          cloudLitColor: widget.cloudLitColor,
          cloudShadowColor: widget.cloudShadowColor,
          sunColor: widget.sunColor,
          parallaxGetter: () =>
              widget.parallaxListenable?.value ?? widget.parallaxOffset,
        ),
      ),
    );
  }
}

class _CelestialTickSignal extends ChangeNotifier {
  void bump() => notifyListeners();
}

class _SkyCelestialPainter extends CustomPainter {
  _SkyCelestialPainter({
    required super.repaint,
    required this.timeGetter,
    required this.fogMixGetter,
    required this.cloudMixGetter,
    required this.sunMixGetter,
    required this.atmosphere,
    required this.sunX,
    required this.sunY,
    required this.isLightTheme,
    required this.lightningGetter,
    required this.lightningTint,
    required this.cloudLitColor,
    required this.cloudShadowColor,
    required this.sunColor,
    required this.parallaxGetter,
  });

  final double Function() timeGetter;
  final double Function() fogMixGetter;
  final double Function() cloudMixGetter;
  final double Function() sunMixGetter;
  final WeatherAtmosphereState atmosphere;
  final double sunX;
  final double sunY;
  final bool isLightTheme;
  final LightningPulse Function() lightningGetter;
  final Color lightningTint;
  final Color cloudLitColor;
  final Color cloudShadowColor;
  final Color sunColor;
  final Offset Function() parallaxGetter;

  // Paints reutilizaveis reduzem alocacao por frame (OS-2.1)
  final Paint _reusableFillPaint = Paint()..style = PaintingStyle.fill;
  final Path _reusableRayPath = Path();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final t = timeGetter();
    final fogMix = fogMixGetter();
    final cloudMix = cloudMixGetter();
    final sunMix = sunMixGetter();
    final cond = atmosphere.condition;
    final phase = atmosphere.solarPhase;
    final isNight = phase == SolarPhase.night;
    final isStormy = cond == SkyWeatherCondition.thunderstorm ||
        cond == SkyWeatherCondition.preStorm ||
        cond == SkyWeatherCondition.rain;
    final isClear = cond == SkyWeatherCondition.clear;
    final isPartly = cond == SkyWeatherCondition.partlyCloudy;
    final parallaxOffset = parallaxGetter();

    // Posicao do astro (Sol de dia/amanhecer/entardecer, Lua a noite) com parallax suave
    final astroParallaxX = parallaxOffset.dx * 7.0;
    final astroParallaxY = parallaxOffset.dy * 4.5;
    final sunScreenX = (sunX.clamp(0.18, 0.78)) * size.width + astroParallaxX;
    final sunScreenY = ((1.0 - sunY).clamp(0.09, 0.21)) * size.height + astroParallaxY;
    final sunCenter = Offset(sunScreenX, sunScreenY);
    final lightOrigin = isNight
        ? Offset(size.width * 0.80 + astroParallaxX, size.height * 0.14 + astroParallaxY)
        : sunCenter;
    final baseRadius = math.min(size.width, size.height).clamp(280.0, 560.0);

    // 1. Sol nitido (sem halo cinza!) ou velado atras de nuvens/neblina
    if (!isNight && sunMix > 0.02) {
      final discRadius = baseRadius * (isClear ? 0.078 : 0.072);
      _paintSun(
        canvas,
        sunCenter,
        discRadius,
        sunMix,
        t,
        crispDisc: isClear || isPartly,
        phase: phase,
      );
    }

    // 2. Nuvens organicas unificadas (back -> front) com iluminacao vetorial (OS-2.5/2.10)
    final specs = switch (cond) {
      SkyWeatherCondition.partlyCloudy => _partlyClouds,
      SkyWeatherCondition.cloudy => _cloudyDeck,
      SkyWeatherCondition.preStorm ||
      SkyWeatherCondition.rain ||
      SkyWeatherCondition.thunderstorm =>
        _stormDeck,
      _ => const <_CloudBankSpec>[],
    };

    if (specs.isNotEmpty && cloudMix > 0.02) {
      final pulse = lightningGetter();
      final windNorm = (0.015 + (atmosphere.windSpeedKmh / 42.0) * 0.040)
          .clamp(0.014, 0.064);

      for (final isBackPass in const [true, false]) {
        final layerParallax = isBackPass ? 9.0 : 14.0;
        final pxShift = parallaxOffset.dx * layerParallax;
        final pyShift = parallaxOffset.dy * (layerParallax * 0.55);

        for (final spec in specs) {
          if (spec.isBackLayer != isBackPass) continue;
          final rawX = (spec.baseX + t * windNorm * spec.speedFactor) % 1.66;
          final cx = (rawX - 0.33) * size.width + pxShift;
          final cy = spec.yFrac * size.height + pyShift;
          final cw = spec.widthFrac * size.width;
          final ch = spec.heightFrac * size.height;

          final cloudCenter = Offset(cx, cy);
          final toLight = lightOrigin - cloudCenter;
          final distToLight = toLight.distance;
          final dirToLight = distToLight > 1.0
              ? Offset(toLight.dx / distToLight, toLight.dy / distToLight)
              : const Offset(0.0, -1.0);
          final rimBoost = (!isNight && sunMix > 0.05)
              ? (1.0 - (distToLight / (size.width * 0.62))).clamp(0.0, 1.0) *
                  sunMix
              : (isNight
                  ? (1.0 - (distToLight / (size.width * 0.55)))
                          .clamp(0.0, 1.0) *
                      0.45
                  : 0.0);

          final boltDx = (cx / size.width) - pulse.x;
          final boltProximity = (1.0 - (boltDx.abs() / 0.42)).clamp(0.0, 1.0);
          final lightningGlow = pulse.alpha * boltProximity;

          _paintOrganicCloudBank(
            canvas: canvas,
            center: cloudCenter,
            width: cw,
            height: ch,
            spec: spec,
            dirToLight: dirToLight,
            isStormy: isStormy,
            isNight: isNight,
            phase: phase,
            rimBoost: isStormy ? rimBoost * 0.28 : rimBoost,
            lightningGlow: lightningGlow,
            mixAlpha: cloudMix,
          );
        }
      }
    }

    // 3. Faixas dinamicas de neblina / bruma rural (OS-2.5)
    if (fogMix > 0.02) {
      _paintDriftingMist(
        canvas: canvas,
        size: size,
        t: t,
        fogMix: fogMix,
        phase: phase,
        windSpeedKmh: atmosphere.windSpeedKmh,
        parallaxOffset: parallaxOffset,
      );
    }
  }

  void _paintSun(
    Canvas canvas,
    Offset center,
    double discR,
    double visibility,
    double t, {
    required bool crispDisc,
    required SolarPhase phase,
  }) {
    final pulse = 0.95 + 0.05 * math.sin(t * 0.9);
    final warmTint = switch (phase) {
      SolarPhase.dawn => const Color(0xFFFDE68A),
      SolarPhase.dusk => const Color(0xFFFB923C),
      _ => const Color(0xFFFEF08A),
    };
    final coreEdgeTint = switch (phase) {
      SolarPhase.dawn => const Color(0xFFF59E0B),
      SolarPhase.dusk => const Color(0xFFEA580C),
      _ => const Color(0xFFFBBF24),
    };

    // Halo atmosferico amplo (alpha 0.0 na MESMA cor -> zero anel cinza!)
    final outerHaloR = discR * (crispDisc ? 4.6 : 4.2) * pulse;
    _reusableFillPaint
      ..maskFilter = null
      ..shader = RadialGradient(
        colors: [
          sunColor.withValues(alpha: 0.42 * visibility),
          warmTint.withValues(alpha: 0.20 * visibility),
          warmTint.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: outerHaloR));
    canvas.drawCircle(center, outerHaloR, _reusableFillPaint);

    // 10 raios solares suaves rotacionando lentamente
    const rayCount = 10;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(t * 0.07);
    for (var i = 0; i < rayCount; i++) {
      final isLong = i.isEven;
      final rayLen = discR * (isLong ? 3.3 : 2.4) * pulse;
      final halfAngle = isLong ? 0.13 : 0.095;
      final baseAngle = (i / rayCount) * 2 * math.pi;

      _reusableRayPath
        ..reset()
        ..moveTo(
          math.cos(baseAngle - halfAngle) * (discR * 0.72),
          math.sin(baseAngle - halfAngle) * (discR * 0.72),
        )
        ..lineTo(
          math.cos(baseAngle) * rayLen,
          math.sin(baseAngle) * rayLen,
        )
        ..lineTo(
          math.cos(baseAngle + halfAngle) * (discR * 0.72),
          math.sin(baseAngle + halfAngle) * (discR * 0.72),
        )
        ..close();

      _reusableFillPaint.shader = RadialGradient(
        colors: [
          warmTint.withValues(alpha: (isLong ? 0.34 : 0.22) * visibility),
          warmTint.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: rayLen));
      canvas.drawPath(_reusableRayPath, _reusableFillPaint);
    }
    canvas.restore();

    // Corona intermediaria luminosa (fade para alpha 0.0 da cor solar!)
    final coronaR = discR * 1.65 * pulse;
    _reusableFillPaint.shader = RadialGradient(
      colors: [
        const Color(0xFFFFFBEB).withValues(alpha: 0.88 * visibility),
        warmTint.withValues(alpha: 0.52 * visibility),
        warmTint.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.52, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: coronaR));
    canvas.drawCircle(center, coronaR, _reusableFillPaint);

    // Disco solar suave com blur discreto na borda
    final discAlpha = crispDisc ? 0.96 * visibility : 0.76 * visibility;
    _reusableFillPaint
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, discR * 0.10)
      ..shader = RadialGradient(
        center: const Alignment(-0.20, -0.22),
        colors: [
          const Color(0xFFFFFFFF).withValues(alpha: discAlpha),
          warmTint.withValues(alpha: discAlpha),
          coreEdgeTint.withValues(alpha: discAlpha * 0.92),
        ],
        stops: const [0.0, 0.62, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: discR));
    canvas.drawCircle(center, discR, _reusableFillPaint);
    _reusableFillPaint.maskFilter = null;
  }

  /// Constroi uma silhueta unificada de nuvem (zero circulos separados tipo bolha)
  /// com variacao deterministica por `seed` e `profile` (cumulus / stratus / storm).
  Path _buildCloudSilhouette(
    Offset center,
    double width,
    double height,
    _CloudBankSpec spec,
  ) {
    final path = Path();
    final s = spec.seed;
    final wobbleA = ((s * 37) % 11 - 5) * 0.012;
    final wobbleB = ((s * 53) % 9 - 4) * 0.015;

    if (spec.profile == 1) {
      // Stratus largo e fluido
      path.addOval(
        Rect.fromCenter(
          center: center + Offset(0, height * 0.12),
          width: width * 0.96,
          height: height * 0.62,
        ),
      );
      path.addOval(
        Rect.fromCenter(
          center: center + Offset(-width * (0.24 + wobbleA), -height * 0.05),
          width: width * 0.54,
          height: height * 0.58,
        ),
      );
      path.addOval(
        Rect.fromCenter(
          center: center + Offset(width * (0.18 + wobbleB), -height * 0.08),
          width: width * 0.58,
          height: height * 0.62,
        ),
      );
      path.addOval(
        Rect.fromCenter(
          center: center + Offset(width * wobbleA, -height * 0.18),
          width: width * 0.44,
          height: height * 0.56,
        ),
      );
    } else if (spec.profile == 2) {
      // Cumulonimbus carregado com base pesada e topo volumoso
      path.addOval(
        Rect.fromCenter(
          center: center + Offset(0, height * 0.18),
          width: width * 1.02,
          height: height * 0.66,
        ),
      );
      path.addOval(
        Rect.fromCenter(
          center: center + Offset(-width * (0.28 + wobbleA), -height * 0.04),
          width: width * 0.52,
          height: height * 0.72,
        ),
      );
      path.addOval(
        Rect.fromCenter(
          center: center + Offset(width * (0.04 + wobbleB), -height * 0.22),
          width: width * 0.56,
          height: height * 0.84,
        ),
      );
      path.addOval(
        Rect.fromCenter(
          center: center + Offset(width * (0.30 - wobbleA), -height * 0.02),
          width: width * 0.48,
          height: height * 0.68,
        ),
      );
    } else {
      // Cumulus classico organico
      path.addOval(
        Rect.fromCenter(
          center: center + Offset(0, height * 0.14),
          width: width * 0.90,
          height: height * 0.54,
        ),
      );
      path.addOval(
        Rect.fromCenter(
          center: center + Offset(-width * (0.24 + wobbleA), -height * 0.02),
          width: width * 0.46,
          height: height * 0.62,
        ),
      );
      path.addOval(
        Rect.fromCenter(
          center: center + Offset(width * (0.02 + wobbleB), -height * 0.20),
          width: width * 0.50,
          height: height * 0.76,
        ),
      );
      path.addOval(
        Rect.fromCenter(
          center: center + Offset(width * (0.26 - wobbleA), 0.0),
          width: width * 0.44,
          height: height * 0.58,
        ),
      );
    }
    return path;
  }

  void _paintOrganicCloudBank({
    required Canvas canvas,
    required Offset center,
    required double width,
    required double height,
    required _CloudBankSpec spec,
    required Offset dirToLight,
    required bool isStormy,
    required bool isNight,
    required SolarPhase phase,
    required double rimBoost,
    required double lightningGlow,
    required double mixAlpha,
  }) {
    final baseAlpha = (spec.isBackLayer
            ? (isStormy ? 0.42 : (isLightTheme ? 0.34 : 0.28))
            : (isStormy ? 0.58 : (isLightTheme ? 0.48 : 0.40))) *
        mixAlpha;

    final rimWarmth = switch (phase) {
      SolarPhase.dawn => const Color(0xFFFFF3C4),
      SolarPhase.dusk => const Color(0xFFFDBA74),
      SolarPhase.night => const Color(0xFFDBEAFE),
      SolarPhase.day => const Color(0xFFFFFFFF),
    };
    final topColor = Color.lerp(
      cloudLitColor,
      rimWarmth,
      (rimBoost * 0.58).clamp(0.0, 0.75),
    )!;
    final bottomColor = isStormy
        ? Color.lerp(cloudShadowColor, const Color(0xFF0B1220), 0.34)!
        : cloudShadowColor;

    final bounds = Rect.fromCenter(
      center: center,
      width: width * 1.08,
      height: height * 1.18,
    );
    final cloudPath = _buildCloudSilhouette(center, width, height, spec);
    final blurSigma = (height * (spec.isBackLayer ? 0.24 : 0.16)).clamp(8.0, 34.0);

    // 1. Corpo volumetrico unificado com gradiente direcional voltado ao astro (OS-2.10)
    final gradBegin = Alignment(
      (dirToLight.dx * 0.75).clamp(-0.9, 0.9),
      (dirToLight.dy * 0.85 - 0.35).clamp(-1.0, 0.5),
    );
    final gradEnd = Alignment(
      (-dirToLight.dx * 0.45).clamp(-0.8, 0.8),
      0.95,
    );

    _reusableFillPaint
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma)
      ..shader = LinearGradient(
        begin: gradBegin,
        end: gradEnd,
        colors: [
          topColor.withValues(alpha: baseAlpha),
          Color.lerp(topColor, bottomColor, 0.52)!.withValues(alpha: baseAlpha * 0.92),
          bottomColor.withValues(alpha: baseAlpha * (isStormy ? 0.96 : 0.72)),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(bounds);
    canvas.drawPath(cloudPath, _reusableFillPaint);

    // 2. Borda iluminada (silver/golden lining) no lado voltado ao Sol/Lua
    if (rimBoost > 0.10) {
      final rimOffset = Offset(
        dirToLight.dx * width * 0.10,
        (dirToLight.dy * height * 0.12) - height * 0.10,
      );
      final rimRect = Rect.fromCenter(
        center: center + rimOffset,
        width: width * 0.68,
        height: height * 0.52,
      );
      _reusableFillPaint
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma * 0.85)
        ..shader = RadialGradient(
          colors: [
            rimWarmth.withValues(alpha: rimBoost * (isNight ? 0.28 : 0.40) * mixAlpha),
            rimWarmth.withValues(alpha: 0.0),
          ],
        ).createShader(rimRect);
      canvas.drawOval(rimRect, _reusableFillPaint);
    }

    // 3. Brilho eletrico interno localizado quando um relampago ocorre proximo
    if (lightningGlow > 0.015) {
      final flashA = (lightningGlow * 0.78).clamp(0.0, 0.56) * mixAlpha;
      final flashRect = Rect.fromCenter(
        center: center + Offset(0, height * 0.12),
        width: width * 0.82,
        height: height * 0.86,
      );
      _reusableFillPaint
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma)
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: flashA * 0.75),
            lightningTint.withValues(alpha: flashA * 0.58),
            lightningTint.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.42, 1.0],
        ).createShader(flashRect);
      canvas.drawOval(flashRect, _reusableFillPaint);
    }

    _reusableFillPaint.maskFilter = null;
  }

  void _paintDriftingMist({
    required Canvas canvas,
    required Size size,
    required double t,
    required double fogMix,
    required SolarPhase phase,
    required double windSpeedKmh,
    required Offset parallaxOffset,
  }) {
    final mistTint = switch (phase) {
      SolarPhase.dawn => isLightTheme
          ? const Color(0xFFFFF8E7)
          : const Color(0xFFD6CBB5),
      SolarPhase.dusk => isLightTheme
          ? const Color(0xFFFFEFE2)
          : const Color(0xFFCBB6AE),
      SolarPhase.night => const Color(0xFF94A3B8),
      SolarPhase.day => isLightTheme
          ? const Color(0xFFF8FAFC)
          : const Color(0xFFCBD5E1),
    };
    final speed = (0.010 + (windSpeedKmh / 50.0) * 0.022).clamp(0.010, 0.032);

    for (final ribbon in _mistRibbons) {
      final drift = (ribbon.baseX + t * speed * ribbon.speedFactor) % 1.80;
      final cx = (drift - 0.40) * size.width + parallaxOffset.dx * (ribbon.speedFactor * 10.0);
      final cy = ribbon.yFrac * size.height + parallaxOffset.dy * (ribbon.speedFactor * 5.0);
      final rw = ribbon.widthFrac * size.width;
      final rh = ribbon.heightFrac * size.height;
      final rect = Rect.fromCenter(center: Offset(cx, cy), width: rw, height: rh);
      final a = ribbon.alpha * fogMix * (isLightTheme ? 1.0 : 0.65);

      _reusableFillPaint
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, (rh * 0.22).clamp(12.0, 36.0))
        ..shader = RadialGradient(
          colors: [
            mistTint.withValues(alpha: a),
            mistTint.withValues(alpha: a * 0.48),
            mistTint.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.54, 1.0],
        ).createShader(rect);
      canvas.drawOval(rect, _reusableFillPaint);
    }
    _reusableFillPaint.maskFilter = null;
  }

  @override
  bool shouldRepaint(covariant _SkyCelestialPainter oldDelegate) =>
      oldDelegate.atmosphere != atmosphere ||
      (oldDelegate.sunX - sunX).abs() > 0.002 ||
      (oldDelegate.sunY - sunY).abs() > 0.002 ||
      oldDelegate.isLightTheme != isLightTheme ||
      oldDelegate.lightningTint != lightningTint ||
      oldDelegate.cloudLitColor != cloudLitColor ||
      oldDelegate.cloudShadowColor != cloudShadowColor ||
      oldDelegate.sunColor != sunColor;
}
