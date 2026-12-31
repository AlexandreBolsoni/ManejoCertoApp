import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/home_widget/home_widget_bridge.dart';
import '../../../core/utils/result.dart';
import '../../../data/data_providers.dart';
import '../../../data/local/database_providers.dart';
import '../../../data/models/auth_models.dart';
import '../../../data/sync/outbox_sync_coordinator.dart';

enum AuthFormMode {
  login,
  register,
  reset,
}

enum AuthLoadStatus {
  hydrating,
  ready,
  submitting,
}

@immutable
class AuthSessionState {
  const AuthSessionState({
    required this.status,
    this.user,
    this.permissions,
    this.lastSyncedAtUtc,
    this.isFromOfflineCache = false,
    this.errorMessage,
    this.successMessage,
    this.pendingDeletionAtUtc,
  });

  final AuthLoadStatus status;
  final AuthUserModel? user;
  final UserPermissionsConsent? permissions;
  final DateTime? lastSyncedAtUtc;
  final bool isFromOfflineCache;
  final String? errorMessage;
  final String? successMessage;

  /// Quando a conta sera apagada, se ela foi excluida e ainda esta no prazo.
  final DateTime? pendingDeletionAtUtc;

  bool get isAuthenticated => user != null;
  bool get isLoading => status == AuthLoadStatus.hydrating;
  bool get isBusy => status == AuthLoadStatus.submitting;
  bool get hasAcceptedPermissions => permissions != null;

  AuthSessionState copyWith({
    AuthLoadStatus? status,
    AuthUserModel? user,
    bool clearUser = false,
    UserPermissionsConsent? permissions,
    DateTime? lastSyncedAtUtc,
    bool? isFromOfflineCache,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
    DateTime? pendingDeletionAtUtc,
    bool clearPendingDeletion = false,
  }) {
    return AuthSessionState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      permissions: permissions ?? this.permissions,
      lastSyncedAtUtc: lastSyncedAtUtc ?? this.lastSyncedAtUtc,
      isFromOfflineCache: isFromOfflineCache ?? this.isFromOfflineCache,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
      pendingDeletionAtUtc: clearUser || clearPendingDeletion
          ? null
          : (pendingDeletionAtUtc ?? this.pendingDeletionAtUtc),
    );
  }
}

/// Controller reativo da sessao de conta, perfil, consentimentos, logout (Q6)
/// e exclusao de conta in-app (Q8).
class AuthSessionNotifier extends Notifier<AuthSessionState> {
  static const Duration _deletionCheckInterval = Duration(hours: 1);
  ({String uid, DateTime at})? _lastDeletionCheck;

  @override
  AuthSessionState build() {
    unawaited(_hydrate());
    return const AuthSessionState(status: AuthLoadStatus.hydrating);
  }

  Future<({AuthUserModel user, bool profileSynced})> _syncAccountFromCloud(
    AuthUserModel user, {
    required bool forceOnlineAttempt,
  }) async {
    final authRepo = ref.read(authRepositoryProvider);
    final locationsRepo = ref.read(locationsRepositoryProvider);
    final prefsRepo = ref.read(accountPreferencesRepositoryProvider);

    final results = await Future.wait([
      authRepo.pullProfileFromRemote(
        user,
        forceOnlineAttempt: forceOnlineAttempt,
      ),
      locationsRepo.pullFromRemote(
        user.uid,
        forceOnlineAttempt: forceOnlineAttempt,
      ),
      prefsRepo.pullAndHydrate(
        user.uid,
        forceOnlineAttempt: forceOnlineAttempt,
      ),
    ]);

    final profileRes = results.first as Result<AuthUserModel?>;
    if (profileRes is Success<AuthUserModel?> && profileRes.value != null) {
      return (user: profileRes.value!, profileSynced: true);
    }
    return (user: user, profileSynced: false);
  }

  Future<void> _hydrate() async {
    final repo = ref.read(authRepositoryProvider);
    final db = ref.read(appDatabaseProvider);
    var cachedUser = await repo.getCachedSessionUser();
    cachedUser ??= await repo.restoreSessionFromFirebaseIfAllowed();
    final consent = await repo.getStoredConsent();

    DateTime? lastSync;
    if (cachedUser != null) {
      final syncState = await db.syncStateDao.getState(
        accountId: cachedUser.uid,
        aggregateKey: 'profile',
      );
      lastSync = syncState?.lastSuccessAtUtc;
    }

    if (!ref.mounted) return;
    state = AuthSessionState(
      status: AuthLoadStatus.ready,
      user: cachedUser,
      permissions: consent,
      lastSyncedAtUtc: lastSync,
      isFromOfflineCache: cachedUser != null,
    );

    if (cachedUser != null) {
      unawaited(refreshPendingDeletion(force: true));
      final activeUid = cachedUser.uid;
      final synced = await _syncAccountFromCloud(
        cachedUser,
        forceOnlineAttempt: true,
      );
      if (!ref.mounted || state.user?.uid != activeUid) return;
      if (synced.profileSynced) {
        state = state.copyWith(
          user: synced.user,
          lastSyncedAtUtc: DateTime.now().toUtc(),
          isFromOfflineCache: false,
        );
      }
    }
  }

  void clearFeedback() {
    if (state.errorMessage == null && state.successMessage == null) return;
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  Future<bool> signInWithEmail(String email, String password) async {
    state = state.copyWith(
      status: AuthLoadStatus.submitting,
      clearError: true,
      clearSuccess: true,
    );
    final res = await ref
        .read(authRepositoryProvider)
        .signInWithEmail(email: email, password: password);
    if (!ref.mounted) return false;

    if (res is Success<AuthUserModel>) {
      final synced = await _syncAccountFromCloud(
        res.value,
        forceOnlineAttempt: true,
      );
      if (!ref.mounted) return true;
      final now = DateTime.now().toUtc();
      state = state.copyWith(
        status: AuthLoadStatus.ready,
        user: synced.user,
        lastSyncedAtUtc: now,
        isFromOfflineCache: !synced.profileSynced,
        successMessage: 'Bem-vindo(a), ${synced.user.name}!',
      );
      unawaited(refreshPendingDeletion(force: true));
      return true;
    }

    final failure = (res as Failure<AuthUserModel>).error;
    state = state.copyWith(
      status: AuthLoadStatus.ready,
      errorMessage: failure.message,
    );
    return false;
  }

  Future<bool> registerWithEmail({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    if (password != confirmPassword) {
      state = state.copyWith(
        errorMessage:
            'As senhas não conferem. Digite a mesma senha nos dois campos.',
        clearSuccess: true,
      );
      return false;
    }

    state = state.copyWith(
      status: AuthLoadStatus.submitting,
      clearError: true,
      clearSuccess: true,
    );
    final res = await ref.read(authRepositoryProvider).registerWithEmail(
          name: name,
          email: email,
          password: password,
        );
    if (!ref.mounted) return false;

    if (res is Success<AuthUserModel>) {
      state = state.copyWith(
        status: AuthLoadStatus.ready,
        user: res.value,
        lastSyncedAtUtc: DateTime.now().toUtc(),
        isFromOfflineCache: false,
        successMessage:
            'Conta criada! Configure seu CEP e localização no mapa.',
      );
      return true;
    }

    final failure = (res as Failure<AuthUserModel>).error;
    state = state.copyWith(
      status: AuthLoadStatus.ready,
      errorMessage: failure.message,
    );
    return false;
  }

  Future<bool> signInWithGoogle() async {
    state = state.copyWith(
      status: AuthLoadStatus.submitting,
      clearError: true,
      clearSuccess: true,
    );
    final res = await ref.read(authRepositoryProvider).signInWithGoogle();
    if (!ref.mounted) return false;

    if (res is Success<AuthUserModel>) {
      final synced = await _syncAccountFromCloud(
        res.value,
        forceOnlineAttempt: true,
      );
      if (!ref.mounted) return true;
      state = state.copyWith(
        status: AuthLoadStatus.ready,
        user: synced.user,
        lastSyncedAtUtc: DateTime.now().toUtc(),
        isFromOfflineCache: !synced.profileSynced,
        successMessage: 'Conectado com Google como ${synced.user.name}!',
      );
      unawaited(refreshPendingDeletion(force: true));
      return true;
    }

    final failure = (res as Failure<AuthUserModel>).error;
    state = state.copyWith(
      status: AuthLoadStatus.ready,
      errorMessage: failure.message,
    );
    return false;
  }

  Future<bool> sendPasswordReset(String email) async {
    state = state.copyWith(
      status: AuthLoadStatus.submitting,
      clearError: true,
      clearSuccess: true,
    );
    final res = await ref.read(authRepositoryProvider).sendPasswordReset(email);
    if (!ref.mounted) return false;

    if (res is Success<void>) {
      state = state.copyWith(
        status: AuthLoadStatus.ready,
        successMessage:
            'Se houver uma conta com este e-mail, você receberá um link para redefinir a senha.',
      );
      return true;
    }

    state = state.copyWith(
      status: AuthLoadStatus.ready,
      errorMessage: (res as Failure<void>).error.message,
    );
    return false;
  }

  Future<Result<AuthUserModel>> updateProfile({
    String? name,
    String? roleLabel,
    String? phone,
    String? customPhotoUrl,
    bool removePhoto = false,
  }) async {
    final current = state.user;
    if (current == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unauthorized,
          message: 'Faça login para editar seu perfil.',
        ),
      );
    }

    state = state.copyWith(status: AuthLoadStatus.submitting, clearError: true);
    final res = await ref.read(authRepositoryProvider).updateProfile(
          current: current,
          name: name,
          roleLabel: roleLabel,
          phone: phone,
          customPhotoUrl: customPhotoUrl,
          removePhoto: removePhoto,
        );
    if (!ref.mounted) return res;

    if (res is Success<AuthUserModel>) {
      state = state.copyWith(
        status: AuthLoadStatus.ready,
        user: res.value,
        isFromOfflineCache: true,
        successMessage: 'Perfil salvo neste aparelho · aguardando sincronização.',
      );
    } else {
      state = state.copyWith(
        status: AuthLoadStatus.ready,
        errorMessage: (res as Failure<AuthUserModel>).error.message,
      );
    }
    return res;
  }

  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (newPassword != confirmPassword) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.validation,
          message: 'As novas senhas digitadas não coincidem.',
        ),
      );
    }
    state = state.copyWith(status: AuthLoadStatus.submitting, clearError: true);
    final res = await ref.read(authRepositoryProvider).changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        );
    if (!ref.mounted) return res;
    state = state.copyWith(
      status: AuthLoadStatus.ready,
      successMessage:
          res is Success<void> ? 'Senha alterada com sucesso.' : null,
      errorMessage: res is Failure<void> ? res.error.message : null,
    );
    return res;
  }

  Future<Result<void>> requestLoginEmailChange({
    required String currentPassword,
    required String newEmail,
  }) async {
    state = state.copyWith(status: AuthLoadStatus.submitting, clearError: true);
    final res = await ref.read(authRepositoryProvider).requestLoginEmailChange(
          currentPassword: currentPassword,
          newEmail: newEmail,
        );
    if (!ref.mounted) return res;
    state = state.copyWith(
      status: AuthLoadStatus.ready,
      successMessage: res is Success<void>
          ? 'Enviamos uma confirmação para $newEmail. Ao confirmar, seu novo login entra em vigor.'
          : null,
      errorMessage: res is Failure<void> ? res.error.message : null,
    );
    return res;
  }

  Future<void> savePermissions(UserPermissionsConsent consent) async {
    await ref.read(authRepositoryProvider).saveConsent(
          consent,
          accountId: state.user?.uid,
        );
    if (!ref.mounted) return;
    state = state.copyWith(permissions: consent);
  }

  Future<int> countPendingOutbox() async {
    final uid = state.user?.uid;
    if (uid == null) return 0;
    return ref.read(outboxSyncCoordinatorProvider).countPendingForAccount(uid);
  }

  Future<void> signOut(LogoutPendingAction action) async {
    final uid = state.user?.uid;
    if (uid == null) return;
    state = state.copyWith(status: AuthLoadStatus.submitting, clearError: true);
    await ref
        .read(authRepositoryProvider)
        .signOut(accountId: uid, pendingAction: action);
    await ref.read(homeWidgetBridgeProvider).clearOnLogout();
    if (!ref.mounted) return;
    state = state.copyWith(
      status: AuthLoadStatus.ready,
      clearUser: true,
      isFromOfflineCache: false,
      successMessage: 'Sessão encerrada com segurança.',
    );
  }

  Future<void> _endRevokedSession(String uid) async {
    if (!ref.mounted || state.user?.uid != uid) return;
    await signOut(LogoutPendingAction.keepPendingForUid);
    if (!ref.mounted || state.user != null) return;
    state = state.copyWith(
      clearSuccess: true,
      errorMessage: 'Sua sessão foi encerrada por segurança. Entre de novo.',
    );
  }

  /// Confere se a sessao ainda vale e se a conta foi excluida, inclusive em
  /// outro aparelho ou no site. No maximo uma leitura por hora, para poupar a
  /// cota do Firestore.
  Future<void> refreshPendingDeletion({bool force = false}) async {
    final uid = state.user?.uid;
    if (uid == null) return;
    final last = _lastDeletionCheck;
    final now = DateTime.now();
    if (!force &&
        last != null &&
        last.uid == uid &&
        now.difference(last.at) < _deletionCheckInterval) {
      return;
    }

    final Result<DateTime?> res;
    try {
      final repo = ref.read(authRepositoryProvider);
      if (await repo.isSessionRevoked(uid)) {
        await _endRevokedSession(uid);
        return;
      }
      res = await repo.fetchPendingDeletionDate(uid);
    } catch (_) {
      return;
    }
    if (!ref.mounted || state.user?.uid != uid) return;
    // Sem internet: mantem o que ja se sabe e confere na proxima vez.
    if (res is! Success<DateTime?>) return;
    _lastDeletionCheck = (uid: uid, at: now);
    state = state.copyWith(
      pendingDeletionAtUtc: res.value,
      clearPendingDeletion: res.value == null,
    );
  }

  Future<Result<void>> recoverAccount() async {
    final uid = state.user?.uid;
    if (uid == null) return const Success(null);
    final res = await ref.read(authRepositoryProvider).recoverAccount(uid);
    if (ref.mounted && state.user?.uid == uid && res is Success<void>) {
      state = state.copyWith(
        clearPendingDeletion: true,
        successMessage: 'Conta recuperada. A exclusão foi cancelada.',
      );
    }
    return res;
  }

  Future<Result<void>> requestAccountDeletion({
    String? currentPasswordForReauth,
  }) async {
    final uid = state.user?.uid;
    if (uid == null) {
      return const Failure(
        AppFailure(
          kind: AppFailureKind.unauthorized,
          message: 'Nenhuma conta conectada para excluir.',
        ),
      );
    }

    state = state.copyWith(
      status: AuthLoadStatus.submitting,
      clearError: true,
      clearSuccess: true,
    );
    final res = await ref.read(authRepositoryProvider).requestAccountDeletion(
          accountId: uid,
          currentPasswordForReauth: currentPasswordForReauth,
        );
    if (!ref.mounted) return res;

    if (res is Success<void>) {
      await ref.read(homeWidgetBridgeProvider).clearOnLogout();
      if (!ref.mounted) return res;
      state = state.copyWith(
        status: AuthLoadStatus.ready,
        clearUser: true,
        isFromOfflineCache: false,
        successMessage:
            'Conta excluída. Para recuperar, entre de novo em até 15 dias.',
      );
    } else {
      state = state.copyWith(
        status: AuthLoadStatus.ready,
        errorMessage: (res as Failure<void>).error.message,
      );
    }
    return res;
  }
}

final authSessionProvider =
    NotifierProvider<AuthSessionNotifier, AuthSessionState>(
  AuthSessionNotifier.new,
);
