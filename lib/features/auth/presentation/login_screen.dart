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

/// Tela inicial minimalista de autenticacao (`/entrar`), fiel a captura oficial
/// enviada pelo usuario: somente barra superior compacta e o card centralizado
/// de login/cadastro/recuperacao (sem coluna institucional lateral).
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

    // Evita flash da tela de login enquanto a sessao persistida e restaurada
    // ou durante o redirecionamento automatico para `/hoje`.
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

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBgSidebar : mc.bgPage,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: mc.brandSoftBg,
                          borderRadius: AppRadii.pillBorder,
                          border: Border.all(color: mc.borderHighlight),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcon(
                              AppIconName.sprout,
                              size: 15,
                              color: mc.brandSoftText,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'ManejoCerto App',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.mcText.labelMedium?.copyWith(
                                  color: mc.brandSoftText,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Permissões e privacidade',
                      onPressed: () => PermissionsConsentSheet.show(context),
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
                        AppIconName.shield,
                        size: 18,
                        color: mc.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: isDark
                          ? 'Mudar para modo claro'
                          : 'Mudar para modo escuro',
                      onPressed: onToggleTheme,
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
                        isDark ? AppIconName.sun : AppIconName.moon,
                        size: 18,
                        color: mc.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 430),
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
    );
  }
}
