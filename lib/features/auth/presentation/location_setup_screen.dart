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

/// Tela standalone `/configurar-localizacao` para criar ou editar uma
/// localizacao agricola (multiplas culturas, CEP/IBGE offline e PIN no mapa).
class LocationSetupScreen extends ConsumerStatefulWidget {
  const LocationSetupScreen({super.key, this.initialLocation});

  final SavedLocationModel? initialLocation;

  @override
  ConsumerState<LocationSetupScreen> createState() =>
      _LocationSetupScreenState();
}

class _LocationSetupScreenState extends ConsumerState<LocationSetupScreen> {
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
          .toStringAsFixed(initial.areaHa == initial.areaHa.roundToDouble() ? 0 : 1)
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
        _statusMessage = 'Local encontrado: ${res.data!.city}, ${res.data!.stateUf}';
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
            'Não foi possível ler o GPS agora. Você pode informar o CEP ou município manualmente.';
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
      setState(() => _statusMessage = 'Selecione um município ou consulte um CEP.');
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
        () => _statusMessage = (res as Failure<SavedLocationModel>).error.message,
      );
    }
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

    return Scaffold(
      backgroundColor: mc.bgPage,
      body: SafeArea(
        child: Column(
          children: [
            // Cabecalho compacto fiel a Screenshot #4
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  const Flexible(child: BrandLogo(height: 24)),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        AppButton(
                          label: 'Permissões',
                          icon: AppIconName.shield,
                          variant: AppButtonVariant.quiet,
                          onPressed: () =>
                              PermissionsConsentSheet.show(context),
                        ),
                        AppButton(
                          label: '← Voltar',
                          variant: AppButtonVariant.quiet,
                          onPressed: () => context.canPop()
                              ? context.pop()
                              : context.go(AppRoutes.today),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _isEditing
                              ? 'Editar localização e culturas'
                              : 'Onde fica a sua localização agrícola?',
                          style: context.mcText.headlineLarge?.copyWith(
                            color: mc.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isEditing
                              ? 'Atualize o nome, área, culturas cultivadas ou '
                                  'ajuste o PIN desta propriedade sem precisar excluí-la.'
                              : 'Digite seu CEP ou pesquise pelo nome do município, '
                                  'escolha uma ou mais culturas e salve para liberar '
                                  'as janelas de manejo offline.',
                          style: context.mcText.bodyMedium?.copyWith(
                            color: mc.textSecondary,
                          ),
                        ),
                        if (!auth.isAuthenticated) ...[
                          const SizedBox(height: AppSpacing.md),
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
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
                                            'Faça login para salvar sua localização',
                                            style: context.mcText.titleMedium,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Entre com e-mail/senha ou Google '
                                            'para vincular este CEP ao seu '
                                            'banco de dados.',
                                            style: context.mcText.bodySmall
                                                ?.copyWith(
                                              color: mc.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                AppButton(
                                  label: 'Entrar / Criar conta',
                                  onPressed: () => context.push(AppRoutes.login),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const AppCardTopline(
                                label: '1. Localização, CEP e culturas',
                                leading: AppIcon(AppIconName.location, size: 16),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              AppButton(
                                label: 'Usar minha localização atual (GPS)',
                                icon: AppIconName.navigation,
                                variant: AppButtonVariant.softPill,
                                expanded: true,
                                onPressed: _busy ? null : _useCurrentGps,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              TextField(
                                controller: _cepCtrl,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'Digite o CEP',
                                  hintText: '29650-000',
                                  filled: true,
                                  fillColor: mc.inputBg,
                                  suffixIcon: IconButton(
                                    tooltip: 'Buscar CEP',
                                    icon: Icon(
                                      Icons.search,
                                      size: 19,
                                      color: mc.textPrimary,
                                    ),
                                    onPressed: _lookupCep,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              TextField(
                                controller: _searchCtrl,
                                onChanged: _onSearchChanged,
                                decoration: InputDecoration(
                                  labelText:
                                      'Busca rápida (cidade, bairro ou CEP)',
                                  hintText: 'Ex.: Santa Teresa, Colatina...',
                                  filled: true,
                                  fillColor: mc.inputBg,
                                  prefixIcon: const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: AppIcon(
                                      AppIconName.location,
                                      size: 18,
                                    ),
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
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
                                      for (final entry in _suggestions)
                                        ListTile(
                                          dense: true,
                                          title: Text(
                                            '${entry.city}, ${entry.stateUf}',
                                          ),
                                          subtitle: Text(
                                            'CEP ${entry.cep}${entry.regionLabel.isNotEmpty ? ' · ${entry.regionLabel}' : ''}',
                                          ),
                                          onTap: () => setState(() {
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
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.sm),
                              TextField(
                                controller: _propertyCtrl,
                                decoration: InputDecoration(
                                  labelText: 'Nome da propriedade / talhão',
                                  filled: true,
                                  fillColor: mc.inputBg,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: TextField(
                                      controller: _cropCtrl,
                                      onSubmitted: _addCrop,
                                      onChanged: (q) {
                                        if (cropBase == null) return;
                                        setState(() {
                                          _cropSuggestions =
                                              cropBase.search(q, limit: 6);
                                        });
                                      },
                                      decoration: InputDecoration(
                                        labelText:
                                            'Adicionar cultura (46 fichas)',
                                        hintText: 'Ex.: Cacau, Banana...',
                                        filled: true,
                                        fillColor: mc.inputBg,
                                        suffixIcon: IconButton(
                                          tooltip: 'Adicionar cultura',
                                          icon: Icon(
                                            Icons.add_circle_outline_rounded,
                                            color: mc.brandPrimary,
                                          ),
                                          onPressed: () =>
                                              _addCrop(_cropCtrl.text),
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: _areaCtrl,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      decoration: InputDecoration(
                                        labelText: 'Área (ha)',
                                        filled: true,
                                        fillColor: mc.inputBg,
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (_selectedCrops.isNotEmpty) ...[
                                const SizedBox(height: 10),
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
                                const SizedBox(height: 8),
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
                              ],
                              if (unknownCrops.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Cultura(s) fora das 46 fichas oficiais '
                                  '(${unknownCrops.join(', ')}) — o app usará '
                                  'parâmetros gerais.',
                                  style: context.mcText.bodySmall?.copyWith(
                                    color: mc.alertWarningText,
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.md),
                              const AppCardTopline(
                                label: '2. Posicione o PIN exato no mapa',
                                leading: AppIcon(AppIconName.map, size: 16),
                              ),
                              const SizedBox(height: 8),
                              LocationPickerMap(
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
                              if (_statusMessage != null) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  _statusMessage!,
                                  style: context.mcText.bodySmall?.copyWith(
                                    color: mc.brandSoftText,
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.md),
                              AppButton(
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
                            ],
                          ),
                        ),
                      ],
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
