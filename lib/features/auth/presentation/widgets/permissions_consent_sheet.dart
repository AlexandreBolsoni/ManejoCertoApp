import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../../../../data/models/auth_models.dart';
import '../../../../shared/widgets/widgets.dart';
import '../auth_controller.dart';

/// Bottom sheet granular de permissoes e privacidade (paridade `PermissionsBottomBanner.tsx` + opt-in Q8).
class PermissionsConsentSheet extends ConsumerStatefulWidget {
  const PermissionsConsentSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const PermissionsConsentSheet(),
    );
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

  @override
  void initState() {
    super.initState();
    final current = ref.read(authSessionProvider).permissions;
    _geolocation = current?.geolocationGranted ?? false;
    _weatherAlerts = current?.weatherAlertsAccepted ?? true;
    _telemetry = current?.telemetryAccepted ?? false;
  }

  Future<void> _save({
    required bool geo,
    required bool alerts,
    required bool telemetry,
  }) async {
    setState(() => _saving = true);
    await ref.read(authSessionProvider.notifier).savePermissions(
          UserPermissionsConsent(
            geolocationGranted: geo,
            cookiesAccepted: true,
            weatherAlertsAccepted: alerts,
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
                  const AppIconBadge(icon: AppIconName.shield, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Permissões e Privacidade',
                          style: context.mcText.titleLarge,
                        ),
                        Text(
                          'Você controla o uso de GPS, alertas e telemetria.',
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
              const ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Banco local e sessão offline'),
                subtitle: Text('Necessário para cache e sincronização segura.'),
                trailing: AppStatusBadge(
                  label: 'Essencial',
                  tone: AppBadgeTone.brand,
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _geolocation,
                onChanged: (v) => setState(() => _geolocation = v),
                title: const Text('Localização GPS'),
                subtitle:
                    const Text('Localizar estações próximas e centralizar mapa.'),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _weatherAlerts,
                onChanged: (v) => setState(() => _weatherAlerts = v),
                title: const Text('Alertas Severos e Raios'),
                subtitle:
                    const Text('Receber avisos meteorológicos da sua região.'),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _telemetry,
                onChanged: (v) => setState(() => _telemetry = v),
                title: const Text('Telemetria Agrícola (opt-in)'),
                subtitle: const Text(
                  'Ajuda a melhorar estabilidade e métricas sem dados pessoais.',
                ),
              ),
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
                      label: 'Recusar opcionais',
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
                      label: 'Aceitar tudo',
                      variant: AppButtonVariant.softPill,
                      onPressed: _saving
                          ? null
                          : () => _save(
                                geo: true,
                                alerts: true,
                                telemetry: true,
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
