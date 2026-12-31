import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/permissions/app_permissions_service.dart';
import '../../../../core/theme/theme.dart';
import '../../../../data/models/auth_models.dart';
import '../../../../shared/widgets/widgets.dart';
import '../auth_controller.dart';

/// Central explicativa e tranquila de permissoes do aparelho.
///
/// Sempre explica em linguagem simples, direta e sem jargao:
/// 1. Para que o Manejo Certo precisa daquela permissao;
/// 2. O que o aplicativo NAO faz com ela;
/// 3. Permite ativar, recusar ou abrir os ajustes do celular a qualquer momento.
class PermissionsConsentSheet extends ConsumerStatefulWidget {
  const PermissionsConsentSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const PermissionsConsentSheet(),
    );
  }

  /// Explica com calma porque pedimos Notificacoes antes de abrir o aviso do sistema.
  static Future<bool> explainAndRequestNotifications(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final service = ref.read(appPermissionsServiceProvider);
    final current = await service.readStatus();
    if (current.notifications.isGranted) return true;
    if (!context.mounted) return false;

    final proceed = await _showSinglePermissionDialog(
      context,
      icon: AppIconName.bell,
      title: 'Receber avisos de alertas e tempo',
      whyWeUseIt:
          'Usamos notificações para avisar você sobre alertas oficiais de tempestade ou granizo, '
          'chuva chegando na propriedade e os melhores horários de irrigação e pulverização.',
      whatWeNeverDo:
          'Nunca enviamos propaganda nem mensagens repetitivas. Você escolhe cada tipo de aviso '
          'e pode desligar quando quiser.',
      isPermanentlyDenied:
          current.notifications == AppPermissionState.permanentlyDenied,
      confirmLabel: current.notifications == AppPermissionState.permanentlyDenied
          ? 'Abrir ajustes do celular'
          : 'Permitir notificações',
    );
    if (!proceed) return false;

    if (current.notifications == AppPermissionState.permanentlyDenied) {
      await service.openSystemSettings();
      return false;
    }
    final result = await service.requestNotifications();
    return result.isGranted;
  }

  /// Explica com calma porque pedimos GPS opcional antes de abrir o aviso do sistema.
  static Future<bool> explainAndRequestLocation(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final service = ref.read(appPermissionsServiceProvider);
    final current = await service.readStatus();
    if (current.location.isGranted) return true;
    if (!context.mounted) return false;

    final proceed = await _showSinglePermissionDialog(
      context,
      icon: AppIconName.location,
      title: 'Usar sua localização atual (opcional)',
      whyWeUseIt:
          'Usamos o GPS apenas neste momento para posicionar o PIN do mapa na sua propriedade '
          'e encontrar a estação meteorológica mais próxima de você.',
      whatWeNeverDo:
          'Não rastreamos você em segundo plano. O ponto da propriedade é enviado a serviços de '
          'clima e mapa, como Open-Meteo e OpenStreetMap, sem seu nome nem sua conta. '
          'Se preferir, você pode digitar seu CEP ou município manualmente.',
      isPermanentlyDenied:
          current.location == AppPermissionState.permanentlyDenied,
      confirmLabel: current.location == AppPermissionState.permanentlyDenied
          ? 'Abrir ajustes do celular'
          : 'Permitir localização agora',
    );
    if (!proceed) return false;

    if (current.location == AppPermissionState.permanentlyDenied) {
      await service.openSystemSettings();
      return false;
    }
    final result = await service.requestLocation();
    return result.isGranted;
  }

  static Future<bool> _showSinglePermissionDialog(
    BuildContext context, {
    required AppIconName icon,
    required String title,
    required String whyWeUseIt,
    required String whatWeNeverDo,
    required bool isPermanentlyDenied,
    required String confirmLabel,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final mc = ctx.mcColors;
        return Container(
          decoration: BoxDecoration(
            color: mc.bgCardStrong,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadii.hero),
            ),
            border: Border.all(color: mc.borderSubtle),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            20 + MediaQuery.paddingOf(ctx).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: mc.divider,
                    borderRadius: AppRadii.pillBorder,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  AppIconBadge(icon: icon, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: ctx.mcText.titleLarge?.copyWith(
                        color: mc.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: mc.bgCardSubtle,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: mc.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Para que usamos',
                      style: ctx.mcText.labelLarge?.copyWith(
                        color: mc.brandSoftText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      whyWeUseIt,
                      style: ctx.mcText.bodyMedium?.copyWith(
                        color: mc.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Sua tranquilidade',
                      style: ctx.mcText.labelLarge?.copyWith(
                        color: mc.infoText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      whatWeNeverDo,
                      style: ctx.mcText.bodySmall?.copyWith(
                        color: mc.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isPermanentlyDenied) ...[
                const SizedBox(height: 10),
                Text(
                  'Esta permissão está bloqueada nas configurações do aparelho. '
                  'Ao tocar abaixo, abriremos os ajustes do Manejo Certo para você ativá-la se quiser.',
                  style: ctx.mcText.bodySmall?.copyWith(
                    color: mc.alertWarningText,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              AppButton(
                label: confirmLabel,
                expanded: true,
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
              const SizedBox(height: 8),
              AppButton(
                label: 'Agora não',
                variant: AppButtonVariant.quiet,
                expanded: true,
                onPressed: () => Navigator.of(ctx).pop(false),
              ),
            ],
          ),
        );
      },
    );
    return result == true;
  }

  @override
  ConsumerState<PermissionsConsentSheet> createState() =>
      _PermissionsConsentSheetState();
}

class _PermissionsConsentSheetState
    extends ConsumerState<PermissionsConsentSheet> {
  late bool _geolocation;
  late bool _weatherAlerts;
  late bool _telemetry;
  bool _saving = false;
  AppPermissionsSnapshot _osStatus = const AppPermissionsSnapshot();

  @override
  void initState() {
    super.initState();
    final current = ref.read(authSessionProvider).permissions;
    _geolocation = current?.geolocationGranted ?? false;
    _weatherAlerts = current?.weatherAlertsAccepted ?? true;
    _telemetry = current?.telemetryAccepted ?? false;
    _refreshOsStatus();
  }

  Future<void> _refreshOsStatus() async {
    final snap = await ref.read(appPermissionsServiceProvider).readStatus();
    if (!mounted) return;
    setState(() => _osStatus = snap);
  }

  Future<void> _save({
    required bool geo,
    required bool alerts,
    required bool telemetry,
  }) async {
    setState(() => _saving = true);
    final permService = ref.read(appPermissionsServiceProvider);

    var effectiveGeo = geo;
    if (geo && !_osStatus.location.isGranted) {
      final res = await permService.requestLocation();
      effectiveGeo = res.isGranted || res == AppPermissionState.unavailable;
    }

    var effectiveAlerts = alerts;
    if (alerts && !_osStatus.notifications.isGranted) {
      final res = await permService.requestNotifications();
      effectiveAlerts = res.isGranted || res == AppPermissionState.unavailable;
    }

    await ref.read(authSessionProvider.notifier).savePermissions(
          UserPermissionsConsent(
            geolocationGranted: effectiveGeo,
            cookiesAccepted: true,
            weatherAlertsAccepted: effectiveAlerts,
            telemetryAccepted: telemetry,
            acceptedAtUtc: DateTime.now().toUtc(),
          ),
        );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: mc.bgCardStrong,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadii.hero),
          ),
          border: Border.all(color: mc.borderSubtle),
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          20 + MediaQuery.paddingOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: mc.divider,
                    borderRadius: AppRadii.pillBorder,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const AppIconBadge(icon: AppIconName.shield, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Permissões do Celular',
                          style: context.mcText.titleLarge,
                        ),
                        Text(
                          'Tudo explicado de forma simples. Você decide o que ativar.',
                          style: context.mcText.bodySmall?.copyWith(
                            color: mc.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _PermissionExplainerTile(
                icon: AppIconName.bell,
                title: 'Notificações (Alertas, Tempo e Manejo)',
                why: 'Avisa sobre tempestades, alertas oficiais INMET/Defesa Civil, '
                    'chuva chegando e melhores horários de irrigação e pulverização.',
                reassurance: 'Sem propaganda. Você escolhe cada tipo de aviso.',
                badgeLabel: _osStatus.notifications.badgeLabel,
                badgeTone: _osStatus.notifications.isGranted
                    ? AppBadgeTone.brand
                    : AppBadgeTone.warning,
                value: _weatherAlerts,
                onChanged: (v) => setState(() => _weatherAlerts = v),
              ),
              const SizedBox(height: 10),
              _PermissionExplainerTile(
                icon: AppIconName.location,
                title: 'Localização GPS (Opcional)',
                why: 'Ajuda a posicionar o PIN do mapa na sua propriedade e achar '
                    'estações meteorológicas próximas mais rápido.',
                reassurance:
                    'Só é usada quando você pede. Nunca rastreia em segundo plano.',
                badgeLabel: _osStatus.location.badgeLabel,
                badgeTone: _osStatus.location.isGranted
                    ? AppBadgeTone.brand
                    : AppBadgeTone.neutral,
                value: _geolocation,
                onChanged: (v) => setState(() => _geolocation = v),
              ),
              const SizedBox(height: 10),
              const _PermissionExplainerTile(
                icon: AppIconName.compass,
                title: 'Sensores do aparelho (Bússola e Céu)',
                why: 'Faz a bússola de vento girar conforme você vira o celular e '
                    'dá profundidade suave ao céu animado.',
                reassurance: 'Funciona 100% no seu celular, sem enviar nada para fora.',
                badgeLabel: '100% local',
                badgeTone: AppBadgeTone.info,
              ),
              const SizedBox(height: 10),
              const _PermissionExplainerTile(
                icon: AppIconName.wifi,
                title: 'Modo Offline e Banco Local',
                why: 'Guarda previsões, alertas e suas localizações para o app abrir '
                    'mesmo sem sinal na roça.',
                reassurance: 'Essencial para o aplicativo funcionar offline.',
                badgeLabel: 'Essencial',
                badgeTone: AppBadgeTone.brand,
              ),
              const SizedBox(height: 10),
              _PermissionExplainerTile(
                icon: AppIconName.chart,
                title: 'Melhoria do App (Opcional)',
                why: 'Envia apenas estatísticas anônimas de estabilidade para corrigirmos falhas.',
                reassurance: 'Nenhum dado pessoal ou da sua lavoura é compartilhado.',
                badgeLabel: _telemetry ? 'Ativa' : 'Opcional',
                badgeTone: _telemetry ? AppBadgeTone.brand : AppBadgeTone.neutral,
                value: _telemetry,
                onChanged: (v) => setState(() => _telemetry = v),
              ),
              if (_osStatus.notifications ==
                      AppPermissionState.permanentlyDenied ||
                  _osStatus.location ==
                      AppPermissionState.permanentlyDenied) ...[
                const SizedBox(height: 12),
                AppButton(
                  label: 'Abrir configurações do celular',
                  icon: AppIconName.settings,
                  variant: AppButtonVariant.quiet,
                  expanded: true,
                  onPressed: () async {
                    await ref
                        .read(appPermissionsServiceProvider)
                        .openSystemSettings();
                    await _refreshOsStatus();
                  },
                ),
              ],
              const SizedBox(height: 16),
              AppButton(
                label: 'Salvar minhas escolhas',
                loading: _saving,
                expanded: true,
                onPressed: _saving
                    ? null
                    : () => _save(
                          geo: _geolocation,
                          alerts: _weatherAlerts,
                          telemetry: _telemetry,
                        ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Só o essencial',
                      variant: AppButtonVariant.quiet,
                      onPressed: _saving
                          ? null
                          : () => _save(
                                geo: false,
                                alerts: false,
                                telemetry: false,
                              ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppButton(
                      label: 'Ativar recomendadas',
                      variant: AppButtonVariant.softPill,
                      onPressed: _saving
                          ? null
                          : () => _save(
                                geo: true,
                                alerts: true,
                                telemetry: false,
                              ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionExplainerTile extends StatelessWidget {
  const _PermissionExplainerTile({
    required this.icon,
    required this.title,
    required this.why,
    required this.reassurance,
    required this.badgeLabel,
    required this.badgeTone,
    this.value,
    this.onChanged,
  });

  final AppIconName icon;
  final String title;
  final String why;
  final String reassurance;
  final String badgeLabel;
  final AppBadgeTone badgeTone;
  final bool? value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: mc.bgCardSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: mc.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(icon, size: 18, color: mc.brandSoftText),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: context.mcText.titleSmall?.copyWith(
                    color: mc.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (value != null && onChanged != null)
                Switch.adaptive(value: value!, onChanged: onChanged)
              else
                AppStatusBadge(label: badgeLabel, tone: badgeTone),
            ],
          ),
          if (value != null && onChanged != null) ...[
            const SizedBox(height: 4),
            AppStatusBadge(label: badgeLabel, tone: badgeTone),
          ],
          const SizedBox(height: 6),
          Text(
            why,
            style: context.mcText.bodySmall?.copyWith(
              color: mc.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            reassurance,
            style: context.mcText.labelSmall?.copyWith(
              color: mc.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
