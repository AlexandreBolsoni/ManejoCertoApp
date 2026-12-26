import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/agronomy/crop_models.dart';
import '../../../core/agronomy/irrigation_level2_models.dart';
import '../../../core/theme/theme.dart';
import '../../../data/data_providers.dart';

/// Abre o bottom sheet de configuracao do talhao (Irrigacao Nivel 2 — FAO-56).
Future<void> showIrrigationLevel2ProfileSheet(
  BuildContext context, {
  required String accountId,
  required String locationId,
  required String propertyName,
  required CropNormalizedProfile crop,
  IrrigationFieldProfile? currentProfile,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _IrrigationProfileSheet(
      accountId: accountId,
      locationId: locationId,
      propertyName: propertyName,
      crop: crop,
      initialProfile: currentProfile,
    ),
  );
}

/// Abre o bottom sheet rapido para registrar uma irrigacao aplicada (mm)
/// e consultar/desfazer registros recentes do talhao.
Future<void> showRecordIrrigationSheet(
  BuildContext context, {
  required String accountId,
  required String locationId,
  required double systemEfficiency,
  required String systemLabel,
  required List<IrrigationAppliedEvent> recentEvents,
  double? suggestedGrossMm,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RecordIrrigationSheet(
      accountId: accountId,
      locationId: locationId,
      systemEfficiency: systemEfficiency,
      systemLabel: systemLabel,
      recentEvents: recentEvents,
      suggestedGrossMm: suggestedGrossMm,
    ),
  );
}

class _IrrigationProfileSheet extends ConsumerStatefulWidget {
  const _IrrigationProfileSheet({
    required this.accountId,
    required this.locationId,
    required this.propertyName,
    required this.crop,
    this.initialProfile,
  });

  final String accountId;
  final String locationId;
  final String propertyName;
  final CropNormalizedProfile crop;
  final IrrigationFieldProfile? initialProfile;

  @override
  ConsumerState<_IrrigationProfileSheet> createState() =>
      _IrrigationProfileSheetState();
}

class _IrrigationProfileSheetState
    extends ConsumerState<_IrrigationProfileSheet> {
  late IrrigationSystemType _system;
  late CropPhenologicalStage _stage;
  late SoilTextureClass _soil;
  late int _rootDepthCm;
  late bool _enabled;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile ??
        IrrigationFieldProfile.defaultForLocation(widget.locationId);
    _system = p.systemType;
    _stage = p.stage;
    _soil = p.soilTexture;
    _rootDepthCm = p.rootDepthCm;
    _enabled = widget.initialProfile?.isEnabled ?? true;
  }

  IrrigationFieldProfile get _draft => IrrigationFieldProfile(
        locationId: widget.locationId,
        systemType: _system,
        stage: _stage,
        soilTexture: _soil,
        rootDepthCm: _rootDepthCm,
        updatedAtUtc: DateTime.now().toUtc(),
        isEnabled: _enabled,
      );

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(irrigationLevel2RepositoryProvider).saveProfile(
            accountId: widget.accountId,
            profile: _draft,
          );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final draft = _draft;
    final kc = draft.kcForCrop(widget.crop);
    final raw = draft.rawMmFor(widget.crop);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      margin: EdgeInsets.only(top: 48, bottom: bottomInset),
      decoration: BoxDecoration(
        color: mc.bgCardStrong,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: mc.borderSubtle),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 38,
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Irrigação Nível 2 · Talhão',
                          style: context.mcText.titleMedium?.copyWith(
                            color: mc.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${widget.propertyName} · ${widget.crop.name}',
                          style: context.mcText.bodySmall?.copyWith(
                            color: mc.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _enabled,
                    onChanged: (v) => setState(() => _enabled = v),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Sistema de irrigação',
                style: context.mcText.labelMedium?.copyWith(
                  color: mc.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in IrrigationSystemType.values)
                    ChoiceChip(
                      label: Text('${s.labelPt} (${s.efficiencyPct}%)'),
                      selected: _system == s,
                      onSelected: (_) => setState(() => _system = s),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Estágio atual da cultura (define o Kc)',
                style: context.mcText.labelMedium?.copyWith(
                  color: mc.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final st in CropPhenologicalStage.values)
                    ChoiceChip(
                      label: Text(st.labelPt),
                      selected: _stage == st,
                      onSelected: (_) => setState(() => _stage = st),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Textura predominante do solo (FAO-56)',
                style: context.mcText.labelMedium?.copyWith(
                  color: mc.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final soil in SoilTextureClass.values)
                    ChoiceChip(
                      label: Text(soil.labelPt),
                      selected: _soil == soil,
                      onSelected: (_) => setState(() => _soil = soil),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _soil.descriptionPt,
                style: context.mcText.labelSmall?.copyWith(
                  color: mc.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Profundidade efetiva das raízes',
                    style: context.mcText.labelMedium?.copyWith(
                      color: mc.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '$_rootDepthCm cm',
                    style: context.mcText.labelMedium?.copyWith(
                      color: mc.brandSoftText,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              Slider(
                value: _rootDepthCm.toDouble(),
                min: 20,
                max: 100,
                divisions: 16,
                label: '$_rootDepthCm cm',
                onChanged: (v) => setState(() => _rootDepthCm = v.round()),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: mc.bgCardSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: mc.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Parâmetros calculados (FAO-56)',
                      style: context.mcText.labelSmall?.copyWith(
                        color: mc.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kc efetivo: ${kc.toStringAsFixed(2).replaceAll('.', ',')} · '
                      'TAW: ${draft.tawMm.toStringAsFixed(1).replaceAll('.', ',')} mm · '
                      'RAW (gatilho): ${raw.toStringAsFixed(1).replaceAll('.', ',')} mm · '
                      'Eficiência: ${_system.efficiencyPct}%',
                      style: context.mcText.bodySmall?.copyWith(
                        color: mc.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(
                  _saving
                      ? 'Salvando...'
                      : (_enabled
                          ? 'Salvar e ativar Nível 2'
                          : 'Salvar (manter Nível 1)'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordIrrigationSheet extends ConsumerStatefulWidget {
  const _RecordIrrigationSheet({
    required this.accountId,
    required this.locationId,
    required this.systemEfficiency,
    required this.systemLabel,
    required this.recentEvents,
    this.suggestedGrossMm,
  });

  final String accountId;
  final String locationId;
  final double systemEfficiency;
  final String systemLabel;
  final List<IrrigationAppliedEvent> recentEvents;
  final double? suggestedGrossMm;

  @override
  ConsumerState<_RecordIrrigationSheet> createState() =>
      _RecordIrrigationSheetState();
}

class _RecordIrrigationSheetState
    extends ConsumerState<_RecordIrrigationSheet> {
  late final TextEditingController _mmController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final initVal = (widget.suggestedGrossMm != null &&
            widget.suggestedGrossMm! >= 1.0)
        ? widget.suggestedGrossMm!.toStringAsFixed(1).replaceAll('.', ',')
        : '10';
    _mmController = TextEditingController(text: initVal);
  }

  @override
  void dispose() {
    _mmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final parsed = double.tryParse(_mmController.text.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0 || parsed > 200) return;
    setState(() => _saving = true);
    try {
      await ref.read(irrigationLevel2RepositoryProvider).recordIrrigation(
            accountId: widget.accountId,
            locationId: widget.locationId,
            grossDepthMm: parsed,
            systemEfficiency: widget.systemEfficiency,
          );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final effPct = (widget.systemEfficiency * 100).round();

    return Container(
      margin: EdgeInsets.only(top: 64, bottom: bottomInset),
      decoration: BoxDecoration(
        color: mc.bgCardStrong,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: mc.borderSubtle),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: mc.borderSubtle,
                    borderRadius: AppRadii.pillBorder,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Registrar irrigação aplicada',
                style: context.mcText.titleMedium?.copyWith(
                  color: mc.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Sistema: ${widget.systemLabel} (eficiência $effPct%). O registro recalibra a depleção estimada do balanço FAO-56.',
                style: context.mcText.bodySmall?.copyWith(
                  color: mc.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final preset in const [5, 10, 15, 20, 25])
                    ActionChip(
                      label: Text('$preset mm'),
                      onPressed: () =>
                          setState(() => _mmController.text = '$preset'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _mmController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Lâmina bruta aplicada (mm)',
                  hintText: 'Ex.: 12,5',
                  suffixText: 'mm',
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: Text(_saving ? 'Registrando...' : 'Confirmar irrigação'),
              ),
              if (widget.recentEvents.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Registros recentes (toque na lixeira para desfazer)',
                  style: context.mcText.labelSmall?.copyWith(
                    color: mc.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                for (final ev in widget.recentEvents.take(4))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${ev.grossDepthMm.toStringAsFixed(1).replaceAll('.', ',')} mm bruto '
                      '(~${ev.netDepthMm.toStringAsFixed(1).replaceAll('.', ',')} mm líquido)',
                      style: context.mcText.bodySmall?.copyWith(
                        color: mc.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${ev.appliedAtUtc.toLocal().day.toString().padLeft(2, '0')}/'
                      '${ev.appliedAtUtc.toLocal().month.toString().padLeft(2, '0')} às '
                      '${ev.appliedAtUtc.toLocal().hour.toString().padLeft(2, '0')}:'
                      '${ev.appliedAtUtc.toLocal().minute.toString().padLeft(2, '0')}',
                      style: context.mcText.labelSmall?.copyWith(
                        color: mc.textMuted,
                      ),
                    ),
                    trailing: IconButton(
                      icon: Icon(Icons.delete_outline_rounded,
                          size: 18, color: mc.textSecondary),
                      onPressed: () async {
                        await ref
                            .read(irrigationLevel2RepositoryProvider)
                            .deleteIrrigationEvent(
                              accountId: widget.accountId,
                              locationId: widget.locationId,
                              eventId: ev.id,
                            );
                        if (context.mounted) Navigator.of(context).pop();
                      },
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
