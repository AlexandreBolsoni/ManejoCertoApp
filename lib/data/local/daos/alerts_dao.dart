import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/app_tables.dart';

part 'alerts_dao.g.dart';

@DriftAccessor(tables: [OfficialAlertsTable, AlertActionsTable])
class AlertsDao extends DatabaseAccessor<AppDatabase> with _$AlertsDaoMixin {
  AlertsDao(super.attachedDatabase);

  Future<List<OfficialAlertsTableData>> getAlertsForUf(String stateUf) {
    return (select(officialAlertsTable)
          ..where((t) => t.stateUf.equals(stateUf))
          ..orderBy([(t) => OrderingTerm.desc(t.level)]))
        .get();
  }

  Stream<List<OfficialAlertsTableData>> watchAlertsForUf(String stateUf) {
    return (select(officialAlertsTable)
          ..where((t) => t.stateUf.equals(stateUf))
          ..orderBy([(t) => OrderingTerm.desc(t.level)]))
        .watch();
  }

  Future<void> replaceAlertsForUf({
    required String stateUf,
    required List<OfficialAlertsTableCompanion> rows,
  }) async {
    await transaction(() async {
      await (delete(officialAlertsTable)
            ..where((t) => t.stateUf.equals(stateUf)))
          .go();
      if (rows.isNotEmpty) {
        await batch((b) {
          b.insertAllOnConflictUpdate(officialAlertsTable, rows);
        });
      }
    });
  }

  Future<List<AlertActionsTableData>> getActionsForAccount(String accountId) {
    return (select(alertActionsTable)
          ..where((t) => t.accountId.equals(accountId)))
        .get();
  }

  Future<AlertActionsTableData?> getAction(String accountId, String alertId) {
    return (select(alertActionsTable)
          ..where(
            (t) => t.accountId.equals(accountId) & t.alertId.equals(alertId),
          ))
        .getSingleOrNull();
  }

  Stream<List<AlertActionsTableData>> watchActionsForAccount(String accountId) {
    return (select(alertActionsTable)
          ..where((t) => t.accountId.equals(accountId)))
        .watch();
  }

  Future<void> upsertAction(AlertActionsTableCompanion entry) {
    return into(alertActionsTable).insertOnConflictUpdate(entry);
  }

  Future<int> deleteAccountActions(String accountId) {
    return (delete(alertActionsTable)
          ..where((t) => t.accountId.equals(accountId)))
        .go();
  }
}
