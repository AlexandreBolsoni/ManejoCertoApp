import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:manejo_certo/app/app.dart';
import 'package:manejo_certo/core/network/network_providers.dart';
import 'package:manejo_certo/core/network/network_quality_service.dart';
import 'package:manejo_certo/data/data_providers.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/local/database_providers.dart';
import 'package:manejo_certo/data/models/auth_models.dart';

class _OfflineNetworkNotifier extends NetworkQualityNotifier {
  @override
  NetworkQualitySnapshot build() {
    return const NetworkQualitySnapshot(
      isOnline: false,
      transportTypes: [],
      latencySlowDetected: false,
      manualRuralDataSaver: false,
    );
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  Future<void> disposeTree(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  }

  group('Persistencia de sessao na reabertura', () {
    testWidgets(
      'redireciona automaticamente de /entrar para /hoje quando ha sessao salva no cache local',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = AppDatabase(NativeDatabase.memory());
        const user = AuthUserModel(
          uid: 'persisted-user-1',
          name: 'Produtor Teste',
          email: 'produtor@fazenda.com.br',
          provider: AuthProviderKind.password,
        );
        await db.preferencesDao.upsertEntry(
          scope: 'device',
          key: 'auth_active_user_v1',
          valueJson: jsonEncode(user.toJson()),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              networkQualityProvider.overrideWith(_OfflineNetworkNotifier.new),
            ],
            child: const ManejoCertoApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Acesse sua propriedade'), findsNothing);
        expect(find.text('Hoje'), findsWidgets);
        expect(find.text('Choveu?'), findsOneWidget);

        await disposeTree(tester, db);
      },
    );

    testWidgets(
      'permanece em /entrar apos logout explicito (auth_active_user_v1 = null)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = AppDatabase(NativeDatabase.memory());
        await db.preferencesDao.upsertEntry(
          scope: 'device',
          key: 'auth_active_user_v1',
          valueJson: jsonEncode(null),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              networkQualityProvider.overrideWith(_OfflineNetworkNotifier.new),
            ],
            child: const ManejoCertoApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Acesse sua propriedade'), findsOneWidget);
        expect(find.text('Entrar na minha conta'), findsOneWidget);

        await disposeTree(tester, db);
      },
    );

    test(
      'restoreSessionFromFirebaseIfAllowed nao ressuscita sessao apos logout explicito',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        await db.preferencesDao.upsertEntry(
          scope: 'device',
          key: 'auth_active_user_v1',
          valueJson: jsonEncode(null),
        );

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            networkQualityProvider.overrideWith(_OfflineNetworkNotifier.new),
          ],
        );
        addTearDown(() async {
          container.dispose();
          await db.close();
        });

        final repo = container.read(authRepositoryProvider);
        expect(await repo.getCachedSessionUser(), isNull);
        expect(await repo.restoreSessionFromFirebaseIfAllowed(), isNull);
      },
    );
  });
}
