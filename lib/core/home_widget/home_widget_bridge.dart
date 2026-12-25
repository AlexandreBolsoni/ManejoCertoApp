import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/app_logger.dart';
import 'home_widget_adapter_stub.dart'
    if (dart.library.io) 'home_widget_adapter_io.dart';
import 'widget_deep_link.dart';
import 'widget_snapshot.dart';

/// Estilo visual dos widgets na tela inicial Android (OS-2026-03).
enum WidgetVisualStyle {
  traditional(
    'traditional',
    'Tradicional',
    'Gradiente climático limpo de alto contraste (estilo Apple Weather), sem desenhos distraindo a leitura.',
  ),
  atmospheric(
    'atmospheric',
    'Atmosférico',
    'Cenas climáticas sutis geradas pelo motor do aplicativo conforme a fase solar e o tempo atual.',
  ),
  neutral(
    'neutral',
    'Neutro',
    'Cartão grafite minimalista com contraste máximo para combinar discretamente com qualquer papel de parede.',
  );

  const WidgetVisualStyle(this.storageKey, this.label, this.description);

  final String storageKey;
  final String label;
  final String description;

  static WidgetVisualStyle fromStorage(String? raw) {
    return WidgetVisualStyle.values.firstWhere(
      (item) => item.storageKey == raw,
      orElse: () => WidgetVisualStyle.traditional,
    );
  }
}

/// Platform abstraction over `home_widget` so the bridge stays fully unit-testable.
abstract class HomeWidgetPlatformAdapter {
  Future<bool?> saveWidgetData<T>(String key, T? value);
  Future<T?> getWidgetData<T>(String key);
  Future<bool?> updateWidget({required String qualifiedAndroidName});
  Future<bool?> registerInteractivityCallback(
    FutureOr<void> Function(Uri? uri) callback,
  );
  Future<Uri?> initiallyLaunchedFromHomeWidget();
  Stream<Uri?> get widgetClicked;
}

/// Manages persistence, refresh, logout cleanup, and deep links for resizable
/// native Android Home Screen Widgets (`2x2`, `4x2`, `5x2`, `4x3` presets).
class HomeWidgetBridge {
  HomeWidgetBridge({
    HomeWidgetPlatformAdapter? adapter,
    this._isAndroidOverride,
  }) : _adapter = adapter ?? createPlatformHomeWidgetAdapter();

  static const String snapshotStorageKey = 'mc_widget_snapshot_v1';
  static const String marketSnapshotStorageKey = 'mc_widget_market_v1';
  static const String widgetStyleStorageKey = 'mc_widget_style_v1';
  static const String qualifiedCompactAndroidProvider =
      'br.app.manejocerto.manejo_certo.ManejoCertoCompactWidgetProvider';
  static const String qualifiedExpandedAndroidProvider =
      'br.app.manejocerto.manejo_certo.ManejoCertoExpandedWidgetProvider';
  static const String qualifiedWideAndroidProvider =
      'br.app.manejocerto.manejo_certo.ManejoCertoWideWidgetProvider';
  static const String qualifiedLargeAndroidProvider =
      'br.app.manejocerto.manejo_certo.ManejoCertoLargeWidgetProvider';
  static const String qualifiedCarouselAndroidProvider =
      'br.app.manejocerto.manejo_certo.ManejoCertoCarouselWidgetProvider';
  static const String qualifiedHourlyAndroidProvider =
      'br.app.manejocerto.manejo_certo.ManejoCertoHourlyWidgetProvider';
  static const String qualifiedMarketAndroidProvider =
      'br.app.manejocerto.manejo_certo.ManejoCertoMarketWidgetProvider';

  static const List<String> allAndroidProviders = [
    qualifiedCompactAndroidProvider,
    qualifiedExpandedAndroidProvider,
    qualifiedWideAndroidProvider,
    qualifiedLargeAndroidProvider,
    qualifiedCarouselAndroidProvider,
    qualifiedHourlyAndroidProvider,
    qualifiedMarketAndroidProvider,
  ];

  final HomeWidgetPlatformAdapter _adapter;
  final bool? _isAndroidOverride;

  bool get _isSupportedPlatform {
    final override = _isAndroidOverride;
    if (override != null) return override;
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android;
  }

  Future<void> saveSnapshot(WidgetSnapshotV1 snapshot) async {
    if (!_isSupportedPlatform) return;
    try {
      await _adapter.saveWidgetData<String>(
        snapshotStorageKey,
        snapshot.toJsonString(),
      );
      await updateWidgets();
    } on MissingPluginException {
      // Ignore on unsupported hosts/tests.
    } on PlatformException catch (error) {
      AppLogger.warn(
        'HomeWidget',
        'Falha ao salvar snapshot do widget (${error.code}).',
        error: error,
      );
    }
  }

  Future<void> saveMarketSnapshot(WidgetMarketSnapshotV1 snapshot) async {
    if (!_isSupportedPlatform) return;
    try {
      await _adapter.saveWidgetData<String>(
        marketSnapshotStorageKey,
        snapshot.toJsonString(),
      );
      await _adapter.updateWidget(
        qualifiedAndroidName: qualifiedMarketAndroidProvider,
      );
      await _adapter.updateWidget(
        qualifiedAndroidName: qualifiedCarouselAndroidProvider,
      );
    } on MissingPluginException {
      // Ignore on unsupported hosts/tests.
    } on PlatformException catch (error) {
      AppLogger.warn(
        'HomeWidget',
        'Falha ao salvar snapshot de mercado do widget (${error.code}).',
        error: error,
      );
    }
  }

  Future<void> saveWidgetStyle(WidgetVisualStyle style) async {
    if (!_isSupportedPlatform) return;
    try {
      await _adapter.saveWidgetData<String>(
        widgetStyleStorageKey,
        style.storageKey,
      );
      await updateWidgets();
    } on MissingPluginException {
      // Ignore on unsupported hosts/tests.
    } on PlatformException catch (error) {
      AppLogger.warn(
        'HomeWidget',
        'Falha ao salvar estilo visual dos widgets (${error.code}).',
        error: error,
      );
    }
  }

  Future<WidgetSnapshotV1?> readSnapshot() async {
    if (!_isSupportedPlatform) return null;
    try {
      final raw = await _adapter.getWidgetData<String>(snapshotStorageKey);
      return WidgetSnapshotV1.tryFromJsonString(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (error) {
      AppLogger.warn(
        'HomeWidget',
        'Falha ao ler snapshot do widget (${error.code}).',
        error: error,
      );
      return null;
    }
  }

  Future<void> updateWidgets() async {
    if (!_isSupportedPlatform) return;
    try {
      for (final provider in allAndroidProviders) {
        await _adapter.updateWidget(qualifiedAndroidName: provider);
      }
    } on MissingPluginException {
      // Ignore on unsupported hosts/tests.
    } on PlatformException catch (error) {
      AppLogger.warn(
        'HomeWidget',
        'Falha ao solicitar atualização dos widgets (${error.code}).',
        error: error,
      );
    }
  }

  /// Ensures a friendly empty snapshot exists before the first sync completes.
  Future<void> initializeIfEmpty() async {
    if (!_isSupportedPlatform) return;
    final existing = await readSnapshot();
    if (existing == null) {
      await saveSnapshot(WidgetSnapshotV1.empty());
    }
  }

  /// Transitions the currently cached reading to `stale` while keeping its last
  /// valid temperature, summary, and timestamp intact.
  Future<void> markExistingSnapshotStale({required bool isOffline}) async {
    if (!_isSupportedPlatform) return;
    final existing = await readSnapshot();
    if (existing != null && existing.hasWeatherReading) {
      await saveSnapshot(existing.markStale(isOffline: isOffline));
    } else if (existing == null) {
      await saveSnapshot(WidgetSnapshotV1.empty());
    }
  }

  /// Scrubs private property/location data from the home screen on logout or
  /// account deletion.
  Future<void> clearOnLogout() async {
    if (!_isSupportedPlatform) return;
    await saveSnapshot(WidgetSnapshotV1.loggedOut());
  }

  Future<void> registerInteractivityCallback(
    FutureOr<void> Function(Uri? uri) callback,
  ) async {
    if (!_isSupportedPlatform) return;
    try {
      await _adapter.registerInteractivityCallback(callback);
    } on MissingPluginException {
      // Ignore on unsupported hosts/tests.
    } on PlatformException catch (error) {
      AppLogger.warn(
        'HomeWidget',
        'Falha ao registrar callback interativo (${error.code}).',
        error: error,
      );
    }
  }

  Future<String?> resolveInitialLaunchRoute() async {
    if (!_isSupportedPlatform) return null;
    try {
      final uri = await _adapter.initiallyLaunchedFromHomeWidget();
      return WidgetDeepLink.resolveRoute(uri);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (error) {
      AppLogger.warn(
        'HomeWidget',
        'Falha ao ler deep link inicial do widget (${error.code}).',
        error: error,
      );
      return null;
    }
  }

  Stream<String> watchClickRoutes() {
    if (!_isSupportedPlatform) {
      return const Stream<String>.empty();
    }
    return _adapter.widgetClicked
        .map(WidgetDeepLink.resolveRoute)
        .where((route) => route != null)
        .cast<String>();
  }
}

final homeWidgetBridgeProvider = Provider<HomeWidgetBridge>((ref) {
  return HomeWidgetBridge();
});
