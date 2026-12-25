import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/weather_atmosphere.dart';
import 'weather_bento_widgets.dart';

/// As 14 estrelas oficiais de `NIGHT_STARS` em
/// `ManejoCerto/src/modules/weather/views/WeatherAtmosphereBackdrop.tsx` (doc 09 §9).
@immutable
class _NightStarSpec {
  const _NightStarSpec({
    required this.topPct,
    required this.leftPct,
    required this.size,
    required this.delaySec,
    required this.durationSec,
    required this.opacity,
  });

  final double topPct;
  final double leftPct;
  final double size;
  final double delaySec;
  final double durationSec;
  final double opacity;
}

const List<_NightStarSpec> _nightStars = [
  _NightStarSpec(topPct: 0.06, leftPct: 0.12, size: 2.0, delaySec: 0.0, durationSec: 4.2, opacity: 0.72),
  _NightStarSpec(topPct: 0.10, leftPct: 0.26, size: 1.5, delaySec: 1.1, durationSec: 5.4, opacity: 0.55),
  _NightStarSpec(topPct: 0.05, leftPct: 0.41, size: 2.2, delaySec: 2.3, durationSec: 4.8, opacity: 0.80),
  _NightStarSpec(topPct: 0.14, leftPct: 0.58, size: 1.6, delaySec: 0.7, durationSec: 6.1, opacity: 0.60),
  _NightStarSpec(topPct: 0.08, leftPct: 0.73, size: 2.4, delaySec: 1.9, durationSec: 4.5, opacity: 0.85),
  _NightStarSpec(topPct: 0.16, leftPct: 0.86, size: 1.8, delaySec: 3.1, durationSec: 5.2, opacity: 0.65),
  _NightStarSpec(topPct: 0.21, leftPct: 0.19, size: 1.5, delaySec: 2.6, durationSec: 5.8, opacity: 0.50),
  _NightStarSpec(topPct: 0.19, leftPct: 0.34, size: 2.0, delaySec: 0.4, durationSec: 4.9, opacity: 0.70),
  _NightStarSpec(topPct: 0.24, leftPct: 0.66, size: 1.6, delaySec: 1.5, durationSec: 5.6, opacity: 0.55),
  _NightStarSpec(topPct: 0.12, leftPct: 0.92, size: 2.0, delaySec: 2.8, durationSec: 4.4, opacity: 0.72),
  _NightStarSpec(topPct: 0.28, leftPct: 0.08, size: 1.5, delaySec: 1.3, durationSec: 6.0, opacity: 0.45),
  _NightStarSpec(topPct: 0.27, leftPct: 0.49, size: 1.8, delaySec: 0.9, durationSec: 5.1, opacity: 0.62),
  _NightStarSpec(topPct: 0.31, leftPct: 0.80, size: 1.5, delaySec: 2.1, durationSec: 5.5, opacity: 0.48),
  _NightStarSpec(topPct: 0.17, leftPct: 0.05, size: 2.0, delaySec: 3.4, durationSec: 4.7, opacity: 0.64),
];

/// Estrelas noturnas + **Lua na fase sinodica real** (reutilizando `MoonPhaseWidget.computePhase`)
/// + estrela cadente rara em Tier 3 (OS-3) + taxa de atualizacao independente (OS-2.1)
/// e continuidade real pos-background (OS-2.3).
class NightStarsLayer extends StatefulWidget {
  const NightStarsLayer({
    super.key,
    required this.animate,
    required this.showMoonGlow,
    required this.moonDateUtc,
    this.showMoon = true,
    this.enableShootingStar = false,
    this.targetFps = 20,
    this.starVisibility = 1.0,
    this.parallaxListenable,
  });

  final bool animate;
  final bool showMoon;
  final bool showMoonGlow;
  final DateTime moonDateUtc;
  final bool enableShootingStar;
  final int targetFps;
  final double starVisibility;
  final ValueListenable<Offset>? parallaxListenable;

  @override
  State<NightStarsLayer> createState() => _NightStarsLayerState();
}

class _NightStarsLayerState extends State<NightStarsLayer>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _repaint = _StarsRepaintSignal();
  Ticker? _ticker;
  Duration _lastElapsed = Duration.zero;
  Duration _lastPaint = Duration.zero;
  double _cycleSec = 0.0;
  bool _appActive = true;
  DateTime? _pausedAtUtc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.parallaxListenable?.addListener(_repaint.bump);
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant NightStarsLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.parallaxListenable != widget.parallaxListenable) {
      oldWidget.parallaxListenable?.removeListener(_repaint.bump);
      widget.parallaxListenable?.addListener(_repaint.bump);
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
      final gap = AtmosphereContinuityClock.computeResumeGapSeconds(
        pausedAtUtc: _pausedAtUtc,
        resumedAtUtc: DateTime.now().toUtc(),
      );
      _pausedAtUtc = null;
      if (gap > 0) {
        _cycleSec = (_cycleSec + gap) % 18.0;
        _repaint.bump();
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
    final minFrameMs =
        widget.targetFps > 0 ? 1000.0 / widget.targetFps : 50.0;
    final sincePaintMs = (elapsed - _lastPaint).inMicroseconds / 1000.0;
    if (_lastPaint != Duration.zero && sincePaintMs < minFrameMs * 0.92) {
      return;
    }
    final dt = _lastElapsed == Duration.zero
        ? 0.05
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.01, 0.12);
    _lastElapsed = elapsed;
    _lastPaint = elapsed;
    _cycleSec = (_cycleSec + dt) % 18.0;
    _repaint.bump();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.parallaxListenable?.removeListener(_repaint.bump);
    _ticker?.dispose();
    _repaint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phase = MoonPhaseWidget.computePhase(widget.moonDateUtc);
    final painter = _NightStarsPainter(
      repaint: (widget.animate || widget.parallaxListenable != null)
          ? _repaint
          : null,
      cycleSecGetter: () => widget.animate ? _cycleSec : 0.0,
      parallaxGetter: () => widget.parallaxListenable?.value ?? Offset.zero,
      isAnimated: widget.animate,
      showMoon: widget.showMoon,
      showMoonGlow: widget.showMoonGlow,
      moonPhaseFraction: phase.phaseFraction,
      starVisibility: widget.starVisibility,
      enableShootingStar: widget.animate && widget.enableShootingStar,
    );
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: painter,
      ),
    );
  }
}

class _StarsRepaintSignal extends ChangeNotifier {
  void bump() => notifyListeners();
}

class _NightStarsPainter extends CustomPainter {
  _NightStarsPainter({
    super.repaint,
    required this.cycleSecGetter,
    required this.parallaxGetter,
    required this.isAnimated,
    required this.showMoon,
    required this.showMoonGlow,
    required this.moonPhaseFraction,
    required this.starVisibility,
    required this.enableShootingStar,
  });

  final double Function() cycleSecGetter;
  final Offset Function() parallaxGetter;
  final bool isAnimated;
  final bool showMoon;
  final bool showMoonGlow;
  final double moonPhaseFraction;
  final double starVisibility;
  final bool enableShootingStar;

  @override
  void paint(Canvas canvas, Size size) {
    final p = parallaxGetter();
    final moonCenter = Offset(
      size.width * 0.80 + p.dx * 6.5,
      size.height * 0.14 + p.dy * 4.0,
    );
    if (showMoon && showMoonGlow) {
      final radius = math.min(size.width, size.height) * 0.34;
      final glowPaint = Paint()
        ..shader = const RadialGradient(
          colors: [
            Color(0x3DBAD6FC),
            Color(0x1878A4E2),
            Color(0x0078A4E2),
          ],
          stops: [0.0, 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: moonCenter, radius: radius));
      canvas.drawCircle(moonCenter, radius, glowPaint);
    }

    // Disco lunar suave com fase sinodica real (somente a noite, sem aspecto metalico)
    const moonR = 16.5;
    final illum = (1 - math.cos(moonPhaseFraction * 2 * math.pi)) / 2;
    if (showMoon && illum > 0.05) {
      // Halo imediato suave ao redor da lua
      canvas.drawCircle(
        moonCenter,
        moonR * 2.4,
        Paint()
          ..shader = const RadialGradient(
            colors: [
              Color(0x42DBEAFE),
              Color(0x1493C5FD),
              Color(0x0093C5FD),
            ],
            stops: [0.0, 0.48, 1.0],
          ).createShader(Rect.fromCircle(center: moonCenter, radius: moonR * 2.4)),
      );
      final circleRect = Rect.fromCircle(center: moonCenter, radius: moonR);
      final clip = Path()..addOval(circleRect);
      canvas.save();
      canvas.clipPath(clip);
      canvas.drawCircle(
        moonCenter,
        moonR,
        Paint()..color = const Color(0x660B1528),
      );
      final litPath = MoonPhaseWidget.buildLitPath(
        moonCenter,
        moonR,
        moonPhaseFraction,
      );
      if (!litPath.getBounds().isEmpty) {
        canvas.drawPath(
          litPath,
          Paint()
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.7)
            ..shader = const RadialGradient(
              center: Alignment(-0.22, -0.22),
              colors: [
                Color(0xF2FFFDF7),
                Color(0xDDE2ECFA),
                Color(0xB8B8C9DF),
              ],
            ).createShader(circleRect),
        );
      }
      canvas.restore();
    }

    final tSec = cycleSecGetter();
    if (starVisibility > 0.02) {
      final starPaint = Paint()..color = const Color(0xFFF1F5F9);
      for (final s in _nightStars) {
        final twinkle = !isAnimated
            ? 1.0
            : 0.52 +
                0.48 *
                    (0.5 +
                        0.5 *
                            math.sin(
                              2 *
                                  math.pi *
                                  ((tSec + s.delaySec) / s.durationSec),
                            ));
        starPaint.color = Color.fromRGBO(
          241,
          245,
          249,
          (s.opacity * twinkle * starVisibility).clamp(0.05, 1.0),
        );
        canvas.drawCircle(
          Offset(
            size.width * s.leftPct + p.dx * 3.5,
            size.height * s.topPct + p.dy * 2.2,
          ),
          s.size * 0.65,
          starPaint,
        );
      }
    }

    // Estrela cadente rara e sutil (aparece por ~0.9s a cada ciclo de 18s em Tier 3)
    if (enableShootingStar && tSec > 12.2 && tSec < 13.1) {
      final p = ((tSec - 12.2) / 0.9).clamp(0.0, 1.0);
      final fade = math.sin(p * math.pi);
      final sx = size.width * (0.20 + p * 0.42);
      final sy = size.height * (0.07 + p * 0.14);
      final tail = Offset(sx - 56, sy - 20);
      final meteorPaint = Paint()
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            const Color(0x00E2F0FF),
            Color.fromRGBO(226, 240, 255, 0.72 * fade),
          ],
        ).createShader(Rect.fromPoints(tail, Offset(sx, sy)));
      canvas.drawLine(tail, Offset(sx, sy), meteorPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _NightStarsPainter oldDelegate) =>
      oldDelegate.showMoon != showMoon ||
      oldDelegate.showMoonGlow != showMoonGlow ||
      oldDelegate.moonPhaseFraction != moonPhaseFraction ||
      oldDelegate.starVisibility != starVisibility ||
      oldDelegate.isAnimated != isAnimated ||
      oldDelegate.enableShootingStar != enableShootingStar;
}

/// Camadas estaticas leves para fallback Tier 0 / Tier 1 (sem ticker):
/// brilho de horizonte, halo solar, **bancos de nuvens estaticos (OS-3)** e veus de neblina.
class SkyFallbackAtmosphereOverlays extends StatelessWidget {
  const SkyFallbackAtmosphereOverlays({
    super.key,
    required this.showHorizonGlow,
    required this.showSunHalo,
    required this.showClouds,
    required this.isStormyClouds,
    required this.showMist,
    required this.sunCenterAlignment,
    required this.horizonColor,
    required this.sunColor,
    required this.cloudLitColor,
    required this.cloudShadowColor,
    required this.isLightTheme,
  });

  final bool showHorizonGlow;
  final bool showSunHalo;
  final bool showClouds;
  final bool isStormyClouds;
  final bool showMist;
  final Alignment sunCenterAlignment;
  final Color horizonColor;
  final Color sunColor;
  final Color cloudLitColor;
  final Color cloudShadowColor;
  final bool isLightTheme;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (showHorizonGlow)
          Positioned(
            top: 40,
            left: -80,
            right: -80,
            height: 360,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(sunCenterAlignment.x * 0.65, 0.25),
                  radius: 1.05,
                  colors: [
                    horizonColor.withValues(alpha: isLightTheme ? 0.36 : 0.38),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        if (showSunHalo)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: sunCenterAlignment,
                  radius: 0.72,
                  colors: [
                    sunColor.withValues(alpha: isLightTheme ? 0.56 : 0.40),
                    sunColor.withValues(alpha: isLightTheme ? 0.16 : 0.12),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.38, 1.0],
                ),
              ),
            ),
          ),
        if (showClouds) ...[
          _cloudBank(
            alignment: const Alignment(-0.75, -0.78),
            radius: 0.92,
            color: (isStormyClouds ? cloudShadowColor : cloudLitColor)
                .withValues(alpha: isLightTheme ? 0.38 : 0.28),
          ),
          _cloudBank(
            alignment: const Alignment(0.72, -0.64),
            radius: 0.85,
            color: cloudLitColor.withValues(
              alpha: isStormyClouds ? 0.16 : (isLightTheme ? 0.34 : 0.20),
            ),
          ),
          _cloudBank(
            alignment: const Alignment(0.05, -0.45),
            radius: 1.08,
            color: cloudShadowColor.withValues(
              alpha: isStormyClouds ? 0.36 : (isLightTheme ? 0.20 : 0.22),
            ),
          ),
        ],
        if (showMist) ...[
          _mistVeil(top: 0.08, alpha: isLightTheme ? 0.32 : 0.18),
          _mistVeil(top: 0.36, alpha: isLightTheme ? 0.26 : 0.16),
          _mistVeil(top: 0.62, alpha: isLightTheme ? 0.28 : 0.20),
        ],
      ],
    );
  }

  Widget _cloudBank({
    required Alignment alignment,
    required double radius,
    required Color color,
  }) {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: alignment,
            radius: radius,
            colors: [
              color,
              color.withValues(alpha: color.a * 0.45),
              Colors.transparent,
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
      ),
    );
  }

  Widget _mistVeil({
    required double top,
    required double alpha,
  }) {
    final tint = isLightTheme ? const Color(0xFFF5EFE3) : const Color(0xFFD6CBB5);
    return Positioned.fill(
      child: FractionallySizedBox(
        alignment: Alignment(0, top * 2 - 1),
        heightFactor: 0.28,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                tint.withValues(alpha: alpha),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
