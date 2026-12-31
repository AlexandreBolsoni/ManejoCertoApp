import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/app_tables.dart';

part 'geo_cache_dao.g.dart';

@DriftAccessor(tables: [CachedPostalEntriesTable, IbgeTerritoriesTable])
class GeoCacheDao extends DatabaseAccessor<AppDatabase>
    with _$GeoCacheDaoMixin {
  GeoCacheDao(super.attachedDatabase);

  Future<CachedPostalEntriesTableData?> getPostalEntry(String cacheKey) {
    return (select(cachedPostalEntriesTable)
          ..where((t) => t.cacheKey.equals(cacheKey)))
        .getSingleOrNull();
  }

  Future<void> putPostalEntry({
    required String cacheKey,
    required String payloadJson,
    required DateTime cachedAtUtc,
  }) {
    return into(cachedPostalEntriesTable).insertOnConflictUpdate(
      CachedPostalEntriesTableCompanion.insert(
        cacheKey: cacheKey,
        payloadJson: payloadJson,
        cachedAtUtc: cachedAtUtc,
      ),
    );
  }

  /// Os CEPs e pontos consultados revelam onde fica a propriedade.
  Future<int> clearPostalEntries() => delete(cachedPostalEntriesTable).go();

  Future<IbgeTerritoriesTableData?> getIbgeTerritory(String stateUf) {
    return (select(ibgeTerritoriesTable)
          ..where((t) => t.stateUf.equals(stateUf)))
        .getSingleOrNull();
  }

  Future<void> putIbgeTerritory({
    required String stateUf,
    required String payloadJson,
    required DateTime cachedAtUtc,
  }) {
    return into(ibgeTerritoriesTable).insertOnConflictUpdate(
      IbgeTerritoriesTableCompanion.insert(
        stateUf: stateUf,
        payloadJson: payloadJson,
        cachedAtUtc: cachedAtUtc,
      ),
    );
  }
}
