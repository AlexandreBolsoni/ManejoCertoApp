import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';
import 'app_card.dart';

/// Bloco de esqueleto animado com respeito a `MediaQuery.disableAnimations`.
class AppSkeletonBox extends StatefulWidget {
  const AppSkeletonBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius,
  });

  final double width;
  final double height;
  final BorderRadius? borderRadius;

  @override
  State<AppSkeletonBox> createState() => _AppSkeletonBoxState();
}

class _AppSkeletonBoxState extends State<AppSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppDurations.skeletonShimmer,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      if (_controller.isAnimating) _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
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
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final radius = widget.borderRadius ?? BorderRadius.circular(10);

    if (disableAnimations) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: mc.bgCardSubtle,
          borderRadius: radius,
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        final color = Color.lerp(
          mc.bgCardSubtle,
          mc.bgCardHover,
          t,
        )!;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: radius,
          ),
        );
      },
    );
  }
}

/// Card skeleton padrao para estados de carregamento de clima/mercado/alertas.
class AppSkeletonCard extends StatelessWidget {
  const AppSkeletonCard({
    super.key,
    this.lines = 3,
  });

  final int lines;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carregando conteúdo',
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppSkeletonBox(width: 120, height: 12),
            const SizedBox(height: AppSpacing.sm),
            const AppSkeletonBox(width: 190, height: 24),
            for (var i = 0; i < lines; i++) ...[
              const SizedBox(height: AppSpacing.xs),
              AppSkeletonBox(
                width: i == lines - 1 ? 150 : double.infinity,
                height: 14,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
