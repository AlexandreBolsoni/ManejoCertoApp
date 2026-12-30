import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router/app_routes.dart';
import '../../data/local/daos/preferences_dao.dart';
import '../../data/local/database_providers.dart';
import '../../data/models/account_models.dart';
import '../../data/models/alert_models.dart';
import '../../data/models/weather_models.dart';
import '../agronomy/crop_models.dart';
import '../firebase/firebase_runtime.dart';
import '../home_widget/widget_deep_link.dart';
import '../utils/app_logger.dart';
import '../utils/input_sanitizer.dart';
import 'alert_resolution_store.dart';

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
    this._preferencesDao,
    this._localShowOverride,
  }) : _local = localNotifications ?? FlutterLocalNotificationsPlugin();

  static const String _dispatchScope = 'device';
  static const String _dispatchStateKey = 'notif_dispatch_state_v1';
  static const Duration _seenAlertTtl = Duration(days: 7);
  static const Duration _categoryCooldown = Duration(hours: 6);
  static const Duration _dailySummaryCooldown = Duration(hours: 18);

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
  final PreferencesDao? _preferencesDao;
  final Future<void> Function({
    required String title,
    required String body,
    required String channelId,
    required String route,
  })? _localShowOverride;

  final Map<String, DateTime> _seenAlertTimestampsUtc = <String, DateTime>{};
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

  /// Assinatura semantica estavel de um alerta oficial para evitar reenvio
  /// duplicado mesmo se a API regenerar o ID do mesmo evento (ex.: Onda de calor).
  static String buildOfficialAlertSignature(
    OfficialCivilDefenseAlert alert, {
    String stateUf = '',
  }) {
    String norm(String raw) => raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^a-z0-9_áàâãéêíóôõúç-]'), '');
    final uf = stateUf.isNotEmpty
        ? stateUf
        : (alert.states.isNotEmpty ? alert.states.first : '');
    final endDay = alert.endsAtUtc != null
        ? '${alert.endsAtUtc!.year}-${alert.endsAtUtc!.month}-${alert.endsAtUtc!.day}'
        : 'open';
    return 'official_sig_${norm(alert.issuerOrg)}_${norm(alert.event)}_${norm(uf)}_$endDay';
  }

  Future<void> _hydrateDispatchState(DateTime nowUtc) async {
    final dao = _preferencesDao;
    if (dao == null) return;
    try {
      final row = await dao.getEntry(_dispatchScope, _dispatchStateKey);
      if (row == null) return;
      final decoded = jsonDecode(row.valueJson);
      if (decoded is! Map<String, dynamic>) return;

      final seenRaw = decoded['seenAlerts'];
      if (seenRaw is Map) {
        for (final entry in seenRaw.entries) {
          final ts = DateTime.tryParse(entry.value.toString())?.toUtc();
          if (ts != null && nowUtc.difference(ts) <= _seenAlertTtl) {
            final key = entry.key.toString();
            final current = _seenAlertTimestampsUtc[key];
            if (current == null || ts.isAfter(current)) {
              _seenAlertTimestampsUtc[key] = ts;
            }
          }
        }
      }

      final catRaw = decoded['categoryLastUtc'];
      if (catRaw is Map) {
        for (final entry in catRaw.entries) {
          final ts = DateTime.tryParse(entry.value.toString())?.toUtc();
          if (ts != null && nowUtc.difference(ts) <= const Duration(days: 3)) {
            final key = entry.key.toString();
            final current = _lastCategoryDispatchUtc[key];
            if (current == null || ts.isAfter(current)) {
              _lastCategoryDispatchUtc[key] = ts;
            }
          }
        }
      }
    } catch (error) {
      AppLogger.warn(
        'PushService',
        'Falha ao carregar historico persistente de notificacoes.',
        error: error,
      );
    }
  }

  Future<void> _persistDispatchState(DateTime nowUtc) async {
    // Limpa chaves expiradas para manter o registro enxuto no SQLite.
    _seenAlertTimestampsUtc.removeWhere(
      (_, ts) => nowUtc.difference(ts) > _seenAlertTtl,
    );
    _lastCategoryDispatchUtc.removeWhere(
      (_, ts) => nowUtc.difference(ts) > const Duration(days: 3),
    );
    if (_seenAlertTimestampsUtc.length > 250) {
      final sorted = _seenAlertTimestampsUtc.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      _seenAlertTimestampsUtc
        ..clear()
        ..addEntries(sorted.take(200));
    }

    final dao = _preferencesDao;
    if (dao == null) return;
    try {
      await dao.upsertEntry(
        scope: _dispatchScope,
        key: _dispatchStateKey,
        valueJson: jsonEncode({
          'seenAlerts': _seenAlertTimestampsUtc.map(
            (k, v) => MapEntry(k, v.toIso8601String()),
          ),
          'categoryLastUtc': _lastCategoryDispatchUtc.map(
            (k, v) => MapEntry(k, v.toIso8601String()),
          ),
        }),
      );
    } catch (error) {
      AppLogger.warn(
        'PushService',
        'Falha ao salvar historico persistente de notificacoes.',
        error: error,
      );
    }
  }

  bool _isAlreadySeen(String key, DateTime nowUtc) {
    final ts = _seenAlertTimestampsUtc[key];
    if (ts == null) return false;
    if (nowUtc.difference(ts) > _seenAlertTtl) {
      _seenAlertTimestampsUtc.remove(key);
      return false;
    }
    return true;
  }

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

  /// Dispara notificacao local imediata respeitando canais por categoria e
  /// deduplicacao persistida em SQLite (sobrevive ao fechar/reabrir o app).
  Future<bool> showLocalNotification({
    required String title,
    required String body,
    required String category,
    String route = AppRoutes.alerts,
    String? dedupKey,
    List<String> extraDedupKeys = const <String>[],
    DateTime? nowUtc,
  }) async {
    if (kIsWeb) return false;
    final now = (nowUtc ?? DateTime.now()).toUtc();
    final allKeys = <String>[
      if (dedupKey != null && dedupKey.isNotEmpty) dedupKey,
      ...extraDedupKeys.where((k) => k.isNotEmpty),
    ];
    if (allKeys.isNotEmpty) {
      await _hydrateDispatchState(now);
      for (final key in allKeys) {
        if (_isAlreadySeen(key, now)) return false;
      }
    }
    try {
      final channelId = resolveChannelId(category);
      final safeRoute =
          _allowedRoutes.contains(route) ? route : AppRoutes.alerts;
      final override = _localShowOverride;
      if (override != null) {
        await override(
          title: title,
          body: body,
          channelId: channelId,
          route: safeRoute,
        );
      } else {
        await ensureLocalNotificationsReady();
        final channelName = switch (channelId) {
          channelUrgentId => 'Alertas Urgentes',
          channelAttentionId => 'Alertas de Atenção',
          channelWeatherId => 'Mudanças no Tempo',
          channelManagementId => 'Janelas de Manejo',
          _ => 'Avisos Gerais',
        };
        final id =
            ((dedupKey?.isNotEmpty == true ? dedupKey : '$category|$title')
                    .hashCode) &
                0x7fffffff;
        await _local.show(
          id: id,
          title: title,
          body: body,
          payload: safeRoute,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              channelId,
              channelName,
              importance: channelId == channelUrgentId
                  ? Importance.max
                  : (channelId == channelAttentionId ||
                          channelId == channelWeatherId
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
      }
      if (allKeys.isNotEmpty) {
        for (final key in allKeys) {
          _seenAlertTimestampsUtc[key] = now;
        }
        await _persistDispatchState(now);
      }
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
  /// com deduplicacao e cooldown persistidos em SQLite (zero repeticao ao
  /// fechar e reabrir o app, compartilhado com o WorkManager em background).
  Future<void> evaluateAndNotifyLocalConditions({
    required IntegratedWeatherSnapshot snapshot,
    required UserPreferencesModel prefs,
    CropAdvisoryDigest? advisory,
    DateTime? nowUtc,
  }) async {
    if (kIsWeb || !prefs.notificationsEnabled) return;
    final now = (nowUtc ?? DateTime.now()).toUtc();
    await _hydrateDispatchState(now);

    bool isCategoryReady(String key, [Duration cooldown = _categoryCooldown]) {
      final last = _lastCategoryDispatchUtc[key];
      if (last != null && now.difference(last) < cooldown) {
        return false;
      }
      return true;
    }

    Future<void> markCategorySent(String key) async {
      _lastCategoryDispatchUtc[key] = now;
      await _persistDispatchState(now);
    }

    final cats = prefs.notificationCategories;

    // 1. Alertas oficiais ativos (INMET / Defesa Civil) — prioriza maior severidade,
    //    respeita alertas resolvidos/apagados pelo usuario e renotifica SOMENTE se
    //    o orgao emissor atualizar a revisao do alerta (nova vigencia/severidade).
    if (cats.officialAlerts) {
      final resolutionRecords =
          await AlertResolutionStore.load(_preferencesDao, nowUtc: now);
      final activeAlerts = snapshot.officialAlerts
          .where((a) => !a.isExpiredAt(now) && !a.isFuture)
          .toList()
        ..sort((a, b) => b.level.compareTo(a.level));

      for (final activeAlert in activeAlerts) {
        final fp = AlertResolutionStore.fingerprintForModel(activeAlert);
        final effective = AlertResolutionStore.evaluate(
          records: resolutionRecords,
          alertId: activeAlert.id,
          currentFingerprint: fp,
        );
        // Alerta ja resolvido ou apagado sem alteracao do orgao -> nunca notifica!
        if (effective.isResolved || effective.isDeleted) {
          continue;
        }

        final isAgencyUpdate = effective.wasUpdatedByAgency;
        final revHash = fp.hashCode.toRadixString(16);
        final idKey = isAgencyUpdate
            ? 'official_rev_${activeAlert.id}_$revHash'
            : 'official_${activeAlert.id}';
        final sigKey = isAgencyUpdate
            ? 'official_rev_sig_${buildOfficialAlertSignature(activeAlert, stateUf: snapshot.stateUf)}_$revHash'
            : buildOfficialAlertSignature(
                activeAlert,
                stateUf: snapshot.stateUf,
              );
        if (_isAlreadySeen(idKey, now) || _isAlreadySeen(sigKey, now)) {
          continue;
        }
        final titlePrefix = isAgencyUpdate
            ? 'Atualizado · ${activeAlert.issuerOrg}'
            : activeAlert.issuerOrg;
        final bodyText = isAgencyUpdate
            ? 'O órgão emissor atualizou este aviso para ${snapshot.city}, ${snapshot.stateUf}. Toque para conferir as novas informações.'
            : (prefs.simpleLanguageAlerts && activeAlert.instructions.isNotEmpty
                ? activeAlert.instructions.first
                : 'Aviso oficial ativo para ${snapshot.city}, ${snapshot.stateUf}.');

        final sent = await showLocalNotification(
          title: '$titlePrefix: ${activeAlert.event}',
          body: bodyText,
          category: activeAlert.level >= 3 ? 'urgent' : 'attention',
          route: AppRoutes.alerts,
          dedupKey: idKey,
          extraDedupKeys: [sigKey],
          nowUtc: now,
        );
        if (sent) {
          await markCategorySent('official');
          break; // no maximo 1 alerta oficial por ciclo para nao poluir a barra
        }
      }
    }

    // 2. Mudancas no tempo (tempestade / chuva chegando nas proximas horas)
    if (cats.weatherChanges) {
      final upcomingRainSlot = snapshot.hourlySlots
          .take(4)
          .where((s) => s.rainMm >= 2.0 || (s.rainProbPct ?? 0) >= 75 || s.weatherCode >= 95)
          .firstOrNull;
      if (snapshot.lightningRisk.activeNow || snapshot.lightningRisk.upcomingSoon) {
        if (isCategoryReady('weather_storm')) {
          final sent = await showLocalNotification(
            title: 'Atenção: risco de tempestade em ${snapshot.city}',
            body: snapshot.lightningRisk.summary,
            category: 'urgent',
            route: AppRoutes.today,
            dedupKey: 'storm_${snapshot.id}_${now.year}_${now.month}_${now.day}_${now.hour ~/ 4}',
            nowUtc: now,
          );
          if (sent) await markCategorySent('weather_storm');
        }
      } else if (upcomingRainSlot != null && isCategoryReady('weather_rain')) {
        final sent = await showLocalNotification(
          title: 'Chuva prevista em ${snapshot.city}',
          body:
              '${upcomingRainSlot.rainProbPct == null ? 'Previsão de ${upcomingRainSlot.rainMm.toStringAsFixed(1).replaceAll('.', ',')} mm' : 'Chance de ${upcomingRainSlot.rainProbPct}%'} por volta das ${upcomingRainSlot.hour24.toString().padLeft(2, '0')}h. Planeje pulverizações e colheita.',
          category: 'weather',
          route: AppRoutes.today,
          dedupKey: 'rain_${snapshot.id}_${now.year}_${now.month}_${now.day}_${upcomingRainSlot.hour24}',
          nowUtc: now,
        );
        if (sent) await markCategorySent('weather_rain');
      }
    }

    // 3. Janelas de manejo (irrigacao / pulverizacao ideal agora)
    if (cats.managementWindows && advisory != null) {
      if (advisory.irrigation.status == AdvisoryTemporalStatus.inProgress &&
          isCategoryReady('mgmt_irr')) {
        final sent = await showLocalNotification(
          title: 'Melhor hora para irrigar · ${snapshot.city}',
          body: '${advisory.irrigation.headline}. ${advisory.irrigation.plainReason}',
          category: 'management',
          route: AppRoutes.today,
          dedupKey: 'irr_${snapshot.id}_${now.year}_${now.month}_${now.day}',
          nowUtc: now,
        );
        if (sent) await markCategorySent('mgmt_irr');
      } else if (advisory.spraying.currentLevel == SpraySafetyLevel.ideal &&
          isCategoryReady('mgmt_spray')) {
        final sent = await showLocalNotification(
          title: 'Janela favorável para pulverizar · ${snapshot.city}',
          body:
              'Nota ${advisory.spraying.currentScore}/100 agora (ΔT Stull ${advisory.spraying.deltaTNowStullC.toStringAsFixed(1).replaceAll('.', ',')} °C).',
          category: 'management',
          route: AppRoutes.today,
          dedupKey: 'spray_${snapshot.id}_${now.year}_${now.month}_${now.day}_${now.hour ~/ 4}',
          nowUtc: now,
        );
        if (sent) await markCategorySent('mgmt_spray');
      }
    }

    // 4. Resumo diario matinal (06h–10h59 horario local, no maximo 1x por dia)
    if (cats.dailySummary) {
      final nowLocal = now.toLocal();
      if (nowLocal.hour >= 6 &&
          nowLocal.hour <= 10 &&
          isCategoryReady('daily_summary', _dailySummaryCooldown)) {
        final temp = snapshot.currentTempC.round();
        final high = snapshot.highTempC.round();
        final low = snapshot.lowTempC.round();
        final sent = await showLocalNotification(
          title: 'Resumo do dia · ${snapshot.city}',
          body:
              'Agora $temp°C (${snapshot.conditionText}). Máx $high° / Mín $low° · Chuva hoje ${snapshot.todayRainMm.toStringAsFixed(1).replaceAll('.', ',')} mm.',
          category: 'general',
          route: AppRoutes.today,
          dedupKey: 'daily_${snapshot.id}_${nowLocal.year}_${nowLocal.month}_${nowLocal.day}',
          nowUtc: now,
        );
        if (sent) await markCategorySent('daily_summary');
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
    final now = DateTime.now().toUtc();
    final dedupKey = (message.data['alertId'] ?? message.messageId ?? '').toString();
    if (dedupKey.isNotEmpty) {
      await _hydrateDispatchState(now);
      if (_isAlreadySeen(dedupKey, now)) return;
    }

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
    if (dedupKey.isNotEmpty) {
      _seenAlertTimestampsUtc[dedupKey] = now;
      await _persistDispatchState(now);
    }
  }

  Future<void> dispose() async {
    await _fgSub?.cancel();
    await _openSub?.cancel();
    await _tokenSub?.cancel();
    await _routeController.close();
  }
}

final pushNotificationServiceProvider = Provider<PushNotificationService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final service = PushNotificationService(
    ref.watch(firebaseRuntimeProvider),
    preferencesDao: db.preferencesDao,
  );
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});
