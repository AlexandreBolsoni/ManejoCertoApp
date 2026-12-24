import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Instancia unica do banco SQLite/Drift por container Riverpod.
/// Em testes, sobrescreva com `AppDatabase(NativeDatabase.memory())`.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Total reativo de escritas pendentes na outbox offline.
final pendingOutboxCountProvider = StreamProvider<int>((ref) {
  return ref.watch(appDatabaseProvider).outboxDao.watchPendingCount();
});

/// Horario da ultima sincronizacao climatica bem-sucedida registrada no SQLite.
final lastWeatherSyncAtProvider = StreamProvider<DateTime?>((ref) {
  return ref.watch(appDatabaseProvider).syncStateDao.watchLastSuccessAt(
        accountId: 'active',
        aggregateKey: 'weather',
      );
});
