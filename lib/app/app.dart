import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/background/background_sync_service.dart';
import '../core/config/app_env.dart';
import '../core/home_widget/home_widget_bridge.dart';
import '../core/network/network.dart';
import '../core/notifications/push_notification_service.dart';
import '../core/theme/theme.dart';
import '../core/update/app_update_service.dart';
import '../data/data_providers.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/auth/presentation/widgets/account_recovery_overlay.dart';
import '../shared/widgets/brand_logo.dart';
import 'router/app_router.dart';

/// Aplicacao raiz do Manejo Certo.
///
/// Observa mudancas de brilho do sistema operacional e retorno de foreground
/// para atualizar o relogio solar (`ThemeController`).
class ManejoCertoApp extends ConsumerStatefulWidget {
  const ManejoCertoApp({super.key});

  @override
  ConsumerState<ManejoCertoApp> createState() => _ManejoCertoAppState();
}

class _ManejoCertoAppState extends ConsumerState<ManejoCertoApp>
    with WidgetsBindingObserver {
  StreamSubscription<String>? _widgetRouteSub;
  StreamSubscription<String>? _pushRouteSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bindHomeWidgetDeepLinks();
    _bindPushNotifications();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref.read(appUpdateControllerProvider.notifier).checkSilentlyIfDue(),
      );
    });
  }

  void _bindPushNotifications() {
    if (!AppEnv.isFirebaseConfigured) return;
    final push = ref.read(pushNotificationServiceProvider);
    unawaited(push.initialize());
    _pushRouteSub = push.openedRoutes.listen((route) {
      if (!mounted) return;
      ref.read(appRouterProvider).go(route);
    });
  }

  void _bindHomeWidgetDeepLinks() {
    final bridge = ref.read(homeWidgetBridgeProvider);
    unawaited(
      bridge.resolveInitialLaunchRoute().then((route) {
        if (!mounted || route == null) return;
        ref.read(appRouterProvider).go(route);
      }),
    );
    _widgetRouteSub = bridge.watchClickRoutes().listen((route) {
      if (!mounted) return;
      ref.read(appRouterProvider).go(route);
    });
  }

  @override
  void dispose() {
    unawaited(_widgetRouteSub?.cancel());
    unawaited(_pushRouteSub?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    final brightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    ref.read(themeControllerProvider.notifier).updatePlatformBrightness(
          brightness,
        );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(themeControllerProvider.notifier).refreshSolarClock();
      unawaited(
        ref.read(networkQualityProvider.notifier).refreshConnectivity(),
      );
      unawaited(
        ref.read(authSessionProvider.notifier).refreshPendingDeletion(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<NetworkQualitySnapshot>(networkQualityProvider, (prev, next) {
      if (prev != null && !prev.isOnline && next.isOnline) {
        unawaited(ref.read(outboxSyncCoordinatorProvider).drainPending());
        unawaited(BackgroundSyncScheduler.triggerOneOffRefresh());
        unawaited(
          ref.read(authSessionProvider.notifier).refreshPendingDeletion(),
        );
      }
    });

    final router = ref.watch(appRouterProvider);
    final themeState = ref.watch(themeControllerProvider);
    final authState = ref.watch(authSessionProvider);
    final isDark = themeState.resolvedBrightness == Brightness.dark;

    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: MaterialApp.router(
        title: AppEnv.appDisplayName,
        debugShowCheckedModeBanner: false,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: themeState.themeMode,
        builder: (context, child) {
          return Stack(
            fit: StackFit.expand,
            children: [
              ?child,
              const AccountRecoveryOverlay(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: authState.isLoading
                    ? AppLoadingScreen(
                        key: const ValueKey('app-boot-loading'),
                        solarPhase: themeState.solarClock.phase,
                      )
                    : const SizedBox.shrink(key: ValueKey('app-boot-ready')),
              ),
            ],
          );
        },
        routerConfig: router,
      ),
    );
  }
}
