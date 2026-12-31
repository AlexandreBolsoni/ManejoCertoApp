import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manejo_certo/core/firebase/firebase_runtime.dart';
import 'package:manejo_certo/core/update/app_update_service.dart';
import 'package:manejo_certo/core/utils/input_sanitizer.dart';
import 'package:manejo_certo/core/utils/result.dart';
import 'package:manejo_certo/data/datasources/remote/firestore_remote_datasource.dart';
import 'package:manejo_certo/data/local/app_database.dart';
import 'package:manejo_certo/data/models/auth_models.dart';
import 'package:manejo_certo/data/repositories/auth_repository.dart';
import 'package:manejo_certo/data/sync/outbox_sync_coordinator.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements RemoteSyncGateway {}

void main() {
  late AppDatabase db;
  late _MockRemote remote;
  late List<String> sentTo;
  String? signedIn;

  OutboxSyncCoordinator outbox() => OutboxSyncCoordinator(
        db: db,
        remote: remote,
        isOnline: () => true,
        isOfflineSyncEnabled: () => true,
        resolveAccountId: () async => signedIn,
      );

  Future<void> enqueueProfile(String uid) => outbox().enqueueUpsert(
        accountId: uid,
        aggregateType: 'profile',
        aggregateId: uid,
        collectionPath: 'users',
        documentId: uid,
        payload: {'uid': uid, 'phone': '27 99999-0000'},
      );

  Future<int> rows() async =>
      (await db.select(db.outboxOperationsTable).get()).length;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    remote = _MockRemote();
    sentTo = [];
    signedIn = null;
    when(() => remote.upsertDocument(
          collectionPath: any(named: 'collectionPath'),
          documentId: any(named: 'documentId'),
          payload: any(named: 'payload'),
        )).thenAnswer((call) async {
      sentTo.add(call.namedArguments[#documentId] as String);
      return const Success(null);
    });
  });

  tearDown(() => db.close());

  group('Fila de envio', () {
    test('so envia o que e da conta conectada', () async {
      await enqueueProfile('conta-a');
      await enqueueProfile('conta-b');

      signedIn = 'conta-b';
      await outbox().drainPending();
      expect(sentTo, ['conta-b']);
      expect(await outbox().countPendingForAccount('conta-a'), 1);

      signedIn = 'conta-a';
      await outbox().drainPending();
      expect(sentTo, ['conta-b', 'conta-a']);
    });

    test('sem login, guarda tudo sem gastar tentativas', () async {
      await enqueueProfile('conta-a');
      final summary = await outbox().drainPending();
      expect(summary.skippedOfflineOrDisabled, isTrue);
      final op = (await db.select(db.outboxOperationsTable).get()).single;
      expect(op.status, 'pending');
      expect(op.attemptCount, 0);
    });

    test('o que foi enviado sai do aparelho', () async {
      await enqueueProfile('conta-a');
      signedIn = 'conta-a';
      await outbox().drainPending();
      expect(await rows(), 0);
    });
  });

  group('Sair da conta', () {
    AuthRepository auth() => AuthRepository(
          db: db,
          firebaseRuntime: FirebaseRuntime(),
          remoteSync: remote,
          outbox: outbox(),
          isOnline: () => false,
        );

    test('apaga copias recusadas, estado de envio e CEPs consultados', () async {
      final now = DateTime.now().toUtc();
      await enqueueProfile('conta-a');
      final id = (await db.select(db.outboxOperationsTable).get()).single.id;
      await db.outboxDao.markStatus(id: id, status: 'failed_permanent');
      await db.syncStateDao.recordSuccess(
        accountId: 'conta-a',
        aggregateKey: 'profile',
        atUtc: now,
      );
      await db.geoCacheDao.putPostalEntry(
        cacheKey: 'cep_29665000',
        payloadJson: '{}',
        cachedAtUtc: now,
      );

      await auth().signOut(
        accountId: 'conta-a',
        pendingAction: LogoutPendingAction.keepPendingForUid,
      );

      expect(await rows(), 0);
      expect(await db.select(db.syncStateTable).get(), isEmpty);
      expect(await db.geoCacheDao.getPostalEntry('cep_29665000'), isNull);
    });

    test('mantem o que a pessoa pediu para enviar depois', () async {
      await enqueueProfile('conta-a');
      await auth().signOut(
        accountId: 'conta-a',
        pendingAction: LogoutPendingAction.keepPendingForUid,
      );
      expect(await outbox().countPendingForAccount('conta-a'), 1);
    });

    test('sem Firebase nao encerra a sessao salva', () async {
      expect(await auth().isSessionRevoked('conta-a'), isFalse);
    });
  });

  test('o uid do perfil vem do login, nao do documento', () async {
    when(() => remote.fetchDocument(
          collectionPath: 'users',
          documentId: 'conta-a',
        )).thenAnswer(
      (_) async => const Success({'uid': 'conta-b', 'name': 'Ana'}),
    );
    final res = await AuthRepository(
      db: db,
      firebaseRuntime: FirebaseRuntime(),
      remoteSync: remote,
      outbox: outbox(),
      isOnline: () => true,
    ).pullProfileFromRemote(
      const AuthUserModel(
        uid: 'conta-a',
        name: 'Ana',
        email: 'ana@example.com',
        provider: AuthProviderKind.password,
      ),
    );
    expect((res as Success<AuthUserModel?>).value!.uid, 'conta-a');
  });

  test('senha nova exige 8 caracteres', () {
    expect(InputSanitizer.validatePasswordStrength('1234567'), isNotNull);
    expect(InputSanitizer.validatePasswordStrength('12345678'), isNull);
  });

  test('atualizador recusa endereco que escapa do repositorio oficial', () {
    const base = AppUpdateService.allowedDownloadPrefix;
    expect(AppUpdateService.isAllowedDownloadUrl('${base}3.0.1/app.apk'), isTrue);
    for (final url in [
      '$base../../../../outro/repo/releases/download/1/app.apk',
      '$base%2e%2e/%2e%2e/%2e%2e/%2e%2e/outro/repo/app.apk',
      '$base..%2f..%2foutro/app.apk',
      'http://github.com/AlexandreBolsoni/ManejoCertoApp/releases/download/1/a.apk',
      'https://github.com@evil.example/AlexandreBolsoni/ManejoCertoApp/releases/download/1/a.apk',
    ]) {
      expect(AppUpdateService.isAllowedDownloadUrl(url), isFalse, reason: url);
    }
  });
}
