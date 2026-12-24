import 'package:flutter/foundation.dart';

import 'alert_models.dart';

@immutable
class MarketVisibilityPreferences {
  const MarketVisibilityPreferences({
    this.showCurrencies = true,
    this.showWeeklyChart = true,
    this.showNationalQuotes = true,
    this.showExteriorQuotes = true,
    this.showCeasaSection = true,
    this.hiddenQuoteIds = const [],
  });

  factory MarketVisibilityPreferences.fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) {
      return const MarketVisibilityPreferences();
    }
    final hiddenRaw = raw['hiddenQuoteIds'];
    final hidden = hiddenRaw is List
        ? hiddenRaw
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    return MarketVisibilityPreferences(
      showCurrencies: raw['showCurrencies'] != false,
      showWeeklyChart: raw['showWeeklyChart'] != false,
      showNationalQuotes: raw['showNationalQuotes'] != false,
      showExteriorQuotes: raw['showExteriorQuotes'] != false,
      showCeasaSection: raw['showCeasaSection'] != false,
      hiddenQuoteIds: hidden,
    );
  }

  final bool showCurrencies;
  final bool showWeeklyChart;
  final bool showNationalQuotes;
  final bool showExteriorQuotes;
  final bool showCeasaSection;
  final List<String> hiddenQuoteIds;

  Map<String, dynamic> toJson() => {
        'showCurrencies': showCurrencies,
        'showWeeklyChart': showWeeklyChart,
        'showNationalQuotes': showNationalQuotes,
        'showExteriorQuotes': showExteriorQuotes,
        'showCeasaSection': showCeasaSection,
        'hiddenQuoteIds': hiddenQuoteIds,
      };

  MarketVisibilityPreferences copyWith({
    bool? showCurrencies,
    bool? showWeeklyChart,
    bool? showNationalQuotes,
    bool? showExteriorQuotes,
    bool? showCeasaSection,
    List<String>? hiddenQuoteIds,
  }) {
    return MarketVisibilityPreferences(
      showCurrencies: showCurrencies ?? this.showCurrencies,
      showWeeklyChart: showWeeklyChart ?? this.showWeeklyChart,
      showNationalQuotes: showNationalQuotes ?? this.showNationalQuotes,
      showExteriorQuotes: showExteriorQuotes ?? this.showExteriorQuotes,
      showCeasaSection: showCeasaSection ?? this.showCeasaSection,
      hiddenQuoteIds: hiddenQuoteIds ?? this.hiddenQuoteIds,
    );
  }
}

@immutable
class NotificationCategoriesPreferences {
  const NotificationCategoriesPreferences({
    this.officialAlerts = true,
    this.weatherChanges = true,
    this.managementWindows = true,
    this.dailySummary = false,
  });

  factory NotificationCategoriesPreferences.fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) {
      return const NotificationCategoriesPreferences();
    }
    return NotificationCategoriesPreferences(
      officialAlerts: raw['officialAlerts'] != false,
      weatherChanges: raw['weatherChanges'] != false,
      managementWindows: raw['managementWindows'] != false,
      dailySummary: raw['dailySummary'] == true,
    );
  }

  final bool officialAlerts;
  final bool weatherChanges;
  final bool managementWindows;
  final bool dailySummary;

  Map<String, dynamic> toJson() => {
        'officialAlerts': officialAlerts,
        'weatherChanges': weatherChanges,
        'managementWindows': managementWindows,
        'dailySummary': dailySummary,
      };

  NotificationCategoriesPreferences copyWith({
    bool? officialAlerts,
    bool? weatherChanges,
    bool? managementWindows,
    bool? dailySummary,
  }) {
    return NotificationCategoriesPreferences(
      officialAlerts: officialAlerts ?? this.officialAlerts,
      weatherChanges: weatherChanges ?? this.weatherChanges,
      managementWindows: managementWindows ?? this.managementWindows,
      dailySummary: dailySummary ?? this.dailySummary,
    );
  }
}

/// Preferencias completas de conta (todas efetivas no nativo — Q6 e Q8).
/// Espelha `UserPreferencesModel` e `account_data/{uid}_preferences` (<= 25 campos).
@immutable
class UserPreferencesModel {
  const UserPreferencesModel({
    this.notificationsEnabled = true,
    this.metricUnits = true,
    this.offlineSyncEnabled = true,
    this.ruralDataSaver = false,
    this.alertGeoScope = AlertGeoScope.microregion,
    this.simpleLanguageAlerts = true,
    this.confirmImportantActions = false,
    this.compactMarketCards = false,
    this.language = 'Português (Brasil)',
    this.marketVisibility = const MarketVisibilityPreferences(),
    this.notificationCategories = const NotificationCategoriesPreferences(),
    this.updatedAtUtc,
    this.deviceId,
  });

  factory UserPreferencesModel.fromJson(Map<String, dynamic> json) {
    final updRaw = json['updatedAtIso'] ?? json['updatedAt'];
    return UserPreferencesModel(
      notificationsEnabled: json['notificationsEnabled'] != false,
      metricUnits: json['metricUnits'] != false,
      offlineSyncEnabled: json['offlineSyncEnabled'] != false,
      ruralDataSaver: json['ruralDataSaver'] == true,
      alertGeoScope: AlertGeoScope.fromStorage(json['alertGeoScope']),
      simpleLanguageAlerts: json['simpleLanguageAlerts'] != false,
      confirmImportantActions: json['confirmImportantActions'] == true,
      compactMarketCards: json['compactMarketCards'] == true,
      language: (json['language'] as String?)?.trim().isNotEmpty == true
          ? (json['language'] as String).trim()
          : 'Português (Brasil)',
      marketVisibility:
          MarketVisibilityPreferences.fromJson(json['marketVisibility']),
      notificationCategories: NotificationCategoriesPreferences.fromJson(
        json['notificationCategories'],
      ),
      updatedAtUtc:
          updRaw is String ? DateTime.tryParse(updRaw)?.toUtc() : null,
      deviceId: json['deviceId']?.toString(),
    );
  }

  final bool notificationsEnabled;
  final bool metricUnits;
  final bool offlineSyncEnabled;
  final bool ruralDataSaver;
  final AlertGeoScope alertGeoScope;
  final bool simpleLanguageAlerts;
  final bool confirmImportantActions;
  final bool compactMarketCards;
  final String language;
  final MarketVisibilityPreferences marketVisibility;
  final NotificationCategoriesPreferences notificationCategories;
  final DateTime? updatedAtUtc;
  final String? deviceId;

  Map<String, dynamic> toJson({String? uid}) => {
        'uid': ?uid,
        'notificationsEnabled': notificationsEnabled,
        'metricUnits': metricUnits,
        'offlineSyncEnabled': offlineSyncEnabled,
        'ruralDataSaver': ruralDataSaver,
        'alertGeoScope': alertGeoScope.storageKey,
        'simpleLanguageAlerts': simpleLanguageAlerts,
        'confirmImportantActions': confirmImportantActions,
        'compactMarketCards': compactMarketCards,
        'language': language,
        'marketVisibility': marketVisibility.toJson(),
        'notificationCategories': notificationCategories.toJson(),
        if (updatedAtUtc != null)
          'updatedAtIso': updatedAtUtc!.toIso8601String(),
        if (deviceId != null) 'deviceId': deviceId,
      };

  UserPreferencesModel copyWith({
    bool? notificationsEnabled,
    bool? metricUnits,
    bool? offlineSyncEnabled,
    bool? ruralDataSaver,
    AlertGeoScope? alertGeoScope,
    bool? simpleLanguageAlerts,
    bool? confirmImportantActions,
    bool? compactMarketCards,
    String? language,
    MarketVisibilityPreferences? marketVisibility,
    NotificationCategoriesPreferences? notificationCategories,
    DateTime? updatedAtUtc,
    String? deviceId,
  }) {
    return UserPreferencesModel(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      metricUnits: metricUnits ?? this.metricUnits,
      offlineSyncEnabled: offlineSyncEnabled ?? this.offlineSyncEnabled,
      ruralDataSaver: ruralDataSaver ?? this.ruralDataSaver,
      alertGeoScope: alertGeoScope ?? this.alertGeoScope,
      simpleLanguageAlerts: simpleLanguageAlerts ?? this.simpleLanguageAlerts,
      confirmImportantActions:
          confirmImportantActions ?? this.confirmImportantActions,
      compactMarketCards: compactMarketCards ?? this.compactMarketCards,
      language: language ?? this.language,
      marketVisibility: marketVisibility ?? this.marketVisibility,
      notificationCategories:
          notificationCategories ?? this.notificationCategories,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
      deviceId: deviceId ?? this.deviceId,
    );
  }
}
