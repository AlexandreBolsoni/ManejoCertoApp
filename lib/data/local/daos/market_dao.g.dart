// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'market_dao.dart';

// ignore_for_file: type=lint
mixin _$MarketDaoMixin on DatabaseAccessor<AppDatabase> {
  $MarketQuotesTableTable get marketQuotesTable =>
      attachedDatabase.marketQuotesTable;
  MarketDaoManager get managers => MarketDaoManager(this);
}

class MarketDaoManager {
  final _$MarketDaoMixin _db;
  MarketDaoManager(this._db);
  $$MarketQuotesTableTableTableManager get marketQuotesTable =>
      $$MarketQuotesTableTableTableManager(
        _db.attachedDatabase,
        _db.marketQuotesTable,
      );
}
