import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';
import 'app_icon.dart';

enum AppButtonVariant {
  primary,
  quiet,
  softPill,
  danger,
}

/// Botao reutilizavel em capsula (raio 999) com alvo minimo de toque >= 48x48 dp,
/// espelhando `.app-button`, `.app-button--primary` e `.app-button--quiet`.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.expanded = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppIconName? icon;
  final bool expanded;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final isDark = context.isDarkMode;
    final disabled = onPressed == null || loading;

    final (bg, fg, border, shadows) = switch (variant) {
      AppButtonVariant.primary => (
          mc.brandPrimary,
          mc.onBrand,
          mc.borderHighlight,
          AppShadows.primaryButton(isDark),
        ),
      AppButtonVariant.quiet => (
          mc.bgCard,
          mc.textPrimary,
          mc.borderHighlight,
          const <BoxShadow>[],
        ),
      AppButtonVariant.softPill => (
          mc.brandSoftBg,
          mc.brandSoftText,
          mc.borderSubtle,
          const <BoxShadow>[],
        ),
      AppButtonVariant.danger => (
          mc.dangerBg,
          mc.dangerText,
          mc.dangerBorder,
          const <BoxShadow>[],
        ),
    };

    final child = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading) ...[
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: fg,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ] else if (icon != null) ...[
          AppIcon(icon!, size: 16, color: fg),
          const SizedBox(width: AppSpacing.xs),
        ],
        Flexible(
          child: Text(
            label,
            style: context.mcText.labelLarge?.copyWith(color: fg),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    return Opacity(
      opacity: disabled ? 0.52 : 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppRadii.pillBorder,
            border: Border.all(color: border),
            boxShadow: disabled ? null : shadows,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: AppRadii.pillBorder,
            child: InkWell(
              borderRadius: AppRadii.pillBorder,
              onTap: disabled ? null : onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
