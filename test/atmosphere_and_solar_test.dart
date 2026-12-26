import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manejo_certo/core/network/network_quality_service.dart';
import 'package:manejo_certo/core/sensors/device_tilt_service.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/repositories/device_preferences_repository.dart';
import 'package:manejo_certo/shared/widgets/animated_weather_hero_icon.dart';
import 'package:manejo_certo/shared/widgets/rain_and_lightning_layer.dart';
import 'package:manejo_certo/shared/widgets/sky_celestial_layer.dart';
import 'package:manejo_certo/shared/widgets/sky_fallback_layers.dart';
import 'package:manejo_certo/shared/widgets/sky_shader_palette.dart';
import 'package:manejo_certo/shared/widgets/weather_sky_background.dart';

void main() {
  group('SolarWindow e DevicePreferences (doc 09 §2 e §4)', () {
    test('valida limites de nascer (03:00-09:00) e por do sol (15:00-22:00)', () {
      expect(SolarWindow.tryParse(sunrise: '05:42', sunset: '18:08'), isNotNull);
      expect(SolarWindow.tryParse(sunrise: '02:59', sunset: '18:00'), isNull);
      expect(SolarWindow.tryParse(sunrise: '09:01', sunset: '18:00'), isNull);
      expect(SolarWindow.tryParse(sunrise: '06:00', sunset: '14:59'), isNull);
      expect(SolarWindow.tryParse(sunrise: '06:00', sunset: '22:01'), isNull);
    });

    test('persiste last_resolved_theme no Drift', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DevicePreferencesRepository(db);

      expect(await repo.readLastResolvedTheme(), isNull);
      await repo.saveLastResolvedTheme(Brightness.dark);
      expect(await repo.readLastResolvedTheme(), Brightness.dark);
      await repo.saveLastResolvedTheme(Brightness.light);
      expect(await repo.readLastResolvedTheme(), Brightness.light);
    });

    test('AppDurations.themeTransition segue os 950 ms oficiais', () {
      expect(AppDurations.themeTransition, const Duration(milliseconds: 950));
    });
  });

  group('WeatherAtmosphere.resolve (doc 09 §5)', () {
    final dayClock = SolarClockState.resolve(
      window: SolarWindow.fallback,
      now: DateTime(2026, 12, 23, 12, 0),
    );
    final duskNightClock = SolarClockState.resolve(
      window: SolarWindow.fallback,
      now: DateTime(2026, 12, 23, 18, 25),
    );

    test('respeita prioridades WMO, raio, chuva, neblina e inclinacao do vento', () {
      final storm = WeatherAtmosphereState.resolve(
        solarClock: dayClock,
        weatherCode: 61,
        lightningActiveNow: true,
        windSpeedKmh: 40,
      );
      expect(storm.condition, SkyWeatherCondition.thunderstorm);
      expect(storm.hasLightning, isTrue);
      expect(storm.hasRain, isTrue);
      expect(storm.rainIntensity, RainIntensityLevel.heavy);
      expect(storm.windTiltDeg, 18); // clamp(4, 18, round(4 + 40 * 0.42))

      final drizzle = WeatherAtmosphereState.resolve(
        solarClock: dayClock,
        weatherCode: 51,
        windSpeedKmh: 0,
      );
      expect(drizzle.condition, SkyWeatherCondition.rain);
      expect(drizzle.rainIntensity, RainIntensityLevel.light);
      expect(drizzle.windTiltDeg, 4);

      final heavyRain = WeatherAtmosphereState.resolve(
        solarClock: dayClock,
        weatherCode: 65,
        currentRainMmH: 8.5,
        windSpeedKmh: 10,
      );
      expect(heavyRain.condition, SkyWeatherCondition.rain);
      expect(heavyRain.rainIntensity, RainIntensityLevel.heavy);
      expect(heavyRain.windTiltDeg, 8);

      final fog = WeatherAtmosphereState.resolve(
        solarClock: dayClock,
        weatherCode: 45,
      );
      expect(fog.condition, SkyWeatherCondition.fog);
      expect(fog.hasMist, isTrue);
      expect(fog.hasClouds, isFalse);

      final clearDusk = WeatherAtmosphereState.resolve(
        solarClock: duskNightClock,
        weatherCode: 0,
      );
      expect(clearDusk.condition, SkyWeatherCondition.clear);
      expect(clearDusk.solarPhase, SolarPhase.dusk);
      expect(clearDusk.isNight, isTrue);
    });
  });

  group('AtmosphereQualityTierConfig (doc 09 §6)', () {
    test('classifica Tiers 0, 1, 2 e 3 corretamente', () {
      const online = NetworkQualitySnapshot(
        isOnline: true,
        transportTypes: [],
        latencySlowDetected: false,
        manualRuralDataSaver: false,
      );
      const slow = NetworkQualitySnapshot(
        isOnline: true,
        transportTypes: [],
        latencySlowDetected: true,
        manualRuralDataSaver: false,
      );
      const eco = NetworkQualitySnapshot(
        isOnline: true,
        transportTypes: [],
        latencySlowDetected: false,
        manualRuralDataSaver: true,
      );
      const offline = NetworkQualitySnapshot(
        isOnline: false,
        transportTypes: [],
        latencySlowDetected: false,
        manualRuralDataSaver: false,
      );

      final t0 = AtmosphereQualityTierConfig.resolve(
        network: online,
        disableAnimations: true,
      );
      expect(t0.tier, AtmosphereQualityTier.minimal);
      expect(t0.useShader, isFalse);

      expect(
        AtmosphereQualityTierConfig.resolve(
          network: eco,
          disableAnimations: false,
        ).tier,
        AtmosphereQualityTier.eco,
      );
      expect(
        AtmosphereQualityTierConfig.resolve(
          network: offline,
          disableAnimations: false,
        ).tier,
        AtmosphereQualityTier.eco,
      );

      final t2 = AtmosphereQualityTierConfig.resolve(
        network: slow,
        disableAnimations: false,
      );
      expect(t2.tier, AtmosphereQualityTier.balanced);
      expect(t2.fbmOctaves, 3);
      expect(t2.cloudTargetFps, 24);
      expect(t2.rainTargetFps, 45);
      expect(t2.rainDensityScale, 0.72);

      final t3 = AtmosphereQualityTierConfig.resolve(
        network: online,
        disableAnimations: false,
      );
      expect(t3.tier, AtmosphereQualityTier.high);
      expect(t3.fbmOctaves, 5);
      expect(t3.cloudTargetFps, 30);
      expect(t3.rainTargetFps, 60);
      expect(t3.rainDensityScale, 1.0);
    });
  });

  group('SkyShaderParams.lerp e overlays de WeatherSkyBackground', () {
    test('lerp interpola suavemente cores e parametros fisicos', () {
      final clearDay = SkyShaderParams.resolve(
        condition: SkyWeatherCondition.clear,
        phase: SolarPhase.day,
        isLightTheme: false,
      );
      final stormNight = SkyShaderParams.resolve(
        condition: SkyWeatherCondition.thunderstorm,
        phase: SolarPhase.night,
        isLightTheme: false,
      );

      final mid = SkyShaderParams.lerp(clearDay, stormNight, 0.5);
      expect(mid.stormMood, closeTo(0.5, 0.001));
      expect(mid.cloudCoverage, closeTo((0.08 + 0.90) / 2, 0.001));
      expect(mid.isCloseTo(clearDay), isFalse);
      expect(SkyShaderParams.lerp(clearDay, stormNight, 1.0), stormNight);
    });

    testWidgets('exibe estrelas a noite e desliga chuva no Tier 1 Eco',
        (tester) async {
      final nightClear = WeatherAtmosphereState.resolve(
        solarClock: SolarClockState.resolve(
          window: SolarWindow.fallback,
          now: DateTime(2026, 12, 23, 22, 0),
        ),
        weatherCode: 0,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: WeatherSkyBackground(
            solarPhase: SolarPhase.night,
            condition: SkyWeatherCondition.clear,
            atmosphere: nightClear,
            tierConfig: AtmosphereQualityTierConfig.eco,
            child: const Text('Conteudo'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NightStarsLayer), findsOneWidget);
      expect(find.byType(SkyFallbackAtmosphereOverlays), findsOneWidget);
      expect(find.byType(RainAndLightningLayer), findsNothing);
    });

    testWidgets('ativa RainAndLightningLayer em tempestade no Tier 3',
        (tester) async {
      final stormDay = WeatherAtmosphereState.resolve(
        solarClock: SolarClockState.resolve(
          window: SolarWindow.fallback,
          now: DateTime(2026, 12, 23, 14, 0),
        ),
        weatherCode: 95,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: WeatherSkyBackground(
            solarPhase: SolarPhase.day,
            condition: SkyWeatherCondition.thunderstorm,
            atmosphere: stormDay,
            tierConfig: AtmosphereQualityTierConfig.high,
            child: const Text('Tempestade'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(RainAndLightningLayer), findsOneWidget);
    });

    test('OS-1/OS-2: preStorm, hasHail, vento real, arco solar e tint de raio', () {
      final nightClock = SolarClockState.resolve(
        window: SolarWindow.fallback,
        now: DateTime(2026, 12, 23, 22, 0),
      );
      final preStorm = WeatherAtmosphereState.resolve(
        solarClock: nightClock,
        weatherCode: 3,
        lightningUpcomingSoon: true,
        windSpeedKmh: 28,
      );
      expect(preStorm.condition, SkyWeatherCondition.preStorm);
      expect(preStorm.hasDistantLightning, isTrue);
      expect(preStorm.hasRain, isFalse);

      // Bug fix: CAPE alto isolado em ceu nublado (comum no verao brasileiro)
      // NAO deve disparar preStorm nem raios — mantem paridade com o Web (Nublado).
      final cloudyHighCape = WeatherAtmosphereState.resolve(
        solarClock: nightClock,
        weatherCode: 3,
        lightningUpcomingSoon: false,
        capeJkg: 1450,
        conditionText: 'Nublado',
        windSpeedKmh: 12,
      );
      expect(cloudyHighCape.condition, SkyWeatherCondition.cloudy);
      expect(cloudyHighCape.hasLightning, isFalse);
      expect(cloudyHighCape.hasDistantLightning, isFalse);
      expect(cloudyHighCape.hasRain, isFalse);

      final hail = WeatherAtmosphereState.resolve(
        solarClock: nightClock,
        weatherCode: 96,
        windSpeedKmh: 40,
      );
      expect(hail.condition, SkyWeatherCondition.thunderstorm);
      expect(hail.hasHail, isTrue);

      final calm = WeatherAtmosphereState.resolve(
        solarClock: nightClock,
        windSpeedKmh: 2,
      );
      expect(
        hail.normalizedShaderWindSpeed,
        greaterThan(calm.normalizedShaderWindSpeed),
      );

      final morning = SkyShaderParams.solarArcPosition(
        phase: SolarPhase.dawn,
        window: SolarWindow.fallback,
        now: DateTime(2026, 12, 23, 5, 30),
      );
      final noon = SkyShaderParams.solarArcPosition(
        phase: SolarPhase.day,
        window: SolarWindow.fallback,
        now: DateTime(2026, 12, 23, 12, 0),
      );
      final evening = SkyShaderParams.solarArcPosition(
        phase: SolarPhase.dusk,
        window: SolarWindow.fallback,
        now: DateTime(2026, 12, 23, 18, 15),
      );
      expect(morning.$1, greaterThan(noon.$1));
      expect(noon.$1, greaterThan(evening.$1));
      expect(noon.$2, greaterThan(morning.$2));

      final dawnStorm = SkyShaderParams.resolve(
        condition: SkyWeatherCondition.thunderstorm,
        phase: SolarPhase.dawn,
        isLightTheme: false,
      );
      final duskStorm = SkyShaderParams.resolve(
        condition: SkyWeatherCondition.thunderstorm,
        phase: SolarPhase.dusk,
        isLightTheme: false,
      );
      final nightStorm = SkyShaderParams.resolve(
        condition: SkyWeatherCondition.thunderstorm,
        phase: SolarPhase.night,
        isLightTheme: false,
      );
      expect(dawnStorm.lightningTint, isNot(equals(nightStorm.lightningTint)));
      expect(duskStorm.lightningTint, isNot(equals(dawnStorm.lightningTint)));
      expect(dawnStorm.horizonStrength, greaterThan(0.5));
      expect(duskStorm.horizonStrength, greaterThan(0.5));

      for (final scenario in AtmospherePreviewScenario.values) {
        final s = WeatherAtmosphereState.forScenario(
          scenario: scenario,
          realClock: nightClock,
        );
        expect(s.label, isNotEmpty);
      }
    });

    testWidgets('ativa relampago distante em preStorm no Tier 3 e oculta no Tier 1 Eco',
        (tester) async {
      final preStormNight = WeatherAtmosphereState.forScenario(
        scenario: AtmospherePreviewScenario.nightPreStorm,
        realClock: SolarClockState.resolve(
          window: SolarWindow.fallback,
          now: DateTime(2026, 12, 23, 22, 0),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: WeatherSkyBackground(
            solarPhase: SolarPhase.night,
            condition: SkyWeatherCondition.preStorm,
            atmosphere: preStormNight,
            tierConfig: AtmosphereQualityTierConfig.high,
            child: const Text('Pre-tempestade'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(RainAndLightningLayer), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: WeatherSkyBackground(
            solarPhase: SolarPhase.night,
            condition: SkyWeatherCondition.preStorm,
            atmosphere: preStormNight,
            tierConfig: AtmosphereQualityTierConfig.eco,
            child: const Text('Pre-tempestade Eco'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RainAndLightningLayer), findsNothing);
    });

    testWidgets('renderiza SkyCelestialLayer em ceu limpo e nublado (sem travar Eco)',
        (tester) async {
      final cloudyDay = WeatherAtmosphereState.forScenario(
        scenario: AtmospherePreviewScenario.cloudy,
        realClock: SolarClockState.resolve(
          window: SolarWindow.fallback,
          now: DateTime(2026, 12, 23, 12, 0),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: WeatherSkyBackground(
            solarPhase: SolarPhase.day,
            condition: SkyWeatherCondition.cloudy,
            atmosphere: cloudyDay,
            tierConfig: AtmosphereQualityTierConfig.eco,
            child: const Text('Nublado'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SkyCelestialLayer), findsOneWidget);
      expect(find.byType(RainAndLightningLayer), findsNothing);
    });
  });

  group('OS-2026-02 — Pacotes 1 a 4 (Frequencia, Continuidade, WCAG 2.3.1, Parallax e Hero)', () {
    test('AtmosphereContinuityClock calcula avanco real e reconstrucao pos-background', () {
      final paused = DateTime.utc(2026, 12, 23, 18, 0, 0);
      expect(
        AtmosphereContinuityClock.computeResumeGapSeconds(
          pausedAtUtc: null,
          resumedAtUtc: paused,
        ),
        0.0,
      );
      final shortGap = AtmosphereContinuityClock.computeResumeGapSeconds(
        pausedAtUtc: paused,
        resumedAtUtc: paused.add(const Duration(milliseconds: 1200)),
      );
      expect(shortGap, closeTo(1.2, 0.01));
      expect(AtmosphereContinuityClock.shouldReconstructParticles(shortGap), isFalse);

      final longGap = AtmosphereContinuityClock.computeResumeGapSeconds(
        pausedAtUtc: paused,
        resumedAtUtc: paused.add(const Duration(minutes: 5)),
      );
      expect(longGap, closeTo(300.0, 0.01));
      expect(AtmosphereContinuityClock.shouldReconstructParticles(longGap), isTrue);

      final cappedGap = AtmosphereContinuityClock.computeResumeGapSeconds(
        pausedAtUtc: paused,
        resumedAtUtc: paused.add(const Duration(hours: 6)),
      );
      expect(cappedGap, AtmosphereContinuityClock.maxResumeAdvanceSec);
    });

    test('WCAG 2.3.1: politica de flashes e soberania do SO funcionam corretamente', () {
      expect(WcagLightningPolicy.maxFlashesPerSecond, lessThan(3));
      expect(WcagLightningPolicy.minBoltIntervalSec, greaterThanOrEqualTo(2.5));
      expect(WcagLightningPolicy.maxFullFlashAlpha, lessThanOrEqualTo(0.30));

      const full = AtmosphereAccessibilitySettings(
        comfortMode: AnimationComfortMode.full,
        disableLightningFlashes: false,
      );
      const fullNoFlash = AtmosphereAccessibilitySettings(
        comfortMode: AnimationComfortMode.full,
        disableLightningFlashes: true,
      );
      const gentle = AtmosphereAccessibilitySettings(
        comfortMode: AnimationComfortMode.gentle,
      );
      const staticMode = AtmosphereAccessibilitySettings(
        comfortMode: AnimationComfortMode.staticOnly,
      );

      // Soberania do SO: mesmo em Completas, disableAnimations do SO desliga tudo.
      expect(full.allowLightningFlashes(osDisableAnimations: true), isFalse);
      expect(full.allowSensorParallax(osDisableAnimations: true), isFalse);
      expect(full.allowLightningFlashes(osDisableAnimations: false), isTrue);
      expect(full.allowSensorParallax(osDisableAnimations: false), isTrue);

      // Opcao explicita WCAG desliga flashes mantendo modo Completo.
      expect(fullNoFlash.allowLightningFlashes(osDisableAnimations: false), isFalse);
      expect(fullNoFlash.allowSensorParallax(osDisableAnimations: false), isTrue);

      // Modo Suave permite alternar flashes livremente (desligando quando marcado) e desliga parallax.
      const gentleNoFlash = AtmosphereAccessibilitySettings(
        comfortMode: AnimationComfortMode.gentle,
        disableLightningFlashes: true,
      );
      expect(gentle.allowLightningFlashes(osDisableAnimations: false), isTrue);
      expect(gentleNoFlash.allowLightningFlashes(osDisableAnimations: false), isFalse);
      expect(gentle.allowSensorParallax(osDisableAnimations: false), isFalse);
      expect(staticMode.allowLightningFlashes(osDisableAnimations: false), isFalse);
      expect(staticMode.allowSensorParallax(osDisableAnimations: false), isFalse);

      // Opt-in explicito "Forcar animacoes neste app" ignora trava do SO mantendo respeito ao switch de raios.
      const forcedFull = AtmosphereAccessibilitySettings(
        comfortMode: AnimationComfortMode.full,
        disableLightningFlashes: false,
        ignoreOsReducedMotion: true,
      );
      expect(forcedFull.allowLightningFlashes(osDisableAnimations: true), isTrue);
      expect(forcedFull.allowSensorParallax(osDisableAnimations: true), isTrue);
      expect(
        forcedFull.copyWith(disableLightningFlashes: true).allowLightningFlashes(
              osDisableAnimations: true,
            ),
        isFalse,
      );

      const online = NetworkQualitySnapshot(
        isOnline: true,
        transportTypes: [],
        latencySlowDetected: false,
        manualRuralDataSaver: false,
      );
      // SO com reducao de movimento vence mesmo quando modo interno e Completo.
      expect(
        AtmosphereQualityTierConfig.resolve(
          network: online,
          disableAnimations: true,
          comfortMode: AnimationComfortMode.full,
        ).tier,
        AtmosphereQualityTier.minimal,
      );
      expect(
        AtmosphereQualityTierConfig.resolve(
          network: online,
          disableAnimations: false,
          comfortMode: AnimationComfortMode.staticOnly,
        ).tier,
        AtmosphereQualityTier.eco,
      );
      expect(
        AtmosphereQualityTierConfig.resolve(
          network: online,
          disableAnimations: false,
          comfortMode: AnimationComfortMode.gentle,
        ).tier,
        AtmosphereQualityTier.balanced,
      );
    });

    test('persiste modo de animacao e desativacao de flashes WCAG no Drift', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DevicePreferencesRepository(db);

      expect(await repo.readAnimationComfortMode(), AnimationComfortMode.full);
      expect(await repo.readDisableLightningFlashes(), isFalse);

      await repo.saveAnimationComfortMode(AnimationComfortMode.gentle);
      await repo.saveDisableLightningFlashes(true);
      expect(await repo.readAnimationComfortMode(), AnimationComfortMode.gentle);
      expect(await repo.readDisableLightningFlashes(), isTrue);
    });

    test('DeviceTiltService aplica clamping, zona morta e fallback sem sensor', () async {
      final smooth = DeviceTiltService.smoothOffset(
        Offset.zero,
        const Offset(5.0, -5.0),
        factor: 0.5,
      );
      expect(smooth.dx, closeTo(0.5, 0.001));
      expect(smooth.dy, closeTo(-0.5, 0.001));

      // Dentro da zona morta nao oscila
      final stable = DeviceTiltService.smoothOffset(
        const Offset(0.2, 0.2),
        const Offset(0.202, 0.201),
        deadzone: 0.01,
      );
      expect(stable, const Offset(0.2, 0.2));

      final nonAndroid = DeviceTiltService(isAndroidOverride: false);
      expect(nonAndroid.isPlatformSupported, isFalse);
      final first = await nonAndroid.watchTilt().first;
      expect(first.available, isFalse);
      expect(first.offset, Offset.zero);
    });

    testWidgets('crossfade e dispose seguro com relampago ativo sem erro de ValueNotifier',
        (tester) async {
      final storm = WeatherAtmosphereState.forScenario(
        scenario: AtmospherePreviewScenario.nightStorm,
        realClock: SolarClockState.resolve(
          window: SolarWindow.fallback,
          now: DateTime(2026, 12, 23, 22, 0),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: WeatherSkyBackground(
            solarPhase: SolarPhase.night,
            condition: SkyWeatherCondition.thunderstorm,
            atmosphere: storm,
            tierConfig: AtmosphereQualityTierConfig.high,
            child: const Text('Tempestade'),
          ),
        ),
      );
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      // Desmontar com raio potencialmente ativo nao pode disparar FlutterError
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    });

    testWidgets('AnimatedWeatherHeroIcon renderiza todas as condicoes sem overflow',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Wrap(
              children: [
                for (final cond in SkyWeatherCondition.values)
                  AnimatedWeatherHeroIcon(
                    condition: cond,
                    solarPhase: cond == SkyWeatherCondition.clear
                        ? SolarPhase.night
                        : SolarPhase.day,
                    size: 56,
                    animate: true,
                    allowFlashPulse: true,
                  ),
              ],
            ),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(AnimatedWeatherHeroIcon), findsNWidgets(SkyWeatherCondition.values.length));
      expect(tester.takeException(), isNull);
    });
  });
}
