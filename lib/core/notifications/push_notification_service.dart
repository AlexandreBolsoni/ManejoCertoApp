import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router/app_routes.dart';
import '../../data/models/account_models.dart';
import '../../data/models/weather_models.dart';
import '../agronomy/crop_models.dart';
import '../firebase/firebase_runtime.dart';
import '../home_widget/widget_deep_link.dart';
import '../utils/app_logger.dart';
import '../utils/input_sanitizer.dart';

/// Handler de background FCM (deve ser top-level entry point).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  AppLogger.debug(
    'PushService',
    'Mensagem FCM recebida em background (${message.messageId ?? 'sem-id'}).',
  );
}

/// Servico de notificacoes push **F11A** (FCM Android + APNs via FCM no iOS).
///
/// Regras:
/// - **Q5 x Q7:** zero Cloud Functions / zero Service Account no binario mobile.
/// - Canais Android por severidade (`mc_alerts_urgent`, `mc_alerts_attention`, `mc_alerts_general`).
/// - Allowlist estrita de rotas para deep links (`WidgetDeepLink.resolveRoute`).
/// - Deduplicacao por `alertId`/`messageId`.
/// - Silencioso/no-op quando Firebase nao esta configurado, em testes ou na web.
class PushNotificationService {
  PushNotificationService(
    this._firebaseRuntime, {
    FlutterLocalNotificationsPlugin? localNotifications,
  }) : _local = localNotifications ?? FlutterLocalNotificationsPlugin();

  static const String channelUrgentId = 'mc_alerts_urgent';
  static const String channelAttentionId = 'mc_alerts_attention';
  static const String channelWeatherId = 'mc_weather_updates';
  static const String channelManagementId = 'mc_management_windows';
  static const String channelGeneralId = 'mc_alerts_general';

  static const Set<String> _allowedRoutes = {
    AppRoutes.today,
    AppRoutes.radar,
    AppRoutes.locations,
    AppRoutes.market,
    AppRoutes.alerts,
    AppRoutes.sources,
  };

  final FirebaseRuntime _firebaseRuntime;
  final FlutterLocalNotificationsPlugin _local;

  final Set<String> _seenAlertIds = <String>{};
  final Map<String, DateTime> _lastCategoryDispatchUtc = <String, DateTime>{};
  final StreamController<String> _routeController =
      StreamController<String>.broadcast();
  StreamSubscription<RemoteMessage>? _fgSub;
  StreamSubscription<RemoteMessage>? _openSub;
  StreamSubscription<String>? _tokenSub;
  bool _initialized = false;
  bool _localChannelsReady = false;
  String? _activeUid;
  String _activeDeviceId = 'mobile-device';

  Stream<String> get openedRoutes => _routeController.stream;

  /// Resolve canal Android correspondente a severidade ou categoria da notificacao.
  static String resolveChannelId(String? severity) {
    final norm = (severity ?? '').trim().toLowerCase();
    if (norm == 'urgent' || norm == 'critical' || norm == 'grande perigo') {
      return channelUrgentId;
    }
    if (norm == 'attention' || norm == 'warning' || norm == 'perigo') {
      return channelAttentionId;
    }
    if (norm == 'weather' || norm == 'clima' || norm == 'chuva') {
      return channelWeatherId;
    }
    if (norm == 'management' || norm == 'manejo' || norm == 'irrigacao') {
      return channelManagementId;
    }
    return channelGeneralId;
  }

  /// Valida rotas recebidas via push contra a allowlist oficial.
  static String resolveSafeRoute(Map<String, dynamic> data) {
    final rawRoute = (data['route'] ?? '').toString().trim();
    if (_allowedRoutes.contains(rawRoute)) return rawRoute;

    final rawLink = (data['deepLink'] ?? '').toString().trim();
    if (rawLink.isNotEmpty) {
      final resolved = WidgetDeepLink.resolveRoute(Uri.tryParse(rawLink));
      if (resolved != null) return resolved;
    }
    return AppRoutes.alerts;
  }

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    final ready = await _firebaseRuntime.ensureInitialized();
    if (!ready || _firebaseRuntime.app == null) return;

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await _initLocalChannels();

      final messaging = FirebaseMessaging.instance;
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      _fgSub = FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      _openSub = FirebaseMessaging.onMessageOpenedApp.listen((msg) {
        _routeController.add(resolveSafeRoute(msg.data));
      });
      // Classic FCM token stream kept intentionally to match HTTP v1 `token` target.
      // ignore: deprecated_member_use
      _tokenSub = messaging.onTokenRefresh.listen((token) {
        final uid = _activeUid;
        if (uid != null && uid.isNotEmpty) {
          unawaited(_writeDeviceToken(uid: uid, token: token));
        }
      });

      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        _routeController.add(resolveSafeRoute(initial.data));
      }
      _initialized = true;
    } catch (error) {
      AppLogger.warn(
        'PushService',
        'Falha ao inicializar FCM/notificacoes locais.',
        error: error,
      );
    }
  }

  Future<void> requestPermissionAndSyncToken({
    required String uid,
    required String deviceId,
    required bool notificationsEnabled,
  }) async {
    _activeUid = uid;
    _activeDeviceId = InputSanitizer.sanitizeSafeId(deviceId, maxLength: 48);
    if (kIsWeb || !_firebaseRuntime.isReady || uid.isEmpty || uid == 'guest') {
      return;
    }
    try {
      await initialize();
      final messaging = FirebaseMessaging.instance;
      if (!notificationsEnabled) {
        await removeDeviceToken(uid: uid, deviceId: _activeDeviceId);
        return;
      }
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _writeDeviceToken(uid: uid, token: token);
      }
    } catch (error) {
      AppLogger.warn(
        'PushService',
        'Falha ao sincronizar token FCM.',
        error: error,
      );
    }
  }

  Future<void> removeDeviceToken({
    required String uid,
    required String deviceId,
  }) async {
    if (kIsWeb || !_firebaseRuntime.isReady || uid.isEmpty || uid == 'guest') {
      return;
    }
    try {
      final safeDeviceId = InputSanitizer.sanitizeSafeId(deviceId, maxLength: 48);
      final app = _firebaseRuntime.app!;
      await FirebaseFirestore.instanceFor(app: app)
          .collection('users')
          .doc(uid)
          .collection('devices')
          .doc(safeDeviceId)
          .delete();
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
    } catch (error) {
      AppLogger.warn(
        'PushService',
        'Falha ao remover token FCM no logout/exclusao.',
        error: error,
      );
    }
  }

  Future<void> _writeDeviceToken({
    required String uid,
    required String token,
  }) async {
    final app = _firebaseRuntime.app;
    if (app == null) return;
    // Compativel com `firestore.rules` (users/{uid}/{subcollection=**}, <= 30 campos).
    await FirebaseFirestore.instanceFor(app: app)
        .collection('users')
        .doc(uid)
        .collection('devices')
        .doc(_activeDeviceId)
        .set(
      {
        'uid': uid,
        'fcmToken': token,
        'platform': defaultTargetPlatform.name,
        'updatedAtIso': DateTime.now().toUtc().toIso8601String(),
      },
      SetOptions(merge: true),
    );
  }

  /// Garante canais locais prontos mesmo sem Firebase/internet (notificacoes de
  /// clima, manejo e alertas oficiais disparadas localmente).
  Future<void> ensureLocalNotificationsReady() async {
    if (_localChannelsReady || kIsWeb) return;
    try {
      await _initLocalChannels();
      _localChannelsReady = true;
    } catch (error) {
      AppLogger.warn(
        'PushService',
        'Falha ao preparar canais locais de notificacao.',
        error: error,
      );
    }
  }

  /// Dispara notificacao local imediata respeitando canais por categoria.
  Future<bool> showLocalNotification({
    required String title,
    required String body,
    required String category,
    String route = AppRoutes.alerts,
    String? dedupKey,
  }) async {
    if (kIsWeb) return false;
    if (dedupKey != null && dedupKey.isNotEmpty) {
      if (!_seenAlertIds.add(dedupKey)) return false;
      if (_seenAlertIds.length > 200) _seenAlertIds.clear();
    }
    try {
      await ensureLocalNotificationsReady();
      final channelId = resolveChannelId(category);
      final channelName = switch (channelId) {
        channelUrgentId => 'Alertas Urgentes',
        channelAttentionId => 'Alertas de Atenção',
        channelWeatherId => 'Mudanças no Tempo',
        channelManagementId => 'Janelas de Manejo',
        _ => 'Avisos Gerais',
      };
      final id = ((dedupKey?.isNotEmpty == true ? dedupKey : '$category|$title')
              .hashCode) &
          0x7fffffff;
      await _local.show(
        id: id,
        title: title,
        body: body,
        payload: _allowedRoutes.contains(route) ? route : AppRoutes.alerts,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            importance: channelId == channelUrgentId
                ? Importance.max
                : (channelId == channelAttentionId || channelId == channelWeatherId
                    ? Importance.high
                    : Importance.defaultImportance),
            priority: channelId == channelUrgentId
                ? Priority.max
                : Priority.high,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
          ),
        ),
      );
      return true;
    } catch (error) {
      AppLogger.warn(
        'PushService',
        'Nao foi possivel exibir notificacao local.',
        error: error,
      );
      return false;
    }
  }

  /// Envia notificacao de demonstracao imediata para o produtor testar o alerta.
  Future<bool> sendTestNotification({String category = 'weather'}) {
    return switch (category) {
      'urgent' => showLocalNotification(
          title: 'Alerta Oficial · Manejo Certo',
          body: 'Exemplo de aviso severo INMET/Defesa Civil na sua propriedade.',
          category: 'urgent',
          route: AppRoutes.alerts,
        ),
      'management' => showLocalNotification(
          title: 'Janela de Manejo · Irrigação e Pulverização',
          body: 'Condição favorável agora: vento baixo e ΔT Stull dentro da faixa segura.',
          category: 'management',
          route: AppRoutes.today,
        ),
      _ => showLocalNotification(
          title: 'Previsão do Tempo · Manejo Certo',
          body: 'Notificações de chuva, tempestade e manejo estão ativas neste aparelho.',
          category: 'weather',
          route: AppRoutes.today,
        ),
    };
  }

  /// Avalia snapshot climatico + recomendacao agronomica e notifica localmente
  /// com cooldown de 6h por categoria (nunca faz spam).
  Future<void> evaluateAndNotifyLocalConditions({
    required IntegratedWeatherSnapshot snapshot,
    required UserPreferencesModel prefs,
    CropAdvisoryDigest? advisory,
    DateTime? nowUtc,
  }) async {
    if (kIsWeb || !prefs.notificationsEnabled) return;
    final now = (nowUtc ?? DateTime.now()).toUtc();
    bool canSendCategory(String key) {
      final last = _lastCategoryDispatchUtc[key];
      if (last != null && now.difference(last) < const Duration(hours: 6)) {
        return false;
      }
      _lastCategoryDispatchUtc[key] = now;
      return true;
    }

    final cats = prefs.notificationCategories;

    // 1. Alertas oficiais ativos (INMET / Defesa Civil)
    if (cats.officialAlerts) {
      final activeAlert = snapshot.officialAlerts
          .where((a) => !a.isExpiredAt(now) && !a.isFuture)
          .firstOrNull;
      if (activeAlert != null) {
        final dedup = 'official_${activeAlert.id}';
        if (!_seenAlertIds.contains(dedup) && canSendCategory('official')) {
          await showLocalNotification(
            title: '${activeAlert.issuerOrg}: ${activeAlert.event}',
            body: prefs.simpleLanguageAlerts && activeAlert.instructions.isNotEmpty
                ? activeAlert.instructions.first
                : 'Aviso oficial ativo para ${snapshot.city}, ${snapshot.stateUf}.',
            category: activeAlert.level >= 3 ? 'urgent' : 'attention',
            route: AppRoutes.alerts,
            dedupKey: dedup,
          );
        }
      }
    }

    // 2. Mudancas no tempo (tempestade / chuva chegando nas proximas horas)
    if (cats.weatherChanges) {
      final upcomingRainSlot = snapshot.hourlySlots
          .take(4)
          .where((s) => s.rainMm >= 2.0 || s.rainProbPct >= 75 || s.weatherCode >= 95)
          .firstOrNull;
      if (snapshot.lightningRisk.activeNow || snapshot.lightningRisk.upcomingSoon) {
        if (canSendCategory('weather_storm')) {
          await showLocalNotification(
            title: 'Atenção: risco de tempestade em ${snapshot.city}',
            body: snapshot.lightningRisk.summary,
            category: 'urgent',
            route: AppRoutes.today,
            dedupKey: 'storm_${snapshot.id}_${now.day}_${now.hour ~/ 4}',
          );
        }
      } else if (upcomingRainSlot != null && canSendCategory('weather_rain')) {
        await showLocalNotification(
          title: 'Chuva prevista em ${snapshot.city}',
          body:
              'Chance de ${upcomingRainSlot.rainProbPct}% por volta das ${upcomingRainSlot.hour24.toString().padLeft(2, '0')}h. Planeje pulverizações e colheita.',
          category: 'weather',
          route: AppRoutes.today,
          dedupKey: 'rain_${snapshot.id}_${now.day}_${upcomingRainSlot.hour24}',
        );
      }
    }

    // 3. Janelas de manejo (irrigacao / pulverizacao ideal agora)
    if (cats.managementWindows && advisory != null) {
      if (advisory.irrigation.status == AdvisoryTemporalStatus.inProgress &&
          canSendCategory('mgmt_irr')) {
        await showLocalNotification(
          title: 'Melhor hora para irrigar · ${snapshot.city}',
          body: '${advisory.irrigation.headline}. ${advisory.irrigation.plainReason}',
          category: 'management',
          route: AppRoutes.today,
          dedupKey: 'irr_${snapshot.id}_${now.day}',
        );
      } else if (advisory.spraying.currentLevel == SpraySafetyLevel.ideal &&
          canSendCategory('mgmt_spray')) {
        await showLocalNotification(
          title: 'Janela favorável para pulverizar · ${snapshot.city}',
          body:
              'Nota ${advisory.spraying.currentScore}/100 agora (ΔT Stull ${advisory.spraying.deltaTNowStullC.toStringAsFixed(1).replaceAll('.', ',')} °C).',
          category: 'management',
          route: AppRoutes.today,
          dedupKey: 'spray_${snapshot.id}_${now.day}_${now.hour ~/ 4}',
        );
      }
    }
  }

  Future<void> _initLocalChannels() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    await _local.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && _allowedRoutes.contains(payload)) {
          _routeController.add(payload);
        }
      },
    );

    final androidPlugin = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return;

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        channelUrgentId,
        'Alertas Urgentes',
        description: 'Tempestades, raios e avisos de grande perigo.',
        importance: Importance.max,
      ),
    );
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        channelAttentionId,
        'Alertas de Atenção',
        description: 'Riscos climáticos moderados e janelas críticas.',
        importance: Importance.high,
      ),
    );
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        channelWeatherId,
        'Mudanças no Tempo',
        description: 'Chuva chegando, tempestades e resumo diário do clima.',
        importance: Importance.high,
      ),
    );
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        channelManagementId,
        'Janelas de Manejo',
        description: 'Melhores horários de irrigação e pulverização no campo.',
        importance: Importance.defaultImportance,
      ),
    );
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        channelGeneralId,
        'Avisos Gerais',
        description: 'Resumos operacionais e lembretes de manejo.',
        importance: Importance.defaultImportance,
      ),
    );
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final dedupKey = (message.data['alertId'] ?? message.messageId ?? '').toString();
    if (dedupKey.isNotEmpty && !_seenAlertIds.add(dedupKey)) return;
    if (_seenAlertIds.length > 200) _seenAlertIds.clear();

    final title = message.notification?.title ??
        (message.data['title'] ?? 'Manejo Certo').toString();
    final body = message.notification?.body ??
        (message.data['body'] ?? 'Confira os avisos ativos.').toString();
    final channelId = resolveChannelId(message.data['severity']?.toString());
    final route = resolveSafeRoute(message.data);

    await _local.show(
      id: (dedupKey.isNotEmpty ? dedupKey.hashCode : message.hashCode) & 0x7fffffff,
      title: title,
      body: body,
      payload: route,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelId == channelUrgentId
              ? 'Alertas Urgentes'
              : (channelId == channelAttentionId
                  ? 'Alertas de Atenção'
                  : 'Avisos Gerais'),
          importance: channelId == channelUrgentId
              ? Importance.max
              : Importance.high,
          priority: channelId == channelUrgentId
              ? Priority.max
              : Priority.high,
        ),
        iOS: const DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
    );
  }

  Future<void> dispose() async {
    await _fgSub?.cancel();
    await _openSub?.cancel();
    await _tokenSub?.cancel();
    await _routeController.close();
  }
}

final pushNotificationServiceProvider = Provider<PushNotificationService>((ref) {
  final service = PushNotificationService(ref.watch(firebaseRuntimeProvider));
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});
