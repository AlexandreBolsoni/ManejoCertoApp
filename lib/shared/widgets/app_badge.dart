import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';
import 'app_icon.dart';

enum AppBadgeTone {
  brand,
  warning,
  danger,
  info,
  neutral,
}

/// Pill de status reutilizavel (espelhando `.status-pill` e `.temporal-status-pill`).
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    this.tone = AppBadgeTone.brand,
    this.icon,
  });

  final String label;
  final AppBadgeTone tone;
  final AppIconName? icon;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final (bg, fg) = switch (tone) {
      AppBadgeTone.brand => (mc.brandSoftBg, mc.brandSoftText),
      AppBadgeTone.warning => (mc.alertIconBg, mc.alertWarningText),
      AppBadgeTone.danger => (mc.dangerBg, mc.dangerText),
      AppBadgeTone.info => (mc.infoBg, mc.infoText),
      AppBadgeTone.neutral => (mc.bgCardSubtle, mc.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadii.pillBorder,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            AppIcon(icon!, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.mcText.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
                fontVariations: const [FontVariation('wght', 700)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
