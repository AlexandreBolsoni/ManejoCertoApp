import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/agronomy/crop_knowledge_base.dart';
import '../../../core/agronomy/crop_models.dart';
import '../../../core/network/network.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/input_sanitizer.dart';
import '../../../core/utils/result.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/auth_models.dart';
import '../../../data/models/geo_models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/widgets/location_picker_map.dart';
import '../../auth/presentation/widgets/permissions_consent_sheet.dart';

/// Tela `/configurar-localizacao` redesenhada com simetria bilateral estrita:
/// - Cabecalho simetrico (`44dp` Voltar | BrandLogo central | `44dp` Permissoes);
/// - Indicador visual 50/50 das 2 etapas (`1 · Local e Mapa` | `2 · Lavoura e Culturas`);
/// - Campos 100% uniformes com rotulo acima da caixa;
/// - Barra inferior fixa (`Bottom CTA Bar`) mantendo o botao de salvar sempre a mao.
class LocationSetupScreen extends ConsumerStatefulWidget {
  const LocationSetupScreen({super.key, this.initialLocation});

  final SavedLocationModel? initialLocation;

  @override
  ConsumerState<LocationSetupScreen> createState() =>
      _LocationSetupScreenState();
}

class _LocationSetupScreenState extends ConsumerState<LocationSetupScreen> {
  static const List<String> _quickPopularCrops = [
    'Café Conilon',
    'Café Arábica',
    'Banana da Terra',
    'Pimenta-do-reino',
    'Cacau',
    'Tomate',
  ];

  final _cepCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _propertyCtrl = TextEditingController();
  final _areaCtrl = TextEditingController(text: '10');
  final _cropCtrl = TextEditingController();

  List<PostalCodeEntry> _suggestions = const [];
  List<CropNormalizedProfile> _cropSuggestions = const [];
  final List<String> _selectedCrops = [];
  PostalCodeEntry? _selected;
  double _pinLat = -19.9355;
  double _pinLon = -40.6003;
  bool _busy = false;
  String? _statusMessage;

  bool get _isEditing => widget.initialLocation != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialLocation;
    if (initial != null) {
      _cepCtrl.text = initial.cep;
      _searchCtrl.text = '${initial.city}, ${initial.stateUf}';
      _propertyCtrl.text = initial.propertyName;
      _areaCtrl.text = initial.areaHa
          .toStringAsFixed(
            initial.areaHa == initial.areaHa.roundToDouble() ? 0 : 1,
          )
          .replaceAll('.', ',');
      _pinLat = initial.latitude;
      _pinLon = initial.longitude;
      _selectedCrops.addAll(initial.individualCrops);
      _selected = PostalCodeEntry(
        cep: initial.cep,
        city: initial.city,
        stateUf: initial.stateUf,
        neighborhood: initial.neighborhood,
        street: initial.streetOrReference,
        ibgeCode: initial.ibgeCode ?? '',
        latitude: initial.latitude,
        longitude: initial.longitude,
        regionLabel: '',
      );
    } else {
      _selectedCrops.add('Café Conilon');
    }
  }

  void _addCrop(String raw) {
    final clean = InputSanitizer.sanitizePlainText(raw, maxLength: 60);
    if (clean.isEmpty) return;
    final key = InputSanitizer.normalizeSearchText(clean);
    final exists = _selectedCrops.any(
      (c) => InputSanitizer.normalizeSearchText(c) == key,
    );
    setState(() {
      if (!exists && _selectedCrops.length < 20) {
        _selectedCrops.add(clean);
      }
      _cropCtrl.clear();
      _cropSuggestions = const [];
    });
  }

  void _removeCrop(String crop) {
    setState(() => _selectedCrops.remove(crop));
  }

  @override
  void dispose() {
    _cepCtrl.dispose();
    _searchCtrl.dispose();
    _propertyCtrl.dispose();
    _areaCtrl.dispose();
    _cropCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupCep() async {
    final digits = _cepCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 5) {
      setState(() => _statusMessage = 'Digite ao menos 5 dígitos do CEP.');
      return;
    }
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    final res = await ref.read(postalGeoRepositoryProvider).lookupPostalCode(
          digits,
        );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (res.data != null) {
        _selected = res.data;
        _pinLat = res.data!.latitude;
        _pinLon = res.data!.longitude;
        _searchCtrl.text = '${res.data!.city}, ${res.data!.stateUf}';
        if (_propertyCtrl.text.trim().isEmpty) {
          _propertyCtrl.text = 'Propriedade ${res.data!.city}';
        }
        _statusMessage =
            'Local encontrado: ${res.data!.city}, ${res.data!.stateUf}';
      } else {
        _statusMessage = res.lastError?.message ?? 'CEP não localizado.';
      }
    });
  }

  void _onSearchChanged(String query) {
    final results =
        ref.read(postalGeoRepositoryProvider).searchLocalEntries(query);
    setState(() => _suggestions = results.take(6).toList(growable: false));
  }

  Future<void> _useCurrentGps() async {
    final allowed =
        await PermissionsConsentSheet.explainAndRequestLocation(context, ref);
    if (!allowed || !mounted) return;
    setState(() {
      _busy = true;
      _statusMessage = 'Buscando sua posição atual no GPS...';
    });
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (!mounted) return;
      final nearest = ref
          .read(postalGeoRepositoryProvider)
          .findNearestLocalEntry(pos.latitude, pos.longitude);
      setState(() {
        _busy = false;
        _pinLat = pos.latitude;
        _pinLon = pos.longitude;
        if (nearest != null) {
          _selected = nearest;
          _cepCtrl.text = nearest.cep;
          _searchCtrl.text = '${nearest.city}, ${nearest.stateUf}';
          if (_propertyCtrl.text.trim().isEmpty) {
            _propertyCtrl.text = 'Propriedade ${nearest.city}';
          }
          _statusMessage =
              'PIN posicionado via GPS próximo a ${nearest.city}, ${nearest.stateUf}.';
        } else {
          _statusMessage =
              'PIN posicionado no mapa via GPS. Confirme seu município ou CEP abaixo.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusMessage =
            'Não foi possível ler o GPS agora. Informe o CEP ou município manualmente.';
      });
    }
  }

  Future<void> _save() async {
    final auth = ref.read(authSessionProvider);
    final selected = _selected;
    if (!auth.isAuthenticated) {
      await context.push(AppRoutes.login);
      return;
    }
    if (selected == null) {
      setState(
        () => _statusMessage = 'Selecione um município ou consulte um CEP.',
      );
      return;
    }

    final area =
        double.tryParse(_areaCtrl.text.trim().replaceAll(',', '.')) ?? 10.0;
    final pendingCrop =
        InputSanitizer.sanitizePlainText(_cropCtrl.text, maxLength: 60);
    final finalCrops = <String>[..._selectedCrops];
    if (pendingCrop.isNotEmpty) {
      final key = InputSanitizer.normalizeSearchText(pendingCrop);
      final exists = finalCrops.any(
        (c) => InputSanitizer.normalizeSearchText(c) == key,
      );
      if (!exists && finalCrops.length < 20) {
        finalCrops.add(pendingCrop);
      }
    }
    final primaryCrop = finalCrops.isNotEmpty ? finalCrops.first : '';
    final editing = widget.initialLocation;

    setState(() => _busy = true);
    final res = await ref.read(locationsRepositoryProvider).saveLocation(
          id: editing?.id,
          accountId: auth.user!.uid,
          propertyName: _propertyCtrl.text.trim().isNotEmpty
              ? _propertyCtrl.text.trim()
              : 'Propriedade ${selected.city}',
          cep: selected.cep,
          city: selected.city,
          stateUf: selected.stateUf,
          ibgeCode: selected.ibgeCode.isNotEmpty ? selected.ibgeCode : null,
          neighborhood: selected.neighborhood,
          streetOrReference: selected.street,
          cropName: primaryCrop,
          crops: finalCrops,
          areaHa: area,
          latitude: _pinLat,
          longitude: _pinLon,
          makeActive: editing?.isActive ?? true,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    if (res is Success<SavedLocationModel>) {
      context.go(AppRoutes.locations);
    } else {
      setState(
        () =>
            _statusMessage = (res as Failure<SavedLocationModel>).error.message,
      );
    }
  }

  InputDecoration _uniformInput(
    BuildContext context, {
    required String hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    final mc = context.mcColors;
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: mc.inputBg,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: mc.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: mc.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: mc.brandPrimary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final auth = ref.watch(authSessionProvider);
    final network = ref.watch(networkQualityProvider);
    final cropBase = ref.watch(cropKnowledgeBaseProvider).value;
    final unknownCrops = cropBase == null
        ? const <String>[]
        : _selectedCrops
            .where((c) => cropBase.resolve(c).isCustomUnknown)
            .toList(growable: false);

    final selectedCropNorms =
        _selectedCrops.map(InputSanitizer.normalizeSearchText).toSet();
    final availableQuickCrops = _quickPopularCrops
        .where(
          (c) => !selectedCropNorms.contains(
            InputSanitizer.normalizeSearchText(c),
          ),
        )
        .toList(growable: false);

    final step1Done = _selected != null;
    final step2Done = _selectedCrops.isNotEmpty;

    return Scaffold(
      backgroundColor: mc.bgPage,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Cabecalho bilateral simetrico: [Voltar] | BrandLogo | [Permissoes]
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Row(
                  children: [
                    _SetupCircleButton(
                      tooltip: 'Voltar',
                      icon: Icons.arrow_back_rounded,
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(AppRoutes.today),
                    ),
                    const Expanded(
                      child: Center(
                        child: BrandLogo(height: 22),
                      ),
                    ),
                    _SetupCircleButton(
                      tooltip: 'Permissões',
                      appIcon: AppIconName.shield,
                      onPressed: () => PermissionsConsentSheet.show(context),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _isEditing
                              ? 'Editar localização e culturas'
                              : 'Cadastrar propriedade',
                          textAlign: TextAlign.center,
                          style: context.mcText.headlineMedium?.copyWith(
                            color: mc.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _isEditing
                              ? 'Ajuste o local no mapa, a área ou as culturas desta propriedade.'
                              : 'Informe onde fica a lavoura e o que você cultiva para receber recomendações precisas.',
                          textAlign: TextAlign.center,
                          style: context.mcText.bodyMedium?.copyWith(
                            color: mc.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Indicador simetrico 50/50 das 2 etapas
                        Row(
                          children: [
                            Expanded(
                              child: _StepIndicatorPill(
                                stepNumber: '1',
                                label: 'Local e Mapa',
                                completed: step1Done,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _StepIndicatorPill(
                                stepNumber: '2',
                                label: 'Lavoura e Culturas',
                                completed: step2Done,
                              ),
                            ),
                          ],
                        ),
                        if (!auth.isAuthenticated) ...[
                          const SizedBox(height: 14),
                          AppCard(
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: mc.alertIconBg,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  alignment: Alignment.center,
                                  child: AppIcon(
                                    AppIconName.user,
                                    size: 18,
                                    color: mc.alertWarningText,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Entre na sua conta para salvar',
                                        style: context.mcText.titleSmall
                                            ?.copyWith(
                                          color: mc.textPrimary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Vincule este local à sua conta gratuita.',
                                        style:
                                            context.mcText.bodySmall?.copyWith(
                                          color: mc.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                AppButton(
                                  label: 'Entrar',
                                  variant: AppButtonVariant.softPill,
                                  onPressed: () =>
                                      context.push(AppRoutes.login),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        // CARD 1 — LOCALIZACAO E MAPA
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const AppCardTopline(
                                label: '1. Onde fica a propriedade',
                                leading: AppIcon(
                                  AppIconName.location,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(height: 12),
                              AppButton(
                                label: 'Usar minha localização atual (GPS)',
                                icon: AppIconName.navigation,
                                variant: AppButtonVariant.softPill,
                                expanded: true,
                                onPressed: _busy ? null : _useCurrentGps,
                              ),
                              const SizedBox(height: 14),
                              const _FieldTitle('CEP'),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _cepCtrl,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.search,
                                onSubmitted: (_) => _lookupCep(),
                                decoration: _uniformInput(
                                  context,
                                  hint: 'Ex.: 29650-000',
                                  prefixIcon: Icon(
                                    Icons.pin_drop_outlined,
                                    size: 19,
                                    color: mc.textMuted,
                                  ),
                                  suffixIcon: IconButton(
                                    tooltip: 'Buscar CEP',
                                    icon: Icon(
                                      Icons.search_rounded,
                                      size: 20,
                                      color: mc.brandPrimary,
                                    ),
                                    onPressed: _lookupCep,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              const _FieldTitle('Cidade ou região'),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _searchCtrl,
                                onChanged: _onSearchChanged,
                                decoration: _uniformInput(
                                  context,
                                  hint: 'Ex.: Santa Teresa, Colatina...',
                                  prefixIcon: Padding(
                                    padding: const EdgeInsets.all(13),
                                    child: AppIcon(
                                      AppIconName.location,
                                      size: 18,
                                      color: mc.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                              if (_suggestions.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  decoration: BoxDecoration(
                                    color: mc.bgCardStrong,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: mc.borderSubtle),
                                  ),
                                  child: Column(
                                    children: [
                                      for (var i = 0;
                                          i < _suggestions.length;
                                          i++) ...[
                                        if (i > 0) const Divider(height: 1),
                                        ListTile(
                                          dense: true,
                                          title: Text(
                                            '${_suggestions[i].city}, ${_suggestions[i].stateUf}',
                                            style: context.mcText.titleSmall,
                                          ),
                                          subtitle: Text(
                                            'CEP ${_suggestions[i].cep}${_suggestions[i].regionLabel.isNotEmpty ? ' · ${_suggestions[i].regionLabel}' : ''}',
                                            style: context.mcText.bodySmall
                                                ?.copyWith(
                                              color: mc.textSecondary,
                                            ),
                                          ),
                                          onTap: () => setState(() {
                                            final entry = _suggestions[i];
                                            _selected = entry;
                                            _pinLat = entry.latitude;
                                            _pinLon = entry.longitude;
                                            _cepCtrl.text = entry.cep;
                                            _searchCtrl.text =
                                                '${entry.city}, ${entry.stateUf}';
                                            if (_propertyCtrl.text
                                                .trim()
                                                .isEmpty) {
                                              _propertyCtrl.text =
                                                  'Propriedade ${entry.city}';
                                            }
                                            _suggestions = const [];
                                          }),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Ajuste o ponto exato no mapa',
                                      style:
                                          context.mcText.labelMedium?.copyWith(
                                        color: mc.textSecondary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${_pinLat.toStringAsFixed(4)}, ${_pinLon.toStringAsFixed(4)}',
                                    style: context.mcText.labelSmall?.copyWith(
                                      color: mc.textMuted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: LocationPickerMap(
                                  latitude: _pinLat,
                                  longitude: _pinLon,
                                  isOffline: !network.isOnline,
                                  onPointChanged: (latLng) {
                                    setState(() {
                                      _pinLat = latLng.latitude;
                                      _pinLon = latLng.longitude;
                                    });
                                  },
                                ),
                              ),
                              if (_statusMessage != null) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: mc.brandSoftBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: mc.borderHighlight,
                                    ),
                                  ),
                                  child: Text(
                                    _statusMessage!,
                                    style: context.mcText.bodySmall?.copyWith(
                                      color: mc.brandSoftText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        // CARD 2 — DADOS DA PROPRIEDADE E CULTURAS
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const AppCardTopline(
                                label: '2. Lavoura e culturas',
                                leading: AppIcon(AppIconName.sprout, size: 16),
                              ),
                              const SizedBox(height: 12),
                              const _FieldTitle('Nome da propriedade ou talhão'),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _propertyCtrl,
                                decoration: _uniformInput(
                                  context,
                                  hint: 'Ex.: Sítio Boa Vista',
                                  prefixIcon: Icon(
                                    Icons.home_work_outlined,
                                    size: 19,
                                    color: mc.textMuted,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              const _FieldTitle('Área aproximada (hectares)'),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _areaCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: _uniformInput(
                                  context,
                                  hint: 'Ex.: 10',
                                  prefixIcon: Icon(
                                    Icons.square_foot_rounded,
                                    size: 19,
                                    color: mc.textMuted,
                                  ),
                                  suffixIcon: Padding(
                                    padding: const EdgeInsets.only(right: 14),
                                    child: Center(
                                      widthFactor: 1,
                                      child: Text(
                                        'ha',
                                        style:
                                            context.mcText.labelLarge?.copyWith(
                                          color: mc.textMuted,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              const _FieldTitle(
                                'Culturas cultivadas (46 fichas técnicas)',
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _cropCtrl,
                                onSubmitted: _addCrop,
                                onChanged: (q) {
                                  if (cropBase == null) return;
                                  setState(() {
                                    _cropSuggestions =
                                        cropBase.search(q, limit: 6);
                                  });
                                },
                                decoration: _uniformInput(
                                  context,
                                  hint: 'Buscar ex.: Banana da Terra, Cacau...',
                                  prefixIcon: Padding(
                                    padding: const EdgeInsets.all(13),
                                    child: AppIcon(
                                      AppIconName.sprout,
                                      size: 18,
                                      color: mc.textMuted,
                                    ),
                                  ),
                                  suffixIcon: IconButton(
                                    tooltip: 'Adicionar cultura',
                                    icon: Icon(
                                      Icons.add_circle_rounded,
                                      color: mc.brandPrimary,
                                    ),
                                    onPressed: () => _addCrop(_cropCtrl.text),
                                  ),
                                ),
                              ),
                              if (_selectedCrops.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final crop in _selectedCrops)
                                      InputChip(
                                        label: Text(
                                          crop,
                                          style: context.mcText.labelSmall
                                              ?.copyWith(
                                            color: mc.brandSoftText,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        backgroundColor: mc.brandSoftBg,
                                        side: BorderSide(
                                          color: mc.borderHighlight,
                                        ),
                                        deleteIconColor: mc.brandSoftText,
                                        deleteButtonTooltipMessage:
                                            'Remover $crop',
                                        onDeleted: () => _removeCrop(crop),
                                      ),
                                  ],
                                ),
                              ],
                              if (_cropSuggestions.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final profile in _cropSuggestions)
                                      ActionChip(
                                        avatar: Icon(
                                          Icons.add_rounded,
                                          size: 16,
                                          color: mc.brandPrimary,
                                        ),
                                        label: Text(
                                          profile.name,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: mc.textPrimary,
                                          ),
                                        ),
                                        onPressed: () => _addCrop(profile.name),
                                      ),
                                  ],
                                ),
                              ] else if (availableQuickCrops.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Text(
                                  'Atalhos rápidos:',
                                  style: context.mcText.labelSmall?.copyWith(
                                    color: mc.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final quick in availableQuickCrops)
                                      ActionChip(
                                        avatar: Icon(
                                          Icons.add_rounded,
                                          size: 15,
                                          color: mc.brandPrimary,
                                        ),
                                        label: Text(
                                          quick,
                                          style: context.mcText.labelSmall
                                              ?.copyWith(
                                            color: mc.textPrimary,
                                          ),
                                        ),
                                        onPressed: () => _addCrop(quick),
                                      ),
                                  ],
                                ),
                              ],
                              if (unknownCrops.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Cultura(s) fora das 46 fichas oficiais '
                                  '(${unknownCrops.join(', ')}) — o app usará '
                                  'parâmetros gerais.',
                                  style: context.mcText.bodySmall?.copyWith(
                                    color: mc.alertWarningText,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Barra inferior fixa (CTA principal sempre ao alcance do polegar)
            Container(
              decoration: BoxDecoration(
                color: mc.bgCardStrong,
                border: Border(
                  top: BorderSide(color: mc.borderSubtle),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: AppButton(
                        label: _busy
                            ? 'Salvando...'
                            : (auth.isAuthenticated
                                ? (_isEditing
                                    ? 'Salvar alterações'
                                    : 'Salvar localização')
                                : 'Entrar para salvar'),
                        icon: AppIconName.check,
                        expanded: true,
                        loading: _busy,
                        onPressed: _save,
                      ),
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

class _SetupCircleButton extends StatelessWidget {
  const _SetupCircleButton({
    required this.tooltip,
    required this.onPressed,
    this.icon,
    this.appIcon,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final IconData? icon;
  final AppIconName? appIcon;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints(
        minWidth: AppSpacing.minTouchTarget,
        minHeight: AppSpacing.minTouchTarget,
      ),
      style: IconButton.styleFrom(
        backgroundColor: mc.bgCardStrong,
        side: BorderSide(color: mc.borderSubtle),
        shape: const CircleBorder(),
      ),
      icon: appIcon != null
          ? AppIcon(appIcon!, size: 18, color: mc.textPrimary)
          : Icon(icon, size: 20, color: mc.textPrimary),
    );
  }
}

class _StepIndicatorPill extends StatelessWidget {
  const _StepIndicatorPill({
    required this.stepNumber,
    required this.label,
    required this.completed,
  });

  final String stepNumber;
  final String label;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: completed ? mc.brandSoftBg : mc.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: completed ? mc.borderHighlight : mc.borderSubtle,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: completed ? mc.brandPrimary : mc.bgCardSubtle,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: completed
                ? Icon(Icons.check_rounded, size: 13, color: mc.onBrand)
                : Text(
                    stepNumber,
                    style: context.mcText.labelSmall?.copyWith(
                      fontSize: 11,
                      color: mc.textSecondary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.mcText.labelSmall?.copyWith(
                color: completed ? mc.brandSoftText : mc.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldTitle extends StatelessWidget {
  const _FieldTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Text(
      text,
      style: context.mcText.labelMedium?.copyWith(
        color: mc.textSecondary,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
