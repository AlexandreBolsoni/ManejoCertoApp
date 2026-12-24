import 'package:flutter/material.dart';

/// Escala de espacamento, raios, sombras e duracoes de animacao
/// extraida de `ManejoCerto/src/dashboard.css`.
class AppSpacing {
  const AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  static const double cardPadCompact = 16;
  static const double cardPadRegular = 20;
  static const double bentoGapCompact = 12;
  static const double bentoGapMedium = 14;
  static const double bentoGapExpanded = 18;
  static const double sidebarWidth = 248;
  static const double railWidth = 84;
  static const double maxContentWidth = 1380;
  static const double minTouchTarget = 48;
}

class AppRadii {
  const AppRadii._();

  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double card = 24; // .glass-widget
  static const double cardCompact = 22; // mobile max-width: 720px
  static const double hero = 28;
  static const double pill = 999;

  static BorderRadius get cardBorder => BorderRadius.circular(card);
  static BorderRadius get cardCompactBorder => BorderRadius.circular(cardCompact);
  static BorderRadius get mdBorder => BorderRadius.circular(md);
  static BorderRadius get lgBorder => BorderRadius.circular(lg);
  static BorderRadius get pillBorder => BorderRadius.circular(pill);
}

class AppShadows {
  const AppShadows._();

  static List<BoxShadow> darkCard() => const [
        BoxShadow(
          color: Color(0xAD000000), // rgba(0, 0, 0, 0.68)
          blurRadius: 32,
          spreadRadius: -6,
          offset: Offset(0, 12),
        ),
        BoxShadow(
          color: Color(0x1622C55E), // rgba(34, 197, 94, 0.085)
          blurRadius: 26,
          spreadRadius: -4,
        ),
      ];

  static List<BoxShadow> lightCard() => const [
        BoxShadow(
          color: Color(0x0D111827), // rgba(17, 24, 39, 0.05)
          blurRadius: 18,
          spreadRadius: -2,
          offset: Offset(0, 4),
        ),
        BoxShadow(
          color: Color(0x0E15803D), // rgba(21, 128, 61, 0.055)
          blurRadius: 10,
          spreadRadius: -2,
          offset: Offset(0, 2),
        ),
      ];

  static List<BoxShadow> floatingNav(bool isDark) => [
        // BlurStyle.outer evita pintar sombra escura por tras do vidro translucido
        // (impede borda dupla/fantasma sob BackdropFilter no header e bottom bar).
        BoxShadow(
          color: isDark ? const Color(0x45000000) : const Color(0x1C000000),
          blurRadius: 18,
          offset: const Offset(0, 4),
          blurStyle: BlurStyle.outer,
        ),
      ];

  static List<BoxShadow> primaryButton(bool isDark) => [
        BoxShadow(
          color: isDark ? const Color(0x4022C55E) : const Color(0x38183A14),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];
}

class AppDurations {
  const AppDurations._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 420);
  static const Duration themeTransition = Duration(milliseconds: 950);
  static const Duration loadingRing = Duration(milliseconds: 820);
  static const Duration loadingPulse = Duration(milliseconds: 1300);
  static const Duration skeletonShimmer = Duration(milliseconds: 1350);
}
