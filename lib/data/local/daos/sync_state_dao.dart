import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/app_tables.dart';

part 'sync_state_dao.g.dart';

@DriftAccessor(tables: [SyncStateTable])
class SyncStateDao extends DatabaseAccessor<AppDatabase>
    with _$SyncStateDaoMixin {
  SyncStateDao(super.attachedDatabase);

  Stream<DateTime?> watchLastSuccessAt({
    required String accountId,
    required String aggregateKey,
  }) {
    return (select(syncStateTable)
          ..where(
            (t) =>
                t.accountId.equals(accountId) &
                t.aggregateKey.equals(aggregateKey),
          ))
        .watchSingleOrNull()
        .map((row) => row?.lastSuccessAtUtc);
  }

  Future<SyncStateTableData?> getState({
    required String accountId,
    required String aggregateKey,
  }) {
    return (select(syncStateTable)
          ..where(
            (t) =>
                t.accountId.equals(accountId) &
                t.aggregateKey.equals(aggregateKey),
          ))
        .getSingleOrNull();
  }

  Future<int> deleteAccountState(String accountId) {
    return (delete(syncStateTable)..where((t) => t.accountId.equals(accountId)))
        .go();
  }

  Future<void> recordSuccess({
    required String accountId,
    required String aggregateKey,
    required DateTime atUtc,
    String? cursorToken,
  }) {
    return into(syncStateTable).insertOnConflictUpdate(
      SyncStateTableCompanion.insert(
        accountId: accountId,
        aggregateKey: aggregateKey,
        lastSuccessAtUtc: Value(atUtc),
        lastAttemptAtUtc: Value(atUtc),
        cursorToken: Value(cursorToken),
        lastError: const Value(null),
      ),
    );
  }

  Future<void> recordFailure({
    required String accountId,
    required String aggregateKey,
    required DateTime atUtc,
    required String error,
  }) async {
    final existing = await getState(
      accountId: accountId,
      aggregateKey: aggregateKey,
    );
    await into(syncStateTable).insertOnConflictUpdate(
      SyncStateTableCompanion.insert(
        accountId: accountId,
        aggregateKey: aggregateKey,
        lastSuccessAtUtc: Value(existing?.lastSuccessAtUtc),
        lastAttemptAtUtc: Value(atUtc),
        cursorToken: Value(existing?.cursorToken),
        lastError: Value(error),
      ),
    );
  }
}
