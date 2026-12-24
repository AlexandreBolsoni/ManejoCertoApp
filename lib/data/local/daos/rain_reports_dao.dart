import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/app_tables.dart';

part 'rain_reports_dao.g.dart';

@DriftAccessor(tables: [RainReportsTable])
class RainReportsDao extends DatabaseAccessor<AppDatabase>
    with _$RainReportsDaoMixin {
  RainReportsDao(super.attachedDatabase);

  Stream<List<RainReportsTableData>> watchForAccount(String accountId) {
    return (select(rainReportsTable)
          ..where((t) => t.accountId.equals(accountId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAtUtc)]))
        .watch();
  }

  Future<List<RainReportsTableData>> getForAccount(String accountId) {
    return (select(rainReportsTable)
          ..where((t) => t.accountId.equals(accountId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAtUtc)]))
        .get();
  }

  Future<RainReportsTableData?> getLatest(String accountId) {
    return (select(rainReportsTable)
          ..where((t) => t.accountId.equals(accountId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAtUtc)])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Append-only idempotente por `clientUuid` (Q6).
  Future<void> insertReport(RainReportsTableCompanion entry) {
    return into(rainReportsTable).insert(
      entry,
      mode: InsertMode.insertOrIgnore,
    );
  }

  Future<void> markSynced(String clientUuid) {
    return (update(rainReportsTable)
          ..where((t) => t.clientUuid.equals(clientUuid)))
        .write(
      const RainReportsTableCompanion(
        syncStatus: Value('synced'),
        lastError: Value(null),
      ),
    );
  }

  Future<int> deleteAccountReports(String accountId) {
    return (delete(rainReportsTable)
          ..where((t) => t.accountId.equals(accountId)))
        .go();
  }
}
