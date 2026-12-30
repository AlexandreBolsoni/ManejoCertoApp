import 'package:flutter/foundation.dart';

import '../../core/utils/input_sanitizer.dart';
import 'ceasa_models.dart';

enum MarketGroupKind {
  currency('currency'),
  national('national'),
  exterior('exterior');

  const MarketGroupKind(this.storageKey);
  final String storageKey;
}

@immutable
class MarketChartPoint {
  const MarketChartPoint({
    required this.label,
    required this.value,
    required this.formattedValue,
    this.usdValue,
  });

  factory MarketChartPoint.fromJson(Map<String, dynamic> json) {
    return MarketChartPoint(
      label: (json['label'] ?? '').toString(),
      value: InputSanitizer.parseDouble(json['value']) ?? 0,
      formattedValue: (json['formattedValue'] ?? '').toString(),
      usdValue: InputSanitizer.parseDouble(json['usdValue']),
    );
  }

  final String label;
  final double value;
  final String formattedValue;

  /// Valor em dolar publicado pela fonte para o mesmo dia.
  final double? usdValue;

  Map<String, dynamic> toJson() => {
        'label': label,
        'value': value,
        'formattedValue': formattedValue,
        if (usdValue != null) 'usdValue': usdValue,
      };
}

@immutable
class RawCurrencyQuote {
  const RawCurrencyQuote({
    required this.bid,
    required this.high,
    required this.low,
    required this.pctChange,
    this.createdAt,
    this.history7d = const [],
  });

  static RawCurrencyQuote? tryFromAwesomeJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final bid = InputSanitizer.parseDouble(raw['bid']);
    if (bid == null || bid <= 0) return null;
    return RawCurrencyQuote(
      bid: bid,
      high: InputSanitizer.parseDouble(raw['high']) ?? bid,
      low: InputSanitizer.parseDouble(raw['low']) ?? bid,
      pctChange: InputSanitizer.parseDouble(raw['pctChange']) ?? 0,
      createdAt: raw['create_date']?.toString(),
    );
  }

  factory RawCurrencyQuote.fromJson(Map<String, dynamic> json) {
    final histRaw = json['history7d'];
    final history = histRaw is List
        ? histRaw
            .whereType<Map<String, dynamic>>()
            .map(MarketChartPoint.fromJson)
            .toList(growable: false)
        : const <MarketChartPoint>[];
    final bid = InputSanitizer.parseDouble(json['bid']) ?? 0;
    return RawCurrencyQuote(
      bid: bid,
      high: InputSanitizer.parseDouble(json['high']) ?? bid,
      low: InputSanitizer.parseDouble(json['low']) ?? bid,
      pctChange: InputSanitizer.parseDouble(json['pctChange']) ?? 0,
      createdAt: json['createdAt']?.toString(),
      history7d: history,
    );
  }

  final double bid;
  final double high;
  final double low;
  final double pctChange;
  final String? createdAt;
  final List<MarketChartPoint> history7d;

  RawCurrencyQuote copyWith({List<MarketChartPoint>? history7d}) {
    return RawCurrencyQuote(
      bid: bid,
      high: high,
      low: low,
      pctChange: pctChange,
      createdAt: createdAt,
      history7d: history7d ?? this.history7d,
    );
  }

  Map<String, dynamic> toJson() => {
        'bid': bid,
        'high': high,
        'low': low,
        'pctChange': pctChange,
        'createdAt': createdAt,
        'history7d': history7d.map((p) => p.toJson()).toList(growable: false),
      };
}

/// Serie real retornada pelas rotas Vercel `/api/market-*` (v2.15.0).
@immutable
class RawCommoditySeries {
  const RawCommoditySeries({
    required this.value,
    required this.sourceLabel,
    this.usdValue,
    this.dailyPctChange,
    this.monthlyPctChange,
    this.quoteDate,
    this.history = const [],
    this.regionLabel,
    this.isWeeklyReference = false,
  });

  static RawCommoditySeries? tryFromApiJson(
    Object? raw, {
    required String defaultSource,
    required String Function(double) formatValue,
    double minValidValue = 1.0,
    String? regionLabel,
  }) {
    if (raw is! Map<String, dynamic>) return null;
    final val = InputSanitizer.parseDouble(raw['value'] ?? raw['price']);
    if (val == null || val < minValidValue) return null;

    final histRaw = raw['history'];
    final history = <MarketChartPoint>[];
    if (histRaw is List) {
      for (final item in histRaw) {
        if (item is! Map<String, dynamic>) continue;
        final hVal = InputSanitizer.parseDouble(item['value'] ?? item['price']);
        if (hVal == null || hVal <= 0) continue;
        final rawDate =
            (item['quoteDate'] ?? item['date'] ?? item['label'] ?? '')
                .toString();
        final label = _compactBrDate(rawDate);
        history.add(
          MarketChartPoint(
            label: label.isNotEmpty ? label : '${history.length + 1}',
            value: hVal,
            formattedValue: formatValue(hVal),
            usdValue: InputSanitizer.parseDouble(item['usdValue']),
          ),
        );
      }
    }

    return RawCommoditySeries(
      value: val,
      usdValue: InputSanitizer.parseDouble(raw['usdValue']),
      dailyPctChange: InputSanitizer.parseDouble(raw['dailyPctChange']),
      monthlyPctChange: InputSanitizer.parseDouble(raw['monthlyPctChange']),
      quoteDate: (raw['quoteDate'] ?? raw['date'] ?? raw['updatedAtIso'])
          ?.toString(),
      sourceLabel: (raw['source'] ?? defaultSource).toString(),
      history: history,
      regionLabel: regionLabel,
    );
  }

  /// Media semanal do Painel Commodities (`painelFallback`), usada quando o
  /// indicador diario nao vem. Com [perTon], converte a saca de 60 kg.
  static RawCommoditySeries? tryFromWeeklyPanel(
    Object? raw, {
    double minValidValue = 1.0,
    bool perTon = false,
  }) {
    if (raw is! Map<String, dynamic>) return null;
    var val = InputSanitizer.parseDouble(raw['mediaBrasil']);
    if (val == null) return null;
    final isSaca =
        (raw['unit'] ?? 'saca').toString().toLowerCase().contains('saca');
    if (perTon && isSaca) val = val * 1000 / 60;
    if (val < minValidValue) return null;
    return RawCommoditySeries(
      value: val,
      quoteDate: raw['weekDate']?.toString(),
      sourceLabel: 'Painel Commodities · média semanal',
      regionLabel: 'Média Brasil',
      isWeeklyReference: true,
    );
  }

  /// A mais recente entre as duas; na mesma data, fica a primeira.
  static RawCommoditySeries? newest(
    RawCommoditySeries? a,
    RawCommoditySeries? b,
  ) {
    if (a == null || b == null) return a ?? b;
    return (b.quoteDate ?? '').compareTo(a.quoteDate ?? '') > 0 ? b : a;
  }

  factory RawCommoditySeries.fromJson(Map<String, dynamic> json) {
    final histRaw = json['history'];
    final history = histRaw is List
        ? histRaw
            .whereType<Map<String, dynamic>>()
            .map(MarketChartPoint.fromJson)
            .toList(growable: false)
        : const <MarketChartPoint>[];
    return RawCommoditySeries(
      value: InputSanitizer.parseDouble(json['value']) ?? 0,
      usdValue: InputSanitizer.parseDouble(json['usdValue']),
      dailyPctChange: InputSanitizer.parseDouble(json['dailyPctChange']),
      monthlyPctChange: InputSanitizer.parseDouble(json['monthlyPctChange']),
      quoteDate: json['quoteDate']?.toString(),
      sourceLabel: (json['sourceLabel'] ?? 'CEPEA/ESALQ').toString(),
      history: history,
      regionLabel: json['regionLabel']?.toString(),
      isWeeklyReference: json['isWeeklyReference'] == true,
    );
  }

  final double value;
  final double? usdValue;
  final double? dailyPctChange;
  final double? monthlyPctChange;
  final String? quoteDate;
  final String sourceLabel;
  final List<MarketChartPoint> history;

  /// Praca real da serie, quando difere da praca padrao do produto.
  final String? regionLabel;
  final bool isWeeklyReference;

  Map<String, dynamic> toJson() => {
        'value': value,
        if (usdValue != null) 'usdValue': usdValue,
        if (dailyPctChange != null) 'dailyPctChange': dailyPctChange,
        if (monthlyPctChange != null) 'monthlyPctChange': monthlyPctChange,
        if (quoteDate != null) 'quoteDate': quoteDate,
        'sourceLabel': sourceLabel,
        if (regionLabel != null) 'regionLabel': regionLabel,
        if (isWeeklyReference) 'isWeeklyReference': true,
        'history': history.map((p) => p.toJson()).toList(growable: false),
      };

  static String _compactBrDate(String raw) {
    final isoMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw);
    if (isoMatch != null) {
      return '${isoMatch.group(3)}/${isoMatch.group(2)}';
    }
    final brMatch = RegExp(r'^(\d{2})/(\d{2})').firstMatch(raw);
    if (brMatch != null) {
      return '${brMatch.group(1)}/${brMatch.group(2)}';
    }
    return raw.length > 8 ? raw.substring(0, 8) : raw;
  }
}

@immutable
class LiveMarketCachePayload {
  const LiveMarketCachePayload({
    required this.syncedAtUtc,
    this.usd,
    this.eur,
    this.liveAgroUpdatedAt,
    this.liveSojaPerSaca,
    this.liveMilhoPerSaca,
    this.liveBoiGordoArroba,
    this.liveBoiMsValue,
    this.liveMilhoEsValue,
    this.liveMilhoEsDate,
    this.liveSojaEsValue,
    this.liveSojaEsDate,
    this.cepeaArabica,
    this.cepeaRobusta,
    this.cepeaSojaParanagua,
    this.cepeaMilhoCampinas,
    this.cepeaTrigoParana,
    this.cepeaBoiSpot,
    this.ceasaSnapshot,
  });

  factory LiveMarketCachePayload.fromJson(Map<String, dynamic> json) {
    RawCommoditySeries? parseSeries(Object? raw) =>
        raw is Map<String, dynamic> ? RawCommoditySeries.fromJson(raw) : null;

    final usdRaw = json['usd'];
    final eurRaw = json['eur'];
    final syncedRaw = json['syncedAtIso'];
    return LiveMarketCachePayload(
      usd: usdRaw is Map<String, dynamic>
          ? RawCurrencyQuote.fromJson(usdRaw)
          : null,
      eur: eurRaw is Map<String, dynamic>
          ? RawCurrencyQuote.fromJson(eurRaw)
          : null,
      liveAgroUpdatedAt: json['liveAgroUpdatedAt']?.toString(),
      liveSojaPerSaca: InputSanitizer.parseDouble(json['liveSojaPerSaca']),
      liveMilhoPerSaca: InputSanitizer.parseDouble(json['liveMilhoPerSaca']),
      liveBoiGordoArroba:
          InputSanitizer.parseDouble(json['liveBoiGordoArroba']),
      liveBoiMsValue: InputSanitizer.parseDouble(json['liveBoiMsValue']),
      liveMilhoEsValue: InputSanitizer.parseDouble(json['liveMilhoEsValue']),
      liveMilhoEsDate: json['liveMilhoEsDate']?.toString(),
      liveSojaEsValue: InputSanitizer.parseDouble(json['liveSojaEsValue']),
      liveSojaEsDate: json['liveSojaEsDate']?.toString(),
      cepeaArabica: parseSeries(json['cepeaArabica']),
      cepeaRobusta: parseSeries(json['cepeaRobusta']),
      cepeaSojaParanagua: parseSeries(json['cepeaSojaParanagua']),
      cepeaMilhoCampinas: parseSeries(json['cepeaMilhoCampinas']),
      cepeaTrigoParana: parseSeries(json['cepeaTrigoParana']),
      cepeaBoiSpot: parseSeries(json['cepeaBoiSpot']),
      ceasaSnapshot: CeasaEsSnapshot.tryFromJson(json['ceasaSnapshot']),
      syncedAtUtc: syncedRaw is String
          ? (DateTime.tryParse(syncedRaw)?.toUtc() ?? DateTime.now().toUtc())
          : DateTime.now().toUtc(),
    );
  }

  final RawCurrencyQuote? usd;
  final RawCurrencyQuote? eur;
  final String? liveAgroUpdatedAt;
  final double? liveSojaPerSaca;
  final double? liveMilhoPerSaca;
  final double? liveBoiGordoArroba;
  final double? liveBoiMsValue;
  final double? liveMilhoEsValue;
  final String? liveMilhoEsDate;
  final double? liveSojaEsValue;
  final String? liveSojaEsDate;
  final RawCommoditySeries? cepeaArabica;
  final RawCommoditySeries? cepeaRobusta;
  final RawCommoditySeries? cepeaSojaParanagua;
  final RawCommoditySeries? cepeaMilhoCampinas;
  final RawCommoditySeries? cepeaTrigoParana;
  final RawCommoditySeries? cepeaBoiSpot;
  final CeasaEsSnapshot? ceasaSnapshot;
  final DateTime syncedAtUtc;

  bool get hasAnyLiveCommodity =>
      cepeaArabica != null ||
      cepeaRobusta != null ||
      cepeaSojaParanagua != null ||
      cepeaMilhoCampinas != null ||
      cepeaTrigoParana != null ||
      cepeaBoiSpot != null ||
      liveSojaPerSaca != null ||
      liveMilhoPerSaca != null ||
      liveBoiGordoArroba != null;

  Map<String, dynamic> toJson() => {
        'usd': usd?.toJson(),
        'eur': eur?.toJson(),
        'liveAgroUpdatedAt': liveAgroUpdatedAt,
        'liveSojaPerSaca': liveSojaPerSaca,
        'liveMilhoPerSaca': liveMilhoPerSaca,
        'liveBoiGordoArroba': liveBoiGordoArroba,
        if (liveBoiMsValue != null) 'liveBoiMsValue': liveBoiMsValue,
        if (liveMilhoEsValue != null) 'liveMilhoEsValue': liveMilhoEsValue,
        if (liveMilhoEsDate != null) 'liveMilhoEsDate': liveMilhoEsDate,
        if (liveSojaEsValue != null) 'liveSojaEsValue': liveSojaEsValue,
        if (liveSojaEsDate != null) 'liveSojaEsDate': liveSojaEsDate,
        if (cepeaArabica != null) 'cepeaArabica': cepeaArabica!.toJson(),
        if (cepeaRobusta != null) 'cepeaRobusta': cepeaRobusta!.toJson(),
        if (cepeaSojaParanagua != null)
          'cepeaSojaParanagua': cepeaSojaParanagua!.toJson(),
        if (cepeaMilhoCampinas != null)
          'cepeaMilhoCampinas': cepeaMilhoCampinas!.toJson(),
        if (cepeaTrigoParana != null)
          'cepeaTrigoParana': cepeaTrigoParana!.toJson(),
        if (cepeaBoiSpot != null) 'cepeaBoiSpot': cepeaBoiSpot!.toJson(),
        if (ceasaSnapshot != null) 'ceasaSnapshot': ceasaSnapshot!.toJson(),
        'syncedAtIso': syncedAtUtc.toIso8601String(),
      };
}

@immutable
class MarketQuoteModel {
  const MarketQuoteModel({
    required this.id,
    required this.group,
    required this.name,
    required this.badge,
    required this.region,
    required this.unit,
    required this.price,
    required this.rawValue,
    required this.variationLabel,
    required this.trend,
    required this.plainMeaning,
    required this.sourceLabel,
    required this.isLiveApi,
    required this.series,
    this.secondaryValueLabel,
    this.isUsdSeries = false,
    this.quoteDate,
    this.monthlyPctLabel,
    this.regionalRefLabel,
    this.regionalRefPrice,
    this.summaryDetail,
    this.footnote,
  });

  final String id;
  final MarketGroupKind group;
  final String name;
  final String badge;
  final String region;
  final String unit;
  final String price;
  final double rawValue;
  final String? secondaryValueLabel;
  final String variationLabel;
  final String trend; // 'up' | 'down' | 'flat'
  final String plainMeaning;
  final String sourceLabel;
  final bool isLiveApi;
  final List<MarketChartPoint> series;
  final bool isUsdSeries;
  final String? quoteDate;
  final String? monthlyPctLabel;
  final String? regionalRefLabel;
  final String? regionalRefPrice;
  final String? summaryDetail;
  final String? footnote;
}

@immutable
class MarketOverviewModel {
  const MarketOverviewModel({
    required this.currencies,
    required this.nationalQuotes,
    required this.exteriorQuotes,
    required this.liveFxSynced,
    required this.liveAgroSynced,
    required this.usdToBrlRate,
    required this.lastSyncedLabel,
    this.syncedAtUtc,
    this.ceasaSnapshot,
  });

  final List<MarketQuoteModel> currencies;
  final List<MarketQuoteModel> nationalQuotes;
  final List<MarketQuoteModel> exteriorQuotes;
  final CeasaEsSnapshot? ceasaSnapshot;
  final bool liveFxSynced;
  final bool liveAgroSynced;
  final double usdToBrlRate;
  final String lastSyncedLabel;
  final DateTime? syncedAtUtc;
}
