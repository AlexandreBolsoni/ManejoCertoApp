import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';

/// Conjunto completo dos 46 icones lineares oficiais de `ManejoCerto/src/core/ui/Icon.tsx`.
enum AppIconName {
  alertTriangle,
  arrow,
  bell,
  building,
  calendar,
  chart,
  check,
  chevron,
  clock,
  cloud,
  cloudLightning,
  cloudMoon,
  cloudRain,
  cloudSun,
  compass,
  crown,
  download,
  drop,
  eye,
  fog,
  gauge,
  info,
  leaf,
  location,
  logout,
  map,
  moon,
  more,
  navigation,
  plus,
  radar,
  refresh,
  ruler,
  settings,
  share,
  shield,
  sliders,
  snow,
  sprout,
  sun,
  sunset,
  thermometer,
  today,
  user,
  users,
  wifi,
  wind,
}

const Map<AppIconName, String> _iconBodies = {
  AppIconName.alertTriangle:
      '<path d="m10.29 3.86-7.5 13A2 2 0 0 0 4.52 20h14.96a2 2 0 0 0 1.73-3.14l-7.5-13a2 2 0 0 0-3.42 0Z"/>'
      '<path d="M12 9v4m0 4h.01"/>',
  AppIconName.arrow: '<path d="M5 12h14m-6-6 6 6-6 6"/>',
  AppIconName.bell:
      '<path d="M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9"/>'
      '<path d="M10 21h4"/>',
  AppIconName.building:
      '<path d="M4 21V7l8-4v18M4 11h8m-4-1v2m0 4v2m0-7v2"/>'
      '<path d="M12 9h8v12h-8m4-8h1m-1 4h1"/>',
  AppIconName.calendar:
      '<rect width="18" height="18" x="3" y="4" rx="2"/>'
      '<path d="M16 2v4M8 2v4M3 10h18"/>',
  AppIconName.chart:
      '<path d="M4 19V5m0 14h17"/>'
      '<path d="m7 15 4-4 3 2 5-6"/>',
  AppIconName.check: '<path d="m5 12 4 4L19 6"/>',
  AppIconName.chevron: '<path d="m9 18 6-6-6-6"/>',
  AppIconName.clock:
      '<circle cx="12" cy="12" r="9"/>'
      '<path d="M12 7v5l3 2"/>',
  AppIconName.cloud:
      '<path d="M17.5 19H7a4.5 4.5 0 0 1-.4-8.98A6 6 0 0 1 18.2 11a4 4 0 0 1-.7 8Z"/>',
  AppIconName.cloudLightning:
      '<path d="M17.5 16.5H19a3.5 3.5 0 0 0 .3-6.98A5.5 5.5 0 0 0 8.5 8.5a4 4 0 0 0-2 7.5"/>'
      '<path d="M13 12.5 10.5 17h3L11.5 21.5"/>',
  AppIconName.cloudMoon:
      '<path d="M13.2 10.5A4.2 4.2 0 0 1 16.4 4a4.5 4.5 0 0 0 4.8 4.8 4.2 4.2 0 0 1-1.6 2.9"/>'
      '<path d="M16.5 20H7a4 4 0 0 1-.4-7.98A5.2 5.2 0 0 1 16.8 12a3.5 3.5 0 0 1-.3 8Z"/>',
  AppIconName.cloudRain:
      '<path d="M17 15.5H7a4 4 0 0 1-.4-7.98A5.5 5.5 0 0 1 17.4 8.5a3.5 3.5 0 0 1-.4 7Z"/>'
      '<path d="m8.5 18.5-1 2.5m4.5-2.5-1 2.5m4.5-2.5-1 2.5"/>',
  AppIconName.cloudSun:
      '<path d="M12.4 7.8a3.8 3.8 0 0 1 6.7 2.4"/>'
      '<path d="M15.5 2.5v1.6M20.2 5.2l-1.1 1.1M22 10h-1.6M10.8 5.2l1.1 1.1"/>'
      '<path d="M16.5 20H7a4 4 0 0 1-.4-7.98A5.2 5.2 0 0 1 16.8 12a3.5 3.5 0 0 1-.3 8Z"/>',
  AppIconName.compass:
      '<circle cx="12" cy="12" r="9"/>'
      '<polygon points="16.24 7.76 14.12 14.12 7.76 16.24 9.88 9.88 16.24 7.76"/>',
  AppIconName.crown: '<path d="m2 8 5 4 5-8 5 8 5-4-2 12H4L2 8Z"/>',
  AppIconName.download:
      '<path d="M12 3v12m0 0-4-4m4 4 4-4"/>'
      '<path d="M4 17v2a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-2"/>',
  AppIconName.drop:
      '<path d="M12 3.5S5 11 5 15a7 7 0 0 0 14 0c0-4-7-11.5-7-11.5Z"/>'
      '<path d="M9 16a3 3 0 0 0 3 3"/>',
  AppIconName.eye:
      '<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7-10-7-10-7Z"/>'
      '<circle cx="12" cy="12" r="3"/>',
  AppIconName.fog:
      '<path d="M17 13H7a4 4 0 0 1-.4-7.98A5.5 5.5 0 0 1 17.4 6.5a3.2 3.2 0 0 1-.4 6.5Z"/>'
      '<path d="M4 16.5h16M6 20h12"/>',
  AppIconName.gauge:
      '<path d="m12 14 4-4"/>'
      '<path d="M3.34 19a10 10 0 1 1 17.32 0"/>',
  AppIconName.info:
      '<circle cx="12" cy="12" r="9"/>'
      '<path d="M12 16v-4m0-4h.01"/>',
  AppIconName.leaf:
      '<path d="M20 4c-8 0-14 3-14 10a6 6 0 0 0 6 6c7 0 10-7 8-16Z"/>'
      '<path d="M4 21c3-5 7-8 12-11"/>',
  AppIconName.location:
      '<path d="M20 10c0 5-8 12-8 12S4 15 4 10a8 8 0 1 1 16 0Z"/>'
      '<circle cx="12" cy="10" r="2.5"/>',
  AppIconName.logout:
      '<path d="M10 17l5-5-5-5m5 5H3"/>'
      '<path d="M12 3h7a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2h-7"/>',
  AppIconName.map:
      '<path d="m3 6 6-3 6 3 6-3v15l-6 3-6-3-6 3V6Z"/>'
      '<path d="M9 3v15m6-12v15"/>',
  AppIconName.moon: '<path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/>',
  AppIconName.more:
      '<circle cx="5" cy="12" r="1"/>'
      '<circle cx="12" cy="12" r="1"/>'
      '<circle cx="19" cy="12" r="1"/>',
  AppIconName.navigation: '<polygon points="3 11 22 2 13 21 11 13 3 11"/>',
  AppIconName.plus: '<path d="M12 5v14m-7-7h14"/>',
  AppIconName.radar:
      '<circle cx="12" cy="12" r="9"/>'
      '<circle cx="12" cy="12" r="5"/>'
      '<path d="m12 12 6-6M12 3v2"/>',
  AppIconName.refresh:
      '<path d="M20 7v5h-5M4 17v-5h5"/>'
      '<path d="M5.6 9a7 7 0 0 1 11.6-2L20 12M4 12l2.8 5a7 7 0 0 0 11.6-2"/>',
  AppIconName.ruler:
      '<path d="m21 16-5 5L3 8l5-5 13 13Z"/>'
      '<path d="m7 7 3 3m0-6 3 3m-1 7 3 3m0-6 3 3"/>',
  AppIconName.settings:
      '<path d="M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8Z"/>'
      '<path d="m19.4 15 .1.1 1.4 1.1-1.4 2.4-1.7-.7a8 8 0 0 1-1.5.9l-.3 1.8h-2.8l-.3-1.8a8 8 0 0 1-1.5-.9l-1.7.7-1.4-2.4 1.4-1.1A7 7 0 0 1 7.5 13l-1.8-.5v-2.8l1.8-.4a8 8 0 0 1 .8-1.6l-.7-1.6L10 4.7l1.1 1.4a8 8 0 0 1 1.8 0L14 4.7l2.4 1.4-.7 1.6a8 8 0 0 1 .8 1.6l1.8.4v2.8l-1.8.5a7 7 0 0 1-1.1 2Z"/>',
  AppIconName.share:
      '<path d="M12 3v12m0-12-4 4m4-4 4 4"/>'
      '<path d="M4 13v6a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-6"/>',
  AppIconName.shield:
      '<path d="M12 22s8-4 8-11V5l-8-3-8 3v6c0 7 8 11 8 11Z"/>'
      '<path d="m9 12 2 2 4-4"/>',
  AppIconName.sliders:
      '<path d="M4 21v-7m0-4V3m8 18v-9m0-4V3m8 18v-5m0-4V3"/>'
      '<path d="M2 14h4m4-6h4m4 8h4"/>',
  AppIconName.snow:
      '<path d="M12 2v20M4 6l16 12M20 6 4 18"/>'
      '<path d="m9 4 3 2 3-2m-6 16 3-2 3 2M3 9l3-1 1-3m13 13-3 1-1 3m0-17 1 3 3 1M4 18l3-1 1 3"/>',
  AppIconName.sprout:
      '<path d="M12 21v-9m0 4c0-5-3-8-8-8 0 5 3 8 8 8Zm0-4c0-5 3-8 8-8 0 5-3 8-8 8Z"/>'
      '<path d="M5 21h14"/>',
  AppIconName.sun:
      '<circle cx="12" cy="12" r="4"/>'
      '<path d="M12 2v2m0 16v2M4.93 4.93l1.42 1.42m11.3 11.3 1.42 1.42M2 12h2m16 0h2M4.93 19.07l1.42-1.42m11.3-11.3 1.42-1.42"/>',
  AppIconName.sunset:
      '<path d="M17 18a5 5 0 0 0-10 0"/>'
      '<path d="M12 9V2m-7.07 8.93 1.41 1.41M2 18h2m16 0h2m-3.34-7.66 1.41-1.41M22 22H2m14-17-4 4-4-4"/>',
  AppIconName.thermometer:
      '<path d="M14 4v10.54a4 4 0 1 1-4 0V4a2 2 0 0 1 4 0Z"/>',
  AppIconName.today:
      '<circle cx="12" cy="12" r="4"/>'
      '<path d="M12 2v2m0 16v2M4.93 4.93l1.42 1.42m11.3 11.3 1.42 1.42M2 12h2m16 0h2M4.93 19.07l1.42-1.42m11.3-11.3 1.42-1.42"/>',
  AppIconName.user:
      '<circle cx="12" cy="8" r="4"/>'
      '<path d="M5 21v-2a7 7 0 0 1 14 0v2H5Z"/>',
  AppIconName.users:
      '<path d="M16 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/>'
      '<circle cx="10" cy="7" r="4"/>'
      '<path d="M20 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75"/>',
  AppIconName.wifi:
      '<path d="M5 12.5a11 11 0 0 1 14 0"/>'
      '<path d="M8 16a6.5 6.5 0 0 1 8 0"/>'
      '<path d="M11 19.5a2 2 0 0 1 2 0"/>'
      '<path d="M2 9a16 16 0 0 1 20 0"/>',
  AppIconName.wind:
      '<path d="M3 8h12a3 3 0 1 0-3-3m-9 7h16a3 3 0 1 1-3 3M5 16h5a3 3 0 1 1-3 3"/>',
};

class AppIcon extends StatelessWidget {
  const AppIcon(
    this.name, {
    super.key,
    this.size = 20,
    this.color,
    this.strokeWidth = 1.8,
  });

  final AppIconName name;
  final double size;
  final Color? color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? IconTheme.of(context).color ?? context.mcColors.textPrimary;
    final body = _iconBodies[name]!;
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
        'stroke="#FFFFFF" stroke-width="$strokeWidth" stroke-linecap="round" stroke-linejoin="round">'
        '$body</svg>';

    return SvgPicture.string(
      svg,
      width: size,
      height: size,
      excludeFromSemantics: true,
      colorFilter: ColorFilter.mode(effectiveColor, BlendMode.srcIn),
    );
  }
}

/// Container suave equivalente a `IconBadge.tsx` de `ManejoCerto/`.
class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.icon,
    this.size = 42,
    this.iconSize = 20,
    this.backgroundColor,
    this.iconColor,
    this.borderRadius,
  });

  final AppIconName icon;
  final double size;
  final double iconSize;
  final Color? backgroundColor;
  final Color? iconColor;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? mc.brandSoftBg,
        borderRadius: borderRadius ?? BorderRadius.circular(AppRadii.sm),
      ),
      alignment: Alignment.center,
      child: AppIcon(
        icon,
        size: iconSize,
        color: iconColor ?? mc.brandSoftText,
      ),
    );
  }
}
