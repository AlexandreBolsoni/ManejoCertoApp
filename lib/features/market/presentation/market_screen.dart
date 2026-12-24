import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/home_widget/home_widget_bridge.dart';
import '../../../core/home_widget/widget_snapshot.dart';
import '../../../core/market/crop_market_matcher.dart';
import '../../../core/network/cached_resource.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/input_sanitizer.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/account_models.dart';
import '../../../data/models/auth_models.dart';
import '../../../data/models/ceasa_models.dart';
import '../../../data/models/market_models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_controller.dart';

enum _MarketTab { all, national, exterior, ceasa }

/// Tela `/mercado` v2.15.0 fiel a captura oficial (Screenshot #6) e ao documento
/// `07-arquitetura-completa-e-port-flutter.md` (§3-§5):
/// - Abas: Tudo | Nacionais | Exterior | CEASA-ES;
/// - Grafico interativo de 15 dias sem distorcao (`MarketTrendChart`);
/// - Conversor `Trigo: Ver saca / Ver t` (`÷ 16.6667`);
/// - CEASA-ES completo com conversor (`1 kg`..`1 t`), busca textual e
///   `CropMarketMatcher` anti-falso-positivo (`CACAO` vs Cacau);
/// - Zero precos congelados: exibe `"Sem cotação atual"` sem API/cache.
class MarketScreen extends ConsumerStatefulWidget {
  const MarketScreen({super.key});

  @override
  ConsumerState<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends ConsumerState<MarketScreen> {
  _MarketTab _tab = _MarketTab.all;
  String _selectedChartQuoteId = 'fx-usd';
  bool _wheatAsSaca = false;
  CeasaUnitFactor _ceasaFactor = CeasaUnitFactor.kg1;
  bool _showAllCrops = false;
  String? _selectedUserCrop;
  String _marketQuery = '';
  String? _lastPushedMarketKey;
  final _marketSearchCtrl = TextEditingController();

  final NumberFormat _brl2 = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
    decimalDigits: 2,
  );
  final NumberFormat _brl0 = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
    decimalDigits: 0,
  );

  @override
  void dispose() {
    _marketSearchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final auth = ref.watch(authSessionProvider);
    final accountId = auth.user?.uid ?? 'guest';
    final prefs = ref.watch(_marketPrefsProvider(accountId)).value ??
        const UserPreferencesModel();
    final userLocations =
        ref.watch(_marketUserLocationsProvider(accountId)).value ??
            const <SavedLocationModel>[];
    final seenCropKeys = <String>{};
    final userCrops = <String>[];
    for (final loc in userLocations) {
      for (final crop in loc.individualCrops) {
        final key = InputSanitizer.normalizeSearchText(crop);
        if (key.isEmpty || !seenCropKeys.add(key)) continue;
        userCrops.add(crop);
      }
    }
    final activeCropsFilter = (userCrops.isEmpty || _showAllCrops)
        ? const <String>[]
        : (_selectedUserCrop != null && userCrops.contains(_selectedUserCrop)
            ? <String>[_selectedUserCrop!]
            : userCrops);
    final normalizedQuery = InputSanitizer.normalizeSearchText(_marketQuery);

    final marketAsync = ref.watch(_marketOverviewProvider);

    final topInset = AppBreakpoints.of(context).isCompact
        ? MediaQuery.paddingOf(context).top + 68
        : 0.0;

    return RefreshIndicator(
      edgeOffset: topInset,
      displacement: 30,
      onRefresh: () async {
        ref.invalidate(_marketOverviewProvider);
        await ref.read(_marketOverviewProvider.future);
      },
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          AdaptiveContentContainer(
            bottomPadding: 36,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Mercado · Resumo',
                  style: context.mcText.headlineLarge?.copyWith(
                    color: mc.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Resumo direto com os preços principais. Toque em (i) para '
                  'ver detalhes e fontes.',
                  style: context.mcText.bodyMedium?.copyWith(
                    color: mc.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Filtrar itens',
                        icon: AppIconName.sliders,
                        variant: AppButtonVariant.quiet,
                        expanded: true,
                        onPressed: () => context.go(AppRoutes.preferences),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Atualizar cotações',
                      onPressed: () => ref.invalidate(_marketOverviewProvider),
                      style: IconButton.styleFrom(
                        backgroundColor: mc.bgCard,
                        side: BorderSide(color: mc.borderSubtle),
                        minimumSize: const Size(48, 48),
                      ),
                      icon: AppIcon(
                        AppIconName.refresh,
                        size: 18,
                        color: mc.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                // Controle segmentado das abas (distinto dos chips de filtro abaixo)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: mc.bgCardSubtle,
                    borderRadius: AppRadii.pillBorder,
                    border: Border.all(color: mc.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      for (final (tab, label) in const [
                        (_MarketTab.all, 'Tudo'),
                        (_MarketTab.national, 'Nacionais'),
                        (_MarketTab.exterior, 'Exterior'),
                        (_MarketTab.ceasa, 'CEASA-ES'),
                      ])
                        Expanded(
                          child: _MarketSegmentTab(
                            label: label,
                            selected: _tab == tab,
                            onTap: () => setState(() => _tab = tab),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                // Busca global + filtros por culturas selecionadas + botao Todos
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _marketSearchCtrl,
                        onChanged: (v) => setState(() => _marketQuery = v),
                        decoration: InputDecoration(
                          hintText: 'Buscar cultura, commodity ou CEASA...',
                          filled: true,
                          fillColor: mc.inputBg,
                          isDense: true,
                          prefixIcon: Icon(
                            Icons.search,
                            size: 18,
                            color: mc.textMuted,
                          ),
                          suffixIcon: _marketQuery.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Limpar busca',
                                  icon: const Icon(Icons.close, size: 17),
                                  onPressed: () => setState(() {
                                    _marketSearchCtrl.clear();
                                    _marketQuery = '';
                                  }),
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (userCrops.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _TabChip(
                          label: 'Todos',
                          showCheck: _showAllCrops,
                          selected: _showAllCrops,
                          onTap: () => setState(() {
                            _showAllCrops = true;
                            _selectedUserCrop = null;
                          }),
                        ),
                        const SizedBox(width: 6),
                        _TabChip(
                          label: 'Minhas culturas',
                          showCheck:
                              !_showAllCrops && _selectedUserCrop == null,
                          selected: !_showAllCrops && _selectedUserCrop == null,
                          onTap: () => setState(() {
                            _showAllCrops = false;
                            _selectedUserCrop = null;
                          }),
                        ),
                        for (final crop in userCrops) ...[
                          const SizedBox(width: 6),
                          _TabChip(
                            label: crop,
                            showCheck:
                                !_showAllCrops && _selectedUserCrop == crop,
                            selected:
                                !_showAllCrops && _selectedUserCrop == crop,
                            onTap: () => setState(() {
                              _showAllCrops = false;
                              _selectedUserCrop = crop;
                            }),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                marketAsync.when(
                  loading: () => const Column(
                    children: [
                      AppSkeletonCard(lines: 1),
                      SizedBox(height: AppSpacing.sm),
                      AppSkeletonCard(lines: 3),
                    ],
                  ),
                  error: (_, _) => const AppEmptyState(
                    icon: AppIconName.chart,
                    title: 'Sem cotação atual',
                    message: 'Não foi possível consultar as APIs de mercado '
                        'agora. Verifique sua conexão e puxe para atualizar.',
                  ),
                  data: (resource) {
                    final overview = resource.data;
                    if (overview == null) {
                      return const AppEmptyState(
                        icon: AppIconName.chart,
                        title: 'Sem cotação atual',
                        message: 'Sem cache salvo ainda. Conecte-se para '
                            'sincronizar câmbio (AwesomeAPI 15d), commodities '
                            '(CEPEA/ESALQ · AgroDoc) e CEASA-ES.',
                      );
                    }

                    final isStale = resource.origin == DataOrigin.staleCache ||
                        resource.origin == DataOrigin.localReference;
                    final marketPushKey =
                        '${overview.lastSyncedLabel}_$isStale';
                    if (_lastPushedMarketKey != marketPushKey) {
                      _lastPushedMarketKey = marketPushKey;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted) return;
                        unawaited(
                          ref.read(homeWidgetBridgeProvider).saveMarketSnapshot(
                                WidgetMarketSnapshotV1.fromOverview(
                                  overview,
                                  isOffline: isStale,
                                ),
                              ),
                        );
                      });
                    }
                    final visibility = prefs.marketVisibility;
                    final allChartable = [
                      ...overview.currencies,
                      ...overview.nationalQuotes.where((q) => q.series.length >= 2),
                      ...overview.exteriorQuotes.where((q) => q.series.length >= 2),
                    ];
                    final selectedChart = allChartable.isEmpty
                        ? null
                        : allChartable.firstWhere(
                            (q) => q.id == _selectedChartQuoteId,
                            orElse: () => allChartable.first,
                          );

                    final showFx = visibility.showCurrencies &&
                        (_tab == _MarketTab.all);
                    final showChart = visibility.showWeeklyChart &&
                        selectedChart != null &&
                        _tab != _MarketTab.ceasa;
                    final showNational = visibility.showNationalQuotes &&
                        (_tab == _MarketTab.all || _tab == _MarketTab.national);
                    final showExterior = visibility.showExteriorQuotes &&
                        (_tab == _MarketTab.all || _tab == _MarketTab.exterior);
                    final showCeasa = visibility.showCeasaSection &&
                        (_tab == _MarketTab.all || _tab == _MarketTab.ceasa);

                    bool matchesQuote(MarketQuoteModel q) {
                      if (normalizedQuery.isNotEmpty) {
                        final hay = InputSanitizer.normalizeSearchText(
                          '${q.name} ${q.region} ${q.badge} ${q.sourceLabel}',
                        );
                        if (!hay.contains(normalizedQuery)) return false;
                      }
                      if (activeCropsFilter.isNotEmpty) {
                        return activeCropsFilter.any(
                          (c) => CropMarketMatcher.quoteMatchesCrop(q.name, c),
                        );
                      }
                      return true;
                    }

                    final filteredNational = overview.nationalQuotes
                        .where(matchesQuote)
                        .toList(growable: false);
                    final filteredExterior = overview.exteriorQuotes
                        .where(matchesQuote)
                        .toList(growable: false);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: AppStatusBadge(
                            label: isStale
                                ? 'Offline / Referência · ${overview.lastSyncedLabel}'
                                : overview.lastSyncedLabel,
                            tone: isStale
                                ? AppBadgeTone.warning
                                : AppBadgeTone.brand,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (showFx) ...[
                          for (final quote in overview.currencies) ...[
                            _CurrencyCompactCard(
                              quote: quote,
                              selected: quote.id == selectedChart?.id,
                              onTap: () => setState(
                                () => _selectedChartQuoteId = quote.id,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          const SizedBox(height: AppSpacing.xs),
                        ],
                        if (showChart) ...[
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppCardTopline(
                                  label: 'Evolução · ${selectedChart.name}',
                                  leading: const AppIcon(
                                    AppIconName.chart,
                                    size: 16,
                                  ),
                                  trailing: AppStatusBadge(
                                    label: selectedChart.isLiveApi
                                        ? '${selectedChart.series.length} pontos'
                                        : 'Referência',
                                    tone: selectedChart.isLiveApi
                                        ? AppBadgeTone.brand
                                        : AppBadgeTone.neutral,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                MarketTrendChart(
                                  points: selectedChart.series,
                                  accentColor: mc.brandPrimary,
                                  isUsd: selectedChart.isUsdSeries,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (showNational) ...[
                          if (filteredNational.isEmpty)
                            AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activeCropsFilter.isNotEmpty
                                        ? 'Sem cotação nacional direta para o filtro selecionado.'
                                        : 'Nenhuma cotação nacional encontrada para "$_marketQuery".',
                                    style: context.mcText.bodySmall?.copyWith(
                                      color: mc.textSecondary,
                                    ),
                                  ),
                                  if (userCrops.isNotEmpty && !_showAllCrops) ...[
                                    const SizedBox(height: 8),
                                    AppButton(
                                      label: 'Ver todos os itens',
                                      variant: AppButtonVariant.softPill,
                                      onPressed: () => setState(() {
                                        _showAllCrops = true;
                                        _selectedUserCrop = null;
                                      }),
                                    ),
                                  ],
                                ],
                              ),
                            )
                          else
                            AdaptiveBentoGrid(
                              items: [
                                for (final quote in filteredNational)
                                  AdaptiveBentoItem(
                                    child: _CommodityCard(
                                      quote: quote,
                                      selected: quote.id == selectedChart?.id,
                                      wheatAsSaca: _wheatAsSaca,
                                      onToggleWheatUnit:
                                          quote.id == 'nat-trigo-ton' &&
                                                  quote.rawValue > 0
                                              ? () => setState(
                                                    () => _wheatAsSaca =
                                                        !_wheatAsSaca,
                                                  )
                                              : null,
                                      formatBrl2: _brl2.format,
                                      formatBrl0: _brl0.format,
                                      onSelectForChart: quote.series.length >= 2
                                          ? () => setState(
                                                () => _selectedChartQuoteId =
                                                    quote.id,
                                              )
                                          : null,
                                    ),
                                  ),
                              ],
                            ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (showExterior) ...[
                          if (filteredExterior.isEmpty)
                            AppCard(
                              child: Text(
                                activeCropsFilter.isNotEmpty ||
                                        normalizedQuery.isNotEmpty
                                    ? 'Sem paridade de exportação para o filtro atual.'
                                    : 'Paridade de exportação (US\$/t) disponível '
                                        'quando houver série CEPEA com valor em dólar.',
                                style: context.mcText.bodySmall?.copyWith(
                                  color: mc.textSecondary,
                                ),
                              ),
                            )
                          else
                            AdaptiveBentoGrid(
                              items: [
                                for (final quote in filteredExterior)
                                  AdaptiveBentoItem(
                                    child: _CommodityCard(
                                      quote: quote,
                                      selected: quote.id == selectedChart?.id,
                                      wheatAsSaca: false,
                                      formatBrl2: _brl2.format,
                                      formatBrl0: _brl0.format,
                                      onSelectForChart: quote.series.length >= 2
                                          ? () => setState(
                                                () => _selectedChartQuoteId =
                                                    quote.id,
                                              )
                                          : null,
                                    ),
                                  ),
                              ],
                            ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (showCeasa)
                          _buildCeasaSection(
                            context,
                            overview.ceasaSnapshot,
                            activeCropsFilter,
                            normalizedQuery,
                          ),
                        const SizedBox(height: AppSpacing.md),
                        AppCard(
                          subtle: true,
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            'Fontes e atribuições: AwesomeAPI (câmbio 15 dias), '
                            'CEPEA/ESALQ (CC BY-NC 4.0), AgroDoc AI (CC-BY-4.0), '
                            'Painel Commodities e CEASA-ES (Boletim Diário).',
                            style: context.mcText.bodySmall?.copyWith(
                              color: mc.textMuted,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCeasaSection(
    BuildContext context,
    CeasaEsSnapshot? snapshot,
    List<String> activeCropsFilter,
    String normalizedQuery,
  ) {
    final mc = context.mcColors;

    if (snapshot == null || snapshot.items.isEmpty) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppCardTopline(
              label: 'CEASA-ES · Grande Vitória',
              leading: AppIcon(AppIconName.sprout, size: 16),
              trailing: AppStatusBadge(
                label: 'Sem boletim local',
                tone: AppBadgeTone.neutral,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'O boletim diário (/data/ceasa-es-latest.json) será exibido '
              'aqui com conversor de 1 kg até 1 tonelada assim que houver '
              'conexão ou cache salvo.',
              style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
            ),
          ],
        ),
      );
    }

    final baseList = activeCropsFilter.isNotEmpty
        ? CropMarketMatcher.filterByCrops(snapshot.items, activeCropsFilter)
        : snapshot.items;
    final filtered = normalizedQuery.isEmpty
        ? baseList
        : baseList
            .where(
              (item) => InputSanitizer.normalizeSearchText(item.name)
                  .contains(normalizedQuery),
            )
            .toList(growable: false);
    final displayItems = filtered.take(60).toList(growable: false);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCardTopline(
            label: 'CEASA-ES · Grande Vitória',
            leading: const AppIcon(AppIconName.sprout, size: 16),
            trailing: AppStatusBadge(
              label: '${filtered.length} itens',
              tone: AppBadgeTone.brand,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Boletim de ${snapshot.quoteDate.isNotEmpty ? snapshot.quoteDate : 'hoje'} '
            '(mercod ${snapshot.marketCode}).',
            style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Conversor de unidade (doc v2.15.0 §3.4)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final factor in CeasaUnitFactor.values) ...[
                  _TabChip(
                    label: factor.label,
                    selected: _ceasaFactor == factor,
                    onTap: () => setState(() => _ceasaFactor = factor),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (displayItems.isEmpty)
            Text(
              'Nenhum item encontrado para o filtro atual.',
              style: context.mcText.bodySmall?.copyWith(color: mc.textMuted),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final w = MediaQuery.sizeOf(context).width;
                if (w > 1080) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: mc.bgCardSubtle,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text('PRODUTO', style: context.mcText.labelSmall),
                            ),
                            Expanded(
                              flex: 1,
                              child: Text('UNID.', style: context.mcText.labelSmall),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'MÍN.',
                                textAlign: TextAlign.right,
                                style: context.mcText.labelSmall,
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'MAIS COMUM',
                                textAlign: TextAlign.right,
                                style: context.mcText.labelSmall,
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'MÁX.',
                                textAlign: TextAlign.right,
                                style: context.mcText.labelSmall,
                              ),
                            ),
                            SizedBox(
                              width: 72,
                              child: Text(
                                'SIT.',
                                textAlign: TextAlign.center,
                                style: context.mcText.labelSmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (var i = 0; i < displayItems.length; i++) ...[
                        _CeasaTableRow(
                          item: displayItems[i],
                          factor: _ceasaFactor,
                          formatBrl: _brl2.format,
                        ),
                        if (i < displayItems.length - 1) const Divider(height: 1),
                      ],
                    ],
                  );
                }

                if (w > 680) {
                  final cardW = (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final item in displayItems)
                        SizedBox(
                          width: cardW,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: mc.bgCardSubtle,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: mc.borderSubtle),
                            ),
                            child: _CeasaItemRow(
                              item: item,
                              factor: _ceasaFactor,
                              formatBrl: _brl2.format,
                            ),
                          ),
                        ),
                    ],
                  );
                }

                return Column(
                  children: [
                    for (var i = 0; i < displayItems.length; i++) ...[
                      _CeasaItemRow(
                        item: displayItems[i],
                        factor: _ceasaFactor,
                        formatBrl: _brl2.format,
                      ),
                      if (i < displayItems.length - 1) const Divider(height: 1),
                    ],
                  ],
                );
              },
            ),
          if (filtered.length > displayItems.length) ...[
            const SizedBox(height: 8),
            Text(
              'Exibindo ${displayItems.length} de ${filtered.length} itens. '
              'Use a busca acima para refinar.',
              style: context.mcText.labelSmall?.copyWith(color: mc.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

final _marketPrefsProvider =
    StreamProvider.family<UserPreferencesModel, String>((ref, accountId) {
  return ref
      .watch(accountPreferencesRepositoryProvider)
      .watchPreferences(accountId);
});

final _marketUserLocationsProvider =
    StreamProvider.family<List<SavedLocationModel>, String>((ref, accountId) {
  return ref.watch(locationsRepositoryProvider).watchLocations(accountId);
});

final _marketOverviewProvider =
    FutureProvider<CachedResource<MarketOverviewModel>>((ref) {
  return ref.watch(marketRepositoryProvider).getOverview();
});

class _MarketSegmentTab extends StatelessWidget {
  const _MarketSegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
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
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: context.mcText.labelSmall?.copyWith(
              color: selected ? mc.onBrand : mc.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.showCheck = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool showCheck;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final fg = selected ? mc.onBrand : mc.textPrimary;
    return Material(
      color: selected ? mc.brandPrimary : mc.bgCard,
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        borderRadius: AppRadii.pillBorder,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: AppRadii.pillBorder,
            border: Border.all(
              color: selected ? mc.brandPrimary : mc.borderSubtle,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showCheck) ...[
                Icon(Icons.check_rounded, size: 15, color: fg),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: context.mcText.labelMedium?.copyWith(
                  color: fg,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrencyCompactCard extends StatelessWidget {
  const _CurrencyCompactCard({
    required this.quote,
    required this.selected,
    required this.onTap,
  });

  final MarketQuoteModel quote;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final isDown = quote.trend == 'down';

    // Mantem layout horizontal em linha (§9.1 da Biblia Visual — nunca empilha (i) abaixo).
    return AppCard(
      highlighted: selected,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  quote.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mcText.labelMedium?.copyWith(
                    color: mc.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      quote.price,
                      style: context.mcText.titleLarge?.copyWith(
                        color: mc.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    AppStatusBadge(
                      label: quote.variationLabel,
                      tone: isDown ? AppBadgeTone.danger : AppBadgeTone.brand,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InfoPopoverButton(
            title: quote.name,
            body: '${quote.plainMeaning}\n\n${quote.secondaryValueLabel}',
            sourceNote: quote.sourceLabel,
          ),
        ],
      ),
    );
  }
}

class _CommodityCard extends StatelessWidget {
  const _CommodityCard({
    required this.quote,
    required this.selected,
    required this.wheatAsSaca,
    required this.formatBrl2,
    required this.formatBrl0,
    this.onToggleWheatUnit,
    this.onSelectForChart,
  });

  final MarketQuoteModel quote;
  final bool selected;
  final bool wheatAsSaca;
  final String Function(double) formatBrl2;
  final String Function(double) formatBrl0;
  final VoidCallback? onToggleWheatUnit;
  final VoidCallback? onSelectForChart;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final isDown = quote.trend == 'down';
    final trendColor = isDown ? AppColors.statusDanger : mc.brandPrimary;
    final sparkValues = quote.series.map((p) => p.value).toList(growable: false);
    final lastLabel = quote.series.isNotEmpty ? quote.series.last.label : '';

    final isWheat = onToggleWheatUnit != null;
    final displayPrice = (isWheat && wheatAsSaca)
        ? formatBrl2(quote.rawValue / (1000.0 / 60.0))
        : (isWheat ? formatBrl0(quote.rawValue) : quote.price);
    final displayUnit = (isWheat && wheatAsSaca) ? 'saca 60 kg' : quote.unit;

    return AppCard(
      highlighted: selected,
      onTap: onSelectForChart,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  quote.name,
                  style: context.mcText.titleMedium?.copyWith(
                    color: mc.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (isWheat)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _TabChip(
                    label: wheatAsSaca ? 'Ver t' : 'Ver saca',
                    selected: wheatAsSaca,
                    onTap: onToggleWheatUnit!,
                  ),
                ),
              InfoPopoverButton(
                title: quote.name,
                body: '${quote.plainMeaning}\n\n${quote.secondaryValueLabel}',
                sourceNote: quote.sourceLabel,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Text(
                      displayPrice,
                      style: context.mcText.headlineMedium?.copyWith(
                        color: mc.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (quote.rawValue > 0)
                      Text(
                        '/ $displayUnit',
                        style: context.mcText.bodySmall?.copyWith(
                          color: mc.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (sparkValues.length >= 2)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    MiniSparkline(values: sparkValues, color: trendColor),
                    if (lastLabel.isNotEmpty)
                      Text(
                        lastLabel,
                        style: context.mcText.labelSmall?.copyWith(
                          color: mc.textMuted,
                        ),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          AppStatusBadge(
            label: quote.variationLabel,
            tone: !quote.isLiveApi
                ? AppBadgeTone.neutral
                : (isDown ? AppBadgeTone.danger : AppBadgeTone.brand),
          ),
        ],
      ),
    );
  }
}

class _CeasaItemRow extends StatelessWidget {
  const _CeasaItemRow({
    required this.item,
    required this.factor,
    required this.formatBrl,
  });

  final CeasaLiveItem item;
  final CeasaUnitFactor factor;
  final String Function(double) formatBrl;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final tone = switch (item.situation) {
      CeasaSituation.mfi => AppBadgeTone.brand,
      CeasaSituation.mfr => AppBadgeTone.danger,
      _ => AppBadgeTone.neutral,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: context.mcText.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  'Mín ${formatBrl(item.convertedMin(factor))} · '
                  'Máx ${formatBrl(item.convertedMax(factor))} '
                  '(${item.displayUnit(factor)})',
                  style: context.mcText.bodySmall?.copyWith(
                    color: mc.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatBrl(item.convertedMc(factor)),
                style: context.mcText.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (item.situation.code.isNotEmpty) ...[
                const SizedBox(height: 2),
                AppStatusBadge(label: item.situation.code, tone: tone),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _CeasaTableRow extends StatelessWidget {
  const _CeasaTableRow({
    required this.item,
    required this.factor,
    required this.formatBrl,
  });

  final CeasaLiveItem item;
  final CeasaUnitFactor factor;
  final String Function(double) formatBrl;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final tone = switch (item.situation) {
      CeasaSituation.mfi => AppBadgeTone.brand,
      CeasaSituation.mfr => AppBadgeTone.danger,
      _ => AppBadgeTone.neutral,
    };
    const tabular = [FontFeature.tabularFigures()];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.mcText.bodySmall?.copyWith(
                color: mc.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              item.displayUnit(factor),
              style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              formatBrl(item.convertedMin(factor)),
              textAlign: TextAlign.right,
              style: context.mcText.bodySmall?.copyWith(
                color: mc.textSecondary,
                fontFeatures: tabular,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              formatBrl(item.convertedMc(factor)),
              textAlign: TextAlign.right,
              style: context.mcText.bodySmall?.copyWith(
                color: mc.textPrimary,
                fontWeight: FontWeight.w700,
                fontFeatures: tabular,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              formatBrl(item.convertedMax(factor)),
              textAlign: TextAlign.right,
              style: context.mcText.bodySmall?.copyWith(
                color: mc.textSecondary,
                fontFeatures: tabular,
              ),
            ),
          ),
          SizedBox(
            width: 72,
            child: Center(
              child: item.situation.code.isNotEmpty
                  ? AppStatusBadge(label: item.situation.code, tone: tone)
                  : const Text('—'),
            ),
          ),
        ],
      ),
    );
  }
}
