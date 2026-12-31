import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:workmanager/workmanager.dart';

import '../../data/datasources/remote/firestore_remote_datasource.dart';
import '../../data/datasources/remote/ibge_remote_datasource.dart';
import '../../data/datasources/remote/market_remote_datasource.dart';
import '../../data/datasources/remote/official_alerts_datasource.dart';
import '../../data/datasources/remote/open_meteo_datasource.dart';
import '../../data/datasources/remote/postal_remote_datasource.dart';
import '../../data/datasources/remote/rainviewer_datasource.dart';
import '../../data/local/app_database.dart';
import '../../data/models/account_models.dart';
import '../../data/models/auth_models.dart';
import '../../data/repositories/alerts_repository.dart';
import '../../data/repositories/locations_repository.dart';
import '../../data/repositories/market_repository.dart';
import '../../data/repositories/postal_geo_repository.dart';
import '../../data/repositories/weather_repository.dart';
import '../../data/sync/outbox_sync_coordinator.dart';
import '../agronomy/crop_decision_engine.dart';
import '../agronomy/crop_knowledge_base.dart';
import '../agronomy/crop_models.dart';
import '../firebase/firebase_runtime.dart';
import '../home_widget/home_widget_bridge.dart';
import '../home_widget/widget_deep_link.dart';
import '../home_widget/widget_snapshot.dart';
import '../network/dio_client.dart';
import '../notifications/push_notification_service.dart';
import '../utils/app_logger.dart';

/// Top-level WorkManager entry point executed in a background isolate.
@pragma('vm:entry-point')
void manejoCertoCallbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('pt_BR');
    final isOnDemand =
        taskName == BackgroundSyncScheduler.oneOffRefreshTaskName;
    final forceRefresh = inputData?['forceRefresh'] == true;
    return BackgroundSyncService.runSyncTask(
      isOnDemand: isOnDemand,
      forceRefresh: forceRefresh,
    );
  });
}

/// Top-level `home_widget` interactivity callback invoked when the user taps
/// the Refresh button directly on the native Home Screen Widget.
@pragma('vm:entry-point')
Future<void> manejoCertoWidgetInteractivityCallback(Uri? uri) async {
  if (!WidgetDeepLink.isRefreshUri(uri)) return;
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  await BackgroundSyncService.runSyncTask(
    isOnDemand: true,
    forceRefresh: true,
  );
}

/// Schedules Android WorkManager periodic sync and registers the interactive
/// widget callback while respecting battery and connectivity constraints.
class BackgroundSyncScheduler {
  const BackgroundSyncScheduler._();

  static const String periodicTaskUniqueName = 'mc_periodic_sync';
  static const String periodicTaskName = 'mc_periodic_weather_sync';
  static const String oneOffRefreshUniqueName = 'mc_widget_refresh';
  static const String oneOffRefreshTaskName = 'mc_on_demand_widget_refresh';

  static Future<void> initializeAndSchedule({
    HomeWidgetBridge? bridge,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    final widgetBridge = bridge ?? HomeWidgetBridge();
    await widgetBridge.initializeIfEmpty();
    await widgetBridge.registerInteractivityCallback(
      manejoCertoWidgetInteractivityCallback,
    );

    try {
      await Workmanager().initialize(manejoCertoCallbackDispatcher);
      await Workmanager().registerPeriodicTask(
        periodicTaskUniqueName,
        periodicTaskName,
        frequency: const Duration(minutes: 30),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
        constraints: Constraints(
          networkType: NetworkType.connected,
          requiresBatteryNotLow: true,
        ),
      );
    } on MissingPluginException {
      // Ignore on unsupported hosts/tests.
    } on PlatformException catch (error) {
      AppLogger.warn(
        'BackgroundSync',
        'Falha ao agendar sincronização periódica (${error.code}).',
        error: error,
      );
    }
  }

  /// Requests a one-off refresh via WorkManager (e.g., after saving a new
  /// location or changing metric units in the app).
  static Future<void> triggerOneOffRefresh({bool forceRefresh = false}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await Workmanager().registerOneOffTask(
        oneOffRefreshUniqueName,
        oneOffRefreshTaskName,
        inputData: {'forceRefresh': forceRefresh},
        existingWorkPolicy: ExistingWorkPolicy.replace,
      );
    } on MissingPluginException {
      // Ignore on unsupported hosts/tests.
    } on PlatformException catch (error) {
      AppLogger.warn(
        'BackgroundSync',
        'Falha ao enfileirar atualização sob demanda (${error.code}).',
        error: error,
      );
    }
  }
}

/// Runs headless offline-first synchronization (outbox drain + weather/alerts
/// cache refresh + native widget snapshot update) without a Riverpod tree.
class BackgroundSyncService {
  const BackgroundSyncService._();

  static const String _activeSessionKey = 'auth_active_user_v1';
  static const String _deviceScope = 'device';
  static const String _accountPrefKey = 'account_preferences_v1';

  static Future<bool> runSyncTask({
    bool isOnDemand = false,
    bool forceRefresh = false,
  }) async {
    final bridge = HomeWidgetBridge();
    final isOnline = await _checkIsOnline();
    final db = AppDatabase();

    try {
      final accountId = await _resolveAccountId(db, bridge);
      if (accountId == null) {
        return true;
      }

      final prefs = await _readAccountPreferences(db, accountId);
      if (!isOnDemand && !prefs.offlineSyncEnabled) {
        // Honors Q8: user disabled automatic background/offline sync.
        return true;
      }

      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 8),
          sendTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      );
      final dioClient = AppDioClient(
        dio: dio,
        isOnline: () => isOnline,
        onLatencyRecorded: (_, {timedOut = false}) {},
      );

      final firebaseRuntime = FirebaseRuntime();
      if (isOnline && prefs.offlineSyncEnabled && accountId != 'guest') {
        await firebaseRuntime.ensureInitialized();
      }
      final remoteSync = FirestoreRemoteGateway(firebaseRuntime);

      final outbox = OutboxSyncCoordinator(
        db: db,
        remote: remoteSync,
        isOnline: () => isOnline,
        isOfflineSyncEnabled: () => prefs.offlineSyncEnabled,
        resolveAccountId: firebaseRuntime.signedInUid,
      );

      if (isOnline && prefs.offlineSyncEnabled && accountId != 'guest') {
        await outbox.drainPending(limit: 15);
      }

      final openMeteo = OpenMeteoDataSource(dioClient);
      final rainViewer = RainViewerDataSource(dioClient);
      final officialAlerts = OfficialAlertsDataSource(dioClient);
      final postalRemote = PostalRemoteDataSource(dioClient);
      final ibgeRemote = IbgeRemoteDataSource(dioClient);

      final postalGeo = PostalGeoRepository(
        db: db,
        postalRemote: postalRemote,
        openMeteo: openMeteo,
        ibgeRemote: ibgeRemote,
        isOnline: () => isOnline,
      );
      final alertsRepo = AlertsRepository(
        db: db,
        alertsRemote: officialAlerts,
        postalGeo: postalGeo,
        outbox: outbox,
        remoteSync: remoteSync,
        isOnline: () => isOnline,
        isDataSaverActive: () => prefs.ruralDataSaver,
      );
      final weatherRepo = WeatherRepository(
        db: db,
        openMeteo: openMeteo,
        rainViewer: rainViewer,
        alertsRepo: alertsRepo,
        postalGeo: postalGeo,
        outbox: outbox,
        isOnline: () => isOnline,
        isDataSaverActive: () => prefs.ruralDataSaver,
      );
      final locationsRepo = LocationsRepository(
        db: db,
        outbox: outbox,
        remoteSync: remoteSync,
        postalGeo: postalGeo,
        deviceId: 'bg-worker',
        isOnline: () => isOnline,
      );

      final locations = await locationsRepo.getLocations(accountId);
      if (locations.isEmpty) {
        final existing = await bridge.readSnapshot();
        if (existing != null && existing.hasWeatherReading) {
          await bridge.markExistingSnapshotStale(isOffline: !isOnline);
        } else if (existing?.status != WidgetSnapshotStatus.loggedOut) {
          await bridge.saveSnapshot(WidgetSnapshotV1.empty());
        }
        return true;
      }

      final active = locations.firstWhere(
        (loc) => loc.isActive,
        orElse: () => locations.first,
      );

      final weatherRes = await weatherRepo.getSnapshotForLocation(
        accountId: accountId,
        locationId: active.id,
        farmName: active.propertyName,
        city: active.city,
        stateUf: active.stateUf,
        latitude: active.latitude,
        longitude: active.longitude,
        ibgeCode: active.ibgeCode,
        forceRefresh: forceRefresh && isOnline,
      );

      if (weatherRes.data != null) {
        final snapshot = weatherRes.data!;
        final widgetSnapshot = WidgetSnapshotV1.fromWeatherSnapshot(
          weather: snapshot,
          accountId: accountId,
          locationId: active.id,
          origin: weatherRes.origin,
          metricUnits: prefs.metricUnits,
          isOffline: !isOnline,
          fetchedAtUtc: weatherRes.fetchedAtUtc,
        );
        await bridge.saveSnapshot(widgetSnapshot);

        // Dispara notificacoes locais reais em background (alertas INMET/Defesa Civil,
        // chuva/tempestade, manejo e resumo diario) com deduplicacao persistida no Drift
        // para chegar com o app fechado e NUNCA repetir ao reabrir o app.
        if (prefs.notificationsEnabled) {
          CropAdvisoryDigest? advisory;
          try {
            final cropBase = await CropKnowledgeBase.loadFromAssets();
            final crops = active.individualCrops;
            final primaryCrop = crops.length == 1 ? crops.first : '';
            advisory = CropDecisionEngine.buildCropAdvisoryDigest(
              telemetry: snapshot,
              knowledgeBase: cropBase,
              cropNameOrId: primaryCrop,
            );
          } catch (_) {
            advisory = null;
          }
          final pushService = PushNotificationService(
            firebaseRuntime,
            preferencesDao: db.preferencesDao,
          );
          await pushService.evaluateAndNotifyLocalConditions(
            snapshot: snapshot,
            prefs: prefs,
            advisory: advisory,
          );
          await pushService.dispose();
        }
      } else {
        await bridge.markExistingSnapshotStale(isOffline: !isOnline);
      }

      // Warm market quotes cache opportunistically during periodic online sync
      // when Data Saver is off so the app opens instantaneously offline.
      if (!isOnDemand && isOnline && !prefs.ruralDataSaver) {
        final marketRepo = MarketRepository(
          db: db,
          remote: MarketRemoteDataSource(dioClient),
          isOnline: () => isOnline,
          isDataSaverActive: () => prefs.ruralDataSaver,
        );
        await marketRepo.getOverview();
      }

      return true;
    } catch (error) {
      AppLogger.warn(
        'BackgroundSync',
        'Erro durante sincronização em background.',
        error: error,
      );
      await bridge.markExistingSnapshotStale(isOffline: !isOnline);
      return true;
    } finally {
      await db.close();
    }
  }

  static Future<bool> _checkIsOnline() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.any((item) => item != ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  /// Resolves which local account should feed the widget without revealing
  /// data from a previously logged-out session.
  static Future<String?> _resolveAccountId(
    AppDatabase db,
    HomeWidgetBridge bridge,
  ) async {
    final sessionRow =
        await db.preferencesDao.getEntry(_deviceScope, _activeSessionKey);
    if (sessionRow != null) {
      try {
        final decoded = jsonDecode(sessionRow.valueJson);
        if (decoded is Map<String, dynamic>) {
          final user = AuthUserModel.fromJson(decoded);
          if (user.uid.isNotEmpty) return user.uid;
        }
      } catch (_) {
        // Fall through to guest/empty check.
      }
    }

    final existingWidget = await bridge.readSnapshot();
    if (existingWidget?.status == WidgetSnapshotStatus.loggedOut) {
      // Keep the home screen scrubbed until the user signs in again.
      return null;
    }

    final guestLocations = await db.locationsDao.getForAccount('guest');
    if (guestLocations.isNotEmpty) {
      return 'guest';
    }

    await bridge.saveSnapshot(WidgetSnapshotV1.empty());
    return null;
  }

  static Future<UserPreferencesModel> _readAccountPreferences(
    AppDatabase db,
    String accountId,
  ) async {
    final row = await db.preferencesDao
        .getEntry('account:$accountId', _accountPrefKey);
    if (row == null) return const UserPreferencesModel();
    try {
      final decoded = jsonDecode(row.valueJson);
      if (decoded is Map<String, dynamic>) {
        return UserPreferencesModel.fromJson(decoded);
      }
    } catch (_) {
      return const UserPreferencesModel();
    }
    return const UserPreferencesModel();
  }
}
