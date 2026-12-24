import 'package:flutter/material.dart';

import 'app_spacing.dart';
import 'app_theme_extension.dart';
import 'app_typography.dart';

/// Construtor central de `ThemeData` para Manejo Certo (Material 3 + tokens proprios).
class AppTheme {
  const AppTheme._();

  static ThemeData dark() {
    final mc = ManejoCertoThemeColors.dark();
    final textTheme = AppTypography.buildTextTheme(
      primary: mc.textPrimary,
      secondary: mc.textSecondary,
      muted: mc.textMuted,
    );

    final scheme = ColorScheme.dark(
      primary: mc.brandPrimary,
      onPrimary: mc.onBrand,
      primaryContainer: mc.brandSoftBg,
      onPrimaryContainer: mc.brandSoftText,
      secondary: mc.brandSoftText,
      onSecondary: mc.onBrand,
      surface: mc.bgCard,
      onSurface: mc.textPrimary,
      surfaceContainerLowest: mc.bgSidebar,
      surfaceContainerLow: mc.bgPage,
      surfaceContainer: mc.bgCard,
      surfaceContainerHigh: mc.bgCardSubtle,
      surfaceContainerHighest: mc.bgCardHover,
      outline: mc.borderSubtle,
      outlineVariant: mc.divider,
      error: const Color(0xFFEF4444),
      onError: Colors.white,
    );

    return _buildTheme(
      brightness: Brightness.dark,
      colorScheme: scheme,
      mc: mc,
      textTheme: textTheme,
    );
  }

  static ThemeData light() {
    final mc = ManejoCertoThemeColors.light();
    final textTheme = AppTypography.buildTextTheme(
      primary: mc.textPrimary,
      secondary: mc.textSecondary,
      muted: mc.textMuted,
    );

    final scheme = ColorScheme.light(
      primary: mc.brandPrimary,
      onPrimary: mc.onBrand,
      primaryContainer: mc.brandSoftBg,
      onPrimaryContainer: mc.brandSoftText,
      secondary: mc.brandPrimaryHover,
      onSecondary: mc.onBrand,
      surface: mc.bgCard,
      onSurface: mc.textPrimary,
      surfaceContainerLowest: mc.bgSidebar,
      surfaceContainerLow: mc.bgPage,
      surfaceContainer: mc.bgCard,
      surfaceContainerHigh: mc.bgCardSubtle,
      surfaceContainerHighest: mc.bgCardHover,
      outline: mc.borderSubtle,
      outlineVariant: mc.divider,
      error: const Color(0xFFDC2626),
      onError: Colors.white,
    );

    return _buildTheme(
      brightness: Brightness.light,
      colorScheme: scheme,
      mc: mc,
      textTheme: textTheme,
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required ColorScheme colorScheme,
    required ManejoCertoThemeColors mc,
    required TextTheme textTheme,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: AppTypography.bodyFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: mc.bgPage,
      textTheme: textTheme,
      dividerTheme: DividerThemeData(
        color: mc.divider,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: mc.bgCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.cardBorder,
          side: BorderSide(color: mc.borderSubtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: mc.inputBg,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadii.mdBorder,
          borderSide: BorderSide(color: mc.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.mdBorder,
          borderSide: BorderSide(color: mc.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.mdBorder,
          borderSide: BorderSide(color: mc.brandPrimary, width: 1.5),
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: mc.textMuted),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: mc.bgCard,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: mc.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.mdBorder,
          side: BorderSide(color: mc.borderHighlight),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: mc.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.cardBorder,
          side: BorderSide(color: mc.borderSubtle),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: mc.bgCard,
        modalBackgroundColor: mc.bgCard,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.card),
          ),
        ),
      ),
      extensions: [mc],
    );
  }
}
