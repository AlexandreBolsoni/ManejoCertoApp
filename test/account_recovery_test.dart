import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manejo_certo/core/home_widget/home_widget_bridge.dart';
import 'package:manejo_certo/core/theme/theme.dart';
import 'package:manejo_certo/core/utils/result.dart';
import 'package:manejo_certo/data/data_providers.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/local/database_providers.dart';
import 'package:manejo_certo/data/models/auth_models.dart';
import 'package:manejo_certo/data/repositories/auth_repository.dart';
import 'package:manejo_certo/data/sync/outbox_sync_coordinator.dart';
import 'package:manejo_certo/features/auth/presentation/auth_controller.dart';
import 'package:manejo_certo/features/auth/presentation/widgets/account_recovery_overlay.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

const _user = AuthUserModel(
  uid: 'u1',
  name: 'Maria',
  email: 'maria@example.com',
  provider: AuthProviderKind.password,
);
const _offline = AppFailure(kind: AppFailureKind.offline, message: 'offline');

void main() {
  late _MockAuthRepository repo;
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    repo = _MockAuthRepository();
    db = AppDatabase(NativeDatabase.memory());
    when(() => repo.getCachedSessionUser()).thenAnswer((_) async => _user);
    when(() => repo.getStoredConsent()).thenAnswer((_) async => null);
    when(() => repo.isSessionRevoked(any())).thenAnswer((_) async => false);
    when(
      () => repo.pullProfileFromRemote(
        _user,
        forceOnlineAttempt: any(named: 'forceOnlineAttempt'),
      ),
    ).thenAnswer((_) async => const Failure(_offline));
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        appDatabaseProvider.overrideWithValue(db),
        homeWidgetBridgeProvider.overrideWithValue(
          HomeWidgetBridge(isAndroidOverride: false),
        ),
      ],
    );
  });

  void stubDeadline(DateTime? deadline) {
    when(() => repo.fetchPendingDeletionDate('u1'))
        .thenAnswer((_) async => Success(deadline));
  }

  Future<void> pumpOverlay(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(),
          home: const AccountRecoveryOverlay(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  }

  testWidgets('sem pedido de exclusao nao mostra nada', (tester) async {
    stubDeadline(null);
    await pumpOverlay(tester);
    expect(find.text('Conta excluída'), findsNothing);
    await finish(tester);
  });

  testWidgets('dentro do prazo: falha mantem o aviso e sucesso o remove',
      (tester) async {
    stubDeadline(DateTime.now().add(const Duration(days: 5)));
    await pumpOverlay(tester);
    expect(find.text('Conta excluída'), findsOneWidget);

    when(() => repo.recoverAccount('u1'))
        .thenAnswer((_) async => const Failure(_offline));
    await tester.tap(find.text('Recuperar conta'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Não foi possível recuperar'), findsOneWidget);

    when(() => repo.recoverAccount('u1'))
        .thenAnswer((_) async => const Success(null));
    await tester.tap(find.text('Recuperar conta'));
    await tester.pumpAndSettle();
    expect(find.text('Conta excluída'), findsNothing);
    expect(container.read(authSessionProvider).user, _user);
    await finish(tester);
  });

  testWidgets('fora do prazo so permite sair', (tester) async {
    stubDeadline(DateTime.now().subtract(const Duration(days: 1)));
    await pumpOverlay(tester);
    expect(find.text('Recuperar conta'), findsNothing);
    expect(find.text('Sair'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('confere no maximo uma vez por hora sem force', (tester) async {
    stubDeadline(null);
    await pumpOverlay(tester);
    await container.read(authSessionProvider.notifier).refreshPendingDeletion();
    verify(() => repo.fetchPendingDeletionDate('u1')).called(1);
    await finish(tester);
  });

  testWidgets('sessao encerrada no servidor sai da conta e guarda pendencias',
      (tester) async {
    when(() => repo.isSessionRevoked('u1')).thenAnswer((_) async => true);
    when(
      () => repo.signOut(
        accountId: 'u1',
        pendingAction: LogoutPendingAction.keepPendingForUid,
      ),
    ).thenAnswer((_) async {});
    await pumpOverlay(tester);
    final session = container.read(authSessionProvider);
    expect(session.user, isNull);
    expect(session.errorMessage, contains('encerrada por segurança'));
    await finish(tester);
  });
}
