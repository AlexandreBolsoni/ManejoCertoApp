import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/home_widget/home_widget_bridge.dart';
import '../../../core/network/network.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/sensors/system_animation_diagnostics.dart';
import '../../../core/theme/theme.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/account_models.dart';
import '../../../data/repositories/device_preferences_repository.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/widgets/account_profile_card.dart';
import '../../auth/presentation/widgets/permissions_consent_sheet.dart';

enum AccountHubSection {
  hub,
  account,
  preferences,
}

/// Hub unificado de Conta e Configuracoes (`/mais`, `/conta`, `/preferencias`),
/// acessado pelo botao `Mais` no topo flutuante.
/// Notificacoes e Alertas agora ficam separados exclusivamente na aba de Alertas.
class AccountHubScreen extends ConsumerStatefulWidget {
  const AccountHubScreen({
    super.key,
    required this.section,
  });

  final AccountHubSection section;

  @override
  ConsumerState<AccountHubScreen> createState() => _AccountHubScreenState();
}

class _AccountHubScreenState extends ConsumerState<AccountHubScreen> {
  late bool _marketExpanded;

  @override
  void initState() {
    super.initState();
    _marketExpanded = widget.section == AccountHubSection.preferences;
  }

  @override
  void didUpdateWidget(covariant AccountHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.section != widget.section &&
        widget.section == AccountHubSection.preferences) {
      _marketExpanded = true;
    }
  }

  void _showSettingHelp(BuildContext context, String title, String body) {
    final mc = context.mcColors;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: mc.bgCardStrong,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: mc.borderSubtle),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: sheetCtx.mcText.titleMedium?.copyWith(
                        color: mc.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    icon: Icon(Icons.close_rounded, color: mc.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                body,
                style: sheetCtx.mcText.bodyMedium?.copyWith(
                  color: mc.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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

    final (title, subtitle) = switch (widget.section) {
      AccountHubSection.hub => (
          'Conta e Ajustes',
          'Gerencie sua conta, aparência do aplicativo e preferências do campo.',
        ),
      AccountHubSection.account => (
          'Minha Conta',
          'Seu perfil, segurança da conta e ajustes gerais do aplicativo.',
        ),
      AccountHubSection.preferences => (
          'Preferências',
          'Escolha o que ver no Mercado e ajuste o aplicativo para o dia a dia no campo.',
        ),
    };

    final activeMarketBlocks = [
      prefs.marketVisibility.showCurrencies,
      prefs.marketVisibility.showWeeklyChart,
      prefs.marketVisibility.showNationalQuotes,
      prefs.marketVisibility.showExteriorQuotes,
      prefs.marketVisibility.showCeasaSection,
    ].where((v) => v).length;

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
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: context.mcText.bodyMedium?.copyWith(
                  color: mc.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (widget.section != AccountHubSection.preferences) ...[
                // Conta do produtor no topo
                const AccountProfileCard(),
                const SizedBox(height: AppSpacing.md),
                // Aparência compacta
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Tema do aplicativo',
                              style: context.mcText.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          AppStatusBadge(
                            label: themeState.isSolarNightMode
                                ? 'Noturno solar'
                                : themeState.preference.label,
                            tone: AppBadgeTone.brand,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'No Claro, o fundo acompanha o sol e escurece à noite.',
                        style: context.mcText.bodySmall?.copyWith(
                          color: mc.textSecondary,
                        ),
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
              ],
              // Preferências do campo — minimalista e explicativo para qualquer produtor
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppCardTopline(
                      label: 'Preferências do campo',
                      leading: AppIcon(AppIconName.sliders, size: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Toque em (i) ao lado de qualquer opção para entender como funciona.',
                      style: context.mcText.bodySmall?.copyWith(
                        color: mc.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _MinimalSwitchRow(
                      title: 'Economizar internet na roça',
                      summary: network.isDataSaverActive
                          ? 'Ativo · usa menos dados em sinal fraco'
                          : 'Reduz o consumo de dados e bateria',
                      value: network.manualRuralDataSaver,
                      onChanged: (v) {
                        ref
                            .read(networkQualityProvider.notifier)
                            .setManualRuralDataSaver(v);
                        savePrefs(prefs.copyWith(ruralDataSaver: v));
                      },
                      onInfo: () => _showSettingHelp(
                        context,
                        'Economizar internet na roça',
                        'Quando ligado, o aplicativo baixa menos dados do radar e da previsão, aproveita melhor as informações salvas no aparelho e economiza bateria em áreas com sinal fraco (3G/4G instável).',
                      ),
                    ),
                    const Divider(height: 14),
                    _MinimalSwitchRow(
                      title: 'Atualizar sozinho com internet',
                      summary: 'Sincroniza seus registros quando o sinal voltar',
                      value: prefs.offlineSyncEnabled,
                      onChanged: (v) =>
                          savePrefs(prefs.copyWith(offlineSyncEnabled: v)),
                      onInfo: () => _showSettingHelp(
                        context,
                        'Atualizar sozinho com internet',
                        'Permite que o aplicativo salve seus relatos de chuva e atualize os dados da propriedade automaticamente assim que o celular encontrar sinal de internet.',
                      ),
                    ),
                    const Divider(height: 14),
                    _MinimalSwitchRow(
                      title: 'Medidas do Brasil (°C, km/h, mm)',
                      summary: prefs.metricUnits
                          ? 'Graus Celsius, quilômetros e milímetros'
                          : 'Padrão americano (°F, mph, polegadas)',
                      value: prefs.metricUnits,
                      onChanged: (v) =>
                          savePrefs(prefs.copyWith(metricUnits: v)),
                      onInfo: () => _showSettingHelp(
                        context,
                        'Unidades de medida',
                        'Mantém temperaturas em °C, vento em km/h, chuva em milímetros (mm) e áreas em hectares (ha). Desligue apenas se preferir usar °F, mph e acres.',
                      ),
                    ),
                    const Divider(height: 18),
                    _WidgetVisualStyleSection(
                      onInfo: () => _showSettingHelp(
                        context,
                        'Visual dos widgets na tela inicial',
                        'Escolha como o fundo dos widgets do Manejo Certo aparece na tela inicial do celular:\n\n'
                        '• Tradicional: fundo liso com degradê colorido conforme o horário (manhã, tarde, noite). Mais limpo e rápido de ler.\n\n'
                        '• Atmosférico: fundo ilustrado com nuvens, chuva, sol ou estrelas parecido com o fundo do aplicativo.\n\n'
                        '• Neutro: cartão grafite escuro e discreto, sem cores de clima, ideal para máximo contraste em qualquer papel de parede.',
                      ),
                    ),
                    const Divider(height: 18),
                    _AnimationAccessibilitySection(
                      onShowHelp: (title, body) =>
                          _showSettingHelp(context, title, body),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              // Card retrátil "O que mostrar no Mercado" (mantem a tela curta e limpa)
              AppCard(
                highlighted: widget.section == AccountHubSection.preferences,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () =>
                          setState(() => _marketExpanded = !_marketExpanded),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            const AppIconBadge(
                              icon: AppIconName.chart,
                              size: 36,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'O que mostrar no Mercado',
                                    style:
                                        context.mcText.titleMedium?.copyWith(
                                      color: mc.textPrimary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    '$activeMarketBlocks de 5 seções visíveis',
                                    style: context.mcText.bodySmall?.copyWith(
                                      color: mc.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              _marketExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: mc.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_marketExpanded) ...[
                      const SizedBox(height: 12),
                      _MarketToggleTile(
                        title: 'Moedas do dia (Dólar e Euro)',
                        subtitle: 'Câmbio ao vivo no topo do Mercado',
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
                        subtitle: 'Histórico recente de preços',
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
                        title: 'Valores Nacionais',
                        subtitle: 'Café, Boi Gordo, Soja, Milho e Trigo',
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
                        title: 'Exportação e Exterior',
                        subtitle: 'Preços por tonelada em dólar',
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
                        title: 'CEASA-ES (Grande Vitória)',
                        subtitle: 'Boletim diário de frutas e hortaliças',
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
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const AppUpdateHubCard(),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    _HubLinkTile(
                      icon: AppIconName.shield,
                      label: 'Permissões e privacidade',
                      subtitle: 'Veja como o app usa GPS e notificações',
                      onTap: () => PermissionsConsentSheet.show(context),
                    ),
                    const Divider(height: 1),
                    _HubLinkTile(
                      icon: AppIconName.shield,
                      label: 'Fontes dos dados',
                      subtitle: 'Origem das previsões, cotações e alertas',
                      onTap: () => context.go(AppRoutes.sources),
                    ),
                    const Divider(height: 1),
                    _HubLinkTile(
                      icon: AppIconName.location,
                      label: 'Cadastrar nova propriedade',
                      subtitle: 'CEP, mapa e culturas da lavoura',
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

class _MinimalSwitchRow extends StatelessWidget {
  const _MinimalSwitchRow({
    required this.title,
    required this.summary,
    required this.value,
    required this.onChanged,
    required this.onInfo,
  });

  final String title;
  final String summary;
  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: context.mcText.titleSmall?.copyWith(
                        color: mc.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: onInfo,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: mc.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                summary,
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
    );
  }
}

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
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: mc.bgCardSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: mc.borderSubtle),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.mcText.titleSmall),
                const SizedBox(height: 1),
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
      minVerticalPadding: 8,
      leading: AppIconBadge(icon: icon, size: 38, iconSize: 17),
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

class _WidgetVisualStyleSection extends ConsumerWidget {
  const _WidgetVisualStyleSection({required this.onInfo});

  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mc = context.mcColors;
    final style = ref.watch(widgetVisualStyleProvider);
    final controller = ref.read(widgetVisualStyleProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                'Visual dos widgets na tela inicial',
                style: context.mcText.titleSmall?.copyWith(
                  color: mc.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onInfo,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: mc.textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          style.description,
          style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
        ),
        const SizedBox(height: 8),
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

class _AnimationAccessibilitySection extends ConsumerStatefulWidget {
  const _AnimationAccessibilitySection({required this.onShowHelp});

  final void Function(String title, String body) onShowHelp;

  @override
  ConsumerState<_AnimationAccessibilitySection> createState() =>
      _AnimationAccessibilitySectionState();
}

class _AnimationAccessibilitySectionState
    extends ConsumerState<_AnimationAccessibilitySection>
    with WidgetsBindingObserver {
  SystemAnimationDiagnostics _diag = const SystemAnimationDiagnostics();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshDiagnostics());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshDiagnostics());
    }
  }

  Future<void> _refreshDiagnostics() async {
    final result =
        await ref.read(systemAnimationDiagnosticsServiceProvider).read();
    if (!mounted) return;
    setState(() => _diag = result);
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final settings = ref.watch(atmosphereAccessibilityProvider);
    final controller = ref.read(atmosphereAccessibilityProvider.notifier);
    final osReducedMotion = MediaQuery.disableAnimationsOf(context);
    final effectiveOsBlocked =
        settings.effectiveOsDisableAnimations(osReducedMotion);
    final isStaticMode = settings.comfortMode == AnimationComfortMode.staticOnly;
    final flashSwitchLocked = isStaticMode || effectiveOsBlocked;
    final reasons = _diag.detectedReasons(
      mediaQueryDisableAnimations: osReducedMotion,
    );
    final hasSystemLimit = osReducedMotion ||
        _diag.isPowerSaveMode ||
        _diag.isAnimatorDisabled ||
        _diag.isTransitionOrWindowDisabled;

    final flashSubtitle = effectiveOsBlocked
        ? 'Limitado pelo sistema operacional. Ative "Forçar animações neste app" acima ou toque em (i) para liberar no Android.'
        : (isStaticMode
            ? 'Travado no modo Estáticas. Mude para Completas ou Suaves para alterar.'
            : 'Remove clarões luminosos de relâmpago durante tempestades.');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Animações do céu',
          style: context.mcText.titleSmall?.copyWith(
            color: mc.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          settings.comfortMode.description,
          style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
        ),
        const SizedBox(height: 8),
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
        if (hasSystemLimit) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: settings.ignoreOsReducedMotion
                  ? mc.brandSoftBg
                  : mc.alertWarningBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: settings.ignoreOsReducedMotion
                    ? mc.borderHighlight
                    : mc.alertWarningBorder.withValues(alpha: 0.7),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      settings.ignoreOsReducedMotion
                          ? Icons.check_circle_outline_rounded
                          : Icons.info_outline_rounded,
                      size: 16,
                      color: settings.ignoreOsReducedMotion
                          ? mc.brandSoftText
                          : mc.alertWarningText,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        settings.ignoreOsReducedMotion
                            ? 'Restrição do celular ignorada neste app'
                            : 'O que está limitando no seu celular:',
                        style: context.mcText.labelMedium?.copyWith(
                          color: settings.ignoreOsReducedMotion
                              ? mc.brandSoftText
                              : mc.alertWarningText,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => widget.onShowHelp(
                        'Por que o celular está limitando?',
                        _diag.helpSteps(
                          mediaQueryDisableAnimations: osReducedMotion,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.help_outline_rounded,
                          size: 18,
                          color: settings.ignoreOsReducedMotion
                              ? mc.brandSoftText
                              : mc.alertWarningText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                for (final r in reasons)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '• $r',
                      style: context.mcText.bodySmall?.copyWith(
                        color: mc.textPrimary,
                        height: 1.35,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (_diag.isAvailable)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                        ),
                        onPressed: () => ref
                            .read(systemAnimationDiagnosticsServiceProvider)
                            .openSystemSettings(
                              _diag.recommendedSettingsTarget,
                            ),
                        icon: const Icon(Icons.settings_outlined, size: 15),
                        label: Text(
                          _diag.recommendedSettingsButtonLabel,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                      ),
                      onPressed: _refreshDiagnostics,
                      icon: const Icon(Icons.refresh_rounded, size: 15),
                      label: const Text(
                        'Verificar de novo',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Forçar animações neste app',
                            style: context.mcText.titleSmall?.copyWith(
                              color: mc.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Ignora a trava do Android e libera céu animado e controle de raios mesmo com economia de bateria.',
                            style: context.mcText.bodySmall?.copyWith(
                              color: mc.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Switch.adaptive(
                      activeTrackColor: mc.brandPrimary,
                      value: settings.ignoreOsReducedMotion,
                      onChanged: (v) => controller.setIgnoreOsReducedMotion(v),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Sem clarões de raio na tela',
                          style: context.mcText.titleSmall?.copyWith(
                            color: mc.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => widget.onShowHelp(
                          'Clarões de raio na tela',
                          'Controla se o fundo do app exibe flashes luminosos durante tempestades.\n\n'
                          '${hasSystemLimit ? _diag.helpSteps(mediaQueryDisableAnimations: osReducedMotion) : 'Você pode ligar ou desligar livremente nos modos Completas ou Suaves.'}',
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: mc.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    flashSubtitle,
                    style: context.mcText.bodySmall?.copyWith(
                      color: mc.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch.adaptive(
              activeTrackColor: mc.brandPrimary,
              value: flashSwitchLocked ? true : settings.disableLightningFlashes,
              onChanged: flashSwitchLocked
                  ? null
                  : (v) => controller.setDisableLightningFlashes(v),
            ),
          ],
        ),
      ],
    );
  }
}
