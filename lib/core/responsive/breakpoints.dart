import 'package:flutter/widgets.dart';

/// Classes de janela responsivas (dp logicos), alinhadas ao Material 3 e
/// ao `MIGRATION_BLUEPRINT.md` (§6.8):
/// - `compact`: celular retrato (< 600 dp)
/// - `medium`: tablet retrato / dobravel (600 - 839 dp)
/// - `expanded`: tablet paisagem (840 - 1199 dp)
/// - `large`: tablet grande / desktop (>= 1200 dp)
enum WindowSizeClass {
  compact,
  medium,
  expanded,
  large;

  bool get isCompact => this == WindowSizeClass.compact;
  bool get isMedium => this == WindowSizeClass.medium;
  bool get isExpanded => this == WindowSizeClass.expanded;
  bool get isLarge => this == WindowSizeClass.large;

  /// Qualquer viewport >= 600 dp usa navegacao lateral (NavigationRail ou Sidebar).
  bool get usesSideNavigation => index >= WindowSizeClass.medium.index;

  /// Sidebar estendida (equivalente aos 248px de `DashboardLayout.tsx`).
  bool get usesExtendedSidebar => this == WindowSizeClass.large;

  /// Retorna true para tablet em paisagem ou superior (>= 840 dp).
  bool get isLandscapeTabletOrWider => index >= WindowSizeClass.expanded.index;
}

class AppBreakpoints {
  const AppBreakpoints._();

  static const double medium = 600;
  static const double expanded = 840;
  static const double large = 1200;

  static WindowSizeClass fromWidth(double width) {
    if (width >= large) return WindowSizeClass.large;
    if (width >= expanded) return WindowSizeClass.expanded;
    if (width >= medium) return WindowSizeClass.medium;
    return WindowSizeClass.compact;
  }

  static WindowSizeClass of(BuildContext context) {
    return fromWidth(MediaQuery.sizeOf(context).width);
  }
}

/// Informacoes consolidadas de viewport e ergonomia (largura, orientacao, escala de texto).
@immutable
class ResponsiveInfo {
  const ResponsiveInfo({
    required this.sizeClass,
    required this.width,
    required this.height,
    required this.orientation,
    required this.horizontalPadding,
    required this.gridColumns,
    required this.gridGap,
    required this.maxContentWidth,
  });

  factory ResponsiveInfo.fromConstraints(
    BoxConstraints constraints,
    BuildContext context,
  ) {
    final size = MediaQuery.sizeOf(context);
    final width = constraints.maxWidth.isFinite ? constraints.maxWidth : size.width;
    final height =
        constraints.maxHeight.isFinite ? constraints.maxHeight : size.height;
    final sizeClass = AppBreakpoints.fromWidth(width);
    final orientation =
        width >= height ? Orientation.landscape : Orientation.portrait;

    return switch (sizeClass) {
      WindowSizeClass.compact => ResponsiveInfo(
          sizeClass: sizeClass,
          width: width,
          height: height,
          orientation: orientation,
          horizontalPadding: width < 380 ? 12 : 16,
          gridColumns: 1,
          gridGap: 12,
          maxContentWidth: width,
        ),
      WindowSizeClass.medium => ResponsiveInfo(
          sizeClass: sizeClass,
          width: width,
          height: height,
          orientation: orientation,
          horizontalPadding: 20,
          gridColumns: 2,
          gridGap: 14,
          maxContentWidth: 840,
        ),
      WindowSizeClass.expanded => ResponsiveInfo(
          sizeClass: sizeClass,
          width: width,
          height: height,
          orientation: orientation,
          horizontalPadding: 24,
          gridColumns: 4,
          gridGap: 18,
          maxContentWidth: 1200,
        ),
      WindowSizeClass.large => ResponsiveInfo(
          sizeClass: sizeClass,
          width: width,
          height: height,
          orientation: orientation,
          horizontalPadding: 32,
          gridColumns: 4,
          gridGap: 18,
          maxContentWidth: 1380,
        ),
    };
  }

  final WindowSizeClass sizeClass;
  final double width;
  final double height;
  final Orientation orientation;
  final double horizontalPadding;
  final int gridColumns;
  final double gridGap;
  final double maxContentWidth;

  bool get isCompact => sizeClass.isCompact;
  bool get isTabletPortrait => sizeClass.isMedium;
  bool get isTabletLandscape => sizeClass.isExpanded;
  bool get isLarge => sizeClass.isLarge;
  bool get usesSideNavigation => sizeClass.usesSideNavigation;
}
