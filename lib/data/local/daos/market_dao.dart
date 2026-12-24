import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/app_tables.dart';

part 'market_dao.g.dart';

@DriftAccessor(tables: [MarketQuotesTable])
class MarketDao extends DatabaseAccessor<AppDatabase> with _$MarketDaoMixin {
  MarketDao(super.attachedDatabase);

  Future<MarketQuotesTableData?> getById(String id) {
    return (select(marketQuotesTable)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<List<MarketQuotesTableData>> getAll() {
    return select(marketQuotesTable).get();
  }

  Stream<List<MarketQuotesTableData>> watchAll() {
    return select(marketQuotesTable).watch();
  }

  Future<void> upsertQuote(MarketQuotesTableCompanion entry) {
    return into(marketQuotesTable).insertOnConflictUpdate(entry);
  }
}
