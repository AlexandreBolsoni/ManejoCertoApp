import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/solar_cycle.dart';
import 'weather_bento_widgets.dart';

/// Selo climatico vetorial animado 100% nativo em `CustomPainter` para o Hero
/// da tela `Hoje` (OS-2.9):
/// - Zero dependencias externas;
/// - Sincronizado a condicao real, fase solar e fase sinodica da Lua;
/// - Cadencia leve propria (24 FPS), `RepaintBoundary` isolado, pausa em background,
///   respeita `MediaQuery.disableAnimationsOf`, modo `Estáticas` e política WCAG 2.3.1
///   para flashes de relampago.
class AnimatedWeatherHeroIcon extends StatefulWidget {
  const AnimatedWeatherHeroIcon({
    super.key,
    required this.condition,
    required this.solarPhase,
    this.size = 56,
    this.animate = true,
    this.allowFlashPulse = true,
    this.ignoreOsReducedMotion = false,
    this.moonDateUtc,
  });

  final SkyWeatherCondition condition;
  final SolarPhase solarPhase;
  final double size;
  final bool animate;
  final bool allowFlashPulse;
  final bool ignoreOsReducedMotion;
  final DateTime? moonDateUtc;

  @override
  State<AnimatedWeatherHeroIcon> createState() =>
      _AnimatedWeatherHeroIconState();
}

class _AnimatedWeatherHeroIconState extends State<AnimatedWeatherHeroIcon>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _signal = _HeroIconSignal();
  Ticker? _ticker;
  Duration _lastElapsed = Duration.zero;
  Duration _lastPaint = Duration.zero;
  double _timeSec = 0.0;
  bool _appActive = true;

  bool _osDisableAnimations = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _osDisableAnimations = MediaQuery.disableAnimationsOf(context);
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant AnimatedWeatherHeroIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate ||
        oldWidget.ignoreOsReducedMotion != widget.ignoreOsReducedMotion) {
      _syncTicker();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    _syncTicker();
  }

  bool get _shouldAnimate =>
      widget.animate &&
      _appActive &&
      (widget.ignoreOsReducedMotion || !_osDisableAnimations);

  void _syncTicker() {
    if (_shouldAnimate) {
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
    // 24 FPS e mais que suficiente para micro-animacoes suaves de selo Hero
    const minFrameMs = 1000.0 / 24.0;
    final sincePaintMs = (elapsed - _lastPaint).inMicroseconds / 1000.0;
    if (_lastPaint != Duration.zero && sincePaintMs < minFrameMs * 0.92) {
      return;
    }
    final dt = _lastElapsed == Duration.zero
        ? 0.04
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.01, 0.1);
    _lastElapsed = elapsed;
    _lastPaint = elapsed;
    _timeSec = (_timeSec + dt) % 600.0;
    _signal.bump();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.dispose();
    _signal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phaseFraction = MoonPhaseWidget.computePhase(
      widget.moonDateUtc ?? DateTime.now().toUtc(),
    ).phaseFraction;

    return Semantics(
      excludeSemantics: true,
      child: RepaintBoundary(
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _AnimatedWeatherHeroPainter(
              repaint: _shouldAnimate ? _signal : null,
              timeGetter: () => _shouldAnimate ? _timeSec : 0.0,
              condition: widget.condition,
              solarPhase: widget.solarPhase,
              moonPhaseFraction: phaseFraction,
              allowFlashPulse: widget.allowFlashPulse && _shouldAnimate,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroIconSignal extends ChangeNotifier {
  void bump() => notifyListeners();
}

class _AnimatedWeatherHeroPainter extends CustomPainter {
  _AnimatedWeatherHeroPainter({
    super.repaint,
    required this.timeGetter,
    required this.condition,
    required this.solarPhase,
    required this.moonPhaseFraction,
    required this.allowFlashPulse,
  });

  final double Function() timeGetter;
  final SkyWeatherCondition condition;
  final SolarPhase solarPhase;
  final double moonPhaseFraction;
  final bool allowFlashPulse;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = timeGetter();
    final isNight = solarPhase == SolarPhase.night;

    switch (condition) {
      case SkyWeatherCondition.clear:
        if (isNight) {
          _paintMoon(canvas, Offset(w * 0.50, h * 0.50), w * 0.30, t, withStars: true);
        } else {
          _paintSun(canvas, Offset(w * 0.50, h * 0.50), w * 0.24, t);
        }
      case SkyWeatherCondition.partlyCloudy:
        if (isNight) {
          _paintMoon(canvas, Offset(w * 0.62, h * 0.34), w * 0.20, t, withStars: false);
        } else {
          _paintSun(canvas, Offset(w * 0.62, h * 0.34), w * 0.19, t);
        }
        final floatY = math.sin(t * 1.4) * (h * 0.025);
        _paintCloud(
          canvas,
          Offset(w * 0.46, h * 0.60 + floatY),
          w * 0.68,
          h * 0.36,
          isStormy: false,
          isNight: isNight,
        );
      case SkyWeatherCondition.cloudy:
        final driftA = math.sin(t * 1.1) * (w * 0.03);
        final driftB = math.cos(t * 1.3) * (w * 0.025);
        if (isNight) {
          _paintMoon(canvas, Offset(w * 0.68, h * 0.30), w * 0.16, t, withStars: false);
        } else {
          _paintSun(canvas, Offset(w * 0.66, h * 0.30), w * 0.15, t, alpha: 0.78);
        }
        _paintCloud(
          canvas,
          Offset(w * 0.56 + driftA, h * 0.44),
          w * 0.56,
          h * 0.28,
          isStormy: false,
          isNight: isNight,
          alpha: 0.78,
        );
        _paintCloud(
          canvas,
          Offset(w * 0.44 - driftB, h * 0.62),
          w * 0.72,
          h * 0.38,
          isStormy: false,
          isNight: isNight,
        );
      case SkyWeatherCondition.fog:
        if (isNight) {
          _paintMoon(canvas, Offset(w * 0.52, h * 0.32), w * 0.17, t, withStars: false);
        } else {
          _paintSun(canvas, Offset(w * 0.52, h * 0.32), w * 0.17, t, alpha: 0.72);
        }
        _paintFogBars(canvas, size, t, isNight: isNight);
      case SkyWeatherCondition.rain:
        final bob = math.sin(t * 1.6) * (h * 0.018);
        _paintRainDrops(canvas, size, t);
        _paintCloud(
          canvas,
          Offset(w * 0.50, h * 0.42 + bob),
          w * 0.72,
          h * 0.36,
          isStormy: true,
          isNight: isNight,
        );
      case SkyWeatherCondition.preStorm:
      case SkyWeatherCondition.thunderstorm:
        final bob = math.sin(t * 1.9) * (h * 0.018);
        if (condition == SkyWeatherCondition.thunderstorm) {
          _paintRainDrops(canvas, size, t, dense: true);
        }
        _paintCloud(
          canvas,
          Offset(w * 0.50, h * 0.40 + bob),
          w * 0.76,
          h * 0.38,
          isStormy: true,
          isNight: isNight,
        );
        _paintLightningIcon(canvas, size, t);
    }
  }

  void _paintSun(
    Canvas canvas,
    Offset center,
    double r,
    double t, {
    double alpha = 1.0,
  }) {
    final pulse = 0.94 + 0.06 * math.sin(t * 1.8);
    final warm = switch (solarPhase) {
      SolarPhase.dusk => const Color(0xFFFB923C),
      SolarPhase.dawn => const Color(0xFFF59E0B),
      _ => const Color(0xFFFBBF24),
    };

    // Halo suave (alpha 0.0 na propria cor — zero anel escuro)
    final haloR = r * 2.0 * pulse;
    canvas.drawCircle(
      center,
      haloR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            warm.withValues(alpha: 0.42 * alpha),
            warm.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: haloR)),
    );

    // 8 raios girando suavemente
    final rayPaint = Paint()
      ..color = const Color(0xFFFEF08A).withValues(alpha: 0.92 * alpha)
      ..strokeWidth = (r * 0.16).clamp(1.6, 2.8)
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(t * 0.32);
    for (var i = 0; i < 8; i++) {
      final angle = (i / 8) * math.pi * 2;
      final inner = r * 1.22;
      final outer = r * (i.isEven ? 1.62 : 1.46) * pulse;
      canvas.drawLine(
        Offset(math.cos(angle) * inner, math.sin(angle) * inner),
        Offset(math.cos(angle) * outer, math.sin(angle) * outer),
        rayPaint,
      );
    }
    canvas.restore();

    // Disco central vibrante
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.25),
          colors: [
            const Color(0xFFFFFBEB).withValues(alpha: alpha),
            const Color(0xFFFDE047).withValues(alpha: alpha),
            warm.withValues(alpha: alpha),
          ],
          stops: const [0.0, 0.58, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
  }

  void _paintMoon(
    Canvas canvas,
    Offset center,
    double r,
    double t, {
    required bool withStars,
  }) {
    final haloR = r * 1.85;
    canvas.drawCircle(
      center,
      haloR,
      Paint()
        ..shader = const RadialGradient(
          colors: [
            Color(0x4CBAD6FC),
            Color(0x00BAD6FC),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: haloR)),
    );

    final rect = Rect.fromCircle(center: center, radius: r);
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFF1E293B));
    final litPath = MoonPhaseWidget.buildLitPath(center, r, moonPhaseFraction);
    if (!litPath.getBounds().isEmpty) {
      canvas.drawPath(
        litPath,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.25, -0.25),
            colors: [
              Color(0xFFF8FAFC),
              Color(0xFFDBEAFE),
              Color(0xFF93C5FD),
            ],
          ).createShader(rect),
      );
    }
    canvas.restore();

    if (withStars) {
      final starA = 0.55 + 0.45 * math.sin(t * 2.1);
      final starB = 0.55 + 0.45 * math.cos(t * 1.7);
      final p = Paint()..color = Colors.white.withValues(alpha: starA);
      canvas.drawCircle(center + Offset(-r * 1.35, -r * 0.72), 1.7, p);
      p.color = Colors.white.withValues(alpha: starB);
      canvas.drawCircle(center + Offset(r * 1.28, -r * 0.52), 1.3, p);
      p.color = Colors.white.withValues(alpha: (starA + starB) * 0.45);
      canvas.drawCircle(center + Offset(r * 1.15, r * 0.78), 1.2, p);
    }
  }

  void _paintCloud(
    Canvas canvas,
    Offset center,
    double w,
    double h, {
    required bool isStormy,
    required bool isNight,
    double alpha = 1.0,
  }) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center + Offset(0, h * 0.16),
            width: w * 0.92,
            height: h * 0.56,
          ),
          Radius.circular(h * 0.28),
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: center + Offset(-w * 0.22, -h * 0.04),
          radius: h * 0.34,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: center + Offset(w * 0.04, -h * 0.18),
          radius: h * 0.44,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: center + Offset(w * 0.26, 0.0),
          radius: h * 0.30,
        ),
      );

    final topColor = isStormy
        ? (isNight ? const Color(0xFF94A3B8) : const Color(0xFFCBD5E1))
        : (isNight ? const Color(0xFFE2E8F0) : const Color(0xFFFFFFFF));
    final bottomColor = isStormy
        ? const Color(0xFF475569)
        : (isNight ? const Color(0xFF94A3B8) : const Color(0xFFCBD5E1));

    final bounds = Rect.fromCenter(center: center, width: w, height: h * 1.1);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            topColor.withValues(alpha: 0.96 * alpha),
            bottomColor.withValues(alpha: 0.92 * alpha),
          ],
        ).createShader(bounds),
    );
  }

  void _paintFogBars(
    Canvas canvas,
    Size size,
    double t, {
    required bool isNight,
  }) {
    final color = isNight ? const Color(0xFFCBD5E1) : const Color(0xFFF1F5F9);
    final p = Paint()
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final y = size.height * (0.56 + i * 0.14);
      final shift = math.sin(t * 1.2 + i * 1.5) * (size.width * 0.07);
      final left = size.width * (0.14 + i * 0.05) + shift;
      final right = size.width * (0.86 - i * 0.04) + shift;
      p.color = color.withValues(alpha: 0.85 - i * 0.14);
      canvas.drawLine(Offset(left, y), Offset(right, y), p);
    }
  }

  void _paintRainDrops(
    Canvas canvas,
    Size size,
    double t, {
    bool dense = false,
  }) {
    final count = dense ? 4 : 3;
    final p = Paint()
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < count; i++) {
      final phase = (t * 1.65 + i * (1.0 / count)) % 1.0;
      final startX = size.width * (0.28 + i * (0.44 / math.max(1, count - 1)));
      final startY = size.height * (0.54 + phase * 0.30);
      final alpha = math.sin(phase * math.pi).clamp(0.0, 1.0);
      p.color = const Color(0xFF7DD3FC).withValues(alpha: alpha * 0.95);
      canvas.drawLine(
        Offset(startX, startY),
        Offset(startX - 2.4, startY + 7.5),
        p,
      );
    }
  }

  void _paintLightningIcon(Canvas canvas, Size size, double t) {
    // Pulso suave e lento (<< 1 Hz, WCAG 2.3.1); estatico quando allowFlashPulse == false
    final glow = allowFlashPulse
        ? (0.72 + 0.28 * math.sin(t * 2.4)).clamp(0.55, 1.0)
        : 0.92;
    final cx = size.width * 0.50;
    final topY = size.height * 0.52;
    final bolt = Path()
      ..moveTo(cx + 2, topY)
      ..lineTo(cx - 5, topY + 11)
      ..lineTo(cx + 1, topY + 11)
      ..lineTo(cx - 3, topY + 21)
      ..lineTo(cx + 7, topY + 8)
      ..lineTo(cx + 1, topY + 8)
      ..close();

    canvas.drawPath(
      bolt,
      Paint()..color = const Color(0xFFFDE047).withValues(alpha: glow),
    );
  }

  @override
  bool shouldRepaint(covariant _AnimatedWeatherHeroPainter oldDelegate) =>
      oldDelegate.condition != condition ||
      oldDelegate.solarPhase != solarPhase ||
      oldDelegate.moonPhaseFraction != moonPhaseFraction ||
      oldDelegate.allowFlashPulse != allowFlashPulse;
}
