// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'weather_dao.dart';

// ignore_for_file: type=lint
mixin _$WeatherDaoMixin on DatabaseAccessor<AppDatabase> {
  $WeatherSnapshotsTableTable get weatherSnapshotsTable =>
      attachedDatabase.weatherSnapshotsTable;
  WeatherDaoManager get managers => WeatherDaoManager(this);
}

class WeatherDaoManager {
  final _$WeatherDaoMixin _db;
  WeatherDaoManager(this._db);
  $$WeatherSnapshotsTableTableTableManager get weatherSnapshotsTable =>
      $$WeatherSnapshotsTableTableTableManager(
        _db.attachedDatabase,
        _db.weatherSnapshotsTable,
      );
}
