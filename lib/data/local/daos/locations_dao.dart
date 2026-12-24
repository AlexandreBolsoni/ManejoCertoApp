import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/app_tables.dart';

part 'locations_dao.g.dart';

@DriftAccessor(tables: [LocationsTable])
class LocationsDao extends DatabaseAccessor<AppDatabase>
    with _$LocationsDaoMixin {
  LocationsDao(super.attachedDatabase);

  Stream<List<LocationsTableData>> watchForAccount(String accountId) {
    return (select(locationsTable)
          ..where(
            (t) => t.accountId.equals(accountId) & t.isDeleted.equals(false),
          )
          ..orderBy([
            (t) => OrderingTerm.desc(t.isActive),
            (t) => OrderingTerm.desc(t.updatedAtUtc),
          ]))
        .watch();
  }

  Future<List<LocationsTableData>> getForAccount(String accountId) {
    return (select(locationsTable)
          ..where(
            (t) => t.accountId.equals(accountId) & t.isDeleted.equals(false),
          )
          ..orderBy([
            (t) => OrderingTerm.desc(t.isActive),
            (t) => OrderingTerm.desc(t.updatedAtUtc),
          ]))
        .get();
  }

  Future<LocationsTableData?> getById(String id) {
    return (select(locationsTable)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> upsertLocation(LocationsTableCompanion entry) {
    return into(locationsTable).insertOnConflictUpdate(entry);
  }

  Future<void> clearActiveForAccount(String accountId, {String? exceptId}) {
    final query = update(locationsTable)
      ..where(
        (t) => exceptId == null
            ? t.accountId.equals(accountId)
            : t.accountId.equals(accountId) & t.id.isNotValue(exceptId),
      );
    return query.write(const LocationsTableCompanion(isActive: Value(false)));
  }

  Future<int> markDeleted(String id, DateTime updatedAtUtc) {
    return (update(locationsTable)..where((t) => t.id.equals(id))).write(
      LocationsTableCompanion(
        isDeleted: const Value(true),
        isActive: const Value(false),
        updatedAtUtc: Value(updatedAtUtc),
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<int> deleteAccountLocations(String accountId) {
    return (delete(locationsTable)..where((t) => t.accountId.equals(accountId)))
        .go();
  }
}
