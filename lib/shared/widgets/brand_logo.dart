import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';
import 'app_card.dart';

/// Wordmark oficial portado de `ManejoCerto/public/manejo-certo-logo.svg`.
/// No modo escuro aplica inversao para branco (equivalente a `filter: brightness(0) invert(1)`).
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.height = 30,
  });

  final double height;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return SvgPicture.asset(
      'assets/images/manejo_certo_logo.svg',
      height: height,
      semanticsLabel: 'ManejoCerto',
      colorFilter: mc.invertBrandLogo
          ? const ColorFilter.mode(Colors.white, BlendMode.srcIn)
          : null,
    );
  }
}

/// Tela de carregamento global inspirada em `ManejoCerto/src/core/ui/LoadingScreen.tsx`.
class AppLoadingScreen extends StatefulWidget {
  const AppLoadingScreen({
    super.key,
    this.title = 'Carregando ManejoCerto...',
    this.subtitle = 'Preparando banco local offline e preferências...',
  });

  final String title;
  final String subtitle;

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
      duration: AppDurations.loadingRing,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      if (_controller.isAnimating) _controller.stop();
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
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: mc.bgPage,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(26, 30, 26, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandLogo(height: 34),
                  const SizedBox(height: AppSpacing.lg),
                  if (disableAnimations)
                    Container(
                      width: 44,
                      height: 44,
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: mc.brandSoftBg,
                          width: 3,
                        ),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: mc.brandPrimary,
                        ),
                      ),
                    )
                  else
                    RotationTransition(
                      turns: _controller,
                      child: Container(
                        width: 52,
                        height: 52,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: mc.brandSoftBg,
                            width: 3,
                          ),
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: mc.brandPrimary,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    widget.title,
                    style: context.mcText.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.subtitle,
                    style: context.mcText.bodyMedium,
                    textAlign: TextAlign.center,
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
