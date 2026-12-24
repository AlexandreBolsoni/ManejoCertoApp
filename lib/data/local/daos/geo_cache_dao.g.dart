// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'geo_cache_dao.dart';

// ignore_for_file: type=lint
mixin _$GeoCacheDaoMixin on DatabaseAccessor<AppDatabase> {
  $CachedPostalEntriesTableTable get cachedPostalEntriesTable =>
      attachedDatabase.cachedPostalEntriesTable;
  $IbgeTerritoriesTableTable get ibgeTerritoriesTable =>
      attachedDatabase.ibgeTerritoriesTable;
  GeoCacheDaoManager get managers => GeoCacheDaoManager(this);
}

class GeoCacheDaoManager {
  final _$GeoCacheDaoMixin _db;
  GeoCacheDaoManager(this._db);
  $$CachedPostalEntriesTableTableTableManager get cachedPostalEntriesTable =>
      $$CachedPostalEntriesTableTableTableManager(
        _db.attachedDatabase,
        _db.cachedPostalEntriesTable,
      );
  $$IbgeTerritoriesTableTableTableManager get ibgeTerritoriesTable =>
      $$IbgeTerritoriesTableTableTableManager(
        _db.attachedDatabase,
        _db.ibgeTerritoriesTable,
      );
}
