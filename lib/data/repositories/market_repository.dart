import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:intl/intl.dart';

import '../../core/config/cache_policies.dart';
import '../../core/network/cached_resource.dart';
import '../../core/utils/business_days.dart';
import '../../core/utils/result.dart';
import '../datasources/local/ceasa_reference_db.dart';
import '../datasources/remote/market_remote_datasource.dart';
import '../local/app_database.dart';
import '../models/market_models.dart';

/// Repositorio offline-first de Mercado Agricola v2.15.0:
/// - AwesomeAPI ao vivo (USD/EUR + 15 dias)
/// - CEPEA/ESALQ + AgroDoc + Painel Commodities via rotas Vercel (`/api/market-*`)
/// - Espelho diario CEASA-ES (`/data/ceasa-es-latest.json`)
/// Sem marcar referencias locais como `isLiveApi: true`.
class MarketRepository {
  MarketRepository({
    required this._db,
    required this._remote,
    required this._isOnline,
    required this._isDataSaverActive,
  });

  static const String _cacheRowId = 'market_live_overview_v3';
  static const double _kgPerTonOverSaca = 1000.0 / 60.0; // 16.6667

  final AppDatabase _db;
  final MarketRemoteDataSource _remote;
  final bool Function() _isOnline;
  final bool Function() _isDataSaverActive;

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

  Future<CachedResource<MarketOverviewModel>> getOverview({
    bool forceRefresh = false,
    DateTime? nowUtc,
  }) async {
    final now = nowUtc ?? DateTime.now().toUtc();
    final ttl = CachePolicies.effectiveMarketTtl(
      dataSaver: _isDataSaverActive(),
    );

    final cached = await _readCachedPayload();
    final isFresh = cached != null && now.difference(cached.syncedAtUtc) < ttl;

    if (!forceRefresh && isFresh) {
      return CachedResource(
        data: buildOverview(cached, nowUtc: now),
        origin: DataOrigin.cache,
        fetchedAtUtc: cached.syncedAtUtc,
        validUntilUtc: cached.syncedAtUtc.add(ttl),
      );
    }

    if (!_isOnline()) {
      return CachedResource(
        data: buildOverview(cached, nowUtc: now),
        origin: cached != null ? DataOrigin.staleCache : DataOrigin.localReference,
        fetchedAtUtc: cached?.syncedAtUtc,
        validUntilUtc: cached?.syncedAtUtc.add(ttl),
      );
    }

    final res = await _remote.fetchMarketPayload(previous: cached);
    if (res is Success<LiveMarketCachePayload>) {
      await _saveCachedPayload(res.value);
      await _db.syncStateDao.recordSuccess(
        accountId: 'public',
        aggregateKey: 'market',
        atUtc: res.value.syncedAtUtc,
      );
      return CachedResource(
        data: buildOverview(res.value, nowUtc: now),
        origin: DataOrigin.live,
        fetchedAtUtc: res.value.syncedAtUtc,
        validUntilUtc: res.value.syncedAtUtc.add(ttl),
      );
    }

    final failure = (res as Failure<LiveMarketCachePayload>).error;
    return CachedResource(
      data: buildOverview(cached, nowUtc: now),
      origin: cached != null ? DataOrigin.staleCache : DataOrigin.localReference,
      fetchedAtUtc: cached?.syncedAtUtc,
      validUntilUtc: cached?.syncedAtUtc.add(ttl),
      lastError: failure,
    );
  }

  MarketOverviewModel buildOverview(
    LiveMarketCachePayload? payload, {
    DateTime? nowUtc,
  }) {
    final now = nowUtc ?? DateTime.now().toUtc();
    const ref = CeasaReferenceDb.referenceSeries;
    const labels = CeasaReferenceDb.fallbackDayLabels;
    final usdRef = ref['usd']!;
    final eurRef = ref['eur']!;

    final isLiveFx = payload?.usd != null && payload!.usd!.bid > 0;
    final usdBid = isLiveFx ? payload.usd!.bid : usdRef.last;
    final usdPct = isLiveFx ? payload.usd!.pctChange : 0.0;
    final eurBid = (payload?.eur != null && payload!.eur!.bid > 0)
        ? payload.eur!.bid
        : eurRef.last;
    final eurPct = payload?.eur?.pctChange ?? 0.0;

    String fmtPct(double? pct) {
      if (pct == null) return 'Sem variação diária';
      final rounded = (pct * 100).round() / 100;
      final sign = rounded > 0 ? '+' : '';
      return '$sign${rounded.toStringAsFixed(2).replaceAll('.', ',')}%';
    }

    String trendFromPct(double? pct) {
      if (pct == null) return 'flat';
      if (pct > 0) return 'up';
      if (pct < 0) return 'down';
      return 'flat';
    }

    String? fmtDateBr(String? raw) {
      if (raw == null || raw.trim().isEmpty) return null;
      final iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw.trim());
      if (iso != null) {
        return '${iso.group(3)}/${iso.group(2)}/${iso.group(1)}';
      }
      return raw.trim();
    }

    String fmtUsd(double val) =>
        'US\$ ${NumberFormat('#,##0', 'pt_BR').format(val.round())}';

    List<MarketChartPoint> pts(List<double> values, String Function(double) fmt) {
      return [
        for (var i = 0; i < values.length; i++)
          MarketChartPoint(
            label: i < labels.length ? labels[i] : 'D${i + 1}',
            value: values[i],
            formattedValue: fmt(values[i]),
          ),
      ];
    }

    final usd = payload?.usd;
    final eur = payload?.eur;

    // "Ao vivo" so vale para leitura do ultimo dia util; antes disso, a data.
    String fxStatus(RawCurrencyQuote? quote) {
      if (quote == null || quote.bid <= 0) return 'Referência';
      final date = quote.createdAt ?? payload?.syncedAtUtc.toIso8601String();
      return BusinessDays.isCurrentQuote(date, nowUtc: now)
          ? 'Ao vivo'
          : 'Cotação de ${fmtDateBr(date)}';
    }

    String fxSource(RawCurrencyQuote? quote) => quote == null || quote.bid <= 0
        ? 'Referência local offline'
        : '${fxStatus(quote)} · AwesomeAPI (15 dias)';

    final currencies = [
      MarketQuoteModel(
        id: 'fx-usd',
        group: MarketGroupKind.currency,
        name: 'Dólar (USD)',
        badge: 'Moeda · ${fxStatus(usd)}',
        region: 'Estados Unidos (USD)',
        unit: '1 USD em BRL',
        price: _brl2.format(usdBid),
        rawValue: usdBid,
        secondaryValueLabel: usd != null
            ? 'Mín. ${_brl2.format(usd.low)} · Máx. ${_brl2.format(usd.high)}'
            : 'Valor de referência local (offline)',
        variationLabel: isLiveFx ? fmtPct(usdPct) : 'Sem leitura ao vivo',
        trend: trendFromPct(usdPct),
        plainMeaning:
            'Câmbio comercial usado para exportação e compra de insumos importados.',
        sourceLabel: fxSource(usd),
        isLiveApi: isLiveFx,
        series: (usd != null && usd.history7d.length >= 2)
            ? usd.history7d
            : pts(usdRef, _brl2.format),
      ),
      MarketQuoteModel(
        id: 'fx-eur',
        group: MarketGroupKind.currency,
        name: 'Euro (EUR)',
        badge: 'Moeda · ${fxStatus(eur)}',
        region: 'União Europeia (EUR)',
        unit: '1 EUR em BRL',
        price: _brl2.format(eurBid),
        rawValue: eurBid,
        secondaryValueLabel: eur != null
            ? 'Mín. ${_brl2.format(eur.low)} · Máx. ${_brl2.format(eur.high)}'
            : 'Valor de referência local (offline)',
        variationLabel: eur != null ? fmtPct(eurPct) : 'Sem leitura ao vivo',
        trend: trendFromPct(eurPct),
        plainMeaning:
            'Referência para exportadores de café, frutas e gengibre para a Europa.',
        sourceLabel: fxSource(eur),
        isLiveApi: eur != null,
        series: (eur != null && eur.history7d.length >= 2)
            ? eur.history7d
            : pts(eurRef, _brl2.format),
      ),
    ];

    String? fmtDateShort(String? raw) {
      if (raw == null || raw.trim().isEmpty) return null;
      final iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw.trim());
      if (iso != null) {
        return '${iso.group(3)}/${iso.group(2)}';
      }
      final br = RegExp(r'^(\d{2})/(\d{2})').firstMatch(raw.trim());
      if (br != null) {
        return '${br.group(1)}/${br.group(2)}';
      }
      return raw.trim();
    }

    // Zero frozen commodity prices masquerading as live (v2.15.0 §4):
    // When live API data is absent, show explicit "Sem cotação atual" and isLiveApi: false.
    MarketQuoteModel buildLiveOrEmpty({
      required String id,
      required String name,
      required String region,
      required String unit,
      required String meaning,
      required RawCommoditySeries? liveSeries,
      double? legacyScalar,
      String defaultSource = 'CEPEA/ESALQ (CC BY-NC 4.0)',
      bool formatWhole = false,
      double? Function(double value)? secondaryTonFactor,
      String? regionalRefLabel,
      String? regionalRefPrice,
      String? footnote,
      String? Function(double value, String? dateBr, String? monthPct)?
          summaryBuilder,
    }) {
      final fmt = formatWhole ? _brl0.format : _brl2.format;
      final val = liveSeries?.value ?? legacyScalar;
      if (val == null || val <= 0) {
        return MarketQuoteModel(
          id: id,
          group: MarketGroupKind.national,
          name: name,
          badge: 'Indisponível',
          region: region,
          unit: unit,
          price: 'Sem cotação atual',
          rawValue: 0,
          variationLabel: 'Aguardando API',
          trend: 'flat',
          plainMeaning: meaning,
          sourceLabel: defaultSource,
          isLiveApi: false,
          series: const [],
          footnote: footnote,
        );
      }

      final usdNote = liveSeries?.usdValue != null
          ? '≈ ${fmtUsd(liveSeries!.usdValue!)} / $unit'
          : (secondaryTonFactor != null && secondaryTonFactor(val) != null
              ? '≈ ${_brl0.format(secondaryTonFactor(val)!)} / t'
              : '≈ ${fmtUsd(val / usdBid)}');
      final dateBr = fmtDateBr(liveSeries?.quoteDate);
      final monthPct = liveSeries?.monthlyPctChange != null
          ? fmtPct(liveSeries!.monthlyPctChange)
          : null;
      final summary = summaryBuilder?.call(val, dateBr, monthPct) ??
          [
            if (dateBr != null) 'Data: $dateBr',
            if (monthPct != null) 'Mês: $monthPct',
            usdNote,
          ].join(' · ');

      final dateShort = fmtDateShort(liveSeries?.quoteDate);
      final isWeekly = liveSeries?.isWeeklyReference ?? false;
      final isCurrent = !isWeekly &&
          BusinessDays.isCurrentQuote(liveSeries?.quoteDate, nowUtc: now);
      final statusLabel = isWeekly
          ? 'Ref. semanal${dateBr != null ? ' de $dateBr' : ''}'
          : isCurrent
              ? 'Ao vivo'
              : (dateBr != null ? 'Cotação de $dateBr' : 'Última cotação salva');
      final pct = liveSeries?.dailyPctChange;
      final String variationLabel;
      if (isWeekly) {
        variationLabel = dateShort != null ? 'Semanal · $dateShort' : 'Semanal';
      } else if (pct != null) {
        variationLabel = isCurrent || dateShort == null
            ? fmtPct(pct)
            : '${fmtPct(pct)} · $dateShort';
      } else {
        variationLabel = dateBr ?? 'Sem data';
      }

      return MarketQuoteModel(
        id: id,
        group: MarketGroupKind.national,
        name: name,
        badge: '$statusLabel · $unit',
        region: liveSeries?.regionLabel ?? region,
        unit: unit,
        price: fmt(val),
        rawValue: val,
        secondaryValueLabel: usdNote,
        variationLabel: variationLabel,
        trend: trendFromPct(liveSeries?.dailyPctChange),
        plainMeaning: meaning,
        sourceLabel: liveSeries?.sourceLabel ?? defaultSource,
        isLiveApi: true,
        series: liveSeries?.history ?? const [],
        quoteDate: dateBr,
        monthlyPctLabel: monthPct,
        regionalRefLabel: regionalRefLabel,
        regionalRefPrice: regionalRefPrice,
        summaryDetail: summary,
        footnote: footnote,
      );
    }

    final milhoEsDateShort = fmtDateShort(payload?.liveMilhoEsDate);
    final sojaEsDateShort = fmtDateShort(payload?.liveSojaEsDate);

    final national = [
      buildLiveOrEmpty(
        id: 'nat-cafe-arabica',
        name: 'Café Arábica',
        region: 'Brasil (CEPEA/ESALQ)',
        unit: 'saca 60 kg',
        meaning: 'Indicador físico de Café Arábica tipo 6 bebida dura.',
        liveSeries: payload?.cepeaArabica,
      ),
      buildLiveOrEmpty(
        id: 'nat-cafe-conilon',
        name: 'Café Conilon',
        region: 'Espírito Santo (Robusta/Conilon)',
        unit: 'saca 60 kg',
        meaning: 'Indicador capixaba tipo 6/7 bica corrida (CEPEA/ESALQ).',
        liveSeries: payload?.cepeaRobusta,
      ),
      buildLiveOrEmpty(
        id: 'nat-boi-gordo',
        name: 'Boi Gordo',
        region: 'São Paulo (SP) · Ref. MS',
        unit: 'arroba 15 kg',
        meaning: 'Indicador de boi gordo à vista (CEPEA/ESALQ / AgroDoc AI).',
        liveSeries: payload?.cepeaBoiSpot,
        legacyScalar: payload?.liveBoiGordoArroba,
        regionalRefLabel:
            payload?.liveBoiMsValue != null && payload!.liveBoiMsValue! > 0
                ? 'MS · AgroDoc'
                : null,
        regionalRefPrice:
            payload?.liveBoiMsValue != null && payload!.liveBoiMsValue! > 0
                ? _brl2.format(payload.liveBoiMsValue!)
                : null,
      ),
      buildLiveOrEmpty(
        id: 'nat-soja-saca',
        name: 'Soja em Grão',
        region: 'Paranaguá (PR)',
        unit: 'saca 60 kg',
        meaning: 'Preço médio pago pela saca de 60 kg no mercado físico.',
        liveSeries: payload?.cepeaSojaParanagua,
        legacyScalar: payload?.liveSojaPerSaca,
        secondaryTonFactor: (v) => v * _kgPerTonOverSaca,
        regionalRefLabel:
            payload?.liveSojaEsValue != null && payload!.liveSojaEsValue! > 0
                ? (sojaEsDateShort != null ? 'ES ($sojaEsDateShort)' : 'ES')
                : null,
        regionalRefPrice:
            payload?.liveSojaEsValue != null && payload!.liveSojaEsValue! > 0
                ? _brl2.format(payload.liveSojaEsValue!)
                : null,
      ),
      buildLiveOrEmpty(
        id: 'nat-milho-saca',
        name: 'Milho Seco',
        region: 'Campinas (SP) · Ref. ES',
        unit: 'saca 60 kg',
        meaning: 'Referência de grão e custo de ração na propriedade.',
        liveSeries: payload?.cepeaMilhoCampinas,
        legacyScalar: payload?.liveMilhoPerSaca,
        secondaryTonFactor: (v) => v * _kgPerTonOverSaca,
        regionalRefLabel:
            payload?.liveMilhoEsValue != null && payload!.liveMilhoEsValue! > 0
                ? (milhoEsDateShort != null ? 'ES ($milhoEsDateShort)' : 'ES')
                : null,
        regionalRefPrice:
            payload?.liveMilhoEsValue != null && payload!.liveMilhoEsValue! > 0
                ? _brl2.format(payload.liveMilhoEsValue!)
                : null,
      ),
      buildLiveOrEmpty(
        id: 'nat-trigo-ton',
        name: 'Trigo (Ref. Ração)',
        region: 'Paraná (PR)',
        unit: 'tonelada',
        meaning:
            'Estimativa indireta para custo de farelo de trigo e ração animal (aves, bovinos e equinos) — não existe API diária oficial de ração pronta.',
        liveSeries: payload?.cepeaTrigoParana,
        defaultSource: 'CEPEA/ESALQ · proxy de insumo',
        formatWhole: false,
        footnote:
            'Cálculo de saca 60 kg: valor da tonelada ÷ 16,667. Proxy indireto para farelo/ração (não há API diária de ração pronta).',
        summaryBuilder: (val, dateBr, monthPct) {
          final saca = _brl2.format(val / _kgPerTonOverSaca);
          return [
            if (dateBr != null) 'Data: $dateBr',
            if (monthPct != null) 'Mês: $monthPct',
            '~$saca/sc 60 kg',
          ].join(' · ');
        },
      ),
    ];

    // Export Parity (US$/t = usdValue * 1000/60) from live CEPEA usdValue when available.
    final exterior = <MarketQuoteModel>[];
    void addExportParity({
      required String id,
      required String name,
      required RawCommoditySeries? source,
      required String region,
    }) {
      if (source?.usdValue == null || source!.usdValue! <= 0) return;
      final usdPerTon = source.usdValue! * _kgPerTonOverSaca;
      exterior.add(
        MarketQuoteModel(
          id: id,
          group: MarketGroupKind.exterior,
          name: name,
          badge: 'Paridade · US\$/t',
          region: region,
          unit: 'tonelada',
          price: '${fmtUsd(usdPerTon)} / t',
          rawValue: usdPerTon,
          secondaryValueLabel: '≈ ${_brl0.format(usdPerTon * usdBid)} / t',
          variationLabel: BusinessDays.isCurrentQuote(
            source.quoteDate,
            nowUtc: now,
          )
              ? fmtPct(source.dailyPctChange)
              : (fmtDateShort(source.quoteDate) ?? 'Sem data'),
          trend: trendFromPct(source.dailyPctChange),
          plainMeaning:
              'Paridade de exportação calculada a partir do valor em dólar CEPEA.',
          sourceLabel: '${source.sourceLabel} + AwesomeAPI',
          isLiveApi: true,
          isUsdSeries: true,
          // Cada dia usa o dolar daquele dia, publicado junto com o indicador.
          series: [
            for (final pt in source.history)
              if ((pt.usdValue ?? 0) > 0)
                MarketChartPoint(
                  label: pt.label,
                  value: pt.usdValue! * _kgPerTonOverSaca,
                  formattedValue:
                      '${fmtUsd(pt.usdValue! * _kgPerTonOverSaca)} / t',
                ),
          ],
        ),
      );
    }

    addExportParity(
      id: 'ext-arabica-ton',
      name: 'Café Arábica (Exportação)',
      source: payload?.cepeaArabica,
      region: 'FOB Brasil',
    );
    addExportParity(
      id: 'ext-conilon-ton',
      name: 'Café Conilon (Exportação)',
      source: payload?.cepeaRobusta,
      region: 'ES → Exterior',
    );
    addExportParity(
      id: 'ext-soja-ton',
      name: 'Soja (Exportação)',
      source: payload?.cepeaSojaParanagua,
      region: payload?.cepeaSojaParanagua?.regionLabel ?? 'Porto de Paranaguá',
    );

    final syncedTime = payload?.syncedAtUtc.subtract(const Duration(hours: 3));
    final hh = syncedTime?.hour.toString().padLeft(2, '0') ?? '';
    final mm = syncedTime?.minute.toString().padLeft(2, '0') ?? '';
    final hasLiveAgro = payload?.hasAnyLiveCommodity ?? false;

    return MarketOverviewModel(
      currencies: currencies,
      nationalQuotes: national,
      exteriorQuotes: exterior,
      ceasaSnapshot: payload?.ceasaSnapshot,
      liveFxSynced: isLiveFx,
      liveAgroSynced: hasLiveAgro,
      usdToBrlRate: usdBid,
      lastSyncedLabel: (isLiveFx || hasLiveAgro)
          ? 'Atualizado às $hh:$mm BRT'
          : 'Sem sincronização ao vivo — conecte-se para atualizar',
      syncedAtUtc: payload?.syncedAtUtc,
    );
  }

  Future<LiveMarketCachePayload?> _readCachedPayload() async {
    final row = await _db.marketDao.getById(_cacheRowId);
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.payloadJson);
      if (decoded is Map<String, dynamic>) {
        return LiveMarketCachePayload.fromJson(decoded);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> _saveCachedPayload(LiveMarketCachePayload payload) {
    return _db.marketDao.upsertQuote(
      MarketQuotesTableCompanion.insert(
        id: _cacheRowId,
        groupKind: 'overview',
        sourceName: 'AwesomeAPI+CEPEA+CEASA-ES',
        isLive: Value(payload.usd != null || payload.hasAnyLiveCommodity),
        fetchedAtUtc: payload.syncedAtUtc,
        payloadJson: jsonEncode(payload.toJson()),
      ),
    );
  }
}
