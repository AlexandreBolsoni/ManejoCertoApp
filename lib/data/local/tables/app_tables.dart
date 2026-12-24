import 'package:drift/drift.dart';

/// Tabela unificada de localizacoes do usuario (`users/{uid}/locations` — Q6).
/// Substitui a duplicidade legada `field.repository.ts` + `auth.repository.ts`.
@TableIndex(name: 'idx_locations_account_active', columns: {#accountId, #isActive})
class LocationsTable extends Table {
  @override
  String get tableName => 'locations';

  TextColumn get id => text()();
  TextColumn get accountId => text()();
  TextColumn get propertyName => text()();
  TextColumn get cep => text()();
  TextColumn get city => text()();
  TextColumn get stateUf => text()();
  TextColumn get ibgeCode => text().nullable()();
  TextColumn get neighborhood => text().withDefault(const Constant(''))();
  TextColumn get streetOrReference => text().withDefault(const Constant(''))();
  TextColumn get primaryCrop => text()();
  TextColumn get cropsJson => text().withDefault(const Constant('[]'))();
  RealColumn get areaHa => real()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get registeredAtUtc => dateTime()();
  DateTimeColumn get updatedAtUtc => dateTime()();
  IntColumn get revision => integer().withDefault(const Constant(0))();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Snapshot consolidado de clima por localizacao (`fetchedAtUtc` + `validUntilUtc`).
@TableIndex(
  name: 'idx_weather_snapshots_loc_fetched',
  columns: {#accountId, #locationId, #fetchedAtUtc},
)
class WeatherSnapshotsTable extends Table {
  @override
  String get tableName => 'weather_snapshots';

  TextColumn get id => text()();
  TextColumn get accountId => text()();
  TextColumn get locationId => text()();
  RealColumn get latitudeRounded => real()();
  RealColumn get longitudeRounded => real()();
  TextColumn get sourceName => text()();
  DateTimeColumn get fetchedAtUtc => dateTime()();
  DateTimeColumn get validUntilUtc => dateTime()();
  TextColumn get payloadJson => text()();
  TextColumn get lastError => text().nullable()();
  IntColumn get schemaVersion => integer().withDefault(const Constant(1))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Alertas oficiais/estimados cacheados por UF com vigencia explicita.
@TableIndex(name: 'idx_official_alerts_uf_ends', columns: {#stateUf, #endsAtUtc})
class OfficialAlertsTable extends Table {
  @override
  String get tableName => 'official_alerts';

  TextColumn get id => text()();
  TextColumn get stateUf => text()();
  TextColumn get issuerOrg => text()();
  TextColumn get event => text()();
  TextColumn get severity => text()();
  IntColumn get level => integer()();
  DateTimeColumn get startsAtUtc => dateTime().nullable()();
  DateTimeColumn get endsAtUtc => dateTime().nullable()();
  DateTimeColumn get fetchedAtUtc => dateTime()();
  BoolColumn get isOfficialSource => boolean().withDefault(const Constant(true))();
  TextColumn get payloadJson => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Cotacoes de mercado (ao vivo vs referencia explicita — Q4).
class MarketQuotesTable extends Table {
  @override
  String get tableName => 'market_quotes';

  TextColumn get id => text()();
  TextColumn get groupKind => text()();
  TextColumn get sourceName => text()();
  BoolColumn get isLive => boolean().withDefault(const Constant(false))();
  DateTimeColumn get fetchedAtUtc => dateTime()();
  TextColumn get payloadJson => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Relatos de chuva locais (append-only, idempotente por UUID cliente).
@TableIndex(name: 'idx_rain_reports_loc_created', columns: {#accountId, #locationId, #createdAtUtc})
class RainReportsTable extends Table {
  @override
  String get tableName => 'rain_reports';

  TextColumn get clientUuid => text()();
  TextColumn get accountId => text()();
  TextColumn get locationId => text()();
  BoolColumn get didRain => boolean()();
  RealColumn get volumeMm => real().nullable()();
  DateTimeColumn get measuredAtUtc => dateTime()();
  DateTimeColumn get createdAtUtc => dateTime()();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {clientUuid};
}

/// Acoes do usuario sobre alertas (lido/resolvido/apagado com tombstone 3 dias — Q6).
class AlertActionsTable extends Table {
  @override
  String get tableName => 'alert_actions';

  TextColumn get accountId => text()();
  TextColumn get alertId => text()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  BoolColumn get isResolved => boolean().withDefault(const Constant(false))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAtUtc => dateTime().nullable()();
  DateTimeColumn get updatedAtUtc => dateTime()();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column<Object>> get primaryKey => {accountId, alertId};
}

/// Preferencias tipadas separadas por escopo (`device` ou `account:<uid>`).
class PreferencesTable extends Table {
  @override
  String get tableName => 'preferences';

  TextColumn get scope => text()();
  TextColumn get key => text()();
  TextColumn get valueJson => text()();
  DateTimeColumn get updatedAtUtc => dateTime()();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {scope, key};
}

/// Fila canonica de escritas offline (Outbox transacional).
@TableIndex(
  name: 'idx_outbox_status_next_retry',
  columns: {#status, #nextRetryAtUtc},
)
class OutboxOperationsTable extends Table {
  @override
  String get tableName => 'outbox_operations';

  TextColumn get id => text()();
  TextColumn get accountId => text()();
  TextColumn get aggregateType => text()();
  TextColumn get aggregateId => text()();
  TextColumn get operationType => text()();
  TextColumn get payloadJson => text()();
  IntColumn get payloadVersion => integer().withDefault(const Constant(1))();
  IntColumn get baseRevision => integer().withDefault(const Constant(0))();
  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRetryAtUtc => dateTime()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAtUtc => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Estado de sincronizacao por conta e agregado (cursor / ultima sincronizacao real).
class SyncStateTable extends Table {
  @override
  String get tableName => 'sync_state';

  TextColumn get accountId => text()();
  TextColumn get aggregateKey => text()();
  DateTimeColumn get lastSuccessAtUtc => dateTime().nullable()();
  DateTimeColumn get lastAttemptAtUtc => dateTime().nullable()();
  TextColumn get cursorToken => text().nullable()();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {accountId, aggregateKey};
}

/// Cache persistente de CEP e geocodificacao (TTL padrao: 30 dias).
class CachedPostalEntriesTable extends Table {
  @override
  String get tableName => 'cached_postal_entries';

  TextColumn get cacheKey => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get cachedAtUtc => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {cacheKey};
}

/// Cache persistente da malha de municipios/micro/mesorregioes IBGE (TTL: 90 dias).
class IbgeTerritoriesTable extends Table {
  @override
  String get tableName => 'ibge_territories';

  TextColumn get stateUf => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get cachedAtUtc => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {stateUf};
}
