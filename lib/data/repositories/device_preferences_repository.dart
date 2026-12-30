import 'dart:convert';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/home_widget/home_widget_bridge.dart';
import '../../core/theme/solar_cycle.dart';
import '../../core/theme/weather_atmosphere.dart';
import '../../core/utils/app_logger.dart';
import '../local/app_database.dart';
import '../local/database_providers.dart';

/// Preferencia de tema persistida no dispositivo (`theme_preference` no web).
enum AppThemePreference {
  system('system', 'Automático'),
  light('light', 'Claro'),
  dark('dark', 'Escuro');

  const AppThemePreference(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static AppThemePreference fromStorage(String? raw) {
    return AppThemePreference.values.firstWhere(
      (item) => item.storageKey == raw,
      orElse: () => AppThemePreference.system,
    );
  }
}

/// Repositorio de preferencias de dispositivo (escopo `device`, persistidas no Drift).
class DevicePreferencesRepository {
  DevicePreferencesRepository(this._db);

  static const String _scope = 'device';
  static const String _themeKey = 'theme_preference';
  static const String _lastResolvedThemeKey = 'last_resolved_theme';
  static const String _solarWindowKey = 'solar_window';
  static const String _ruralDataSaverKey = 'rural_data_saver_manual_v1';
  static const String _animationComfortKey = 'animation_comfort_mode_v1';
  static const String _disableLightningFlashesKey =
      'disable_lightning_flashes_v1';
  static const String _ignoreOsReducedMotionKey =
      'ignore_os_reduced_motion_v1';
  static const String _widgetVisualStyleKey = 'widget_visual_style_v1';

  final AppDatabase _db;

  Future<AppThemePreference> readThemePreference() async {
    try {
      final row = await _db.preferencesDao.getEntry(_scope, _themeKey);
      if (row == null) return AppThemePreference.system;
      final decoded = jsonDecode(row.valueJson);
      return AppThemePreference.fromStorage(decoded is String ? decoded : null);
    } catch (e) {
      AppLogger.warn('DevicePrefs', 'Falha ao ler tema salvo', error: e);
      return AppThemePreference.system;
    }
  }

  Future<void> saveThemePreference(AppThemePreference preference) async {
    await _db.preferencesDao.upsertEntry(
      scope: _scope,
      key: _themeKey,
      valueJson: jsonEncode(preference.storageKey),
    );
  }

  Future<Brightness?> readLastResolvedTheme() async {
    try {
      final row =
          await _db.preferencesDao.getEntry(_scope, _lastResolvedThemeKey);
      if (row == null) return null;
      final decoded = jsonDecode(row.valueJson);
      if (decoded == 'light') return Brightness.light;
      if (decoded == 'dark') return Brightness.dark;
      return null;
    } catch (e) {
      AppLogger.warn('DevicePrefs', 'Falha ao ler ultimo tema resolvido', error: e);
      return null;
    }
  }

  Future<void> saveLastResolvedTheme(Brightness brightness) async {
    await _db.preferencesDao.upsertEntry(
      scope: _scope,
      key: _lastResolvedThemeKey,
      valueJson: jsonEncode(brightness == Brightness.dark ? 'dark' : 'light'),
    );
  }

  Future<SolarWindow> readSolarWindow() async {
    try {
      final row = await _db.preferencesDao.getEntry(_scope, _solarWindowKey);
      if (row == null) return SolarWindow.fallback;
      final map = jsonDecode(row.valueJson);
      if (map is! Map<String, dynamic>) return SolarWindow.fallback;
      return SolarWindow.tryParse(
            sunrise: map['sunriseTime'] as String?,
            sunset: map['sunsetTime'] as String?,
          ) ??
          SolarWindow.fallback;
    } catch (e) {
      AppLogger.warn('DevicePrefs', 'Falha ao ler janela solar', error: e);
      return SolarWindow.fallback;
    }
  }

  Future<void> saveSolarWindow(SolarWindow window) async {
    await _db.preferencesDao.upsertEntry(
      scope: _scope,
      key: _solarWindowKey,
      valueJson: jsonEncode({
        'sunriseTime': window.sunriseTime,
        'sunsetTime': window.sunsetTime,
      }),
    );
  }

  Future<bool> readManualRuralDataSaver() async {
    try {
      final row = await _db.preferencesDao.getEntry(_scope, _ruralDataSaverKey);
      if (row == null) return false;
      final decoded = jsonDecode(row.valueJson);
      return decoded is bool ? decoded : false;
    } catch (e) {
      AppLogger.warn('DevicePrefs', 'Falha ao ler Modo Economia Rural', error: e);
      return false;
    }
  }

  Future<void> saveManualRuralDataSaver(bool enabled) async {
    await _db.preferencesDao.upsertEntry(
      scope: _scope,
      key: _ruralDataSaverKey,
      valueJson: jsonEncode(enabled),
    );
  }

  Future<AnimationComfortMode> readAnimationComfortMode() async {
    try {
      final row =
          await _db.preferencesDao.getEntry(_scope, _animationComfortKey);
      if (row == null) return AnimationComfortMode.full;
      final decoded = jsonDecode(row.valueJson);
      return AnimationComfortMode.fromStorage(decoded is String ? decoded : null);
    } catch (e) {
      AppLogger.warn('DevicePrefs', 'Falha ao ler modo de animacao', error: e);
      return AnimationComfortMode.full;
    }
  }

  Future<void> saveAnimationComfortMode(AnimationComfortMode mode) async {
    await _db.preferencesDao.upsertEntry(
      scope: _scope,
      key: _animationComfortKey,
      valueJson: jsonEncode(mode.storageKey),
    );
  }

  Future<bool> readDisableLightningFlashes() async {
    try {
      final row = await _db.preferencesDao
          .getEntry(_scope, _disableLightningFlashesKey);
      if (row == null) return false;
      final decoded = jsonDecode(row.valueJson);
      return decoded is bool ? decoded : false;
    } catch (e) {
      AppLogger.warn(
        'DevicePrefs',
        'Falha ao ler preferencia WCAG de relampagos',
        error: e,
      );
      return false;
    }
  }

  Future<void> saveDisableLightningFlashes(bool disabled) async {
    await _db.preferencesDao.upsertEntry(
      scope: _scope,
      key: _disableLightningFlashesKey,
      valueJson: jsonEncode(disabled),
    );
  }

  Future<bool> readIgnoreOsReducedMotion() async {
    try {
      final row = await _db.preferencesDao
          .getEntry(_scope, _ignoreOsReducedMotionKey);
      if (row == null) return false;
      final decoded = jsonDecode(row.valueJson);
      return decoded is bool ? decoded : false;
    } catch (_) {
      return false;
    }
  }

  Future<void> saveIgnoreOsReducedMotion(bool ignore) async {
    await _db.preferencesDao.upsertEntry(
      scope: _scope,
      key: _ignoreOsReducedMotionKey,
      valueJson: jsonEncode(ignore),
    );
  }

  Future<WidgetVisualStyle> readWidgetVisualStyle() async {
    try {
      final row =
          await _db.preferencesDao.getEntry(_scope, _widgetVisualStyleKey);
      if (row == null) return WidgetVisualStyle.atmospheric;
      final decoded = jsonDecode(row.valueJson);
      return WidgetVisualStyle.fromStorage(decoded is String ? decoded : null);
    } catch (e) {
      AppLogger.warn(
        'DevicePrefs',
        'Falha ao ler estilo visual dos widgets',
        error: e,
      );
      return WidgetVisualStyle.atmospheric;
    }
  }

  Future<void> saveWidgetVisualStyle(WidgetVisualStyle style) async {
    await _db.preferencesDao.upsertEntry(
      scope: _scope,
      key: _widgetVisualStyleKey,
      valueJson: jsonEncode(style.storageKey),
    );
  }
}

/// Controller reativo das preferencias de conforto/acessibilidade atmosferica (OS-2.8).
class AtmosphereAccessibilityController
    extends Notifier<AtmosphereAccessibilitySettings> {
  @override
  AtmosphereAccessibilitySettings build() {
    Future.microtask(_hydrate);
    return const AtmosphereAccessibilitySettings();
  }

  Future<void> _hydrate() async {
    final repo = ref.read(devicePreferencesRepositoryProvider);
    final mode = await repo.readAnimationComfortMode();
    final disableFlashes = await repo.readDisableLightningFlashes();
    final ignoreOs = await repo.readIgnoreOsReducedMotion();
    if (!ref.mounted) return;
    state = AtmosphereAccessibilitySettings(
      comfortMode: mode,
      disableLightningFlashes: disableFlashes,
      ignoreOsReducedMotion: ignoreOs,
    );
    await _syncWidgets();
  }

  /// Os widgets da tela inicial seguem a mesma escolha de movimento.
  Future<void> _syncWidgets() => ref
      .read(homeWidgetBridgeProvider)
      .saveWidgetMotion(WidgetSkyMotion.of(state));

  Future<void> setComfortMode(AnimationComfortMode mode) async {
    state = state.copyWith(comfortMode: mode);
    await ref
        .read(devicePreferencesRepositoryProvider)
        .saveAnimationComfortMode(mode);
    await _syncWidgets();
  }

  Future<void> setDisableLightningFlashes(bool disabled) async {
    state = state.copyWith(disableLightningFlashes: disabled);
    await ref
        .read(devicePreferencesRepositoryProvider)
        .saveDisableLightningFlashes(disabled);
  }

  Future<void> setIgnoreOsReducedMotion(bool ignore) async {
    state = state.copyWith(ignoreOsReducedMotion: ignore);
    await ref
        .read(devicePreferencesRepositoryProvider)
        .saveIgnoreOsReducedMotion(ignore);
    await _syncWidgets();
  }
}

final atmosphereAccessibilityProvider = NotifierProvider<
    AtmosphereAccessibilityController, AtmosphereAccessibilitySettings>(
  AtmosphereAccessibilityController.new,
);

/// Controller reativo do estilo visual dos widgets Android (OS-2026-03).
class WidgetVisualStyleController extends Notifier<WidgetVisualStyle> {
  @override
  WidgetVisualStyle build() {
    Future.microtask(_hydrate);
    return WidgetVisualStyle.atmospheric;
  }

  Future<void> _hydrate() async {
    final repo = ref.read(devicePreferencesRepositoryProvider);
    final style = await repo.readWidgetVisualStyle();
    if (!ref.mounted) return;
    state = style;
    await ref.read(homeWidgetBridgeProvider).saveWidgetStyle(style);
  }

  Future<void> setStyle(WidgetVisualStyle style) async {
    state = style;
    await ref
        .read(devicePreferencesRepositoryProvider)
        .saveWidgetVisualStyle(style);
    await ref.read(homeWidgetBridgeProvider).saveWidgetStyle(style);
  }
}

final widgetVisualStyleProvider =
    NotifierProvider<WidgetVisualStyleController, WidgetVisualStyle>(
  WidgetVisualStyleController.new,
);

final devicePreferencesRepositoryProvider =
    Provider<DevicePreferencesRepository>((ref) {
  return DevicePreferencesRepository(ref.watch(appDatabaseProvider));
});
