import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/firebase/firebase_runtime.dart';
import '../core/network/dio_client.dart';
import '../core/network/network_providers.dart';
import 'datasources/remote/firestore_remote_datasource.dart';
import 'datasources/remote/ibge_remote_datasource.dart';
import 'datasources/remote/market_remote_datasource.dart';
import 'datasources/remote/met_norway_datasource.dart';
import 'datasources/remote/official_alerts_datasource.dart';
import 'datasources/remote/open_meteo_datasource.dart';
import 'datasources/remote/postal_remote_datasource.dart';
import 'datasources/remote/rainviewer_datasource.dart';
import 'local/database_providers.dart';
import 'repositories/account_preferences_repository.dart';
import 'repositories/alerts_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/irrigation_level2_repository.dart';
import 'repositories/locations_repository.dart';
import 'repositories/market_repository.dart';
import 'repositories/postal_geo_repository.dart';
import 'repositories/weather_repository.dart';
import 'sync/outbox_sync_coordinator.dart';

/// Estado reativo global da flag `offlineSyncEnabled` (Q8).
class OfflineSyncEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void setEnabled(bool enabled) {
    state = enabled;
  }
}

final offlineSyncEnabledProvider =
    NotifierProvider<OfflineSyncEnabledNotifier, bool>(
  OfflineSyncEnabledNotifier.new,
);

/// Identificador estavel do dispositivo usado apenas para desempate LWW (Q6).
final deviceIdProvider = Provider<String>((ref) => 'mobile-device');

final openMeteoDataSourceProvider = Provider<OpenMeteoDataSource>((ref) {
  return OpenMeteoDataSource(ref.watch(appDioClientProvider));
});

final metNorwayDataSourceProvider = Provider<MetNorwayDataSource>((ref) {
  return MetNorwayDataSource(ref.watch(appDioClientProvider));
});

final rainViewerDataSourceProvider = Provider<RainViewerDataSource>((ref) {
  return RainViewerDataSource(ref.watch(appDioClientProvider));
});

final officialAlertsDataSourceProvider =
    Provider<OfficialAlertsDataSource>((ref) {
  return OfficialAlertsDataSource(ref.watch(appDioClientProvider));
});

final marketRemoteDataSourceProvider = Provider<MarketRemoteDataSource>((ref) {
  return MarketRemoteDataSource(ref.watch(appDioClientProvider));
});

final postalRemoteDataSourceProvider = Provider<PostalRemoteDataSource>((ref) {
  return PostalRemoteDataSource(ref.watch(appDioClientProvider));
});

final ibgeRemoteDataSourceProvider = Provider<IbgeRemoteDataSource>((ref) {
  return IbgeRemoteDataSource(ref.watch(appDioClientProvider));
});

final remoteSyncGatewayProvider = Provider<RemoteSyncGateway>((ref) {
  return FirestoreRemoteGateway(ref.watch(firebaseRuntimeProvider));
});

final outboxSyncCoordinatorProvider = Provider<OutboxSyncCoordinator>((ref) {
  return OutboxSyncCoordinator(
    db: ref.watch(appDatabaseProvider),
    remote: ref.watch(remoteSyncGatewayProvider),
    isOnline: () => ref.read(networkQualityProvider).isOnline,
    isOfflineSyncEnabled: () => ref.read(offlineSyncEnabledProvider),
    resolveAccountId: ref.watch(firebaseRuntimeProvider).signedInUid,
  );
});

final postalGeoRepositoryProvider = Provider<PostalGeoRepository>((ref) {
  return PostalGeoRepository(
    db: ref.watch(appDatabaseProvider),
    postalRemote: ref.watch(postalRemoteDataSourceProvider),
    openMeteo: ref.watch(openMeteoDataSourceProvider),
    ibgeRemote: ref.watch(ibgeRemoteDataSourceProvider),
    isOnline: () => ref.read(networkQualityProvider).isOnline,
  );
});

final alertsRepositoryProvider = Provider<AlertsRepository>((ref) {
  return AlertsRepository(
    db: ref.watch(appDatabaseProvider),
    alertsRemote: ref.watch(officialAlertsDataSourceProvider),
    postalGeo: ref.watch(postalGeoRepositoryProvider),
    outbox: ref.watch(outboxSyncCoordinatorProvider),
    remoteSync: ref.watch(remoteSyncGatewayProvider),
    isOnline: () => ref.read(networkQualityProvider).isOnline,
    isDataSaverActive: () => ref.read(networkQualityProvider).isDataSaverActive,
  );
});

final marketRepositoryProvider = Provider<MarketRepository>((ref) {
  return MarketRepository(
    db: ref.watch(appDatabaseProvider),
    remote: ref.watch(marketRemoteDataSourceProvider),
    isOnline: () => ref.read(networkQualityProvider).isOnline,
    isDataSaverActive: () => ref.read(networkQualityProvider).isDataSaverActive,
  );
});

final weatherRepositoryProvider = Provider<WeatherRepository>((ref) {
  return WeatherRepository(
    db: ref.watch(appDatabaseProvider),
    openMeteo: ref.watch(openMeteoDataSourceProvider),
    metNorway: ref.watch(metNorwayDataSourceProvider),
    rainViewer: ref.watch(rainViewerDataSourceProvider),
    alertsRepo: ref.watch(alertsRepositoryProvider),
    postalGeo: ref.watch(postalGeoRepositoryProvider),
    outbox: ref.watch(outboxSyncCoordinatorProvider),
    isOnline: () => ref.read(networkQualityProvider).isOnline,
    isDataSaverActive: () => ref.read(networkQualityProvider).isDataSaverActive,
  );
});

final irrigationLevel2RepositoryProvider =
    Provider<IrrigationLevel2Repository>((ref) {
  return IrrigationLevel2Repository(ref.watch(appDatabaseProvider));
});

final locationsRepositoryProvider = Provider<LocationsRepository>((ref) {
  return LocationsRepository(
    db: ref.watch(appDatabaseProvider),
    outbox: ref.watch(outboxSyncCoordinatorProvider),
    remoteSync: ref.watch(remoteSyncGatewayProvider),
    postalGeo: ref.watch(postalGeoRepositoryProvider),
    deviceId: ref.watch(deviceIdProvider),
    isOnline: () => ref.read(networkQualityProvider).isOnline,
  );
});

final accountPreferencesRepositoryProvider =
    Provider<AccountPreferencesRepository>((ref) {
  return AccountPreferencesRepository(
    db: ref.watch(appDatabaseProvider),
    outbox: ref.watch(outboxSyncCoordinatorProvider),
    remoteSync: ref.watch(remoteSyncGatewayProvider),
    deviceId: ref.watch(deviceIdProvider),
    isOnline: () => ref.read(networkQualityProvider).isOnline,
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    db: ref.watch(appDatabaseProvider),
    firebaseRuntime: ref.watch(firebaseRuntimeProvider),
    remoteSync: ref.watch(remoteSyncGatewayProvider),
    outbox: ref.watch(outboxSyncCoordinatorProvider),
    isOnline: () => ref.read(networkQualityProvider).isOnline,
  );
});
