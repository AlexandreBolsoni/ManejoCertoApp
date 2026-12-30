import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';

/// Barra `.irrigation-zone-timeline` da Biblia Visual (§8.2):
/// mostra o trilho 0h–24h, 1 ou 2 janelas destacadas, marcador "Agora" e ticks.
class IrrigationZoneTimeline extends StatelessWidget {
  const IrrigationZoneTimeline({
    super.key,
    required this.startHour,
    required this.endHour,
    this.nowHour,
    this.highlightColor,
    this.secondaryStartHour,
    this.secondaryEndHour,
    this.secondaryColor,
    this.isPrimaryDimmed = false,
  });

  final double startHour;
  final double endHour;
  final double? nowHour;
  final Color? highlightColor;
  final double? secondaryStartHour;
  final double? secondaryEndHour;
  final Color? secondaryColor;
  final bool isPrimaryDimmed;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final activeColor = highlightColor ?? mc.brandPrimary;
    final leftFrac = (startHour / 24.0).clamp(0.0, 1.0);
    final rightFrac = (endHour / 24.0).clamp(leftFrac + 0.04, 1.0);
    final secLeftFrac = secondaryStartHour != null
        ? (secondaryStartHour! / 24.0).clamp(0.0, 1.0)
        : null;
    final secRightFrac = (secLeftFrac != null && secondaryEndHour != null)
        ? (secondaryEndHour! / 24.0).clamp(secLeftFrac + 0.04, 1.0)
        : null;
    final nowFrac = nowHour != null ? (nowHour! / 24.0).clamp(0.0, 1.0) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 20,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: mc.bgCardSubtle,
                      borderRadius: AppRadii.pillBorder,
                      border: Border.all(
                        color: mc.borderSubtle.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  Positioned(
                    left: w * leftFrac,
                    width: math.max(14, w * (rightFrac - leftFrac)),
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color: isPrimaryDimmed
                            ? activeColor.withValues(alpha: 0.34)
                            : activeColor,
                        borderRadius: AppRadii.pillBorder,
                        boxShadow: isPrimaryDimmed
                            ? null
                            : [
                                BoxShadow(
                                  color: activeColor.withValues(alpha: 0.36),
                                  blurRadius: 8,
                                  spreadRadius: 0.5,
                                ),
                              ],
                      ),
                    ),
                  ),
                  if (secLeftFrac != null && secRightFrac != null)
                    Positioned(
                      left: w * secLeftFrac,
                      width: math.max(14, w * (secRightFrac - secLeftFrac)),
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: secondaryColor ?? mc.brandPrimary,
                          borderRadius: AppRadii.pillBorder,
                          boxShadow: [
                            BoxShadow(
                              color: (secondaryColor ?? mc.brandPrimary)
                                  .withValues(alpha: 0.32),
                              blurRadius: 8,
                              spreadRadius: 0.5,
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (nowFrac != null)
                    Positioned(
                      left: (w * nowFrac - 6).clamp(0.0, math.max(0.0, w - 12)),
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: context.isDarkMode ? Colors.white : mc.bgCardStrong,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: activeColor,
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 3,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 5),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final label in const ['00h', '06h', '12h', '18h', '24h'])
              Text(
                label,
                style: context.mcText.labelSmall?.copyWith(
                  fontSize: 11,
                  color: mc.textSecondary,
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Capsula vitral simetrica `.hourly-slot__rain-split` (§8.2):
/// `1fr 1px 1fr`, sem borda, texto branco neutro com `%` a esquerda e `mm` a direita.
class HourlyRainSplitPill extends StatelessWidget {
  const HourlyRainSplitPill({
    super.key,
    required this.rainProbPct,
    required this.rainMm,
  });

  final int? rainProbPct;
  final double rainMm;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final mmLabel = rainMm >= 0.1
        ? rainMm.toStringAsFixed(rainMm >= 10 ? 0 : 1).replaceAll('.', ',')
        : '0';
    final bg = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFF0F172A).withValues(alpha: 0.07);
    final divider = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : const Color(0xFF0F172A).withValues(alpha: 0.14);
    final fg = isDark ? Colors.white : const Color(0xFF0F172A);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              rainProbPct == null ? '–' : '$rainProbPct%',
              textAlign: TextAlign.center,
              maxLines: 1,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: fg,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Container(width: 1, height: 10, color: divider),
          Expanded(
            child: Text(
              mmLabel,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: fg,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Curva continua verde (`--agro-lime -> --agro-emerald`) sobre o carrossel 24h (§8.2).
class HourlyCurveChart extends StatelessWidget {
  const HourlyCurveChart({
    super.key,
    required this.temperatures,
    this.height = 42,
  });

  final List<double> temperatures;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (temperatures.length < 2) return SizedBox(height: height);
    final mc = context.mcColors;
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _HourlyCurvePainter(
          temperatures: temperatures,
          startColor: mc.brandPrimary,
          endColor: mc.brandPrimaryHover,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _HourlyCurvePainter extends CustomPainter {
  const _HourlyCurvePainter({
    required this.temperatures,
    required this.startColor,
    required this.endColor,
  });

  final List<double> temperatures;
  final Color startColor;
  final Color endColor;

  @override
  void paint(Canvas canvas, Size size) {
    var minV = temperatures.first;
    var maxV = temperatures.first;
    for (final v in temperatures) {
      if (v < minV) minV = v;
      if (v > maxV) maxV = v;
    }
    final span = math.max(1.0, maxV - minV);
    final padY = size.height * 0.16;
    final usableH = size.height - padY * 2;
    final stepX = size.width / (temperatures.length - 1);

    final path = Path();
    for (var i = 0; i < temperatures.length; i++) {
      final x = i * stepX;
      final norm = (temperatures[i] - minV) / span;
      final y = size.height - padY - norm * usableH;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        final prevX = (i - 1) * stepX;
        final prevNorm = (temperatures[i - 1] - minV) / span;
        final prevY = size.height - padY - prevNorm * usableH;
        final midX = (prevX + x) / 2;
        path.cubicTo(midX, prevY, midX, y, x, y);
      }
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          startColor.withValues(alpha: 0.24),
          startColor.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [startColor, endColor],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _HourlyCurvePainter oldDelegate) =>
      oldDelegate.temperatures != temperatures ||
      oldDelegate.startColor != startColor ||
      oldDelegate.endColor != endColor;
}

/// Bussola de vento fiel ao `WindCompassDial` SVG `120×120` da web (`TodayPage.tsx:63-160`):
/// 36 ticks a cada 10°, cardeais N/L/S/O sempre retos no anel interno,
/// seta aerodinamica na orbita externa e disco central opaco com velocidade e unidade.
class WindCompassDial extends StatelessWidget {
  const WindCompassDial({
    super.key,
    required this.directionDeg,
    required this.cardinal,
    this.speedLabel,
    this.unitLabel = 'km/h',
    this.deviceHeadingDeg = 0.0,
    this.isLiveHeading = false,
    this.size = 112,
  });

  final int directionDeg;
  final String cardinal;
  final String? speedLabel;
  final String unitLabel;
  final double deviceHeadingDeg;
  final bool isLiveHeading;
  final double size;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final isDark = context.isDarkMode;
    final centerPrimary = speedLabel ?? cardinal;
    final centerSub = speedLabel != null ? unitLabel : '$directionDeg°';

    return Semantics(
      image: true,
      label: speedLabel != null
          ? 'Bússola do vento em $directionDeg graus ($cardinal), $speedLabel $unitLabel'
              '${isLiveHeading ? ', apontando aparelho para ${deviceHeadingDeg.round()} graus' : ''}'
          : 'Bússola do vento apontando para $directionDeg graus ($cardinal)',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _WindCompassPainter(
            directionDeg: directionDeg,
            deviceHeadingDeg: isLiveHeading ? deviceHeadingDeg : 0.0,
            isLiveHeading: isLiveHeading,
            ringBgColor: isDark
                ? Colors.white.withValues(alpha: 0.045)
                : const Color(0xFF0F172A).withValues(alpha: 0.04),
            ringColor: isDark
                ? Colors.white.withValues(alpha: 0.16)
                : const Color(0xFF0F172A).withValues(alpha: 0.16),
            tickColor: isDark
                ? Colors.white.withValues(alpha: 0.22)
                : const Color(0xFF0F172A).withValues(alpha: 0.22),
            accentColor: mc.brandPrimary,
            accentEndColor: mc.brandPrimaryHover,
            labelColor: mc.textSecondary,
            discColor: mc.bgCardStrong,
            discBorderColor: isDark
                ? Colors.white.withValues(alpha: 0.14)
                : const Color(0xFF0F172A).withValues(alpha: 0.12),
            axisColor: mc.brandPrimary.withValues(alpha: isDark ? 0.42 : 0.34),
          ),
          child: Center(
            child: SizedBox(
              width: size * 0.34,
              height: size * 0.34,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      centerPrimary,
                      maxLines: 1,
                      style: context.mcText.titleMedium?.copyWith(
                        color: mc.textPrimary,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      centerSub,
                      maxLines: 1,
                      style: context.mcText.labelSmall?.copyWith(
                        fontSize: 9.5,
                        color: mc.textMuted,
                        fontWeight: FontWeight.w600,
                        height: 1.0,
                      ),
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

class _WindCompassPainter extends CustomPainter {
  const _WindCompassPainter({
    required this.directionDeg,
    required this.deviceHeadingDeg,
    required this.isLiveHeading,
    required this.ringBgColor,
    required this.ringColor,
    required this.tickColor,
    required this.accentColor,
    required this.accentEndColor,
    required this.labelColor,
    required this.discColor,
    required this.discBorderColor,
    required this.axisColor,
  });

  final int directionDeg;
  final double deviceHeadingDeg;
  final bool isLiveHeading;
  final Color ringBgColor;
  final Color ringColor;
  final Color tickColor;
  final Color accentColor;
  final Color accentEndColor;
  final Color labelColor;
  final Color discColor;
  final Color discBorderColor;
  final Color axisColor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / (isLiveHeading ? 128.0 : 120.0);
    final center = Offset(size.width / 2, size.height / 2);
    final headingRad = isLiveHeading
        ? -(((deviceHeadingDeg % 360.0) + 360.0) % 360.0) * math.pi / 180.0
        : 0.0;

    // Fundo sutil e anel externo (`r=56` / `r=54` no viewBox 120x120)
    canvas.drawCircle(center, 55.5 * s, Paint()..color = ringBgColor);
    canvas.drawCircle(
      center,
      54 * s,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 * s
        ..color = ringColor,
    );

    // Rosa dos ventos + seta giram juntos pelo oposto do heading do aparelho
    // para que N/L/S/O e a direcao do vento apontem ao mundo real.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(headingRad);

    // 36 graduacoes a cada 10° (cardinal / major / minor)
    for (var deg = 0; deg < 360; deg += 10) {
      final isCardinal = deg % 90 == 0;
      final isMajor = deg % 30 == 0;
      final rad = (deg - 90) * math.pi / 180.0;
      final outer = (isCardinal ? 54.5 : (isMajor ? 53.0 : 51.5)) * s;
      final inner = 48.0 * s;
      canvas.drawLine(
        Offset(math.cos(rad) * inner, math.sin(rad) * inner),
        Offset(math.cos(rad) * outer, math.sin(rad) * outer),
        Paint()
          ..strokeWidth = (isCardinal ? 1.8 : (isMajor ? 1.3 : 0.9)) * s
          ..strokeCap = StrokeCap.round
          ..color = isCardinal ? accentColor.withValues(alpha: 0.72) : tickColor,
      );
    }

    // Cardeais sempre eretos (contra-rotacionados pelo heading do aparelho)
    const cardinals = [
      ('N', -math.pi / 2),
      ('L', 0.0),
      ('S', math.pi / 2),
      ('O', math.pi),
    ];
    final cardinalRadius = 33.5 * s;
    for (final (label, angle) in cardinals) {
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontSize: math.max(9.0, 10.5 * s),
            fontWeight: FontWeight.w800,
            color: label == 'N' ? accentColor : labelColor,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final lx = math.cos(angle) * cardinalRadius;
      final ly = math.sin(angle) * cardinalRadius;
      canvas.save();
      canvas.translate(lx, ly);
      canvas.rotate(-headingRad);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // Grupo rotativo 360° da seta direcional na orbita externa (desenhado atras do disco)
    final normalizedAngle = ((directionDeg % 360) + 360) % 360;
    canvas.save();
    canvas.rotate(normalizedAngle * math.pi / 180.0);

    // Haste de eixo sutil atras do disco central
    canvas.drawLine(
      Offset(0, -45.5 * s),
      Offset(0, 46.5 * s),
      Paint()
        ..strokeWidth = 1.6 * s
        ..strokeCap = StrokeCap.round
        ..color = axisColor,
    );

    // Seta aerodinamica nitida no anel externo (ponta fora dos cardeais N/L/S/O)
    final arrowPath = Path()
      ..moveTo(0, -56.5 * s)
      ..lineTo(6.2 * s, -43.5 * s)
      ..lineTo(0, -46.5 * s)
      ..lineTo(-6.2 * s, -43.5 * s)
      ..close();
    canvas.drawPath(
      arrowPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [accentColor, accentEndColor],
        ).createShader(Rect.fromLTRB(-6.5 * s, -57 * s, 6.5 * s, -43 * s)),
    );

    // Marcador circular de cauda oposto (origem do vento)
    canvas.drawCircle(
      Offset(0, 49.0 * s),
      3.1 * s,
      Paint()..color = accentColor.withValues(alpha: 0.78),
    );
    canvas.drawCircle(
      Offset(0, 49.0 * s),
      3.1 * s,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * s
        ..color = discColor,
    );
    canvas.restore(); // seta
    canvas.restore(); // rosa dos ventos

    // Marcador fixo no topo (12h) indicando para onde o celular aponta (modo Ao vivo)
    if (isLiveHeading) {
      final lubber = Path()
        ..moveTo(center.dx, center.dy - 58.8 * s)
        ..lineTo(center.dx - 4.0 * s, center.dy - 63.5 * s)
        ..lineTo(center.dx + 4.0 * s, center.dy - 63.5 * s)
        ..close();
      canvas.drawPath(lubber, Paint()..color = accentColor);
    }

    // Disco central opaco fixo (nunca deixa a haste cruzar o texto)
    canvas.drawCircle(center, 22.8 * s, Paint()..color = discColor);
    canvas.drawCircle(
      center,
      22.8 * s,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * s
        ..color = discBorderColor,
    );
  }

  @override
  bool shouldRepaint(covariant _WindCompassPainter oldDelegate) =>
      oldDelegate.directionDeg != directionDeg ||
      (oldDelegate.deviceHeadingDeg - deviceHeadingDeg).abs() > 0.2 ||
      oldDelegate.isLiveHeading != isLiveHeading ||
      oldDelegate.ringBgColor != ringBgColor ||
      oldDelegate.ringColor != ringColor ||
      oldDelegate.tickColor != tickColor ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.accentEndColor != accentEndColor ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.discColor != discColor ||
      oldDelegate.discBorderColor != discBorderColor ||
      oldDelegate.axisColor != axisColor;
}

/// Arco circular `.circular-gauge` para Umidade / Pressao (§8.2).
class CircularMetricGauge extends StatelessWidget {
  const CircularMetricGauge({
    super.key,
    required this.fraction,
    required this.valueLabel,
    required this.unitLabel,
    required this.accentColor,
    this.size = 78,
  });

  final double fraction;
  final String valueLabel;
  final String unitLabel;
  final Color accentColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CircularGaugePainter(
          fraction: fraction.clamp(0.0, 1.0),
          trackColor: mc.bgCardSubtle,
          accentColor: accentColor,
        ),
        child: Center(
          child: SizedBox(
            width: size * 0.62,
            height: size * 0.62,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    valueLabel,
                    maxLines: 1,
                    style: context.mcText.titleMedium?.copyWith(
                      color: mc.textPrimary,
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    unitLabel,
                    maxLines: 1,
                    style: context.mcText.labelSmall?.copyWith(
                      fontSize: 10,
                      color: mc.textMuted,
                      height: 1.05,
                    ),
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

class _CircularGaugePainter extends CustomPainter {
  const _CircularGaugePainter({
    required this.fraction,
    required this.trackColor,
    required this.accentColor,
  });

  final double fraction;
  final Color trackColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(5, 5, size.width - 10, size.height - 10);
    const startAngle = math.pi * 0.75;
    const sweepFull = math.pi * 1.5;

    canvas.drawArc(
      rect,
      startAngle,
      sweepFull,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round
        ..color = trackColor,
    );
    canvas.drawArc(
      rect,
      startAngle,
      sweepFull * fraction,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round
        ..color = accentColor,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularGaugePainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.accentColor != accentColor;
}

/// Barra espectro `.uv-spectrum-bar` com marcador `__dot` (§8.2).
class UvSpectrumBar extends StatelessWidget {
  const UvSpectrumBar({super.key, required this.uvIndex});

  final int uvIndex;

  @override
  Widget build(BuildContext context) {
    final frac = (uvIndex / 11.0).clamp(0.0, 1.0);
    return SizedBox(
      height: 16,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          return Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 7,
                decoration: BoxDecoration(
                  borderRadius: AppRadii.pillBorder,
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF22C55E),
                      Color(0xFFFACC15),
                      Color(0xFFF97316),
                      Color(0xFFDC2626),
                      Color(0xFF9333EA),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: (w * frac - 6).clamp(0.0, math.max(0.0, w - 12)),
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.black54, width: 1.5),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Esfera lunar `.moon-sphere` calculada pela idade sinodica real (§8.2).
class MoonPhaseWidget extends StatelessWidget {
  const MoonPhaseWidget({super.key, required this.dateUtc, this.size = 76});

  final DateTime dateUtc;
  final double size;

  static ({double illuminationPct, String label, double phaseFraction})
      computePhase(DateTime dateUtc) {
    // Referencia astronomica simples: Lua Nova em 2000-01-06 18:14 UTC.
    final ref = DateTime.utc(2000, 1, 6, 18, 14);
    const synodicDays = 29.53058867;
    final days = dateUtc.difference(ref).inSeconds / 86400.0;
    final frac = ((days % synodicDays) + synodicDays) % synodicDays / synodicDays;
    final illum = (1 - math.cos(frac * 2 * math.pi)) / 2 * 100.0;
    final label = frac < 0.06 || frac > 0.94
        ? 'Lua Nova'
        : frac < 0.22
            ? 'Crescente côncava'
            : frac < 0.30
                ? 'Quarto Crescente'
                : frac < 0.46
                    ? 'Crescente gibosa'
                    : frac < 0.56
                        ? 'Lua Cheia'
                        : frac < 0.72
                            ? 'Minguante gibosa'
                            : frac < 0.80
                                ? 'Quarto Minguante'
                                : 'Minguante côncava';
    return (illuminationPct: illum, label: label, phaseFraction: frac);
  }

  /// Constroi o contorno exato da regiao iluminada da Lua por projecao eliptica
  /// do terminador (`phaseFraction`: 0 = Nova, 0.25 = Quarto Cresc., 0.5 = Cheia,
  /// 0.75 = Quarto Ming.).
  static Path buildLitPath(Offset center, double radius, double phaseFraction) {
    final norm = ((phaseFraction % 1.0) + 1.0) % 1.0;
    final cosPhase = math.cos(norm * 2 * math.pi);
    final circleRect = Rect.fromCircle(center: center, radius: radius);

    if (cosPhase <= -0.995) {
      return Path()..addOval(circleRect);
    }
    if (cosPhase >= 0.995) {
      return Path();
    }

    final rx = radius * cosPhase.abs();
    final termRect = Rect.fromCenter(
      center: center,
      width: rx * 2,
      height: radius * 2,
    );
    final isWaxing = norm <= 0.5;
    final path = Path();

    if (isWaxing) {
      // Lado direito iluminado
      path
        ..moveTo(center.dx, center.dy - radius)
        ..arcTo(circleRect, -math.pi / 2, math.pi, false);
      if (rx < 0.4) {
        path.lineTo(center.dx, center.dy - radius);
      } else {
        path.arcTo(
          termRect,
          math.pi / 2,
          cosPhase < 0 ? math.pi : -math.pi,
          false,
        );
      }
    } else {
      // Lado esquerdo iluminado
      path
        ..moveTo(center.dx, center.dy + radius)
        ..arcTo(circleRect, math.pi / 2, math.pi, false);
      if (rx < 0.4) {
        path.lineTo(center.dx, center.dy + radius);
      } else {
        path.arcTo(
          termRect,
          -math.pi / 2,
          cosPhase < 0 ? math.pi : -math.pi,
          false,
        );
      }
    }
    path.close();
    return path;
  }

  @override
  Widget build(BuildContext context) {
    final info = computePhase(dateUtc);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MoonSpherePainter(phaseFraction: info.phaseFraction),
      ),
    );
  }
}

class _MoonSpherePainter extends CustomPainter {
  const _MoonSpherePainter({required this.phaseFraction});

  final double phaseFraction;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2 - 2;
    final center = Offset(size.width / 2, size.height / 2);
    final circleRect = Rect.fromCircle(center: center, radius: r);
    final circlePath = Path()..addOval(circleRect);

    canvas.save();
    canvas.clipPath(circlePath);
    // Base sombria da Lua (lado nao iluminado)
    canvas.drawCircle(
      center,
      r,
      Paint()..color = const Color(0xFF0F172A),
    );

    // Regiao iluminada analitica exata
    final litPath = MoonPhaseWidget.buildLitPath(center, r, phaseFraction);
    if (!litPath.getBounds().isEmpty) {
      canvas.save();
      canvas.clipPath(litPath);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.25, -0.25),
            colors: [Color(0xFFF8FAFC), Color(0xFFCBD5E1), Color(0xFF94A3B8)],
          ).createShader(circleRect),
      );
      // Crateras discretas sobre a face iluminada
      final craterPaint = Paint()..color = const Color(0x28475569);
      canvas.drawCircle(center + Offset(-r * 0.25, -r * 0.15), r * 0.16, craterPaint);
      canvas.drawCircle(center + Offset(r * 0.22, r * 0.12), r * 0.12, craterPaint);
      canvas.drawCircle(center + Offset(-r * 0.08, r * 0.34), r * 0.09, craterPaint);
      canvas.restore();
    }
    canvas.restore();

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.24),
    );
  }

  @override
  bool shouldRepaint(covariant _MoonSpherePainter oldDelegate) =>
      oldDelegate.phaseFraction != phaseFraction;
}
