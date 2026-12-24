import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:manejo_certo/core/network/network_providers.dart';
import 'package:manejo_certo/core/network/network_quality_service.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/local/database_providers.dart';
import 'package:manejo_certo/data/models/auth_models.dart';
import 'package:manejo_certo/features/auth/presentation/auth_controller.dart';
import 'package:manejo_certo/features/auth/presentation/login_screen.dart';
import 'package:manejo_certo/features/auth/presentation/widgets/account_delete_dialog.dart';
import 'package:manejo_certo/features/auth/presentation/widgets/account_profile_card.dart';
import 'package:manejo_certo/features/auth/presentation/widgets/logout_pending_dialog.dart';

class _FakeOfflineNetworkNotifier extends NetworkQualityNotifier {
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

  Widget wrapMaterial(Widget child, List<dynamic> overrides) {
    return ProviderScope(
      overrides: overrides.cast(),
      child: MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
  }

  Future<void> flushDrift(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  }

  group('LoginScreen responsivo e modos de autenticacao', () {
    testWidgets('celular 390x844 alterna Entrar, Criar conta e Recuperar senha',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase(NativeDatabase.memory());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ManejoCerto App'), findsOneWidget);
      expect(find.text('Acesse sua propriedade'), findsOneWidget);
      expect(find.text('Entrar rápido com Google'), findsOneWidget);
      expect(find.text('Continuar como visitante (ver resumo)'), findsOneWidget);

      await tester.tap(find.text('Criar conta'));
      await tester.pumpAndSettle();
      expect(find.text('Crie sua conta gratuita'), findsOneWidget);
      expect(find.text('Nome completo'), findsOneWidget);
      expect(find.text('Confirmar senha'), findsOneWidget);

      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();
      final forgotFinder = find.text('Esqueci minha senha');
      await tester.ensureVisible(forgotFinder);
      await tester.pumpAndSettle();
      await tester.tap(forgotFinder);
      await tester.pumpAndSettle();
      expect(find.text('Recuperar senha'), findsOneWidget);
      expect(find.text('← Voltar para o login'), findsOneWidget);

      await flushDrift(tester, db);
    });

    testWidgets('tablet 1024x768 exibe layout dividido lado a lado',
        (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase(NativeDatabase.memory());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            networkQualityProvider.overrideWith(_FakeOfflineNetworkNotifier.new),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const LoginScreen(initialMode: AuthFormMode.login),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Decisão climática feita para a rotina da lavoura.'),
        findsNothing,
      );
      expect(find.text('Acesse sua propriedade'), findsOneWidget);
      expect(
        find.text(
          'Sem conexão com a internet. Login remoto e redefinição exigem rede.',
        ),
        findsOneWidget,
      );

      await flushDrift(tester, db);
    });
  });

  group('AccountProfileCard, Logout e Exclusao de Conta (Q6/Q8)', () {
    testWidgets('exibe visitante quando nao autenticado', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await tester.pumpWidget(
        wrapMaterial(
          const AccountProfileCard(),
          [appDatabaseProvider.overrideWithValue(db)],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Modo visitante'), findsOneWidget);
      expect(find.text('Criar conta grátis'), findsOneWidget);
      await flushDrift(tester, db);
    });

    testWidgets('abre dialogos de logout pendente e exclusao irreversivel',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      const user = AuthUserModel(
        uid: 'u1',
        name: 'Maria Oliveira',
        email: 'maria@fazenda.com.br',
        provider: AuthProviderKind.password,
        roleLabel: 'Produtor(a) Rural',
      );
      await db.preferencesDao.upsertEntry(
        scope: 'device',
        key: 'auth_active_user_v1',
        valueJson: jsonEncode(user.toJson()),
      );
      final now = DateTime.now().toUtc();
      await db.outboxDao.enqueue(
        OutboxOperationsTableCompanion.insert(
          id: 'op-pending-1',
          accountId: 'u1',
          aggregateType: 'location',
          aggregateId: 'loc-1',
          operationType: 'upsert',
          payloadJson: '{}',
          nextRetryAtUtc: now,
          createdAtUtc: now,
        ),
      );

      tester.view.physicalSize = const Size(900, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        wrapMaterial(
          const AccountProfileCard(),
          [
            appDatabaseProvider.overrideWithValue(db),
            networkQualityProvider.overrideWith(_FakeOfflineNetworkNotifier.new),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Maria Oliveira'), findsOneWidget);
      expect(find.text('Conta com e-mail e senha'), findsOneWidget);
      expect(find.text('Excluir minha conta permanentemente'), findsOneWidget);

      await tester.tap(find.text('Sair da conta'));
      await tester.pumpAndSettle();
      expect(find.byType(LogoutPendingDialog), findsOneWidget);
      expect(find.text('Sincronizar agora'), findsOneWidget);
      expect(find.text('Manter para próxima entrada'), findsOneWidget);
      expect(find.text('Descartar e sair'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Excluir minha conta permanentemente'));
      await tester.pumpAndSettle();
      expect(find.byType(AccountDeleteDialog), findsOneWidget);
      expect(find.text('Digite EXCLUIR para confirmar'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      await flushDrift(tester, db);
    });
  });
}
