import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notifications/push_notification_service.dart';
import '../../core/permissions/app_permissions_service.dart';
import '../../core/theme/theme.dart';
import '../../data/data_providers.dart';
import '../../data/models/account_models.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/widgets/permissions_consent_sheet.dart';
import 'app_badge.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_icon.dart';

/// Card unificado e retratil de **Notificacoes do Celular e Alertas**
/// (exibido em Preferencias e no hub Mais, removendo poluicao da aba Alertas).
class NotificationPreferencesCard extends ConsumerStatefulWidget {
  const NotificationPreferencesCard({
    super.key,
    this.initiallyExpanded = true,
    this.highlighted = false,
  });

  final bool initiallyExpanded;
  final bool highlighted;

  @override
  ConsumerState<NotificationPreferencesCard> createState() =>
      _NotificationPreferencesCardState();
}

class _NotificationPreferencesCardState
    extends ConsumerState<NotificationPreferencesCard> {
  late bool _expanded;
  AppPermissionsSnapshot _permStatus = const AppPermissionsSnapshot();
  String? _testFeedback;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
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
    final prefs = ref.watch(_notifPrefsProvider(accountId)).value ??
        const UserPreferencesModel();
    final cats = prefs.notificationCategories;
    final osPermission = _permStatus.notifications;
    final needsPermission = !osPermission.isGranted &&
        osPermission != AppPermissionState.unavailable;

    return AppCard(
      highlighted: widget.highlighted,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    const AppIconBadge(icon: AppIconName.bell, size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Notificações e Alertas no Celular',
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
                    const SizedBox(width: 4),
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: mc.textMuted,
                    ),
                  ],
                ),
              ),
            ),
            if (_expanded) ...[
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
                        onPressed: () async {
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
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: prefs.notificationsEnabled,
                onChanged: (enabled) async {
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
                title: const Text('Receber notificações do Manejo Certo'),
                subtitle: const Text(
                  'Liga ou pausa todos os avisos em segundo plano e alertas deste aparelho.',
                ),
              ),
              if (prefs.notificationsEnabled) ...[
                const Divider(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: cats.officialAlerts,
                  onChanged: (v) => _savePrefs(
                    accountId,
                    prefs.copyWith(
                      notificationCategories: cats.copyWith(officialAlerts: v),
                    ),
                  ),
                  title: const Text('Alertas oficiais (INMET / Defesa Civil)'),
                  subtitle: const Text(
                    'Avisos de tempestade, onda de calor, granizo e ventos fortes (sem repetir o mesmo alerta).',
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: cats.weatherChanges,
                  onChanged: (v) => _savePrefs(
                    accountId,
                    prefs.copyWith(
                      notificationCategories: cats.copyWith(weatherChanges: v),
                    ),
                  ),
                  title: const Text('Mudanças no tempo e chuva chegando'),
                  subtitle: const Text(
                    'Avisa quando há chuva forte ou trovoada prevista nas próximas horas.',
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: cats.managementWindows,
                  onChanged: (v) => _savePrefs(
                    accountId,
                    prefs.copyWith(
                      notificationCategories:
                          cats.copyWith(managementWindows: v),
                    ),
                  ),
                  title: const Text('Melhores horários de irrigação e pulverização'),
                  subtitle: const Text(
                    'Lembra quando a janela de irrigação ou Delta-T está favorável.',
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: cats.dailySummary,
                  onChanged: (v) => _savePrefs(
                    accountId,
                    prefs.copyWith(
                      notificationCategories: cats.copyWith(dailySummary: v),
                    ),
                  ),
                  title: const Text('Resumo diário do clima'),
                  subtitle: const Text(
                    'Boletim curto pela manhã com previsão do dia (máx. 1 vez por dia).',
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: prefs.simpleLanguageAlerts,
                  onChanged: (v) => _savePrefs(
                    accountId,
                    prefs.copyWith(simpleLanguageAlerts: v),
                  ),
                  title: const Text('Alertas em linguagem simples'),
                  subtitle: const Text(
                    'Explica o risco de forma direta no campo, sem termos técnicos.',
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
                        onPressed: () => _sendTest(context, 'weather'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: AppButton(
                        label: 'Manejo',
                        variant: AppButtonVariant.quiet,
                        onPressed: () => _sendTest(context, 'management'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: AppButton(
                        label: 'Alerta',
                        variant: AppButtonVariant.quiet,
                        onPressed: () => _sendTest(context, 'urgent'),
                      ),
                    ),
                  ],
                ),
                if (_testFeedback != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _testFeedback!,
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
                onPressed: () async {
                  await PermissionsConsentSheet.show(context);
                  await _refreshPermissions();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _sendTest(BuildContext context, String category) async {
    if (!_permStatus.notifications.isGranted &&
        _permStatus.notifications != AppPermissionState.unavailable) {
      final ok = await PermissionsConsentSheet.explainAndRequestNotifications(
        context,
        ref,
      );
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
  }
}

final _notifPrefsProvider =
    StreamProvider.family<UserPreferencesModel, String>((ref, accountId) {
  return ref
      .watch(accountPreferencesRepositoryProvider)
      .watchPreferences(accountId);
});
