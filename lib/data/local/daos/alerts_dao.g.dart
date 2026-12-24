// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'alerts_dao.dart';

// ignore_for_file: type=lint
mixin _$AlertsDaoMixin on DatabaseAccessor<AppDatabase> {
  $OfficialAlertsTableTable get officialAlertsTable =>
      attachedDatabase.officialAlertsTable;
  $AlertActionsTableTable get alertActionsTable =>
      attachedDatabase.alertActionsTable;
  AlertsDaoManager get managers => AlertsDaoManager(this);
}

class AlertsDaoManager {
  final _$AlertsDaoMixin _db;
  AlertsDaoManager(this._db);
  $$OfficialAlertsTableTableTableManager get officialAlertsTable =>
      $$OfficialAlertsTableTableTableManager(
        _db.attachedDatabase,
        _db.officialAlertsTable,
      );
  $$AlertActionsTableTableTableManager get alertActionsTable =>
      $$AlertActionsTableTableTableManager(
        _db.attachedDatabase,
        _db.alertActionsTable,
      );
}
