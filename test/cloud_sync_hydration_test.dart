import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manejo_certo/core/utils/result.dart';
import 'package:manejo_certo/data/datasources/remote/firestore_remote_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/ibge_remote_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/open_meteo_datasource.dart';
import 'package:manejo_certo/data/datasources/remote/postal_remote_datasource.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/repositories/locations_repository.dart';
import 'package:manejo_certo/data/repositories/postal_geo_repository.dart';
import 'package:manejo_certo/data/sync/outbox_sync_coordinator.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements RemoteSyncGateway {}
class _MockPostalRemote extends Mock implements PostalRemoteDataSource {}
class _MockOpenMeteo extends Mock implements OpenMeteoDataSource {}
class _MockIbgeRemote extends Mock implements IbgeRemoteDataSource {}

void main() {
  test('LocationsRepository hidrata localizacao legada da Web em locations/{uid} quando subcolecao esta vazia',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final remote = _MockRemote();
    final outbox = OutboxSyncCoordinator(
      db: db,
      remote: remote,
      isOnline: () => true,
      isOfflineSyncEnabled: () => true,
    );
    final postal = PostalGeoRepository(
      db: db,
      postalRemote: _MockPostalRemote(),
      openMeteo: _MockOpenMeteo(),
      ibgeRemote: _MockIbgeRemote(),
      isOnline: () => false,
    );
    final repo = LocationsRepository(
      db: db,
      outbox: outbox,
      remoteSync: remote,
      postalGeo: postal,
      deviceId: 'android-test',
      isOnline: () => false, // simula fail-safe inicial antes do connectivity_plus
    );

    when(() => remote.fetchCollection(collectionPath: 'users/uid_web/locations'))
        .thenAnswer((_) async => const Success([]));
    when(() => remote.fetchDocument(
          collectionPath: 'locations',
          documentId: 'uid_web',
        )).thenAnswer(
      (_) async => const Success({
        'propertyName': 'Fazenda Santa Teresa Web',
        'city': 'Santa Teresa',
        'state': 'ES',
        'cep': '29650-000',
        'cropName': 'Café Conilon',
        'areaHa': 45,
        'latitude': -19.9355,
        'longitude': -40.6003,
        'updatedAtIso': '2026-12-22T20:00:00Z',
      }),
    );

    await repo.pullFromRemote('uid_web', forceOnlineAttempt: true);
    final saved = await repo.getLocations('uid_web');

    expect(saved, hasLength(1));
    expect(saved.first.propertyName, 'Fazenda Santa Teresa Web');
    expect(saved.first.city, 'Santa Teresa');
    expect(saved.first.isActive, isTrue);
    expect(saved.first.syncStatus, 'synced');
  });

  test('LocationsRepository hidrata users/{uid}.location quando subcolecao e locations/{uid} estao vazios',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final remote = _MockRemote();
    final outbox = OutboxSyncCoordinator(
      db: db,
      remote: remote,
      isOnline: () => true,
      isOfflineSyncEnabled: () => true,
    );
    final postal = PostalGeoRepository(
      db: db,
      postalRemote: _MockPostalRemote(),
      openMeteo: _MockOpenMeteo(),
      ibgeRemote: _MockIbgeRemote(),
      isOnline: () => false,
    );
    final repo = LocationsRepository(
      db: db,
      outbox: outbox,
      remoteSync: remote,
      postalGeo: postal,
      deviceId: 'android-test',
      isOnline: () => true,
    );

    when(() => remote.fetchCollection(collectionPath: 'users/uid_emb/locations'))
        .thenAnswer((_) async => const Success([]));
    when(() => remote.fetchDocument(
          collectionPath: 'locations',
          documentId: 'uid_emb',
        )).thenAnswer((_) async => const Success(null));
    when(() => remote.fetchDocument(
          collectionPath: 'users',
          documentId: 'uid_emb',
        )).thenAnswer(
      (_) async => const Success({
        'uid': 'uid_emb',
        'name': 'Produtor Web',
        'location': {
          'propertyName': 'Sítio Vale Verde',
          'city': 'Colatina',
          'state': 'ES',
          'cep': '29700-000',
          'crops': ['Café Conilon', 'Pimenta-do-Reino'],
          'areaHa': 18,
          'latitude': -19.5396,
          'longitude': -40.6311,
        },
      }),
    );

    await repo.pullFromRemote('uid_emb');
    final saved = await repo.getLocations('uid_emb');

    expect(saved, hasLength(1));
    expect(saved.first.propertyName, 'Sítio Vale Verde');
    expect(saved.first.cropName, 'Café Conilon');
    expect(saved.first.isActive, isTrue);
  });
}
