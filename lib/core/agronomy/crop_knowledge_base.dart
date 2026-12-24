import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'crop_models.dart';

/// Base oficial das 46 culturas carregada de `assets/data/culturas_parametros_climaticos.json`.
///
/// Espelha `ManejoCerto/src/core/agronomy/cropKnowledgeBase.ts`, mas com resolucao
/// explicita (`isMatched`) para evitar fallback silencioso para Cafe Conilon quando
/// uma cultura personalizada nao existir na base.
class CropKnowledgeBase {
  CropKnowledgeBase._(this.profiles)
      : _byId = {for (final p in profiles) p.id: p},
        _byNormName = {for (final p in profiles) _normalizeText(p.name): p};

  static const String assetPath =
      'assets/data/culturas_parametros_climaticos.json';

  final List<CropNormalizedProfile> profiles;
  final Map<String, CropNormalizedProfile> _byId;
  final Map<String, CropNormalizedProfile> _byNormName;

  static const Map<String, String> _aliases = {
    'cafe': 'cafe_conilon',
    'cafe robusta': 'cafe_conilon',
    'conilon': 'cafe_conilon',
    'arabica': 'cafe_arabica',
    'pimenta': 'pimenta_do_reino',
    'pimentao': 'pimentao_e_pimentas',
    'mamao': 'mamao',
    'mamao formosa': 'mamao',
    'mamao papaia': 'mamao',
    'banana': 'banana_prata',
    'banana nanica': 'banana_cavendish',
    'maracuja': 'maracuja_azedo_e_doce',
    'limao': 'limao_taiti_e_siciliano',
    'tangerina': 'tangerina_murcot',
    'ponkan': 'tangerina_murcot',
    'cana': 'cana_de_acucar',
    'milho': 'milho_em_grao',
    'coco': 'coco_da_baia',
    'azeitona': 'azeitona_olivicultura',
    'oliva': 'azeitona_olivicultura',
    'eucalipto': 'eucalipto',
    'seringueira': 'seringueira',
    'palmito': 'palmito_pupunha',
    'pupunha': 'palmito_pupunha',
  };

  /// Carrega diretamente do bundle de assets Flutter.
  static Future<CropKnowledgeBase> loadFromAssets() async {
    final rawJson = await rootBundle.loadString(assetPath);
    return CropKnowledgeBase.fromJsonString(rawJson);
  }

  /// Construtor sincrono util para testes unitarios sem AssetBundle.
  factory CropKnowledgeBase.fromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Base de culturas invalida.');
    }
    final rawList = decoded['culturas'];
    if (rawList is! List) {
      throw const FormatException('Campo "culturas" ausente na base.');
    }
    final parsed = <CropNormalizedProfile>[];
    for (final entry in rawList) {
      if (entry is Map<String, dynamic>) {
        parsed.add(_normalizeEntry(entry));
      }
    }
    if (parsed.isEmpty) {
      throw const FormatException('Nenhuma cultura encontrada na base JSON.');
    }
    return CropKnowledgeBase._(List.unmodifiable(parsed));
  }

  /// Perfil generico neutro usado quando o usuario informa cultura fora da base.
  static CropNormalizedProfile get genericFallback =>
      const CropNormalizedProfile(
        id: 'generico',
        name: 'Cultura geral',
        scientificName: '',
        category: 'Referência geral',
        idealTempMinC: 18,
        idealTempMaxC: 28,
        criticalTempMinC: 8,
        criticalTempMaxC: 36,
        idealHumidityMinPct: 55,
        idealHumidityMaxPct: 80,
        kcInitial: 0.6,
        kcPeak: 1.0,
        waterNeedsDailyNote: 'Ajuste conforme estádio da cultura',
        bestIrrigationWindowText: '05h às 09h ou após 17h',
        irrigationReasonSimple:
            'Horários mais frescos reduzem perdas por evaporação e deriva.',
        irrigationPreferMorningOnly: false,
        irrigationMorningStart: 5,
        irrigationMorningEnd: 9,
        irrigationEveningStart: 17,
        irrigationEveningEnd: 20,
        irrigationMethods: ['Gotejamento', 'Microaspersão'],
        droughtSensitivity: CropSensitivityLevel.moderate,
        droughtSensitivityNote: 'Moderada',
        waterloggingSensitivity: CropSensitivityLevel.moderate,
        waterloggingSensitivityNote: 'Moderada',
        criticalWaterPhases: ['Floração e enchimento de frutos'],
        bestSprayWindowText: '06h às 09h30 ou 16h30 às 19h',
        sprayReasonSimple:
            'Evita deriva, inversão térmica e evaporação excessiva das gotas.',
        sprayMorningStart: 6,
        sprayMorningEnd: 9.5,
        sprayEveningStart: 16.5,
        sprayEveningEnd: 19,
        sprayTempMinC: 18,
        sprayTempMaxC: 28,
        sprayHumidityMinPct: 55,
        sprayHumidityMaxPct: 85,
        sprayWindMinKmh: 3,
        sprayWindMaxKmh: 10,
        deltaTMinC: 2,
        deltaTMaxC: 8,
        rainFreeHoursMin: 4,
        rainFreeHoursMax: 6,
        criticalWindKmh: 35,
        frostNote: 'Acompanhe previsões abaixo de 8 °C.',
        heatStressNote: 'Evite aplicações acima de 30 °C.',
        heavyRainNote: 'Verifique drenagem após chuvas intensas.',
        cycleSummary: 'Parâmetros gerais de manejo (cultura não catalogada).',
        diseases: [],
        sources: [],
      );

  static bool isLivestockActivity(String? cropInput) {
    if (cropInput == null || cropInput.trim().isEmpty) return false;
    final norm = _normalizeText(cropInput);
    return norm == 'pecuaria' ||
        norm.contains('pecuaria') ||
        norm.contains('gado') ||
        norm.contains('bovin');
  }

  /// Resolve uma cultura retornando se houve correspondencia real no catalogo.
  CropResolutionResult resolve(String? cropInput) {
    final requested = (cropInput ?? '').trim();
    if (requested.isEmpty) {
      return CropResolutionResult(
        requestedName: '',
        profile: genericFallback,
        isMatched: false,
        isLivestock: false,
      );
    }

    if (isLivestockActivity(requested)) {
      final livestock = _byId['pecuaria'] ?? genericFallback;
      return CropResolutionResult(
        requestedName: requested,
        profile: livestock,
        isMatched: true,
        isLivestock: true,
      );
    }

    if (_byId.containsKey(requested)) {
      final profile = _byId[requested]!;
      return CropResolutionResult(
        requestedName: requested,
        profile: profile,
        isMatched: true,
        isLivestock: profile.id == 'pecuaria',
      );
    }

    final norm = _normalizeText(requested);
    if (_byNormName.containsKey(norm)) {
      return CropResolutionResult(
        requestedName: requested,
        profile: _byNormName[norm]!,
        isMatched: true,
        isLivestock: false,
      );
    }

    final aliasId = _aliases[norm];
    if (aliasId != null && _byId.containsKey(aliasId)) {
      return CropResolutionResult(
        requestedName: requested,
        profile: _byId[aliasId]!,
        isMatched: true,
        isLivestock: false,
      );
    }

    if (norm.contains('catuai') ||
        norm.contains('mundo novo') ||
        norm.contains('bourbon')) {
      final arabica = _byId['cafe_arabica'];
      if (arabica != null) {
        return CropResolutionResult(
          requestedName: requested,
          profile: arabica,
          isMatched: true,
          isLivestock: false,
        );
      }
    }

    for (final crop in profiles) {
      if (crop.id == 'pecuaria') continue;
      final cropNorm = _normalizeText(crop.name);
      if (cropNorm.isNotEmpty &&
          (cropNorm.contains(norm) || norm.contains(cropNorm))) {
        return CropResolutionResult(
          requestedName: requested,
          profile: crop,
          isMatched: true,
          isLivestock: false,
        );
      }
    }

    for (final entry in _aliases.entries) {
      if (norm.contains(entry.key) && _byId.containsKey(entry.value)) {
        return CropResolutionResult(
          requestedName: requested,
          profile: _byId[entry.value]!,
          isMatched: true,
          isLivestock: false,
        );
      }
    }

    // Sem fallback silencioso para Cafe Conilon!
    return CropResolutionResult(
      requestedName: requested,
      profile: genericFallback,
      isMatched: false,
      isLivestock: false,
    );
  }

  /// Lista de sugestoes ordenadas para busca textual em telas de cadastro.
  List<CropNormalizedProfile> search(String query, {int limit = 12}) {
    final norm = _normalizeText(query);
    if (norm.isEmpty) {
      return profiles.take(limit).toList(growable: false);
    }
    final matches = profiles.where((c) {
      final nameNorm = _normalizeText(c.name);
      final sciNorm = _normalizeText(c.scientificName);
      final catNorm = _normalizeText(c.category);
      return nameNorm.contains(norm) ||
          sciNorm.contains(norm) ||
          catNorm.contains(norm);
    });
    return matches.take(limit).toList(growable: false);
  }

  /// Nomes de exibicao das culturas cadastradas.
  List<String> get displayNames =>
      profiles.map((p) => p.name).toList(growable: false);

  static String _normalizeText(String value) {
    const accents = 'ÀÁÂÃÄÅàáâãäåÒÓÔÕÖØòóôõöøÈÉÊËèéêëÇçÌÍÎÏìíîïÙÚÛÜùúûüÿÑñ';
    const plain = 'AAAAAAaaaaaaOOOOOOooooooEEEEeeeeCcIIIIiiiiUUUUuuuuyNn';
    final buf = StringBuffer();
    for (var i = 0; i < value.length; i++) {
      final ch = value[i];
      final idx = accents.indexOf(ch);
      buf.write(idx >= 0 ? plain[idx] : ch);
    }
    return buf
        .toString()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
  }

  static String _stripParenthetical(String raw) =>
      raw.replaceAll(RegExp(r'\([^)]*\)'), ' ').trim();

  static List<double> _extractNumbers(Object? raw) {
    if (raw is num) {
      return raw.isFinite ? [raw.toDouble()] : const [];
    }
    final text = (raw ?? '').toString();
    final matches = RegExp(r'\d+(?:[.,]\d+)?').allMatches(text);
    final result = <double>[];
    for (final m in matches) {
      final parsed = double.tryParse(m.group(0)!.replaceAll(',', '.'));
      if (parsed != null && parsed.isFinite) result.add(parsed);
    }
    return result;
  }

  static (double, double) _parseBounds(
    Object? raw,
    double defaultMin,
    double defaultMax,
  ) {
    final cleaned = raw is String ? _stripParenthetical(raw) : raw;
    final nums = _extractNumbers(cleaned);
    if (nums.length >= 2) {
      final low = nums[0] < nums[1] ? nums[0] : nums[1];
      final high = nums[0] > nums[1] ? nums[0] : nums[1];
      return (low, high);
    }
    if (nums.length == 1) {
      return (nums[0] < defaultMin ? nums[0] : defaultMin, nums[0]);
    }
    return (defaultMin, defaultMax);
  }

  static double _parseSingleMin(Object? raw, double fallback) {
    final cleaned = raw is String ? _stripParenthetical(raw) : raw;
    final nums = _extractNumbers(cleaned);
    return nums.isNotEmpty ? nums.first : fallback;
  }

  static CropSensitivityLevel _parseSensitivity(String text) {
    final norm = _normalizeText(text);
    if (norm.startsWith('extrema') || norm.contains('extremamente')) {
      return CropSensitivityLevel.extreme;
    }
    if (norm.startsWith('muito alta') || norm.startsWith('alta')) {
      return CropSensitivityLevel.high;
    }
    if (norm.startsWith('baixa')) {
      return CropSensitivityLevel.low;
    }
    return CropSensitivityLevel.moderate;
  }

  static CropDiseaseGuideItem _parseDisease(String raw) {
    final norm = _normalizeText(raw);
    final splitIdx = raw.indexOf(' - ');
    final titlePart = splitIdx > 0 ? raw.substring(0, splitIdx).trim() : raw.trim();
    final cleanName = titlePart.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
    final summaryPart =
        splitIdx > 0 ? raw.substring(splitIdx + 3).trim() : raw.trim();
    return CropDiseaseGuideItem(
      name: cleanName.isNotEmpty ? cleanName : raw,
      summary: summaryPart,
      favoredByHumid: norm.contains('umidade') ||
          norm.contains('chuva') ||
          norm.contains('molhamento') ||
          norm.contains('encharc'),
      favoredByDry: norm.contains('seco') ||
          norm.contains('estresse hidrico') ||
          norm.contains('seca'),
      favoredByHeat: norm.contains('quente') ||
          norm.contains('calor') ||
          norm.contains('alta temperatura'),
      favoredByCold: norm.contains('frio') ||
          norm.contains('amena') ||
          norm.contains('altitude'),
    );
  }

  static List<(double, double)> _parseHourRanges(String text) {
    final matches = RegExp(
      r'(\d{1,2})h(?:(\d{2}))?\s*(?:as|às|a|-|–)\s*(\d{1,2})h(?:(\d{2}))?',
      caseSensitive: false,
    ).allMatches(text);
    final results = <(double, double)>[];
    for (final m in matches) {
      final startH =
          (double.tryParse(m.group(1)!) ?? 0) + (double.tryParse(m.group(2) ?? '0') ?? 0) / 60;
      final endH =
          (double.tryParse(m.group(3)!) ?? 0) + (double.tryParse(m.group(4) ?? '0') ?? 0) / 60;
      if (endH > startH) results.add((startH, endH));
    }
    return results;
  }

  static CropNormalizedProfile _normalizeEntry(Map<String, dynamic> raw) {
    final clima = (raw['clima_e_temperatura'] as Map<String, dynamic>?) ?? const {};
    final irrig =
        (raw['precipitacao_e_irrigacao'] as Map<String, dynamic>?) ?? const {};
    final pulv =
        (raw['pulverizacao_e_manejo'] as Map<String, dynamic>?) ?? const {};
    final alert = (raw['alertas_e_extremos'] as Map<String, dynamic>?) ?? const {};

    final (idealHumMin, idealHumMax) = _parseBounds(
      clima['umidade_relativa_ideal_pct'],
      60,
      80,
    );
    final (windMin, windMax) = _parseBounds(pulv['vento_ideal_kmh'], 3, 10);
    final (deltaMin, deltaMax) = _parseBounds(pulv['delta_t_ideal_c'], 2, 8);
    final (rainWinMin, rainWinMax) =
        _parseBounds(pulv['janela_sem_chuva_horas'], 4, 6);
    final critWind = _parseSingleMin(alert['vento_critico_kmh'], 35);

    final kcMap = (irrig['kc_fases'] as Map<String, dynamic>?) ?? const {};
    final kcValues = kcMap.values
        .expand(_extractNumbers)
        .where((v) => v > 0 && v < 2.5)
        .toList(growable: false);
    final kcInitial = kcValues.isNotEmpty ? kcValues.first : 0.6;
    final kcPeak = kcValues.isNotEmpty
        ? kcValues.reduce((a, b) => a > b ? a : b)
        : 1.0;

    final bestIrrText = (irrig['melhor_horario_irrigacao'] ?? '').toString();
    final irrNorm = _normalizeText(bestIrrText);
    final irrMorningOnly =
        !irrNorm.contains('tarde') && !irrNorm.contains('noite');
    final irrRanges = _parseHourRanges(bestIrrText);
    final (irrMornStart, irrMornEnd) =
        irrRanges.isNotEmpty ? irrRanges.first : (5.0, 9.0);
    final double? irrEveStart = irrMorningOnly
        ? null
        : (irrRanges.length >= 2 ? irrRanges[1].$1 : 17.0);
    final double? irrEveEnd = irrMorningOnly
        ? null
        : (irrRanges.length >= 2 ? irrRanges[1].$2 : 20.0);

    final bestSprayText = (pulv['melhor_horario_pulverizacao'] ?? '').toString();
    final sprayRanges = _parseHourRanges(bestSprayText);
    final (sprayMornStart, sprayMornEnd) =
        sprayRanges.isNotEmpty ? sprayRanges.first : (6.0, 9.5);
    final (sprayEveStart, sprayEveEnd) =
        sprayRanges.length >= 2 ? sprayRanges[1] : (16.5, 19.0);

    List<String> strList(Object? val) {
      if (val is! List) return const [];
      return val.map((e) => e.toString()).toList(growable: false);
    }

    final rawSources = raw['fontes'];
    final sources = rawSources is List
        ? rawSources.whereType<Map<String, dynamic>>().map((s) {
            return CropSourceCitation(
              title: (s['titulo'] ?? '').toString(),
              url: (s['url'] ?? '').toString(),
            );
          }).toList(growable: false)
        : const <CropSourceCitation>[];

    double numOr(Object? val, double fallback) =>
        val is num && val.isFinite ? val.toDouble() : fallback;

    return CropNormalizedProfile(
      id: (raw['id'] ?? '').toString(),
      name: (raw['nome'] ?? '').toString(),
      scientificName: (raw['nome_cientifico'] ?? '').toString(),
      category: (raw['categoria'] ?? '').toString(),
      idealTempMinC: numOr(clima['temp_ideal_min_c'], 18),
      idealTempMaxC: numOr(clima['temp_ideal_max_c'], 28),
      criticalTempMinC: numOr(clima['temp_critica_min_c'], 8),
      criticalTempMaxC: numOr(clima['temp_critica_max_c'], 36),
      idealHumidityMinPct: idealHumMin,
      idealHumidityMaxPct: idealHumMax,
      kcInitial: kcInitial,
      kcPeak: kcPeak,
      waterNeedsDailyNote:
          (irrig['precipitacao_anual_ideal_mm'] ?? '').toString(),
      bestIrrigationWindowText: bestIrrText,
      irrigationReasonSimple: (irrig['justificativa_irrigacao'] ?? '').toString(),
      irrigationPreferMorningOnly: irrMorningOnly,
      irrigationMorningStart: irrMornStart,
      irrigationMorningEnd: irrMornEnd,
      irrigationEveningStart: irrEveStart,
      irrigationEveningEnd: irrEveEnd,
      irrigationMethods: strList(irrig['metodos_recomendados']),
      droughtSensitivity: _parseSensitivity(
        (irrig['sensibilidade_deficit_hidrico'] ?? '').toString(),
      ),
      droughtSensitivityNote:
          (irrig['sensibilidade_deficit_hidrico'] ?? '').toString(),
      waterloggingSensitivity: _parseSensitivity(
        (irrig['sensibilidade_encharcamento'] ?? '').toString(),
      ),
      waterloggingSensitivityNote:
          (irrig['sensibilidade_encharcamento'] ?? '').toString(),
      criticalWaterPhases: strList(irrig['fases_criticas_agua']),
      bestSprayWindowText: bestSprayText,
      sprayReasonSimple: (pulv['justificativa_pulverizacao'] ?? '').toString(),
      sprayMorningStart: sprayMornStart,
      sprayMorningEnd: sprayMornEnd,
      sprayEveningStart: sprayEveStart,
      sprayEveningEnd: sprayEveEnd,
      sprayTempMinC: numOr(pulv['temp_ideal_pulv_min_c'], 18),
      sprayTempMaxC: numOr(pulv['temp_ideal_pulv_max_c'], 28),
      sprayHumidityMinPct: numOr(pulv['ur_ideal_pulv_min_pct'], 55),
      sprayHumidityMaxPct: numOr(pulv['ur_ideal_pulv_max_pct'], 85),
      sprayWindMinKmh: windMin,
      sprayWindMaxKmh: windMax,
      deltaTMinC: deltaMin,
      deltaTMaxC: deltaMax,
      rainFreeHoursMin: rainWinMin,
      rainFreeHoursMax: rainWinMax > rainWinMin ? rainWinMax : rainWinMin,
      criticalWindKmh: critWind,
      frostNote: (alert['risco_geada'] ?? '').toString(),
      heatStressNote: (alert['estresse_calor'] ?? '').toString(),
      heavyRainNote: (alert['risco_granizo_chuva_intensa'] ?? '').toString(),
      cycleSummary: (raw['ciclo_e_observacoes_es'] ?? '').toString(),
      diseases: strList(pulv['principais_doencas_climaticas'])
          .map(_parseDisease)
          .toList(growable: false),
      sources: sources,
    );
  }
}

final cropKnowledgeBaseProvider = FutureProvider<CropKnowledgeBase>((ref) {
  return CropKnowledgeBase.loadFromAssets();
});
