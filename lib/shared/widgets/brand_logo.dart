import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';
import '../../core/theme/solar_cycle.dart';

/// Wordmark oficial portado de `ManejoCerto/public/manejo-certo-logo.svg`.
/// No modo escuro aplica inversao para branco (equivalente a `filter: brightness(0) invert(1)`).
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.height = 30,
    this.forceWhite = false,
  });

  final double height;
  final bool forceWhite;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return SvgPicture.asset(
      'assets/images/manejo_certo_logo.svg',
      height: height,
      semanticsLabel: 'ManejoCerto',
      colorFilter: (forceWhite || mc.invertBrandLogo)
          ? const ColorFilter.mode(Colors.white, BlendMode.srcIn)
          : null,
    );
  }
}

/// Tela de abertura / carregamento com identidade visual Manejo Certo + fase solar.
///
/// Substitui flashes de transicao durante a hidratacao de sessao local/Firebase
/// e respeita `MediaQuery.disableAnimationsOf(context)` (WCAG).
class AppLoadingScreen extends StatefulWidget {
  const AppLoadingScreen({
    super.key,
    this.title = 'Carregando ManejoCerto...',
    this.subtitle = 'Preparando banco local offline e sua propriedade...',
    this.solarPhase = SolarPhase.day,
  });

  final String title;
  final String subtitle;
  final SolarPhase solarPhase;

  @override
  State<AppLoadingScreen> createState() => _AppLoadingScreenState();
}

class _AppLoadingScreenState extends State<AppLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 0.25;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark ||
        widget.solarPhase == SolarPhase.night;
    final skyColors = switch (widget.solarPhase) {
      SolarPhase.dawn => const [
          Color(0xFF1D3466),
          Color(0xFF6B4769),
          Color(0xFFC97E4D),
        ],
      SolarPhase.dusk => const [
          Color(0xFF212456),
          Color(0xFF833D52),
          Color(0xFFD6723E),
        ],
      SolarPhase.night => const [
          Color(0xFF060D1E),
          Color(0xFF0E1D3A),
          Color(0xFF162C52),
        ],
      SolarPhase.day => isDark
          ? const [Color(0xFF0A1628), Color(0xFF13294B), Color(0xFF1B3B6B)]
          : const [Color(0xFF0E4EA8), Color(0xFF2074D2), Color(0xFF56A9EE)],
    };

    return Scaffold(
      backgroundColor: skyColors.first,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: skyColors,
            stops: const [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final pulse = 0.5 +
                            0.5 * math.sin(_controller.value * math.pi * 2);
                        return SizedBox(
                          width: 112,
                          height: 112,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 92 + pulse * 14,
                                height: 92 + pulse * 14,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF22C55E)
                                      .withValues(alpha: 0.16 + pulse * 0.12),
                                ),
                              ),
                              CustomPaint(
                                size: const Size(100, 100),
                                painter: _LoadingArcPainter(
                                  progress: _controller.value,
                                  arcColor: const Color(0xFF4ADE80),
                                  trackColor:
                                      Colors.white.withValues(alpha: 0.24),
                                ),
                              ),
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF0A1424)
                                      .withValues(alpha: 0.78),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.28),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.eco_rounded,
                                  size: 36,
                                  color: Color(0xFF4ADE80),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    const BrandLogo(height: 30, forceWhite: true),
                    const SizedBox(height: 14),
                    Text(
                      widget.title,
                      style: context.mcText.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.subtitle,
                      style: context.mcText.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Card animado de carregamento inicial da previsao no painel Hoje.
class AppWeatherLoadingCard extends StatefulWidget {
  const AppWeatherLoadingCard({
    super.key,
    required this.locationLabel,
  });

  final String locationLabel;

  @override
  State<AppWeatherLoadingCard> createState() => _AppWeatherLoadingCardState();
}

class _AppWeatherLoadingCardState extends State<AppWeatherLoadingCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 0.25;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
      decoration: BoxDecoration(
        color: mc.bgCard,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: mc.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                size: const Size(48, 48),
                painter: _LoadingArcPainter(
                  progress: _controller.value,
                  arcColor: mc.brandPrimary,
                  trackColor: mc.borderSubtle,
                  strokeWidth: 3.4,
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Text(
            'Sincronizando ${widget.locationLabel}',
            textAlign: TextAlign.center,
            style: context.mcText.titleMedium?.copyWith(
              color: mc.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Buscando previsão horária, 7 dias, alertas oficiais e janelas de manejo...',
            textAlign: TextAlign.center,
            style: context.mcText.bodySmall?.copyWith(
              color: mc.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingArcPainter extends CustomPainter {
  const _LoadingArcPainter({
    required this.progress,
    required this.arcColor,
    required this.trackColor,
    this.strokeWidth = 3.0,
  });

  final double progress;
  final Color arcColor;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
    final startAngle = progress * math.pi * 2 - math.pi / 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      math.pi * 1.15,
      false,
      Paint()
        ..color = arcColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _LoadingArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.arcColor != arcColor ||
      oldDelegate.trackColor != trackColor;
}
