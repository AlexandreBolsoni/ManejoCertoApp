import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'daos/alerts_dao.dart';
import 'daos/geo_cache_dao.dart';
import 'daos/locations_dao.dart';
import 'daos/market_dao.dart';
import 'daos/outbox_dao.dart';
import 'daos/preferences_dao.dart';
import 'daos/rain_reports_dao.dart';
import 'daos/sync_state_dao.dart';
import 'daos/weather_dao.dart';
import 'tables/app_tables.dart';

part 'app_database.g.dart';

/// Banco local persistente SQLite/Drift — fonte canonica offline-first do app.
/// Esquema v1 sem `production_areas` e sem `widget_snapshots` (conforme Q3/Q6).
@DriftDatabase(
  tables: [
    LocationsTable,
    WeatherSnapshotsTable,
    OfficialAlertsTable,
    MarketQuotesTable,
    RainReportsTable,
    AlertActionsTable,
    PreferencesTable,
    OutboxOperationsTable,
    SyncStateTable,
    CachedPostalEntriesTable,
    IbgeTerritoriesTable,
  ],
  daos: [
    PreferencesDao,
    OutboxDao,
    SyncStateDao,
    LocationsDao,
    WeatherDao,
    AlertsDao,
    MarketDao,
    RainReportsDao,
    GeoCacheDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          // Migracoes futuras serao adicionadas aqui com testes dedicados.
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await customStatement('PRAGMA journal_mode = WAL');
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'manejo_certo_db',
      native: const DriftNativeOptions(shareAcrossIsolates: true),
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }
}
