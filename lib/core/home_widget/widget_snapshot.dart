import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../data/models/alert_models.dart';
import '../../data/models/market_models.dart';
import '../../data/models/weather_models.dart';
import '../agronomy/psychrometrics.dart';
import '../network/cached_resource.dart';
import '../theme/theme.dart';
import '../utils/date_formatters.dart';
import '../utils/input_sanitizer.dart';
import '../utils/unit_converter.dart';
import 'widget_deep_link.dart';

/// Explicit lifecycle state rendered by native Home Screen Widgets.
enum WidgetSnapshotStatus {
  ready('ready'),
  stale('stale'),
  empty('empty'),
  loggedOut('loggedOut');

  const WidgetSnapshotStatus(this.wireValue);
  final String wireValue;

  static WidgetSnapshotStatus fromWire(Object? raw) {
    return WidgetSnapshotStatus.values.firstWhere(
      (item) => item.wireValue == raw,
      orElse: () => WidgetSnapshotStatus.empty,
    );
  }
}

/// Visual tone for the management guidance badge/line on the widget.
enum WidgetManagementTone {
  good('good'),
  caution('caution'),
  alert('alert'),
  neutral('neutral');

  const WidgetManagementTone(this.wireValue);
  final String wireValue;

  static WidgetManagementTone fromWire(Object? raw) {
    return WidgetManagementTone.values.firstWhere(
      (item) => item.wireValue == raw,
      orElse: () => WidgetManagementTone.neutral,
    );
  }
}

/// Compact hourly slot rendered on widget carousel / hourly preset.
@immutable
class WidgetHourlyEntry {
  const WidgetHourlyEntry({
    required this.hourLabel,
    required this.tempDisplay,
    required this.rainPct,
    required this.icon,
  });

  final String hourLabel;
  final String tempDisplay;
  final int? rainPct;
  final String icon;

  Map<String, dynamic> toJson() => {
        'hourLabel': hourLabel,
        'tempDisplay': tempDisplay,
        'rainPct': rainPct,
        'icon': icon,
      };

  static WidgetHourlyEntry? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final hour = InputSanitizer.sanitizePlainText(raw['hourLabel'] ?? '', maxLength: 10);
    final temp = InputSanitizer.sanitizePlainText(raw['tempDisplay'] ?? '', maxLength: 12);
    if (hour.isEmpty && temp.isEmpty) return null;
    return WidgetHourlyEntry(
      hourLabel: hour,
      tempDisplay: temp,
      rainPct: InputSanitizer.parseInt(raw['rainPct'])?.clamp(0, 100),
      icon: _sanitizeSharedIconName((raw['icon'] ?? '').toString()),
    );
  }
}

/// Compact daily rain/temp item rendered on widget 4x3 / carousel page 1.
@immutable
class WidgetWeeklyEntry {
  const WidgetWeeklyEntry({
    required this.dayLabel,
    required this.minMaxDisplay,
    required this.rainPct,
    required this.icon,
  });

  final String dayLabel;
  final String minMaxDisplay;
  final int? rainPct;
  final String icon;

  Map<String, dynamic> toJson() => {
        'dayLabel': dayLabel,
        'minMaxDisplay': minMaxDisplay,
        'rainPct': rainPct,
        'icon': icon,
      };

  static WidgetWeeklyEntry? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final day = InputSanitizer.sanitizePlainText(raw['dayLabel'] ?? '', maxLength: 10);
    final range = InputSanitizer.sanitizePlainText(raw['minMaxDisplay'] ?? '', maxLength: 18);
    if (day.isEmpty && range.isEmpty) return null;
    return WidgetWeeklyEntry(
      dayLabel: day,
      minMaxDisplay: range,
      rainPct: InputSanitizer.parseInt(raw['rainPct'])?.clamp(0, 100),
      icon: _sanitizeSharedIconName((raw['icon'] ?? '').toString()),
    );
  }
}

/// Single market highlight row persisted for Market & Carousel widgets.
@immutable
class WidgetMarketEntry {
  const WidgetMarketEntry({
    required this.label,
    required this.priceDisplay,
    required this.changeDisplay,
    required this.isDown,
  });

  final String label;
  final String priceDisplay;
  final String changeDisplay;
  final bool isDown;

  Map<String, dynamic> toJson() => {
        'label': label,
        'priceDisplay': priceDisplay,
        'changeDisplay': changeDisplay,
        'isDown': isDown,
      };

  static WidgetMarketEntry? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final label = InputSanitizer.sanitizePlainText(raw['label'] ?? '', maxLength: 28);
    final price = InputSanitizer.sanitizePlainText(raw['priceDisplay'] ?? '', maxLength: 22);
    if (label.isEmpty || price.isEmpty) return null;
    return WidgetMarketEntry(
      label: label,
      priceDisplay: price,
      changeDisplay:
          InputSanitizer.sanitizePlainText(raw['changeDisplay'] ?? '', maxLength: 24),
      isDown: raw['isDown'] == true,
    );
  }
}

/// Separate lightweight market snapshot (`mc_widget_market_v1`) so weather sync
/// and market sync never overwrite each other.
@immutable
class WidgetMarketSnapshotV1 {
  const WidgetMarketSnapshotV1({
    required this.items,
    required this.lastUpdatedLabel,
    required this.isOffline,
    required this.deepLinkUri,
    this.schemaVersion = 1,
  });

  final int schemaVersion;
  final List<WidgetMarketEntry> items;
  final String lastUpdatedLabel;
  final bool isOffline;
  final String deepLinkUri;

  factory WidgetMarketSnapshotV1.fromOverview(
    MarketOverviewModel overview, {
    required bool isOffline,
  }) {
    final chosen = <WidgetMarketEntry>[];
    void pushQuote(MarketQuoteModel q, {String? shortLabel}) {
      if (chosen.length >= 4 || q.price.trim().isEmpty) return;
      chosen.add(
        WidgetMarketEntry(
          label: InputSanitizer.sanitizePlainText(
            shortLabel ?? q.name,
            maxLength: 22,
          ),
          priceDisplay: InputSanitizer.sanitizePlainText(q.price, maxLength: 20),
          changeDisplay: InputSanitizer.sanitizePlainText(
            q.variationLabel,
            maxLength: 24,
          ),
          isDown: q.trend == 'down',
        ),
      );
    }

    for (final c in overview.currencies.take(1)) {
      pushQuote(c, shortLabel: c.name.contains('Dólar') ? 'Dólar' : c.name);
    }
    for (final q in overview.nationalQuotes) {
      if (chosen.length >= 4) break;
      pushQuote(q);
    }
    for (final q in overview.exteriorQuotes) {
      if (chosen.length >= 4) break;
      pushQuote(q);
    }

    final synced = overview.liveFxSynced || overview.liveAgroSynced;
    return WidgetMarketSnapshotV1(
      items: chosen,
      lastUpdatedLabel: InputSanitizer.sanitizePlainText(
        !synced
            ? 'Não sincronizado'
            : isOffline
                ? 'Offline · ${overview.lastSyncedLabel}'
                : overview.lastSyncedLabel,
        maxLength: 36,
      ),
      isOffline: isOffline,
      deepLinkUri: WidgetDeepLink.marketUri.toString(),
    );
  }

  String toJsonString() => jsonEncode({
        'schemaVersion': schemaVersion,
        'items': items.map((e) => e.toJson()).toList(growable: false),
        'lastUpdatedLabel': lastUpdatedLabel,
        'isOffline': isOffline,
        'deepLinkUri': deepLinkUri,
      });

  static WidgetMarketSnapshotV1? tryFromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return null;
      if (InputSanitizer.parseInt(json['schemaVersion']) != 1) return null;
      final list = json['items'];
      final items = list is List
          ? list.map(WidgetMarketEntry.tryFromJson).whereType<WidgetMarketEntry>().toList(growable: false)
          : const <WidgetMarketEntry>[];
      return WidgetMarketSnapshotV1(
        items: items,
        lastUpdatedLabel: InputSanitizer.sanitizePlainText(
          json['lastUpdatedLabel'] ?? '',
          maxLength: 36,
        ),
        isOffline: json['isOffline'] == true,
        deepLinkUri: WidgetDeepLink.marketUri.toString(),
      );
    } catch (_) {
      return null;
    }
  }
}

String _sanitizeSharedIconName(String raw) {
  return switch (raw) {
    'sun' ||
    'moon' ||
    'cloudSun' ||
    'cloudMoon' ||
    'cloud' ||
    'fog' ||
    'rain' ||
    'storm' =>
      raw,
    'cloudRain' => 'rain',
    'cloudLightning' => 'storm',
    _ => 'cloudSun',
  };
}

String _sanitizeSolarPhase(String raw, {required bool isDay}) {
  return switch (raw) {
    'dawn' || 'day' || 'dusk' || 'night' => raw,
    _ => isDay ? 'day' : 'night',
  };
}

/// Lightweight, versioned payload persisted to shared OS storage (`SharedPreferences`).
///
/// Security contract:
/// - Contains NO auth tokens, emails, passwords, or raw API envelopes.
/// - Never invents meteorological readings when data is unavailable.
/// - Preserves real `sourceAsOfUtc` timestamps when transitioning to offline/stale.
@immutable
class WidgetSnapshotV1 {
  const WidgetSnapshotV1({
    required this.status,
    required this.accountScopeHash,
    required this.locationId,
    required this.locationLabel,
    required this.conditionText,
    required this.conditionIcon,
    required this.tempDisplay,
    required this.highLowDisplay,
    required this.humidityDisplay,
    required this.windDisplay,
    required this.rainDisplay,
    required this.deltaTDisplay,
    required this.managementSummary,
    required this.managementTone,
    required this.activeAlertsCount,
    required this.topAlertTitle,
    required this.sourceLabel,
    required this.generatedAtUtc,
    required this.sourceAsOfUtc,
    required this.lastUpdatedLabel,
    required this.isOffline,
    required this.deepLinkUri,
    required this.alertDeepLinkUri,
    this.irrigationWindow = '',
    this.sprayingWindow = '',
    this.hourlyItems = const [],
    this.weeklyItems = const [],
    this.solarPhase = 'day',
    this.schemaVersion = currentSchemaVersion,
  });

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final WidgetSnapshotStatus status;
  final String accountScopeHash;
  final String locationId;
  final String locationLabel;
  final String conditionText;
  final String conditionIcon;
  final String solarPhase;
  final String tempDisplay;
  final String highLowDisplay;
  final String humidityDisplay;
  final String windDisplay;
  final String rainDisplay;
  final String deltaTDisplay;
  final String managementSummary;
  final WidgetManagementTone managementTone;
  final int activeAlertsCount;
  final String topAlertTitle;
  final String sourceLabel;
  final DateTime? generatedAtUtc;
  final DateTime? sourceAsOfUtc;
  final String lastUpdatedLabel;
  final bool isOffline;
  final String deepLinkUri;
  final String alertDeepLinkUri;
  final String irrigationWindow;
  final String sprayingWindow;
  final List<WidgetHourlyEntry> hourlyItems;
  final List<WidgetWeeklyEntry> weeklyItems;

  bool get hasWeatherReading =>
      (status == WidgetSnapshotStatus.ready ||
          status == WidgetSnapshotStatus.stale) &&
      tempDisplay.isNotEmpty &&
      tempDisplay != '--';

  factory WidgetSnapshotV1.empty({
    String? message,
    DateTime? nowUtc,
  }) {
    return WidgetSnapshotV1(
      status: WidgetSnapshotStatus.empty,
      accountScopeHash: '',
      locationId: '',
      locationLabel: 'Manejo Certo',
      conditionText: 'Configure seu local',
      conditionIcon: 'cloudSun',
      tempDisplay: '--',
      highLowDisplay: '',
      humidityDisplay: '--',
      windDisplay: '--',
      rainDisplay: '--',
      deltaTDisplay: '--',
      managementSummary:
          message ?? 'Toque para selecionar sua propriedade e sincronizar.',
      managementTone: WidgetManagementTone.neutral,
      activeAlertsCount: 0,
      topAlertTitle: '',
      sourceLabel: 'Sem cache local',
      generatedAtUtc: nowUtc ?? DateTime.now().toUtc(),
      sourceAsOfUtc: null,
      lastUpdatedLabel: 'Aguardando sincronização',
      isOffline: false,
      deepLinkUri: WidgetDeepLink.todayUri().toString(),
      alertDeepLinkUri: WidgetDeepLink.alertsUri.toString(),
    );
  }

  factory WidgetSnapshotV1.loggedOut({DateTime? nowUtc}) {
    return WidgetSnapshotV1(
      status: WidgetSnapshotStatus.loggedOut,
      accountScopeHash: '',
      locationId: '',
      locationLabel: 'Manejo Certo',
      conditionText: 'Sessão encerrada',
      conditionIcon: 'cloudSun',
      tempDisplay: '--',
      highLowDisplay: '',
      humidityDisplay: '--',
      windDisplay: '--',
      rainDisplay: '--',
      deltaTDisplay: '--',
      managementSummary: 'Toque para entrar e acompanhar sua lavoura.',
      managementTone: WidgetManagementTone.neutral,
      activeAlertsCount: 0,
      topAlertTitle: '',
      sourceLabel: 'Dados privados protegidos',
      generatedAtUtc: nowUtc ?? DateTime.now().toUtc(),
      sourceAsOfUtc: null,
      lastUpdatedLabel: 'Entre na sua conta',
      isOffline: false,
      deepLinkUri: WidgetDeepLink.todayUri().toString(),
      alertDeepLinkUri: WidgetDeepLink.alertsUri.toString(),
    );
  }

  /// Builds a rich snapshot from a real `IntegratedWeatherSnapshot`.
  /// Honors `metricUnits` (Q8) and **Stull (2011)** Delta-T (Q7).
  factory WidgetSnapshotV1.fromWeatherSnapshot({
    required IntegratedWeatherSnapshot weather,
    required String accountId,
    required String locationId,
    required DataOrigin origin,
    required bool metricUnits,
    required bool isOffline,
    String irrigationWindow = '',
    String sprayingWindow = '',
    String? managementSummaryOverride,
    WidgetManagementTone? managementToneOverride,
    String? solarPhase,
    DateTime? fetchedAtUtc,
    DateTime? nowUtc,
  }) {
    final now = (nowUtc ?? DateTime.now()).toUtc();
    final sourceAsOf = (fetchedAtUtc ?? weather.syncedAtUtc).toUtc();

    final isStale = isOffline || origin == DataOrigin.staleCache;
    final status =
        isStale ? WidgetSnapshotStatus.stale : WidgetSnapshotStatus.ready;

    final safeCity = InputSanitizer.sanitizePlainText(
      weather.city,
      maxLength: 40,
    );
    final safeUf = InputSanitizer.normalizeBrazilianUf(weather.stateUf);
    final safeFarm = InputSanitizer.sanitizePlainText(
      weather.farmName,
      maxLength: 36,
    );
    final cityLabel = safeUf.isNotEmpty ? '$safeCity, $safeUf' : safeCity;
    final locationLabel = cityLabel.isNotEmpty
        ? cityLabel
        : (safeFarm.isNotEmpty ? safeFarm : 'Manejo Certo');

    final deltaTStull = weather.deltaTStullC > 0
        ? weather.deltaTStullC
        : Psychrometrics.calculateDeltaTStull(
            weather.currentTempC,
            weather.humidityPct.toDouble(),
          );

    final activeAlerts = weather.officialAlerts
        .where((alert) => !alert.isExpiredAt(now))
        .toList(growable: false);
    final topAlert = _pickHighestSeverityAlert(activeAlerts);

    final guidance = (managementSummaryOverride != null &&
            managementSummaryOverride.trim().isNotEmpty)
        ? (
            summary: InputSanitizer.sanitizePlainText(
              managementSummaryOverride,
              maxLength: 110,
            ),
            tone: managementToneOverride ?? WidgetManagementTone.neutral,
          )
        : _buildManagementGuidance(
            weather: weather,
            deltaTStullC: deltaTStull,
            activeAlertsCount: activeAlerts.length,
            topAlert: topAlert,
            metricUnits: metricUnits,
          );

    final tempDisplay = UnitConverter.formatTemp(
      weather.currentTempC,
      metricUnits: metricUnits,
    );
    final lowDisplay = UnitConverter.formatTemp(
      weather.lowTempC.toDouble(),
      metricUnits: metricUnits,
    );
    final highDisplay = UnitConverter.formatTemp(
      weather.highTempC.toDouble(),
      metricUnits: metricUnits,
    );
    final highLowDisplay = '$lowDisplay / $highDisplay';
    final windDisplay = UnitConverter.formatWind(
      weather.windSpeedKmh,
      metricUnits: metricUnits,
    );
    final rainDisplay = UnitConverter.formatRain(
      weather.todayRainMm,
      metricUnits: metricUnits,
    );
    final deltaTDisplay =
        '${deltaTStull.toStringAsFixed(1).replaceAll('.', ',')} °C';

    final timeOnly = AppDateFormatters.formatClock(sourceAsOf);
    final dateShort = _formatDayMonthClock(sourceAsOf);
    final lastUpdatedLabel = isOffline
        ? 'Offline · $dateShort'
        : (origin == DataOrigin.staleCache
            ? 'Cache · $dateShort'
            : (origin == DataOrigin.cache
                ? 'Cache · $timeOnly'
                : 'Atual. $timeOnly'));

    final rawSource = InputSanitizer.sanitizePlainText(
      weather.forecastSource,
      maxLength: 32,
    );
    final sourceLabel = isOffline
        ? 'Cache offline'
        : (origin == DataOrigin.staleCache
            ? 'Cache desatualizado'
            : (rawSource.isNotEmpty ? rawSource : 'Open-Meteo'));

    final conditionIcon = _normalizeIconKey(
      weather.conditionIcon,
      weatherCode: weather.weatherCode,
      isDay: weather.isDay,
    );
    final parsedWindow = SolarWindow.tryParse(
      sunrise: weather.sunriseTime,
      sunset: weather.sunsetTime,
    );
    final resolvedClock = SolarClockState.resolve(
      now: now.toLocal(),
      window: parsedWindow ?? SolarWindow.fallback,
    );
    final resolvedSolarPhase = _sanitizeSolarPhase(
      solarPhase ?? resolvedClock.phase.name,
      isDay: weather.isDay,
    );

    final safeCondition = InputSanitizer.sanitizePlainText(
      weather.conditionText,
      maxLength: 42,
    );

    final nowLocalHour = now.toLocal().hour;
    final upcomingHourly = weather.hourlySlots
        .where((s) => s.dayOffset > 0 || s.hour24 >= nowLocalHour)
        .take(5)
        .toList(growable: false);
    final effectiveHourly =
        upcomingHourly.isNotEmpty ? upcomingHourly : weather.hourlySlots.take(5).toList(growable: false);

    final hourlyEntries = effectiveHourly.indexed.map((pair) {
      final (idx, slot) = pair;
      final hourLabel = idx == 0
          ? 'Agora'
          : '${slot.hour24.toString().padLeft(2, '0')}h';
      final iconKey = _normalizeIconKey(
        slot.isNight ? 'cloudMoon' : 'cloudSun',
        weatherCode: slot.weatherCode,
        isDay: !slot.isNight,
      );
      return WidgetHourlyEntry(
        hourLabel: hourLabel,
        tempDisplay: UnitConverter.formatTemp(
          slot.tempC,
          metricUnits: metricUnits,
        ).replaceAll('C', '').replaceAll('F', ''),
        rainPct: slot.rainProbPct?.clamp(0, 100),
        icon: iconKey,
      );
    }).toList(growable: false);

    final weeklyEntries = weather.daily.take(5).map((d) {
      final lo = UnitConverter.formatTemp(
        d.minTempC.toDouble(),
        metricUnits: metricUnits,
      ).replaceAll('C', '').replaceAll('F', '');
      final hi = UnitConverter.formatTemp(
        d.maxTempC.toDouble(),
        metricUnits: metricUnits,
      ).replaceAll('C', '').replaceAll('F', '');
      return WidgetWeeklyEntry(
        dayLabel: InputSanitizer.sanitizePlainText(d.dayLabel, maxLength: 8),
        minMaxDisplay: '$lo/$hi',
        rainPct: d.rainProbPct?.clamp(0, 100),
        icon: (d.rainProbPct ?? 0) >= 60 ? 'rain' : _sanitizeIconName(d.iconName),
      );
    }).toList(growable: false);

    return WidgetSnapshotV1(
      status: status,
      accountScopeHash: hashAccountScope(accountId),
      locationId: InputSanitizer.sanitizeSafeId(locationId, maxLength: 64),
      locationLabel: locationLabel,
      conditionText: safeCondition.isNotEmpty ? safeCondition : 'Condição atual',
      conditionIcon: conditionIcon,
      tempDisplay: tempDisplay,
      highLowDisplay: highLowDisplay,
      humidityDisplay: '${weather.humidityPct.clamp(0, 100)}%',
      windDisplay: windDisplay,
      rainDisplay: rainDisplay,
      deltaTDisplay: deltaTDisplay,
      managementSummary: guidance.summary,
      managementTone: guidance.tone,
      activeAlertsCount: activeAlerts.length,
      topAlertTitle: topAlert == null
          ? ''
          : InputSanitizer.sanitizePlainText(topAlert.event, maxLength: 64),
      sourceLabel: sourceLabel,
      generatedAtUtc: now,
      sourceAsOfUtc: sourceAsOf,
      lastUpdatedLabel: lastUpdatedLabel,
      isOffline: isOffline,
      deepLinkUri: WidgetDeepLink.todayUri(locationId: locationId).toString(),
      alertDeepLinkUri: WidgetDeepLink.alertsUri.toString(),
      irrigationWindow: InputSanitizer.sanitizePlainText(
        irrigationWindow,
        maxLength: 38,
      ),
      sprayingWindow: InputSanitizer.sanitizePlainText(
        sprayingWindow,
        maxLength: 38,
      ),
      hourlyItems: hourlyEntries,
      weeklyItems: weeklyEntries,
      solarPhase: resolvedSolarPhase,
    );
  }

  /// Preserves the last valid weather reading and real timestamp when offline or
  /// refresh fails — never erases data into a blank screen or generic error.
  WidgetSnapshotV1 markStale({
    required bool isOffline,
    DateTime? nowUtc,
  }) {
    if (!hasWeatherReading) return this;
    final refTime = sourceAsOfUtc ?? generatedAtUtc ?? (nowUtc ?? DateTime.now()).toUtc();
    final dateShort = _formatDayMonthClock(refTime);
    return WidgetSnapshotV1(
      schemaVersion: schemaVersion,
      status: WidgetSnapshotStatus.stale,
      accountScopeHash: accountScopeHash,
      locationId: locationId,
      locationLabel: locationLabel,
      conditionText: conditionText,
      conditionIcon: conditionIcon,
      tempDisplay: tempDisplay,
      highLowDisplay: highLowDisplay,
      humidityDisplay: humidityDisplay,
      windDisplay: windDisplay,
      rainDisplay: rainDisplay,
      deltaTDisplay: deltaTDisplay,
      managementSummary: managementSummary,
      managementTone: managementTone,
      activeAlertsCount: activeAlertsCount,
      topAlertTitle: topAlertTitle,
      sourceLabel: isOffline ? 'Cache offline' : 'Cache desatualizado',
      generatedAtUtc: (nowUtc ?? DateTime.now()).toUtc(),
      sourceAsOfUtc: sourceAsOfUtc,
      lastUpdatedLabel:
          isOffline ? 'Offline · $dateShort' : 'Cache · $dateShort',
      isOffline: isOffline,
      deepLinkUri: deepLinkUri,
      alertDeepLinkUri: alertDeepLinkUri,
      irrigationWindow: irrigationWindow,
      sprayingWindow: sprayingWindow,
      hourlyItems: hourlyItems,
      weeklyItems: weeklyItems,
      solarPhase: solarPhase,
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'status': status.wireValue,
        'accountScopeHash': accountScopeHash,
        'locationId': locationId,
        'locationLabel': locationLabel,
        'conditionText': conditionText,
        'conditionIcon': conditionIcon,
        'solarPhase': solarPhase,
        'tempDisplay': tempDisplay,
        'highLowDisplay': highLowDisplay,
        'humidityDisplay': humidityDisplay,
        'windDisplay': windDisplay,
        'rainDisplay': rainDisplay,
        'deltaTDisplay': deltaTDisplay,
        'managementSummary': managementSummary,
        'managementTone': managementTone.wireValue,
        'activeAlertsCount': activeAlertsCount,
        'topAlertTitle': topAlertTitle,
        'sourceLabel': sourceLabel,
        'generatedAtUtc': generatedAtUtc?.toIso8601String(),
        'sourceAsOfUtc': sourceAsOfUtc?.toIso8601String(),
        'lastUpdatedLabel': lastUpdatedLabel,
        'isOffline': isOffline,
        'deepLinkUri': deepLinkUri,
        'alertDeepLinkUri': alertDeepLinkUri,
        'irrigationWindow': irrigationWindow,
        'sprayingWindow': sprayingWindow,
        'hourlyItems': hourlyItems.map((e) => e.toJson()).toList(growable: false),
        'weeklyItems': weeklyItems.map((e) => e.toJson()).toList(growable: false),
      };

  String toJsonString() => jsonEncode(toJson());

  static WidgetSnapshotV1? tryFromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return tryFromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  static WidgetSnapshotV1? tryFromJson(Map<String, dynamic> json) {
    final version = InputSanitizer.parseInt(json['schemaVersion']);
    if (version != currentSchemaVersion) return null;

    final rawDeepLink = (json['deepLinkUri'] ?? '').toString();
    final safeDeepLink =
        WidgetDeepLink.resolveRoute(Uri.tryParse(rawDeepLink)) != null
            ? rawDeepLink
            : WidgetDeepLink.todayUri().toString();

    final rawAlertLink = (json['alertDeepLinkUri'] ?? '').toString();
    final safeAlertLink =
        WidgetDeepLink.resolveRoute(Uri.tryParse(rawAlertLink)) != null
            ? rawAlertLink
            : WidgetDeepLink.alertsUri.toString();

    DateTime? parseIso(Object? value) {
      if (value is! String || value.trim().isEmpty) return null;
      return DateTime.tryParse(value)?.toUtc();
    }

    final rawHourly = json['hourlyItems'];
    final hourlyItems = rawHourly is List
        ? rawHourly
            .map(WidgetHourlyEntry.tryFromJson)
            .whereType<WidgetHourlyEntry>()
            .take(6)
            .toList(growable: false)
        : const <WidgetHourlyEntry>[];
    final rawWeekly = json['weeklyItems'];
    final weeklyItems = rawWeekly is List
        ? rawWeekly
            .map(WidgetWeeklyEntry.tryFromJson)
            .whereType<WidgetWeeklyEntry>()
            .take(7)
            .toList(growable: false)
        : const <WidgetWeeklyEntry>[];

    return WidgetSnapshotV1(
      schemaVersion: currentSchemaVersion,
      status: WidgetSnapshotStatus.fromWire(json['status']),
      accountScopeHash:
          InputSanitizer.sanitizeSafeId((json['accountScopeHash'] ?? '').toString(), maxLength: 32),
      locationId:
          InputSanitizer.sanitizeSafeId((json['locationId'] ?? '').toString(), maxLength: 64),
      locationLabel: InputSanitizer.sanitizePlainText(
        json['locationLabel'] ?? 'Manejo Certo',
        maxLength: 56,
      ),
      conditionText: InputSanitizer.sanitizePlainText(
        json['conditionText'] ?? '',
        maxLength: 48,
      ),
      conditionIcon: _sanitizeIconName((json['conditionIcon'] ?? '').toString()),
      solarPhase: _sanitizeSolarPhase(
        (json['solarPhase'] ?? '').toString(),
        isDay: (json['conditionIcon'] ?? '') != 'moon' &&
            (json['conditionIcon'] ?? '') != 'cloudMoon',
      ),
      tempDisplay: InputSanitizer.sanitizePlainText(
        json['tempDisplay'] ?? '--',
        maxLength: 16,
      ),
      highLowDisplay: InputSanitizer.sanitizePlainText(
        json['highLowDisplay'] ?? '',
        maxLength: 24,
      ),
      humidityDisplay: InputSanitizer.sanitizePlainText(
        json['humidityDisplay'] ?? '--',
        maxLength: 12,
      ),
      windDisplay: InputSanitizer.sanitizePlainText(
        json['windDisplay'] ?? '--',
        maxLength: 20,
      ),
      rainDisplay: InputSanitizer.sanitizePlainText(
        json['rainDisplay'] ?? '--',
        maxLength: 20,
      ),
      deltaTDisplay: InputSanitizer.sanitizePlainText(
        json['deltaTDisplay'] ?? '--',
        maxLength: 20,
      ),
      managementSummary: InputSanitizer.sanitizePlainText(
        json['managementSummary'] ?? '',
        maxLength: 110,
      ),
      managementTone: WidgetManagementTone.fromWire(json['managementTone']),
      activeAlertsCount:
          (InputSanitizer.parseInt(json['activeAlertsCount']) ?? 0).clamp(0, 99),
      topAlertTitle: InputSanitizer.sanitizePlainText(
        json['topAlertTitle'] ?? '',
        maxLength: 64,
      ),
      sourceLabel: InputSanitizer.sanitizePlainText(
        json['sourceLabel'] ?? '',
        maxLength: 36,
      ),
      generatedAtUtc: parseIso(json['generatedAtUtc']),
      sourceAsOfUtc: parseIso(json['sourceAsOfUtc']),
      lastUpdatedLabel: InputSanitizer.sanitizePlainText(
        json['lastUpdatedLabel'] ?? '',
        maxLength: 40,
      ),
      isOffline: json['isOffline'] == true,
      deepLinkUri: safeDeepLink,
      alertDeepLinkUri: safeAlertLink,
      irrigationWindow: InputSanitizer.sanitizePlainText(
        json['irrigationWindow'] ?? '',
        maxLength: 38,
      ),
      sprayingWindow: InputSanitizer.sanitizePlainText(
        json['sprayingWindow'] ?? '',
        maxLength: 38,
      ),
      hourlyItems: hourlyItems,
      weeklyItems: weeklyItems,
    );
  }

  /// Non-reversible deterministic FNV-1a 64-bit tag to isolate account scopes
  /// without writing raw UIDs or emails into widget shared preferences.
  static String hashAccountScope(String accountId) {
    final trimmed = accountId.trim();
    if (trimmed.isEmpty) return '';
    var hash = BigInt.parse('cbf29ce484222325', radix: 16);
    final prime = BigInt.parse('100000001b3', radix: 16);
    final mask = (BigInt.one << 64) - BigInt.one;
    for (final byte in utf8.encode(trimmed)) {
      hash = ((hash ^ BigInt.from(byte)) * prime) & mask;
    }
    return hash.toRadixString(16).padLeft(16, '0');
  }

  static OfficialCivilDefenseAlert? _pickHighestSeverityAlert(
    List<OfficialCivilDefenseAlert> alerts,
  ) {
    if (alerts.isEmpty) return null;
    final sorted = List<OfficialCivilDefenseAlert>.of(alerts)
      ..sort((a, b) {
        if (a.isFuture != b.isFuture) return a.isFuture ? 1 : -1;
        return b.level.compareTo(a.level);
      });
    return sorted.first;
  }

  static ({String summary, WidgetManagementTone tone}) _buildManagementGuidance({
    required IntegratedWeatherSnapshot weather,
    required double deltaTStullC,
    required int activeAlertsCount,
    required OfficialCivilDefenseAlert? topAlert,
    required bool metricUnits,
  }) {
    if (weather.lightningRisk.activeNow ||
        (topAlert != null && topAlert.level >= 3)) {
      return (
        summary: 'Evite atividades a céu aberto · risco severo ativo.',
        tone: WidgetManagementTone.alert,
      );
    }

    if (weather.todayRainMm >= 2.0 || weather.lightningRisk.currentRainMmH >= 0.5) {
      return (
        summary: 'Chuva ativa/prevista hoje · evite pulverização foliar.',
        tone: WidgetManagementTone.caution,
      );
    }

    if (weather.windSpeedKmh > 15.0) {
      final windText = UnitConverter.formatWind(
        weather.windSpeedKmh,
        metricUnits: metricUnits,
      );
      return (
        summary: 'Vento forte ($windText) · risco de deriva na aplicação.',
        tone: WidgetManagementTone.caution,
      );
    }

    if (deltaTStullC > 10.0) {
      return (
        summary: 'Ar muito seco (ΔT ${deltaTStullC.toStringAsFixed(1).replaceAll('.', ',')} °C) · evite pulverizar agora.',
        tone: WidgetManagementTone.alert,
      );
    }

    if (deltaTStullC > 8.0) {
      return (
        summary: 'Atenção à evaporação (ΔT ${deltaTStullC.toStringAsFixed(1).replaceAll('.', ',')} °C) · ajuste gota.',
        tone: WidgetManagementTone.caution,
      );
    }

    if (deltaTStullC < 2.0) {
      return (
        summary: 'Umidade alta (ΔT ${deltaTStullC.toStringAsFixed(1).replaceAll('.', ',')} °C) · risco de escorrimento.',
        tone: WidgetManagementTone.caution,
      );
    }

    if (activeAlertsCount > 0) {
      return (
        summary: 'Janela favorável, mas há aviso oficial na região.',
        tone: WidgetManagementTone.caution,
      );
    }

    return (
      summary: 'Boa janela de pulverização (ΔT ${deltaTStullC.toStringAsFixed(1).replaceAll('.', ',')} °C).',
      tone: WidgetManagementTone.good,
    );
  }

  static String _formatDayMonthClock(DateTime utc) {
    final local = utc.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$dd/$mm $hh:$min';
  }

  static String _normalizeIconKey(
    String rawIcon, {
    required int weatherCode,
    required bool isDay,
  }) {
    if (weatherCode >= 95) return 'storm';
    if ((weatherCode >= 51 && weatherCode <= 67) ||
        (weatherCode >= 80 && weatherCode <= 82)) {
      return 'rain';
    }
    if (weatherCode == 45 || weatherCode == 48) {
      return 'fog';
    }
    if (weatherCode == 3) {
      return 'cloud';
    }
    if (weatherCode == 1 || weatherCode == 2) {
      return isDay ? 'cloudSun' : 'cloudMoon';
    }
    if (weatherCode == 0) {
      return isDay ? 'sun' : 'moon';
    }
    return _sanitizeIconName(rawIcon);
  }

  static String _sanitizeIconName(String raw) => _sanitizeSharedIconName(raw);
}
