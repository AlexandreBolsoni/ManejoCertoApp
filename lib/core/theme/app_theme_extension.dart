import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// Tokens semanticos e superficies "glassmorphism agricola" do Manejo Certo.
/// Espelha as variaveis CSS de `ManejoCerto/src/dashboard.css` (linhas 9-156).
@immutable
class ManejoCertoThemeColors extends ThemeExtension<ManejoCertoThemeColors> {
  const ManejoCertoThemeColors({
    required this.bgPage,
    required this.bgSidebar,
    required this.sidebarFooterBg,
    required this.bgCard,
    required this.bgCardStrong,
    required this.bgCardSubtle,
    required this.bgCardHover,
    required this.borderSubtle,
    required this.borderHighlight,
    required this.divider,
    required this.inputBg,
    required this.mobileNavBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.brandPrimary,
    required this.brandPrimaryHover,
    required this.brandSoftBg,
    required this.brandSoftText,
    required this.onBrand,
    required this.alertWarningBg,
    required this.alertWarningBorder,
    required this.alertWarningText,
    required this.alertIconBg,
    required this.alertBannerText,
    required this.alertBannerSubtext,
    required this.dangerBg,
    required this.dangerBorder,
    required this.dangerText,
    required this.dangerSolid,
    required this.infoBg,
    required this.infoText,
    required this.networkPillBg,
    required this.networkPillBorder,
    required this.networkPillText,
    required this.cardShadows,
    required this.invertBrandLogo,
  });

  final Color bgPage;
  final Color bgSidebar;
  final Color sidebarFooterBg;
  final Color bgCard;
  final Color bgCardStrong;
  final Color bgCardSubtle;
  final Color bgCardHover;
  final Color borderSubtle;
  final Color borderHighlight;
  final Color divider;
  final Color inputBg;
  final Color mobileNavBg;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color brandPrimary;
  final Color brandPrimaryHover;
  final Color brandSoftBg;
  final Color brandSoftText;
  final Color onBrand;
  final Color alertWarningBg;
  final Color alertWarningBorder;
  final Color alertWarningText;
  final Color alertIconBg;
  final Color alertBannerText;
  final Color alertBannerSubtext;
  final Color dangerBg;
  final Color dangerBorder;
  final Color dangerText;
  final Color dangerSolid;
  final Color infoBg;
  final Color infoText;
  final Color networkPillBg;
  final Color networkPillBorder;
  final Color networkPillText;
  final List<BoxShadow> cardShadows;
  final bool invertBrandLogo;

  static ManejoCertoThemeColors dark() => ManejoCertoThemeColors(
        bgPage: AppColors.darkBgPage,
        bgSidebar: AppColors.darkBgSidebar,
        sidebarFooterBg: AppColors.darkSidebarFooter,
        bgCard: AppColors.darkBgCard,
        bgCardStrong: AppColors.darkBgCardStrong,
        bgCardSubtle: AppColors.darkBgCardSubtle,
        bgCardHover: AppColors.darkBgCardHover,
        borderSubtle: AppColors.darkBorderSubtle,
        borderHighlight: AppColors.darkBorderHighlight,
        divider: AppColors.darkDivider,
        inputBg: AppColors.darkInputBg,
        mobileNavBg: AppColors.darkMobileNavBg,
        textPrimary: AppColors.darkTextPrimary,
        textSecondary: AppColors.darkTextSecondary,
        textMuted: AppColors.darkTextMuted,
        brandPrimary: AppColors.darkBrandPrimary,
        brandPrimaryHover: AppColors.darkBrandPrimaryHover,
        brandSoftBg: AppColors.darkBrandSoftBg,
        brandSoftText: AppColors.darkBrandSoftText,
        onBrand: AppColors.darkOnBrand,
        alertWarningBg: AppColors.darkAlertWarningBg,
        alertWarningBorder: AppColors.darkAlertWarningBorder,
        alertWarningText: AppColors.darkAlertWarningText,
        alertIconBg: AppColors.darkAlertIconBg,
        alertBannerText: AppColors.darkAlertBannerText,
        alertBannerSubtext: AppColors.darkAlertBannerSubtext,
        dangerBg: AppColors.statusDangerSoftDark,
        dangerBorder: AppColors.statusDangerBorderDark,
        dangerText: AppColors.statusDangerTextDark,
        dangerSolid: AppColors.statusDangerSolidDark,
        infoBg: AppColors.statusInfoSoftDark,
        infoText: AppColors.statusInfoTextDark,
        networkPillBg: AppColors.darkNetworkPillBg,
        networkPillBorder: AppColors.darkNetworkPillBorder,
        networkPillText: AppColors.darkNetworkPillText,
        cardShadows: AppShadows.darkCard(),
        invertBrandLogo: true,
      );

  static ManejoCertoThemeColors light() => ManejoCertoThemeColors(
        bgPage: AppColors.lightBgPage,
        bgSidebar: AppColors.lightBgSidebar,
        sidebarFooterBg: AppColors.lightSidebarFooter,
        bgCard: AppColors.lightBgCard,
        bgCardStrong: AppColors.lightBgCardStrong,
        bgCardSubtle: AppColors.lightBgCardSubtle,
        bgCardHover: AppColors.lightBgCardHover,
        borderSubtle: AppColors.lightBorderSubtle,
        borderHighlight: AppColors.lightBorderHighlight,
        divider: AppColors.lightDivider,
        inputBg: AppColors.lightInputBg,
        mobileNavBg: AppColors.lightMobileNavBg,
        textPrimary: AppColors.lightTextPrimary,
        textSecondary: AppColors.lightTextSecondary,
        textMuted: AppColors.lightTextMuted,
        brandPrimary: AppColors.lightBrandPrimary,
        brandPrimaryHover: AppColors.lightBrandPrimaryHover,
        brandSoftBg: AppColors.lightBrandSoftBg,
        brandSoftText: AppColors.lightBrandSoftText,
        onBrand: AppColors.lightOnBrand,
        alertWarningBg: AppColors.lightAlertWarningBg,
        alertWarningBorder: AppColors.lightAlertWarningBorder,
        alertWarningText: AppColors.lightAlertWarningText,
        alertIconBg: AppColors.lightAlertIconBg,
        alertBannerText: AppColors.lightAlertBannerText,
        alertBannerSubtext: AppColors.lightAlertBannerSubtext,
        dangerBg: AppColors.statusDangerSoftLight,
        dangerBorder: AppColors.statusDangerBorderLight,
        dangerText: AppColors.statusDangerTextLight,
        dangerSolid: AppColors.statusDangerSolidLight,
        infoBg: AppColors.statusInfoSoftLight,
        infoText: AppColors.statusInfoTextLight,
        networkPillBg: AppColors.lightNetworkPillBg,
        networkPillBorder: AppColors.lightNetworkPillBorder,
        networkPillText: AppColors.lightNetworkPillText,
        cardShadows: AppShadows.lightCard(),
        invertBrandLogo: false,
      );

  @override
  ManejoCertoThemeColors copyWith({
    Color? bgPage,
    Color? bgSidebar,
    Color? sidebarFooterBg,
    Color? bgCard,
    Color? bgCardStrong,
    Color? bgCardSubtle,
    Color? bgCardHover,
    Color? borderSubtle,
    Color? borderHighlight,
    Color? divider,
    Color? inputBg,
    Color? mobileNavBg,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? brandPrimary,
    Color? brandPrimaryHover,
    Color? brandSoftBg,
    Color? brandSoftText,
    Color? onBrand,
    Color? alertWarningBg,
    Color? alertWarningBorder,
    Color? alertWarningText,
    Color? alertIconBg,
    Color? alertBannerText,
    Color? alertBannerSubtext,
    Color? dangerBg,
    Color? dangerBorder,
    Color? dangerText,
    Color? dangerSolid,
    Color? infoBg,
    Color? infoText,
    Color? networkPillBg,
    Color? networkPillBorder,
    Color? networkPillText,
    List<BoxShadow>? cardShadows,
    bool? invertBrandLogo,
  }) {
    return ManejoCertoThemeColors(
      bgPage: bgPage ?? this.bgPage,
      bgSidebar: bgSidebar ?? this.bgSidebar,
      sidebarFooterBg: sidebarFooterBg ?? this.sidebarFooterBg,
      bgCard: bgCard ?? this.bgCard,
      bgCardStrong: bgCardStrong ?? this.bgCardStrong,
      bgCardSubtle: bgCardSubtle ?? this.bgCardSubtle,
      bgCardHover: bgCardHover ?? this.bgCardHover,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderHighlight: borderHighlight ?? this.borderHighlight,
      divider: divider ?? this.divider,
      inputBg: inputBg ?? this.inputBg,
      mobileNavBg: mobileNavBg ?? this.mobileNavBg,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      brandPrimaryHover: brandPrimaryHover ?? this.brandPrimaryHover,
      brandSoftBg: brandSoftBg ?? this.brandSoftBg,
      brandSoftText: brandSoftText ?? this.brandSoftText,
      onBrand: onBrand ?? this.onBrand,
      alertWarningBg: alertWarningBg ?? this.alertWarningBg,
      alertWarningBorder: alertWarningBorder ?? this.alertWarningBorder,
      alertWarningText: alertWarningText ?? this.alertWarningText,
      alertIconBg: alertIconBg ?? this.alertIconBg,
      alertBannerText: alertBannerText ?? this.alertBannerText,
      alertBannerSubtext: alertBannerSubtext ?? this.alertBannerSubtext,
      dangerBg: dangerBg ?? this.dangerBg,
      dangerBorder: dangerBorder ?? this.dangerBorder,
      dangerText: dangerText ?? this.dangerText,
      dangerSolid: dangerSolid ?? this.dangerSolid,
      infoBg: infoBg ?? this.infoBg,
      infoText: infoText ?? this.infoText,
      networkPillBg: networkPillBg ?? this.networkPillBg,
      networkPillBorder: networkPillBorder ?? this.networkPillBorder,
      networkPillText: networkPillText ?? this.networkPillText,
      cardShadows: cardShadows ?? this.cardShadows,
      invertBrandLogo: invertBrandLogo ?? this.invertBrandLogo,
    );
  }

  @override
  ManejoCertoThemeColors lerp(
    ThemeExtension<ManejoCertoThemeColors>? other,
    double t,
  ) {
    if (other is! ManejoCertoThemeColors) return this;
    return ManejoCertoThemeColors(
      bgPage: Color.lerp(bgPage, other.bgPage, t)!,
      bgSidebar: Color.lerp(bgSidebar, other.bgSidebar, t)!,
      sidebarFooterBg: Color.lerp(sidebarFooterBg, other.sidebarFooterBg, t)!,
      bgCard: Color.lerp(bgCard, other.bgCard, t)!,
      bgCardStrong: Color.lerp(bgCardStrong, other.bgCardStrong, t)!,
      bgCardSubtle: Color.lerp(bgCardSubtle, other.bgCardSubtle, t)!,
      bgCardHover: Color.lerp(bgCardHover, other.bgCardHover, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderHighlight: Color.lerp(borderHighlight, other.borderHighlight, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      inputBg: Color.lerp(inputBg, other.inputBg, t)!,
      mobileNavBg: Color.lerp(mobileNavBg, other.mobileNavBg, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t)!,
      brandPrimaryHover:
          Color.lerp(brandPrimaryHover, other.brandPrimaryHover, t)!,
      brandSoftBg: Color.lerp(brandSoftBg, other.brandSoftBg, t)!,
      brandSoftText: Color.lerp(brandSoftText, other.brandSoftText, t)!,
      onBrand: Color.lerp(onBrand, other.onBrand, t)!,
      alertWarningBg: Color.lerp(alertWarningBg, other.alertWarningBg, t)!,
      alertWarningBorder:
          Color.lerp(alertWarningBorder, other.alertWarningBorder, t)!,
      alertWarningText:
          Color.lerp(alertWarningText, other.alertWarningText, t)!,
      alertIconBg: Color.lerp(alertIconBg, other.alertIconBg, t)!,
      alertBannerText: Color.lerp(alertBannerText, other.alertBannerText, t)!,
      alertBannerSubtext:
          Color.lerp(alertBannerSubtext, other.alertBannerSubtext, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
      dangerBorder: Color.lerp(dangerBorder, other.dangerBorder, t)!,
      dangerText: Color.lerp(dangerText, other.dangerText, t)!,
      dangerSolid: Color.lerp(dangerSolid, other.dangerSolid, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      infoText: Color.lerp(infoText, other.infoText, t)!,
      networkPillBg: Color.lerp(networkPillBg, other.networkPillBg, t)!,
      networkPillBorder:
          Color.lerp(networkPillBorder, other.networkPillBorder, t)!,
      networkPillText: Color.lerp(networkPillText, other.networkPillText, t)!,
      cardShadows: t < 0.5 ? cardShadows : other.cardShadows,
      invertBrandLogo: t < 0.5 ? invertBrandLogo : other.invertBrandLogo,
    );
  }
}

extension ManejoCertoThemeContext on BuildContext {
  ManejoCertoThemeColors get mcColors =>
      Theme.of(this).extension<ManejoCertoThemeColors>()!;

  TextTheme get mcText => Theme.of(this).textTheme;
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
