import 'package:flutter/material.dart';

/// Tipografia baseada em `DM Sans` (corpo/controles) e `Manrope` (títulos/números)
/// empacotadas localmente como fontes variáveis SIL OFL em `assets/fonts/`.
///
/// Usa `fontVariations: [FontVariation('wght', ...)]` para garantir interpolação
/// fiel de peso (inclusive 800, ausente nos `.woff2` estáticos da web) em Android e iOS.
/// Tamanhos mínimos respeitam leitura em campo (rótulos ≥ 12 sp, corpo ≥ 14 sp).
class AppTypography {
  const AppTypography._();

  static const String bodyFamily = 'DM Sans';
  static const String displayFamily = 'Manrope';

  static TextStyle _display({
    required double size,
    required double weight,
    required double height,
    required Color color,
    double letterSpacing = -0.02,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: displayFamily,
      fontSize: size,
      fontWeight: _toFontWeight(weight),
      fontVariations: [FontVariation('wght', weight)],
      height: height,
      letterSpacing: letterSpacing * size,
      color: color,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static TextStyle _body({
    required double size,
    required double weight,
    required double height,
    required Color color,
    double letterSpacing = 0,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: bodyFamily,
      fontSize: size,
      fontWeight: _toFontWeight(weight),
      fontVariations: [FontVariation('wght', weight)],
      height: height,
      letterSpacing: letterSpacing * size,
      color: color,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static FontWeight _toFontWeight(double wght) {
    if (wght >= 800) return FontWeight.w800;
    if (wght >= 700) return FontWeight.w700;
    if (wght >= 600) return FontWeight.w600;
    if (wght >= 500) return FontWeight.w500;
    return FontWeight.w400;
  }

  static TextTheme buildTextTheme({
    required Color primary,
    required Color secondary,
    required Color muted,
  }) {
    return TextTheme(
      // Hero meteorologico (ex.: temperatura gigante)
      displayLarge: _display(
        size: 64,
        weight: 800,
        height: 1.0,
        color: primary,
        letterSpacing: -0.04,
        tabular: true,
      ),
      displayMedium: _display(
        size: 40,
        weight: 800,
        height: 1.06,
        color: primary,
        letterSpacing: -0.03,
        tabular: true,
      ),
      // Titulos de pagina (clamp(26px, 2.8vw, 34px) no web)
      headlineLarge: _display(
        size: 30,
        weight: 800,
        height: 1.12,
        color: primary,
        letterSpacing: -0.03,
      ),
      // Headlines de cards de decisao (22-27px no web)
      headlineMedium: _display(
        size: 24,
        weight: 700,
        height: 1.15,
        color: primary,
        letterSpacing: -0.025,
      ),
      headlineSmall: _display(
        size: 20,
        weight: 700,
        height: 1.2,
        color: primary,
        letterSpacing: -0.02,
      ),
      titleLarge: _display(
        size: 18,
        weight: 700,
        height: 1.25,
        color: primary,
        letterSpacing: -0.015,
      ),
      titleMedium: _body(
        size: 16,
        weight: 700,
        height: 1.3,
        color: primary,
        letterSpacing: -0.01,
      ),
      titleSmall: _body(
        size: 14,
        weight: 700,
        height: 1.3,
        color: primary,
        letterSpacing: -0.005,
      ),
      bodyLarge: _body(
        size: 15,
        weight: 400,
        height: 1.48,
        color: primary,
      ),
      bodyMedium: _body(
        size: 14,
        weight: 400,
        height: 1.45,
        color: secondary,
      ),
      bodySmall: _body(
        size: 12.5,
        weight: 400,
        height: 1.4,
        color: muted,
      ),
      // Botoes e pills
      labelLarge: _body(
        size: 13.5,
        weight: 700,
        height: 1.15,
        color: primary,
      ),
      // Topline / etiquetas de card (minimo acessivel 12sp)
      labelMedium: _body(
        size: 12,
        weight: 700,
        height: 1.2,
        color: muted,
        letterSpacing: 0.05,
      ),
      labelSmall: _body(
        size: 12,
        weight: 600,
        height: 1.2,
        color: secondary,
      ),
    );
  }

  /// Estilo auxiliar para valores numericos alinhados (cotações, temperaturas, horários).
  static TextStyle tabularNumeric(TextStyle base) {
    return base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  }
}
