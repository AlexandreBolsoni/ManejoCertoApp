import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/home_widget/home_widget_bridge.dart';
import '../../../core/network/network.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/theme.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/account_models.dart';
import '../../../data/repositories/device_preferences_repository.dart';
import '../../../data/sync/outbox_sync_coordinator.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/widgets/account_profile_card.dart';
import '../../auth/presentation/widgets/logout_pending_dialog.dart';
import '../../auth/presentation/widgets/permissions_consent_sheet.dart';

enum AccountHubSection {
  hub,
  account,
  preferences,
}

/// Telas `/mais`, `/conta` e `/preferencias` fieis as capturas oficiais
/// (Screenshots #7, #9 e #10), com switches reais persistidos em Drift/outbox.
class AccountHubScreen extends ConsumerWidget {
  const AccountHubScreen({
    super.key,
    required this.section,
  });

  final AccountHubSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mc = context.mcColors;
    final themeState = ref.watch(themeControllerProvider);
    final network = ref.watch(networkQualityProvider);
    final authState = ref.watch(authSessionProvider);
    final accountId = authState.user?.uid ?? 'guest';
    final prefsAsync = ref.watch(_accountPrefsProvider(accountId));
    final prefs = prefsAsync.value ?? const UserPreferencesModel();

    Future<void> savePrefs(UserPreferencesModel next) async {
      await ref.read(accountPreferencesRepositoryProvider).savePreferences(
            accountId: accountId,
            preferences: next,
          );
      ref
          .read(offlineSyncEnabledProvider.notifier)
          .setEnabled(next.offlineSyncEnabled);
    }

    final (title, subtitle) = switch (section) {
      AccountHubSection.hub => (
          'Mais, Conta e Ajustes',
          'Perfil unificado com Minha Conta, personalização da tela Mercado, '
              'aparência e preferências.',
        ),
      AccountHubSection.account => (
          'Minha Conta e Ajustes',
          'Seu perfil, segurança da conta, opções de exibição do Mercado e '
              'preferências do aplicativo.',
        ),
      AccountHubSection.preferences => (
          'Preferências e Mercado',
          'Defina o que aparece no Mercado, a aparência e suas preferências do campo.',
        ),
    };

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        AdaptiveContentContainer(
          bottomPadding: 36,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: context.mcText.headlineLarge?.copyWith(
                  color: mc.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: context.mcText.bodyMedium?.copyWith(
                  color: mc.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (section == AccountHubSection.hub) ...[
                // Grade simetrica 2x2 de atalhos rapidos no Mais (mantendo Conta aqui e no topo)
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _QuickShortcutTile(
                              icon: AppIconName.user,
                              label: 'Conta',
                              onTap: () => context.go(AppRoutes.account),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _QuickShortcutTile(
                              icon: AppIconName.sliders,
                              label: 'Ajustes',
                              onTap: () => context.go(AppRoutes.preferences),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickShortcutTile(
                              icon: AppIconName.bell,
                              label: 'Alertas',
                              onTap: () => context.go(AppRoutes.alerts),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _QuickShortcutTile(
                              icon: AppIconName.shield,
                              label: 'Fontes',
                              onTap: () => context.go(AppRoutes.sources),
                            ),
                          ),
                        ],
                      ),
                      if (authState.isAuthenticated) ...[
                        const SizedBox(height: 8),
                        AppButton(
                          label: 'Sair da conta',
                          icon: AppIconName.logout,
                          variant: AppButtonVariant.quiet,
                          expanded: true,
                          onPressed: authState.isBusy
                              ? null
                              : () async {
                                  final notifier =
                                      ref.read(authSessionProvider.notifier);
                                  final pending =
                                      await notifier.countPendingOutbox();
                                  if (!context.mounted) return;
                                  var action =
                                      LogoutPendingAction.keepPendingForUid;
                                  if (pending > 0) {
                                    final selected =
                                        await LogoutPendingDialog.show(
                                      context,
                                      pendingCount: pending,
                                    );
                                    if (selected == null || !context.mounted) {
                                      return;
                                    }
                                    action = selected;
                                  }
                                  await notifier.signOut(action);
                                },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (section != AccountHubSection.preferences) ...[
                // Tema do aplicativo (Screenshots #7 e #9)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tema do aplicativo',
                        style: context.mcText.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'No Claro, o app escurece ao pôr do sol e clareia no amanhecer.',
                        style: context.mcText.bodySmall?.copyWith(
                          color: mc.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppStatusBadge(
                        label: themeState.isSolarNightMode
                            ? 'Noturno solar'
                            : themeState.preference.label,
                        tone: AppBadgeTone.brand,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: mc.bgCardSubtle,
                          borderRadius: AppRadii.pillBorder,
                          border: Border.all(color: mc.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            for (final pref in AppThemePreference.values)
                              Expanded(
                                child: _ThemeSegmentPill(
                                  pref: pref,
                                  selected: themeState.preference == pref,
                                  onTap: () => ref
                                      .read(themeControllerProvider.notifier)
                                      .setPreference(pref),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                // Modo visitante / AccountProfileCard (Screenshots #7 e #9)
                const AccountProfileCard(),
                const SizedBox(height: AppSpacing.md),
              ],
              // Card de Notificacoes e Alertas no Celular (aberto no topo de Preferencias, retratil no Mais)
              NotificationPreferencesCard(
                initiallyExpanded: section == AccountHubSection.preferences,
                highlighted: section == AccountHubSection.preferences,
              ),
              const SizedBox(height: AppSpacing.md),
              // Card "O que mostrar no Mercado" (Screenshot #10)
              AppCard(
                highlighted: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'O que mostrar no Mercado',
                      style: context.mcText.headlineMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Escolha quais blocos e cotações você quer ver ou ocultar '
                      'na tela de Mercado.',
                      style: context.mcText.bodyMedium?.copyWith(
                        color: mc.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _MarketToggleTile(
                      title: 'Moedas do dia (Dólar e Euro)',
                      subtitle: 'Exibe os cartões de câmbio ao vivo no topo do Mercado',
                      value: prefs.marketVisibility.showCurrencies,
                      onChanged: (v) => savePrefs(
                        prefs.copyWith(
                          marketVisibility: prefs.marketVisibility.copyWith(
                            showCurrencies: v,
                          ),
                        ),
                      ),
                    ),
                    _MarketToggleTile(
                      title: 'Gráfico de evolução (15 dias)',
                      subtitle: 'Exibe o gráfico interativo dos últimos 15 dias',
                      value: prefs.marketVisibility.showWeeklyChart,
                      onChanged: (v) => savePrefs(
                        prefs.copyWith(
                          marketVisibility: prefs.marketVisibility.copyWith(
                            showWeeklyChart: v,
                          ),
                        ),
                      ),
                    ),
                    _MarketToggleTile(
                      title: 'Valores Nacionais (Café, Boi, Grãos)',
                      subtitle: 'Café Arábica, Conilon, Boi Gordo, Soja, Milho e Trigo',
                      value: prefs.marketVisibility.showNationalQuotes,
                      onChanged: (v) => savePrefs(
                        prefs.copyWith(
                          marketVisibility: prefs.marketVisibility.copyWith(
                            showNationalQuotes: v,
                          ),
                        ),
                      ),
                    ),
                    _MarketToggleTile(
                      title: 'Exportação e Exterior (Tonelada)',
                      subtitle: 'Preços internacionais convertidos em dólar e reais',
                      value: prefs.marketVisibility.showExteriorQuotes,
                      onChanged: (v) => savePrefs(
                        prefs.copyWith(
                          marketVisibility: prefs.marketVisibility.copyWith(
                            showExteriorQuotes: v,
                          ),
                        ),
                      ),
                    ),
                    _MarketToggleTile(
                      title: 'CEASA-ES (Unidade Grande Vitória)',
                      subtitle: 'Espelho diário de hortifrúti com conversor de caixa',
                      value: prefs.marketVisibility.showCeasaSection,
                      onChanged: (v) => savePrefs(
                        prefs.copyWith(
                          marketVisibility: prefs.marketVisibility.copyWith(
                            showCeasaSection: v,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              // Preferencias operacionais (Q8)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppCardTopline(
                      label: 'Preferências do campo (Q8)',
                      leading: AppIcon(AppIconName.sliders, size: 16),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Modo Economia Rural'),
                      subtitle: Text(
                        'Reduz grade espacial (3×3), prioriza cache e desliga '
                        'efeitos pesados. Estado: ${network.reason.label}.',
                      ),
                      value: network.manualRuralDataSaver,
                      onChanged: (v) {
                        ref
                            .read(networkQualityProvider.notifier)
                            .setManualRuralDataSaver(v);
                        savePrefs(prefs.copyWith(ruralDataSaver: v));
                      },
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Sincronização automática offline'),
                      subtitle: const Text(
                        'Controla a fila automática em background e WorkManager.',
                      ),
                      value: prefs.offlineSyncEnabled,
                      onChanged: (v) =>
                          savePrefs(prefs.copyWith(offlineSyncEnabled: v)),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Sistema métrico (°C, km/h, mm, ha)'),
                      subtitle: const Text(
                        'Desative para exibir °F, mph, in e acres.',
                      ),
                      value: prefs.metricUnits,
                      onChanged: (v) =>
                          savePrefs(prefs.copyWith(metricUnits: v)),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Alertas em linguagem simples'),
                      subtitle: const Text(
                        'Mostra orientação direta de campo em vez de jargão técnico.',
                      ),
                      value: prefs.simpleLanguageAlerts,
                      onChanged: (v) =>
                          savePrefs(prefs.copyWith(simpleLanguageAlerts: v)),
                    ),
                    const Divider(height: 20),
                    const _WidgetVisualStyleSection(),
                    const Divider(height: 20),
                    const _AnimationAccessibilitySection(),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _AtmosphereSimulatorCard(),
              const SizedBox(height: AppSpacing.md),
              const AppUpdateHubCard(),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    _HubLinkTile(
                      icon: AppIconName.shield,
                      label: 'Permissões e privacidade',
                      subtitle: 'GPS, alertas severos e telemetria opt-in',
                      onTap: () => PermissionsConsentSheet.show(context),
                    ),
                    const Divider(height: 1),
                    _HubLinkTile(
                      icon: AppIconName.bell,
                      label: 'Alertas e Notificações',
                      subtitle: 'Central de alertas oficiais',
                      onTap: () => context.go(AppRoutes.alerts),
                    ),
                    const Divider(height: 1),
                    _HubLinkTile(
                      icon: AppIconName.shield,
                      label: 'Bases e Fontes',
                      subtitle: 'Provedores e banco local SQLite',
                      onTap: () => context.go(AppRoutes.sources),
                    ),
                    const Divider(height: 1),
                    _HubLinkTile(
                      icon: AppIconName.location,
                      label: 'Configurar localização',
                      subtitle: 'Busca CEP/IBGE e cadastro de propriedade',
                      onTap: () => context.push(AppRoutes.locationSetup),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

final _accountPrefsProvider =
    StreamProvider.family<UserPreferencesModel, String>((ref, accountId) {
  return ref
      .watch(accountPreferencesRepositoryProvider)
      .watchPreferences(accountId);
});

class _ThemeSegmentPill extends StatelessWidget {
  const _ThemeSegmentPill({
    required this.pref,
    required this.selected,
    required this.onTap,
  });

  final AppThemePreference pref;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final icon = switch (pref) {
      AppThemePreference.system => AppIconName.sliders,
      AppThemePreference.light => AppIconName.sun,
      AppThemePreference.dark => AppIconName.moon,
    };

    return Material(
      color: selected ? mc.brandPrimary : Colors.transparent,
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        borderRadius: AppRadii.pillBorder,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(
                icon,
                size: 14,
                color: selected ? mc.onBrand : mc.textSecondary,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  pref.label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: context.mcText.labelSmall?.copyWith(
                    color: selected ? mc.onBrand : mc.textPrimary,
                    fontWeight: FontWeight.w800,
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

class _MarketToggleTile extends StatelessWidget {
  const _MarketToggleTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: mc.bgCardSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: mc.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: mc.brandSoftBg,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: AppIcon(
              AppIconName.chart,
              size: 16,
              color: mc.brandSoftText,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.mcText.titleSmall),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: context.mcText.bodySmall?.copyWith(
                    color: mc.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: value,
            activeTrackColor: mc.brandPrimary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _HubLinkTile extends StatelessWidget {
  const _HubLinkTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final AppIconName icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return ListTile(
      minVerticalPadding: 10,
      leading: AppIconBadge(icon: icon, size: 40, iconSize: 18),
      title: Text(label, style: context.mcText.titleSmall),
      subtitle: Text(
        subtitle,
        style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
      ),
      trailing: AppIcon(AppIconName.chevron, size: 18, color: mc.textMuted),
      onTap: onTap,
    );
  }
}

class _AtmosphereSimulatorCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mc = context.mcColors;
    final selected = ref.watch(atmospherePreviewProvider);
    final activeTier = ref.watch(activeAtmosphereTierProvider);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCardTopline(
            label: 'Simulador de céu e animações',
            leading: const AppIcon(AppIconName.sun, size: 16),
            trailing: AppStatusBadge(
              label: 'Tier ${activeTier.level} · ${activeTier.label}',
              tone: activeTier.level >= 2
                  ? AppBadgeTone.brand
                  : AppBadgeTone.warning,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pré-visualize ao vivo cada fase solar e tempestade no fundo do app '
            '(inclusive pré-tempestade noturna e granizo). Em Economia Rural ou '
            'offline, o fundo entra em Tier 1.',
            style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final scenario in AtmospherePreviewScenario.values)
                _ScenarioPill(
                  label: scenario.label,
                  selected: selected == scenario,
                  onTap: () => ref
                      .read(atmospherePreviewProvider.notifier)
                      .select(scenario),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScenarioPill extends StatelessWidget {
  const _ScenarioPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final fg = selected ? mc.onBrand : mc.textPrimary;
    return Material(
      color: selected ? mc.brandPrimary : mc.bgCardSubtle,
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        borderRadius: AppRadii.pillBorder,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: AppRadii.pillBorder,
            border: Border.all(
              color: selected ? mc.brandPrimary : mc.borderSubtle,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check_rounded, size: 14, color: fg),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                maxLines: 1,
                style: context.mcText.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickShortcutTile extends StatelessWidget {
  const _QuickShortcutTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final AppIconName icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Material(
      color: mc.bgCardSubtle,
      borderRadius: AppRadii.mdBorder,
      child: InkWell(
        borderRadius: AppRadii.mdBorder,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: AppRadii.mdBorder,
            border: Border.all(color: mc.borderSubtle),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(icon, size: 17, color: mc.brandSoftText),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mcText.labelLarge?.copyWith(
                    color: mc.textPrimary,
                    fontWeight: FontWeight.w700,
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

class _WidgetVisualStyleSection extends ConsumerWidget {
  const _WidgetVisualStyleSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mc = context.mcColors;
    final style = ref.watch(widgetVisualStyleProvider);
    final controller = ref.read(widgetVisualStyleProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aparência dos widgets na tela inicial',
          style: context.mcText.titleSmall?.copyWith(
            color: mc.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          style.description,
          style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<WidgetVisualStyle>(
            showSelectedIcon: false,
            segments: WidgetVisualStyle.values
                .map(
                  (item) => ButtonSegment<WidgetVisualStyle>(
                    value: item,
                    label: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(growable: false),
            selected: {style},
            onSelectionChanged: (selected) {
              if (selected.isNotEmpty) {
                controller.setStyle(selected.first);
              }
            },
          ),
        ),
      ],
    );
  }
}

class _AnimationAccessibilitySection extends ConsumerWidget {
  const _AnimationAccessibilitySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mc = context.mcColors;
    final settings = ref.watch(atmosphereAccessibilityProvider);
    final controller = ref.read(atmosphereAccessibilityProvider.notifier);
    final osReducedMotion = MediaQuery.disableAnimationsOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Animações climáticas e acessibilidade',
          style: context.mcText.titleSmall?.copyWith(
            color: mc.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          settings.comfortMode.description,
          style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<AnimationComfortMode>(
            showSelectedIcon: false,
            segments: AnimationComfortMode.values
                .map(
                  (mode) => ButtonSegment<AnimationComfortMode>(
                    value: mode,
                    label: Text(
                      mode.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(growable: false),
            selected: {settings.comfortMode},
            onSelectionChanged: (selected) {
              if (selected.isNotEmpty) {
                controller.setComfortMode(selected.first);
              }
            },
          ),
        ),
        if (osReducedMotion) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: mc.bgCardSubtle,
              borderRadius: AppRadii.mdBorder,
              border: Border.all(color: mc.borderSubtle),
            ),
            child: Text(
              'Redução de movimento ativa no sistema operacional: animações '
              'mantidas em modo estático automaticamente.',
              style: context.mcText.bodySmall?.copyWith(
                color: mc.textSecondary,
              ),
            ),
          ),
        ],
        const SizedBox(height: 4),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Desativar flashes de relâmpago (WCAG 2.3.1)'),
          subtitle: const Text(
            'Remove completamente clarões luminosos em tempestades, mantendo '
            'nuvens e chuva normalmente.',
          ),
          value: settings.disableLightningFlashes ||
              settings.comfortMode != AnimationComfortMode.full ||
              osReducedMotion,
          onChanged: (settings.comfortMode == AnimationComfortMode.full &&
                  !osReducedMotion)
              ? (v) => controller.setDisableLightningFlashes(v)
              : null,
        ),
      ],
    );
  }
}
