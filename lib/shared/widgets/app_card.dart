import 'package:flutter/material.dart';

import '../../core/responsive/breakpoints.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';
import '../../core/theme/solar_glass_palette.dart';

/// Card base fiel a `.glass-widget` de `08-sistema-visual-design-system-e-telas.md`
/// (§3.3 e §6): zero `BackdropFilter` em cards rolaveis (performance mobile).
/// Adapta automaticamente cor e borda translucida conforme `SolarAtmosphereScope`.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.highlighted = false,
    this.subtle = false,
    this.onTap,
    this.borderRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool highlighted;
  final bool subtle;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final glass = SolarAtmosphereScope.maybeOf(context)?.palette;
    final isCompact = AppBreakpoints.of(context).isCompact;
    final radius = borderRadius ??
        (isCompact ? AppRadii.cardCompactBorder : AppRadii.cardBorder);
    final effectivePadding = padding ??
        EdgeInsets.symmetric(
          horizontal: isCompact ? 14 : AppSpacing.cardPadRegular,
          vertical: isCompact ? 14 : 18,
        );

    final fillColor = subtle
        ? (glass?.cardSubtleBg ?? mc.bgCardSubtle)
        : (glass?.cardBg ?? mc.bgCard);
    final borderColor = highlighted
        ? mc.borderHighlight
        : (glass?.cardBorder ?? mc.borderSubtle);

    final decoration = BoxDecoration(
      color: fillColor,
      borderRadius: radius,
      border: Border.all(color: borderColor),
      boxShadow: subtle ? null : mc.cardShadows,
    );
    final animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppDurations.themeTransition;

    if (onTap == null) {
      return AnimatedContainer(
        duration: animDuration,
        curve: Curves.easeInOut,
        decoration: decoration,
        padding: effectivePadding,
        child: child,
      );
    }

    return AnimatedContainer(
      duration: animDuration,
      curve: Curves.easeInOut,
      decoration: decoration,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: effectivePadding,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Cabecalho uppercase discreto usado no topo de cards (`.glass-widget-topline`).
class AppCardTopline extends StatelessWidget {
  const AppCardTopline({
    super.key,
    required this.label,
    this.leading,
    this.trailing,
  });

  final String label;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Row(
      children: [
        if (leading != null) ...[
          IconTheme(
            data: IconThemeData(color: mc.brandPrimary, size: 16),
            child: leading!,
          ),
          const SizedBox(width: 7),
        ],
        Expanded(
          child: Text(
            label.toUpperCase(),
            style: context.mcText.labelMedium?.copyWith(
              color: mc.textSecondary,
              letterSpacing: 0.65,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          Flexible(child: trailing!),
        ],
      ],
    );
  }
}
