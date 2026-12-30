import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/solar_cycle.dart';
import '../../core/theme/weather_atmosphere.dart';
import '../../core/utils/app_logger.dart';
import 'sky_scene_params.dart';
import 'weather_bento_widgets.dart' show MoonPhaseWidget;

/// Recursos do ceu volumetrico, carregados uma unica vez por execucao.
class SkySceneAssets {
  const SkySceneAssets._(this.clouds, this.scene, this.noise);

  final ui.FragmentProgram clouds;
  final ui.FragmentProgram scene;
  final ui.Image noise;

  static SkySceneAssets? _instance;
  static Future<SkySceneAssets?>? _loading;

  /// Disponivel quando o aparelho conseguiu preparar os dois shaders.
  static SkySceneAssets? get instance => _instance;

  /// Carrega shaders e textura de ruido. Retorna `null` se o aparelho nao
  /// conseguir, e o app continua no ceu antigo (`shaders/sky.frag`).
  static Future<SkySceneAssets?> load() => _loading ??= _load();

  static Future<SkySceneAssets?> _load() async {
    try {
      final (clouds, scene, noise) = await (
        ui.FragmentProgram.fromAsset('shaders/clouds.frag'),
        ui.FragmentProgram.fromAsset('shaders/sky_scene.frag'),
        _createNoise(),
      ).wait;
      return _instance = SkySceneAssets._(clouds, scene, noise);
    } catch (e) {
      AppLogger.warn('Sky', 'Ceu volumetrico indisponivel.', error: e);
      return null;
    }
  }

  @visibleForTesting
  static void debugReset() {
    _instance = null;
    _loading = null;
  }

  /// Ruido 256 x 256 com borda repetida. O canal verde guarda a mesma imagem
  /// deslocada: uma leitura entrega duas fatias do ruido 3D.
  static Future<ui.Image> _createNoise() {
    var seed = 7;
    final base = Uint8List(256 * 256);
    for (var i = 0; i < base.length; i++) {
      seed = (seed * 1664525 + 1013904223) % 4294967296;
      base[i] = seed ~/ 16777216;
    }
    const side = 258;
    final rgba = Uint8List(side * side * 4);
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        final sx = (x + 255) % 256, sy = (y + 255) % 256;
        final i = (y * side + x) * 4;
        rgba[i] = base[sy * 256 + sx];
        rgba[i + 1] = base[((sy + 239) % 256) * 256 + (sx + 37) % 256];
        rgba[i + 3] = 255;
      }
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      rgba,
      side,
      side,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }
}

/// Custo do ceu em cada nivel de qualidade.
@immutable
class SkySceneQuality {
  const SkySceneQuality({
    required this.steps,
    required this.lightSteps,
    required this.cloudScale,
    required this.maxCloudPixels,
    required this.glassDrops,
  });

  final int steps;
  final int lightSteps;

  /// Tamanho da imagem de nuvens em relacao a tela, em pixels logicos.
  final double cloudScale;
  final int maxCloudPixels;
  final bool glassDrops;

  static const high = SkySceneQuality(
    steps: 28,
    lightSteps: 4,
    cloudScale: .60,
    maxCloudPixels: 130000,
    glassDrops: true,
  );
  static const balanced = SkySceneQuality(
    steps: 18,
    lightSteps: 2,
    cloudScale: .42,
    maxCloudPixels: 64000,
    glassDrops: true,
  );

  /// Imagem parada: calculada uma vez, entao pode usar a nuvem completa.
  static const still = SkySceneQuality(
    steps: 28,
    lightSteps: 4,
    cloudScale: .60,
    maxCloudPixels: 130000,
    glassDrops: false,
  );

  static SkySceneQuality forTier(AtmosphereQualityTier tier) => switch (tier) {
        AtmosphereQualityTier.high => high,
        AtmosphereQualityTier.balanced => balanced,
        _ => still,
      };
}

/// Clarao de relampago em um instante.
typedef SkyFlash = ({double x, double y, double intensity, bool bolt});

/// Sorteia relampagos com intervalo de 4 a 7 segundos, bem abaixo do limite de
/// 3 clarões por segundo da WCAG 2.3.1.
class SkyLightningDirector {
  SkyLightningDirector({math.Random? random})
      : _random = random ?? math.Random();

  static const double minIntervalSec = 4;
  static const double _flashSec = .6;
  static const SkyFlash idle = (x: .4, y: .8, intensity: 0, bolt: false);

  final math.Random _random;
  double _clock = 0;
  double _next = 1.5;
  double _startedAt = -9;
  double _peak = 0;
  SkyFlash _flash = idle;

  SkyFlash get flash => _flash;

  void advance(double dt, {required bool near, required bool distant}) {
    _clock += dt;
    if (!near && !distant) {
      _flash = idle;
      return;
    }
    if (_clock >= _next) {
      _startedAt = _clock;
      _peak = near ? .95 : .55;
      _flash = (
        x: .2 + _random.nextDouble() * .6,
        y: .80 + _random.nextDouble() * .1,
        intensity: 0,
        bolt: near && _random.nextDouble() < .65,
      );
      _next = _clock + minIntervalSec + _random.nextDouble() * 3;
    }
    final since = _clock - _startedAt;
    _flash = (
      x: _flash.x,
      y: _flash.y,
      intensity: since < _flashSec ? math.exp(-since * 7) * _peak : 0,
      bolt: _flash.bolt,
    );
  }

  void clear() => _flash = idle;
}

/// Decide quando o aparelho nao acompanha o ceu, usando o tempo real de
/// desenho de cada quadro ([ui.FrameTiming]).
class SkyPerformanceGuard {
  static const int warmupFrames = 45;
  static const int windowFrames = 90;
  static const int slowFramesLimit = 36;

  /// Tempo de desenho acima do qual o quadro conta como lento. No nivel
  /// equilibrado a tolerancia e maior, porque o proximo passo para a animacao.
  static double slowFrameMsFor(AtmosphereQualityTier tier) =>
      tier == AtmosphereQualityTier.high ? 26 : 36;

  int _warmup = warmupFrames;
  int _seen = 0;
  int _slow = 0;

  void restart() {
    _warmup = warmupFrames;
    _seen = 0;
    _slow = 0;
  }

  /// Retorna `true` quando a qualidade deve cair um nivel.
  bool add(double rasterMs, AtmosphereQualityTier tier) {
    if (_warmup > 0) {
      _warmup--;
      return false;
    }
    _seen++;
    if (rasterMs > slowFrameMsFor(tier)) _slow++;
    if (_slow >= slowFramesLimit) {
      restart();
      return true;
    }
    if (_seen >= windowFrames) {
      _seen = 0;
      _slow = 0;
    }
    return false;
  }
}

/// Ceu do app: nuvens volumetricas, sol, lua, neblina, chuva e relampagos em
/// uma so cena (canvas "Novo ceu do ManejoCerto").
///
/// Com [animate] falso, desenha uma unica imagem parada e nao liga nenhum
/// relogio de animacao.
class VolumetricSkyLayer extends StatefulWidget {
  const VolumetricSkyLayer({
    super.key,
    required this.assets,
    required this.atmosphere,
    required this.window,
    required this.tier,
    required this.animate,
    required this.allowFlashes,
    required this.targetFps,
    this.glassDrops = true,
    this.veil = 0,
    this.veilColor = const Color(0xFF000000),
    this.heroBottomDy = 270,
    this.parallax,
    this.onTooSlow,
    this.nowOverride,
  });

  final SkySceneAssets assets;
  final WeatherAtmosphereState atmosphere;
  final SolarWindow window;
  final AtmosphereQualityTier tier;
  final bool animate;
  final bool allowFlashes;
  final int targetFps;
  final bool glassDrops;

  /// Veu uniforme para telas com texto direto sobre o ceu (0 a 1).
  final double veil;
  final Color veilColor;

  /// Distancia do topo da tela ate o fim do texto principal da tela Hoje.
  final double heroBottomDy;
  final ValueListenable<Offset>? parallax;
  final VoidCallback? onTooSlow;

  /// Horario fixo para testes e capturas.
  final DateTime? nowOverride;

  @override
  State<VolumetricSkyLayer> createState() => _VolumetricSkyLayerState();
}

class _VolumetricSkyLayerState extends State<VolumetricSkyLayer>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const double _maxClockSec = 14400;

  late final _CloudImages _clouds = _CloudImages(widget.assets);
  late final ui.FragmentShader _scene = widget.assets.scene.fragmentShader();
  final _repaint = _Repaint();
  final _lightning = SkyLightningDirector();
  final _guard = SkyPerformanceGuard();
  late final Ticker _ticker = createTicker(_onTick);

  late SkySceneParams _target = _resolveTarget();
  late SkySceneParams _current = _target;
  late double _veil = widget.veil;
  late Color _veilColor = widget.veilColor;

  double _clock = 40;
  double _drift = 0;
  double _sinceTarget = 0;
  Duration _lastTick = Duration.zero;
  DateTime? _pausedAt;
  bool _active = true;
  bool _listening = false;

  SkySceneParams _resolveTarget() => SkySceneParams.resolve(
        atmosphere: widget.atmosphere,
        window: widget.window,
        now: widget.nowOverride ?? DateTime.now(),
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.parallax?.addListener(_onParallax);
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant VolumetricSkyLayer old) {
    super.didUpdateWidget(old);
    if (old.parallax != widget.parallax) {
      old.parallax?.removeListener(_onParallax);
      widget.parallax?.addListener(_onParallax);
    }
    _target = _resolveTarget();
    if (old.tier != widget.tier) _guard.restart();
    _syncAnimation();
    if (!widget.animate) _showStill();
  }

  void _showStill() {
    _current = _target;
    _veil = widget.veil;
    _veilColor = widget.veilColor;
    _lightning.clear();
    _clouds.invalidate();
    _repaint.bump();
  }

  void _syncAnimation() {
    final run = widget.animate && _active;
    if (run && !_ticker.isActive) {
      _lastTick = Duration.zero;
      _guard.restart();
      unawaited(_ticker.start());
    } else if (!run && _ticker.isActive) {
      _ticker.stop();
    }
    if (run != _listening) {
      _listening = run;
      final binding = SchedulerBinding.instance;
      run
          ? binding.addTimingsCallback(_onTimings)
          : binding.removeTimingsCallback(_onTimings);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (active == _active) return;
    _active = active;
    if (active) {
      final gap = AtmosphereContinuityClock.computeResumeGapSeconds(
        pausedAtUtc: _pausedAt,
        resumedAtUtc: DateTime.now().toUtc(),
      );
      _pausedAt = null;
      _target = _resolveTarget();
      if (widget.animate) {
        // Volta ja na cena certa, sem animar o tempo em que esteve fechado.
        _clock = (_clock + gap) % _maxClockSec;
        _drift += gap * _target.driftPerSecond;
        _current = _target;
        _clouds.invalidate();
        _repaint.bump();
      } else {
        _showStill();
      }
    } else {
      _pausedAt = DateTime.now().toUtc();
    }
    _syncAnimation();
  }

  void _onTimings(List<ui.FrameTiming> timings) {
    if (!mounted || !widget.animate) return;
    for (final t in timings) {
      if (_guard.add(t.rasterDuration.inMicroseconds / 1000, widget.tier)) {
        widget.onTooSlow?.call();
        return;
      }
    }
  }

  void _onParallax() {
    if (!_ticker.isActive) _repaint.bump();
  }

  void _onTick(Duration elapsed) {
    final sinceMs = (elapsed - _lastTick).inMicroseconds / 1000;
    final fps = widget.targetFps <= 0 ? 30 : widget.targetFps;
    if (_lastTick != Duration.zero && sinceMs < 1000 / fps * .92) return;
    final dt =
        _lastTick == Duration.zero ? .016 : (sinceMs / 1000).clamp(.008, .1);
    _lastTick = elapsed;

    // O sol anda: recalcula a cena a cada meio minuto.
    _sinceTarget += dt;
    if (_sinceTarget > 30) {
      _sinceTarget = 0;
      _target = _resolveTarget();
    }

    _clock += dt;
    if (_clock > _maxClockSec) _clock -= _maxClockSec;
    final ease = 1 - math.exp(-dt * 2.6);
    _current = _current.isCloseTo(_target)
        ? _target
        : SkySceneParams.lerp(_current, _target, ease);
    _veil += (widget.veil - _veil) * (1 - math.exp(-dt * 6));
    _veilColor = Color.lerp(_veilColor, widget.veilColor, ease)!;
    _drift += dt * _current.driftPerSecond;
    _lightning.advance(
      dt,
      near: widget.allowFlashes && widget.atmosphere.hasLightning,
      distant: widget.allowFlashes && widget.atmosphere.hasDistantLightning,
    );
    _clouds.advance(_frame());
    _repaint.bump();
  }

  _SkyFrame _frame() => _SkyFrame(
        params: _current,
        clock: _clock,
        driftX: _drift,
        quality: SkySceneQuality.forTier(widget.tier),
      );

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_listening) {
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    }
    widget.parallax?.removeListener(_onParallax);
    _ticker.dispose();
    _clouds.dispose();
    _scene.dispose();
    _repaint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          isComplex: true,
          willChange: widget.animate,
          painter: _VolumetricSkyPainter(this, _repaint),
        ),
      );
}

class _Repaint extends ChangeNotifier {
  void bump() => notifyListeners();
}

@immutable
class _SkyFrame {
  const _SkyFrame({
    required this.params,
    required this.clock,
    required this.driftX,
    required this.quality,
  });

  final SkySceneParams params;
  final double clock;
  final double driftX;
  final SkySceneQuality quality;

  /// Preenche os uniforms de `sky_common.glsl` (indices 0 a 15).
  void writeCommon(
    ui.FragmentShader shader,
    double width,
    double height, {
    required bool cloudLight,
  }) {
    final p = params;
    final y = .09 + p.sunY * .74;
    final x = (p.sunX - .5) * (width / height) * 1.5;
    final m = math.sqrt(x * x + y * y + 1);
    var (dx, dy, dz) = (x / m, y / m, 1 / m);
    if (cloudLight) {
      // A luz vem do ponto do astro, um pouco a frente das nuvens, para dar
      // relevo a elas.
      dy += .12;
      dz -= .45;
      final n = math.sqrt(dx * dx + dy * dy + dz * dz);
      dx /= n;
      dy /= n;
      dz /= n;
    }
    final values = [
      width, height, clock, p.elevation, p.haze, p.coverage, p.thickness, //
      p.storm, p.dusk, p.sunX, p.sunY, -driftX, clock * .004, dx, dy, dz,
    ];
    for (var i = 0; i < values.length; i++) {
      shader.setFloat(i, values[i]);
    }
  }

  /// Preenche todos os uniforms e imagens de `sky_scene.frag`.
  void writeScene(
    ui.FragmentShader shader,
    Size size, {
    required _CloudImages clouds,
    required ui.Image noise,
    required double drops,
    required DateTime moonAtUtc,
    required double heroBottomY,
    SkyFlash flash = SkyLightningDirector.idle,
    Offset tilt = Offset.zero,
    double veil = 0,
    Color veilColor = const Color(0xFF000000),
  }) {
    final p = params;
    final moon = MoonPhaseWidget.computePhase(moonAtUtc).phaseFraction *
        2 *
        math.pi;
    final mx = math.sin(moon), my = .15, mz = -math.cos(moon);
    final mn = math.sqrt(mx * mx + my * my + mz * mz);
    writeCommon(shader, size.width, size.height, cloudLight: false);
    final values = [
      clouds.latest.width.toDouble(), clouds.latest.height.toDouble(), //
      clouds.mix, p.rain, p.rainTilt, p.fog, p.night, p.exposure, drops,
      flash.x, flash.y, flash.intensity, flash.bolt ? 1.0 : 0.0,
      .72, .84, 1.0,
      mx / mn, my / mn, mz / mn,
      tilt.dx, tilt.dy,
      veil, veilColor.r, veilColor.g, veilColor.b,
      heroBottomY,
    ];
    for (var i = 0; i < values.length; i++) {
      shader.setFloat(16 + i, values[i]);
    }
    shader
      ..setImageSampler(0, clouds.previous, filterQuality: FilterQuality.low)
      ..setImageSampler(1, clouds.latest, filterQuality: FilterQuality.low)
      ..setImageSampler(2, noise, filterQuality: FilterQuality.low);
  }
}

/// Fotografa o ceu em um instante, sem widget nem animacao. Usado para gerar os
/// fundos dos widgets Android (`tool/generate_widget_backgrounds_test.dart`).
///
/// [crop] escolhe a parte da cena de tamanho [size] que vai para a imagem.
ui.Image renderSkyStill({
  required SkySceneAssets assets,
  required SkySceneParams params,
  required Size size,
  required Rect crop,
  required double clock,
  required double driftX,
  required DateTime moonAtUtc,
}) {
  final frame = _SkyFrame(
    params: params,
    clock: clock,
    driftX: driftX,
    quality: SkySceneQuality.still,
  );
  final clouds = _CloudImages(assets)..ensure(frame, size);
  final shader = assets.scene.fragmentShader();
  frame.writeScene(
    shader,
    size,
    clouds: clouds,
    noise: assets.noise,
    drops: 0,
    moonAtUtc: moonAtUtc,
    // Acima da cena: o widget tem o proprio escurecimento atras do texto.
    heroBottomY: 1.6,
  );
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..translate(-crop.left, -crop.top)
    ..drawRect(Offset.zero & size, Paint()..shader = shader);
  final picture = recorder.endRecording();
  final image = picture.toImageSync(crop.width.ceil(), crop.height.ceil());
  picture.dispose();
  shader.dispose();
  clouds.dispose();
  return image;
}

/// Mantem as duas ultimas imagens de nuvens e calcula a proxima em faixas, uma
/// por quadro, para que nenhum quadro carregue o custo inteiro.
class _CloudImages {
  _CloudImages(SkySceneAssets assets)
      : _shader = assets.clouds.fragmentShader(),
        _noise = assets.noise;

  static const int bandCount = 4;

  final ui.FragmentShader _shader;
  final ui.Image _noise;
  final List<ui.Image> _bands = [];

  ui.Image? _previous;
  ui.Image? _latest;
  Size _canvasSize = Size.zero;
  int _width = 0;
  int _height = 0;
  int _emptyBuilds = 0;
  bool _stale = true;

  ui.Image get previous => _previous ?? _latest!;
  ui.Image get latest => _latest!;

  /// Transicao entre as duas imagens: avanca junto com as faixas da proxima.
  double get mix => _previous == null ? 1 : _bands.length / bandCount;

  /// Marca as imagens como vencidas; o proximo desenho refaz tudo de uma vez.
  void invalidate() => _stale = true;

  /// Garante uma imagem pronta para o tamanho atual da tela.
  void ensure(_SkyFrame frame, Size size) {
    if (!_stale && size == _canvasSize && _latest != null) return;
    _canvasSize = size;
    _stale = false;
    _dropBands();
    _start(frame);
    while (_bands.length < bandCount) {
      _renderBand();
    }
    final image = _compose();
    _previous?.dispose();
    _latest?.dispose();
    _previous = null;
    _latest = image;
    _emptyBuilds = 0;
  }

  /// Calcula mais uma faixa da proxima imagem.
  void advance(_SkyFrame frame) {
    if (_stale || _latest == null) return;
    if (_bands.isEmpty) {
      // Ceu sem nuvem: depois de duas imagens vazias, nao ha o que recalcular.
      _emptyBuilds = frame.params.coverage < .03 ? _emptyBuilds + 1 : 0;
      if (_emptyBuilds > 2) {
        _emptyBuilds = 3;
        return;
      }
      _start(frame);
    }
    _renderBand();
    if (_bands.length == bandCount) {
      final image = _compose();
      _previous?.dispose();
      _previous = _latest;
      _latest = image;
    }
  }

  void _start(_SkyFrame frame) {
    final q = frame.quality;
    final area = math.max(1.0, _canvasSize.width * _canvasSize.height);
    final scale =
        math.min(q.cloudScale, math.sqrt(q.maxCloudPixels / area));
    _width = math.max(8, (_canvasSize.width * scale).ceil());
    _height = math.max(8, (_canvasSize.height * scale).ceil());
    // Os uniforms ficam gravados no shader ate a ultima faixa: todas as faixas
    // retratam o mesmo instante.
    frame.writeCommon(
      _shader,
      _width.toDouble(),
      _height.toDouble(),
      cloudLight: true,
    );
    _shader
      ..setFloat(16, q.steps.toDouble())
      ..setFloat(17, q.lightSteps.toDouble())
      ..setImageSampler(0, _noise, filterQuality: FilterQuality.low);
  }

  int _bandTop(int i) => _height * i ~/ bandCount;

  void _renderBand() {
    final top = _bandTop(_bands.length);
    final bottom = _bandTop(_bands.length + 1);
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..translate(0, -top.toDouble())
      ..drawRect(
        Rect.fromLTRB(0, top.toDouble(), _width.toDouble(), bottom.toDouble()),
        Paint()
          ..shader = _shader
          ..blendMode = BlendMode.src
          ..isAntiAlias = false,
      );
    _bands.add(_rasterize(recorder, _width, bottom - top));
  }

  ui.Image _compose() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()
      ..blendMode = BlendMode.src
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none;
    for (var i = 0; i < _bands.length; i++) {
      canvas.drawImage(_bands[i], Offset(0, _bandTop(i).toDouble()), paint);
    }
    // Primeira linha branca e ultima preta: `sky_scene.frag` usa a marca para
    // saber se o motor grafico guardou a imagem de cabeca para baixo.
    final w = _width.toDouble(), h = _height.toDouble();
    canvas
      ..drawRect(
        Rect.fromLTWH(0, 0, w, 1),
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..blendMode = BlendMode.src
          ..isAntiAlias = false,
      )
      ..drawRect(
        Rect.fromLTWH(0, h - 1, w, 1),
        Paint()
          ..color = const Color(0xFF000000)
          ..blendMode = BlendMode.src
          ..isAntiAlias = false,
      );
    final image = _rasterize(recorder, _width, _height);
    _dropBands();
    return image;
  }

  static ui.Image _rasterize(ui.PictureRecorder recorder, int w, int h) {
    final picture = recorder.endRecording();
    final image = picture.toImageSync(w, h);
    picture.dispose();
    return image;
  }

  void _dropBands() {
    for (final band in _bands) {
      band.dispose();
    }
    _bands.clear();
  }

  void dispose() {
    _dropBands();
    _previous?.dispose();
    _latest?.dispose();
    _shader.dispose();
  }
}

class _VolumetricSkyPainter extends CustomPainter {
  _VolumetricSkyPainter(this.sky, Listenable repaint) : super(repaint: repaint);

  final _VolumetricSkyLayerState sky;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final widget = sky.widget;
    final frame = sky._frame();
    final clouds = sky._clouds..ensure(frame, size);
    final flash = sky._lightning.flash;
    final tilt = widget.parallax?.value ?? Offset.zero;
    final drops = widget.glassDrops && frame.quality.glassDrops ? frame.params.rain : 0.0;
    final shader = sky._scene;
    frame.writeScene(
      shader,
      size,
      clouds: clouds,
      noise: widget.assets.noise,
      drops: drops,
      moonAtUtc: (widget.nowOverride ?? DateTime.now()).toUtc(),
      heroBottomY: 1 - widget.heroBottomDy / size.height,
      flash: flash,
      tilt: tilt,
      veil: sky._veil,
      veilColor: sky._veilColor,
    );
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _VolumetricSkyPainter old) => true;
}
