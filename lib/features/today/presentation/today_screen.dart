import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/agronomy/crop_decision_engine.dart';
import '../../../core/agronomy/crop_knowledge_base.dart';
import '../../../core/agronomy/crop_models.dart';
import '../../../core/home_widget/home_widget_bridge.dart';
import '../../../core/home_widget/widget_snapshot.dart';
import '../../../core/network/network.dart';
import '../../../core/notifications/alert_resolution_store.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/sensors/device_compass_service.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../data/data_providers.dart';
import '../../../data/local/app_database.dart';
import '../../../data/local/database_providers.dart';
import '../../../data/models/account_models.dart';
import '../../../data/models/auth_models.dart';
import '../../../data/models/weather_models.dart';
import '../../../data/repositories/device_preferences_repository.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_controller.dart';

/// Painel operacional `/hoje` reconstruido fielmente segundo a Biblia Visual
/// (`08-sistema-visual-design-system-e-telas.md` §3.3 e §8.2 — v2.15.0):
/// 1. Hero solar com contraste WCAG AA/AAA dinamico;
/// 2. Banner estruturado de alerta oficial INMET / estado calmo (`--calm`);
/// 3. Bento Grid: Irrigacao + timeline, Pulverizacao 7d + chips, 24h curva verde
///    + pilula vitral `% | mm`, 7d barras termicas, Vento com Bussola, Estacao
///    INMET, ANA HidroWeb, Umidade circular, Pressao circular, UV espectro,
///    Precipitacao/Sensacao/Visibilidade, Fase da Lua e "Validar condicao no campo".
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  String? _selectedCrop;
  int _selectedIrrigationDayIdx = 0;
  int _selectedSprayDayIdx = 0;
  String? _lastPushedWidgetKey;
  String? _lastPushedSolarKey;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final authState = ref.watch(authSessionProvider);
    final network = ref.watch(networkQualityProvider);
    final lastSyncAt = ref.watch(lastWeatherSyncAtProvider).value;
    final accountId = authState.user?.uid ?? 'guest';

    final locations =
        ref.watch(_activeLocationsProvider(accountId)).value ??
            const <SavedLocationModel>[];
    final prefs = ref.watch(_todayPrefsProvider(accountId)).value ??
        const UserPreferencesModel();
    final alertsRows =
        ref.watch(_cachedAlertsProvider).value ??
            const <OfficialAlertsTableData>[];
    final rainReports =
        ref.watch(_todayRainReportsProvider(accountId)).value ??
            const <RainReportsTableData>[];
    final cropBase = ref.watch(cropKnowledgeBaseProvider).value;

    final activeLoc = locations.isEmpty
        ? null
        : locations.firstWhere((l) => l.isActive, orElse: () => locations.first);
    final isUnlocked = authState.isAuthenticated && activeLoc != null;

    final snapAsync = isUnlocked
        ? ref.watch(
            _todaySnapshotProvider((
              accountId: accountId,
              location: activeLoc,
            )),
          )
        : null;
    final snapshotRes = snapAsync?.value;
    final snapshot = snapshotRes?.data;

    final availableCrops = activeLoc?.individualCrops ?? const <String>[];
    final effectiveSelectedCrop = (_selectedCrop != null &&
            availableCrops.contains(_selectedCrop))
        ? _selectedCrop
        : null;
    final showAllCropsMode =
        availableCrops.length > 1 && effectiveSelectedCrop == null;
    // Em modo "Todos", usa o perfil geral consolidado (`''` -> `genericFallback`)
    // para exibir UM unico horario geral de irrigacao + o card de pulverizacao 7d.
    final primaryCropName = showAllCropsMode
        ? ''
        : (effectiveSelectedCrop ??
            (availableCrops.isNotEmpty ? availableCrops.first : ''));

    final rainConfirmation = _resolveRecentRainKind(rainReports);
    final advisory = (snapshot != null && cropBase != null)
        ? CropDecisionEngine.buildCropAdvisoryDigest(
            telemetry: snapshot,
            knowledgeBase: cropBase,
            cropNameOrId: primaryCropName,
            recentRainConfirmation: rainConfirmation,
          )
        : null;

    if (isUnlocked && snapshot != null && snapshotRes != null) {
      final solarKey = '${snapshot.sunriseTime}_${snapshot.sunsetTime}';
      if (_lastPushedSolarKey != solarKey) {
        _lastPushedSolarKey = solarKey;
        final parsedWindow = SolarWindow.tryParse(
          sunrise: snapshot.sunriseTime,
          sunset: snapshot.sunsetTime,
        );
        if (parsedWindow != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            unawaited(
              ref
                  .read(themeControllerProvider.notifier)
                  .updateSolarWindow(parsedWindow),
            );
          });
        }
      }

      final irrLabel = advisory?.irrigation.headline ?? '';
      final sprayLabel = advisory?.spraying.bestWeekDayHeadline ?? '';
      final solarPhaseName =
          SolarAtmosphereScope.maybeOf(context)?.phase.name ??
              (snapshot.isDay ? 'day' : 'night');
      final widgetKey =
          '${snapshot.id}_${snapshot.syncedAtUtc.toIso8601String()}_${prefs.metricUnits}_${network.isOnline}_${solarPhaseName}_${irrLabel}_$sprayLabel';
      if (_lastPushedWidgetKey != widgetKey) {
        _lastPushedWidgetKey = widgetKey;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(
            ref.read(homeWidgetBridgeProvider).saveSnapshot(
                  WidgetSnapshotV1.fromWeatherSnapshot(
                    weather: snapshot,
                    accountId: accountId,
                    locationId: activeLoc.id,
                    origin: snapshotRes.origin,
                    metricUnits: prefs.metricUnits,
                    isOffline: !network.isOnline,
                    irrigationWindow: irrLabel,
                    sprayingWindow: sprayLabel,
                    solarPhase: solarPhaseName,
                    fetchedAtUtc: snapshotRes.fetchedAtUtc,
                  ),
                ),
          );
          unawaited(
            ref
                .read(pushNotificationServiceProvider)
                .evaluateAndNotifyLocalConditions(
                  snapshot: snapshot,
                  prefs: prefs,
                  advisory: advisory,
                ),
          );
        });
      }
    }

    final resolutionRecords = ref.watch(alertResolutionControllerProvider);
    final nowUtc = DateTime.now().toUtc();
    final topAlert = alertsRows.where((row) {
      final ends = row.endsAtUtc;
      if (ends != null && ends.isBefore(nowUtc)) return false;
      final fp = AlertResolutionStore.fingerprintForRow(row);
      final st = AlertResolutionStore.evaluate(
        records: resolutionRecords,
        alertId: row.id,
        currentFingerprint: fp,
      );
      return st.isActive;
    }).firstOrNull;
    final lastSyncLabel = AppDateFormatters.formatLastSyncCompact(
      snapshotRes?.fetchedAtUtc ?? lastSyncAt,
    );

    final compactTopOffset = AppBreakpoints.of(context).isCompact
        ? MediaQuery.paddingOf(context).top + 68
        : 0.0;

    return RefreshIndicator(
      edgeOffset: compactTopOffset,
      displacement: 30,
      onRefresh: () async {
        if (isUnlocked) {
          ref.invalidate(
            _todaySnapshotProvider((
              accountId: accountId,
              location: activeLoc,
            )),
          );
          await ref.read(
            _todaySnapshotProvider((
              accountId: accountId,
              location: activeLoc,
            )).future,
          );
        }
      },
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          AdaptiveContentContainer(
            topPadding: 14,
            bottomPadding: 36,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppUpdateAvailableBanner(),
                _HeroWeatherHeader(
                  activeLocation: activeLoc,
                  snapshot: snapshot,
                  isAuthenticated: authState.isAuthenticated,
                  metricUnits: prefs.metricUnits,
                  lastSyncLabel: lastSyncLabel,
                  isOffline: !network.isOnline,
                ),
                const SizedBox(height: AppSpacing.md),
                if (topAlert != null)
                  _OfficialAlertBanner(
                    alert: topAlert,
                    simpleLanguage: prefs.simpleLanguageAlerts,
                    onTapOrientation: () => context.go(AppRoutes.alerts),
                  )
                else if (isUnlocked)
                  _CalmAlertBanner(
                    cityUf: '${activeLoc.city}, ${activeLoc.stateUf}',
                    onTapAlerts: () => context.go(AppRoutes.alerts),
                  ),
                const SizedBox(height: AppSpacing.md),
                if (!isUnlocked)
                  LockedFeatureCard(
                    eyebrow: 'Irrigação · Acesso restrito',
                    eyebrowIcon: AppIconName.drop,
                    title: 'Janela de Irrigação Bloqueada',
                    message: 'Faça login (e-mail/senha ou Google) e cadastre '
                        'seu CEP ou PIN no mapa para liberar recomendações '
                        'reais de irrigação, pulverização (Delta-T Stull) e alertas.',
                    primaryLabel: 'Fazer login e cadastrar localização',
                    onPrimary: () => authState.isAuthenticated
                        ? context.push(AppRoutes.locationSetup)
                        : context.push(AppRoutes.login),
                    secondaryLabel:
                        authState.isAuthenticated ? null : 'Criar conta grátis',
                    onSecondary: authState.isAuthenticated
                        ? null
                        : () => context.push('${AppRoutes.login}?mode=register'),
                  )
                else if (snapAsync!.isLoading && snapshot == null) ...[
                  AppWeatherLoadingCard(
                    locationLabel: '${activeLoc.city}, ${activeLoc.stateUf}',
                  ),
                ] else if (snapshot == null) ...[
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppCardTopline(
                          label: 'Previsão indisponível',
                          leading: AppIcon(AppIconName.wifi, size: 16),
                          trailing: AppStatusBadge(
                            label: 'Sem cache',
                            tone: AppBadgeTone.warning,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          snapshotRes?.lastError?.message ??
                              'Sem conexão e sem leitura salva para ${activeLoc.city}.',
                          style: context.mcText.bodyMedium?.copyWith(
                            color: mc.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppButton(
                          label: 'Tentar novamente',
                          icon: AppIconName.refresh,
                          onPressed: () => ref.invalidate(
                            _todaySnapshotProvider((
                              accountId: accountId,
                              location: activeLoc,
                            )),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  if (snapshotRes?.origin == DataOrigin.staleCache ||
                      !network.isOnline)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: AppStatusBadge(
                          label: 'Cache offline · última coleta $lastSyncLabel',
                          tone: AppBadgeTone.warning,
                        ),
                      ),
                    ),
                  if (availableCrops.isNotEmpty) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          if (availableCrops.length > 1)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: _CropSelectCard(
                                label: 'Todos',
                                selected: showAllCropsMode,
                                onTap: () => setState(() {
                                  _selectedCrop = null;
                                  _selectedIrrigationDayIdx = 0;
                                  _selectedSprayDayIdx = 0;
                                }),
                              ),
                            ),
                          for (final crop in availableCrops)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: _CropSelectCard(
                                label: crop,
                                selected: showAllCropsMode ||
                                    crop == effectiveSelectedCrop,
                                isFocused: crop == effectiveSelectedCrop,
                                onTap: () => setState(() {
                                  _selectedCrop = crop;
                                  _selectedIrrigationDayIdx = 0;
                                  _selectedSprayDayIdx = 0;
                                }),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  // 1-2. Irrigacao (Geral ou cultura focada, com seletor 7 dias) + Pulverizacao 7 dias
                  if (advisory != null) ...[
                    AdaptiveBentoGrid(
                      items: [
                        AdaptiveBentoItem(
                          child: _IrrigationBentoCard(
                            advisory: advisory,
                            selectedIndex: _selectedIrrigationDayIdx,
                            metricUnits: prefs.metricUnits,
                            isGeneralMode: showAllCropsMode,
                            onSelectDay: (idx) => setState(
                              () => _selectedIrrigationDayIdx = idx,
                            ),
                          ),
                        ),
                        AdaptiveBentoItem(
                          child: _SprayingBentoCard(
                            advisory: advisory,
                            selectedIndex: _selectedSprayDayIdx,
                            metricUnits: prefs.metricUnits,
                            onSelectDay: (idx) =>
                                setState(() => _selectedSprayDayIdx = idx),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  // 3-4. Previsao 24h (curva verde + pilula %|mm) + 7 dias
                  AdaptiveBentoGrid(
                    items: [
                      AdaptiveBentoItem(
                        child: _HourlyForecastBentoCard(
                          slots: snapshot.hourlySlots
                              .take(24)
                              .toList(growable: false),
                          metricUnits: prefs.metricUnits,
                        ),
                      ),
                      AdaptiveBentoItem(
                        child: _DailyForecastBentoCard(
                          daily: snapshot.daily,
                          metricUnits: prefs.metricUnits,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // 5-6. Vento com Bussola + Estacao INMET ES / ANA HidroWeb
                  AdaptiveBentoGrid(
                    items: [
                      AdaptiveBentoItem(
                        child: _WindCompassCard(
                          snapshot: snapshot,
                          metricUnits: prefs.metricUnits,
                        ),
                      ),
                      AdaptiveBentoItem(
                        child: _StationTelemetryCard(
                          snapshot: snapshot,
                          metricUnits: prefs.metricUnits,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // 7. Gauges compactos: Umidade, Pressao, UV, Chuva/Sensacao/Visib.
                  _CompactTelemetryRow(
                    snapshot: snapshot,
                    metricUnits: prefs.metricUnits,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // 8. Diagnostico fitossanitario + Fase da Lua
                  AdaptiveBentoGrid(
                    items: [
                      if (advisory != null)
                        AdaptiveBentoItem(
                          child: _HealthDiagnosisCard(
                            advisory: advisory,
                            simpleLanguage: prefs.simpleLanguageAlerts,
                            isGeneralMode: showAllCropsMode,
                          ),
                        ),
                      AdaptiveBentoItem(
                        child: _MoonPhaseCard(dateUtc: snapshot.syncedAtUtc),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // 9. Validar condicao no campo -> RainFeedbackSheet
                  AppCard(
                    onTap: () => RainFeedbackSheet.show(context),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 15,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: mc.brandSoftBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: AppIcon(
                            AppIconName.cloudRain,
                            size: 19,
                            color: mc.brandSoftText,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Validar condição no campo',
                                style: context.mcText.titleSmall?.copyWith(
                                  color: mc.textPrimary,
                                ),
                              ),
                              Text(
                                'Confirme se choveu para ajustar a irrigação hoje',
                                style: context.mcText.bodySmall?.copyWith(
                                  color: mc.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AppIcon(
                          AppIconName.chevron,
                          size: 18,
                          color: mc.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  LocalRainConfirmationKind _resolveRecentRainKind(
    List<RainReportsTableData> reports,
  ) {
    final cutoff = DateTime.now().toUtc().subtract(const Duration(hours: 18));
    for (final r in reports) {
      if (r.measuredAtUtc.isBefore(cutoff)) continue;
      if (!r.didRain) continue;
      if ((r.volumeMm ?? 0) >= 10) return LocalRainConfirmationKind.heavyRain;
      return LocalRainConfirmationKind.lightRain;
    }
    return LocalRainConfirmationKind.none;
  }
}

class _IrrigationBentoCard extends StatelessWidget {
  const _IrrigationBentoCard({
    required this.advisory,
    required this.selectedIndex,
    required this.metricUnits,
    required this.onSelectDay,
    this.isGeneralMode = false,
  });

  final CropAdvisoryDigest advisory;
  final int selectedIndex;
  final bool metricUnits;
  final ValueChanged<int> onSelectDay;
  final bool isGeneralMode;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final irr = advisory.irrigation;
    final safeIdx = irr.days.isEmpty
        ? 0
        : selectedIndex.clamp(0, irr.days.length - 1);
    final selectedDay = irr.days.isNotEmpty ? irr.days[safeIdx] : null;
    final isTodaySelected = selectedDay == null || selectedDay.dayOffset == 0;

    final now = DateTime.now();
    final nowHour = now.hour + now.minute / 60.0;
    final activeStatus = selectedDay?.status ?? irr.status;
    final activeStatusLabel = selectedDay?.statusLabel ?? irr.statusLabel;
    final activeHeadline = selectedDay?.headline ?? irr.headline;
    final activeReason = selectedDay?.plainReason ?? irr.plainReason;
    final activeStart = selectedDay?.startHour ?? irr.bestStartHourToday;
    final activeEnd = selectedDay?.endHour ?? irr.bestEndHourToday;
    final activeDemand = selectedDay?.waterDemandMmDay ?? irr.waterDemandMmDay;
    final activeRainNotice =
        selectedDay != null ? selectedDay.rainNotice : irr.rainNotice;

    final tone = activeStatus == AdvisoryTemporalStatus.unfavorable
        ? AppBadgeTone.warning
        : (activeStatus == AdvisoryTemporalStatus.inProgress ||
                activeStatus == AdvisoryTemporalStatus.available
            ? AppBadgeTone.brand
            : AppBadgeTone.info);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCardTopline(
            label: isGeneralMode
                ? 'Irrigação · Geral'
                : 'Irrigação · ${advisory.crop.name}',
            leading: const AppIcon(AppIconName.drop, size: 16),
            trailing: AppStatusBadge(label: activeStatusLabel, tone: tone),
          ),
          if (irr.days.isNotEmpty) ...[
            const SizedBox(height: 8),
            // 5 dias fixos (Hoje + 4) com mesma largura e zero rolagem horizontal
            Builder(
              builder: (_) {
                final visibleDays = irr.days.take(5).toList(growable: false);
                final clampedIdx = safeIdx.clamp(0, visibleDays.length - 1);
                return Row(
                  children: [
                    for (var i = 0; i < visibleDays.length; i++) ...[
                      if (i > 0) const SizedBox(width: 5),
                      Expanded(
                        child: _SprayDayPill(
                          label: visibleDays[i].dayLabel,
                          selected: i == clampedIdx,
                          isBest: false,
                          onTap: () => onSelectDay(i),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
          const SizedBox(height: 8),
          Text(
            activeHeadline,
            style: context.mcText.headlineSmall?.copyWith(
              color: mc.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            activeReason,
            style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
          ),
          const SizedBox(height: 12),
          IrrigationZoneTimeline(
            startHour: activeStart,
            endHour: activeEnd,
            nowHour: isTodaySelected ? nowHour : null,
            highlightColor: activeStatus == AdvisoryTemporalStatus.unfavorable
                ? AppColors.statusOfflineDot
                : mc.brandPrimary,
          ),
          if (activeRainNotice != null) ...[
            const SizedBox(height: 8),
            Text(
              activeRainNotice,
              style: context.mcText.labelSmall?.copyWith(
                color: mc.alertWarningText,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                'Demanda: ${UnitConverter.formatRain(activeDemand, metricUnits: metricUnits)}/dia',
                style: context.mcText.labelSmall?.copyWith(
                  color: mc.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                selectedDay != null && selectedDay.dayOffset > 0
                    ? 'Chuva ${selectedDay.dayLabel}: ${UnitConverter.formatRain(selectedDay.rainMm, metricUnits: metricUnits)} (${selectedDay.rainProbPct}%)'
                    : 'Amanhã: ${irr.bestTimeTomorrow}',
                style: context.mcText.labelSmall?.copyWith(
                  color: mc.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SprayingBentoCard extends StatelessWidget {
  const _SprayingBentoCard({
    required this.advisory,
    required this.selectedIndex,
    required this.metricUnits,
    required this.onSelectDay,
  });

  final CropAdvisoryDigest advisory;
  final int selectedIndex;
  final bool metricUnits;
  final ValueChanged<int> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final spray = advisory.spraying;
    final safeIdx = spray.days.isEmpty
        ? 0
        : selectedIndex.clamp(0, spray.days.length - 1);
    final selectedDay = spray.days.isNotEmpty ? spray.days[safeIdx] : null;
    final deltaTValue = selectedDay?.deltaTStullC ?? spray.deltaTNowStullC;
    final deltaTText =
        '${deltaTValue.toStringAsFixed(1).replaceAll('.', ',')} °C';

    final tone = switch (spray.currentLevel) {
      SpraySafetyLevel.ideal => AppBadgeTone.brand,
      SpraySafetyLevel.caution => AppBadgeTone.warning,
      SpraySafetyLevel.avoid => AppBadgeTone.danger,
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCardTopline(
            label: 'Pulverização · 5 dias',
            leading: const AppIcon(AppIconName.sprout, size: 16),
            trailing: AppStatusBadge(label: spray.statusLabel, tone: tone),
          ),
          const SizedBox(height: 8),
          // 5 dias fixos (Hoje + 4) com mesma largura e zero rolagem horizontal
          Builder(
            builder: (_) {
              final visibleDays = spray.days.take(5).toList(growable: false);
              if (visibleDays.isEmpty) return const SizedBox.shrink();
              final clampedIdx = safeIdx.clamp(0, visibleDays.length - 1);
              return Row(
                children: [
                  for (var i = 0; i < visibleDays.length; i++) ...[
                    if (i > 0) const SizedBox(width: 5),
                    Expanded(
                      child: _SprayDayPill(
                        label: visibleDays[i].isBest
                            ? '${visibleDays[i].dayLabel} ★'
                            : visibleDays[i].dayLabel,
                        selected: i == clampedIdx,
                        isBest: visibleDays[i].isBest,
                        onTap: () => onSelectDay(i),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            selectedDay != null
                ? '${selectedDay.dayLabel} · ${selectedDay.bestWindowRange}'
                : spray.bestWeekDayHeadline,
            style: context.mcText.headlineSmall?.copyWith(
              color: mc.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 8),
          if (selectedDay != null)
            IrrigationZoneTimeline(
              startHour: selectedDay.startHour.toDouble(),
              endHour: selectedDay.endHour.toDouble(),
              highlightColor: selectedDay.hasWindow
                  ? mc.brandPrimary
                  : AppColors.statusOfflineDot,
            ),
          const SizedBox(height: 8),
          // 3 .spray-reason-chip (Delta-T Stull, Vento, Chuva)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _ReasonChip(label: 'ΔT Stull', value: deltaTText),
              _ReasonChip(
                label: 'Vento',
                value: UnitConverter.formatWind(
                  selectedDay?.windKmh ?? 0,
                  metricUnits: metricUnits,
                ),
              ),
              _ReasonChip(
                label: 'Sem chuva',
                value: '${selectedDay?.rainFreeHours ?? 4}h mín.',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReasonChip extends StatelessWidget {
  const _ReasonChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final glass = SolarAtmosphereScope.maybeOf(context)?.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: glass?.cardSubtleBg ?? mc.bgCardSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: glass?.cardBorder ?? mc.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: context.mcText.labelSmall?.copyWith(
              fontSize: 10.5,
              color: mc.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: context.mcText.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: mc.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _HourlyForecastBentoCard extends StatelessWidget {
  const _HourlyForecastBentoCard({
    required this.slots,
    required this.metricUnits,
  });

  final List<HourlyWeatherSlot> slots;
  final bool metricUnits;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    if (slots.isEmpty) return const SizedBox.shrink();
    final temps = slots.map((s) => s.tempC).toList(growable: false);
    const slotWidth = 74.0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppCardTopline(
            label: 'Previsão 24 horas',
            leading: AppIcon(AppIconName.clock, size: 16),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: slotWidth * slots.length,
              child: Column(
                children: [
                  HourlyCurveChart(temperatures: temps, height: 38),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      for (var i = 0; i < slots.length; i++)
                        SizedBox(
                          width: slotWidth,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Column(
                              children: [
                                Text(
                                  UnitConverter.formatTemp(
                                    slots[i].tempC,
                                    metricUnits: metricUnits,
                                  ),
                                  style: context.mcText.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: i == 0
                                        ? mc.brandSoftText
                                        : mc.textPrimary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Builder(
                                  builder: (context) {
                                    final s = slots[i];
                                    final AppIconName hIcon;
                                    final Color hColor;
                                    if (s.weatherCode >= 95 && s.weatherCode <= 99) {
                                      hIcon = AppIconName.cloudLightning;
                                      hColor = context.isDarkMode
                                          ? const Color(0xFFC084FC)
                                          : const Color(0xFF7C3AED);
                                    } else if (s.rainProbPct >= 50 ||
                                        s.rainMm >= 0.4 ||
                                        (s.weatherCode >= 51 && s.weatherCode <= 86)) {
                                      hIcon = AppIconName.cloudRain;
                                      hColor = mc.infoText;
                                    } else if (s.weatherCode == 45 || s.weatherCode == 48) {
                                      hIcon = AppIconName.fog;
                                      hColor = mc.textSecondary;
                                    } else if (s.weatherCode == 3 || s.cloudCoverPct >= 75) {
                                      hIcon = AppIconName.cloud;
                                      hColor = mc.textSecondary;
                                    } else if (s.weatherCode == 0 ||
                                        (s.cloudCoverPct >= 0 && s.cloudCoverPct < 25 && s.weatherCode <= 1)) {
                                      hIcon = s.isNight ? AppIconName.moon : AppIconName.sun;
                                      hColor = s.isNight
                                          ? const Color(0xFF93C5FD)
                                          : (context.isDarkMode
                                              ? const Color(0xFFFBBF24)
                                              : const Color(0xFFD97706));
                                    } else {
                                      hIcon = s.isNight
                                          ? AppIconName.cloudMoon
                                          : AppIconName.cloudSun;
                                      hColor = s.isNight
                                          ? const Color(0xFF93C5FD)
                                          : (context.isDarkMode
                                              ? const Color(0xFFFCD34D)
                                              : const Color(0xFFEA580C));
                                    }
                                    return AppIcon(hIcon, size: 16, color: hColor);
                                  },
                                ),
                                const SizedBox(height: 5),
                                HourlyRainSplitPill(
                                  rainProbPct: slots[i].rainProbPct,
                                  rainMm: slots[i].rainMm,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  i == 0
                                      ? 'Agora'
                                      : '${slots[i].hour24.toString().padLeft(2, '0')}h',
                                  style: context.mcText.labelSmall?.copyWith(
                                    fontSize: 10.5,
                                    color: mc.textMuted,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyForecastBentoCard extends StatelessWidget {
  const _DailyForecastBentoCard({
    required this.daily,
    required this.metricUnits,
  });

  final List<DailyForecastItem> daily;
  final bool metricUnits;

  static ({AppIconName icon, Color color, String fallbackLabel}) _resolveDailyVisual(
    String iconName, {
    required bool isDark,
    required Color fallbackColor,
  }) {
    return switch (iconName) {
      'sun' => (
          icon: AppIconName.sun,
          color: isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
          fallbackLabel: 'Ensolarado',
        ),
      'cloudSun' => (
          icon: AppIconName.cloudSun,
          color: isDark ? const Color(0xFFFCD34D) : const Color(0xFFEA580C),
          fallbackLabel: 'Sol entre nuvens',
        ),
      'cloud' => (
          icon: AppIconName.cloud,
          color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF64748B),
          fallbackLabel: 'Nublado',
        ),
      'fog' => (
          icon: AppIconName.fog,
          color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF64748B),
          fallbackLabel: 'Neblina',
        ),
      'cloudRain' || 'rain' => (
          icon: AppIconName.cloudRain,
          color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
          fallbackLabel: 'Chuva',
        ),
      'cloudLightning' || 'storm' => (
          icon: AppIconName.cloudLightning,
          color: isDark ? const Color(0xFFC084FC) : const Color(0xFF7C3AED),
          fallbackLabel: 'Tempestade',
        ),
      _ => (
          icon: AppIconName.cloudSun,
          color: fallbackColor,
          fallbackLabel: 'Variável',
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final isDark = context.isDarkMode;
    if (daily.isEmpty) return const SizedBox.shrink();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppCardTopline(
            label: 'Previsão de 7 dias',
            leading: AppIcon(AppIconName.calendar, size: 16),
          ),
          const SizedBox(height: 8),
          for (final d in daily)
            Builder(
              builder: (context) {
                final visual = _resolveDailyVisual(
                  d.iconName,
                  isDark: isDark,
                  fallbackColor: mc.textSecondary,
                );
                final condLabel = d.conditionLabel.isNotEmpty
                    ? d.conditionLabel
                    : visual.fallbackLabel;
                final tooltipMsg = d.rainSumMm >= 0.4
                    ? '$condLabel · ${d.rainProbPct}% (${UnitConverter.formatRain(d.rainSumMm, metricUnits: metricUnits)})'
                    : '$condLabel · ${d.rainProbPct}% chuva';

                return Tooltip(
                  message: tooltipMsg,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 44,
                          child: Text(
                            d.dayLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.mcText.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: mc.textPrimary,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 26,
                          child: Center(
                            child: Semantics(
                              label: condLabel,
                              child: AppIcon(
                                visual.icon,
                                size: 18,
                                color: visual.color,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        SizedBox(
                          width: 34,
                          child: Text(
                            '${d.rainProbPct}%',
                            style: context.mcText.labelSmall?.copyWith(
                              color: d.rainProbPct >= 40
                                  ? mc.infoText
                                  : mc.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 32,
                          child: Text(
                            UnitConverter.formatTemp(
                              d.minTempC.toDouble(),
                              metricUnits: metricUnits,
                            ),
                            textAlign: TextAlign.right,
                            style: context.mcText.bodySmall?.copyWith(
                              color: mc.textSecondary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final w = constraints.maxWidth;
                              final left = w * (d.rangeStartPct / 100.0);
                              final barW = (w * (d.rangeWidthPct / 100.0))
                                  .clamp(14.0, w - left);
                              final dotLeft = d.currentDotPct != null
                                  ? (w * (d.currentDotPct! / 100.0) - 4)
                                      .clamp(0.0, w - 8)
                                  : null;
                              return SizedBox(
                                height: 10,
                                child: Stack(
                                  alignment: Alignment.centerLeft,
                                  children: [
                                    Container(
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: mc.bgCardSubtle,
                                        borderRadius: AppRadii.pillBorder,
                                      ),
                                    ),
                                    Positioned(
                                      left: left,
                                      width: barW,
                                      child: Container(
                                        height: 6,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFF38BDF8),
                                              Color(0xFFF59E0B),
                                            ],
                                          ),
                                          borderRadius: AppRadii.pillBorder,
                                        ),
                                      ),
                                    ),
                                    if (dotLeft != null)
                                      Positioned(
                                        left: dotLeft,
                                        child: Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: isDark
                                                  ? Colors.black54
                                                  : mc.textPrimary,
                                              width: 1.2,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 34,
                          child: Text(
                            UnitConverter.formatTemp(
                              d.maxTempC.toDouble(),
                              metricUnits: metricUnits,
                            ),
                            textAlign: TextAlign.right,
                            style: context.mcText.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: mc.textPrimary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _WindCompassCard extends ConsumerStatefulWidget {
  const _WindCompassCard({
    required this.snapshot,
    required this.metricUnits,
  });

  final IntegratedWeatherSnapshot snapshot;
  final bool metricUnits;

  @override
  ConsumerState<_WindCompassCard> createState() => _WindCompassCardState();
}

class _WindCompassCardState extends ConsumerState<_WindCompassCard>
    with WidgetsBindingObserver {
  StreamSubscription<DeviceHeadingReading>? _headingSub;
  bool _followDevice = true;
  bool _sensorAvailable = false;
  bool _needsCalibration = false;
  bool _appActive = true;
  double? _smoothedHeadingDeg;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncSubscription());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    _syncSubscription();
  }

  void _syncSubscription() {
    if (!mounted) return;
    if (!_followDevice || !_appActive) {
      unawaited(_headingSub?.cancel());
      _headingSub = null;
      return;
    }
    if (_headingSub != null) return;
    final service = ref.read(deviceCompassServiceProvider);
    _headingSub = service.headingStream().listen((reading) {
      if (!mounted) return;
      if (!reading.isAvailable) {
        unawaited(_headingSub?.cancel());
        _headingSub = null;
        if (_sensorAvailable || _smoothedHeadingDeg != null) {
          setState(() {
            _sensorAvailable = false;
            _needsCalibration = false;
            _smoothedHeadingDeg = null;
          });
        }
        return;
      }
      final prev = _smoothedHeadingDeg;
      final next = prev == null
          ? reading.headingDeg
          : DeviceCompassService.smoothHeadingDeg(prev, reading.headingDeg);
      final changed = !_sensorAvailable ||
          _needsCalibration != reading.needsCalibration ||
          prev == null ||
          (next - prev).abs() >= 0.4;
      if (changed) {
        setState(() {
          _sensorAvailable = true;
          _needsCalibration = reading.needsCalibration;
          _smoothedHeadingDeg = next;
        });
      }
    });
  }

  void _toggleFollowDevice() {
    setState(() => _followDevice = !_followDevice);
    _syncSubscription();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_headingSub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final compact = AppBreakpoints.of(context).isCompact;
    final snapshot = widget.snapshot;
    final metricUnits = widget.metricUnits;
    final isLive =
        _followDevice && _sensorAvailable && _smoothedHeadingDeg != null;
    final liveHeading = _smoothedHeadingDeg ?? 0.0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCardTopline(
            label: 'Vento e direção',
            leading: const AppIcon(AppIconName.wind, size: 16),
            trailing: _sensorAvailable
                ? InkWell(
                    borderRadius: AppRadii.pillBorder,
                    onTap: _toggleFollowDevice,
                    child: AppStatusBadge(
                      label: isLive ? 'Ao vivo' : 'Fixo N↑',
                      tone: isLive ? AppBadgeTone.brand : AppBadgeTone.neutral,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StatLine(
                      label: 'Vento',
                      value: UnitConverter.formatWind(
                        snapshot.windSpeedKmh,
                        metricUnits: metricUnits,
                      ),
                    ),
                    const Divider(height: 14),
                    _StatLine(
                      label: 'Rajadas',
                      value: UnitConverter.formatWind(
                        snapshot.windGustKmh,
                        metricUnits: metricUnits,
                      ),
                    ),
                    const Divider(height: 14),
                    _StatLine(
                      label: 'Direção',
                      value:
                          '${snapshot.windDirectionDeg}° ${snapshot.windCardinal}',
                    ),
                    if (isLive) ...[
                      const Divider(height: 14),
                      _StatLine(
                        label: 'Celular',
                        value:
                            '${liveHeading.round()}° ${DeviceCompassService.cardinalForHeading(liveHeading)}',
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: WindCompassDial(
                  directionDeg: snapshot.windDirectionDeg,
                  cardinal: snapshot.windCardinal,
                  speedLabel: (metricUnits
                          ? snapshot.windSpeedKmh
                          : snapshot.windSpeedKmh * 0.621371)
                      .round()
                      .toString(),
                  unitLabel: metricUnits ? 'km/h' : 'mph',
                  deviceHeadingDeg: liveHeading,
                  isLiveHeading: isLive,
                  size: compact ? 104 : 118,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isLive && _needsCalibration
                ? 'Precisão baixa: mova o aparelho em "8" para calibrar.'
                : 'Risco de deriva estimado: ${snapshot.embrapa.driftRiskLabel}',
            style: context.mcText.labelSmall?.copyWith(
              color: isLive && _needsCalibration
                  ? mc.alertWarningText
                  : mc.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StationTelemetryCard extends StatelessWidget {
  const _StationTelemetryCard({
    required this.snapshot,
    required this.metricUnits,
  });

  final IntegratedWeatherSnapshot snapshot;
  final bool metricUnits;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final st = snapshot.inmetStation;
    final ana = snapshot.anaHydro;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCardTopline(
            label: 'Estação INMET · ${st.stationCode}',
            leading: const AppIcon(AppIconName.location, size: 16),
            trailing: AppStatusBadge(
              label:
                  UnitConverter.formatDistance(st.distanceKm, metricUnits: metricUnits),
              tone: AppBadgeTone.neutral,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            st.stationName,
            style: context.mcText.titleMedium?.copyWith(color: mc.textPrimary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              _MiniFactor(
                label: 'Temp./UR',
                value:
                    '${UnitConverter.formatTemp(st.temperatureC, metricUnits: metricUnits)} · ${st.humidityPct}%',
              ),
              _MiniFactor(
                label: 'Orvalho',
                value: UnitConverter.formatTemp(
                  st.dewPointC,
                  metricUnits: metricUnits,
                ),
              ),
              _MiniFactor(
                label: 'ANA · ${ana.riverName}',
                value: '${ana.riverLevelCm} cm (${ana.hydroStatus})',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Referências regionais calibradas localmente.',
            style: context.mcText.labelSmall?.copyWith(color: mc.textMuted),
          ),
        ],
      ),
    );
  }
}

class _CompactTelemetryRow extends StatelessWidget {
  const _CompactTelemetryRow({
    required this.snapshot,
    required this.metricUnits,
  });

  final IntegratedWeatherSnapshot snapshot;
  final bool metricUnits;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final humidityCard = AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          const AppCardTopline(
            label: 'Umidade',
            leading: AppIcon(AppIconName.drop, size: 14),
          ),
          const SizedBox(height: 8),
          CircularMetricGauge(
            fraction: snapshot.humidityPct / 100.0,
            valueLabel: '${snapshot.humidityPct}',
            unitLabel: '%',
            accentColor: mc.infoText,
          ),
          const SizedBox(height: 6),
          Text(
            'Orvalho ${UnitConverter.formatTemp(snapshot.dewPointC, metricUnits: metricUnits)}',
            style: context.mcText.labelSmall?.copyWith(color: mc.textSecondary),
          ),
        ],
      ),
    );
    final pressureCard = AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          const AppCardTopline(
            label: 'Pressão',
            leading: AppIcon(AppIconName.gauge, size: 14),
          ),
          const SizedBox(height: 8),
          CircularMetricGauge(
            fraction: ((snapshot.pressureHpa - 980) / 60).clamp(0, 1),
            valueLabel: '${snapshot.pressureHpa}',
            unitLabel: 'hPa',
            accentColor: mc.brandPrimary,
          ),
          const SizedBox(height: 6),
          Text(
            snapshot.pressureHpa < 1008 ? 'Baixa' : 'Estável',
            style: context.mcText.labelSmall?.copyWith(color: mc.textSecondary),
          ),
        ],
      ),
    );
    final uvCard = AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const AppCardTopline(
            label: 'Índice UV',
            leading: AppIcon(AppIconName.sun, size: 14),
          ),
          const SizedBox(height: 10),
          Text(
            '${snapshot.uvIndex}',
            style: context.mcText.headlineMedium?.copyWith(
              color: mc.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 8),
          UvSpectrumBar(uvIndex: snapshot.uvIndex),
          const SizedBox(height: 6),
          Text(
            snapshot.uvIndex >= 8
                ? 'Muito alto'
                : (snapshot.uvIndex >= 6 ? 'Alto' : 'Moderado'),
            style: context.mcText.labelSmall?.copyWith(color: mc.textSecondary),
          ),
        ],
      ),
    );
    final rainCard = AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const AppCardTopline(
            label: 'Chuva / ΔT',
            leading: AppIcon(AppIconName.cloudRain, size: 14),
          ),
          const SizedBox(height: 10),
          Text(
            UnitConverter.formatRain(
              snapshot.todayRainMm,
              metricUnits: metricUnits,
            ),
            style: context.mcText.headlineMedium?.copyWith(
              color: mc.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'ΔT Stull: ${snapshot.deltaTStullC.toStringAsFixed(1).replaceAll('.', ',')} °C',
            style: context.mcText.labelSmall?.copyWith(
              color: mc.brandSoftText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Sensação ${UnitConverter.formatTemp(snapshot.feelsLikeC, metricUnits: metricUnits)} · ET₀ ${UnitConverter.formatRain(snapshot.et0Mm, metricUnits: metricUnits)}',
            style: context.mcText.labelSmall?.copyWith(
              color: mc.textSecondary,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        if (constraints.maxWidth >= 900) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: humidityCard),
                const SizedBox(width: gap),
                Expanded(child: pressureCard),
                const SizedBox(width: gap),
                Expanded(child: uvCard),
                const SizedBox(width: gap),
                Expanded(child: rainCard),
              ],
            ),
          );
        }
        return Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: humidityCard),
                  const SizedBox(width: gap),
                  Expanded(child: pressureCard),
                ],
              ),
            ),
            const SizedBox(height: gap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: uvCard),
                  const SizedBox(width: gap),
                  Expanded(child: rainCard),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MoonPhaseCard extends StatelessWidget {
  const _MoonPhaseCard({required this.dateUtc});

  final DateTime dateUtc;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final phase = MoonPhaseWidget.computePhase(dateUtc);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppCardTopline(
            label: 'Fase da lua',
            leading: AppIcon(AppIconName.moon, size: 16),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              MoonPhaseWidget(dateUtc: dateUtc, size: 74),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      phase.label,
                      style: context.mcText.titleMedium
                          ?.copyWith(color: mc.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Iluminação estimada: ${phase.illuminationPct.round()}%',
                      style: context.mcText.bodySmall?.copyWith(
                        color: mc.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HealthDiagnosisCard extends StatelessWidget {
  const _HealthDiagnosisCard({
    required this.advisory,
    required this.simpleLanguage,
    this.isGeneralMode = false,
  });

  final CropAdvisoryDigest advisory;
  final bool simpleLanguage;
  final bool isGeneralMode;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final h = advisory.health;
    final tone = advisory.overallLevel == AdvisorySeverityLevel.urgent
        ? AppBadgeTone.danger
        : (advisory.overallLevel == AdvisorySeverityLevel.attention
            ? AppBadgeTone.warning
            : AppBadgeTone.brand);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCardTopline(
            label: isGeneralMode
                ? 'Diagnóstico · Geral'
                : 'Diagnóstico · ${advisory.crop.name}',
            leading: const AppIcon(AppIconName.leaf, size: 16),
            trailing: AppStatusBadge(label: h.thermalBadge, tone: tone),
          ),
          const SizedBox(height: 6),
          Text(
            advisory.overallHeadline,
            style: context.mcText.titleMedium?.copyWith(
              color: mc.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (advisory.isCustomFallback &&
              advisory.requestedCropName.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'A cultura "${advisory.requestedCropName}" não está nas 46 fichas '
              'oficiais — usando diretrizes gerais.',
              style: context.mcText.labelSmall?.copyWith(
                color: mc.alertWarningText,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            h.thermalPlainText,
            style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            h.diseasePlainAdvice,
            style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
          ),
          if (!simpleLanguage) ...[
            const SizedBox(height: 4),
            Text(
              h.windRiskText,
              style: context.mcText.bodySmall?.copyWith(color: mc.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: context.mcText.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: mc.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniFactor extends StatelessWidget {
  const _MiniFactor({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.mcText.labelSmall?.copyWith(
            fontSize: 10.5,
            color: mc.textMuted,
          ),
        ),
        Text(
          value,
          style: context.mcText.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: mc.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _CalmAlertBanner extends StatelessWidget {
  const _CalmAlertBanner({
    required this.cityUf,
    required this.onTapAlerts,
  });

  final String cityUf;
  final VoidCallback onTapAlerts;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return AppCard(
      onTap: onTapAlerts,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: mc.brandSoftBg,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: AppIcon(
              AppIconName.shield,
              size: 18,
              color: mc.brandSoftText,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sem alertas ativos',
                  style: context.mcText.titleSmall?.copyWith(
                    color: mc.textPrimary,
                  ),
                ),
                Text(
                  'Nenhum aviso oficial vigente para $cityUf',
                  style: context.mcText.bodySmall?.copyWith(
                    color: mc.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          AppIcon(AppIconName.chevron, size: 17, color: mc.textSecondary),
        ],
      ),
    );
  }
}

final _activeLocationsProvider =
    StreamProvider.family<List<SavedLocationModel>, String>((ref, accountId) {
  return ref.watch(locationsRepositoryProvider).watchLocations(accountId);
});

final _todayPrefsProvider =
    StreamProvider.family<UserPreferencesModel, String>((ref, accountId) {
  return ref
      .watch(accountPreferencesRepositoryProvider)
      .watchPreferences(accountId);
});

final _todayRainReportsProvider =
    StreamProvider.family<List<RainReportsTableData>, String>((ref, accountId) {
  return ref.watch(weatherRepositoryProvider).watchRainReports(accountId);
});

final _todaySnapshotProvider = FutureProvider.family<
    CachedResource<IntegratedWeatherSnapshot>,
    ({String accountId, SavedLocationModel location})>((ref, args) {
  return ref.watch(weatherRepositoryProvider).getSnapshotForLocation(
        accountId: args.accountId,
        locationId: args.location.id,
        farmName: args.location.propertyName,
        city: args.location.city,
        stateUf: args.location.stateUf,
        latitude: args.location.latitude,
        longitude: args.location.longitude,
        ibgeCode: args.location.ibgeCode,
      );
});

final _cachedAlertsProvider =
    StreamProvider<List<OfficialAlertsTableData>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final now = DateTime.now().toUtc();
  return db.select(db.officialAlertsTable).watch().map((rows) {
    final valid = rows.where((r) {
      final end = r.endsAtUtc;
      return end == null || !end.isBefore(now);
    }).toList();
    valid.sort((a, b) => b.level.compareTo(a.level));
    return valid;
  });
});

class _HeroWeatherHeader extends ConsumerWidget {
  const _HeroWeatherHeader({
    required this.activeLocation,
    required this.snapshot,
    required this.isAuthenticated,
    required this.metricUnits,
    required this.lastSyncLabel,
    required this.isOffline,
  });

  final SavedLocationModel? activeLocation;
  final IntegratedWeatherSnapshot? snapshot;
  final bool isAuthenticated;
  final bool metricUnits;
  final String lastSyncLabel;
  final bool isOffline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = SolarAtmosphereScope.maybeOf(context);
    final glass = scope?.palette;
    final previewScenario = ref.watch(atmospherePreviewProvider);
    final heroPhase = scope?.phase ?? SolarPhase.day;
    final heroCondition = previewScenario != AtmospherePreviewScenario.real
        ? (scope?.condition ?? SkyWeatherCondition.partlyCloudy)
        : (snapshot != null
            ? (snapshot!.lightningRisk.activeNow
                ? SkyWeatherCondition.thunderstorm
                : SolarGlassPalette.conditionFromWmo(snapshot!.weatherCode))
            : (scope?.condition ?? SkyWeatherCondition.partlyCloudy));
    final atmoAccessibility = ref.watch(atmosphereAccessibilityProvider);
    final network = ref.watch(networkQualityProvider);
    final osReducedMotion = MediaQuery.disableAnimationsOf(context);
    final animateHeroIcon = !osReducedMotion &&
        network.isOnline &&
        !network.manualRuralDataSaver &&
        atmoAccessibility.comfortMode != AnimationComfortMode.staticOnly;
    final allowHeroFlash = atmoAccessibility.allowLightningFlashes(
      osDisableAnimations: osReducedMotion,
    );
    final titleColor = glass?.heroTitleColor ?? Colors.white;
    final locColor = glass?.heroLocationColor ?? const Color(0xFFBBF7D0);
    final subColor = glass?.heroSubtitleColor ?? const Color(0xF0F1F5F9);
    final shadows = glass?.heroShadows;

    final loc = activeLocation;
    final snap = snapshot;
    final eyebrow = loc != null
        ? loc.propertyName.toUpperCase()
        : (isAuthenticated ? 'SEM LOCALIZAÇÃO ATIVA' : 'MODO VISITANTE');
    final cityHeadline = loc != null
        ? '${loc.city}, ${loc.stateUf}'
        : 'Configure sua propriedade';

    final bigTemp = snap != null
        ? UnitConverter.formatTemp(snap.currentTempC, metricUnits: metricUnits)
            .replaceAll('C', '')
            .replaceAll('F', '')
        : '--°';

    final subtitle = snap != null
        ? '${snap.conditionText} · '
            '${UnitConverter.formatTemp(snap.highTempC.toDouble(), metricUnits: metricUnits)} / '
            '${UnitConverter.formatTemp(snap.lowTempC.toDouble(), metricUnits: metricUnits)}'
        : (loc == null
            ? 'Sem leitura meteorológica em cache'
            : (isOffline
                ? 'Offline · ${lastSyncLabel.isNotEmpty ? lastSyncLabel : 'sem cache'}'
                : (lastSyncLabel.isNotEmpty
                    ? 'Sincronizado em $lastSyncLabel'
                    : 'Aguardando primeira sincronização')));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 5,
            children: [
              Icon(Icons.near_me_outlined, size: 13, color: locColor),
              Text(
                eyebrow,
                textAlign: TextAlign.center,
                style: context.mcText.labelSmall?.copyWith(
                  color: locColor,
                  letterSpacing: 1.0,
                  fontWeight: FontWeight.w700,
                  shadows: shadows,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            cityHeadline,
            textAlign: TextAlign.center,
            style: context.mcText.headlineMedium?.copyWith(
              color: titleColor,
              fontWeight: FontWeight.w700,
              fontSize: 26,
              shadows: shadows,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AnimatedWeatherHeroIcon(
                  condition: heroCondition,
                  solarPhase: heroPhase,
                  size: 56,
                  animate: animateHeroIcon,
                  allowFlashPulse: allowHeroFlash,
                ),
                const SizedBox(width: 8),
                Text(
                  bigTemp,
                  textAlign: TextAlign.center,
                  style: context.mcText.displayLarge?.copyWith(
                    color: titleColor,
                    fontSize: 72,
                    fontWeight: FontWeight.w400,
                    fontVariations: const [FontVariation('wght', 400)],
                    height: 1.02,
                    shadows: shadows,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              AppIcon(
                switch (heroCondition) {
                  SkyWeatherCondition.clear => heroPhase == SolarPhase.night
                      ? AppIconName.moon
                      : AppIconName.sun,
                  SkyWeatherCondition.partlyCloudy =>
                    heroPhase == SolarPhase.night
                        ? AppIconName.cloudMoon
                        : AppIconName.cloudSun,
                  SkyWeatherCondition.cloudy ||
                  SkyWeatherCondition.fog =>
                    AppIconName.cloud,
                  SkyWeatherCondition.rain => AppIconName.cloudRain,
                  SkyWeatherCondition.preStorm ||
                  SkyWeatherCondition.thunderstorm =>
                    AppIconName.cloudLightning,
                },
                size: 17,
                color: context.isDarkMode ||
                        heroPhase == SolarPhase.dusk ||
                        heroPhase == SolarPhase.night
                    ? AppColors.darkAlertWarningText
                    : const Color(0xFFB45309),
              ),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: context.mcText.bodyMedium?.copyWith(
                  color: subColor,
                  fontWeight: FontWeight.w600,
                  shadows: shadows,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OfficialAlertBanner extends StatelessWidget {
  const _OfficialAlertBanner({
    required this.alert,
    required this.simpleLanguage,
    required this.onTapOrientation,
  });

  final OfficialAlertsTableData alert;
  final bool simpleLanguage;
  final VoidCallback onTapOrientation;

  @override
  Widget build(BuildContext context) {
    final fetched = AppDateFormatters.formatAlertDateTime(alert.fetchedAtUtc);
    final starts = alert.startsAtUtc != null
        ? AppDateFormatters.formatAlertDateTime(alert.startsAtUtc!)
        : null;
    final ends = alert.endsAtUtc != null
        ? AppDateFormatters.formatAlertDateTime(alert.endsAtUtc!)
        : null;

    final isSevere = alert.level >= 3;
    final bannerBg = isSevere
        ? const Color(0xDB5E1216) // vermelho carmim vivo e legivel
        : const Color(0xDB5E3B0A); // ambar rico e legivel
    final bannerBorder = isSevere
        ? const Color(0xCCF87171)
        : const Color(0xCCFBBF24);
    final pillColor = isSevere
        ? const Color(0xFFDC2626)
        : const Color(0xFFD97706);
    final iconColor = isSevere
        ? const Color(0xFFFCA5A5)
        : AppColors.darkAlertWarningText;
    final subTextColor = isSevere
        ? const Color(0xFFFEE2E2)
        : AppColors.darkAlertBannerText;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bannerBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: bannerBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: AppIcon(
                  AppIconName.alertTriangle,
                  size: 18,
                  color: iconColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: pillColor,
                            borderRadius: AppRadii.pillBorder,
                          ),
                          child: Text(
                            '${alert.issuerOrg} informa',
                            style: context.mcText.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            borderRadius: AppRadii.pillBorder,
                          ),
                          child: Text(
                            'Abrangência estadual (${alert.stateUf})',
                            style: context.mcText.labelSmall?.copyWith(
                              color: subTextColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Atualizado em $fetched',
                      style: context.mcText.labelSmall?.copyWith(
                        color: subTextColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${alert.event} · ${alert.severity}',
                      style: context.mcText.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (!simpleLanguage && starts != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Inicia em $starts',
                        style: context.mcText.bodySmall?.copyWith(
                          color: subTextColor,
                        ),
                      ),
                    ],
                    if (ends != null)
                      Text(
                        'Válido até $ends',
                        style: context.mcText.bodySmall?.copyWith(
                          color: subTextColor,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Material(
            color: Colors.black.withValues(alpha: 0.28),
            borderRadius: AppRadii.pillBorder,
            child: InkWell(
              borderRadius: AppRadii.pillBorder,
              onTap: onTapOrientation,
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                decoration: BoxDecoration(
                  borderRadius: AppRadii.pillBorder,
                  border: Border.all(
                    color: bannerBorder.withValues(alpha: 0.65),
                  ),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Ver orientação',
                      style: context.mcText.labelLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const AppIcon(
                      AppIconName.chevron,
                      size: 16,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CropSelectCard extends StatelessWidget {
  const _CropSelectCard({
    required this.label,
    required this.selected,
    required this.onTap,
    this.isFocused = false,
  });

  final String label;
  final bool selected;
  final bool isFocused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final glass = SolarAtmosphereScope.maybeOf(context)?.palette;
    final highlightedFill = isFocused || (label == 'Todos' && selected);
    final bg = highlightedFill
        ? mc.brandPrimary
        : (selected
            ? mc.brandSoftBg
            : (glass?.cardBg ?? mc.bgCard));
    final fg = highlightedFill
        ? mc.onBrand
        : (selected ? mc.brandSoftText : mc.textPrimary);
    final borderColor = highlightedFill
        ? mc.brandPrimary
        : (selected
            ? mc.borderHighlight
            : (glass?.cardBorder ?? mc.borderSubtle));

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  Icon(Icons.check_rounded, size: 15, color: fg),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: context.mcText.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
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

class _SprayDayPill extends StatelessWidget {
  const _SprayDayPill({
    required this.label,
    required this.selected,
    required this.isBest,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isBest;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final bg = selected
        ? mc.brandPrimary
        : (isBest ? mc.brandSoftBg : mc.bgCardSubtle);
    final fg = selected
        ? mc.onBrand
        : (isBest ? mc.brandSoftText : mc.textPrimary);
    final border = selected
        ? mc.brandPrimary
        : (isBest ? mc.borderHighlight : mc.borderSubtle);

    return Material(
      color: bg,
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        borderRadius: AppRadii.pillBorder,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: AppRadii.pillBorder,
            border: Border.all(color: border),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: context.mcText.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
