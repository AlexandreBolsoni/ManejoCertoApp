import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/config/app_env.dart';
import '../../../core/network/network.dart';
import '../../../core/theme/theme.dart';
import '../../../data/repositories/device_preferences_repository.dart';
import '../../../shared/widgets/widgets.dart';
import 'auth_controller.dart';
import 'widgets/auth_form_card.dart';
import 'widgets/permissions_consent_sheet.dart';

/// Tela de autenticacao e cadastro (`/entrar`) com simetria bilateral no
/// cabecalho (44dp esquerda | logo central | 44dp direita) e formulario uniforme.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({
    super.key,
    this.initialMode = AuthFormMode.login,
  });

  final AuthFormMode initialMode;

  Future<void> _openWebPortal() async {
    final uri = Uri.tryParse(AppEnv.webBaseUrl);
    if (uri == null || uri.scheme != 'https') return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mc = context.mcColors;
    final authState = ref.watch(authSessionProvider);
    final themeState = ref.watch(themeControllerProvider);
    final network = ref.watch(networkQualityProvider);
    final isDark = themeState.resolvedBrightness == Brightness.dark;

    if (authState.isLoading || authState.isAuthenticated) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBgSidebar : mc.bgPage,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandLogo(height: 40),
              const SizedBox(height: 20),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: mc.brandPrimary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    void onToggleTheme() {
      ref.read(themeControllerProvider.notifier).setPreference(
            isDark ? AppThemePreference.light : AppThemePreference.dark,
          );
    }

    final bgColor = isDark ? AppColors.darkBgSidebar : mc.bgPage;

    return Scaffold(
      backgroundColor: bgColor,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.85),
            radius: 1.1,
            colors: [
              mc.brandPrimary.withValues(alpha: isDark ? 0.14 : 0.08),
              bgColor,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Cabecalho com simetria bilateral exata (44dp | BrandLogo | 44dp)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Row(
                    children: [
                      _SymmetricalHeaderIconButton(
                        tooltip: 'Permissões e privacidade',
                        icon: AppIconName.shield,
                        onPressed: () => PermissionsConsentSheet.show(context),
                      ),
                      const Expanded(
                        child: Center(
                          child: BrandLogo(height: 26),
                        ),
                      ),
                      _SymmetricalHeaderIconButton(
                        tooltip: isDark
                            ? 'Mudar para modo claro'
                            : 'Mudar para modo escuro',
                        icon: isDark ? AppIconName.sun : AppIconName.moon,
                        onPressed: onToggleTheme,
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: AuthFormCard(
                        initialMode: initialMode,
                        isOffline: !network.isOnline,
                        onAuthenticated: () => context.go(AppRoutes.today),
                        onContinueAsGuest: () => context.go(AppRoutes.today),
                        onOpenWebHome: _openWebPortal,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SymmetricalHeaderIconButton extends StatelessWidget {
  const _SymmetricalHeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final AppIconName icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints(
        minWidth: AppSpacing.minTouchTarget,
        minHeight: AppSpacing.minTouchTarget,
      ),
      style: IconButton.styleFrom(
        backgroundColor: mc.bgCardStrong,
        side: BorderSide(color: mc.borderSubtle),
        shape: const CircleBorder(),
      ),
      icon: AppIcon(
        icon,
        size: 18,
        color: mc.textPrimary,
      ),
    );
  }
}
