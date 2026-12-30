import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/shared/widgets/rain_and_lightning_layer.dart';
import 'package:manejo_certo/shared/widgets/sky_scene_params.dart';
import 'package:manejo_certo/shared/widgets/volumetric_sky_layer.dart';
import 'package:manejo_certo/shared/widgets/weather_sky_background.dart';

const _window = SolarWindow(
  sunriseTime: '05:10',
  sunsetTime: '18:24',
  sunriseMin: 310,
  sunsetMin: 1104,
);

SkySceneParams _params({
  int code = 0,
  int hour = 12,
  int minute = 0,
  int? cover,
  double rainMmH = 0,
  int? windFrom,
  int? visibility,
  double wind = 10,
}) {
  final now = DateTime(2026, 12, 23, hour, minute);
  return SkySceneParams.resolve(
    atmosphere: WeatherAtmosphereState.resolve(
      solarClock: SolarClockState.resolve(window: _window, now: now),
      weatherCode: code,
      currentRainMmH: rainMmH,
      windSpeedKmh: wind,
      cloudCoverPct: cover,
      windFromDeg: windFrom,
      visibilityKm: visibility,
    ),
    window: _window,
    now: now,
  );
}

void main() {
  group('SkySceneParams', () {
    test('cada condicao usa os valores do canvas', () {
      expect(_params(code: 0).coverage, 0);
      expect(_params(code: 2).coverage, .46);
      expect(_params(code: 3).coverage, .80);
      expect(_params(code: 45).fog, 1.5);
      expect(_params(code: 95).storm, 1);
      expect(_params(code: 95).rain, 1);
    });

    test('cobertura de nuvens acompanha a previsao sem trocar a condicao', () {
      expect(_params(code: 0, cover: 100).coverage, lessThanOrEqualTo(.30));
      expect(_params(code: 3, cover: 10).coverage, greaterThanOrEqualTo(.70));
      expect(
        _params(code: 2, cover: 30).coverage,
        lessThan(_params(code: 2, cover: 65).coverage),
      );
      // Zero fora de ceu limpo e dado ausente.
      expect(_params(code: 2, cover: 0).coverage, .46);
    });

    test('mais milimetros por hora, mais chuva na tela', () {
      final light = _params(code: 63, rainMmH: .5).rain;
      final moderate = _params(code: 63, rainMmH: 3).rain;
      final heavy = _params(code: 63, rainMmH: 12).rain;
      expect(light, lessThan(moderate));
      expect(moderate, lessThan(heavy));
      expect(_params(code: 0).rain, 0);
    });

    test('vento do leste leva nuvens e chuva para a esquerda', () {
      expect(_params(windFrom: 90).driftPerSecond, isNegative);
      expect(_params(windFrom: 270).driftPerSecond, isPositive);
      expect(_params(windFrom: 90, code: 63).rainTilt, isNegative);
      expect(
        _params(wind: 40).driftPerSecond,
        greaterThan(_params(wind: 5).driftPerSecond),
      );
    });

    test('visibilidade baixa deixa o ar leitoso', () {
      expect(_params(visibility: 10).fog, 0);
      expect(_params(visibility: 1).fog, greaterThan(.3));
    });

    test('noite e dia seguem o relogio solar', () {
      expect(_params(hour: 12).night, 0);
      expect(_params(hour: 23).night, 1);
      expect(_params(hour: 18, minute: 10).dusk, greaterThan(.5));
      expect(_params(hour: 12).dusk, 0);
    });

    test('sol nunca passa atras do texto do topo', () {
      // Texto do topo em um celular de 390 x 844, com folga lateral.
      const text = Rect.fromLTRB(.22, .14, .78, .34);
      const radiusY = .031, radiusX = .031 * 844 / 390;
      for (var m = _window.sunriseMin; m <= _window.sunsetMin; m += 5) {
        final p = _params(hour: m ~/ 60, minute: m % 60);
        final sun = Rect.fromCenter(
          center: Offset(p.sunX, 1 - p.sunY),
          width: radiusX * 2,
          height: radiusY * 2,
        );
        expect(sun.overlaps(text), isFalse, reason: 'minuto $m: $sun');
      }
    });

    test('simulador usa um horario tipico da fase escolhida', () {
      final noon = DateTime(2026, 12, 23, 12);
      double at(SolarPhase phase) => SkySceneParams.sceneMinute(
            phase: phase,
            window: _window,
            now: noon,
          );
      expect(at(SolarPhase.day), 720);
      expect(at(SolarPhase.night), 22 * 60);
      expect(at(SolarPhase.dusk), closeTo(1104, 40));
      expect(at(SolarPhase.dawn), closeTo(310, 40));
    });

    test('transicao termina na cena nova e nao arrasta sol ate a lua', () {
      final day = _params(hour: 12);
      final night = _params(hour: 23);
      expect(SkySceneParams.lerp(day, night, 1), same(night));
      final early = SkySceneParams.lerp(day, night, .2);
      expect(early.sunX, day.sunX);
      final late = SkySceneParams.lerp(day, night, .8);
      expect(late.sunX, night.sunX);
    });
  });

  group('SkyLightningDirector', () {
    test('respeita pelo menos 4 segundos entre clarões', () {
      final director = SkyLightningDirector(random: math.Random(3));
      final starts = <double>[];
      var previous = 0.0;
      for (var i = 0; i < 120 * 30; i++) {
        director.advance(1 / 30, near: true, distant: false);
        final now = director.flash.intensity;
        if (now > previous + .3) starts.add(i / 30);
        previous = now;
      }
      expect(starts.length, inInclusiveRange(15, 31));
      for (var i = 1; i < starts.length; i++) {
        expect(starts[i] - starts[i - 1], greaterThanOrEqualTo(3.95));
      }
    });

    test('sem trovoada nao ha clarao', () {
      final director = SkyLightningDirector();
      for (var i = 0; i < 300; i++) {
        director.advance(1 / 30, near: false, distant: false);
        expect(director.flash.intensity, 0);
      }
    });
  });

  group('SkyPerformanceGuard', () {
    bool run(double ms, AtmosphereQualityTier tier, {int frames = 400}) {
      final guard = SkyPerformanceGuard();
      for (var i = 0; i < frames; i++) {
        if (guard.add(ms, tier)) return true;
      }
      return false;
    }

    test('baixa o nivel so quando os quadros sao lentos de forma continua', () {
      expect(run(12, AtmosphereQualityTier.high), isFalse);
      expect(run(40, AtmosphereQualityTier.high), isTrue);
      expect(run(30, AtmosphereQualityTier.balanced), isFalse);
      expect(run(45, AtmosphereQualityTier.balanced), isTrue);
      expect(run(90, AtmosphereQualityTier.high, frames: 45), isFalse);
    });

    test('engasgos isolados nao derrubam a qualidade', () {
      final guard = SkyPerformanceGuard();
      for (var i = 0; i < 900; i++) {
        final ms = i % 5 == 0 ? 60.0 : 10.0;
        expect(guard.add(ms, AtmosphereQualityTier.high), isFalse);
      }
    });
  });

  group('WeatherSkyBackground com o ceu volumetrico', () {
    tearDown(SkySceneAssets.debugReset);

    Future<void> pump(
      WidgetTester tester, {
      required AtmosphereQualityTierConfig tier,
      int code = 63,
    }) async {
      await tester.runAsync(SkySceneAssets.load);
      expect(SkySceneAssets.instance, isNotNull);
      final now = DateTime(2026, 12, 23, 14);
      final clock = SolarClockState.resolve(window: _window, now: now);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: WeatherSkyBackground(
            solarPhase: clock.phase,
            solarWindow: _window,
            debugNow: now,
            atmosphere: WeatherAtmosphereState.resolve(
              solarClock: clock,
              weatherCode: code,
              windSpeedKmh: 10,
            ),
            tierConfig: tier,
            child: const Text('conteudo'),
          ),
        ),
      );
    }

    testWidgets('substitui as camadas antigas e anima', (tester) async {
      await pump(tester, tier: AtmosphereQualityTierConfig.high);
      expect(find.byType(VolumetricSkyLayer), findsOneWidget);
      expect(find.byType(RainAndLightningLayer), findsNothing);
      expect(find.text('conteudo'), findsOneWidget);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 34));
      }
      expect(tester.takeException(), isNull);
      expect(SchedulerBinding.instance.transientCallbackCount, greaterThan(0));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('niveis economicos mostram uma imagem parada', (tester) async {
      for (final tier in [
        AtmosphereQualityTierConfig.eco,
        AtmosphereQualityTierConfig.minimal,
      ]) {
        await pump(tester, tier: tier);
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(VolumetricSkyLayer), findsOneWidget);
        expect(SchedulerBinding.instance.transientCallbackCount, 0);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('granizo acrescenta so as pedras', (tester) async {
      await pump(tester, tier: AtmosphereQualityTierConfig.high, code: 96);
      final hail = tester.widget<RainAndLightningLayer>(
        find.byType(RainAndLightningLayer),
      );
      expect(hail.hailOnly, isTrue);
      expect(hail.hasLightning, isFalse);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('sem os shaders, o ceu de reserva continua', (tester) async {
      SkySceneAssets.debugReset();
      final clock = SolarClockState.resolve(
        window: _window,
        now: DateTime(2026, 12, 23, 14),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: WeatherSkyBackground(
            solarPhase: clock.phase,
            atmosphere: WeatherAtmosphereState.resolve(
              solarClock: clock,
              weatherCode: 63,
            ),
            tierConfig: AtmosphereQualityTierConfig.high,
            child: const Text('conteudo'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(VolumetricSkyLayer), findsNothing);
      expect(find.byType(RainAndLightningLayer), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
