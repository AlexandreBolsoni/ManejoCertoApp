import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/app_tables.dart';

part 'preferences_dao.g.dart';

@DriftAccessor(tables: [PreferencesTable])
class PreferencesDao extends DatabaseAccessor<AppDatabase>
    with _$PreferencesDaoMixin {
  PreferencesDao(super.attachedDatabase);

  Future<PreferencesTableData?> getEntry(String scope, String key) {
    return (select(preferencesTable)
          ..where((t) => t.scope.equals(scope) & t.key.equals(key)))
        .getSingleOrNull();
  }

  Stream<PreferencesTableData?> watchEntry(String scope, String key) {
    return (select(preferencesTable)
          ..where((t) => t.scope.equals(scope) & t.key.equals(key)))
        .watchSingleOrNull();
  }

  Future<List<PreferencesTableData>> getAllForScope(String scope) {
    return (select(preferencesTable)..where((t) => t.scope.equals(scope))).get();
  }

  Future<void> upsertEntry({
    required String scope,
    required String key,
    required String valueJson,
    int revision = 0,
  }) {
    return into(preferencesTable).insertOnConflictUpdate(
      PreferencesTableCompanion.insert(
        scope: scope,
        key: key,
        valueJson: valueJson,
        updatedAtUtc: DateTime.now().toUtc(),
        revision: Value(revision),
      ),
    );
  }

  Future<int> deleteScope(String scope) {
    return (delete(preferencesTable)..where((t) => t.scope.equals(scope))).go();
  }
}
