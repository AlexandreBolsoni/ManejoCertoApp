import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/network_quality_service.dart';
import 'solar_cycle.dart';

/// Nivel de conforto e acessibilidade das animacoes climaticas (OS-2.8 / WCAG 2.3.1).
///
/// A preferencia de reducao de movimento do sistema operacional
/// (`MediaQuery.disableAnimationsOf`) SEMPRE tem prioridade soberana sobre este modo.
enum AnimationComfortMode {
  full('full', 'Completas', 'Céu vivo com nuvens, chuva e movimento suave'),
  gentle('gentle', 'Suaves', 'Movimento calmo e mais leve para a bateria'),
  staticOnly('staticOnly', 'Estáticas', 'Fundo parado sem animações · economia máxima');

  const AnimationComfortMode(this.storageKey, this.label, this.description);

  final String storageKey;
  final String label;
  final String description;

  static AnimationComfortMode fromStorage(String? raw) {
    return AnimationComfortMode.values.firstWhere(
      (item) => item.storageKey == raw,
      orElse: () => AnimationComfortMode.full,
    );
  }
}

/// Preferencias locais de acessibilidade atmosferica (OS-2.8).
@immutable
class AtmosphereAccessibilitySettings {
  const AtmosphereAccessibilitySettings({
    this.comfortMode = AnimationComfortMode.full,
    this.disableLightningFlashes = false,
    this.ignoreOsReducedMotion = false,
  });

  final AnimationComfortMode comfortMode;
  final bool disableLightningFlashes;
  final bool ignoreOsReducedMotion;

  /// Retorna se o bloqueio de movimento reduzido do SO deve ser aplicado.
  /// Por padrao (`ignoreOsReducedMotion == false`), respeita o SO (WCAG);
  /// o usuario pode optar explicitamente por ignorar a restricao apenas no app.
  bool effectiveOsDisableAnimations(bool osDisableAnimations) =>
      ignoreOsReducedMotion ? false : osDisableAnimations;

  /// Flashes de relampago sao bloqueados no modo Estatico, por opcao explicita
  /// do usuario (WCAG 2.3.1), ou quando o SO pede reducao de movimento (salvo
  /// opt-in explicito do usuario em `ignoreOsReducedMotion`).
  bool allowLightningFlashes({required bool osDisableAnimations}) {
    if (effectiveOsDisableAnimations(osDisableAnimations)) return false;
    if (disableLightningFlashes) return false;
    return comfortMode != AnimationComfortMode.staticOnly;
  }

  /// Parallax por sensor so liga no modo Completo e sem reducao de movimento efetiva.
  bool allowSensorParallax({required bool osDisableAnimations}) {
    if (effectiveOsDisableAnimations(osDisableAnimations)) return false;
    return comfortMode == AnimationComfortMode.full;
  }

  AtmosphereAccessibilitySettings copyWith({
    AnimationComfortMode? comfortMode,
    bool? disableLightningFlashes,
    bool? ignoreOsReducedMotion,
  }) {
    return AtmosphereAccessibilitySettings(
      comfortMode: comfortMode ?? this.comfortMode,
      disableLightningFlashes:
          disableLightningFlashes ?? this.disableLightningFlashes,
      ignoreOsReducedMotion:
          ignoreOsReducedMotion ?? this.ignoreOsReducedMotion,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AtmosphereAccessibilitySettings &&
          other.comfortMode == comfortMode &&
          other.disableLightningFlashes == disableLightningFlashes &&
          other.ignoreOsReducedMotion == ignoreOsReducedMotion);

  @override
  int get hashCode => Object.hash(
        comfortMode,
        disableLightningFlashes,
        ignoreOsReducedMotion,
      );
}

/// Intensidade da precipitacao atmosferica (`weatherAtmosphere.ts`).
enum RainIntensityLevel {
  none,
  light,
  moderate,
  heavy,
}

/// Cenarios manuais do simulador in-app (equivalente ao `?clima=` da web — OS-4).
enum AtmospherePreviewScenario {
  real('Real (ao vivo)'),
  clearDay('Sol limpo'),
  partlyCloudy('Parc. nublado'),
  cloudy('Nublado'),
  fog('Neblina'),
  rain('Chuva'),
  thunderstorm('Tempestade'),
  dawnStorm('Nascer + Temp.'),
  duskStorm('Pôr + Temp.'),
  nightClear('Noite limpa'),
  nightPreStorm('Noite Pré-Temp.'),
  nightStorm('Noite + Raios'),
  hail('Granizo');

  const AtmospherePreviewScenario(this.label);
  final String label;
}

/// Notifier do simulador de clima in-app (OS-4). Padrao: `real`.
class AtmospherePreviewNotifier extends Notifier<AtmospherePreviewScenario> {
  @override
  AtmospherePreviewScenario build() => AtmospherePreviewScenario.real;

  void select(AtmospherePreviewScenario scenario) => state = scenario;
}

final atmospherePreviewProvider =
    NotifierProvider<AtmospherePreviewNotifier, AtmospherePreviewScenario>(
  AtmospherePreviewNotifier.new,
);

/// Diagnostico reativo do Tier de GPU realmente ativo (apos eventual auto-downgrade — OS-4).
class ActiveAtmosphereTierNotifier extends Notifier<AtmosphereQualityTier> {
  @override
  AtmosphereQualityTier build() => AtmosphereQualityTier.high;

  void report(AtmosphereQualityTier tier) {
    if (state != tier) state = tier;
  }
}

final activeAtmosphereTierProvider =
    NotifierProvider<ActiveAtmosphereTierNotifier, AtmosphereQualityTier>(
  ActiveAtmosphereTierNotifier.new,
);

/// Estado atmosferico consolidado derivado de telemetria real + ciclo solar
/// (`weatherAtmosphere.ts` + OS-2: `preStorm`, `hasHail`, `windSpeedKmh`).
@immutable
class WeatherAtmosphereState {
  const WeatherAtmosphereState({
    required this.condition,
    required this.solarPhase,
    required this.isNight,
    required this.hasRain,
    required this.hasLightning,
    required this.hasDistantLightning,
    required this.hasHail,
    required this.hasClouds,
    required this.hasMist,
    required this.rainIntensity,
    required this.windTiltDeg,
    required this.windSpeedKmh,
    required this.label,
    this.cloudCoverPct,
    this.rainMmH = 0,
    this.windFromDeg,
    this.visibilityKm,
    this.capeJkg = 0,
  });

  factory WeatherAtmosphereState.fallback({
    required SolarClockState solarClock,
  }) {
    return resolve(
      solarClock: solarClock,
      weatherCode: 2,
      conditionText: 'Parcialmente nublado',
      windSpeedKmh: 10,
    );
  }

  final SkyWeatherCondition condition;
  final SolarPhase solarPhase;
  final bool isNight;
  final bool hasRain;
  final bool hasLightning;
  final bool hasDistantLightning;
  final bool hasHail;
  final bool hasClouds;
  final bool hasMist;
  final RainIntensityLevel rainIntensity;
  final int windTiltDeg;
  final double windSpeedKmh;
  final String label;

  /// Dados continuos da hora atual, usados so para desenhar o ceu.
  final int? cloudCoverPct;
  final double rainMmH;
  final int? windFromDeg;
  final int? visibilityKm;
  final int capeJkg;

  /// Resolve um cenario de preview in-app (OS-4) preservando metadados coerentes.
  static WeatherAtmosphereState forScenario({
    required AtmospherePreviewScenario scenario,
    required SolarClockState realClock,
  }) {
    return switch (scenario) {
      AtmospherePreviewScenario.real =>
          WeatherAtmosphereState.fallback(solarClock: realClock),
      AtmospherePreviewScenario.clearDay => resolve(
          solarClock: SolarClockState(
            window: realClock.window,
            phase: SolarPhase.day,
            isNightForTheme: false,
          ),
          weatherCode: 0,
          windSpeedKmh: 6,
        ),
      AtmospherePreviewScenario.partlyCloudy => resolve(
          solarClock: SolarClockState(
            window: realClock.window,
            phase: SolarPhase.day,
            isNightForTheme: false,
          ),
          weatherCode: 2,
          windSpeedKmh: 14,
        ),
      AtmospherePreviewScenario.cloudy => resolve(
          solarClock: SolarClockState(
            window: realClock.window,
            phase: SolarPhase.day,
            isNightForTheme: false,
          ),
          weatherCode: 3,
          windSpeedKmh: 18,
        ),
      AtmospherePreviewScenario.fog => resolve(
          solarClock: SolarClockState(
            window: realClock.window,
            phase: SolarPhase.dawn,
            isNightForTheme: false,
          ),
          weatherCode: 45,
          windSpeedKmh: 4,
        ),
      AtmospherePreviewScenario.rain => resolve(
          solarClock: SolarClockState(
            window: realClock.window,
            phase: SolarPhase.day,
            isNightForTheme: false,
          ),
          weatherCode: 63,
          currentRainMmH: 4.5,
          windSpeedKmh: 22,
        ),
      AtmospherePreviewScenario.thunderstorm => resolve(
          solarClock: SolarClockState(
            window: realClock.window,
            phase: SolarPhase.day,
            isNightForTheme: false,
          ),
          weatherCode: 95,
          lightningActiveNow: true,
          windSpeedKmh: 34,
        ),
      AtmospherePreviewScenario.dawnStorm => resolve(
          solarClock: SolarClockState(
            window: realClock.window,
            phase: SolarPhase.dawn,
            isNightForTheme: true,
          ),
          weatherCode: 95,
          lightningActiveNow: true,
          windSpeedKmh: 30,
        ),
      AtmospherePreviewScenario.duskStorm => resolve(
          solarClock: SolarClockState(
            window: realClock.window,
            phase: SolarPhase.dusk,
            isNightForTheme: true,
          ),
          weatherCode: 95,
          lightningActiveNow: true,
          windSpeedKmh: 28,
        ),
      AtmospherePreviewScenario.nightClear => resolve(
          solarClock: SolarClockState(
            window: realClock.window,
            phase: SolarPhase.night,
            isNightForTheme: true,
          ),
          weatherCode: 0,
          windSpeedKmh: 5,
        ),
      AtmospherePreviewScenario.nightPreStorm => resolve(
          solarClock: SolarClockState(
            window: realClock.window,
            phase: SolarPhase.night,
            isNightForTheme: true,
          ),
          weatherCode: 3,
          lightningUpcomingSoon: true,
          capeJkg: 1200,
          windSpeedKmh: 24,
        ),
      AtmospherePreviewScenario.nightStorm => resolve(
          solarClock: SolarClockState(
            window: realClock.window,
            phase: SolarPhase.night,
            isNightForTheme: true,
          ),
          weatherCode: 95,
          lightningActiveNow: true,
          windSpeedKmh: 36,
        ),
      AtmospherePreviewScenario.hail => resolve(
          solarClock: SolarClockState(
            window: realClock.window,
            phase: SolarPhase.day,
            isNightForTheme: false,
          ),
          weatherCode: 96,
          lightningActiveNow: true,
          conditionText: 'Tempestade com granizo',
          windSpeedKmh: 40,
        ),
    };
  }

  /// Reproduz a prioridade da doc 09 §5 + `preStorm` e `hasHail` (OS-2).
  static WeatherAtmosphereState resolve({
    required SolarClockState solarClock,
    int? weatherCode,
    int? lightningWmoCode,
    bool lightningActiveNow = false,
    bool lightningUpcomingSoon = false,
    int capeJkg = 0,
    double currentRainMmH = 0,
    String? conditionIcon,
    String? conditionText,
    double? windSpeedKmh,
    int? cloudCoverPct,
    int? windFromDeg,
    int? visibilityKm,
  }) {
    final code = weatherCode ?? lightningWmoCode;
    final text = conditionText ?? '';
    final wind = (windSpeedKmh ?? 10.0).clamp(0.0, 120.0);
    final hasHailFlag =
        code == 96 || code == 99 || _hailRegex.hasMatch(text);

    final SkyWeatherCondition condition;
    if ((code != null && code >= 95 && code <= 99) ||
        lightningActiveNow ||
        _stormRegex.hasMatch(text)) {
      condition = SkyWeatherCondition.thunderstorm;
    } else if ((code != null &&
            ((code >= 51 && code <= 67) || (code >= 80 && code <= 86))) ||
        currentRainMmH >= 0.3 ||
        conditionIcon == 'cloudRain' ||
        _rainRegex.hasMatch(text)) {
      condition = SkyWeatherCondition.rain;
    } else if (lightningUpcomingSoon) {
      // Apenas quando ha previsao explicita de trovoada (WMO 95..99) iminente;
      // CAPE alto isolado no verao brasileiro nao indica tempestade em ceu nublado.
      condition = SkyWeatherCondition.preStorm;
    } else if (code == 45 || code == 48 || _fogRegex.hasMatch(text)) {
      condition = SkyWeatherCondition.fog;
    } else if (code == 2 || _partlyRegex.hasMatch(text)) {
      condition = SkyWeatherCondition.partlyCloudy;
    } else if (code == 3 ||
        conditionIcon == 'cloudSun' ||
        _cloudyRegex.hasMatch(text)) {
      condition = SkyWeatherCondition.cloudy;
    } else {
      condition = SkyWeatherCondition.clear;
    }

    final RainIntensityLevel rainIntensity;
    if (condition == SkyWeatherCondition.thunderstorm) {
      rainIntensity = RainIntensityLevel.heavy;
    } else if (condition == SkyWeatherCondition.rain) {
      if (code == 65 ||
          code == 82 ||
          currentRainMmH >= 6.0 ||
          _heavyRainRegex.hasMatch(text)) {
        rainIntensity = RainIntensityLevel.heavy;
      } else if ((code != null && code >= 51 && code <= 57) ||
          _lightRainRegex.hasMatch(text)) {
        rainIntensity = RainIntensityLevel.light;
      } else {
        rainIntensity = RainIntensityLevel.moderate;
      }
    } else {
      rainIntensity = RainIntensityLevel.none;
    }

    final windTiltDeg = (4 + wind * 0.42).round().clamp(4, 18);
    final phase = solarClock.phase;
    final clearLabel = switch (phase) {
      SolarPhase.dawn => 'Amanhecer limpo',
      SolarPhase.dusk => 'Entardecer limpo',
      SolarPhase.night => 'Noite limpa',
      SolarPhase.day => 'Céu limpo',
    };
    final label = switch (condition) {
      SkyWeatherCondition.clear => clearLabel,
      SkyWeatherCondition.partlyCloudy => 'Parcialmente nublado',
      SkyWeatherCondition.cloudy => 'Nublado',
      SkyWeatherCondition.fog => 'Neblina',
      SkyWeatherCondition.preStorm => 'Pré-tempestade',
      SkyWeatherCondition.rain => 'Chovendo',
      SkyWeatherCondition.thunderstorm =>
        hasHailFlag ? 'Tempestade c/ granizo' : 'Trovoada',
    };

    return WeatherAtmosphereState(
      condition: condition,
      solarPhase: phase,
      isNight: solarClock.isNightForTheme,
      hasRain: condition == SkyWeatherCondition.rain ||
          condition == SkyWeatherCondition.thunderstorm,
      hasLightning: condition == SkyWeatherCondition.thunderstorm,
      hasDistantLightning: condition == SkyWeatherCondition.preStorm,
      hasHail: hasHailFlag,
      hasClouds: condition == SkyWeatherCondition.partlyCloudy ||
          condition == SkyWeatherCondition.cloudy ||
          condition == SkyWeatherCondition.preStorm ||
          condition == SkyWeatherCondition.rain ||
          condition == SkyWeatherCondition.thunderstorm,
      hasMist: condition == SkyWeatherCondition.fog,
      rainIntensity: rainIntensity,
      windTiltDeg: windTiltDeg,
      windSpeedKmh: wind,
      label: label,
      cloudCoverPct: cloudCoverPct,
      rainMmH: currentRainMmH,
      windFromDeg: windFromDeg,
      visibilityKm: visibilityKm,
      capeJkg: capeJkg,
    );
  }

  /// Converte vento real (km/h) para `uWindSpeed` do shader `sky.frag` (OS-1),
  /// com velocidade suficiente para o movimento das nuvens ficar visivel ao vivo.
  double get normalizedShaderWindSpeed =>
      (0.032 + (windSpeedKmh / 45.0) * 0.088).clamp(0.032, 0.12);

  static final RegExp _stormRegex =
      RegExp(r'trovoad|tempestade|raio|granizo', caseSensitive: false);
  static final RegExp _hailRegex =
      RegExp(r'granizo|saraiva', caseSensitive: false);
  static final RegExp _rainRegex =
      RegExp(r'chuva|chov|garoa|pancada', caseSensitive: false);
  static final RegExp _fogRegex =
      RegExp(r'neblina|n[eé]voa|nevoeiro|bruma', caseSensitive: false);
  static final RegExp _partlyRegex =
      RegExp(r'parcialmente', caseSensitive: false);
  static final RegExp _cloudyRegex =
      RegExp(r'nublado|encoberto', caseSensitive: false);
  static final RegExp _heavyRainRegex =
      RegExp(r'forte|intensa', caseSensitive: false);
  static final RegExp _lightRainRegex =
      RegExp(r'garoa|fraca|leve', caseSensitive: false);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is WeatherAtmosphereState &&
            other.condition == condition &&
            other.solarPhase == solarPhase &&
            other.isNight == isNight &&
            other.hasDistantLightning == hasDistantLightning &&
            other.hasHail == hasHail &&
            other.rainIntensity == rainIntensity &&
            other.windTiltDeg == windTiltDeg &&
            other.cloudCoverPct == cloudCoverPct &&
            other.rainMmH == rainMmH &&
            other.windFromDeg == windFromDeg &&
            other.visibilityKm == visibilityKm &&
            other.capeJkg == capeJkg &&
            (other.windSpeedKmh - windSpeedKmh).abs() < 0.5);
  }

  @override
  int get hashCode => Object.hash(
        condition,
        solarPhase,
        isNight,
        hasDistantLightning,
        hasHail,
        rainIntensity,
        windTiltDeg,
        windSpeedKmh.round(),
        cloudCoverPct,
        rainMmH,
        windFromDeg,
        visibilityKm,
        capeJkg,
      );
}

/// Tiers adaptativos de qualidade atmosferica (doc 09 §6).
enum AtmosphereQualityTier {
  minimal(0, 'minimal'),
  eco(1, 'eco'),
  balanced(2, 'balanced'),
  high(3, 'high');

  const AtmosphereQualityTier(this.level, this.label);
  final int level;
  final String label;
}

/// Utilitario puro de continuidade temporal ao suspender/retomar o app (OS-2.3).
///
/// Calcula o avanco deterministico de fase de animacao considerando o tempo real
/// decorrido em background, evitando tanto o congelamento quanto saltos bruscos.
abstract final class AtmosphereContinuityClock {
  static const double maxResumeAdvanceSec = 1800.0;
  static const double particleReconstructThresholdSec = 2.5;

  /// Retorna quantos segundos devem ser somados ao relogio de animacao ao retomar.
  static double computeResumeGapSeconds({
    required DateTime? pausedAtUtc,
    required DateTime resumedAtUtc,
  }) {
    if (pausedAtUtc == null) return 0.0;
    final rawSec = resumedAtUtc.difference(pausedAtUtc).inMicroseconds / 1e6;
    if (rawSec <= 0.0) return 0.0;
    return rawSec.clamp(0.0, maxResumeAdvanceSec);
  }

  /// Indica se as particulas (chuva/respingos) devem ser redistribuidas
  /// suavemente em vez de integradas num unico passo grande.
  static bool shouldReconstructParticles(double gapSeconds) =>
      gapSeconds >= particleReconstructThresholdSec;
}

@immutable
class AtmosphereQualityTierConfig {
  const AtmosphereQualityTierConfig({
    required this.tier,
    required this.useShader,
    required this.fbmOctaves,
    required this.cloudTargetFps,
    required this.rainTargetFps,
    required this.rainDensityScale,
    this.starTargetFps = 20,
    this.mistTargetFps = 22,
  });

  final AtmosphereQualityTier tier;
  final bool useShader;
  final double fbmOctaves;
  final int cloudTargetFps;
  final int rainTargetFps;
  final double rainDensityScale;
  final int starTargetFps;
  final int mistTargetFps;

  static const AtmosphereQualityTierConfig minimal =
      AtmosphereQualityTierConfig(
    tier: AtmosphereQualityTier.minimal,
    useShader: false,
    fbmOctaves: 0,
    cloudTargetFps: 0,
    rainTargetFps: 0,
    rainDensityScale: 0,
    starTargetFps: 0,
    mistTargetFps: 0,
  );

  static const AtmosphereQualityTierConfig eco = AtmosphereQualityTierConfig(
    tier: AtmosphereQualityTier.eco,
    useShader: false,
    fbmOctaves: 0,
    cloudTargetFps: 0,
    rainTargetFps: 0,
    rainDensityScale: 0,
    starTargetFps: 0,
    mistTargetFps: 0,
  );

  static const AtmosphereQualityTierConfig balanced =
      AtmosphereQualityTierConfig(
    tier: AtmosphereQualityTier.balanced,
    useShader: true,
    fbmOctaves: 3,
    cloudTargetFps: 24,
    rainTargetFps: 45,
    rainDensityScale: 0.72,
    starTargetFps: 16,
    mistTargetFps: 18,
  );

  static const AtmosphereQualityTierConfig high = AtmosphereQualityTierConfig(
    tier: AtmosphereQualityTier.high,
    useShader: true,
    fbmOctaves: 5,
    cloudTargetFps: 30,
    rainTargetFps: 60,
    rainDensityScale: 1.0,
    starTargetFps: 22,
    mistTargetFps: 24,
  );

  static AtmosphereQualityTierConfig forTier(AtmosphereQualityTier tier) =>
      switch (tier) {
        AtmosphereQualityTier.minimal => minimal,
        AtmosphereQualityTier.eco => eco,
        AtmosphereQualityTier.balanced => balanced,
        AtmosphereQualityTier.high => high,
      };

  static AtmosphereQualityTierConfig resolve({
    required NetworkQualitySnapshot network,
    required bool disableAnimations,
    AnimationComfortMode comfortMode = AnimationComfortMode.full,
    AtmosphereQualityTier maxTierCap = AtmosphereQualityTier.high,
  }) {
    // Regra soberana do SO (OS-2.8): reducao de movimento do sistema sempre vence.
    if (disableAnimations) return minimal;
    if (comfortMode == AnimationComfortMode.staticOnly) return eco;
    if (network.manualRuralDataSaver || !network.isOnline) return eco;

    final desired = (network.latencySlowDetected ||
            comfortMode == AnimationComfortMode.gentle)
        ? AtmosphereQualityTier.balanced
        : AtmosphereQualityTier.high;
    final effectiveLevel =
        desired.level <= maxTierCap.level ? desired.level : maxTierCap.level;
    return forTier(AtmosphereQualityTier.values[effectiveLevel]);
  }
}
