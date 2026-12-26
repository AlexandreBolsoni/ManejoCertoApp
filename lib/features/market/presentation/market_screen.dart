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
  final Map<String, CeasaUnitFactor> _ceasaCardFactors = {};
  bool _ceasaShowAll = false;
  bool _showAllCrops = false;
  String? _selectedUserCrop;
  String _marketQuery = '';
  String _ceasaQuery = '';
  String? _lastPushedMarketKey;
  final _marketSearchCtrl = TextEditingController();
  final _ceasaSearchCtrl = TextEditingController();

  final NumberFormat _brl2 = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
    decimalDigits: 2,
  );

  @override
  void dispose() {
    _marketSearchCtrl.dispose();
    _ceasaSearchCtrl.dispose();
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
                                      onOpenInfo: () => _showCommodityInfoSheet(
                                        context,
                                        quote,
                                      ),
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
                                      onOpenInfo: () => _showCommodityInfoSheet(
                                        context,
                                        quote,
                                      ),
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

  String _formatDateBr(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'hoje';
    final iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(trimmed);
    if (iso != null) {
      return '${iso.group(3)}/${iso.group(2)}/${iso.group(1)}';
    }
    return trimmed;
  }

  void _showCommodityInfoSheet(BuildContext context, MarketQuoteModel quote) {
    final mc = context.mcColors;
    final isWheat = quote.id == 'nat-trigo-ton';
    final modalTitle = isWheat ? 'Trigo (Ref. Farelo/Ração)' : quote.name;
    final unitDisplay = isWheat ? 'Tonelada (1.000 kg)' : quote.unit;
    final sacaEq = isWheat && quote.rawValue > 0
        ? _brl2.format(quote.rawValue / (1000.0 / 60.0))
        : null;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: mc.bgCardStrong,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: mc.borderSubtle),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        modalTitle,
                        style: sheetCtx.mcText.titleLarge?.copyWith(
                          color: mc.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _CircleCloseButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  quote.plainMeaning,
                  style: sheetCtx.mcText.bodyMedium?.copyWith(
                    color: mc.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                _ModalKeyValueRow(label: 'Unidade', value: unitDisplay),
                _ModalKeyValueRow(label: 'Praça / Região', value: quote.region),
                if (quote.quoteDate != null && quote.quoteDate!.isNotEmpty)
                  _ModalKeyValueRow(label: 'Data base', value: quote.quoteDate!),
                if ((quote.summaryDetail ?? quote.secondaryValueLabel) != null)
                  _ModalKeyValueRow(
                    label: 'Resumo',
                    value: quote.summaryDetail ?? quote.secondaryValueLabel!,
                  ),
                if (sacaEq != null)
                  _ModalKeyValueRow(
                    label: 'Equivalente saca 60 kg',
                    value: sacaEq,
                  ),
                if (quote.regionalRefLabel != null &&
                    quote.regionalRefPrice != null)
                  _ModalKeyValueRow(
                    label: 'Referência regional',
                    value: '${quote.regionalRefPrice} (${quote.regionalRefLabel})',
                  ),
                _ModalKeyValueRow(
                  label: 'Fonte',
                  value: quote.sourceLabel,
                  isLast: true,
                ),
                if (quote.footnote != null && quote.footnote!.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: mc.bgCardSubtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: mc.borderSubtle),
                    ),
                    child: Text(
                      quote.footnote!,
                      style: sheetCtx.mcText.bodySmall?.copyWith(
                        color: mc.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCeasaInfoSheet(
    BuildContext context,
    CeasaLiveItem item,
    CeasaEsSnapshot snapshot,
  ) {
    final mc = context.mcColors;
    final dateBr = _formatDateBr(snapshot.quoteDate);
    final marketName = snapshot.marketName.isNotEmpty
        ? snapshot.marketName
        : 'CEASA-ES UNID GRANDE VITORIA';

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: mc.bgCardStrong,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: mc.borderSubtle),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name.toUpperCase(),
                        style: sheetCtx.mcText.titleMedium?.copyWith(
                          color: mc.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _CircleCloseButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Cotação oficial registrada em $dateBr na $marketName.',
                  style: sheetCtx.mcText.bodyMedium?.copyWith(
                    color: mc.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                _ModalKeyValueRow(label: 'Unidade oficial', value: item.unit),
                _ModalKeyValueRow(
                  label: 'Mínimo oficial',
                  value: _brl2.format(item.min),
                ),
                _ModalKeyValueRow(
                  label: 'Mais comum oficial',
                  value: _brl2.format(item.mc),
                ),
                _ModalKeyValueRow(
                  label: 'Máximo oficial',
                  value: _brl2.format(item.max),
                ),
                _ModalKeyValueRow(
                  label: 'Situação',
                  value: item.situation.label,
                ),
                _ModalKeyValueRow(
                  label: 'Boletim',
                  value: '$dateBr · $marketName',
                  isLast: true,
                ),
              ],
            ),
          ),
        ),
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
              'aqui com conversor por produto (1 kg até 1 t) assim que houver '
              'conexão ou cache salvo.',
              style: context.mcText.bodySmall?.copyWith(color: mc.textSecondary),
            ),
          ],
        ),
      );
    }

    final localQuery = InputSanitizer.normalizeSearchText(_ceasaQuery);
    final effectiveQuery = localQuery.isNotEmpty ? localQuery : normalizedQuery;

    final userMatchedItems = activeCropsFilter.isNotEmpty
        ? CropMarketMatcher.filterByCrops(snapshot.items, activeCropsFilter)
        : snapshot.items;

    final bool applyCropFilter =
        activeCropsFilter.isNotEmpty && !_ceasaShowAll && localQuery.isEmpty;
    final baseList = applyCropFilter ? userMatchedItems : snapshot.items;

    final filtered = effectiveQuery.isEmpty
        ? baseList
        : baseList
            .where(
              (item) => InputSanitizer.normalizeSearchText(item.name)
                  .contains(effectiveQuery),
            )
            .toList(growable: false);

    final bool hasMoreToExpand = !_ceasaShowAll &&
        (applyCropFilter || filtered.length > 24);
    final displayItems = _ceasaShowAll || effectiveQuery.isNotEmpty
        ? filtered
        : filtered.take(24).toList(growable: false);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCardTopline(
            label: 'CEASA-ES · Grande Vitória',
            leading: const AppIcon(AppIconName.sprout, size: 16),
            trailing: AppStatusBadge(
              label: _formatDateBr(snapshot.quoteDate),
              tone: AppBadgeTone.neutral,
            ),
          ),
          const SizedBox(height: 10),
          // Campo de busca dedicado na CEASA-ES (paridade Web)
          TextField(
            controller: _ceasaSearchCtrl,
            onChanged: (v) => setState(() => _ceasaQuery = v),
            decoration: InputDecoration(
              hintText: 'Buscar produto na CEASA-ES...',
              filled: true,
              fillColor: mc.inputBg,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              suffixIcon: _ceasaQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Limpar busca CEASA',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => setState(() {
                        _ceasaSearchCtrl.clear();
                        _ceasaQuery = '';
                      }),
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: mc.borderSubtle),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: mc.borderSubtle),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Botao verde largo "Ver todos os precos (N)" (paridade Web)
          Material(
            color: mc.brandPrimary,
            borderRadius: AppRadii.pillBorder,
            child: InkWell(
              borderRadius: AppRadii.pillBorder,
              onTap: () => setState(() {
                if (hasMoreToExpand) {
                  _ceasaShowAll = true;
                } else {
                  _ceasaShowAll = false;
                  _ceasaSearchCtrl.clear();
                  _ceasaQuery = '';
                }
              }),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                alignment: Alignment.center,
                child: Text(
                  hasMoreToExpand
                      ? 'Ver todos os preços (${snapshot.itemCount})'
                      : (activeCropsFilter.isNotEmpty
                          ? 'Mostrar minhas culturas (${userMatchedItems.length})'
                          : 'Exibindo todos os preços (${filtered.length})'),
                  style: context.mcText.labelLarge?.copyWith(
                    color: mc.onBrand,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (displayItems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Nenhum produto encontrado na CEASA-ES para o filtro atual.',
                style: context.mcText.bodySmall?.copyWith(color: mc.textMuted),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final useTwoCols = constraints.maxWidth > 660;
                if (useTwoCols) {
                  final cardW = (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final item in displayItems)
                        SizedBox(
                          width: cardW,
                          child: _CeasaProductCard(
                            item: item,
                            factor:
                                _ceasaCardFactors[item.key] ?? CeasaUnitFactor.kg1,
                            formatBrl: _brl2.format,
                            onChangeFactor: (f) => setState(
                              () => _ceasaCardFactors[item.key] = f,
                            ),
                            onOpenInfo: () => _showCeasaInfoSheet(
                              context,
                              item,
                              snapshot,
                            ),
                          ),
                        ),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < displayItems.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      _CeasaProductCard(
                        item: displayItems[i],
                        factor: _ceasaCardFactors[displayItems[i].key] ??
                            CeasaUnitFactor.kg1,
                        formatBrl: _brl2.format,
                        onChangeFactor: (f) => setState(
                          () => _ceasaCardFactors[displayItems[i].key] = f,
                        ),
                        onOpenInfo: () => _showCeasaInfoSheet(
                          context,
                          displayItems[i],
                          snapshot,
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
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

class _CircleInfoButton extends StatelessWidget {
  const _CircleInfoButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Material(
      color: mc.bgCardSubtle,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: mc.borderSubtle),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.info_outline_rounded,
            size: 17,
            color: mc.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _CircleCloseButton extends StatelessWidget {
  const _CircleCloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Material(
      color: mc.bgCardSubtle,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: mc.borderSubtle),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.close_rounded,
            size: 18,
            color: mc.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ModalKeyValueRow extends StatelessWidget {
  const _ModalKeyValueRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                  color: mc.borderSubtle.withValues(alpha: 0.45),
                ),
              ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            flex: 4,
            child: Text(
              label,
              style: context.mcText.bodySmall?.copyWith(
                color: mc.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: context.mcText.bodySmall?.copyWith(
                color: mc.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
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
    required this.onOpenInfo,
    this.onToggleWheatUnit,
    this.onSelectForChart,
  });

  final MarketQuoteModel quote;
  final bool selected;
  final bool wheatAsSaca;
  final String Function(double) formatBrl2;
  final VoidCallback onOpenInfo;
  final VoidCallback? onToggleWheatUnit;
  final VoidCallback? onSelectForChart;

  String _shortDateFallback() {
    if (quote.series.isNotEmpty && quote.series.last.label.isNotEmpty) {
      return quote.series.last.label;
    }
    final d = quote.quoteDate;
    if (d != null && d.length >= 5) return d.substring(0, 5);
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final isDown = quote.trend == 'down';
    final trendColor = isDown ? AppColors.statusDanger : mc.brandPrimary;
    final sparkValues = quote.series.map((p) => p.value).toList(growable: false);
    final lastLabel = _shortDateFallback();

    final isWheat = onToggleWheatUnit != null;
    final sacaPrice = quote.rawValue > 0
        ? formatBrl2(quote.rawValue / (1000.0 / 60.0))
        : '--';
    final displayPrice = (isWheat && wheatAsSaca) ? sacaPrice : quote.price;
    final displayUnit = (isWheat && wheatAsSaca) ? 'saca 60 kg' : quote.unit;

    final hasRegionalRef = quote.regionalRefLabel != null &&
        quote.regionalRefPrice != null;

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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mcText.titleMedium?.copyWith(
                    color: mc.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isWheat) ...[
                Material(
                  color: mc.brandPrimary.withValues(alpha: 0.14),
                  borderRadius: AppRadii.pillBorder,
                  child: InkWell(
                    borderRadius: AppRadii.pillBorder,
                    onTap: onToggleWheatUnit,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.pillBorder,
                        border: Border.all(
                          color: mc.brandPrimary.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        wheatAsSaca ? 'Ver t' : 'Ver saca',
                        style: context.mcText.labelSmall?.copyWith(
                          color: mc.brandPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              _CircleInfoButton(onPressed: onOpenInfo),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 5,
                      runSpacing: 2,
                      children: [
                        Text(
                          displayPrice,
                          style: context.mcText.headlineMedium?.copyWith(
                            fontSize: 25,
                            color: mc.textPrimary,
                            fontWeight: FontWeight.w800,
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
                    const SizedBox(height: 8),
                    AppStatusBadge(
                      label: quote.variationLabel,
                      tone: !quote.isLiveApi
                          ? AppBadgeTone.neutral
                          : (isDown ? AppBadgeTone.danger : AppBadgeTone.brand),
                    ),
                  ],
                ),
              ),
              if (sparkValues.length >= 2) ...[
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    MiniSparkline(values: sparkValues, color: trendColor),
                    if (lastLabel.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        lastLabel,
                        style: context.mcText.labelSmall?.copyWith(
                          color: mc.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
          if (isWheat && quote.rawValue > 0) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: mc.brandPrimary.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: mc.brandPrimary.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      wheatAsSaca ? 'Tonelada' : 'Saca 60 kg',
                      style: context.mcText.bodyMedium?.copyWith(
                        color: mc.brandPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    wheatAsSaca ? quote.price : sacaPrice,
                    style: context.mcText.titleSmall?.copyWith(
                      color: mc.brandPrimary,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ] else if (hasRegionalRef) ...[
            const SizedBox(height: 14),
            Divider(
              height: 1,
              color: mc.borderSubtle.withValues(alpha: 0.55),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    quote.regionalRefLabel!,
                    style: context.mcText.bodySmall?.copyWith(
                      color: mc.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ),
                Text(
                  quote.regionalRefPrice!,
                  style: context.mcText.titleSmall?.copyWith(
                    color: mc.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CeasaProductCard extends StatelessWidget {
  const _CeasaProductCard({
    required this.item,
    required this.factor,
    required this.formatBrl,
    required this.onChangeFactor,
    required this.onOpenInfo,
  });

  final CeasaLiveItem item;
  final CeasaUnitFactor factor;
  final String Function(double) formatBrl;
  final ValueChanged<CeasaUnitFactor> onChangeFactor;
  final VoidCallback onOpenInfo;

  String _shortSituationLabel() => switch (item.situation) {
        CeasaSituation.mfi => 'Firme',
        CeasaSituation.mfr => 'Fraco',
        CeasaSituation.me => 'Estável',
        CeasaSituation.unknown => '',
      };

  String _slashUnit() {
    if (!item.isPerKg) return item.unit.toLowerCase();
    return factor == CeasaUnitFactor.kg1 ? 'kg' : factor.label;
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mcColors;
    final glass = SolarAtmosphereScope.maybeOf(context)?.palette;
    final sitLabel = _shortSituationLabel();

    final Color pillBg;
    final Color pillFg;
    switch (item.situation) {
      case CeasaSituation.mfi:
        pillBg = mc.brandSoftBg;
        pillFg = mc.brandSoftText;
      case CeasaSituation.mfr:
        pillBg = mc.alertWarningBg;
        pillFg = mc.alertWarningText;
      case CeasaSituation.me:
      case CeasaSituation.unknown:
        pillBg = mc.bgCardSubtle;
        pillFg = mc.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: glass?.cardSubtleBg ?? mc.bgCardSubtle,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: glass?.cardBorder ?? mc.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.name.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.mcText.titleSmall?.copyWith(
                    color: mc.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _CircleInfoButton(onPressed: onOpenInfo),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 4,
                  children: [
                    Text(
                      formatBrl(item.convertedMc(factor)),
                      style: context.mcText.headlineSmall?.copyWith(
                        fontSize: 23,
                        color: mc.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      '/ ${_slashUnit()}',
                      style: context.mcText.bodySmall?.copyWith(
                        color: mc.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (sitLabel.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: AppRadii.pillBorder,
                  ),
                  child: Text(
                    sitLabel,
                    style: context.mcText.labelSmall?.copyWith(
                      color: pillFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: mc.borderSubtle.withValues(alpha: 0.55),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Mín. ${formatBrl(item.convertedMin(factor))} · '
                  'Máx. ${formatBrl(item.convertedMax(factor))}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.mcText.bodySmall?.copyWith(
                    color: mc.textSecondary,
                    fontSize: 12.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (item.isPerKg)
                PopupMenuButton<CeasaUnitFactor>(
                  tooltip: 'Selecionar unidade',
                  initialValue: factor,
                  onSelected: onChangeFactor,
                  itemBuilder: (ctx) => [
                    for (final f in CeasaUnitFactor.values)
                      PopupMenuItem<CeasaUnitFactor>(
                        value: f,
                        child: Text(
                          f.label,
                          style: ctx.mcText.bodyMedium?.copyWith(
                            fontWeight: f == factor
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 96,
                      minHeight: 36,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: mc.inputBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: mc.borderSubtle),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          factor.label,
                          style: context.mcText.labelMedium?.copyWith(
                            color: mc.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: mc.textSecondary,
                        ),
                      ],
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: mc.bgCardSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: mc.borderSubtle),
                  ),
                  child: Text(
                    item.unit,
                    style: context.mcText.labelSmall?.copyWith(
                      color: mc.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
