import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';
import '../../core/theme/solar_glass_palette.dart';
import 'app_badge.dart';
import 'app_button.dart';
import 'app_icon.dart';

/// Card bloqueado com borda tracejada fiel as capturas oficiais de `Hoje`,
/// `Radar` e `Localizacoes` (`LockedFeatureCard.tsx`).
class LockedFeatureCard extends StatelessWidget {
  const LockedFeatureCard({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.primaryIcon = AppIconName.location,
    this.secondaryLabel,
    this.onSecondary,
    this.eyebrowIcon = AppIconName.shield,
    this.badgeLabel = 'Bloqueado',
  });

  final String eyebrow;
  final String title;
  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final AppIconName primaryIcon;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final AppIconName eyebrowIcon;
  final String badgeLabel;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final glass = SolarAtmosphereScope.maybeOf(context)?.palette;
    final isDark = context.isDarkMode;
    final radius = BorderRadius.circular(22);

    return CustomPaint(
      painter: _DashedRoundedBorderPainter(
        color: isDark
            ? Colors.white.withValues(alpha: 0.22)
            : mc.borderSubtle,
        radius: 22,
      ),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: glass?.cardBg ?? mc.bgCard,
          borderRadius: radius,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AppIcon(eyebrowIcon, size: 14, color: mc.brandSoftText),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    eyebrow.toUpperCase(),
                    style: context.mcText.labelSmall?.copyWith(
                      color: mc.textSecondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                AppStatusBadge(
                  label: badgeLabel,
                  tone: AppBadgeTone.warning,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: mc.brandSoftBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: AppIcon(
                    AppIconName.shield,
                    size: 20,
                    color: mc.brandSoftText,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: context.mcText.titleLarge?.copyWith(
                          color: mc.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        message,
                        style: context.mcText.bodyMedium?.copyWith(
                          color: mc.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                AppButton(
                  label: primaryLabel,
                  icon: primaryIcon,
                  onPressed: onPrimary,
                ),
                if (secondaryLabel != null && onSecondary != null)
                  AppButton(
                    label: secondaryLabel!,
                    variant: AppButtonVariant.quiet,
                    onPressed: onSecondary,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedRoundedBorderPainter extends CustomPainter {
  const _DashedRoundedBorderPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dashLength = 5.0;
    const gapLength = 4.0;

    for (final PathMetric metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
