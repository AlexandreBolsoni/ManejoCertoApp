import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Mini grafico sparkline verde fiel aos cartoes do Mercado (`Café Arábica`).
class MiniSparkline extends StatelessWidget {
  const MiniSparkline({
    super.key,
    required this.values,
    required this.color,
    this.width = 78,
    this.height = 30,
  });

  final List<double> values;
  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) {
      return SizedBox(width: width, height: height);
    }
    return CustomPaint(
      size: Size(width, height),
      painter: _MiniSparklinePainter(values: values, color: color),
    );
  }
}

class _MiniSparklinePainter extends CustomPainter {
  const _MiniSparklinePainter({
    required this.values,
    required this.color,
  });

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final span = (maxVal - minVal).abs();
    const pad = 4.0;
    final usableW = size.width - pad * 2;
    final usableH = size.height - pad * 2;

    final path = Path();
    Offset? lastPoint;
    for (var i = 0; i < values.length; i++) {
      final t = values.length == 1 ? 0.5 : i / (values.length - 1);
      final normalizedY =
          span < 1e-6 ? 0.5 : (values[i] - minVal) / span;
      final point = Offset(
        pad + t * usableW,
        pad + (1 - normalizedY) * usableH,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
      lastPoint = point;
    }

    final stroke = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, stroke);

    if (lastPoint != null) {
      canvas.drawCircle(lastPoint, 3.2, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _MiniSparklinePainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.values != values;
  }
}
