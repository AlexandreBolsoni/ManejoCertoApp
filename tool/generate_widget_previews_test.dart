import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Gera 7 PNGs de preview de alta nitidez (identidade OS-2026-02) em
/// `android/app/src/main/res/drawable-nodpi/widget_preview_*.png` para que o
/// seletor de widgets do Xiaomi MIUI/HyperOS e launchers Android exibam a
/// simulacao real dos dados em vez de apenas o icone do aplicativo.
void main() {
  test('render 7 Android widget picker preview PNGs', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dmFont = FontLoader('DMSansPreview')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            await File('assets/fonts/DMSans-Variable.ttf').readAsBytes(),
          ),
        ),
      );
    await dmFont.load();

    final outDir = Directory(
      'android/app/src/main/res/drawable-nodpi',
    );
    if (!outDir.existsSync()) {
      outDir.createSync(recursive: true);
    }

    final bgCloudSun = await _loadBgImage('android/app/src/main/res/drawable-nodpi/widget_bg_atmo_cloud_sun.png');
    final bgSun = await _loadBgImage('android/app/src/main/res/drawable-nodpi/widget_bg_atmo_sun.png');
    final bgDusk = await _loadBgImage('android/app/src/main/res/drawable-nodpi/widget_bg_atmo_dusk.png');
    final bgRain = await _loadBgImage('android/app/src/main/res/drawable-nodpi/widget_bg_atmo_rain.png');

    await _savePng(
      File('${outDir.path}/widget_preview_compact.png'),
      360,
      360,
      (c, s) => _paintCompact2x2(c, s, bgCloudSun),
    );
    await _savePng(
      File('${outDir.path}/widget_preview_expanded.png'),
      640,
      300,
      (c, s) => _paintExpanded4x2(c, s, bgSun),
    );
    await _savePng(
      File('${outDir.path}/widget_preview_wide.png'),
      760,
      300,
      (c, s) => _paintWide5x2(c, s, bgDusk),
    );
    await _savePng(
      File('${outDir.path}/widget_preview_large.png'),
      640,
      460,
      (c, s) => _paintLarge4x3(c, s, bgCloudSun),
    );
    await _savePng(
      File('${outDir.path}/widget_preview_carousel.png'),
      640,
      340,
      (c, s) => _paintCarousel4x2(c, s, bgCloudSun),
    );
    await _savePng(
      File('${outDir.path}/widget_preview_hourly.png'),
      640,
      280,
      (c, s) => _paintHourly4x2(c, s, bgRain),
    );
    await _savePng(
      File('${outDir.path}/widget_preview_market.png'),
      640,
      280,
      _paintMarket4x2,
    );

    bgCloudSun.dispose();
    bgSun.dispose();
    bgDusk.dispose();
    bgRain.dispose();
  });
}

Future<ui.Image> _loadBgImage(String path) async {
  final bytes = await File(path).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  return frame.image;
}

void _drawRealAtmoBase(Canvas c, Size s, ui.Image bg) {
  final rrect = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(36));
  c.save();
  c.clipRRect(rrect);

  final srcRatio = bg.width / bg.height;
  final dstRatio = s.width / s.height;
  Rect src;
  if (srcRatio > dstRatio) {
    final cropW = bg.height * dstRatio;
    src = Rect.fromLTWH((bg.width - cropW) / 2, 0, cropW, bg.height.toDouble());
  } else {
    final cropH = bg.width / dstRatio;
    src = Rect.fromLTWH(0, (bg.height - cropH) / 2, bg.width.toDouble(), cropH);
  }
  c.drawImageRect(bg, src, Offset.zero & s, Paint()..filterQuality = FilterQuality.high);
  c.restore();

  c.drawRRect(
    rrect.deflate(1),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: 0.30),
  );
}

Future<void> _savePng(
  File file,
  int w,
  int h,
  void Function(Canvas c, Size s) painter,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
  painter(canvas, Size(w.toDouble(), h.toDouble()));
  final picture = recorder.endRecording();
  final img = await picture.toImage(w, h);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  await file.writeAsBytes(bytes!.buffer.asUint8List(), flush: true);
  img.dispose();
}

void _drawSceneBase(
  Canvas c,
  Size s, {
  required List<Color> skyColors,
  bool sun = false,
  bool clouds = true,
  bool market = false,
}) {
  final rrect = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(36));
  c.save();
  c.clipRRect(rrect);

  // Sky gradient
  c.drawRect(
    Offset.zero & s,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, s.height),
        skyColors,
        const [0.0, 0.55, 1.0],
      ),
  );

  if (sun) {
    final center = Offset(s.width * 0.92, s.height * 0.12);
    c.drawCircle(
      center,
      s.height * 0.52,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          s.height * 0.52,
          const [Color(0x88FDE047), Color(0x30F59E0B), Color(0x00F59E0B)],
          const [0.0, 0.40, 1.0],
        ),
    );
  }

  if (clouds) {
    final cloudPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    c.drawOval(
      Rect.fromCenter(
        center: Offset(s.width * 0.72, s.height * 0.28),
        width: s.width * 0.48,
        height: s.height * 0.34,
      ),
      cloudPaint,
    );
    c.drawOval(
      Rect.fromCenter(
        center: Offset(s.width * 0.32, s.height * 0.18),
        width: s.width * 0.40,
        height: s.height * 0.24,
      ),
      cloudPaint,
    );
  }

  if (market) {
    c.drawCircle(
      Offset(s.width * 0.88, s.height * 0.15),
      s.height * 0.5,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(s.width * 0.88, s.height * 0.15),
          s.height * 0.5,
          const [Color(0x5522C55E), Color(0x0022C55E)],
        ),
    );
  }

  // Bottom readability scrim
  c.drawRect(
    Offset.zero & s,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, s.height),
        const [Color(0x10071222), Color(0x30071222), Color(0x78071222)],
        const [0.0, 0.5, 1.0],
      ),
  );

  c.restore();

  // Crisp glass hairline
  c.drawRRect(
    rrect.deflate(1),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: 0.28),
  );
}

void _drawGlassTile(Canvas c, Rect rect, {double radius = 20, Color? fill, Color? border}) {
  final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));
  c.drawRRect(rr, Paint()..color = fill ?? const Color(0x5C0A1424));
  c.drawRRect(
    rr,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = border ?? const Color(0x3DFFFFFF),
  );
}

void _drawText(
  Canvas c,
  String text,
  Offset pos, {
  double size = 18,
  FontWeight weight = FontWeight.w600,
  Color color = Colors.white,
  double? maxWidth,
  TextAlign align = TextAlign.left,
}) {
  final pb = ui.ParagraphBuilder(
    ui.ParagraphStyle(
      textAlign: align,
      maxLines: 1,
      ellipsis: '…',
    ),
  )
    ..pushStyle(
      ui.TextStyle(
        color: color,
        fontSize: size,
        fontWeight: weight,
        fontFamily: 'DMSansPreview',
      ),
    )
    ..addText(text);
  final para = pb.build()..layout(ui.ParagraphConstraints(width: maxWidth ?? 600));
  c.drawParagraph(para, pos);
}

void _drawCloudSunGlyph(Canvas c, Offset center, double r) {
  c.drawCircle(
    Offset(center.dx + r * 0.26, center.dy - r * 0.22),
    r * 0.42,
    Paint()..color = const Color(0xFFFBBF24),
  );
  final path = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(center.dx - r * 0.72, center.dy - r * 0.08, r * 1.32, r * 0.72),
        Radius.circular(r * 0.36),
      ),
    )
    ..addOval(
      Rect.fromCircle(
        center: Offset(center.dx - r * 0.12, center.dy - r * 0.06),
        radius: r * 0.46,
      ),
    );
  c.drawPath(path, Paint()..color = const Color(0xFFF8FAFC));
}

void _paintCompact2x2(Canvas c, Size s, ui.Image bg) {
  _drawRealAtmoBase(c, s, bg);
  c.drawCircle(const Offset(34, 38), 7, Paint()..color = const Color(0xFF22C55E));
  _drawText(c, 'Vitória, ES', const Offset(50, 26), size: 22, weight: FontWeight.w700);
  _drawCloudSunGlyph(c, const Offset(62, 146), 34);
  _drawText(c, '26°C', const Offset(112, 108), size: 54, weight: FontWeight.w800);
  _drawText(c, 'Sol entre nuvens', const Offset(114, 170), size: 20, color: const Color(0xFFE2E8F0));
  _drawText(c, 'Boa janela · Delta-T 4,6 °C', const Offset(28, 254), size: 19, weight: FontWeight.w700, color: const Color(0xFF4ADE80));
  _drawText(c, 'Atual. 12:30', const Offset(28, 304), size: 17, color: const Color(0xFFCBD5E1));
}

void _paintExpanded4x2(Canvas c, Size s, ui.Image bg) {
  _drawRealAtmoBase(c, s, bg);
  c.drawCircle(const Offset(34, 36), 7, Paint()..color = const Color(0xFF22C55E));
  _drawText(c, 'Vitória, ES', const Offset(50, 23), size: 23, weight: FontWeight.w700);
  _drawGlassTile(c, const Rect.fromLTWH(470, 18, 138, 34), radius: 17, fill: const Color(0x4522C55E));
  _drawText(c, 'Atualizado', const Offset(486, 25), size: 16, weight: FontWeight.w700, color: const Color(0xFFBBF7D0));

  _drawCloudSunGlyph(c, const Offset(64, 134), 34);
  _drawText(c, '26°C', const Offset(112, 92), size: 52, weight: FontWeight.w800);
  _drawText(c, 'Céu limpo', const Offset(114, 152), size: 18, color: const Color(0xFFE2E8F0));
  _drawText(c, '20° / 30°', const Offset(114, 178), size: 18, weight: FontWeight.w700);

  _drawGlassTile(c, const Rect.fromLTWH(316, 78, 142, 62), radius: 16);
  _drawText(c, 'UMIDADE', const Offset(330, 88), size: 13, color: const Color(0xFFCBD5E1));
  _drawText(c, '62%', const Offset(330, 108), size: 22, weight: FontWeight.w800);

  _drawGlassTile(c, const Rect.fromLTWH(468, 78, 144, 62), radius: 16);
  _drawText(c, 'VENTO', const Offset(482, 88), size: 13, color: const Color(0xFFCBD5E1));
  _drawText(c, '8 km/h', const Offset(482, 108), size: 22, weight: FontWeight.w800);

  _drawGlassTile(c, const Rect.fromLTWH(316, 148, 142, 62), radius: 16);
  _drawText(c, 'CHUVA', const Offset(330, 158), size: 13, color: const Color(0xFFCBD5E1));
  _drawText(c, '0 mm', const Offset(330, 178), size: 22, weight: FontWeight.w800, color: const Color(0xFF7DD3FC));

  _drawGlassTile(c, const Rect.fromLTWH(468, 148, 144, 62), radius: 16);
  _drawText(c, 'DELTA-T', const Offset(482, 158), size: 13, color: const Color(0xFFCBD5E1));
  _drawText(c, '4,6 °C', const Offset(482, 178), size: 22, weight: FontWeight.w800, color: const Color(0xFF4ADE80));

  _drawText(c, 'Boa janela de pulverização · Atual. 12:30', const Offset(28, 250), size: 18, weight: FontWeight.w700, color: const Color(0xFF4ADE80));
}

void _paintWide5x2(Canvas c, Size s, ui.Image bg) {
  _drawRealAtmoBase(c, s, bg);
  c.drawCircle(const Offset(34, 36), 7, Paint()..color = const Color(0xFF22C55E));
  _drawText(c, 'Fazenda Boa Esperança · Vitória, ES', const Offset(50, 23), size: 22, weight: FontWeight.w700);
  _drawCloudSunGlyph(c, const Offset(66, 134), 34);
  _drawText(c, '26°C', const Offset(114, 92), size: 52, weight: FontWeight.w800);
  _drawText(c, 'Entardecer · 20° / 30°', const Offset(116, 154), size: 18, color: const Color(0xFFFDE68A));

  final labels = ['UMIDADE', 'VENTO', 'CHUVA', 'DELTA-T'];
  final values = ['62%', '8 km/h', '0 mm', '4,6 °C'];
  for (var i = 0; i < 4; i++) {
    final x = 356.0 + i * 96.0;
    _drawGlassTile(c, Rect.fromLTWH(x, 86, 88, 96), radius: 16);
    _drawText(c, labels[i], Offset(x + 8, 100), size: 12, color: const Color(0xFFCBD5E1));
    _drawText(c, values[i], Offset(x + 8, 132), size: 20, weight: FontWeight.w800);
  }
  _drawText(c, 'Irrigação 05h30–08h · Pulverização 06h–09h', const Offset(28, 248), size: 18, weight: FontWeight.w700, color: const Color(0xFF4ADE80));
}

void _paintLarge4x3(Canvas c, Size s, ui.Image bg) {
  _drawRealAtmoBase(c, s, bg);
  c.drawCircle(const Offset(34, 34), 7, Paint()..color = const Color(0xFF22C55E));
  _drawText(c, 'Vitória, ES', const Offset(50, 22), size: 22, weight: FontWeight.w700);
  _drawCloudSunGlyph(c, const Offset(66, 114), 34);
  _drawText(c, '26°C', const Offset(116, 76), size: 52, weight: FontWeight.w800);
  _drawText(c, 'Sol entre nuvens', const Offset(118, 134), size: 19, color: const Color(0xFFE2E8F0));
  _drawText(c, '20° / 30°', const Offset(500, 86), size: 20, weight: FontWeight.w700);
  _drawText(c, 'Atual. 12:30', const Offset(486, 118), size: 16, color: const Color(0xFFCBD5E1));

  _drawGlassTile(c, const Rect.fromLTWH(24, 180, 592, 102), radius: 20);
  const days = ['Hoje', 'Sex.', 'Sáb.', 'Dom.', 'Seg.'];
  const rains = ['15%', '40%', '70%', '25%', '10%'];
  const temps = ['20°/30°', '19°/28°', '18°/26°', '19°/29°', '20°/31°'];
  for (var i = 0; i < 5; i++) {
    final x = 36.0 + i * 116.0;
    _drawText(c, days[i], Offset(x, 194), size: 18, weight: FontWeight.w700, maxWidth: 100, align: TextAlign.center);
    _drawText(c, rains[i], Offset(x, 222), size: 17, weight: FontWeight.w700, color: const Color(0xFF7DD3FC), maxWidth: 100, align: TextAlign.center);
    _drawText(c, temps[i], Offset(x, 248), size: 16, color: const Color(0xFFE2E8F0), maxWidth: 100, align: TextAlign.center);
  }

  _drawGlassTile(c, const Rect.fromLTWH(24, 300, 288, 92), radius: 20);
  _drawText(c, 'IRRIGAÇÃO', const Offset(42, 314), size: 15, weight: FontWeight.w800, color: const Color(0xFF7DD3FC));
  _drawText(c, 'Hoje · 05h30–08h', const Offset(42, 344), size: 21, weight: FontWeight.w800);

  _drawGlassTile(c, const Rect.fromLTWH(328, 300, 288, 92), radius: 20);
  _drawText(c, 'PULVERIZAÇÃO', const Offset(346, 314), size: 15, weight: FontWeight.w800, color: const Color(0xFF4ADE80));
  _drawText(c, 'Hoje · 06h–09h', const Offset(346, 344), size: 21, weight: FontWeight.w800);

  _drawText(c, 'Boa janela de pulverização (Delta-T 4,6 °C)', const Offset(28, 412), size: 18, weight: FontWeight.w700, color: const Color(0xFF4ADE80));
}

void _paintCarousel4x2(Canvas c, Size s, ui.Image bg) {
  _drawRealAtmoBase(c, s, bg);
  c.drawCircle(const Offset(32, 34), 7, Paint()..color = const Color(0xFF22C55E));
  _drawText(c, 'Clima e Semana', const Offset(48, 20), size: 22, weight: FontWeight.w700);
  _drawText(c, 'Atual. 12:30', const Offset(48, 46), size: 14, color: const Color(0xFFCBD5E1));

  // Dedicated "Abrir ↗" pill in top-right (isolated from bottom tabs!)
  _drawGlassTile(c, const Rect.fromLTWH(496, 18, 118, 42), radius: 18, fill: const Color(0x550A1424), border: const Color(0x70FFFFFF));
  _drawText(c, 'Abrir ↗', const Offset(496, 28), size: 18, weight: FontWeight.w800, maxWidth: 118, align: TextAlign.center);

  _drawCloudSunGlyph(c, const Offset(60, 118), 30);
  _drawText(c, '26°C', const Offset(104, 86), size: 42, weight: FontWeight.w800);
  _drawText(c, 'Sol entre nuvens', const Offset(106, 134), size: 16, color: const Color(0xFFE2E8F0));
  _drawText(c, '20° / 30°', const Offset(500, 92), size: 19, weight: FontWeight.w700);
  _drawText(c, '0 mm', const Offset(536, 120), size: 17, weight: FontWeight.w700, color: const Color(0xFF7DD3FC));

  _drawGlassTile(c, const Rect.fromLTWH(24, 166, 592, 74), radius: 18);
  const days = ['Hoje', 'Sex.', 'Sáb.', 'Dom.', 'Seg.'];
  const rains = ['15%', '40%', '70%', '25%', '10%'];
  const temps = ['20°/30°', '19°/28°', '18°/26°', '19°/29°', '20°/31°'];
  for (var i = 0; i < 5; i++) {
    final x = 36.0 + i * 116.0;
    _drawText(c, days[i], Offset(x, 174), size: 15, weight: FontWeight.w700, maxWidth: 100, align: TextAlign.center);
    _drawText(c, rains[i], Offset(x, 196), size: 14, color: const Color(0xFF7DD3FC), maxWidth: 100, align: TextAlign.center);
    _drawText(c, temps[i], Offset(x, 216), size: 14, color: const Color(0xFFE2E8F0), maxWidth: 100, align: TextAlign.center);
  }

  // 4 huge 40dp direct tappable tabs (separated by dead-zone buffer)
  const tabs = ['Clima', 'Horas', 'Manejo', 'Mercado'];
  for (var i = 0; i < 4; i++) {
    final x = 24.0 + i * 150.0;
    _drawGlassTile(
      c,
      Rect.fromLTWH(x, 258, 142, 60),
      radius: 20,
      fill: i == 0 ? const Color(0xE622C55E) : const Color(0x660A1424),
      border: i == 0 ? const Color(0x99FFFFFF) : const Color(0x45FFFFFF),
    );
    _drawText(
      c,
      tabs[i],
      Offset(x, 276),
      size: 19,
      weight: FontWeight.w800,
      color: i == 0 ? Colors.white : const Color(0xFFF1F5F9),
      maxWidth: 142,
      align: TextAlign.center,
    );
  }
}

void _paintHourly4x2(Canvas c, Size s, ui.Image bg) {
  _drawRealAtmoBase(c, s, bg);
  c.drawCircle(const Offset(32, 34), 7, Paint()..color = const Color(0xFF22C55E));
  _drawText(c, 'Vitória, ES · Horas', const Offset(48, 21), size: 22, weight: FontWeight.w700);
  _drawText(c, 'Atual. 12:30', const Offset(490, 24), size: 16, color: const Color(0xFFCBD5E1));

  _drawGlassTile(c, const Rect.fromLTWH(24, 72, 592, 180), radius: 22);
  const hours = ['Agora', '14h', '15h', '16h', '17h'];
  const temps = ['26°', '28°', '29°', '27°', '25°'];
  const rains = ['10%', '15%', '20%', '45%', '65%'];
  for (var i = 0; i < 5; i++) {
    final x = 36.0 + i * 116.0;
    _drawText(
      c,
      hours[i],
      Offset(x, 90),
      size: 18,
      weight: FontWeight.w700,
      color: i == 0 ? const Color(0xFF4ADE80) : const Color(0xFFE2E8F0),
      maxWidth: 100,
      align: TextAlign.center,
    );
    _drawCloudSunGlyph(c, Offset(x + 50, 146), 20);
    _drawText(c, temps[i], Offset(x, 178), size: 22, weight: FontWeight.w800, maxWidth: 100, align: TextAlign.center);
    _drawText(c, rains[i], Offset(x, 212), size: 17, weight: FontWeight.w700, color: const Color(0xFF7DD3FC), maxWidth: 100, align: TextAlign.center);
  }
}

void _paintMarket4x2(Canvas c, Size s) {
  _drawSceneBase(
    c,
    s,
    skyColors: const [Color(0xFF0A261B), Color(0xFF103A29), Color(0xFF164E38)],
    clouds: false,
    market: true,
  );
  c.drawCircle(const Offset(32, 34), 7, Paint()..color = const Color(0xFF22C55E));
  _drawText(c, 'Mercado Agrícola', const Offset(48, 21), size: 22, weight: FontWeight.w700);
  _drawText(c, 'Atual. 12:30', const Offset(490, 24), size: 16, color: const Color(0xFFCBD5E1));

  const items = [
    ('Dólar', 'R\$ 5,82', '+0,4%', false),
    ('Café Arábica', 'R\$ 1.540', '+1,2%', false),
    ('Soja Paranaguá', 'R\$ 132,50', '+0,8%', false),
    ('Milho B3', 'R\$ 68,20', '-0,3%', true),
  ];
  for (var i = 0; i < 4; i++) {
    final col = i % 2;
    final row = i ~/ 2;
    final x = 24.0 + col * 302.0;
    final y = 72.0 + row * 96.0;
    final item = items[i];
    _drawGlassTile(c, Rect.fromLTWH(x, y, 290, 84), radius: 18);
    _drawText(c, item.$1, Offset(x + 16, y + 12), size: 15, color: const Color(0xFFCBD5E1));
    _drawText(c, item.$2, Offset(x + 16, y + 38), size: 24, weight: FontWeight.w800);
    _drawText(
      c,
      item.$3,
      Offset(x + 190, y + 42),
      size: 18,
      weight: FontWeight.w800,
      color: item.$4 ? const Color(0xFFFCA5A5) : const Color(0xFF4ADE80),
      maxWidth: 86,
      align: TextAlign.right,
    );
  }
  // avoid unused dart:math warning
  assert(math.pi > 3);
}
