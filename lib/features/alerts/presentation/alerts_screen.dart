import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../data/local/app_database.dart';
import '../../../data/local/database_providers.dart';
import '../../../shared/widgets/widgets.dart';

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

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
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
                  'Alertas',
                  style: context.mcText.headlineLarge?.copyWith(
                    color: mc.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Avisos oficiais da propriedade (INMET e Defesa Civil). '
                  'Configure notificações do celular em Preferências.',
                  style: context.mcText.bodyMedium?.copyWith(
                    color: mc.textSecondary,
                  ),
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
