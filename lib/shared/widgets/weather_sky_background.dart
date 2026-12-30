import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/sensors/device_tilt_service.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';
import '../../core/theme/solar_cycle.dart';
import '../../core/theme/weather_atmosphere.dart';
import 'rain_and_lightning_layer.dart';
import 'sky_celestial_layer.dart';
import 'sky_fallback_layers.dart';
import 'sky_shader_palette.dart';
import 'volumetric_sky_layer.dart';

/// Fundo atmosferico full-bleed.
///
/// Usa o ceu volumetrico ([VolumetricSkyLayer]) em todos os niveis: animado em
/// `high` e `balanced`, imagem parada em `eco` e `minimal`. As camadas abaixo
/// (doc 09 + OS-1..OS-4) ficam de reserva para aparelhos que nao conseguem
/// carregar os shaders novos:
/// - **Tier 0 (`minimal`)**: `disableAnimations`, gradiente e overlays estaticos (0 tickers);
/// - **Tier 1 (`eco`)**: offline / Economia Rural, `AnimatedContainer` 950ms + nuvens/lua estaticas (0 tickers);
/// - **Tier 2 (`balanced`)**: shader GLSL 3 oitavas, 24 FPS nuvens, 45 FPS chuva/raios (0.72x);
/// - **Tier 3 (`high`)**: shader GLSL 5 oitavas, 30 FPS nuvens, 60 FPS chuva/raios + estrela cadente;
/// - Auto-downgrade silencioso (`3 -> 2 -> 1`) apos 14 frames lentos consecutivos;
/// - Vento real (`uWindSpeed`), arco solar real, `uLightningTint`, `preStorm`, granizo
///   e zero `setState` no loop de animacao.
class WeatherSkyBackground extends StatefulWidget {
  const WeatherSkyBackground({
    super.key,
    required this.child,
    required this.solarPhase,
    this.condition = SkyWeatherCondition.partlyCloudy,
    this.atmosphere,
    this.tierConfig,
    this.solarWindow,
    this.dataSaverActive = false,
    this.accessibility = const AtmosphereAccessibilitySettings(),
    this.tiltService,
    this.overrideParallaxOffset,
    this.onActiveTierChanged,
    this.contentVeil = 0,
    this.debugNow,
    this.lockTier = false,
  });

  final Widget child;
  final SkyWeatherCondition condition;
  final SolarPhase solarPhase;
  final WeatherAtmosphereState? atmosphere;
  final AtmosphereQualityTierConfig? tierConfig;
  final SolarWindow? solarWindow;
  final bool dataSaverActive;
  final AtmosphereAccessibilitySettings accessibility;
  final DeviceTiltService? tiltService;
  final Offset? overrideParallaxOffset;
  final ValueChanged<AtmosphereQualityTier>? onActiveTierChanged;

  /// Veu sobre o ceu (0 a 1) em telas com texto fora de cartoes.
  final double contentVeil;

  /// Horario fixo da cena, para testes e capturas.
  final DateTime? debugNow;

  /// Desliga a queda automatica de qualidade, para testes e medicoes.
  final bool lockTier;

  @override
  State<WeatherSkyBackground> createState() => _WeatherSkyBackgroundState();
}

class _WeatherSkyBackgroundState extends State<WeatherSkyBackground>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static ui.FragmentProgram? _cachedProgram;
  static bool _programLoadFailed = false;
  static const int _slowFrameDowngradeLimit = 48;

  final _paintSignal = _SkyPaintSignal();
  final _lightningBridge = ValueNotifier<LightningPulse>(LightningPulse.idle);
  final _parallaxBridge = ValueNotifier<Offset>(Offset.zero);
  late final DeviceTiltService _tiltService;
  StreamSubscription<DeviceTiltReading>? _tiltSub;

  SkySceneAssets? _volumetric = SkySceneAssets.instance;
  ui.FragmentShader? _shader;
  Ticker? _ticker;
  bool _shaderLoading = false;
  bool _appActive = true;
  DateTime? _pausedAtUtc;

  // Estados de crossfade suave para entrada/saida de camadas (OS-2.2)
  bool _starsMounted = false;
  bool _precipMounted = false;
  bool _layersInitialized = false;

  AtmosphereQualityTier _maxTierCap = AtmosphereQualityTier.high;
  AtmosphereQualityTier? _lastReportedTier;
  int _slowFrameStreak = 0;
  double _elapsedSec = 0;
  double _lastFrameRenderMs = 0;
  Duration _lastTickerTick = Duration.zero;
  Duration _lastShaderPaint = Duration.zero;

  SkyShaderParams? _currentParams;
  SkyShaderParams? _targetParams;
  bool _lastIsLight = false;

  WeatherAtmosphereState get _effectiveAtmosphere =>
      widget.atmosphere ??
      WeatherAtmosphereState.resolve(
        solarClock: SolarClockState(
          window: widget.solarWindow ?? SolarWindow.fallback,
          phase: widget.solarPhase,
          isNightForTheme: widget.solarPhase == SolarPhase.night,
        ),
        weatherCode: switch (widget.condition) {
          SkyWeatherCondition.thunderstorm => 95,
          SkyWeatherCondition.rain => 61,
          SkyWeatherCondition.preStorm => 3,
          SkyWeatherCondition.fog => 45,
          SkyWeatherCondition.cloudy => 3,
          SkyWeatherCondition.partlyCloudy => 2,
          SkyWeatherCondition.clear => 0,
        },
        lightningUpcomingSoon:
            widget.condition == SkyWeatherCondition.preStorm,
      );

  AtmosphereQualityTierConfig _effectiveTier(BuildContext context) {
    final disableAnimations = widget.accessibility.effectiveOsDisableAnimations(
      MediaQuery.disableAnimationsOf(context),
    );
    if (disableAnimations) return AtmosphereQualityTierConfig.minimal;
    final requested = widget.tierConfig ??
        (widget.dataSaverActive
            ? AtmosphereQualityTierConfig.eco
            : AtmosphereQualityTierConfig.high);
    if (!requested.useShader) return requested;
    final cappedLevel = requested.tier.level <= _maxTierCap.level
        ? requested.tier.level
        : _maxTierCap.level;
    return AtmosphereQualityTierConfig.forTier(
      AtmosphereQualityTier.values[cappedLevel],
    );
  }

  void _reportTierIfChanged(AtmosphereQualityTier tier) {
    if (_lastReportedTier == tier || widget.onActiveTierChanged == null) return;
    _lastReportedTier = tier;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onActiveTierChanged?.call(tier);
    });
  }

  @override
  void initState() {
    super.initState();
    _tiltService = widget.tiltService ?? DeviceTiltService();
    if (widget.overrideParallaxOffset != null) {
      _parallaxBridge.value = widget.overrideParallaxOffset!;
    }
    WidgetsBinding.instance.addObserver(this);
    if (_volumetric == null) {
      unawaited(
        SkySceneAssets.load().then((assets) {
          if (!mounted || assets == null) return;
          _ticker?.stop();
          setState(() => _volumetric = assets);
        }),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTargetAndResources();
  }

  @override
  void didUpdateWidget(covariant WeatherSkyBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTargetAndResources();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final nowActive = state == AppLifecycleState.resumed;
    if (nowActive == _appActive) return;
    _appActive = nowActive;
    if (_appActive) {
      final gapSec = AtmosphereContinuityClock.computeResumeGapSeconds(
        pausedAtUtc: _pausedAtUtc,
        resumedAtUtc: DateTime.now().toUtc(),
      );
      _pausedAtUtc = null;
      if (gapSec > 0) {
        _elapsedSec = (_elapsedSec + gapSec) % 3600.0;
        _paintSignal.bump();
      }
      _lastTickerTick = Duration.zero;
      _lastShaderPaint = Duration.zero;
      _syncTickerState();
      _syncTiltSensor();
    } else {
      _pausedAtUtc = DateTime.now().toUtc();
      _ticker?.stop();
      _stopTiltSensor();
    }
  }

  void _syncTargetAndResources() {
    final isLight = !context.isDarkMode;
    final atmo = _effectiveAtmosphere;
    final nextTarget = SkyShaderParams.resolve(
      condition: atmo.condition,
      phase: atmo.solarPhase,
      isLightTheme: isLight,
      solarWindow: widget.solarWindow,
      now: DateTime.now(),
    );
    _lastIsLight = isLight;
    _targetParams = nextTarget;
    _currentParams ??= nextTarget;

    final tier = _effectiveTier(context);
    _reportTierIfChanged(tier.tier);
    final ecoPaused = tier.tier.level <= 1;
    final wantStars = _shouldShowStars(atmo);
    final wantPrecip = (atmo.hasRain || atmo.hasDistantLightning) && !ecoPaused;
    if (!_layersInitialized) {
      _starsMounted = wantStars;
      _precipMounted = wantPrecip;
      _layersInitialized = true;
    } else {
      if (wantStars) _starsMounted = true;
      if (wantPrecip) _precipMounted = true;
      if (tier.tier == AtmosphereQualityTier.minimal) {
        _starsMounted = wantStars;
        _precipMounted = wantPrecip;
      }
    }
    if (!wantPrecip && _lightningBridge.value.alpha > 0) {
      _lightningBridge.value = LightningPulse.idle;
    }
    if (_volumetric != null) {
      _ticker?.stop();
    } else if (tier.useShader) {
      _ensureShaderIfAllowed();
    } else {
      _ticker?.stop();
    }
    _syncTickerState();
    _syncTiltSensor();
  }

  void _syncTiltSensor() {
    if (widget.overrideParallaxOffset != null) {
      _stopTiltSensor();
      if (_parallaxBridge.value != widget.overrideParallaxOffset) {
        _parallaxBridge.value = widget.overrideParallaxOffset!;
        _paintSignal.bump();
      }
      return;
    }
    final osDisabled = MediaQuery.disableAnimationsOf(context);
    final tier = _effectiveTier(context);
    final shouldListen = _appActive &&
        tier.useShader &&
        widget.accessibility.allowSensorParallax(
          osDisableAnimations: osDisabled,
        ) &&
        _tiltService.isPlatformSupported;

    if (!shouldListen) {
      _stopTiltSensor();
      if (_parallaxBridge.value != Offset.zero) {
        _parallaxBridge.value = Offset.zero;
        _paintSignal.bump();
      }
      return;
    }
    if (_tiltSub != null) return;
    _tiltSub = _tiltService.watchTilt().listen((reading) {
      if (!mounted || !_appActive) return;
      if (!reading.available) {
        _stopTiltSensor();
        return;
      }
      final next = DeviceTiltService.smoothOffset(
        _parallaxBridge.value,
        reading.offset,
      );
      if (next != _parallaxBridge.value) {
        _parallaxBridge.value = next;
        _paintSignal.bump();
      }
    });
  }

  void _stopTiltSensor() {
    unawaited(_tiltSub?.cancel());
    _tiltSub = null;
  }

  bool _shouldShowStars(WeatherAtmosphereState atmo) {
    final nightLike = atmo.solarPhase == SolarPhase.night ||
        (atmo.solarPhase == SolarPhase.dusk && atmo.isNight);
    if (!nightLike) return false;
    return atmo.condition == SkyWeatherCondition.clear ||
        atmo.condition == SkyWeatherCondition.partlyCloudy ||
        atmo.condition == SkyWeatherCondition.cloudy;
  }

  void _syncTickerState() {
    final tier = _effectiveTier(context);
    if (_volumetric != null ||
        !_appActive ||
        !tier.useShader ||
        _shader == null) {
      _ticker?.stop();
      return;
    }
    if (_ticker == null) {
      _ticker = createTicker(_onTick)..start();
    } else if (!_ticker!.isActive) {
      _lastTickerTick = Duration.zero;
      _ticker!.start();
    }
  }

  void _ensureShaderIfAllowed() {
    if (_programLoadFailed || _shaderLoading) return;
    if (_shader != null) return;
    if (_cachedProgram != null) {
      _shader = _cachedProgram!.fragmentShader();
      return;
    }
    _shaderLoading = true;
    unawaited(
      ui.FragmentProgram.fromAsset('shaders/sky.frag').then((program) {
        _cachedProgram = program;
        _shaderLoading = false;
        if (!mounted) return;
        final tier = _effectiveTier(context);
        if (!tier.useShader) return;
        setState(() {
          _shader?.dispose();
          _shader = program.fragmentShader();
        });
        _syncTickerState();
      }).catchError((Object _) {
        _programLoadFailed = true;
        _shaderLoading = false;
      }),
    );
  }

  /// O aparelho nao acompanhou o ceu atual: cai um nivel de qualidade.
  void _downgradeTier() {
    if (!mounted) return;
    final next = switch (_effectiveTier(context).tier) {
      AtmosphereQualityTier.high => AtmosphereQualityTier.balanced,
      AtmosphereQualityTier.balanced => AtmosphereQualityTier.eco,
      _ => null,
    };
    if (next == null) return;
    setState(() => _maxTierCap = next);
    _reportTierIfChanged(next);
    _syncTiltSensor();
  }

  Widget _buildVolumetric(
    BuildContext context,
    SkySceneAssets assets,
    WeatherAtmosphereState atmo,
    AtmosphereQualityTierConfig tier,
  ) {
    final allowFlashes = widget.accessibility.allowLightningFlashes(
      osDisableAnimations: MediaQuery.disableAnimationsOf(context),
    );
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: VolumetricSkyLayer(
              assets: assets,
              atmosphere: atmo,
              window: widget.solarWindow ?? SolarWindow.fallback,
              tier: tier.tier,
              animate: tier.useShader,
              allowFlashes: allowFlashes,
              targetFps: tier.cloudTargetFps,
              glassDrops:
                  widget.accessibility.comfortMode == AnimationComfortMode.full,
              veil: widget.contentVeil,
              veilColor: context.mcColors.bgPage,
              heroBottomDy: MediaQuery.paddingOf(context).top + 242,
              parallax: _parallaxBridge,
              onTooSlow: widget.lockTier ? null : _downgradeTier,
              nowOverride: widget.debugNow,
            ),
          ),
        ),
        if (atmo.hasHail && tier.useShader)
          Positioned.fill(
            child: IgnorePointer(
              child: RainAndLightningLayer(
                intensity: atmo.rainIntensity,
                hasRain: true,
                hasHail: true,
                hailOnly: true,
                hasLightning: false,
                windTiltDeg: atmo.windTiltDeg,
                solarPhase: atmo.solarPhase,
                isLightTheme: false,
                densityScale: tier.rainDensityScale,
                targetFps: tier.rainTargetFps,
                lightningBridge: _lightningBridge,
                lightningTint: Colors.white,
                parallaxListenable: _parallaxBridge,
              ),
            ),
          ),
        widget.child,
      ],
    );
  }

  void _onTick(Duration elapsed) {
    if (!mounted || !_appActive || _shader == null) return;

    final tier = _effectiveTier(context);
    if (!tier.useShader) {
      _ticker?.stop();
      return;
    }

    final gapMs = _lastTickerTick == Duration.zero
        ? 0.0
        : (elapsed - _lastTickerTick).inMicroseconds / 1000.0;
    final dt = _lastTickerTick == Duration.zero
        ? 0.016
        : (gapMs / 1000.0).clamp(0.008, 0.08);
    _lastTickerTick = elapsed;

    final lightningActive = _lightningBridge.value.alpha > 0.015;
    final minFrameMs =
        tier.cloudTargetFps > 0 ? 1000.0 / tier.cloudTargetFps : 33.0;
    final sincePaintMs = (elapsed - _lastShaderPaint).inMicroseconds / 1000.0;
    if (!lightningActive &&
        _lastShaderPaint != Duration.zero &&
        sincePaintMs < minFrameMs * 0.92) {
      return;
    }
    _lastShaderPaint = elapsed;

    // Auto-downgrade silencioso apenas sob lentidao real sustentada.
    final isSlow = _lastFrameRenderMs > 42.0 || (gapMs > 120.0 && gapMs < 400.0);
    if (isSlow) {
      _slowFrameStreak++;
      if (_slowFrameStreak >= _slowFrameDowngradeLimit) {
        _slowFrameStreak = 0;
        if (tier.tier == AtmosphereQualityTier.high) {
          setState(() => _maxTierCap = AtmosphereQualityTier.balanced);
          _reportTierIfChanged(AtmosphereQualityTier.balanced);
        } else if (tier.tier == AtmosphereQualityTier.balanced) {
          setState(() => _maxTierCap = AtmosphereQualityTier.eco);
          _reportTierIfChanged(AtmosphereQualityTier.eco);
          _ticker?.stop();
        }
        return;
      }
    } else if (_slowFrameStreak > 0) {
      _slowFrameStreak = 0;
    }

    _elapsedSec = (_elapsedSec + dt) % 3600.0;

    final current = _currentParams;
    final target = _targetParams;
    if (current != null && target != null && !current.isCloseTo(target)) {
      _currentParams = SkyShaderParams.lerp(
        current,
        target,
        (dt * 2.4).clamp(0.0, 1.0),
      );
    } else if (target != null) {
      _currentParams = target;
    }

    _paintSignal.bump();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTiltSensor();
    _ticker?.dispose();
    _shader?.dispose();
    _paintSignal.dispose();
    _lightningBridge.dispose();
    _parallaxBridge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final isLight = !context.isDarkMode;
    final atmo = _effectiveAtmosphere;
    final tier = _effectiveTier(context);
    final volumetric = _volumetric;
    if (volumetric != null) {
      return _buildVolumetric(context, volumetric, atmo, tier);
    }
    final colors = WeatherSkyPalette.gradientFor(
      condition: atmo.condition,
      phase: atmo.solarPhase,
      isLightTheme: isLight,
    );

    final targetParams = _targetParams ??
        SkyShaderParams.resolve(
          condition: atmo.condition,
          phase: atmo.solarPhase,
          isLightTheme: isLight,
          solarWindow: widget.solarWindow,
          now: DateTime.now(),
        );
    final useShader = tier.useShader && _shader != null;
    final ecoPaused = tier.tier.level <= 1;

    final showHorizonGlow =
        atmo.solarPhase == SolarPhase.dawn || atmo.solarPhase == SolarPhase.dusk;
    final isSunVisible = (atmo.solarPhase == SolarPhase.dawn ||
            atmo.solarPhase == SolarPhase.day ||
            atmo.solarPhase == SolarPhase.dusk) &&
        (atmo.condition == SkyWeatherCondition.clear ||
            atmo.condition == SkyWeatherCondition.partlyCloudy ||
            atmo.condition == SkyWeatherCondition.cloudy);
    final osDisabled = widget.accessibility.effectiveOsDisableAnimations(
      MediaQuery.disableAnimationsOf(context),
    );
    final allowFlashes = widget.accessibility.allowLightningFlashes(
      osDisableAnimations: MediaQuery.disableAnimationsOf(context),
    );
    final allowGlassDrops = tier.tier == AtmosphereQualityTier.high &&
        widget.accessibility.comfortMode == AnimationComfortMode.full &&
        !osDisabled;
    final showStars = _shouldShowStars(atmo);
    final showPrecipLayer =
        (atmo.hasRain || (atmo.hasDistantLightning && allowFlashes)) &&
            !ecoPaused;
    final layerFadeDuration = tier.tier == AtmosphereQualityTier.minimal
        ? Duration.zero
        : AppDurations.themeTransition;

    final gradientColors = isLight
        ? [
            colors.first.withValues(alpha: 0.80),
            colors[colors.length ~/ 2].withValues(alpha: 0.56),
            colors.last.withValues(alpha: 0.44),
          ]
        : [
            colors.first.withValues(alpha: 0.96),
            colors[colors.length ~/ 2].withValues(alpha: 0.90),
            colors.last.withValues(alpha: 0.84),
          ];

    final sunAlignment = Alignment(
      targetParams.sunX * 2 - 1,
      (1 - targetParams.sunY) * 2 - 1,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(color: mc.bgPage),
        ),
        // 1. Gradiente base 0-flash (e fallback Tier 0/1)
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedContainer(
              duration: tier.tier == AtmosphereQualityTier.minimal
                  ? Duration.zero
                  : AppDurations.themeTransition,
              curve: Curves.easeInOut,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: gradientColors,
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
          ),
        ),
        // 2. Motor GLSL ES nativo (Tier 2/3, vento real + arco solar + tint de raio)
        if (useShader)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _SkyShaderPainter(
                    repaint: _paintSignal,
                    shader: _shader!,
                    paramsGetter: () => _currentParams ?? targetParams,
                    elapsedGetter: () => _elapsedSec,
                    windSpeed: atmo.normalizedShaderWindSpeed,
                    lightningGetter: () => _lightningBridge.value,
                    octaves: tier.fbmOctaves,
                    isLight: _lastIsLight,
                    onRenderMs: (ms) => _lastFrameRenderMs = ms,
                    parallaxGetter: () => _parallaxBridge.value,
                  ),
                ),
              ),
            ),
          ),
        // 3. Overlays leves quando o shader nao esta ativo (inclui nuvens Eco — OS-3)
        if (!useShader)
          Positioned.fill(
            child: IgnorePointer(
              child: SkyFallbackAtmosphereOverlays(
                showHorizonGlow: showHorizonGlow,
                showSunHalo: isSunVisible,
                showClouds: atmo.hasClouds,
                isStormyClouds: atmo.condition == SkyWeatherCondition.rain ||
                    atmo.condition == SkyWeatherCondition.thunderstorm ||
                    atmo.condition == SkyWeatherCondition.preStorm,
                showMist: atmo.hasMist,
                sunCenterAlignment: sunAlignment,
                horizonColor: targetParams.horizonGlow,
                sunColor: targetParams.sunColor,
                cloudLitColor: targetParams.cloudLit,
                cloudShadowColor: targetParams.cloudShadow,
                isLightTheme: isLight,
              ),
            ),
          ),
        // 3b. Sol nítido / espiando entre nuvens + nuvens organicas + bruma
        //     com frequencia independente por camada (OS-2.1) e crossfade suave
        Positioned.fill(
          child: IgnorePointer(
            child: SkyCelestialLayer(
              atmosphere: atmo,
              sunX: targetParams.sunX,
              sunY: targetParams.sunY,
              isLightTheme: isLight,
              animate: !ecoPaused,
              targetFps: atmo.hasMist ? tier.mistTargetFps : tier.cloudTargetFps,
              lightningBridge: _lightningBridge,
              lightningTint: targetParams.lightningTint,
              cloudLitColor: targetParams.cloudLit,
              cloudShadowColor: targetParams.cloudShadow,
              sunColor: targetParams.sunColor,
              parallaxListenable: _parallaxBridge,
            ),
          ),
        ),
        // 4. Estrelas + Lua na fase sinodica real + estrela cadente (crossfade OS-2.2)
        if (_starsMounted || showStars)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: showStars
                    ? (atmo.condition == SkyWeatherCondition.cloudy ? 0.58 : 1.0)
                    : 0.0,
                duration: layerFadeDuration,
                curve: Curves.easeInOut,
                onEnd: () {
                  if (!showStars && mounted && _starsMounted) {
                    setState(() => _starsMounted = false);
                  }
                },
                child: NightStarsLayer(
                  animate: !ecoPaused && showStars,
                  showMoon: atmo.solarPhase == SolarPhase.night,
                  showMoonGlow: atmo.solarPhase == SolarPhase.night &&
                      (!useShader ||
                          atmo.condition == SkyWeatherCondition.cloudy),
                  moonDateUtc: DateTime.now().toUtc(),
                  targetFps: tier.starTargetFps,
                  starVisibility: atmo.solarPhase == SolarPhase.dusk
                      ? 0.45
                      : (atmo.condition == SkyWeatherCondition.cloudy
                          ? 0.20
                          : 1.0),
                  parallaxListenable: _parallaxBridge,
                  enableShootingStar:
                      tier.tier == AtmosphereQualityTier.high &&
                      atmo.solarPhase == SolarPhase.night &&
                      atmo.condition == SkyWeatherCondition.clear,
                ),
              ),
            ),
          ),
        // 5. Chuva, cortina virga, granizo e raios/pre-tempestade (crossfade OS-2.2)
        if (_precipMounted || showPrecipLayer)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: showPrecipLayer ? 1.0 : 0.0,
                duration: layerFadeDuration,
                curve: Curves.easeInOut,
                onEnd: () {
                  if (!showPrecipLayer && mounted && _precipMounted) {
                    setState(() => _precipMounted = false);
                  }
                },
                child: RainAndLightningLayer(
                  intensity: atmo.rainIntensity,
                  hasRain: atmo.hasRain && showPrecipLayer,
                  hasLightning: atmo.hasLightning && showPrecipLayer,
                  hasDistantLightning:
                      atmo.hasDistantLightning && showPrecipLayer,
                  hasHail: atmo.hasHail && showPrecipLayer,
                  windTiltDeg: atmo.windTiltDeg,
                  solarPhase: atmo.solarPhase,
                  isLightTheme: isLight,
                  densityScale: tier.rainDensityScale,
                  targetFps: tier.rainTargetFps,
                  lightningBridge: _lightningBridge,
                  lightningTint: targetParams.lightningTint,
                  allowLightningFlashes: allowFlashes,
                  enableGlassDroplets: allowGlassDrops,
                  parallaxListenable: _parallaxBridge,
                ),
              ),
            ),
          ),
        // 6. Scrim sutil de contraste (doc 09 §9) mantendo a animacao viva
        //    e impedindo que ceus claros lavem cores e textos dos cards.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isLight
                      ? [
                          Colors.white.withValues(alpha: 0.04),
                          Colors.white.withValues(alpha: 0.12),
                        ]
                      : [
                          Colors.black.withValues(alpha: 0.10),
                          Colors.black.withValues(alpha: 0.22),
                        ],
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _SkyPaintSignal extends ChangeNotifier {
  void bump() => notifyListeners();
}

class _SkyShaderPainter extends CustomPainter {
  _SkyShaderPainter({
    required super.repaint,
    required this.shader,
    required this.paramsGetter,
    required this.elapsedGetter,
    required this.windSpeed,
    required this.lightningGetter,
    required this.octaves,
    required this.isLight,
    required this.onRenderMs,
    required this.parallaxGetter,
  });

  final ui.FragmentShader shader;
  final SkyShaderParams Function() paramsGetter;
  final double Function() elapsedGetter;
  final double windSpeed;
  final LightningPulse Function() lightningGetter;
  final double octaves;
  final bool isLight;
  final ValueChanged<double> onRenderMs;
  final Offset Function() parallaxGetter;

  void _setVec3(int startIdx, Color c) {
    shader.setFloat(startIdx, c.r);
    shader.setFloat(startIdx + 1, c.g);
    shader.setFloat(startIdx + 2, c.b);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sw = Stopwatch()..start();
    final params = paramsGetter();
    final pulse = lightningGetter();

    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, elapsedGetter());
    shader.setFloat(3, octaves);
    shader.setFloat(4, windSpeed); // uWindSpeed acoplado ao vento real (OS-1)

    _setVec3(5, params.skyTop);
    _setVec3(8, params.skyMid);
    _setVec3(11, params.skyLow);
    _setVec3(14, params.horizonGlow);
    _setVec3(17, params.cloudLit);
    _setVec3(20, params.cloudShadow);
    _setVec3(23, params.sunColor);

    shader.setFloat(26, params.sunX);
    shader.setFloat(27, params.sunY);
    shader.setFloat(28, params.sunIntensity);
    shader.setFloat(29, params.rayStrength);
    shader.setFloat(30, params.horizonStrength);
    shader.setFloat(31, params.cloudCoverage);
    shader.setFloat(32, params.cloudDensity);
    shader.setFloat(33, params.cloudScale);
    shader.setFloat(34, params.fogAmount);
    shader.setFloat(35, params.silverLining);
    shader.setFloat(36, params.stormMood);
    shader.setFloat(37, pulse.alpha);
    shader.setFloat(38, pulse.x);
    shader.setFloat(39, pulse.y);
    _setVec3(40, params.lightningTint);
    final p = parallaxGetter();
    shader.setFloat(43, p.dx);
    shader.setFloat(44, p.dy);

    final paint = Paint()..shader = shader;
    canvas.drawRect(Offset.zero & size, paint);
    sw.stop();
    onRenderMs(sw.elapsedMicroseconds / 1000.0);
  }

  @override
  bool shouldRepaint(covariant _SkyShaderPainter oldDelegate) =>
      oldDelegate.octaves != octaves ||
      oldDelegate.isLight != isLight ||
      (oldDelegate.windSpeed - windSpeed).abs() > 0.001;
}
