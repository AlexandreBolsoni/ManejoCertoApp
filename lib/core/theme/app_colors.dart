import 'package:flutter/material.dart';

/// Paleta oficial extraida diretamente de `ManejoCerto/src/dashboard.css` (linhas 1-156),
/// `ManejoCerto/src/styles.css`, `ThemeContext.tsx` (linhas 47-56) e `weatherOverlay.ts`.
class AppColors {
  const AppColors._();

  // =========================================================================
  // MODO ESCURO (Carvao neutro + Verde esmeralda vibrante #22C55E)
  // =========================================================================
  static const Color darkBgPage = Color(0xFF121212);
  static const Color darkBgSidebar = Color(0xFF0A0B0A);
  static const Color darkSidebarFooter = Color(0xFF0D0F0E);
  static const Color darkBgCard = Color(0xFF181A19);
  static const Color darkBgCardStrong = Color(0xFF151716);
  static const Color darkBgCardSubtle = Color(0xFF202321);
  static const Color darkBgCardHover = Color(0xFF222624);
  static const Color darkBorderSubtle = Color(0xFF2A2E2C);
  static const Color darkDivider = Color(0xFF242826);
  static const Color darkInputBg = Color(0xFF121413);
  static const Color darkMobileNavBg = Color(0xF20A0B0A); // rgba(10, 11, 10, 0.95)
  static const Color darkRadialGlow = Color(0x0E22C55E); // rgba(34, 197, 94, 0.055)

  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFFA3B0C2);

  static const Color darkBrandPrimary = Color(0xFF22C55E);
  static const Color darkBrandPrimaryHover = Color(0xFF16A34A);
  static const Color darkBrandSoftBg = Color(0x3322C55E); // rgba(34, 197, 94, 0.20)
  static const Color darkBrandSoftText = Color(0xFF4ADE80);
  static const Color darkOnBrand = Color(0xFF06180C);
  static const Color darkBorderHighlight = Color(0x7022C55E); // rgba(34, 197, 94, 0.44)
  static const Color darkCardGlow = Color(0x1622C55E); // rgba(34, 197, 94, 0.085)

  static const Color darkAlertWarningBg = Color(0x33F59E0B); // rgba(245, 158, 11, 0.20)
  static const Color darkAlertWarningBorder = Color(0xFFF59E0B);
  static const Color darkAlertWarningText = Color(0xFFFCD34D);
  static const Color darkAlertIconBg = Color(0x3DF59E0B); // rgba(245, 158, 11, 0.24)
  static const Color darkAlertBannerText = Color(0xFFFEF3C7);
  static const Color darkAlertBannerSubtext = Color(0xFFFDE68A);

  // =========================================================================
  // MODO CLARO (Off-white neutro + Cards branco puro + Verde folha #15803D)
  // =========================================================================
  static const Color lightBgPage = Color(0xFFF4F6F5);
  static const Color lightBgSidebar = Color(0xFFFFFFFF);
  static const Color lightSidebarFooter = Color(0xFFF8FAFC);
  static const Color lightBgCard = Color(0xFFFFFFFF);
  static const Color lightBgCardStrong = Color(0xFFFFFFFF);
  static const Color lightBgCardSubtle = Color(0xFFF8FAFC);
  static const Color lightBgCardHover = Color(0xFFF8FAFC);
  static const Color lightBorderSubtle = Color(0xFFE2E8F0);
  static const Color lightDivider = Color(0xFFE2E8F0);
  static const Color lightInputBg = Color(0xFFFFFFFF);
  static const Color lightMobileNavBg = Color(0xF5FFFFFF); // rgba(255, 255, 255, 0.96)

  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF334155);
  static const Color lightTextMuted = Color(0xFF475569);

  static const Color lightBrandPrimary = Color(0xFF15803D);
  static const Color lightBrandPrimaryHover = Color(0xFF166534);
  static const Color lightBrandSoftBg = Color(0xFFD1FAE5);
  static const Color lightBrandSoftText = Color(0xFF14532D);
  static const Color lightOnBrand = Color(0xFFFFFFFF);
  static const Color lightBorderHighlight = Color(0x6615803D); // rgba(21, 128, 61, 0.40)
  static const Color lightCardGlow = Color(0x0E15803D); // rgba(21, 128, 61, 0.055)

  static const Color lightAlertWarningBg = Color(0xFFFEF3C7);
  static const Color lightAlertWarningBorder = Color(0xFFF59E0B);
  static const Color lightAlertWarningText = Color(0xFF92400E);
  static const Color lightAlertIconBg = Color(0x38F59E0B); // rgba(245, 158, 11, 0.22)
  static const Color lightAlertBannerText = Color(0xFF92400E);
  static const Color lightAlertBannerSubtext = Color(0xFF78350F);

  // =========================================================================
  // MARCA, STATUS E REDE (`network-status-pill` em dashboard.css:13992-14046)
  // =========================================================================
  static const Color brandLogoGreen = Color(0xFF1D5512);
  static const Color statusOnlineDot = Color(0xFF4ADE80);
  static const Color statusOfflineDot = Color(0xFFF59E0B);
  static const Color statusPendingDot = Color(0xFF38BDF8);
  static const Color statusDanger = Color(0xFFDC2626);
  static const Color statusDangerSolidDark = Color(0xFFDC2626);
  static const Color statusDangerSolidLight = Color(0xFFB91C1C);
  static const Color statusDangerSoftDark = Color(0x52DC2626); // 32% vermelho vivo
  static const Color statusDangerSoftLight = Color(0xFFFEE2E2);
  static const Color statusDangerBorderDark = Color(0xB8F87171); // 72% coral-vermelho
  static const Color statusDangerBorderLight = Color(0xCCDC2626); // 80% carmim
  static const Color statusDangerTextDark = Color(0xFFFEE2E2);
  static const Color statusDangerTextLight = Color(0xFF991B1B);
  static const Color statusInfo = Color(0xFF0284C7);
  static const Color statusInfoSoftDark = Color(0x3338BDF8);
  static const Color statusInfoSoftLight = Color(0xFFE0F2FE);
  static const Color statusInfoTextDark = Color(0xFF7DD3FC);
  static const Color statusInfoTextLight = Color(0xFF075985);

  static const Color darkNetworkPillBg = Color(0xC70F172A); // rgba(15, 23, 42, 0.78)
  static const Color darkNetworkPillBorder = Color(0x24FFFFFF);
  static const Color darkNetworkPillText = Color(0xF0F8FAFC);
  static const Color lightNetworkPillBg = Color(0xD6FFFFFF); // rgba(255, 255, 255, 0.84)
  static const Color lightNetworkPillBorder = Color(0x1F0F172A);
  static const Color lightNetworkPillText = Color(0xFF1E293B);

  // =========================================================================
  // CHROME / STATUS BAR SOLAR (`ThemeContext.tsx:47-56`)
  // =========================================================================
  static const Color chromeDarkDay = Color(0xFF0D1629);
  static const Color chromeDarkDawn = Color(0xFF15213E);
  static const Color chromeDarkDusk = Color(0xFF1B172C);
  static const Color chromeLightDay = Color(0xFF6DB3F2);
  static const Color chromeLightDawn = Color(0xFF88B5E4);
  static const Color chromeLightDusk = Color(0xFF6E7AA8);

  // =========================================================================
  // ESTACOES NO MAPA E ESCALAS DE RADAR (`weatherOverlay.ts:43-90`)
  // =========================================================================
  static const Color stationUser = Color(0xFF16A34A);
  static const Color stationInmetPrimary = Color(0xFFF97316);
  static const Color stationInmetRegional = Color(0xFFF59E0B);
  static const Color stationIfes = Color(0xFF0284C7);

  static const List<Color> radarRainRamp = [
    Color(0xFF67E8F9),
    Color(0xFF38BDF8),
    Color(0xFF0E74F4),
    Color(0xFF1D4ED8),
    Color(0xFF311091),
    Color(0xFF7E22CE),
  ];

  static const List<Color> radarAccumRamp = [
    Color(0xFF38BDF8),
    Color(0xFF22C55E),
    Color(0xFFFACC15),
    Color(0xFFF97316),
    Color(0xFFDC2626),
    Color(0xFFC026D3),
  ];

  static const List<Color> radarTempRamp = [
    Color(0xFF2563EB),
    Color(0xFF38BDF8),
    Color(0xFF22C55E),
    Color(0xFFFACC15),
    Color(0xFFF97316),
    Color(0xFFDC2626),
  ];
}
