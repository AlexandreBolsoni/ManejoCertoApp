import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Fases solares equivalentes a `ManejoCerto/src/core/theme/solarCycle.ts`.
enum SolarPhase {
  dawn('Amanhecer'),
  day('Dia'),
  dusk('Entardecer'),
  night('Noite');

  const SolarPhase(this.label);
  final String label;
}

/// Condicoes atmosfericas equivalentes a `weatherAtmosphere.ts` + `preStorm` (OS-2).
enum SkyWeatherCondition {
  clear,
  partlyCloudy,
  cloudy,
  fog,
  preStorm,
  rain,
  thunderstorm,
}

/// Janela solar (minutos desde meia-noite).
@immutable
class SolarWindow {
  const SolarWindow({
    required this.sunriseTime,
    required this.sunsetTime,
    required this.sunriseMin,
    required this.sunsetMin,
  });

  static const SolarWindow fallback = SolarWindow(
    sunriseTime: '05:30',
    sunsetTime: '18:15',
    sunriseMin: 5 * 60 + 30,
    sunsetMin: 18 * 60 + 15,
  );

  final String sunriseTime;
  final String sunsetTime;
  final int sunriseMin;
  final int sunsetMin;

  static int? parseClockMinutes(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(raw);
    if (match == null) return null;
    final hours = int.tryParse(match.group(1)!);
    final minutes = int.tryParse(match.group(2)!);
    if (hours == null ||
        minutes == null ||
        hours < 0 ||
        hours > 23 ||
        minutes < 0 ||
        minutes > 59) {
      return null;
    }
    return hours * 60 + minutes;
  }

  static String formatMinutes(int totalMin) {
    final clamped = ((totalMin % 1440) + 1440) % 1440;
    final h = (clamped ~/ 60).toString().padLeft(2, '0');
    final m = (clamped % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  static const int minValidSunriseMin = 180; // 03:00
  static const int maxValidSunriseMin = 540; // 09:00
  static const int minValidSunsetMin = 900; // 15:00
  static const int maxValidSunsetMin = 1320; // 22:00

  static SolarWindow? tryParse({String? sunrise, String? sunset}) {
    final sr = parseClockMinutes(sunrise);
    final ss = parseClockMinutes(sunset);
    if (sr == null ||
        ss == null ||
        sr < minValidSunriseMin ||
        sr > maxValidSunriseMin ||
        ss < minValidSunsetMin ||
        ss > maxValidSunsetMin ||
        ss <= sr) {
      return null;
    }
    return SolarWindow(
      sunriseTime: formatMinutes(sr),
      sunsetTime: formatMinutes(ss),
      sunriseMin: sr,
      sunsetMin: ss,
    );
  }
}

/// Estado completo do relogio solar no instante atual.
@immutable
class SolarClockState {
  const SolarClockState({
    required this.window,
    required this.phase,
    required this.isNightForTheme,
  });

  final SolarWindow window;
  final SolarPhase phase;

  /// True entre o por do sol e o nascer do sol (virada automatica do Modo Claro).
  final bool isNightForTheme;

  /// Janelas de transicao fieis a `solarCycle.ts:24-28`.
  static const int dawnBeforeSunriseMin = 35;
  static const int dawnAfterSunriseMin = 55;
  static const int duskBeforeSunsetMin = 50;
  static const int duskAfterSunsetMin = 35;

  static SolarClockState resolve({
    SolarWindow window = SolarWindow.fallback,
    DateTime? now,
  }) {
    final dt = now ?? DateTime.now();
    final nowMin = dt.hour * 60 + dt.minute;
    final dawnStart = (window.sunriseMin - dawnBeforeSunriseMin).clamp(0, 1440);
    final dawnEnd = window.sunriseMin + dawnAfterSunriseMin;
    final duskStart = window.sunsetMin - duskBeforeSunsetMin;
    final duskEnd = (window.sunsetMin + duskAfterSunsetMin).clamp(0, 1440);

    final SolarPhase phase;
    if (nowMin >= dawnStart && nowMin < dawnEnd) {
      phase = SolarPhase.dawn;
    } else if (nowMin >= dawnEnd && nowMin < duskStart) {
      phase = SolarPhase.day;
    } else if (nowMin >= duskStart && nowMin < duskEnd) {
      phase = SolarPhase.dusk;
    } else {
      phase = SolarPhase.night;
    }

    final isNightForTheme =
        nowMin < window.sunriseMin || nowMin >= window.sunsetMin;

    return SolarClockState(
      window: window,
      phase: phase,
      isNightForTheme: isNightForTheme,
    );
  }

  /// Cor da barra do sistema operacional (`ThemeContext.tsx:47-56`).
  Color chromeColor({required Brightness resolvedBrightness}) {
    if (resolvedBrightness == Brightness.dark) {
      return switch (phase) {
        SolarPhase.dusk => AppColors.chromeDarkDusk,
        SolarPhase.dawn => AppColors.chromeDarkDawn,
        _ => AppColors.chromeDarkDay,
      };
    }
    return switch (phase) {
      SolarPhase.dawn => AppColors.chromeLightDawn,
      SolarPhase.dusk => AppColors.chromeLightDusk,
      _ => AppColors.chromeLightDay,
    };
  }
}

/// Gradientes atmosfericos portados diretamente de `ManejoCerto/src/dashboard.css`
/// (linhas 11629-11874 para escuro e 12505-12685 para claro).
class WeatherSkyPalette {
  const WeatherSkyPalette._();

  static List<Color> gradientFor({
    required SkyWeatherCondition condition,
    required SolarPhase phase,
    required bool isLightTheme,
  }) {
    if (isLightTheme) {
      return switch ((condition, phase)) {
        (SkyWeatherCondition.clear, SolarPhase.day) => const [
            Color(0xFF499CEB),
            Color(0xFF78BFF7),
            Color(0xFFB5DDFA),
            Color(0xFFE2F0FC),
          ],
        (SkyWeatherCondition.partlyCloudy, SolarPhase.day) => const [
            Color(0xFF5492D4),
            Color(0xFF84B4E4),
            Color(0xFFBDD9F3),
            Color(0xFFE3EEF9),
          ],
        (SkyWeatherCondition.cloudy, SolarPhase.day) => const [
            Color(0xFF7490AE),
            Color(0xFF9DB4CB),
            Color(0xFFC7D5E3),
            Color(0xFFE5ECF3),
          ],
        (SkyWeatherCondition.fog, SolarPhase.day) => const [
            Color(0xFFCAB286),
            Color(0xFFE0CCA7),
            Color(0xFFEFE4CC),
            Color(0xFFF7F1E4),
          ],
        (SkyWeatherCondition.rain, SolarPhase.day) => const [
            Color(0xFF6482A0),
            Color(0xFF8AA3BC),
            Color(0xFFB5C7D8),
            Color(0xFFDDE6EF),
          ],
        (SkyWeatherCondition.preStorm, SolarPhase.day) => const [
            Color(0xFF566B8A),
            Color(0xFF7D90AB),
            Color(0xFFAAB8C9),
            Color(0xFFD5DCE6),
          ],
        (SkyWeatherCondition.thunderstorm, SolarPhase.day) => const [
            Color(0xFF4C5E78),
            Color(0xFF6D7F99),
            Color(0xFF9DAAC0),
            Color(0xFFD4DCE8),
          ],
        (SkyWeatherCondition.clear, SolarPhase.dawn) => const [
            Color(0xFF5892D8),
            Color(0xFF96C1EB),
            Color(0xFFF6D286),
            Color(0xFFFCE6AE),
            Color(0xFFFFF4D6),
          ],
        (SkyWeatherCondition.partlyCloudy, SolarPhase.dawn) => const [
            Color(0xFF6897CF),
            Color(0xFFA5C3E1),
            Color(0xFFF2D399),
            Color(0xFFFBE7BE),
            Color(0xFFFDF4E0),
          ],
        (SkyWeatherCondition.cloudy, SolarPhase.dawn) => const [
            Color(0xFF7B91AD),
            Color(0xFFB1BBC8),
            Color(0xFFE4D3B4),
            Color(0xFFF4EBDC),
          ],
        (SkyWeatherCondition.fog, SolarPhase.dawn) => const [
            Color(0xFFB3A48C),
            Color(0xFFD8C5A2),
            Color(0xFFF0DEC0),
            Color(0xFFFAF2E3),
          ],
        (SkyWeatherCondition.rain, SolarPhase.dawn) => const [
            Color(0xFF687D96),
            Color(0xFF92A1B3),
            Color(0xFFC8C0B6),
            Color(0xFFE4E2DE),
          ],
        (SkyWeatherCondition.preStorm, SolarPhase.dawn) => const [
            Color(0xFF596A84),
            Color(0xFF828EA0),
            Color(0xFFBEABA0),
            Color(0xFFE0D6CE),
          ],
        (SkyWeatherCondition.thunderstorm, SolarPhase.dawn) => const [
            Color(0xFF515F74),
            Color(0xFF768090),
            Color(0xFFA7A09E),
            Color(0xFFD6D3D2),
          ],
        (SkyWeatherCondition.clear, SolarPhase.dusk) => const [
            Color(0xFF4B67A1),
            Color(0xFF946F96),
            Color(0xFFE69158),
            Color(0xFFF4B97E),
            Color(0xFFF9DBB7),
          ],
        (SkyWeatherCondition.partlyCloudy, SolarPhase.dusk) => const [
            Color(0xFF556D9D),
            Color(0xFF937591),
            Color(0xFFDF9665),
            Color(0xFFF1BF8C),
            Color(0xFFF8DEC0),
          ],
        (SkyWeatherCondition.cloudy, SolarPhase.dusk) => const [
            Color(0xFF66738E),
            Color(0xFF8F8592),
            Color(0xFFC89F88),
            Color(0xFFE8D2C4),
          ],
        (SkyWeatherCondition.fog, SolarPhase.dusk) => const [
            Color(0xFF8B7D7A),
            Color(0xFFB99780),
            Color(0xFFDFBEA4),
            Color(0xFFF2DFCE),
          ],
        (SkyWeatherCondition.rain, SolarPhase.dusk) => const [
            Color(0xFF53637A),
            Color(0xFF7C7D8D),
            Color(0xFFB09892),
            Color(0xFFDCD2CE),
          ],
        (SkyWeatherCondition.preStorm, SolarPhase.dusk) => const [
            Color(0xFF47546C),
            Color(0xFF6E6B7E),
            Color(0xFFA88C8C),
            Color(0xFFD5C4C0),
          ],
        (SkyWeatherCondition.thunderstorm, SolarPhase.dusk) => const [
            Color(0xFF414D62),
            Color(0xFF656779),
            Color(0xFF9D8E92),
            Color(0xFFC9BFC0),
          ],
        (_, SolarPhase.night) => const [
            Color(0xFF060B18),
            Color(0xFF0D1833),
            Color(0xFF15274D),
            Color(0xFF1D3361),
          ],
      };
    }

    return switch ((condition, phase)) {
      (SkyWeatherCondition.clear, SolarPhase.day) => const [
          Color(0xFF145CB8),
          Color(0xFF2478D6),
          Color(0xFF4598EB),
          Color(0xFF6EB4F5),
        ],
      (SkyWeatherCondition.clear, SolarPhase.dawn) => const [
          Color(0xFF13264D),
          Color(0xFF244278),
          Color(0xFF6E5638),
          Color(0xFFB07834),
          Color(0xFFCF943E),
        ],
      (SkyWeatherCondition.clear, SolarPhase.dusk) => const [
          Color(0xFF0E152E),
          Color(0xFF251E42),
          Color(0xFF6A322E),
          Color(0xFFA84A28),
          Color(0xFFC7622C),
        ],
      (SkyWeatherCondition.clear, SolarPhase.night) => const [
          Color(0xFF060B18),
          Color(0xFF0D1833),
          Color(0xFF15274D),
          Color(0xFF1D3361),
        ],
      (SkyWeatherCondition.partlyCloudy, SolarPhase.day) => const [
          Color(0xFF254F94),
          Color(0xFF3B6CB3),
          Color(0xFF5382C4),
          Color(0xFF6893CE),
        ],
      (SkyWeatherCondition.partlyCloudy, SolarPhase.dawn) => const [
          Color(0xFF192B4C),
          Color(0xFF2F4770),
          Color(0xFF745E45),
          Color(0xFFA87942),
        ],
      (SkyWeatherCondition.partlyCloudy, SolarPhase.dusk) => const [
          Color(0xFF111830),
          Color(0xFF2B2544),
          Color(0xFF6B3B36),
          Color(0xFF9C5032),
        ],
      (SkyWeatherCondition.partlyCloudy, SolarPhase.night) => const [
          Color(0xFF0A1222),
          Color(0xFF14223B),
          Color(0xFF1F3152),
          Color(0xFF273B5E),
        ],
      (SkyWeatherCondition.cloudy, SolarPhase.day) => const [
          Color(0xFF2C4B7A),
          Color(0xFF436594),
          Color(0xFF5C7DA8),
          Color(0xFF6F8EB5),
        ],
      (SkyWeatherCondition.cloudy, SolarPhase.dawn) => const [
          Color(0xFF1F2C42),
          Color(0xFF384559),
          Color(0xFF635648),
          Color(0xFF7F664B),
        ],
      (SkyWeatherCondition.cloudy, SolarPhase.dusk) => const [
          Color(0xFF161B2C),
          Color(0xFF2C283B),
          Color(0xFF593A38),
          Color(0xFF75463A),
        ],
      (SkyWeatherCondition.cloudy, SolarPhase.night) => const [
          Color(0xFF0F1624),
          Color(0xFF192336),
          Color(0xFF243147),
          Color(0xFF2D3B52),
        ],
      (SkyWeatherCondition.fog, SolarPhase.day) => const [
          Color(0xFFA5906A),
          Color(0xFF957E58),
          Color(0xFF826C49),
          Color(0xFF6D5A3D),
        ],
      (SkyWeatherCondition.fog, SolarPhase.dawn) => const [
          Color(0xFF403A35),
          Color(0xFF6A5942),
          Color(0xFF997C4D),
          Color(0xFFB39058),
        ],
      (SkyWeatherCondition.fog, SolarPhase.dusk) => const [
          Color(0xFF27202B),
          Color(0xFF4C3431),
          Color(0xFF754836),
          Color(0xFF5C3A2D),
        ],
      (SkyWeatherCondition.fog, SolarPhase.night) => const [
          Color(0xFF242019),
          Color(0xFF342E25),
          Color(0xFF433B30),
          Color(0xFF362F26),
        ],
      (SkyWeatherCondition.rain, SolarPhase.day) => const [
          Color(0xFF243547),
          Color(0xFF33475C),
          Color(0xFF425970),
          Color(0xFF4F6780),
        ],
      (SkyWeatherCondition.preStorm, SolarPhase.day) => const [
          Color(0xFF1A2538),
          Color(0xFF28364F),
          Color(0xFF354663),
          Color(0xFF425372),
        ],
      (SkyWeatherCondition.rain, SolarPhase.dawn) => const [
          Color(0xFF182230),
          Color(0xFF2A3542),
          Color(0xFF4A463D),
          Color(0xFF615544),
        ],
      (SkyWeatherCondition.preStorm, SolarPhase.dawn) => const [
          Color(0xFF141C2B),
          Color(0xFF242B3E),
          Color(0xFF543C34),
          Color(0xFF8C5A34),
        ],
      (SkyWeatherCondition.rain, SolarPhase.dusk) => const [
          Color(0xFF121726),
          Color(0xFF252336),
          Color(0xFF463136),
          Color(0xFF5C3B36),
        ],
      (SkyWeatherCondition.preStorm, SolarPhase.dusk) => const [
          Color(0xFF0F1324),
          Color(0xFF261D38),
          Color(0xFF542830),
          Color(0xFF8A3E2A),
        ],
      (SkyWeatherCondition.rain, SolarPhase.night) => const [
          Color(0xFF0B131E),
          Color(0xFF132030),
          Color(0xFF1D2E42),
          Color(0xFF24374D),
        ],
      (SkyWeatherCondition.preStorm, SolarPhase.night) => const [
          Color(0xFF080D1A),
          Color(0xFF141D36),
          Color(0xFF212B4A),
          Color(0xFF2C3558),
        ],
      (SkyWeatherCondition.thunderstorm, SolarPhase.day) => const [
          Color(0xFF141C2B),
          Color(0xFF1F2B3F),
          Color(0xFF2B3A52),
          Color(0xFF34455E),
        ],
      (SkyWeatherCondition.thunderstorm, SolarPhase.dawn) => const [
          Color(0xFF111724),
          Color(0xFF202533),
          Color(0xFF4C3328),
          Color(0xFF8C532A),
        ],
      (SkyWeatherCondition.thunderstorm, SolarPhase.dusk) => const [
          Color(0xFF0D101F),
          Color(0xFF221836),
          Color(0xFF5A2530),
          Color(0xFF933A28),
        ],
      (SkyWeatherCondition.thunderstorm, SolarPhase.night) => const [
          Color(0xFF070B14),
          Color(0xFF101828),
          Color(0xFF192338),
          Color(0xFF202C44),
        ],
    };
  }
}
