import 'package:flutter/foundation.dart';

import '../../core/utils/input_sanitizer.dart';

/// Situacao de mercado oficial do boletim CEASA-ES (`MFI`, `MFR`, `ME`).
enum CeasaSituation {
  mfi('MFI', 'Mercado Firme'),
  mfr('MFR', 'Mercado Fraco'),
  me('ME', 'Mercado Estável'),
  unknown('', 'Sem classificação');

  const CeasaSituation(this.code, this.label);
  final String code;
  final String label;

  static CeasaSituation fromWire(Object? raw) {
    final code = raw?.toString().trim().toUpperCase() ?? '';
    return switch (code) {
      'MFI' => CeasaSituation.mfi,
      'MFR' => CeasaSituation.mfr,
      'ME' => CeasaSituation.me,
      _ => CeasaSituation.unknown,
    };
  }
}

/// Fatores de conversao oficiais para itens vendidos por KG (`unit == 'KG'`).
enum CeasaUnitFactor {
  kg1(1, '1 kg'),
  cx10(10, 'cx 10 kg'),
  cx15(15, 'cx 15 kg'),
  cx20(20, 'cx 20 kg'),
  cx25(25, 'cx 25 kg'),
  sc60(60, 'sc 60 kg'),
  ton1000(1000, '1 t');

  const CeasaUnitFactor(this.multiplier, this.label);
  final int multiplier;
  final String label;
}

@immutable
class CeasaLiveItem {
  const CeasaLiveItem({
    required this.key,
    required this.name,
    required this.unit,
    required this.min,
    required this.mc,
    required this.max,
    required this.situation,
  });

  static CeasaLiveItem? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final mc = InputSanitizer.parseDouble(raw['mc']);
    if (mc == null || mc <= 0) return null;
    final name = InputSanitizer.sanitizePlainText(raw['name'], maxLength: 90);
    if (name.isEmpty) return null;
    final minVal = InputSanitizer.parseDouble(raw['min']) ?? mc;
    final maxVal = InputSanitizer.parseDouble(raw['max']) ?? mc;
    return CeasaLiveItem(
      key: InputSanitizer.sanitizeSafeId(
        (raw['key'] ?? name.toLowerCase()).toString(),
        maxLength: 80,
      ),
      name: name,
      unit: InputSanitizer.sanitizePlainText(raw['unit'] ?? 'KG', maxLength: 20)
          .toUpperCase(),
      min: minVal > 0 ? minVal : mc,
      mc: mc,
      max: maxVal > 0 ? maxVal : mc,
      situation: CeasaSituation.fromWire(raw['situation']),
    );
  }

  final String key;
  final String name;
  final String unit;
  final double min;
  final double mc;
  final double max;
  final CeasaSituation situation;

  bool get isPerKg => unit.trim().toUpperCase() == 'KG';

  double convertedMin(CeasaUnitFactor factor) =>
      isPerKg ? min * factor.multiplier : min;
  double convertedMc(CeasaUnitFactor factor) =>
      isPerKg ? mc * factor.multiplier : mc;
  double convertedMax(CeasaUnitFactor factor) =>
      isPerKg ? max * factor.multiplier : max;

  String displayUnit(CeasaUnitFactor factor) =>
      isPerKg ? factor.label : unit.toLowerCase();

  Map<String, dynamic> toJson() => {
        'key': key,
        'name': name,
        'unit': unit,
        'min': min,
        'mc': mc,
        'max': max,
        if (situation.code.isNotEmpty) 'situation': situation.code,
      };
}

@immutable
class CeasaEsSnapshot {
  const CeasaEsSnapshot({
    required this.source,
    required this.sourceUrl,
    required this.marketCode,
    required this.marketName,
    required this.quoteDate,
    required this.collectedAtIso,
    required this.items,
  });

  static CeasaEsSnapshot? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final itemsRaw = raw['items'];
    if (itemsRaw is! List || itemsRaw.isEmpty) return null;
    final parsed = <CeasaLiveItem>[];
    for (final entry in itemsRaw) {
      final item = CeasaLiveItem.tryFromJson(entry);
      if (item != null) parsed.add(item);
    }
    if (parsed.isEmpty) return null;
    return CeasaEsSnapshot(
      source: (raw['source'] ?? 'CEASA-ES (Boletim Diário de Preços)').toString(),
      sourceUrl: (raw['sourceUrl'] ?? '').toString(),
      marketCode: (raw['marketCode'] ?? '211').toString(),
      marketName:
          (raw['marketName'] ?? 'CEASA-ES UNID GRANDE VITORIA').toString(),
      quoteDate: (raw['quoteDate'] ?? '').toString(),
      collectedAtIso: (raw['collectedAtIso'] ?? '').toString(),
      items: parsed,
    );
  }

  final String source;
  final String sourceUrl;
  final String marketCode;
  final String marketName;
  final String quoteDate;
  final String collectedAtIso;
  final List<CeasaLiveItem> items;

  int get itemCount => items.length;

  Map<String, dynamic> toJson() => {
        'source': source,
        'sourceUrl': sourceUrl,
        'marketCode': marketCode,
        'marketName': marketName,
        'quoteDate': quoteDate,
        'collectedAtIso': collectedAtIso,
        'itemCount': items.length,
        'items': items.map((e) => e.toJson()).toList(growable: false),
      };
}
