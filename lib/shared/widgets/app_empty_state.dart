import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_icon.dart';

/// Estado vazio / erro / indisponibilidade sem valores ficticios.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.actionVariant = AppButtonVariant.primary,
    this.badge,
  });

  final AppIconName icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final AppButtonVariant actionVariant;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return AppCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconBadge(
            icon: icon,
            size: 52,
            iconSize: 24,
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          if (badge != null) ...[
            const SizedBox(height: AppSpacing.sm),
            badge!,
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: context.mcText.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Text(
              message,
              style: context.mcText.bodyMedium?.copyWith(color: mc.textSecondary),
              textAlign: TextAlign.center,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: actionLabel!,
              onPressed: onAction,
              variant: actionVariant,
            ),
          ],
        ],
      ),
    );
  }
}
