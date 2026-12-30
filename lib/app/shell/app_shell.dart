import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/network.dart';
import '../../core/notifications/alert_resolution_store.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/theme.dart';
import '../../data/data_providers.dart';
import '../../data/local/app_database.dart';
import '../../data/local/database_providers.dart';
import '../../data/models/models.dart';
import '../../data/repositories/device_preferences_repository.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../shared/widgets/volumetric_sky_layer.dart' show SkySceneAssets;
import '../../shared/widgets/widgets.dart';
import '../router/app_routes.dart';

class _ShellDestination {
  const _ShellDestination({
    required this.label,
    required this.icon,
    required this.branchIndex,
  });

  final String label;
  final AppIconName icon;
  final int branchIndex;
}

const _primaryDestinations = [
  _ShellDestination(label: 'Hoje', icon: AppIconName.sun, branchIndex: 0),
  _ShellDestination(label: 'Radar', icon: AppIconName.map, branchIndex: 1),
  _ShellDestination(label: 'Locais', icon: AppIconName.location, branchIndex: 2),
  _ShellDestination(label: 'Mercado', icon: AppIconName.chart, branchIndex: 3),
];

/// Conta alertas oficiais nao expirados e nao resolvidos/apagados salvos no SQLite.
/// Se o orgao emissor atualizar a revisao de um alerta resolvido, ele volta a contar.
final activeAlertBadgeCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final resolutionRecords = ref.watch(alertResolutionControllerProvider);
  final nowUtc = DateTime.now().toUtc();
  return db.select(db.officialAlertsTable).watch().map((rows) {
    return rows.where((row) {
      final endsAt = row.endsAtUtc;
      if (endsAt != null && endsAt.isBefore(nowUtc)) return false;
      final fp = AlertResolutionStore.fingerprintForRow(row);
      final st = AlertResolutionStore.evaluate(
        records: resolutionRecords,
        alertId: row.id,
        currentFingerprint: fp,
      );
      return st.isActive;
    }).length;
  });
});

final _accountLocationsStreamProvider =
    StreamProvider.family<List<SavedLocationModel>, String>((ref, accountId) {
  return ref.watch(locationsRepositoryProvider).watchLocations(accountId);
});

final _weatherSnapshotsStreamProvider =
    StreamProvider<List<WeatherSnapshotsTableData>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.weatherSnapshotsTable).watch();
});

/// Observa reativamente TANTO a localizacao ativa quanto a tabela local de
/// snapshots climaticos (`weatherSnapshotsTable.watch()`), garantindo que o
/// fundo atmosferico atualize no mesmo instante em que a API retornar dados novos.
final activeAtmosphereProvider = Provider<AsyncValue<WeatherAtmosphereState>>((ref) {
  final auth = ref.watch(authSessionProvider);
  final solarClock = ref.watch(themeControllerProvider).solarClock;
  final accountId = auth.user?.uid;
  if (accountId == null || accountId.isEmpty) {
    return AsyncData(WeatherAtmosphereState.fallback(solarClock: solarClock));
  }
  final locs =
      ref.watch(_accountLocationsStreamProvider(accountId)).value ?? const [];
  if (locs.isEmpty) {
    return AsyncData(WeatherAtmosphereState.fallback(solarClock: solarClock));
  }
  final active = locs.firstWhere((l) => l.isActive, orElse: () => locs.first);
  final rows = ref.watch(_weatherSnapshotsStreamProvider).value ?? const [];
  final match = rows.where((r) => r.locationId == active.id).firstOrNull;
  if (match == null) {
    return AsyncData(WeatherAtmosphereState.fallback(solarClock: solarClock));
  }
  try {
    final decoded = jsonDecode(match.payloadJson);
    if (decoded is Map<String, dynamic>) {
      final snap = IntegratedWeatherSnapshot.fromJson(decoded);
      final parsedWindow = SolarWindow.tryParse(
        sunrise: snap.sunriseTime,
        sunset: snap.sunsetTime,
      );
      if (parsedWindow != null) {
        unawaited(
          Future.microtask(() {
            if (!ref.mounted) return;
            unawaited(
              ref.read(themeControllerProvider.notifier).updateSolarWindow(
                    parsedWindow,
                  ),
            );
          }),
        );
      }
      return AsyncData(
        WeatherAtmosphereState.resolve(
          solarClock: SolarClockState.resolve(
            window: parsedWindow ?? solarClock.window,
          ),
          weatherCode: snap.weatherCode,
          lightningWmoCode: snap.lightningRisk.wmoCode,
          lightningActiveNow: snap.lightningRisk.activeNow,
          lightningUpcomingSoon: snap.lightningRisk.upcomingSoon,
          capeJkg: snap.lightningRisk.capeJkg,
          currentRainMmH: snap.lightningRisk.currentRainMmH,
          conditionIcon: snap.conditionIcon,
          conditionText: snap.conditionText,
          windSpeedKmh: snap.windSpeedKmh,
          cloudCoverPct: snap.slotAt(snap.syncedAtUtc)?.cloudCoverPct,
          windFromDeg: snap.windDirectionDeg,
          visibilityKm: snap.visibilityKm,
        ),
      );
    }
  } catch (_) {
    // Fallback seguro quando o JSON local ainda nao esta completo.
  }
  return AsyncData(WeatherAtmosphereState.fallback(solarClock: solarClock));
});

/// Alias de compatibilidade mantendo a condicao climatica derivada da atmosfera.
final activeSkyConditionProvider = Provider<SkyWeatherCondition>((ref) {
  return ref.watch(activeAtmosphereProvider).value?.condition ??
      SkyWeatherCondition.partlyCloudy;
});

/// Shell adaptativo fiel as capturas oficiais e a Biblia Visual (`08-sistema-visual...`):
/// - `< 600 dp` (celular): top bar com badge de alertas + pill inferior com aba
///   ativa verde cheia (`#22C55E`) + botao flutuante verde `Choveu?`;
/// - `600 - 1199 dp` (tablet retrato/paisagem): `NavigationRail` lateral;
/// - `>= 1200 dp` (tablet grande/desktop): sidebar estendida de `248 dp`.
class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _selectBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeControllerProvider);
    final network = ref.watch(networkQualityProvider);
    final pendingCount = ref.watch(pendingOutboxCountProvider).value ?? 0;
    final lastSyncAt = ref.watch(lastWeatherSyncAtProvider).value;
    final alertCount = ref.watch(activeAlertBadgeCountProvider).value ?? 0;
    final previewScenario = ref.watch(atmospherePreviewProvider);
    final liveAtmosphere = ref.watch(activeAtmosphereProvider).value ??
        WeatherAtmosphereState.fallback(solarClock: themeState.solarClock);
    final atmosphere = previewScenario == AtmospherePreviewScenario.real
        ? liveAtmosphere
        : WeatherAtmosphereState.forScenario(
            scenario: previewScenario,
            realClock: themeState.solarClock,
          );
    final skyCondition = atmosphere.condition;
    final authState = ref.watch(authSessionProvider);
    final isDark = themeState.resolvedBrightness == Brightness.dark;
    final volumetricSky = SkySceneAssets.instance != null;
    final glassPalette = SolarGlassPalette.resolve(
      phase: atmosphere.solarPhase,
      condition: skyCondition,
      isDark: isDark,
      volumetricSky: volumetricSky,
    );
    final atmoAccessibility = ref.watch(atmosphereAccessibilityProvider);
    final tierConfig = AtmosphereQualityTierConfig.resolve(
      network: network,
      disableAnimations: atmoAccessibility.effectiveOsDisableAnimations(
        MediaQuery.disableAnimationsOf(context),
      ),
      comfortMode: atmoAccessibility.comfortMode,
    );
    final currentPath = GoRouterState.of(context).uri.path;
    final isAuthenticated = authState.isAuthenticated;
    final accountLabel = isAuthenticated
        ? (authState.user!.name
            .trim()
            .split(RegExp(r'\s+'))
            .firstWhere((part) => part.isNotEmpty, orElse: () => 'Minha conta'))
        : 'Entrar na conta';

    // Na tela Hoje o ceu e escuro no topo mesmo no tema claro: relogio e
    // bateria do celular precisam ser brancos.
    final lightStatusIcons =
        !isDark && volumetricSky && currentPath == AppRoutes.today;

    final shell = ResponsiveBuilder(
      builder: (context, info) {
        final showRainFab = currentPath != AppRoutes.locationSetup;

        final topInset = MediaQuery.paddingOf(context).top;
        final bottomInset = MediaQuery.paddingOf(context).bottom;
        final showNetworkStrip = !network.isOnline ||
            pendingCount > 0 ||
            network.isDataSaverActive;

        final contentArea = SolarAtmosphereScope(
          palette: glassPalette,
          phase: atmosphere.solarPhase,
          condition: skyCondition,
          child: WeatherSkyBackground(
            condition: skyCondition,
            solarPhase: atmosphere.solarPhase,
            atmosphere: atmosphere,
            tierConfig: tierConfig,
            solarWindow: themeState.solarClock.window,
            dataSaverActive: network.isDataSaverActive,
            accessibility: atmoAccessibility,
            // Fora da tela Hoje ha titulos direto sobre o ceu.
            contentVeil: currentPath == AppRoutes.today
                ? 0
                : (isDark ? .42 : .62),
            onActiveTierChanged: (tier) =>
                ref.read(activeAtmosphereTierProvider.notifier).report(tier),
            child: info.isCompact
                ? Stack(
                    children: [
                      Positioned.fill(child: navigationShell),
                      Positioned(
                        top: topInset + 8,
                        left: 12,
                        right: 12,
                        child: _CompactTopBar(
                          currentPath: currentPath,
                          alertCount: alertCount,
                          isAuthenticated: isAuthenticated,
                          onTapAlerts: () => context.go(AppRoutes.alerts),
                          onTapMore: () => context.go(AppRoutes.more),
                        ),
                      ),
                      if (showNetworkStrip)
                        Positioned(
                          top: topInset + 64,
                          left: info.horizontalPadding,
                          right: info.horizontalPadding,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: NetworkStatusStrip(
                              network: network,
                              pendingWritesCount: pendingCount,
                              lastSyncAt: lastSyncAt,
                              showAlwaysLastSync: false,
                              onTapDataSaver: () =>
                                  context.go(AppRoutes.preferences),
                            ),
                          ),
                        ),
                      Positioned(
                        left: 16,
                        bottom: 84 + bottomInset,
                        child: const AppUpdateFloatingPill(),
                      ),
                      if (showRainFab)
                        Positioned(
                          right: 16,
                          bottom: 84 + bottomInset,
                          child: _RainReportFab(
                            onPressed: () => RainFeedbackSheet.show(context),
                          ),
                        ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 10 + bottomInset,
                        child: _FloatingBottomNav(
                          currentIndex: navigationShell.currentIndex,
                          onSelect: _selectBranch,
                        ),
                      ),
                    ],
                  )
                : SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        if (showNetworkStrip)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              info.horizontalPadding,
                              12,
                              info.horizontalPadding,
                              4,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: NetworkStatusStrip(
                                network: network,
                                pendingWritesCount: pendingCount,
                                lastSyncAt: lastSyncAt,
                                showAlwaysLastSync: false,
                                onTapDataSaver: () =>
                                    context.go(AppRoutes.preferences),
                              ),
                            ),
                          ),
                        Expanded(
                          child: navigationShell,
                        ),
                      ],
                    ),
                  ),
          ),
        );

        if (info.isCompact) {
          return Scaffold(
            backgroundColor: context.mcColors.bgPage,
            body: contentArea,
          );
        }

        if (info.sizeClass.usesExtendedSidebar) {
          return Scaffold(
            backgroundColor: context.mcColors.bgPage,
            floatingActionButton: showRainFab
                ? _RainReportFab(
                    onPressed: () => RainFeedbackSheet.show(context),
                  )
                : null,
            body: Row(
              children: [
                _ExtendedSidebar(
                  currentIndex: navigationShell.currentIndex,
                  currentPath: currentPath,
                  alertCount: alertCount,
                  accountLabel: accountLabel,
                  onSelectBranch: _selectBranch,
                  onNavigatePath: (path) => context.go(path),
                  onTapAccount: () => isAuthenticated
                      ? context.go(AppRoutes.account)
                      : context.push(AppRoutes.login),
                ),
                Expanded(child: contentArea),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: context.mcColors.bgPage,
          floatingActionButton: showRainFab
              ? _RainReportFab(
                  onPressed: () => RainFeedbackSheet.show(context),
                )
              : null,
          body: Row(
            children: [
              _TabletNavigationRail(
                currentIndex: navigationShell.currentIndex,
                currentPath: currentPath,
                alertCount: alertCount,
                onSelectBranch: _selectBranch,
                onTapAlerts: () => context.go(AppRoutes.alerts),
                onTapMore: () => context.go(AppRoutes.more),
                onTapSources: () => context.go(AppRoutes.sources),
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: context.mcColors.divider,
              ),
              Expanded(child: contentArea),
            ],
          ),
        );
      },
    );
    if (!lightStatusIcons) return shell;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: shell,
    );
  }
}

class _RainReportFab extends StatelessWidget {
  const _RainReportFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Material(
      color: mc.brandPrimary,
      elevation: 6,
      shadowColor: mc.brandPrimary.withValues(alpha: 0.35),
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        borderRadius: AppRadii.pillBorder,
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(AppIconName.cloudRain, size: 17, color: mc.onBrand),
              const SizedBox(width: 7),
              Text(
                'Choveu?',
                style: context.mcText.labelLarge?.copyWith(
                  color: mc.onBrand,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactTopBar extends StatelessWidget {
  const _CompactTopBar({
    required this.currentPath,
    required this.alertCount,
    required this.isAuthenticated,
    required this.onTapAlerts,
    required this.onTapMore,
  });

  final String currentPath;
  final int alertCount;
  final bool isAuthenticated;
  final VoidCallback onTapAlerts;
  final VoidCallback onTapMore;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final glass = SolarAtmosphereScope.maybeOf(context)?.palette;
    final alertsActive = currentPath == AppRoutes.alerts;
    final moreActive = currentPath == AppRoutes.more ||
        currentPath == AppRoutes.account ||
        currentPath == AppRoutes.preferences ||
        currentPath == AppRoutes.sources;
    final pillBg = (glass?.mobileNavBg ??
            (isDark ? const Color(0xFF0A0F18) : Colors.white))
        .withValues(alpha: isDark ? 0.56 : 0.72);
    final pillBorder = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.08);

    Widget buildFloatingCapsule({required Widget child}) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadii.pillBorder,
          boxShadow: AppShadows.floatingNav(isDark),
        ),
        child: ClipRRect(
          borderRadius: AppRadii.pillBorder,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              height: 48,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: pillBg,
                borderRadius: AppRadii.pillBorder,
                border: Border.all(color: pillBorder),
              ),
              child: child,
            ),
          ),
        ),
      );
    }

    // Cabecalho 100% flutuante com 3 capsulas independentes:
    // Logo a esquerda; Sino de Notificacoes separado do botao Conta/Mais a direita.
    return Row(
      children: [
        Flexible(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: AppRadii.pillBorder,
              boxShadow: AppShadows.floatingNav(isDark),
            ),
            child: ClipRRect(
              borderRadius: AppRadii.pillBorder,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: AppRadii.pillBorder,
                    border: Border.all(color: pillBorder),
                  ),
                  child: const BrandLogo(height: 22),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        const Spacer(),
        buildFloatingCapsule(
          child: _AlertBellButton(
            count: alertCount,
            active: alertsActive,
            onPressed: onTapAlerts,
          ),
        ),
        const SizedBox(width: 8),
        buildFloatingCapsule(
          child: _AccountMorePillButton(
            active: moreActive,
            isAuthenticated: isAuthenticated,
            onPressed: onTapMore,
          ),
        ),
      ],
    );
  }
}

class _AccountMorePillButton extends StatelessWidget {
  const _AccountMorePillButton({
    required this.active,
    required this.isAuthenticated,
    required this.onPressed,
  });

  final bool active;
  final bool isAuthenticated;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final fg = active ? mc.onBrand : mc.textPrimary;

    return Semantics(
      button: true,
      selected: active,
      label: isAuthenticated ? 'Conta e Mais configurações' : 'Mais e Entrar',
      child: Material(
        color: active ? mc.brandPrimary : Colors.transparent,
        borderRadius: AppRadii.pillBorder,
        child: InkWell(
          borderRadius: AppRadii.pillBorder,
          onTap: onPressed,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(AppIconName.user, size: 17, color: fg),
                const SizedBox(width: 6),
                Text(
                  'Mais',
                  style: context.mcText.labelLarge?.copyWith(
                    color: fg,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AlertBellButton extends StatelessWidget {
  const _AlertBellButton({
    required this.count,
    required this.active,
    required this.onPressed,
  });

  final int count;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final hasAlerts = count > 0;

    return Semantics(
      button: true,
      label: hasAlerts ? 'Alertas, $count ativo(s)' : 'Alertas',
      child: Material(
        color: active
            ? mc.brandPrimary
            : (hasAlerts ? mc.alertIconBg : Colors.transparent),
        borderRadius: AppRadii.pillBorder,
        child: InkWell(
          borderRadius: AppRadii.pillBorder,
          onTap: onPressed,
          child: Container(
            constraints: const BoxConstraints(
              minWidth: 42,
              minHeight: 40,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: hasAlerts ? 10 : 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadii.pillBorder,
              border: active || hasAlerts
                  ? Border.all(
                      color: active ? mc.brandPrimary : mc.alertWarningBorder,
                    )
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  AppIconName.bell,
                  size: 18,
                  color: active
                      ? mc.onBrand
                      : (hasAlerts ? mc.alertWarningText : mc.textPrimary),
                ),
                if (hasAlerts) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.statusOfflineDot,
                      borderRadius: AppRadii.pillBorder,
                    ),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: context.mcText.labelSmall?.copyWith(
                        color: const Color(0xFF1A1200),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopIconButton extends StatelessWidget {
  const _TopIconButton({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.onPressed,
  });

  final AppIconName icon;
  final String tooltip;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints(
        minWidth: 42,
        minHeight: 40,
      ),
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        backgroundColor: active ? mc.brandSoftBg : Colors.transparent,
        side: active
            ? BorderSide(color: mc.borderHighlight)
            : BorderSide.none,
        shape: const CircleBorder(),
      ),
      icon: AppIcon(
        icon,
        size: 19,
        color: active ? mc.brandSoftText : mc.textPrimary,
      ),
    );
  }
}

class _FloatingBottomNav extends StatelessWidget {
  const _FloatingBottomNav({
    required this.currentIndex,
    required this.onSelect,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final glass = SolarAtmosphereScope.maybeOf(context)?.palette;
    final baseTint = glass?.mobileNavBg ??
        (isDark ? const Color(0xFF0A0F18) : Colors.white);
    // Pilula flutuante translucida com desfoque suave (unico BackdropFilter
    // fora de ListView -> mantem 60 FPS e deixa o conteudo passar atras).
    final frostedFill = baseTint.withValues(alpha: isDark ? 0.56 : 0.64);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.08);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 66),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadii.pillBorder,
          boxShadow: AppShadows.floatingNav(isDark),
        ),
        child: ClipRRect(
          borderRadius: AppRadii.pillBorder,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
              decoration: BoxDecoration(
                color: frostedFill,
                borderRadius: AppRadii.pillBorder,
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  for (final item in _primaryDestinations)
                    Expanded(
                      child: _BottomNavItem(
                        destination: item,
                        selected: item.branchIndex == currentIndex,
                        onTap: () => onSelect(item.branchIndex),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _ShellDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    // Exact visual match to Screenshots #1-10: vibrant solid emerald pill on active tab!
    final bg = selected ? mc.brandPrimary : Colors.transparent;
    final fg = selected ? mc.onBrand : mc.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        borderRadius: AppRadii.pillBorder,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppDurations.fast,
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppRadii.pillBorder,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(destination.icon, size: 19, color: fg),
              const SizedBox(height: 2),
              Text(
                destination.label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: context.mcText.labelSmall?.copyWith(
                  color: fg,
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabletNavigationRail extends StatelessWidget {
  const _TabletNavigationRail({
    required this.currentIndex,
    required this.currentPath,
    required this.alertCount,
    required this.onSelectBranch,
    required this.onTapAlerts,
    required this.onTapMore,
    required this.onTapSources,
  });

  final int currentIndex;
  final String currentPath;
  final int alertCount;
  final ValueChanged<int> onSelectBranch;
  final VoidCallback onTapAlerts;
  final VoidCallback onTapMore;
  final VoidCallback onTapSources;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final glass = SolarAtmosphereScope.maybeOf(context)?.palette;
    final sidebarColor = glass?.sidebarBg ?? mc.bgSidebar;

    return Container(
      width: AppSpacing.railWidth,
      color: sidebarColor,
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const SizedBox(height: 16),
            Tooltip(
              message: 'Manejo Certo',
              child: SvgPicture.asset(
                'assets/images/app_icon.svg',
                width: 34,
                height: 34,
                semanticsLabel: 'Manejo Certo',
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: NavigationRail(
                          backgroundColor: Colors.transparent,
                          minWidth: AppSpacing.railWidth,
                          selectedIndex: currentIndex < _primaryDestinations.length
                              ? currentIndex
                              : null,
                          onDestinationSelected: onSelectBranch,
                          labelType: NavigationRailLabelType.all,
                          indicatorColor: mc.brandPrimary,
                          selectedLabelTextStyle:
                              context.mcText.labelSmall?.copyWith(
                            color: mc.brandSoftText,
                            fontWeight: FontWeight.w800,
                          ),
                          unselectedLabelTextStyle:
                              context.mcText.labelSmall?.copyWith(
                            color: mc.textMuted,
                          ),
                          destinations: [
                            for (final item in _primaryDestinations)
                              NavigationRailDestination(
                                icon: AppIcon(
                                  item.icon,
                                  size: 20,
                                  color: mc.textMuted,
                                ),
                                selectedIcon: AppIcon(
                                  item.icon,
                                  size: 20,
                                  color: mc.onBrand,
                                ),
                                label: Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                children: [
                  _AlertBellButton(
                    count: alertCount,
                    active: currentPath == AppRoutes.alerts,
                    onPressed: onTapAlerts,
                  ),
                  const SizedBox(height: 8),
                  _TopIconButton(
                    icon: AppIconName.user,
                    tooltip: 'Conta e Mais',
                    active: currentPath == AppRoutes.more ||
                        currentPath == AppRoutes.account ||
                        currentPath == AppRoutes.preferences,
                    onPressed: onTapMore,
                  ),
                  const SizedBox(height: 8),
                  _TopIconButton(
                    icon: AppIconName.shield,
                    tooltip: 'Bases e Fontes',
                    active: currentPath == AppRoutes.sources,
                    onPressed: onTapSources,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExtendedSidebar extends StatelessWidget {
  const _ExtendedSidebar({
    required this.currentIndex,
    required this.currentPath,
    required this.alertCount,
    required this.accountLabel,
    required this.onSelectBranch,
    required this.onNavigatePath,
    required this.onTapAccount,
  });

  final int currentIndex;
  final String currentPath;
  final int alertCount;
  final String accountLabel;
  final ValueChanged<int> onSelectBranch;
  final ValueChanged<String> onNavigatePath;
  final VoidCallback onTapAccount;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final glass = SolarAtmosphereScope.maybeOf(context)?.palette;

    return Container(
      width: AppSpacing.sidebarWidth,
      decoration: BoxDecoration(
        color: glass?.sidebarBg ?? mc.bgSidebar,
        border: Border(right: BorderSide(color: glass?.cardBorder ?? mc.divider)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 22, 20, 18),
              child: Align(
                alignment: Alignment.centerLeft,
                child: BrandLogo(height: 28),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  Text(
                    'PAINEL OPERACIONAL',
                    style: context.mcText.labelSmall?.copyWith(
                      color: mc.textMuted,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final item in _primaryDestinations.take(4))
                    _SidebarTile(
                      icon: item.icon,
                      label: item.label,
                      selected: currentIndex == item.branchIndex,
                      onTap: () => onSelectBranch(item.branchIndex),
                    ),
                  _SidebarTile(
                    icon: AppIconName.bell,
                    label: alertCount > 0 ? 'Alertas ($alertCount)' : 'Alertas',
                    selected: currentPath == AppRoutes.alerts,
                    onTap: () => onNavigatePath(AppRoutes.alerts),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'SISTEMA',
                    style: context.mcText.labelSmall?.copyWith(
                      color: mc.textMuted,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _SidebarTile(
                    icon: AppIconName.shield,
                    label: 'Bases e Fontes',
                    selected: currentPath == AppRoutes.sources,
                    onTap: () => onNavigatePath(AppRoutes.sources),
                  ),
                  _SidebarTile(
                    icon: AppIconName.sliders,
                    label: 'Preferências',
                    selected: currentPath == AppRoutes.preferences,
                    onTap: () => onNavigatePath(AppRoutes.preferences),
                  ),
                  _SidebarTile(
                    icon: AppIconName.user,
                    label: 'Conta',
                    selected: currentPath == AppRoutes.account ||
                        currentPath == AppRoutes.more,
                    onTap: () => onNavigatePath(AppRoutes.account),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: mc.sidebarFooterBg,
                border: Border(top: BorderSide(color: mc.divider)),
              ),
              child: AppButton(
                label: accountLabel,
                icon: AppIconName.user,
                variant: AppButtonVariant.quiet,
                expanded: true,
                onPressed: onTapAccount,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppIconName icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final fg = selected ? mc.onBrand : mc.textSecondary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? mc.brandPrimary : Colors.transparent,
        borderRadius: AppRadii.mdBorder,
        child: InkWell(
          borderRadius: AppRadii.mdBorder,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  AppIcon(icon, size: 19, color: fg),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: context.mcText.titleSmall?.copyWith(
                        color: fg,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
