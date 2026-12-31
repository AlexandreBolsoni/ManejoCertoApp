import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_env.dart';
import '../utils/app_logger.dart';

/// Inicializador seguro do Firebase (Auth, Firestore, App Check, Analytics opt-in).
///
/// Nenhuma chave/segredo e hardcoded no binario: todas as opcoes publicas vem
/// via `--dart-define-from-file` (`AppEnv`). Em ambientes sem configuracao ou
/// em testes unitarios, opera silenciosamente em modo local/offline.
class FirebaseRuntime {
  FirebaseRuntime({
    this.isTelemetryAllowed,
  });

  /// Callback avaliado em tempo real para respeitar `telemetryAccepted` (§4.10/Q8).
  final bool Function()? isTelemetryAllowed;

  bool _initialized = false;
  bool _appCheckActivated = false;
  FirebaseApp? _app;
  FirebaseAnalytics? _analytics;

  bool get isReady => _initialized && _app != null;
  FirebaseApp? get app => _app;

  Future<bool> ensureInitialized() async {
    if (_initialized) return _app != null;
    if (!AppEnv.isFirebaseConfigured) {
      _initialized = true;
      AppLogger.debug(
        'FirebaseRuntime',
        'Firebase nao configurado via --dart-define; mantendo modo offline.',
      );
      return false;
    }

    try {
      if (Firebase.apps.isNotEmpty) {
        _app = Firebase.app();
      } else {
        _app = await Firebase.initializeApp(
          options: FirebaseOptions(
            apiKey: AppEnv.firebaseApiKey,
            appId: AppEnv.firebaseAppId,
            messagingSenderId: AppEnv.firebaseMessagingSenderId,
            projectId: AppEnv.firebaseProjectId,
            authDomain: AppEnv.firebaseAuthDomain.isNotEmpty
                ? AppEnv.firebaseAuthDomain
                : null,
            storageBucket: AppEnv.firebaseStorageBucket.isNotEmpty
                ? AppEnv.firebaseStorageBucket
                : null,
            measurementId: AppEnv.firebaseMeasurementId.isNotEmpty
                ? AppEnv.firebaseMeasurementId
                : null,
          ),
        );
      }

      _initialized = true;
      await _activateAppCheckSafely();
      _analytics = FirebaseAnalytics.instanceFor(app: _app!);
      await _analytics?.setAnalyticsCollectionEnabled(
        isTelemetryAllowed?.call() ?? false,
      );
      return true;
    } catch (error) {
      _initialized = true;
      AppLogger.warn(
        'FirebaseRuntime',
        'Falha ao inicializar Firebase; seguindo em modo offline.',
        error: error,
      );
      return false;
    }
  }

  /// `uid` da conta conectada no Firebase, ou `null` sem login ou sem Firebase.
  Future<String?> signedInUid() async {
    final ready = await ensureInitialized();
    final app = _app;
    if (!ready || app == null) return null;
    return FirebaseAuth.instanceFor(app: app).currentUser?.uid;
  }

  /// Apaga a copia offline que o Firestore guarda no aparelho.
  Future<void> clearFirestoreCache() async {
    final app = _app;
    if (app == null) return;
    try {
      final db = FirebaseFirestore.instanceFor(app: app);
      await db.terminate();
      await db.clearPersistence();
    } catch (error) {
      AppLogger.warn(
        'FirebaseRuntime',
        'Falha ao limpar o cache do Firestore.',
        error: error,
      );
    }
  }

  Future<void> _activateAppCheckSafely() async {
    if (_appCheckActivated || _app == null) return;
    try {
      await FirebaseAppCheck.instanceFor(app: _app!).activate(
        providerAndroid: kReleaseMode
            ? const AndroidPlayIntegrityProvider()
            : const AndroidDebugProvider(),
        providerApple: kReleaseMode
            ? const AppleAppAttestWithDeviceCheckFallbackProvider()
            : const AppleDebugProvider(),
      );
      _appCheckActivated = true;
    } catch (error) {
      AppLogger.warn(
        'FirebaseRuntime',
        'App Check nao ativado neste ambiente.',
        error: error,
      );
    }
  }

  /// Atualiza consentimento real de telemetria (opt-in LGPD).
  Future<void> updateTelemetryConsent(bool accepted) async {
    if (!isReady) return;
    try {
      await _analytics?.setAnalyticsCollectionEnabled(accepted);
    } catch (error) {
      AppLogger.warn(
        'FirebaseRuntime',
        'Falha ao atualizar consentimento Analytics.',
        error: error,
      );
    }
  }

  /// Registra evento apenas quando houver opt-in explicito (`telemetryAccepted`).
  Future<void> trackEvent(
    String name, {
    Map<String, Object>? parameters,
  }) async {
    if (!(isTelemetryAllowed?.call() ?? false)) return;
    if (!isReady) return;
    try {
      await _analytics?.logEvent(name: name, parameters: parameters);
    } catch (error) {
      AppLogger.warn(
        'FirebaseRuntime',
        'Evento de analytics ignorado.',
        error: error,
      );
    }
  }
}

final firebaseRuntimeProvider = Provider<FirebaseRuntime>((ref) {
  return FirebaseRuntime();
});
