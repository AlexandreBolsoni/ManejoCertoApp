import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firebase/firebase_runtime.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/result.dart';

/// Contrato remoto para sincronizacao da outbox e hidratacao de colecoes.
/// Permite substituicao completa por fakes em testes unitarios (sem rede/Firebase).
abstract class RemoteSyncGateway {
  Future<Result<void>> upsertDocument({
    required String collectionPath,
    required String documentId,
    required Map<String, dynamic> payload,
  });

  Future<Result<void>> deleteDocument({
    required String collectionPath,
    required String documentId,
  });

  Future<Result<Map<String, dynamic>?>> fetchDocument({
    required String collectionPath,
    required String documentId,
  });

  Future<Result<List<MapEntry<String, Map<String, dynamic>>>>> fetchCollection({
    required String collectionPath,
  });

  /// Agenda a exclusao da conta. O robo do site apaga tudo apos o prazo.
  Future<Result<void>> requestAccountDeletion({required String uid});

  Future<Result<void>> cancelAccountDeletion({required String uid});

  /// Data do pedido de exclusao, ou `null` se nao houver pedido.
  Future<Result<DateTime?>> fetchAccountDeletionRequest({required String uid});
}

/// Implementacao Cloud Firestore fiel a `ManejoCerto/firestore.rules`.
///
/// Colecoes compativeis:
/// - `users/{uid}`
/// - `users/{uid}/locations/{locId}`
/// - `users/{uid}/alert_actions/{alertId}` (regra `users/{uid}/{sub}/{docId}`)
/// - `account_data/{uid}_profile` e `account_data/{uid}_preferences`
/// - `rain_submissions/{uid}_rain_{clientUuid}`
class FirestoreRemoteGateway implements RemoteSyncGateway {
  FirestoreRemoteGateway(this._runtime);

  final FirebaseRuntime _runtime;

  FirebaseFirestore? get _db {
    final app = _runtime.app;
    if (app == null) return null;
    return FirebaseFirestore.instanceFor(app: app);
  }

  @override
  Future<Result<void>> upsertDocument({
    required String collectionPath,
    required String documentId,
    required Map<String, dynamic> payload,
  }) async {
    final ready = await _runtime.ensureInitialized();
    final db = _db;
    if (!ready || db == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.offline,
          message: 'Firebase indisponível neste ambiente.',
        ),
      );
    }

    try {
      final data = <String, dynamic>{
        ...payload,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await db
          .collection(collectionPath)
          .doc(documentId)
          .set(data, SetOptions(merge: true));
      return const Success(null);
    } on FirebaseException catch (e) {
      AppLogger.warn(
        'Firestore',
        'Erro ao gravar $collectionPath (${e.code})',
      );
      return Failure(_mapFirebaseError(e));
    } catch (e) {
      AppLogger.warn('Firestore', 'Erro inesperado ao gravar', error: e);
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unknown,
          message: 'Falha ao sincronizar documento remoto.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> deleteDocument({
    required String collectionPath,
    required String documentId,
  }) async {
    final ready = await _runtime.ensureInitialized();
    final db = _db;
    if (!ready || db == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.offline,
          message: 'Firebase indisponível neste ambiente.',
        ),
      );
    }
    try {
      await db.collection(collectionPath).doc(documentId).delete();
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failure(_mapFirebaseError(e));
    } catch (_) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unknown,
          message: 'Falha ao remover documento remoto.',
        ),
      );
    }
  }

  @override
  Future<Result<Map<String, dynamic>?>> fetchDocument({
    required String collectionPath,
    required String documentId,
  }) async {
    final ready = await _runtime.ensureInitialized();
    final db = _db;
    if (!ready || db == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.offline,
          message: 'Firebase indisponível neste ambiente.',
        ),
      );
    }
    try {
      final snap = await db.collection(collectionPath).doc(documentId).get();
      if (!snap.exists) return const Success(null);
      final raw = snap.data();
      return Success(raw == null ? null : _normalizeMap(raw));
    } on FirebaseException catch (e) {
      return Failure(_mapFirebaseError(e));
    } catch (_) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unknown,
          message: 'Falha ao ler documento remoto.',
        ),
      );
    }
  }

  @override
  Future<Result<List<MapEntry<String, Map<String, dynamic>>>>> fetchCollection({
    required String collectionPath,
  }) async {
    final ready = await _runtime.ensureInitialized();
    final db = _db;
    if (!ready || db == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.offline,
          message: 'Firebase indisponível neste ambiente.',
        ),
      );
    }
    try {
      final snap = await db.collection(collectionPath).get();
      return Success(
        snap.docs
            .map((doc) => MapEntry(doc.id, _normalizeMap(doc.data())))
            .toList(growable: false),
      );
    } on FirebaseException catch (e) {
      return Failure(_mapFirebaseError(e));
    } catch (_) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unknown,
          message: 'Falha ao listar coleção remota.',
        ),
      );
    }
  }

  static const String _deletionsPath = 'account_deletions';

  // Transacao: falha sem internet, em vez de deixar o pedido numa fila local.
  @override
  Future<Result<void>> requestAccountDeletion({required String uid}) {
    return _runDeletionRequest((db) {
      final ref = db.collection(_deletionsPath).doc(uid);
      return db.runTransaction<void>((tx) async {
        if ((await tx.get(ref)).exists) return;
        tx.set(ref, {
          'uid': uid,
          'requestedAt': FieldValue.serverTimestamp(),
        });
      });
    });
  }

  @override
  Future<Result<void>> cancelAccountDeletion({required String uid}) {
    return _runDeletionRequest((db) {
      final ref = db.collection(_deletionsPath).doc(uid);
      return db.runTransaction<void>((tx) async {
        if ((await tx.get(ref)).exists) tx.delete(ref);
      });
    });
  }

  @override
  Future<Result<DateTime?>> fetchAccountDeletionRequest({
    required String uid,
  }) {
    return _runDeletionRequest((db) async {
      // Sempre do servidor: o cache poderia mostrar um pedido ja cancelado.
      final snap = await db
          .collection(_deletionsPath)
          .doc(uid)
          .get(const GetOptions(source: Source.server));
      final requestedAt = snap.data()?['requestedAt'];
      return requestedAt is Timestamp ? requestedAt.toDate().toUtc() : null;
    });
  }

  Future<Result<T>> _runDeletionRequest<T>(
    Future<T> Function(FirebaseFirestore db) action,
  ) async {
    final ready = await _runtime.ensureInitialized();
    final db = _db;
    if (!ready || db == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.offline,
          message: 'Firebase indisponível neste ambiente.',
        ),
      );
    }
    try {
      return Success(await action(db));
    } on FirebaseException catch (e) {
      return Failure(_mapFirebaseError(e));
    } catch (_) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unknown,
          message: 'Falha ao acessar o pedido de exclusão.',
        ),
      );
    }
  }

  Map<String, dynamic> _normalizeMap(Map<String, dynamic> input) {
    return input.map((key, value) => MapEntry(key, _normalizeValue(value)));
  }

  dynamic _normalizeValue(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toUtc().toIso8601String();
    }
    if (value is Map) {
      return value.map(
        (k, v) => MapEntry(k.toString(), _normalizeValue(v)),
      );
    }
    if (value is List) {
      return value.map(_normalizeValue).toList(growable: false);
    }
    return value;
  }

  AppFailure _mapFirebaseError(FirebaseException e) {
    return switch (e.code) {
      'permission-denied' || 'unauthenticated' => const AppFailure(
          kind: AppFailureKind.unauthorized,
          message: 'Sem permissão para acessar os dados desta conta.',
        ),
      'unavailable' || 'deadline-exceeded' => const AppFailure(
          kind: AppFailureKind.offline,
          message: 'Serviço em nuvem temporariamente indisponível.',
        ),
      'resource-exhausted' => const AppFailure(
          kind: AppFailureKind.rateLimited,
          message: 'Limite temporário de sincronização atingido.',
        ),
      _ => AppFailure(
          kind: AppFailureKind.server,
          message: 'Erro de sincronização (${e.code}).',
        ),
    };
  }
}
