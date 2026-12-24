import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';
import '../../data/models/market_models.dart';

/// Grafico interativo de 15 dias sem distorcao (equivalente ao `MarketTrendChart`
/// v2.15.0 da web):
/// - Coordenadas 1:1 via `LayoutBuilder` (circulos perfeitos em qualquer largura);
/// - Altura responsiva: `182` (<520), `204` (520-1099), `228` (>=1100);
/// - Eixo Y com folga de 14% (minimo 3% quando plano) e 3 guias horizontais;
/// - Eixo X anti-colisao (4/5/7/9 rotulos conforme largura);
/// - Toque/arraste sincronizado com faixa horizontal de datas.
class MarketTrendChart extends StatefulWidget {
  const MarketTrendChart({
    super.key,
    required this.points,
    required this.accentColor,
    this.isUsd = false,
  });

  final List<MarketChartPoint> points;
  final Color accentColor;
  final bool isUsd;

  @override
  State<MarketTrendChart> createState() => _MarketTrendChartState();
}

class _MarketTrendChartState extends State<MarketTrendChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant MarketTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.points.isEmpty) {
      _selectedIndex = null;
    } else if (_selectedIndex == null ||
        _selectedIndex! >= widget.points.length) {
      _selectedIndex = widget.points.length - 1;
    }
  }

  String _formatAxisValue(double value) {
    if (widget.isUsd) {
      return 'US\$ ${value.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
    }
    if (value < 100) {
      return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
    }
    final rounded = value.round().toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        );
    return 'R\$ $rounded';
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final pts = widget.points;
    if (pts.length < 2) {
      return const SizedBox.shrink();
    }
    final activeIdx =
        (_selectedIndex ?? (pts.length - 1)).clamp(0, pts.length - 1);
    final activePoint = pts[activeIdx];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.max(240.0, constraints.maxWidth);
        final height = width < 520 ? 182.0 : (width < 1100 ? 204.0 : 228.0);

        final rawMin = pts.map((p) => p.value).reduce(math.min);
        final rawMax = pts.map((p) => p.value).reduce(math.max);
        final rawSpan = rawMax - rawMin;
        final padRange = rawSpan.abs() < 1e-6
            ? math.max(rawMax * 0.03, 0.5)
            : rawSpan * 0.14;
        final minY = rawMin - padRange;
        final maxY = rawMax + padRange;
        final midY = (minY + maxY) / 2;

        final maxLabelLen = [
          _formatAxisValue(maxY),
          _formatAxisValue(midY),
          _formatAxisValue(minY),
        ].map((s) => s.length).reduce(math.max);
        final padLeft = math.max(58.0, maxLabelLen * 6.8 + 14.0);
        const padRight = 14.0;
        const padTop = 14.0;
        const padBottom = 28.0;

        void pickIndexFromLocalX(double dx) {
          final plotW = math.max(1.0, width - padLeft - padRight);
          final clamped = ((dx - padLeft) / plotW).clamp(0.0, 1.0);
          final idx = (clamped * (pts.length - 1)).round();
          if (idx != _selectedIndex) {
            setState(() => _selectedIndex = idx);
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  activePoint.label,
                  style: context.mcText.labelMedium?.copyWith(
                    color: mc.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  activePoint.formattedValue,
                  style: context.mcText.titleMedium?.copyWith(
                    color: widget.accentColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => pickIndexFromLocalX(d.localPosition.dx),
              onHorizontalDragUpdate: (d) =>
                  pickIndexFromLocalX(d.localPosition.dx),
              child: CustomPaint(
                size: Size(width, height),
                painter: _TrendChartPainter(
                  points: pts,
                  activeIndex: activeIdx,
                  minY: minY,
                  maxY: maxY,
                  padLeft: padLeft,
                  padRight: padRight,
                  padTop: padTop,
                  padBottom: padBottom,
                  accentColor: widget.accentColor,
                  gridColor: mc.borderSubtle,
                  labelColor: mc.textMuted,
                  formatY: _formatAxisValue,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < pts.length; i++) ...[
                    Material(
                      color: i == activeIdx
                          ? widget.accentColor
                          : mc.bgCardSubtle,
                      borderRadius: AppRadii.pillBorder,
                      child: InkWell(
                        borderRadius: AppRadii.pillBorder,
                        onTap: () => setState(() => _selectedIndex = i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          child: Text(
                            pts[i].label,
                            style: context.mcText.labelSmall?.copyWith(
                              color: i == activeIdx
                                  ? mc.onBrand
                                  : mc.textSecondary,
                              fontWeight: i == activeIdx
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (i < pts.length - 1) const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  const _TrendChartPainter({
    required this.points,
    required this.activeIndex,
    required this.minY,
    required this.maxY,
    required this.padLeft,
    required this.padRight,
    required this.padTop,
    required this.padBottom,
    required this.accentColor,
    required this.gridColor,
    required this.labelColor,
    required this.formatY,
  });

  final List<MarketChartPoint> points;
  final int activeIndex;
  final double minY;
  final double maxY;
  final double padLeft;
  final double padRight;
  final double padTop;
  final double padBottom;
  final Color accentColor;
  final Color gridColor;
  final Color labelColor;
  final String Function(double) formatY;

  @override
  void paint(Canvas canvas, Size size) {
    final plotW = math.max(1.0, size.width - padLeft - padRight);
    final plotH = math.max(1.0, size.height - padTop - padBottom);
    final spanY = math.max(1e-6, maxY - minY);

    Offset pointOffset(int i) {
      final t = points.length == 1 ? 0.5 : i / (points.length - 1);
      final ny = ((points[i].value - minY) / spanY).clamp(0.0, 1.0);
      return Offset(padLeft + t * plotW, padTop + (1 - ny) * plotH);
    }

    // 3 horizontal gridlines + Y labels (max, mid, min)
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;

    for (final ratio in const [0.0, 0.5, 1.0]) {
      final y = padTop + ratio * plotH;
      canvas.drawLine(
        Offset(padLeft, y),
        Offset(size.width - padRight, y),
        gridPaint,
      );
      final val = maxY - ratio * spanY;
      _drawText(
        canvas,
        formatY(val),
        Offset(padLeft - 8, y),
        alignRight: true,
        centerY: true,
      );
    }

    // Area fill gradient
    final linePath = Path();
    final areaPath = Path();
    for (var i = 0; i < points.length; i++) {
      final p = pointOffset(i);
      if (i == 0) {
        linePath.moveTo(p.dx, p.dy);
        areaPath.moveTo(p.dx, padTop + plotH);
        areaPath.lineTo(p.dx, p.dy);
      } else {
        linePath.lineTo(p.dx, p.dy);
        areaPath.lineTo(p.dx, p.dy);
      }
    }
    final last = pointOffset(points.length - 1);
    areaPath.lineTo(last.dx, padTop + plotH);
    areaPath.close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: 0.28),
          accentColor.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(padLeft, padTop, plotW, plotH));
    canvas.drawPath(areaPath, areaPaint);

    // Line stroke (uniform 2.5px)
    final linePaint = Paint()
      ..color = accentColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    // Active dashed vertical guide line + halo + dot
    final active = pointOffset(activeIndex);
    final dashPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.5)
      ..strokeWidth = 1.2;
    var dy = padTop;
    while (dy < padTop + plotH) {
      final next = math.min(dy + 4.0, padTop + plotH);
      canvas.drawLine(Offset(active.dx, dy), Offset(active.dx, next), dashPaint);
      dy += 7.0;
    }
    canvas.drawCircle(
      active,
      9,
      Paint()..color = accentColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(active, 5, Paint()..color = accentColor);

    // Anti-collision X labels (doc v2.15.0 §5.1)
    final maxLabels = size.width < 420
        ? 4
        : (size.width < 680 ? 5 : (size.width < 1000 ? 7 : 9));
    final minGapPx = size.width < 680 ? 48.0 : 62.0;
    final drawnXs = <double>[];
    final step = math.max(1, ((points.length - 1) / (maxLabels - 1)).ceil());

    final candidateIndices = <int>{
      0,
      for (var i = step; i < points.length - 1; i += step) i,
      points.length - 1,
    }.toList()
      ..sort();

    for (final idx in candidateIndices) {
      final px = pointOffset(idx).dx;
      final isEdge = idx == 0 || idx == points.length - 1;
      if (!isEdge && drawnXs.any((x) => (x - px).abs() < minGapPx)) continue;
      if (idx == points.length - 1 &&
          drawnXs.isNotEmpty &&
          (px - drawnXs.last).abs() < 34) {
        continue;
      }
      drawnXs.add(px);
      _drawText(
        canvas,
        points[idx].label,
        Offset(px, padTop + plotH + 10),
        alignRight: idx == points.length - 1 && points.length > 1,
        centerX: idx != 0 && idx != points.length - 1,
      );
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset anchor, {
    bool alignRight = false,
    bool centerX = false,
    bool centerY = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: labelColor,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    final dx = alignRight
        ? anchor.dx - tp.width
        : (centerX ? anchor.dx - tp.width / 2 : anchor.dx);
    final dy = centerY ? anchor.dy - tp.height / 2 : anchor.dy;
    tp.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) {
    return oldDelegate.activeIndex != activeIndex ||
        oldDelegate.points != points ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.labelColor != labelColor;
  }
}
