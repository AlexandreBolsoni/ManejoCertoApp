import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/solar_cycle.dart';
import '../../core/theme/weather_atmosphere.dart';

/// Politica verificavel de conformidade WCAG 2.3.1 (Three Flashes or Below Threshold)
/// para relampagos e claroes atmosfericos (OS-2.6 / OS-2.8).
abstract final class WcagLightningPolicy {
  /// Teto WCAG 2.3.1 e 3 flashes/segundo; mantemos <= 2/s com folga de seguranca.
  static const int maxFlashesPerSecond = 2;

  /// Intervalo minimo entre duas descargas independentes (segundos).
  static const double minBoltIntervalSec = 2.8;

  /// Espacamento minimo antes de eventual sub-pulso secundario (segundos).
  static const double minSubPulseDelaySec = 0.22;

  /// Teto de opacidade do clarao de fundo no modo Completo (evita brilho estroboscopico).
  static const double maxFullFlashAlpha = 0.28;

  /// Opacidade de flash quando o usuario desativa flashes ou ativa modo Suave.
  static const double gentleFlashAlpha = 0.0;
}

/// Pulso compartilhado entre `RainAndLightningLayer`, `SkyCelestialLayer` e o shader `sky.frag`
/// sem disparar `setState` (equivalente a `LightningPulseBridge` — doc 09 §8).
@immutable
class LightningPulse {
  const LightningPulse({
    this.alpha = 0,
    this.x = 0.5,
    this.y = 0.14,
  });

  final double alpha;
  final double x;
  final double y;

  static const LightningPulse idle = LightningPulse();
}

class _RainDrop {
  _RainDrop({
    required this.x,
    required this.y,
    required this.len,
    required this.speed,
    required this.accel,
    required this.width,
    required this.opacity,
    required this.layer,
    required this.isHail,
  });

  double x;
  double y;
  double len;
  double speed;
  double accel;
  double width;
  double opacity;
  int layer; // 0 = distante, 1 = medio, 2 = proximo (aerodinamico + gravidade)
  bool isHail;
}

class _RainSplash {
  _RainSplash({
    required this.x,
    required this.y,
    required this.radius,
    required this.ageSec,
    required this.lifeSec,
    required this.opacity,
  });

  double x;
  double y;
  double radius;
  double ageSec;
  double lifeSec;
  double opacity;
}

/// Goticula lenta escorrendo nas laterais ("efeito vidro" discreto fora dos cards — OS-2.4).
class _GlassDroplet {
  _GlassDroplet({
    required this.xFrac,
    required this.y,
    required this.radius,
    required this.speed,
    required this.wobblePhase,
    required this.trailLen,
    required this.opacity,
  });

  double xFrac; // sempre < 0.09 ou > 0.91 para nao obstruir textos
  double y;
  double radius;
  double speed;
  double wobblePhase;
  double trailLen;
  double opacity;
}

class _LightningBolt {
  _LightningBolt({
    required this.segments,
    required this.branches,
    required this.originX,
    required this.originY,
    required this.alpha,
    required this.decay,
    required this.secondaryFlashPending,
    required this.subPulseCooldownSec,
    required this.isDistantSheet,
  });

  final List<Offset> segments; // tronco principal: pares (p1, p2)
  final List<Offset> branches; // ramificacoes finas: pares (p1, p2)
  final double originX;
  final double originY;
  double alpha;
  double decay;
  bool secondaryFlashPending;
  double subPulseCooldownSec;
  bool isDistantSheet;
}

/// Camada fisica de precipitacao em **3 planos de profundidade** (gravidade,
/// formato aerodinamico com brilho especular, micro-respingos no rodape,
/// goticulas laterais discretas no Tier 3 e granizo) + relampagos em conformidade
/// **WCAG 2.3.1** com `CustomPainter` + `Ticker` e **zero `setState`** (OS-2.4/2.6).
class RainAndLightningLayer extends StatefulWidget {
  const RainAndLightningLayer({
    super.key,
    required this.intensity,
    required this.hasRain,
    required this.hasLightning,
    this.hasDistantLightning = false,
    this.hasHail = false,
    this.hailOnly = false,
    required this.windTiltDeg,
    required this.solarPhase,
    required this.isLightTheme,
    required this.densityScale,
    required this.targetFps,
    required this.lightningBridge,
    required this.lightningTint,
    this.allowLightningFlashes = true,
    this.enableGlassDroplets = false,
    this.parallaxOffset = Offset.zero,
    this.parallaxListenable,
    this.seed,
  });

  final RainIntensityLevel intensity;
  final bool hasRain;
  final bool hasLightning;
  final bool hasDistantLightning;
  final bool hasHail;

  /// Desenha so as pedras de granizo; a chuva fica por conta do ceu volumetrico.
  final bool hailOnly;
  final int windTiltDeg;
  final SolarPhase solarPhase;
  final bool isLightTheme;
  final double densityScale;
  final int targetFps;
  final ValueNotifier<LightningPulse> lightningBridge;
  final Color lightningTint;

  /// Quando false (modo Suave ou preferencia WCAG), desliga completamente claroes/raios.
  final bool allowLightningFlashes;

  /// Ativa goticulas discretas nas bordas laterais (Tier 3 completo).
  final bool enableGlassDroplets;

  /// Deslocamento normalizado (-1..1) para parallax diferencial de profundidade.
  final Offset parallaxOffset;
  final ValueListenable<Offset>? parallaxListenable;

  /// Semente opcional para testes deterministicos.
  final int? seed;

  @override
  State<RainAndLightningLayer> createState() => _RainAndLightningLayerState();
}

class _RainAndLightningLayerState extends State<RainAndLightningLayer>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final math.Random _rng;
  final _repaint = _FrameCounter();

  late final Ticker _ticker;
  List<_RainDrop> _drops = const [];
  final List<_RainSplash> _splashes = <_RainSplash>[];
  List<_GlassDroplet> _glassDroplets = const [];
  _LightningBolt? _bolt;
  Size _viewport = Size.zero;
  Duration _lastElapsed = Duration.zero;
  double _nextLightningSec = 3.2;
  double _clockSec = 0;
  double _currentTanTilt = 0.14;
  bool _appActive = true;
  DateTime? _pausedAtUtc;

  @override
  void initState() {
    super.initState();
    _rng = widget.seed != null ? math.Random(widget.seed) : math.Random();
    WidgetsBinding.instance.addObserver(this);
    widget.parallaxListenable?.addListener(_repaint.bump);
    _nextLightningSec = 0.8 + _rng.nextDouble() * 0.7;
    _currentTanTilt = math.tan(widget.windTiltDeg * math.pi / 180.0);
    _ticker = createTicker(_onTick)..start();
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
        _clockSec += gapSec;
        if (AtmosphereContinuityClock.shouldReconstructParticles(gapSec)) {
          _drops = const [];
          _splashes.clear();
          _bolt = null;
          _nextLightningSec =
              _clockSec + WcagLightningPolicy.minBoltIntervalSec * 0.6;
          if (widget.lightningBridge.value.alpha > 0) {
            widget.lightningBridge.value = LightningPulse.idle;
          }
        } else if (widget.hasRain && _drops.isNotEmpty && !_viewport.isEmpty) {
          for (var i = 0; i < _drops.length; i++) {
            final d = _drops[i];
            d.y += d.speed * gapSec;
            d.x -= d.speed * _currentTanTilt * gapSec;
            if (d.y > _viewport.height + d.len || d.x < -140) {
              _drops[i] = _spawnDrop(_viewport, randomY: true);
            }
          }
        }
        _repaint.bump();
      }
      _lastElapsed = Duration.zero;
      if (!_ticker.isActive) {
        _ticker.start();
      }
    } else {
      _pausedAtUtc = DateTime.now().toUtc();
      if (_ticker.isActive) {
        _ticker.stop();
      }
    }
  }

  @override
  void didUpdateWidget(covariant RainAndLightningLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.parallaxListenable != widget.parallaxListenable) {
      oldWidget.parallaxListenable?.removeListener(_repaint.bump);
      widget.parallaxListenable?.addListener(_repaint.bump);
    }
    if (oldWidget.intensity != widget.intensity ||
        oldWidget.hasRain != widget.hasRain ||
        oldWidget.hasHail != widget.hasHail ||
        oldWidget.densityScale != widget.densityScale ||
        oldWidget.solarPhase != widget.solarPhase ||
        oldWidget.isLightTheme != widget.isLightTheme) {
      _drops = const [];
      _splashes.clear();
    }
    if (oldWidget.enableGlassDroplets != widget.enableGlassDroplets ||
        oldWidget.hasRain != widget.hasRain) {
      _glassDroplets = const [];
    }
    final flashesAllowed = widget.allowLightningFlashes &&
        (widget.hasLightning || widget.hasDistantLightning);
    if (!flashesAllowed && widget.lightningBridge.value.alpha > 0) {
      _bolt = null;
      widget.lightningBridge.value = LightningPulse.idle;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.parallaxListenable?.removeListener(_repaint.bump);
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  int _computeDropCount(double width) {
    if (!widget.hasRain) return 0;
    if (widget.hailOnly) {
      return (26 * (width / 400).clamp(1.0, 2.2) * widget.densityScale).round();
    }
    final widthFactor = (width / 900.0).clamp(0.68, 1.45);
    final base = switch (widget.intensity) {
      RainIntensityLevel.heavy => 152,
      RainIntensityLevel.moderate => 108,
      RainIntensityLevel.light || RainIntensityLevel.none => 66,
    };
    return math.max(32, (base * widthFactor * widget.densityScale).round());
  }

  _RainDrop _spawnDrop(Size size, {required bool randomY}) {
    final isHailPellet = widget.hailOnly ||
        (widget.hasHail && _rng.nextDouble() < 0.18);
    // 3 planos de profundidade: 0 = distante (40%), 1 = medio (38%), 2 = proximo (22%)
    final roll = _rng.nextDouble();
    final layer = isHailPellet
        ? 2
        : (roll < 0.40 ? 0 : (roll < 0.78 ? 1 : 2));

    final speedMult = isHailPellet
        ? 1.38
        : switch (widget.intensity) {
            RainIntensityLevel.heavy => 1.22,
            RainIntensityLevel.moderate => 1.0,
            RainIntensityLevel.light || RainIntensityLevel.none => 0.80,
          };

    final (baseSpeed, accel, len, width, baseAlpha) = switch (layer) {
      0 => (
          330.0 + _rng.nextDouble() * 130.0,
          90.0,
          12.0 + _rng.nextDouble() * 9.0,
          0.9,
          (widget.isLightTheme ? 0.24 : 0.20) + _rng.nextDouble() * 0.10,
        ),
      1 => (
          540.0 + _rng.nextDouble() * 200.0,
          210.0,
          20.0 + _rng.nextDouble() * 14.0,
          1.45,
          (widget.isLightTheme ? 0.42 : 0.36) + _rng.nextDouble() * 0.14,
        ),
      _ => (
          isHailPellet
              ? 680.0 + _rng.nextDouble() * 240.0
              : 740.0 + _rng.nextDouble() * 260.0,
          380.0,
          isHailPellet
              ? 6.5 + _rng.nextDouble() * 3.5
              : 28.0 +
                  _rng.nextDouble() * 20.0 +
                  (widget.intensity == RainIntensityLevel.heavy ? 8.0 : 0.0),
          isHailPellet ? 3.8 : 2.25,
          isHailPellet
              ? 0.82 + _rng.nextDouble() * 0.16
              : (widget.isLightTheme ? 0.58 : 0.54) + _rng.nextDouble() * 0.18,
        ),
    };

    final cloudBaseSpawnY = size.height * (0.09 + _rng.nextDouble() * 0.15);
    return _RainDrop(
      x: _rng.nextDouble() * (size.width + 260) - 130,
      y: randomY
          ? cloudBaseSpawnY + _rng.nextDouble() * (size.height - cloudBaseSpawnY)
          : cloudBaseSpawnY - _rng.nextDouble() * 26,
      len: len,
      speed: baseSpeed * speedMult,
      accel: accel,
      width: width,
      opacity: baseAlpha,
      layer: layer,
      isHail: isHailPellet,
    );
  }

  _GlassDroplet _spawnGlassDroplet(Size size, {required bool randomY}) {
    final onLeft = _rng.nextBool();
    final xFrac = onLeft
        ? 0.018 + _rng.nextDouble() * 0.065
        : 0.917 + _rng.nextDouble() * 0.065;
    return _GlassDroplet(
      xFrac: xFrac,
      y: randomY
          ? size.height * (0.12 + _rng.nextDouble() * 0.78)
          : size.height * (0.08 + _rng.nextDouble() * 0.14),
      radius: 2.2 + _rng.nextDouble() * 2.2,
      speed: 14.0 + _rng.nextDouble() * 24.0,
      wobblePhase: _rng.nextDouble() * math.pi * 2,
      trailLen: 14.0 + _rng.nextDouble() * 26.0,
      opacity: (widget.isLightTheme ? 0.28 : 0.24) + _rng.nextDouble() * 0.12,
    );
  }

  ({List<Offset> trunk, List<Offset> branches}) _createBoltGeometry(
    double startX,
    double startY,
    double maxHeight,
  ) {
    final trunk = <Offset>[];
    final branches = <Offset>[];
    var cx = startX;
    var cy = startY;
    final steps = 7 + _rng.nextInt(4);
    final stepY = maxHeight / steps;

    for (var i = 0; i < steps; i++) {
      final nx = cx + (_rng.nextDouble() - 0.5) * 44;
      final ny = cy + stepY * (0.72 + _rng.nextDouble() * 0.48);
      trunk.add(Offset(cx, cy));
      trunk.add(Offset(nx, ny));

      if (i == 2 || i == 4 || i == 5) {
        final dir = _rng.nextBool() ? 1.0 : -1.0;
        final b1x = nx + dir * (18 + _rng.nextDouble() * 24);
        final b1y = ny + stepY * (0.75 + _rng.nextDouble() * 0.35);
        branches.add(Offset(nx, ny));
        branches.add(Offset(b1x, b1y));
        // Sub-ramificacao organica discreta
        if (_rng.nextDouble() < 0.65) {
          final b2x = b1x + dir * (10 + _rng.nextDouble() * 18);
          final b2y = b1y + stepY * 0.65;
          branches.add(Offset(b1x, b1y));
          branches.add(Offset(b2x, b2y));
        }
      }
      cx = nx;
      cy = ny;
    }
    return (trunk: trunk, branches: branches);
  }

  void _onTick(Duration elapsed) {
    if (!_appActive || _viewport.isEmpty) return;

    final minFrameMs =
        widget.targetFps > 0 && widget.targetFps < 58
            ? 1000.0 / widget.targetFps
            : 0.0;
    final deltaMs = (elapsed - _lastElapsed).inMicroseconds / 1000.0;
    if (_lastElapsed != Duration.zero &&
        minFrameMs > 0 &&
        deltaMs < minFrameMs * 0.9) {
      return;
    }
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : (deltaMs / 1000.0).clamp(0.008, 0.05);
    _lastElapsed = elapsed;
    _clockSec += dt;

    // Rajadas suaves modulando inclinacao da chuva
    final gustWaveDeg =
        math.sin(_clockSec * 0.65) * 2.4 + math.sin(_clockSec * 1.45) * 1.1;
    final effectiveDeg = (widget.windTiltDeg + gustWaveDeg).clamp(3.0, 22.0);
    _currentTanTilt = math.tan(effectiveDeg * math.pi / 180.0);

    if (widget.hasRain) {
      if (_drops.isEmpty) {
        final targetCount = _computeDropCount(_viewport.width);
        _drops = List.generate(
          targetCount,
          (_) => _spawnDrop(_viewport, randomY: true),
        );
      }

      final allowSplashes = widget.intensity != RainIntensityLevel.light;
      for (var i = 0; i < _drops.length; i++) {
        final d = _drops[i];
        // Gravidade progressiva limitada a velocidade terminal realista
        d.speed = math.min(d.speed + d.accel * dt, d.layer == 2 ? 1280.0 : 920.0);
        d.y += d.speed * dt;
        d.x -= d.speed * _currentTanTilt * dt;
        if (d.y > _viewport.height - 6) {
          if (allowSplashes &&
              d.layer == 2 &&
              _splashes.length < 18 &&
              _rng.nextDouble() < 0.24) {
            _splashes.add(
              _RainSplash(
                x: d.x.clamp(8.0, _viewport.width - 8.0),
                y: _viewport.height - (2.0 + _rng.nextDouble() * 8.0),
                radius: d.isHail ? 5.5 : 3.6 + _rng.nextDouble() * 2.4,
                ageSec: 0.0,
                lifeSec: 0.18 + _rng.nextDouble() * 0.10,
                opacity: d.opacity * 0.68,
              ),
            );
          }
          _drops[i] = _spawnDrop(_viewport, randomY: false);
        } else if (d.x < -140) {
          _drops[i] = _spawnDrop(_viewport, randomY: false);
        }
      }

      // Atualiza micro-respingos no rodape
      for (var i = _splashes.length - 1; i >= 0; i--) {
        final sp = _splashes[i];
        sp.ageSec += dt;
        if (sp.ageSec >= sp.lifeSec) {
          _splashes.removeAt(i);
        }
      }

      // Goticulas lentas discretas nas bordas laterais (Tier 3 completo)
      if (widget.enableGlassDroplets) {
        if (_glassDroplets.isEmpty) {
          _glassDroplets = List.generate(
            8,
            (_) => _spawnGlassDroplet(_viewport, randomY: true),
          );
        }
        for (var i = 0; i < _glassDroplets.length; i++) {
          final g = _glassDroplets[i];
          // Movimento intermitente "stick-slip" de gota em vidro
          final slip = 0.35 + 0.65 * math.max(0.0, math.sin(_clockSec * 0.9 + g.wobblePhase));
          g.y += g.speed * slip * dt;
          if (g.y > _viewport.height + 24) {
            _glassDroplets[i] = _spawnGlassDroplet(_viewport, randomY: false);
          }
        }
      }
    }

    final anyLightning = widget.allowLightningFlashes &&
        (widget.hasLightning || widget.hasDistantLightning);
    if (anyLightning) {
      if (_bolt == null && _clockSec >= _nextLightningSec) {
        final distantOnly = !widget.hasLightning && widget.hasDistantLightning;
        final ox = _viewport.width * (0.16 + _rng.nextDouble() * 0.68);
        final oy = distantOnly
            ? _viewport.height * (0.09 + _rng.nextDouble() * 0.11)
            : _viewport.height * (0.10 + _rng.nextDouble() * 0.08);
        final geom = _createBoltGeometry(
          ox,
          oy,
          _viewport.height * (distantOnly ? 0.17 : 0.38),
        );
        _bolt = _LightningBolt(
          segments: geom.trunk,
          branches: geom.branches,
          originX: ox,
          originY: oy,
          alpha: distantOnly ? 0.22 : WcagLightningPolicy.maxFullFlashAlpha,
          decay: distantOnly ? 0.95 : 1.18,
          secondaryFlashPending: _rng.nextDouble() < 0.55,
          subPulseCooldownSec: WcagLightningPolicy.minSubPulseDelaySec,
          isDistantSheet: distantOnly,
        );
        // Garante estritamente <= 2 flashes/s (WCAG 2.3.1 pede <= 3/s)
        _nextLightningSec = _clockSec +
            WcagLightningPolicy.minBoltIntervalSec +
            (distantOnly ? 1.2 : 0.5) +
            _rng.nextDouble() * 2.8;
      }

      final active = _bolt;
      if (active != null) {
        widget.lightningBridge.value = LightningPulse(
          alpha: (active.alpha * (active.isDistantSheet ? 2.2 : 2.6))
              .clamp(0.0, 0.78),
          x: active.originX / math.max(1.0, _viewport.width),
          y: active.originY / math.max(1.0, _viewport.height),
        );
        active.alpha -= active.decay * dt;
        if (active.alpha <= 0.02) {
          if (active.secondaryFlashPending) {
            active.subPulseCooldownSec -= dt;
            if (active.subPulseCooldownSec <= 0) {
              active.secondaryFlashPending = false;
              active.alpha = active.isDistantSheet ? 0.14 : 0.18;
              active.decay = active.isDistantSheet ? 1.65 : 2.0;
            } else {
              active.alpha = 0.02;
              widget.lightningBridge.value = LightningPulse.idle;
            }
          } else {
            _bolt = null;
            widget.lightningBridge.value = LightningPulse.idle;
          }
        }
      } else if (widget.lightningBridge.value.alpha > 0) {
        widget.lightningBridge.value = LightningPulse.idle;
      }
    }

    _repaint.bump();
  }

  Color _dropBaseColor() {
    if (widget.isLightTheme) {
      return switch (widget.solarPhase) {
        SolarPhase.dawn => const Color(0xFF5C6C86),
        SolarPhase.dusk => const Color(0xFF70524A),
        _ => const Color(0xFF2B5486),
      };
    }
    return switch (widget.solarPhase) {
      SolarPhase.dusk => const Color(0xFFF6D4B8),
      SolarPhase.dawn => const Color(0xFFF2E4C6),
      SolarPhase.night => const Color(0xFFC4DAF2),
      SolarPhase.day => const Color(0xFFE2EFFC),
    };
  }

  Color _dropSpecularColor() {
    return switch (widget.solarPhase) {
      SolarPhase.dusk => const Color(0xFFFFEDD5),
      SolarPhase.dawn => const Color(0xFFFEF9C3),
      _ => const Color(0xFFFFFFFF),
    };
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        if (size != _viewport && size.width > 0 && size.height > 0) {
          _viewport = size;
          _drops = const [];
          _splashes.clear();
          _glassDroplets = const [];
        }
        return RepaintBoundary(
          child: CustomPaint(
            size: size,
            painter: _RainAndLightningPainter(
              repaint: _repaint,
              dropsGetter: () => _drops,
              splashesGetter: () => _splashes,
              glassDropletsGetter: () => _glassDroplets,
              boltGetter: () => _bolt,
              tanTiltGetter: () => _currentTanTilt,
              baseColor: _dropBaseColor(),
              specularColor: _dropSpecularColor(),
              lightningTint: widget.lightningTint,
              hasRainCurtain: widget.hasRain &&
                  !widget.hailOnly &&
                  widget.intensity != RainIntensityLevel.light,
              isLightTheme: widget.isLightTheme,
              parallaxGetter: () =>
                  widget.parallaxListenable?.value ?? widget.parallaxOffset,
            ),
          ),
        );
      },
    );
  }
}

class _FrameCounter extends ChangeNotifier {
  void bump() => notifyListeners();
}

class _RainAndLightningPainter extends CustomPainter {
  _RainAndLightningPainter({
    required super.repaint,
    required this.dropsGetter,
    required this.splashesGetter,
    required this.glassDropletsGetter,
    required this.boltGetter,
    required this.tanTiltGetter,
    required this.baseColor,
    required this.specularColor,
    required this.lightningTint,
    required this.hasRainCurtain,
    required this.isLightTheme,
    required this.parallaxGetter,
  });

  final List<_RainDrop> Function() dropsGetter;
  final List<_RainSplash> Function() splashesGetter;
  final List<_GlassDroplet> Function() glassDropletsGetter;
  final _LightningBolt? Function() boltGetter;
  final double Function() tanTiltGetter;
  final Color baseColor;
  final Color specularColor;
  final Color lightningTint;
  final bool hasRainCurtain;
  final bool isLightTheme;
  final Offset Function() parallaxGetter;

  final Paint _strokePaint = Paint()..strokeCap = StrokeCap.round;
  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Path _dropPath = Path();

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Cortina de chuva distante (virga) na base das nuvens
    if (hasRainCurtain) {
      final curtainRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.56);
      _fillPaint
        ..maskFilter = null
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            baseColor.withValues(alpha: isLightTheme ? 0.14 : 0.11),
            baseColor.withValues(alpha: isLightTheme ? 0.05 : 0.04),
            baseColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(curtainRect);
      canvas.drawRect(curtainRect, _fillPaint);
      _fillPaint.shader = null;
    }

    // 2. Relampago organico localizado (WCAG 2.3.1: alpha limitado, foco na nuvem)
    final bolt = boltGetter();
    if (bolt != null && bolt.alpha > 0.025) {
      final glowRadius = math.max(size.width, size.height) *
          (bolt.isDistantSheet ? 0.36 : 0.44);
      final clampedAlpha =
          bolt.alpha.clamp(0.0, WcagLightningPolicy.maxFullFlashAlpha);
      _fillPaint
        ..maskFilter = null
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: clampedAlpha * 0.58),
            lightningTint.withValues(alpha: clampedAlpha * 0.85),
            lightningTint.withValues(alpha: clampedAlpha * 0.28),
            lightningTint.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.24, 0.52, 1.0],
        ).createShader(
          Rect.fromCircle(
            center: Offset(bolt.originX, bolt.originY),
            radius: glowRadius,
          ),
        );
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height * 0.62),
        _fillPaint,
      );
      _fillPaint.shader = null;

      if (bolt.segments.isNotEmpty) {
        final intensity = bolt.isDistantSheet
            ? (bolt.alpha * 1.55).clamp(0.0, 0.48)
            : (bolt.alpha * 2.35).clamp(0.0, 0.90);

        // Tronco principal (3 passes: halo, brilho medio, nucleo)
        _paintSegments(
          canvas,
          bolt.segments,
          lightningTint.withValues(alpha: intensity * 0.24),
          bolt.isDistantSheet ? 6.5 : 9.0,
        );
        _paintSegments(
          canvas,
          bolt.segments,
          lightningTint.withValues(alpha: intensity * 0.60),
          bolt.isDistantSheet ? 3.0 : 3.8,
        );
        _paintSegments(
          canvas,
          bolt.segments,
          Color.lerp(Colors.white, lightningTint, 0.20)!
              .withValues(alpha: intensity),
          bolt.isDistantSheet ? 1.2 : 1.8,
        );

        // Ramificacoes organicas mais finas
        if (bolt.branches.isNotEmpty) {
          _paintSegments(
            canvas,
            bolt.branches,
            lightningTint.withValues(alpha: intensity * 0.42),
            2.2,
          );
          _paintSegments(
            canvas,
            bolt.branches,
            Colors.white.withValues(alpha: intensity * 0.78),
            0.95,
          );
        }
      }
    }

    // 3. Gotas fisicas em 3 planos de profundidade + formato aerodinamico no plano 2
    final parallaxOffset = parallaxGetter();
    final tanTilt = tanTiltGetter();
    final drops = dropsGetter();
    for (final d in drops) {
      final pFactor = d.layer == 0 ? 5.0 : (d.layer == 1 ? 10.0 : 16.0);
      final px = d.x + parallaxOffset.dx * pFactor;
      final py = d.y + parallaxOffset.dy * (pFactor * 0.4);
      final dx = d.len * tanTilt;
      final endX = px - dx;
      final endY = py + d.len;

      if (d.isHail) {
        _strokePaint
          ..color = const Color(0xFFEAF6FF)
              .withValues(alpha: d.opacity.clamp(0.0, 1.0))
          ..strokeWidth = d.width;
        canvas.drawLine(
          Offset(px, py),
          Offset(px - dx * 0.65, py + d.len * 0.72),
          _strokePaint,
        );
        _fillPaint.color = Colors.white.withValues(alpha: d.opacity * 0.9);
        canvas.drawCircle(
          Offset(px - dx * 0.65, py + d.len * 0.72),
          d.width * 0.55,
          _fillPaint,
        );
      } else if (d.layer == 2) {
        // Plano frontal: gota afunilada (cauda -> cabeca aerodinamica + brilho especular)
        final invLen = 1.0 / math.max(1.0, math.sqrt(dx * dx + d.len * d.len));
        final perpX = (d.len * invLen) * (d.width * 0.62);
        final perpY = (dx * invLen) * (d.width * 0.62);

        _dropPath
          ..reset()
          ..moveTo(px, py) // ponta superior fina (cauda)
          ..lineTo(endX + perpX, endY + perpY)
          ..quadraticBezierTo(
            endX - dx * 0.08,
            endY + d.width * 1.15,
            endX - perpX,
            endY - perpY,
          )
          ..close();

        _fillPaint.color =
            baseColor.withValues(alpha: (d.opacity * 0.88).clamp(0.0, 1.0));
        canvas.drawPath(_dropPath, _fillPaint);

        // Reflexo especular discreto na cabeca da gota
        _fillPaint.color =
            specularColor.withValues(alpha: (d.opacity * 0.65).clamp(0.0, 0.72));
        canvas.drawCircle(
          Offset(endX, endY),
          d.width * 0.45,
          _fillPaint,
        );
      } else {
        // Planos distante (0) e medio (1): tracos suaves em perspectiva
        _strokePaint
          ..color = baseColor.withValues(alpha: d.opacity.clamp(0.0, 1.0))
          ..strokeWidth = d.width;
        canvas.drawLine(Offset(px, py), Offset(endX, endY), _strokePaint);
      }
    }

    // 4. Micro-respingos no rodape
    final splashes = splashesGetter();
    for (final sp in splashes) {
      final progress = (sp.ageSec / sp.lifeSec).clamp(0.0, 1.0);
      final fade = (1.0 - progress) * sp.opacity;
      if (fade <= 0.02) continue;
      final spread = sp.radius * (0.6 + progress * 1.6);
      final lift = sp.radius * math.sin(progress * math.pi) * 1.3;
      _strokePaint
        ..color = specularColor.withValues(alpha: fade * 0.72)
        ..strokeWidth = 1.1;
      canvas.drawLine(
        Offset(sp.x, sp.y),
        Offset(sp.x - spread, sp.y - lift),
        _strokePaint,
      );
      canvas.drawLine(
        Offset(sp.x, sp.y),
        Offset(sp.x + spread, sp.y - lift * 0.85),
        _strokePaint,
      );
    }

    // 5. Goticulas discretas nas margens laterais (fora do eixo dos cards)
    final glassDrops = glassDropletsGetter();
    for (final g in glassDrops) {
      final gx = g.xFrac * size.width + parallaxOffset.dx * 12.0;
      final gy = g.y + parallaxOffset.dy * 6.0;
      // Rastro fino translucido
      _strokePaint
        ..color = specularColor.withValues(alpha: g.opacity * 0.34)
        ..strokeWidth = g.radius * 0.55;
      canvas.drawLine(
        Offset(gx, gy - g.trailLen),
        Offset(gx, gy),
        _strokePaint,
      );
      // Corpo da gota + ponto especular
      _fillPaint.color = baseColor.withValues(alpha: g.opacity * 0.45);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(gx, gy),
          width: g.radius * 1.6,
          height: g.radius * 2.1,
        ),
        _fillPaint,
      );
      _fillPaint.color = specularColor.withValues(alpha: g.opacity * 0.85);
      canvas.drawCircle(
        Offset(gx - g.radius * 0.25, gy - g.radius * 0.35),
        g.radius * 0.36,
        _fillPaint,
      );
    }
  }

  void _paintSegments(
    Canvas canvas,
    List<Offset> pts,
    Color color,
    double strokeWidth,
  ) {
    _strokePaint
      ..color = color
      ..strokeWidth = strokeWidth;
    for (var i = 0; i + 1 < pts.length; i += 2) {
      canvas.drawLine(pts[i], pts[i + 1], _strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RainAndLightningPainter oldDelegate) =>
      oldDelegate.baseColor != baseColor ||
      oldDelegate.specularColor != specularColor ||
      oldDelegate.lightningTint != lightningTint ||
      oldDelegate.hasRainCurtain != hasRainCurtain ||
      oldDelegate.isLightTheme != isLightTheme;
}
