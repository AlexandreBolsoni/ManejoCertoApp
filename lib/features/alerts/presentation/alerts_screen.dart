import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../../../core/permissions/app_permissions_service.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../data/data_providers.dart';
import '../../../data/local/app_database.dart';
import '../../../data/local/database_providers.dart';
import '../../../data/models/account_models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/widgets/permissions_consent_sheet.dart';

enum _AlertFilterTab { active, important, unread, resolved }

/// Tela `/alertas` fiel a captura oficial (Screenshot #5).
class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  _AlertFilterTab _tab = _AlertFilterTab.active;
  final Set<String> _resolvedLocalIds = {};
  final Set<String> _deletedLocalIds = {};
  final Set<String> _readLocalIds = {};
  bool _notificationsPanelExpanded = true;
  AppPermissionsSnapshot _permStatus = const AppPermissionsSnapshot();
  String? _testFeedback;

  @override
  void initState() {
    super.initState();
    unawaited(_refreshPermissions());
  }

  Future<void> _refreshPermissions() async {
    final status = await ref.read(appPermissionsServiceProvider).readStatus();
    if (!mounted) return;
    setState(() => _permStatus = status);
  }

  Future<void> _savePrefs(String accountId, UserPreferencesModel next) async {
    await ref.read(accountPreferencesRepositoryProvider).savePreferences(
          accountId: accountId,
          preferences: next,
        );
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final auth = ref.watch(authSessionProvider);
    final accountId = auth.user?.uid ?? 'guest';
    final prefs = ref.watch(_alertsPrefsProvider(accountId)).value ??
        const UserPreferencesModel();
    final allRows = ref.watch(_officialAlertRowsProvider).value ??
        const <OfficialAlertsTableData>[];
    final nowUtc = DateTime.now().toUtc();

    final validRows = allRows.where((r) {
      if (_deletedLocalIds.contains(r.id)) return false;
      final ends = r.endsAtUtc;
      return ends == null || !ends.isBefore(nowUtc);
    }).toList(growable: false);

    final activeRows =
        validRows.where((r) => !_resolvedLocalIds.contains(r.id)).toList();
    final importantRows = activeRows.where((r) => r.level >= 2).toList();
    final unreadRows =
        activeRows.where((r) => !_readLocalIds.contains(r.id)).toList();
    final resolvedRows =
        validRows.where((r) => _resolvedLocalIds.contains(r.id)).toList();

    final visibleRows = switch (_tab) {
      _AlertFilterTab.active => activeRows,
      _AlertFilterTab.important => importantRows,
      _AlertFilterTab.unread => unreadRows,
      _AlertFilterTab.resolved => resolvedRows,
    };

    final (sectionLabel, emptyTitle, emptyMessage) = switch (_tab) {
      _AlertFilterTab.active => (
          'PRECISA DE ATENÇÃO AGORA',
          'Nenhum alerta oficial salvo',
          'Quando uma localização estiver sincronizada, os avisos do INMET e '
              'da Defesa Civil filtrados por UF e IBGE aparecerão aqui com '
              'vigência em horário de Brasília.',
        ),
      _AlertFilterTab.important => (
          'AVISOS IMPORTANTES',
          'Nenhum alerta importante ativo',
          'Avisos de severidade média ou alta aparecerão destacados nesta aba.',
        ),
      _AlertFilterTab.unread => (
          'NÃO VISTOS',
          'Tudo lido por aqui',
          'Você já visualizou todos os alertas oficiais disponíveis no momento.',
        ),
      _AlertFilterTab.resolved => (
          'AVISOS RESOLVIDOS',
          'Nenhum alerta resolvido',
          'Alertas marcados como resolvidos ficarão registrados aqui para consulta.',
        ),
    };

    final topInset = AppBreakpoints.of(context).isCompact
        ? MediaQuery.paddingOf(context).top + 68
        : 0.0;

    return RefreshIndicator(
      edgeOffset: topInset,
      displacement: 30,
      onRefresh: () async {
        await _refreshPermissions();
        ref.invalidate(_officialAlertRowsProvider);
      },
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          AdaptiveContentContainer(
            bottomPadding: 32,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Alertas e Notificações',
                  style: context.mcText.headlineLarge?.copyWith(
                    color: mc.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Avisos oficiais da propriedade e notificações de alertas, tempo e manejo.',
                  style: context.mcText.bodyMedium?.copyWith(
                    color: mc.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _NotificationCenterCard(
                  prefs: prefs,
                  osPermission: _permStatus.notifications,
                  expanded: _notificationsPanelExpanded,
                  testFeedback: _testFeedback,
                  onToggleExpanded: () => setState(
                    () => _notificationsPanelExpanded =
                        !_notificationsPanelExpanded,
                  ),
                  onRequestPermission: () async {
                    final granted = await PermissionsConsentSheet
                        .explainAndRequestNotifications(context, ref);
                    await _refreshPermissions();
                    if (granted) {
                      await _savePrefs(
                        accountId,
                        prefs.copyWith(notificationsEnabled: true),
                      );
                      await ref
                          .read(pushNotificationServiceProvider)
                          .ensureLocalNotificationsReady();
                    }
                  },
                  onToggleMaster: (enabled) async {
                    if (enabled && !_permStatus.notifications.isGranted) {
                      final ok = await PermissionsConsentSheet
                          .explainAndRequestNotifications(context, ref);
                      await _refreshPermissions();
                      if (!ok &&
                          _permStatus.notifications !=
                              AppPermissionState.unavailable) {
                        return;
                      }
                    }
                    await _savePrefs(
                      accountId,
                      prefs.copyWith(notificationsEnabled: enabled),
                    );
                  },
                  onUpdateCategories: (cats) => _savePrefs(
                    accountId,
                    prefs.copyWith(notificationCategories: cats),
                  ),
                  onSendTest: (category) async {
                    if (!_permStatus.notifications.isGranted &&
                        _permStatus.notifications !=
                            AppPermissionState.unavailable) {
                      final ok = await PermissionsConsentSheet
                          .explainAndRequestNotifications(context, ref);
                      await _refreshPermissions();
                      if (!ok) return;
                    }
                    final sent = await ref
                        .read(pushNotificationServiceProvider)
                        .sendTestNotification(category: category);
                    if (!mounted) return;
                    setState(() {
                      _testFeedback = sent
                          ? 'Notificação de teste enviada para a barra do celular.'
                          : 'Ative a permissão de notificações do aparelho para visualizar o aviso.';
                    });
                  },
                  onOpenAllPermissions: () async {
                    await PermissionsConsentSheet.show(context);
                    await _refreshPermissions();
                  },
                ),
                const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _AmberActionButton(
                      label: 'Avisos ativos',
                      icon: AppIconName.bell,
                      onPressed: () =>
                          setState(() => _tab = _AlertFilterTab.active),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _AmberActionButton(
                      label: 'Preferências',
                      icon: AppIconName.sliders,
                      onPressed: () => context.go(AppRoutes.preferences),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _DangerActionButton(
                label: 'Apagar alertas',
                onPressed: activeRows.isEmpty
                    ? null
                    : () => setState(() {
                          _deletedLocalIds.addAll(activeRows.map((e) => e.id));
                        }),
              ),
              const SizedBox(height: AppSpacing.md),
              // Card 2x2 de abas (Screenshot #5)
              AppCard(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _FilterTabPill(
                            label: 'Ativos',
                            count: activeRows.length,
                            selected: _tab == _AlertFilterTab.active,
                            onTap: () =>
                                setState(() => _tab = _AlertFilterTab.active),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _FilterTabPill(
                            label: 'Importantes',
                            count: importantRows.length,
                            selected: _tab == _AlertFilterTab.important,
                            onTap: () => setState(
                              () => _tab = _AlertFilterTab.important,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _FilterTabPill(
                            label: 'Não vistos',
                            count: unreadRows.length,
                            selected: _tab == _AlertFilterTab.unread,
                            onTap: () =>
                                setState(() => _tab = _AlertFilterTab.unread),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _FilterTabPill(
                            label: 'Resolvidos',
                            count: resolvedRows.length,
                            selected: _tab == _AlertFilterTab.resolved,
                            onTap: () =>
                                setState(() => _tab = _AlertFilterTab.resolved),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      sectionLabel,
                      style: context.mcText.labelSmall?.copyWith(
                        color: _tab == _AlertFilterTab.resolved
                            ? mc.textSecondary
                            : mc.alertWarningText,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  Text(
                    '${visibleRows.length}',
                    style: context.mcText.labelSmall?.copyWith(
                      color: _tab == _AlertFilterTab.resolved
                          ? mc.textSecondary
                          : mc.alertWarningText,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              if (visibleRows.isEmpty)
                AppEmptyState(
                  icon: AppIconName.bell,
                  badge: AppStatusBadge(
                    label: _tab == _AlertFilterTab.resolved
                        ? 'Sem resolvidos'
                        : 'Sem alertas nesta fila',
                    tone: AppBadgeTone.brand,
                  ),
                  title: emptyTitle,
                  message: emptyMessage,
                )
              else
                for (final alert in visibleRows) ...[
                  _AlertCard(
                    alert: alert,
                    isUnread: !_readLocalIds.contains(alert.id),
                    isResolved: _resolvedLocalIds.contains(alert.id),
                    onTapOrientation: () => _showOrientation(context, alert),
                    onResolve: () => setState(() {
                      _readLocalIds.add(alert.id);
                      if (_resolvedLocalIds.contains(alert.id)) {
                        _resolvedLocalIds.remove(alert.id);
                      } else {
                        _resolvedLocalIds.add(alert.id);
                      }
                    }),
                    onDelete: () =>
                        setState(() => _deletedLocalIds.add(alert.id)),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
            ],
          ),
        ),
      ],
      ),
    );
  }

  Future<void> _showOrientation(
    BuildContext context,
    OfficialAlertsTableData alert,
  ) async {
    setState(() => _readLocalIds.add(alert.id));
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(alert.event),
        content: Text(
          'Órgão: ${alert.issuerOrg}\n'
          'Severidade: ${alert.severity}\n'
          'UF: ${alert.stateUf}\n'
          'Atualizado em: ${AppDateFormatters.formatAlertDateTime(alert.fetchedAtUtc)}\n\n'
          'Acompanhe as recomendações da Defesa Civil (199) e evite '
          'aplicações e trabalho a céu aberto durante rajadas ou raios.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );
  }
}

final _officialAlertRowsProvider =
    StreamProvider<List<OfficialAlertsTableData>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.officialAlertsTable).watch();
});

class _AmberActionButton extends StatelessWidget {
  const _AmberActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final AppIconName icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final isDark = context.isDarkMode;
    final bg = isDark ? const Color(0x66442C0F) : mc.alertWarningBg;
    final fg = isDark ? const Color(0xFFFEF3C7) : mc.alertWarningText;

    return Material(
      color: bg,
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        borderRadius: AppRadii.pillBorder,
        onTap: onPressed,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: AppRadii.pillBorder,
            border: Border.all(
              color: mc.alertWarningBorder.withValues(alpha: isDark ? 0.55 : 0.72),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(icon, size: 15, color: fg),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mcText.labelLarge?.copyWith(
                    color: fg,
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

class _DangerActionButton extends StatelessWidget {
  const _DangerActionButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final isDisabled = onPressed == null;
    final bg = isDisabled ? mc.bgCardSubtle : mc.dangerSolid;
    final fg = isDisabled ? mc.textMuted : Colors.white;
    final border = isDisabled ? mc.borderSubtle : mc.dangerSolid;

    return Material(
      color: bg,
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        borderRadius: AppRadii.pillBorder,
        onTap: onPressed,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: AppRadii.pillBorder,
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.delete_outline_rounded, size: 16, color: fg),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mcText.labelLarge?.copyWith(
                    color: fg,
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

class _FilterTabPill extends StatelessWidget {
  const _FilterTabPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Material(
      color: selected ? mc.brandPrimary : Colors.transparent,
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        borderRadius: AppRadii.pillBorder,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mcText.labelLarge?.copyWith(
                    color: selected ? mc.onBrand : mc.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.black.withValues(alpha: 0.16)
                      : (context.isDarkMode
                          ? Colors.white.withValues(alpha: 0.12)
                          : Colors.black.withValues(alpha: 0.08)),
                  borderRadius: AppRadii.pillBorder,
                ),
                child: Text(
                  '$count',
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

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.alert,
    required this.isUnread,
    required this.isResolved,
    required this.onTapOrientation,
    required this.onResolve,
    required this.onDelete,
  });

  final OfficialAlertsTableData alert;
  final bool isUnread;
  final bool isResolved;
  final VoidCallback onTapOrientation;
  final VoidCallback onResolve;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final starts = alert.startsAtUtc != null
        ? AppDateFormatters.formatAlertDateTime(alert.startsAtUtc!)
        : null;
    final ends = alert.endsAtUtc != null
        ? AppDateFormatters.formatAlertDateTime(alert.endsAtUtc!)
        : null;

    final glass = SolarAtmosphereScope.maybeOf(context)?.palette;
    final accentColor = alert.level >= 3
        ? AppColors.statusDanger
        : (alert.level == 2
            ? AppColors.statusOfflineDot
            : AppColors.statusPendingDot);

    final severityTone = alert.level >= 3
        ? AppBadgeTone.danger
        : (alert.level == 2 ? AppBadgeTone.warning : AppBadgeTone.info);

    return Container(
      decoration: BoxDecoration(
        color: glass?.cardBg ?? mc.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: glass?.cardBorder ?? mc.borderSubtle,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: ColoredBox(color: accentColor),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      AppStatusBadge(
                        label: '${alert.issuerOrg} informa',
                        tone: severityTone,
                      ),
                      AppStatusBadge(
                        label: alert.severity,
                        tone: severityTone,
                      ),
                      if (isUnread)
                        const AppStatusBadge(
                          label: 'Novo',
                          tone: AppBadgeTone.neutral,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    alert.event,
                    style: context.mcText.titleLarge?.copyWith(
                      color: mc.textPrimary,
                    ),
                  ),
                  if (starts != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Início: $starts',
                      style: context.mcText.bodySmall?.copyWith(
                        color: mc.textSecondary,
                      ),
                    ),
                  ],
                  if (ends != null)
                    Text(
                      'Válido até: $ends',
                      style: context.mcText.bodySmall?.copyWith(
                        color: mc.textSecondary,
                      ),
                    ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Ver orientação',
                    icon: AppIconName.shield,
                    variant: AppButtonVariant.softPill,
                    expanded: true,
                    onPressed: onTapOrientation,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: isResolved ? 'Reabrir' : 'Resolver',
                          variant: AppButtonVariant.quiet,
                          onPressed: onResolve,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _DangerActionButton(
                          label: 'Apagar',
                          onPressed: onDelete,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final _alertsPrefsProvider =
    StreamProvider.family<UserPreferencesModel, String>((ref, accountId) {
  return ref
      .watch(accountPreferencesRepositoryProvider)
      .watchPreferences(accountId);
});

/// Central de Notificacoes dentro da aba Alertas e Notificacoes:
/// permite ativar com explicacao simples, escolher categorias (Alertas oficiais,
/// Mudancas no tempo, Manejo e Resumo diario) e testar o envio no celular.
class _NotificationCenterCard extends StatelessWidget {
  const _NotificationCenterCard({
    required this.prefs,
    required this.osPermission,
    required this.expanded,
    required this.testFeedback,
    required this.onToggleExpanded,
    required this.onRequestPermission,
    required this.onToggleMaster,
    required this.onUpdateCategories,
    required this.onSendTest,
    required this.onOpenAllPermissions,
  });

  final UserPreferencesModel prefs;
  final AppPermissionState osPermission;
  final bool expanded;
  final String? testFeedback;
  final VoidCallback onToggleExpanded;
  final VoidCallback onRequestPermission;
  final ValueChanged<bool> onToggleMaster;
  final ValueChanged<NotificationCategoriesPreferences> onUpdateCategories;
  final ValueChanged<String> onSendTest;
  final VoidCallback onOpenAllPermissions;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final cats = prefs.notificationCategories;
    final needsPermission = !osPermission.isGranted &&
        osPermission != AppPermissionState.unavailable;

    return AppCard(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onToggleExpanded,
            child: Row(
              children: [
                const AppIconBadge(icon: AppIconName.bell, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Notificações do Celular',
                        style: context.mcText.titleMedium?.copyWith(
                          color: mc.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Alertas oficiais, mudanças no tempo e horários de manejo',
                        style: context.mcText.bodySmall?.copyWith(
                          color: mc.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                AppStatusBadge(
                  label: needsPermission
                      ? 'Ativar'
                      : (prefs.notificationsEnabled ? 'Ativas' : 'Pausadas'),
                  tone: needsPermission
                      ? AppBadgeTone.warning
                      : (prefs.notificationsEnabled
                          ? AppBadgeTone.brand
                          : AppBadgeTone.neutral),
                ),
              ],
            ),
          ),
          if (expanded) ...[
            const SizedBox(height: 12),
            if (needsPermission) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: mc.alertIconBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: mc.alertWarningBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Receba avisos importantes sem abrir o app',
                      style: context.mcText.titleSmall?.copyWith(
                        color: mc.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Antes de pedir permissão ao celular, explicamos exatamente '
                      'para que usamos os avisos de tempestade, chuva e manejo.',
                      style: context.mcText.bodySmall?.copyWith(
                        color: mc.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    AppButton(
                      label: 'Ativar notificações (com explicação)',
                      icon: AppIconName.bell,
                      expanded: true,
                      onPressed: onRequestPermission,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: prefs.notificationsEnabled,
              onChanged: onToggleMaster,
              title: const Text('Receber notificações do Manejo Certo'),
              subtitle: const Text(
                'Liga ou pausa todos os avisos locais e push deste aparelho.',
              ),
            ),
            if (prefs.notificationsEnabled) ...[
              const Divider(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: cats.officialAlerts,
                onChanged: (v) =>
                    onUpdateCategories(cats.copyWith(officialAlerts: v)),
                title: const Text('Alertas oficiais (INMET / Defesa Civil)'),
                subtitle: const Text(
                  'Avisos de tempestade, granizo, ventos fortes e chuvas intensas.',
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: cats.weatherChanges,
                onChanged: (v) =>
                    onUpdateCategories(cats.copyWith(weatherChanges: v)),
                title: const Text('Mudanças no tempo e chuva chegando'),
                subtitle: const Text(
                  'Avisa quando há chuva forte ou trovoada prevista nas próximas horas.',
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: cats.managementWindows,
                onChanged: (v) =>
                    onUpdateCategories(cats.copyWith(managementWindows: v)),
                title: const Text('Melhores horários de irrigação e pulverização'),
                subtitle: const Text(
                  'Lembra quando a janela de irrigação ou Delta-T está favorável.',
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: cats.dailySummary,
                onChanged: (v) =>
                    onUpdateCategories(cats.copyWith(dailySummary: v)),
                title: const Text('Resumo diário do clima e mercado'),
                subtitle: const Text(
                  'Boletim curto pela manhã com previsão do dia e cotações.',
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Testar como a notificação aparece no celular:',
                style: context.mcText.labelSmall?.copyWith(
                  color: mc.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Tempo',
                      variant: AppButtonVariant.quiet,
                      onPressed: () => onSendTest('weather'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: AppButton(
                      label: 'Manejo',
                      variant: AppButtonVariant.quiet,
                      onPressed: () => onSendTest('management'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: AppButton(
                      label: 'Alerta',
                      variant: AppButtonVariant.quiet,
                      onPressed: () => onSendTest('urgent'),
                    ),
                  ),
                ],
              ),
              if (testFeedback != null) ...[
                const SizedBox(height: 8),
                Text(
                  testFeedback!,
                  style: context.mcText.bodySmall?.copyWith(
                    color: mc.brandSoftText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 10),
            AppButton(
              label: 'Ver explicação de todas as permissões',
              icon: AppIconName.shield,
              variant: AppButtonVariant.softPill,
              expanded: true,
              onPressed: onOpenAllPermissions,
            ),
          ],
        ],
        ),
      ),
    );
  }
}
