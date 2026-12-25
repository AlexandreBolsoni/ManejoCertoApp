import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme_extension.dart';
import '../../core/utils/date_formatters.dart';
import '../../data/data_providers.dart';
import '../../features/auth/presentation/auth_controller.dart';
import 'app_button.dart';
import 'app_icon.dart';

/// Bottom sheet real acionado pelo botao flutuante verde "Choveu?".
///
/// Regras:
/// - Usa o horario real do aparelho (`DateTime.now()`), nunca `"14:32"` fixo (Q4).
/// - Persiste append-only no SQLite (`rain_reports`) e na outbox transacional (Q6).
class RainFeedbackSheet extends ConsumerStatefulWidget {
  const RainFeedbackSheet({super.key, this.locationId});

  final String? locationId;

  static Future<void> show(BuildContext context, {String? locationId}) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RainFeedbackSheet(locationId: locationId),
    );
  }

  @override
  ConsumerState<RainFeedbackSheet> createState() => _RainFeedbackSheetState();
}

class _RainFeedbackSheetState extends ConsumerState<RainFeedbackSheet> {
  final _mmCtrl = TextEditingController();
  bool? _didRain;
  bool _saving = false;
  late final DateTime _openedAt;

  @override
  void initState() {
    super.initState();
    _openedAt = DateTime.now();
  }

  @override
  void dispose() {
    _mmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final didRain = _didRain;
    if (didRain == null || _saving) return;

    setState(() => _saving = true);
    final rawMm = _mmCtrl.text.trim().replaceAll(',', '.');
    final volumeMm = didRain ? double.tryParse(rawMm) : null;
    final auth = ref.read(authSessionProvider);
    final accountId = auth.user?.uid ?? 'guest';
    final locationId = widget.locationId ?? 'default';

    await ref.read(weatherRepositoryProvider).submitRainReport(
          accountId: accountId,
          locationId: locationId,
          didRain: didRain,
          volumeMm: (volumeMm != null && volumeMm >= 0 && volumeMm <= 500)
              ? volumeMm
              : null,
          measuredAtUtc: _openedAt.toUtc(),
        );

    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          didRain
              ? 'Chuva registrada às ${AppDateFormatters.formatClock(_openedAt)} · salvo offline.'
              : 'Registro "Sem chuva" salvo neste aparelho.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final clockLabel = AppDateFormatters.formatClock(_openedAt);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      decoration: BoxDecoration(
        color: mc.bgCardStrong,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: mc.borderHighlight),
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
                  color: mc.borderSubtle,
                  borderRadius: AppRadii.pillBorder,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: mc.brandSoftBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: AppIcon(
                    AppIconName.cloudRain,
                    size: 20,
                    color: mc.brandSoftText,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Choveu na sua lavoura?',
                        style: context.mcText.titleLarge,
                      ),
                      Text(
                        'Registro local às $clockLabel (funciona offline).',
                        style: context.mcText.bodySmall?.copyWith(
                          color: mc.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _ChoicePill(
                    label: 'Sim, choveu',
                    icon: AppIconName.cloudRain,
                    selected: _didRain == true,
                    onTap: () => setState(() => _didRain = true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ChoicePill(
                    label: 'Não choveu',
                    icon: AppIconName.sun,
                    selected: _didRain == false,
                    onTap: () => setState(() => _didRain = false),
                  ),
                ),
              ],
            ),
            if (_didRain == true) ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _mmCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Volume estimado no pluviômetro (mm, opcional)',
                  hintText: 'Ex.: 12,5',
                  filled: true,
                  fillColor: mc.inputBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: mc.borderSubtle),
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: _saving ? 'Salvando...' : 'Salvar registro',
              icon: AppIconName.check,
              expanded: true,
              loading: _saving,
              onPressed: _didRain == null ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final AppIconName icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Material(
      color: selected ? mc.brandPrimary : mc.bgCardSubtle,
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        borderRadius: AppRadii.pillBorder,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: AppRadii.pillBorder,
            border: Border.all(
              color: selected ? mc.brandPrimary : mc.borderSubtle,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(
                icon,
                size: 16,
                color: selected ? mc.onBrand : mc.textPrimary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mcText.labelLarge?.copyWith(
                    color: selected ? mc.onBrand : mc.textPrimary,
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
