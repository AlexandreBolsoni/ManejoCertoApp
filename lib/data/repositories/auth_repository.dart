import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/config/app_env.dart';
import '../../core/firebase/firebase_runtime.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/input_sanitizer.dart';
import '../../core/utils/result.dart';
import '../datasources/remote/firestore_remote_datasource.dart';
import '../local/app_database.dart';
import '../models/auth_models.dart';
import '../sync/outbox_sync_coordinator.dart';

/// Repositorio offline-first de Autenticacao, Perfil, Permissoes e Exclusao de Conta (Q8).
///
/// Regras:
/// - Sessao/perfil cacheados localmente no Drift com escopo por `uid`.
/// - Nunca grava `hasPendingWrites` otimista como se ja estivesse no servidor:
///   mutacoes de perfil/consentimento entram na `outbox_operations` transacional.
/// - Logout honra `LogoutPendingAction` (Q6) e isola dados privados.
/// - Exclusao de conta in-app (Q8) reautentica, agenda a exclusao e sai. A conta
///   pode ser recuperada por [accountRecoveryDays] dias; depois disso, o robo
///   `purge-deleted-accounts` do repositorio do site apaga dados e login.
class AuthRepository {
  AuthRepository({
    required this._db,
    required this._firebaseRuntime,
    required this._remoteSync,
    required this._outbox,
    required this._isOnline,
  });

  /// Mesmo prazo de `firestore.rules` e do robo de exclusao do site.
  static const int accountRecoveryDays = 15;

  static const String _activeSessionKey = 'auth_active_user_v1';
  static const String _consentKey = 'permissions_consent_v1';
  static const String _deviceScope = 'device';

  final AppDatabase _db;
  final FirebaseRuntime _firebaseRuntime;
  final RemoteSyncGateway _remoteSync;
  final OutboxSyncCoordinator _outbox;
  final bool Function() _isOnline;

  bool _googleInitialized = false;

  fb.FirebaseAuth? get _auth {
    final app = _firebaseRuntime.app;
    if (app == null) return null;
    return fb.FirebaseAuth.instanceFor(app: app);
  }

  Future<AuthUserModel?> getCachedSessionUser() async {
    final row =
        await _db.preferencesDao.getEntry(_deviceScope, _activeSessionKey);
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.valueJson);
      if (decoded is Map<String, dynamic>) {
        final user = AuthUserModel.fromJson(decoded);
        return user.uid.isNotEmpty ? user : null;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Restaura a sessao persistida nativamente pelo Firebase Auth caso o cache
  /// local do Drift esteja ausente (ex.: migracao ou falha de leitura), sem
  /// ressuscitar sessao quando houve logout explicito (`row != null` com `null`).
  Future<AuthUserModel?> restoreSessionFromFirebaseIfAllowed() async {
    final row =
        await _db.preferencesDao.getEntry(_deviceScope, _activeSessionKey);
    if (row != null) return null;
    if (!AppEnv.isFirebaseConfigured) return null;

    final ready = await _firebaseRuntime.ensureInitialized();
    final fbUser = ready ? _auth?.currentUser : null;
    if (fbUser == null) return null;

    final user = _mapFirebaseUser(fbUser);
    await _saveSessionUser(user);
    return user;
  }

  Future<void> _saveSessionUser(AuthUserModel? user) async {
    if (user == null) {
      await _db.preferencesDao.upsertEntry(
        scope: _deviceScope,
        key: _activeSessionKey,
        valueJson: jsonEncode(null),
      );
      return;
    }
    await _db.preferencesDao.upsertEntry(
      scope: _deviceScope,
      key: _activeSessionKey,
      valueJson: jsonEncode(user.toJson()),
    );
  }

  Future<UserPermissionsConsent?> getStoredConsent() async {
    final row = await _db.preferencesDao.getEntry(_deviceScope, _consentKey);
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.valueJson);
      if (decoded is Map<String, dynamic>) {
        return UserPermissionsConsent.fromJson(decoded);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> saveConsent(
    UserPermissionsConsent consent, {
    String? accountId,
  }) async {
    await _db.preferencesDao.upsertEntry(
      scope: _deviceScope,
      key: _consentKey,
      valueJson: jsonEncode(consent.toJson()),
    );
    await _firebaseRuntime.updateTelemetryConsent(consent.telemetryAccepted);

    if (accountId != null && accountId != 'guest') {
      await _outbox.enqueueUpsert(
        accountId: accountId,
        aggregateType: 'profile',
        aggregateId: accountId,
        collectionPath: 'users',
        documentId: accountId,
        payload: {'permissions': consent.toJson()},
      );
    }
  }

  Future<Result<AuthUserModel>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cleanEmail = InputSanitizer.sanitizeEmail(email);
    if (cleanEmail.isEmpty || password.isEmpty) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.validation,
          message: 'Preencha o e-mail e a senha.',
        ),
      );
    }

    final ready = await _firebaseRuntime.ensureInitialized();
    final auth = _auth;
    if (!ready || auth == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.offline,
          message: 'Firebase ainda não configurado neste ambiente.',
        ),
      );
    }

    try {
      final cred = await auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final fbUser = cred.user;
      if (fbUser == null) {
        return const Failure(
          AppFailure(
            kind: AppFailureKind.unknown,
            message: 'Não foi possível concluir o login.',
          ),
        );
      }
      final user = _mapFirebaseUser(fbUser);
      await _saveSessionUser(user);
      await _firebaseRuntime.trackEvent('login', parameters: {'method': 'password'});
      return Success(user);
    } on fb.FirebaseAuthException catch (e) {
      return Failure(_translateAuthException(e));
    } catch (e) {
      AppLogger.warn('Auth', 'Falha inesperada no login', error: e);
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unknown,
          message: 'Não foi possível autenticar agora.',
        ),
      );
    }
  }

  Future<Result<AuthUserModel>> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = InputSanitizer.sanitizePlainText(name, maxLength: 100);
    final cleanEmail = InputSanitizer.sanitizeEmail(email);
    final pwdError = InputSanitizer.validatePasswordStrength(password);
    if (cleanName.isEmpty || cleanEmail.isEmpty || pwdError != null) {
      return Failure(
        AppFailure(
          kind: AppFailureKind.validation,
          message: pwdError ?? 'Preencha nome, e-mail e senha.',
        ),
      );
    }

    final ready = await _firebaseRuntime.ensureInitialized();
    final auth = _auth;
    if (!ready || auth == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.offline,
          message: 'Firebase ainda não configurado neste ambiente.',
        ),
      );
    }

    try {
      final cred = await auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final fbUser = cred.user;
      if (fbUser == null) {
        return const Failure(
          AppFailure(
            kind: AppFailureKind.unknown,
            message: 'Não foi possível criar a conta.',
          ),
        );
      }
      await fbUser.updateDisplayName(cleanName);
      unawaited(_sendVerificationEmail(auth, fbUser));
      final user = _mapFirebaseUser(fbUser, fallbackName: cleanName);
      await _saveSessionUser(user);
      await _outbox.enqueueUpsert(
        accountId: user.uid,
        aggregateType: 'profile',
        aggregateId: user.uid,
        collectionPath: 'users',
        documentId: user.uid,
        payload: CompleteUserRecord(
          user: user,
          permissions: await getStoredConsent(),
          activeLocation: null,
          onboardingCompleted: false,
        ).toFirestoreUserPayload(),
      );
      await _firebaseRuntime.trackEvent('sign_up', parameters: {'method': 'password'});
      return Success(user);
    } on fb.FirebaseAuthException catch (e) {
      return Failure(_translateAuthException(e));
    } catch (_) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unknown,
          message: 'Não foi possível concluir o cadastro.',
        ),
      );
    }
  }

  /// Se o envio falhar, o cadastro continua valendo.
  Future<void> _sendVerificationEmail(fb.FirebaseAuth auth, fb.User user) async {
    try {
      await auth.setLanguageCode('pt-BR');
      await user.sendEmailVerification();
    } catch (e) {
      AppLogger.warn('Auth', 'Falha ao enviar verificação de e-mail', error: e);
    }
  }

  Future<String?> _requestGoogleIdToken() async {
    if (!_googleInitialized) {
      await GoogleSignIn.instance.initialize(
        serverClientId: AppEnv.googleServerClientId.isNotEmpty
            ? AppEnv.googleServerClientId
            : null,
      );
      _googleInitialized = true;
    }
    final googleAccount = await GoogleSignIn.instance.authenticate();
    return googleAccount.authentication.idToken;
  }

  Future<Result<AuthUserModel>> signInWithGoogle() async {
    final ready = await _firebaseRuntime.ensureInitialized();
    final auth = _auth;
    if (!ready || auth == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.offline,
          message: 'Firebase ainda não configurado neste ambiente.',
        ),
      );
    }

    try {
      final idToken = await _requestGoogleIdToken();
      if (idToken == null || idToken.isEmpty) {
        return const Failure(
          AppFailure(
            kind: AppFailureKind.unauthorized,
            message: 'Token Google inválido ou não retornado.',
          ),
        );
      }
      final credential = fb.GoogleAuthProvider.credential(idToken: idToken);
      final userCred = await auth.signInWithCredential(credential);
      final fbUser = userCred.user;
      if (fbUser == null) {
        return const Failure(
          AppFailure(
            kind: AppFailureKind.unknown,
            message: 'Não foi possível concluir login com Google.',
          ),
        );
      }
      final user = _mapFirebaseUser(fbUser);
      await _saveSessionUser(user);
      await _firebaseRuntime.trackEvent('login', parameters: {'method': 'google'});
      return Success(user);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const Failure(
          AppFailure(
            kind: AppFailureKind.validation,
            message: 'Login com Google cancelado.',
          ),
        );
      }
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unauthorized,
          message: 'Falha ao autenticar com o Google.',
        ),
      );
    } on fb.FirebaseAuthException catch (e) {
      return Failure(_translateAuthException(e));
    } catch (_) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unknown,
          message: 'Não foi possível autenticar com o Google.',
        ),
      );
    }
  }

  Future<Result<void>> sendPasswordReset(String email) async {
    final cleanEmail = InputSanitizer.sanitizeEmail(email);
    if (cleanEmail.isEmpty) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.validation,
          message: 'Informe o e-mail da sua conta.',
        ),
      );
    }
    final ready = await _firebaseRuntime.ensureInitialized();
    final auth = _auth;
    if (!ready || auth == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.offline,
          message: 'Firebase ainda não configurado neste ambiente.',
        ),
      );
    }
    try {
      await auth.sendPasswordResetEmail(email: cleanEmail);
      return const Success(null);
    } on fb.FirebaseAuthException catch (e) {
      // Nao revela se existe conta com este e-mail.
      if (e.code == 'user-not-found') return const Success(null);
      return Failure(_translateAuthException(e));
    }
  }

  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (currentPassword.isEmpty) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.validation,
          message: 'Digite sua senha atual para confirmar.',
        ),
      );
    }
    final pwdError = InputSanitizer.validatePasswordStrength(newPassword.trim());
    if (pwdError != null) {
      return Failure(
        AppFailure(kind: AppFailureKind.validation, message: pwdError),
      );
    }

    final ready = await _firebaseRuntime.ensureInitialized();
    final fbUser = _auth?.currentUser;
    final email = fbUser?.email;
    if (!ready || fbUser == null || email == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unauthorized,
          message: 'Sessão expirada. Entre novamente para atualizar a senha.',
        ),
      );
    }

    try {
      final credential = fb.EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await fbUser.reauthenticateWithCredential(credential);
      await fbUser.updatePassword(newPassword.trim());
      return const Success(null);
    } on fb.FirebaseAuthException catch (e) {
      return Failure(_translateAuthException(e));
    } catch (_) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unknown,
          message: 'Não foi possível alterar a senha agora.',
        ),
      );
    }
  }

  Future<Result<void>> requestLoginEmailChange({
    required String currentPassword,
    required String newEmail,
  }) async {
    final cleanEmail = InputSanitizer.sanitizeEmail(newEmail);
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.validation,
          message: 'Informe um endereço de e-mail válido.',
        ),
      );
    }
    if (currentPassword.isEmpty) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.validation,
          message: 'Digite sua senha atual para confirmar a troca de e-mail.',
        ),
      );
    }

    final ready = await _firebaseRuntime.ensureInitialized();
    final fbUser = _auth?.currentUser;
    final currentEmail = fbUser?.email;
    if (!ready || fbUser == null || currentEmail == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unauthorized,
          message: 'Sessão expirada. Entre novamente para atualizar o e-mail.',
        ),
      );
    }
    if (cleanEmail == currentEmail.toLowerCase()) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.validation,
          message: 'Informe um e-mail diferente do atual.',
        ),
      );
    }

    try {
      final credential = fb.EmailAuthProvider.credential(
        email: currentEmail,
        password: currentPassword,
      );
      await fbUser.reauthenticateWithCredential(credential);
      await fbUser.verifyBeforeUpdateEmail(cleanEmail);
      return const Success(null);
    } on fb.FirebaseAuthException catch (e) {
      return Failure(_translateAuthException(e));
    } catch (_) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unknown,
          message: 'Não foi possível solicitar a troca de e-mail.',
        ),
      );
    }
  }

  Future<Result<AuthUserModel>> updateProfile({
    required AuthUserModel current,
    String? name,
    String? roleLabel,
    String? phone,
    String? customPhotoUrl,
    bool removePhoto = false,
  }) async {
    if (customPhotoUrl != null &&
        !InputSanitizer.isValidPhotoField(customPhotoUrl)) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.validation,
          message: 'Foto fora do formato permitido (JPEG <= 60 KB ou HTTPS).',
        ),
      );
    }

    final safeName = name != null
        ? InputSanitizer.sanitizePlainText(name, maxLength: 100)
        : current.name;
    final nextUser = current.copyWith(
      name: safeName.isNotEmpty ? safeName : current.name,
      roleLabel: roleLabel != null
          ? InputSanitizer.sanitizePlainText(roleLabel, maxLength: 80)
          : current.roleLabel,
      phone: phone != null ? InputSanitizer.sanitizePhone(phone) : current.phone,
      customPhotoUrl: removePhoto ? null : customPhotoUrl,
      clearCustomPhoto: removePhoto,
      clearPhotoUrl: removePhoto,
      photoUrl: removePhoto ? null : (customPhotoUrl ?? current.photoUrl),
      photoRemoved: removePhoto ? true : (customPhotoUrl != null ? false : current.photoRemoved),
    );

    await _saveSessionUser(nextUser);
    await _outbox.enqueueUpsert(
      accountId: nextUser.uid,
      aggregateType: 'profile',
      aggregateId: nextUser.uid,
      collectionPath: 'users',
      documentId: nextUser.uid,
      payload: nextUser.toFirestoreProfilePayload(),
    );

    return Success(nextUser);
  }

  Future<Result<AuthUserModel?>> pullProfileFromRemote(
    AuthUserModel local, {
    bool forceOnlineAttempt = false,
  }) async {
    if (!forceOnlineAttempt && !_isOnline()) return Success(local);
    final res = await _remoteSync.fetchDocument(
      collectionPath: 'users',
      documentId: local.uid,
    );
    if (res is Failure<Map<String, dynamic>?>) return Failure(res.error);
    final data = (res as Success<Map<String, dynamic>?>).value;
    if (data == null) return Success(local);

    // O `uid` vem sempre do login, nunca do conteudo do documento.
    final merged = AuthUserModel.fromJson({...data, 'uid': local.uid});
    await _saveSessionUser(merged);
    return Success(merged);
  }

  /// `true` se a sessao deixou de valer no servidor: conta desativada ou
  /// apagada, ou senha trocada em outro aparelho. Sem internet, nao conclui nada.
  Future<bool> isSessionRevoked(String uid) async {
    if (!_isOnline() || !await _firebaseRuntime.ensureInitialized()) {
      return false;
    }
    final auth = _auth;
    if (auth == null) return false;
    final fbUser = auth.currentUser;
    if (fbUser == null || fbUser.uid != uid) return true;
    try {
      await fbUser.reload();
      return false;
    } on fb.FirebaseAuthException catch (e) {
      return const {
        'user-disabled',
        'user-not-found',
        'user-token-expired',
        'user-token-revoked',
        'invalid-user-token',
      }.contains(e.code);
    } catch (_) {
      return false;
    }
  }

  /// Logout seguro respeitando pendencias da outbox (decisao Q6).
  Future<void> signOut({
    required String accountId,
    required LogoutPendingAction pendingAction,
  }) async {
    if (pendingAction == LogoutPendingAction.syncNow) {
      await _outbox.drainPending(force: true);
    } else if (pendingAction == LogoutPendingAction.discardPending) {
      await _outbox.discardPendingForAccount(accountId);
    }

    await _clearAccountVisibleLocalCache(accountId);
    await _saveSessionUser(null);

    try {
      await _firebaseRuntime.ensureInitialized();
      await _auth?.signOut();
      if (_googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (e) {
      AppLogger.warn('Auth', 'Falha ao encerrar sessão remota', error: e);
    }
    await _firebaseRuntime.clearFirestoreCache();
  }

  /// Agenda a exclusao da conta (LGPD + Google Play — Q8) e sai dela.
  /// Nada e apagado da nuvem aqui: a pessoa pode recuperar dentro do prazo.
  Future<Result<void>> requestAccountDeletion({
    required String accountId,
    String? currentPasswordForReauth,
  }) async {
    final ready = await _firebaseRuntime.ensureInitialized();
    final fbUser = _auth?.currentUser;
    if (!ready || fbUser == null || fbUser.uid != accountId) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unauthorized,
          message: 'Faça login novamente para excluir a conta.',
        ),
      );
    }

    try {
      final email = fbUser.email;
      final password = currentPasswordForReauth ?? '';
      final fb.AuthCredential credential;
      if (password.isNotEmpty && email != null) {
        credential = fb.EmailAuthProvider.credential(
          email: email,
          password: password,
        );
      } else {
        credential = fb.GoogleAuthProvider.credential(
          idToken: await _requestGoogleIdToken(),
        );
      }
      await fbUser.reauthenticateWithCredential(credential);
    } on fb.FirebaseAuthException catch (e) {
      if (e.code == 'user-mismatch') {
        return const Failure(
          AppFailure(
            kind: AppFailureKind.validation,
            message: 'Escolha a mesma conta Google deste perfil.',
          ),
        );
      }
      return Failure(_translateAuthException(e));
    } catch (_) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unauthorized,
          message: 'Não foi possível confirmar sua identidade.',
        ),
      );
    }

    final requested = await _remoteSync.requestAccountDeletion(uid: accountId);
    if (requested is Failure<void>) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.offline,
          message: 'Não foi possível registrar o pedido. Sua conta continua '
              'ativa. Confira a internet e tente de novo.',
        ),
      );
    }

    // Envia o que falta para que nada se perca se a pessoa recuperar a conta.
    await signOut(
      accountId: accountId,
      pendingAction: LogoutPendingAction.syncNow,
    );
    return const Success(null);
  }

  Future<Result<void>> recoverAccount(String accountId) =>
      _remoteSync.cancelAccountDeletion(uid: accountId);

  /// Quando a conta sera apagada, ou `null` se nao houver pedido.
  Future<Result<DateTime?>> fetchPendingDeletionDate(String accountId) async {
    final res = await _remoteSync.fetchAccountDeletionRequest(uid: accountId);
    if (res is Success<DateTime?>) {
      return Success(res.value?.add(const Duration(days: accountRecoveryDays)));
    }
    return res;
  }

  Future<void> _clearAccountVisibleLocalCache(String accountId) async {
    await _db.locationsDao.deleteAccountLocations(accountId);
    await _db.weatherDao.deleteAccountSnapshots(accountId);
    await _db.alertsDao.deleteAccountActions(accountId);
    await _db.rainReportsDao.deleteAccountReports(accountId);
    await _db.preferencesDao.deleteScope('account:$accountId');
    await _db.syncStateDao.deleteAccountState(accountId);
    await _db.geoCacheDao.clearPostalEntries();
    await _outbox.discardFinishedForAccount(accountId);
  }

  AuthUserModel _mapFirebaseUser(fb.User fbUser, {String? fallbackName}) {
    final isGoogle = fbUser.providerData.any(
      (p) => p.providerId == 'google.com',
    );
    final email = fbUser.email ?? '';
    final name = (fbUser.displayName?.trim().isNotEmpty == true)
        ? fbUser.displayName!.trim()
        : (fallbackName ??
            (email.contains('@')
                ? email.split('@').first.replaceAll(RegExp(r'[._-]'), ' ')
                : 'Produtor Rural'));

    return AuthUserModel(
      uid: fbUser.uid,
      name: name,
      email: email,
      photoUrl: fbUser.photoURL,
      provider: isGoogle ? AuthProviderKind.google : AuthProviderKind.password,
    );
  }

  AppFailure _translateAuthException(fb.FirebaseAuthException e) {
    final message = switch (e.code) {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' =>
        'E-mail ou senha incorretos. Verifique seus dados ou crie uma conta.',
      'email-already-in-use' =>
        'Este e-mail já está cadastrado. Entre com sua senha ou Google.',
      'weak-password' => 'Escolha uma senha mais forte.',
      'invalid-email' => 'Informe um endereço de e-mail válido.',
      'network-request-failed' =>
        'Falha de conexão com o servidor de autenticação.',
      'too-many-requests' =>
        'Muitas tentativas seguidas. Aguarde alguns instantes.',
      'requires-recent-login' =>
        'Por segurança, saia e entre novamente antes de concluir esta ação.',
      _ => 'Não foi possível autenticar (${e.code}).',
    };
    return AppFailure(
      kind: e.code == 'network-request-failed'
          ? AppFailureKind.offline
          : (e.code == 'too-many-requests'
              ? AppFailureKind.rateLimited
              : AppFailureKind.unauthorized),
      message: message,
    );
  }
}
