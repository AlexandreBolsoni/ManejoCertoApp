import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/app_tables.dart';

part 'outbox_dao.g.dart';

@DriftAccessor(tables: [OutboxOperationsTable])
class OutboxDao extends DatabaseAccessor<AppDatabase> with _$OutboxDaoMixin {
  OutboxDao(super.attachedDatabase);

  /// Observa o total de operacoes pendentes/aguardando retry (UI em tempo real).
  Stream<int> watchPendingCount({String? accountId}) {
    final countExp = outboxOperationsTable.id.count();
    final query = selectOnly(outboxOperationsTable)..addColumns([countExp]);
    final statusFilter = outboxOperationsTable.status.isIn(const [
      'pending',
      'sending',
      'retry',
    ]);
    query.where(
      accountId == null
          ? statusFilter
          : statusFilter & outboxOperationsTable.accountId.equals(accountId),
    );
    return query.map((row) => row.read(countExp) ?? 0).watchSingle();
  }

  /// Leitura unica do total pendente na outbox (sem abrir StreamQueryStore).
  Future<int> getPendingCount({String? accountId}) async {
    final countExp = outboxOperationsTable.id.count();
    final query = selectOnly(outboxOperationsTable)..addColumns([countExp]);
    final statusFilter = outboxOperationsTable.status.isIn(const [
      'pending',
      'sending',
      'retry',
    ]);
    query.where(
      accountId == null
          ? statusFilter
          : statusFilter & outboxOperationsTable.accountId.equals(accountId),
    );
    final row = await query.getSingle();
    return row.read(countExp) ?? 0;
  }

  Future<void> enqueue(OutboxOperationsTableCompanion entry) {
    return into(outboxOperationsTable).insert(
      entry,
      mode: InsertMode.insertOrIgnore,
    );
  }

  Future<List<OutboxOperationsTableData>> getReadyOperations({
    required DateTime nowUtc,
    int limit = 25,
    String? accountId,
  }) {
    return (select(outboxOperationsTable)
          ..where(
            (t) =>
                t.status.isIn(const ['pending', 'retry']) &
                t.nextRetryAtUtc.isSmallerOrEqualValue(nowUtc) &
                (accountId == null
                    ? const Constant(true)
                    : t.accountId.equals(accountId)),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.createdAtUtc),
            // Operacoes criadas no mesmo segundo saem na ordem em que entraram.
            (t) => OrderingTerm.asc(t.rowId),
          ])
          ..limit(limit))
        .get();
  }

  Future<void> markStatus({
    required String id,
    required String status,
    int? attemptCount,
    DateTime? nextRetryAtUtc,
    String? lastError,
  }) {
    return (update(outboxOperationsTable)..where((t) => t.id.equals(id))).write(
      OutboxOperationsTableCompanion(
        status: Value(status),
        attemptCount:
            attemptCount != null ? Value(attemptCount) : const Value.absent(),
        nextRetryAtUtc: nextRetryAtUtc != null
            ? Value(nextRetryAtUtc)
            : const Value.absent(),
        lastError: Value(lastError),
      ),
    );
  }

  Future<int> deleteOperation(String id) {
    return (delete(outboxOperationsTable)..where((t) => t.id.equals(id))).go();
  }

  /// Operacoes ja enviadas ou recusadas de vez. Elas guardam uma copia dos
  /// dados pessoais e nunca mais sao usadas.
  Future<int> deleteFinishedOperations({String? accountId}) {
    return (delete(outboxOperationsTable)
          ..where(
            (t) => accountId == null
                ? t.status.equals('acked')
                : t.accountId.equals(accountId) &
                    t.status.isIn(const ['acked', 'failed_permanent']),
          ))
        .go();
  }

  Future<int> deleteAccountOperations(String accountId) {
    return (delete(outboxOperationsTable)
          ..where((t) => t.accountId.equals(accountId)))
        .go();
  }
}
