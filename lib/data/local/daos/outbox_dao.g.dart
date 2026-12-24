// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'outbox_dao.dart';

// ignore_for_file: type=lint
mixin _$OutboxDaoMixin on DatabaseAccessor<AppDatabase> {
  $OutboxOperationsTableTable get outboxOperationsTable =>
      attachedDatabase.outboxOperationsTable;
  OutboxDaoManager get managers => OutboxDaoManager(this);
}

class OutboxDaoManager {
  final _$OutboxDaoMixin _db;
  OutboxDaoManager(this._db);
  $$OutboxOperationsTableTableTableManager get outboxOperationsTable =>
      $$OutboxOperationsTableTableTableManager(
        _db.attachedDatabase,
        _db.outboxOperationsTable,
      );
}
