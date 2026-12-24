// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rain_reports_dao.dart';

// ignore_for_file: type=lint
mixin _$RainReportsDaoMixin on DatabaseAccessor<AppDatabase> {
  $RainReportsTableTable get rainReportsTable =>
      attachedDatabase.rainReportsTable;
  RainReportsDaoManager get managers => RainReportsDaoManager(this);
}

class RainReportsDaoManager {
  final _$RainReportsDaoMixin _db;
  RainReportsDaoManager(this._db);
  $$RainReportsTableTableTableManager get rainReportsTable =>
      $$RainReportsTableTableTableManager(
        _db.attachedDatabase,
        _db.rainReportsTable,
      );
}
