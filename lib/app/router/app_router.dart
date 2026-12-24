import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/auth_models.dart';
import '../../features/account/presentation/account_hub_screen.dart';
import '../../features/alerts/presentation/alerts_screen.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/location_setup_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/locations/presentation/locations_screen.dart';
import '../../features/market/presentation/market_screen.dart';
import '../../features/radar/presentation/radar_screen.dart';
import '../../features/sources/presentation/sources_screen.dart';
import '../../features/today/presentation/today_screen.dart';
import '../shell/app_shell.dart';
import 'app_routes.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Rota inicial padrao: abre `/entrar` para visitantes e redireciona
/// automaticamente para `/hoje` quando ha sessao persistida (local ou Firebase).
final appInitialRouteProvider = Provider<String>((ref) => AppRoutes.login);

class _AuthRouterRefreshListenable extends ChangeNotifier {
  void trigger() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = _AuthRouterRefreshListenable();
  ref.listen<AuthSessionState>(authSessionProvider, (prev, next) {
    final prevLoading = prev?.isLoading ?? true;
    final prevAuth = prev?.isAuthenticated ?? false;
    if (prevLoading != next.isLoading || prevAuth != next.isAuthenticated) {
      refreshListenable.trigger();
    }
  });

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: ref.read(appInitialRouteProvider),
    refreshListenable: refreshListenable,
    redirect: (_, state) {
      final auth = ref.read(authSessionProvider);
      if (auth.isAuthenticated && state.matchedLocation == AppRoutes.login) {
        return AppRoutes.today;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.root,
        redirect: (_, _) => AppRoutes.today,
      ),
      GoRoute(
        path: AppRoutes.legacyFarms,
        redirect: (_, _) => AppRoutes.locations,
      ),
      GoRoute(
        path: AppRoutes.legacyTeam,
        redirect: (_, _) => AppRoutes.more,
      ),
      GoRoute(
        path: AppRoutes.legacyPlan,
        redirect: (_, _) => AppRoutes.more,
      ),
      GoRoute(
        path: AppRoutes.login,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) {
          final modeParam = state.uri.queryParameters['mode'];
          final initialMode = switch (modeParam) {
            'register' => AuthFormMode.register,
            'reset' => AuthFormMode.reset,
            _ => AuthFormMode.login,
          };
          return LoginScreen(initialMode: initialMode);
        },
      ),
      GoRoute(
        path: AppRoutes.locationSetup,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => LocationSetupScreen(
          initialLocation: state.extra is SavedLocationModel
              ? state.extra as SavedLocationModel
              : null,
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.today,
                pageBuilder: (_, _) => const NoTransitionPage(
                  child: TodayScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.radar,
                pageBuilder: (_, _) => const NoTransitionPage(
                  child: RadarScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.locations,
                pageBuilder: (_, _) => const NoTransitionPage(
                  child: LocationsScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.market,
                pageBuilder: (_, _) => const NoTransitionPage(
                  child: MarketScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.more,
                pageBuilder: (_, _) => const NoTransitionPage(
                  child: AccountHubScreen(section: AccountHubSection.hub),
                ),
              ),
              GoRoute(
                path: AppRoutes.account,
                pageBuilder: (_, _) => const NoTransitionPage(
                  child: AccountHubScreen(section: AccountHubSection.account),
                ),
              ),
              GoRoute(
                path: AppRoutes.preferences,
                pageBuilder: (_, _) => const NoTransitionPage(
                  child:
                      AccountHubScreen(section: AccountHubSection.preferences),
                ),
              ),
              GoRoute(
                path: AppRoutes.alerts,
                pageBuilder: (_, _) => const NoTransitionPage(
                  child: AlertsScreen(),
                ),
              ),
              GoRoute(
                path: AppRoutes.sources,
                pageBuilder: (_, _) => const NoTransitionPage(
                  child: SourcesScreen(),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refreshListenable.dispose();
  });
  return router;
});
