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

  /// Remove dados remotos do usuario na exclusao de conta (LGPD / Q8).
  Future<Result<void>> deleteUserCloudData({required String uid});
}

/// Implementacao Cloud Firestore fiel a `ManejoCerto/firestore.rules`.
///
/// Colecoes compativeis:
/// - `users/{uid}`
/// - `users/{uid}/locations/{locId}`
/// - `users/{uid}/alert_actions/{alertId}` (coberta pela regra `subcollection=**`)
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

  @override
  Future<Result<void>> deleteUserCloudData({required String uid}) async {
    final ready = await _runtime.ensureInitialized();
    final db = _db;
    if (!ready || db == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.offline,
          message: 'Firebase indisponível para exclusão remota.',
        ),
      );
    }
    try {
      // Remove subcolecoes conhecidas do dono conforme firestore.rules
      for (final sub in const ['locations', 'alert_actions', 'devices']) {
        final col = await db.collection('users/$uid/$sub').get();
        for (final doc in col.docs) {
          await doc.reference.delete();
        }
      }

      // Remove espelhos legados e account_data com prefixo uid
      await Future.wait([
        db.doc('account_data/${uid}_profile').delete(),
        db.doc('account_data/${uid}_preferences').delete(),
        db.doc('locations/$uid').delete(),
        db.doc('users/$uid').delete(),
      ]);

      final rainDocs = await db
          .collection('rain_submissions')
          .where('uid', isEqualTo: uid)
          .get();
      for (final doc in rainDocs.docs) {
        await doc.reference.delete();
      }
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failure(_mapFirebaseError(e));
    } catch (_) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unknown,
          message: 'Não foi possível remover todos os dados na nuvem.',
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
