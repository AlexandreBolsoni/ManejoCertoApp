import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/app_tables.dart';

part 'weather_dao.g.dart';

@DriftAccessor(tables: [WeatherSnapshotsTable])
class WeatherDao extends DatabaseAccessor<AppDatabase> with _$WeatherDaoMixin {
  WeatherDao(super.attachedDatabase);

  Future<WeatherSnapshotsTableData?> getById(String id) {
    return (select(weatherSnapshotsTable)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Stream<WeatherSnapshotsTableData?> watchById(String id) {
    return (select(weatherSnapshotsTable)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  Future<void> upsertSnapshot(WeatherSnapshotsTableCompanion entry) {
    return into(weatherSnapshotsTable).insertOnConflictUpdate(entry);
  }

  Future<int> deleteAccountSnapshots(String accountId) {
    return (delete(weatherSnapshotsTable)
          ..where((t) => t.accountId.equals(accountId)))
        .go();
  }
}
