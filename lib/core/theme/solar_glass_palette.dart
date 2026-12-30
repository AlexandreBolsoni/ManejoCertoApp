import 'package:flutter/material.dart';

import 'solar_cycle.dart';

/// Harmonizacao translucida oficial por fase solar e condicao climatica (§3.3 da
/// Biblia Visual `08-sistema-visual-design-system-e-telas.md` — v2.15.0).
@immutable
class SolarGlassPalette {
  const SolarGlassPalette({
    required this.cardBg,
    required this.cardSubtleBg,
    required this.cardBorder,
    required this.sidebarBg,
    required this.mobileNavBg,
    required this.heroTitleColor,
    required this.heroLocationColor,
    required this.heroSubtitleColor,
    required this.heroShadows,
  });

  final Color cardBg;
  final Color cardSubtleBg;
  final Color cardBorder;
  final Color sidebarBg;
  final Color mobileNavBg;
  final Color heroTitleColor;
  final Color heroLocationColor;
  final Color heroSubtitleColor;
  final List<Shadow> heroShadows;

  /// A sombra curta contorna a letra quando o sol ou a lua passam atras dela.
  static const _volumetricHeroShadows = [
    Shadow(color: Color(0x99000000), blurRadius: 3, offset: Offset(0, .5)),
    Shadow(color: Color(0x80000000), blurRadius: 14, offset: Offset(0, 2)),
  ];

  static SkyWeatherCondition conditionFromWmo(int? code) {
    if (code == null) return SkyWeatherCondition.partlyCloudy;
    if (code >= 95) return SkyWeatherCondition.thunderstorm;
    if ((code >= 51 && code <= 67) || (code >= 80 && code <= 86)) {
      return SkyWeatherCondition.rain;
    }
    if (code == 45 || code == 48) return SkyWeatherCondition.fog;
    if (code == 3) return SkyWeatherCondition.cloudy;
    if (code == 2) return SkyWeatherCondition.partlyCloudy;
    return SkyWeatherCondition.clear;
  }

  static SolarGlassPalette resolve({
    required SolarPhase phase,
    required SkyWeatherCondition condition,
    required bool isDark,
    bool volumetricSky = false,
  }) {
    if (isDark) {
      final (cardBg, cardBorder, sidebarBg, mobileNavBg) = switch (phase) {
        SolarPhase.day when condition == SkyWeatherCondition.fog => (
            const Color(0xD4362A18), // 83% para texto e chips nitidos
            const Color(0x38FFFFFF),
            const Color(0xE0281F12),
            const Color(0xEB281F12),
          ),
        SolarPhase.day => (
            const Color(0xCC0E203E), // 80% azul profundo: ceu visivel, campos nitidos
            const Color(0x33FFFFFF),
            const Color(0xDC0C1C36),
            const Color(0xEB0C1A34),
          ),
        SolarPhase.dawn => (
            const Color(0xD11A1820), // 82% grafite quente
            const Color(0x3DFEF08A),
            const Color(0xDC14141C),
            const Color(0xEB14131A),
          ),
        SolarPhase.dusk => (
            const Color(0xD11C131E), // 82% ameixa escura
            const Color(0x47FB923C),
            const Color(0xDC140F1A),
            const Color(0xEB140F19),
          ),
        SolarPhase.night => (
            const Color(0xCF0C121E), // 81% noturno profundo
            const Color(0x30FFFFFF),
            const Color(0xE6080C14),
            const Color(0xE60A0F18),
          ),
      };

      final locColor = switch (phase) {
        SolarPhase.dusk => const Color(0xFFFDE68A),
        SolarPhase.day || SolarPhase.dawn => const Color(0xFFBBF7D0),
        SolarPhase.night => const Color(0xFFD1FAE5),
      };

      return SolarGlassPalette(
        cardBg: cardBg,
        cardSubtleBg: Colors.white.withValues(alpha: 0.11),
        cardBorder: cardBorder,
        sidebarBg: sidebarBg,
        mobileNavBg: mobileNavBg,
        heroTitleColor: const Color(0xFFFFFFFF),
        heroLocationColor: locColor,
        heroSubtitleColor: const Color(0xF5F8FAFC),
        heroShadows: volumetricSky
            ? _volumetricHeroShadows
            : const [
                Shadow(
                  color: Color(0x80000000),
                  blurRadius: 14,
                  offset: Offset(0, 2),
                ),
              ],
      );
    }

    // Modo Claro (§3.3 + contraste WCAG AA/AAA do Hero e campos internos)
    // O ceu volumetrico e igual nos dois temas, com o topo protegido para texto
    // branco; so o ceu de reserva tem versao clara.
    final deepHeroSky = volumetricSky ||
        phase == SolarPhase.dusk ||
        phase == SolarPhase.night ||
        condition == SkyWeatherCondition.thunderstorm;

    final (cardBg, cardBorder, sidebarBg, mobileNavBg) = switch (phase) {
      SolarPhase.dawn => (
          const Color(0xDBFFFCF5), // 86% creme translucido
          const Color(0x3DB47A1A),
          const Color(0xE0FFFCF6),
          const Color(0xE6FFFCF6),
        ),
      SolarPhase.dusk => (
          const Color(0xDEFFF9F4), // 87% quente translucido
          const Color(0x40BA5628),
          const Color(0xE0FFF9F5),
          const Color(0xE6FFF9F5),
        ),
      _ => (
          const Color(0xDBFFFFFF), // 86% branco translucido
          const Color(0x301E4884),
          const Color(0xDBFFFFFF),
          const Color(0xE0FFFFFF),
        ),
    };

    return SolarGlassPalette(
      cardBg: cardBg,
      cardSubtleBg: const Color(0xDCF1F5F9),
      cardBorder: cardBorder,
      sidebarBg: sidebarBg,
      mobileNavBg: mobileNavBg,
      heroTitleColor: deepHeroSky ? Colors.white : const Color(0xFF0F172A),
      heroLocationColor:
          deepHeroSky ? const Color(0xFFFEF08A) : const Color(0xFF14532D),
      heroSubtitleColor:
          deepHeroSky ? const Color(0xF5F8FAFC) : const Color(0xFF0F172A),
      heroShadows: volumetricSky
          ? _volumetricHeroShadows
          : deepHeroSky
          ? const [
              Shadow(color: Color(0x80000000), blurRadius: 12, offset: Offset(0, 2)),
            ]
          : const [
              Shadow(color: Color(0x88FFFFFF), blurRadius: 10, offset: Offset(0, 1)),
            ],
    );
  }
}

/// Propaga a paleta translucida solar ativa para todos os widgets filhos sem
/// reconstrucoes manuais nem `BackdropFilter` em cards rolaveis (§1/§3.3).
class SolarAtmosphereScope extends InheritedWidget {
  const SolarAtmosphereScope({
    super.key,
    required this.palette,
    required this.phase,
    required this.condition,
    required super.child,
  });

  final SolarGlassPalette palette;
  final SolarPhase phase;
  final SkyWeatherCondition condition;

  static SolarAtmosphereScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<SolarAtmosphereScope>();
  }

  @override
  bool updateShouldNotify(covariant SolarAtmosphereScope oldWidget) =>
      oldWidget.palette.cardBg != palette.cardBg ||
      oldWidget.palette.cardBorder != palette.cardBorder ||
      oldWidget.phase != phase ||
      oldWidget.condition != condition;
}
