import 'dart:math' as math;

import '../../core/agronomy/psychrometrics.dart';
import '../../core/config/cache_policies.dart';
import '../../core/utils/alert_time_parser.dart';
import '../../core/utils/input_sanitizer.dart';
import '../models/weather_models.dart';

/// Identificadores oficiais dos 3 modelos NWP distintos consultados via Open-Meteo.
/// Pesos iguais (`1/3`, `1/3`, `1/3`) como baseline honesto ate calibracao observacional
/// contra estacoes reais (INMET/Incaper — `EC-2026-01` §5.3).
class TriangulationModelSpec {
  const TriangulationModelSpec({
    required this.id,
    required this.displayName,
    required this.baselineWeight,
  });

  final String id;
  final String displayName;
  final double baselineWeight;
}

class TriangulatedHourlyResult {
  const TriangulatedHourlyResult({
    required this.slots,
    required this.activeModelsCount,
    required this.consensusLevel,
    required this.dataQuality,
    required this.report,
    required this.todayRainMm,
    required this.tomorrowRainMm,
    required this.todayEt0Mm,
    required this.hasAnyHighDivergence,
  });

  final List<HourlyWeatherSlot> slots;
  final int activeModelsCount;
  final TriangulationConsensusLevel consensusLevel;
  final WeatherDataQualityState dataQuality;
  final TriangulationReport report;
  final double todayRainMm;
  final double tomorrowRainMm;
  final double todayEt0Mm;
  final bool hasAnyHighDivergence;
}

/// Servico puro de normalizacao, alinhamento e triangulacao multi-modelo (`EC-2026-01`).
///
/// Regras matematicas auditadas:
/// - **Baseline sem vies:** pesos iguais (`1/3`) entre `ecmwf_ifs025`, `gfs_seamless`
///   e `icon_seamless` (sem MET Norway na soma principal para evitar dupla contagem ECMWF);
/// - **Mediana robusta:** usada para T, UR, Td, vento, rajadas, ET0, VPD e radiacao;
/// - **Precipitacao separada:** consenso de ocorrencia (`k/n` modelos umidos >= 0,3 mm/h)
///   separado da estimativa de volume (mediana + faixa `[min, max]`);
/// - **Divergencia explicita:** sinaliza quando `R_T > 4 °C`, `R_UR > 20 p.p.`,
///   `R_V > 10 km/h`, ou quando 1 de 3 modelos diverge em chuva (>= 1,0 mm/h) ou rajada;
/// - **Consenso != probabilidade de acerto:** classificado categoricamente em
///   `Alto / Moderado / Baixo / Fonte unica`.
class WeatherTriangulationService {
  const WeatherTriangulationService._();

  static const List<TriangulationModelSpec> defaultModels = [
    TriangulationModelSpec(
      id: 'ecmwf_ifs025',
      displayName: 'ECMWF IFS 0.25°',
      baselineWeight: 1 / 3,
    ),
    TriangulationModelSpec(
      id: 'gfs_seamless',
      displayName: 'NOAA GFS',
      baselineWeight: 1 / 3,
    ),
    TriangulationModelSpec(
      id: 'icon_seamless',
      displayName: 'DWD ICON',
      baselineWeight: 1 / 3,
    ),
  ];

  /// Agrega o bloco `hourly` da Open-Meteo (suporta tanto chaves multi-modelo
  /// sufixadas `var_ecmwf_ifs025` quanto chaves simples `var` de modo Eco/legado).
  /// Preserva **todas as 24h de Hoje (`00h–23h`)** para que os motores saibam
  /// exatamente qual era a melhor janela quando o horario ja passou.
  static TriangulatedHourlyResult aggregateOpenMeteoHourly({
    required Map<String, dynamic> hourly,
    required double fallbackTempC,
    required int fallbackHumidityPct,
    required double fallbackWindKmh,
    required double fallbackRainTodayMm,
    required double fallbackRainTomorrowMm,
    required double fallbackEt0Mm,
    required int? fallbackPressureHpa,
    required String sunriseTime,
    required String sunsetTime,
    required DateTime nowUtc,
  }) {
    final times = hourly['time'] is List
        ? (hourly['time'] as List).map((e) => e.toString()).toList(growable: false)
        : const <String>[];
    if (times.isEmpty) {
      return TriangulatedHourlyResult(
        slots: const [],
        activeModelsCount: 0,
        consensusLevel: TriangulationConsensusLevel.singleSource,
        dataQuality: WeatherDataQualityState.insufficientData,
        report: TriangulationReport(
          confidencePct: 0,
          tempSpreadC: 0,
          triangulatedTempC: fallbackTempC,
          triangulatedHumidityPct: fallbackHumidityPct,
          triangulatedWindKmh: fallbackWindKmh,
          triangulatedRainMm: fallbackRainTodayMm,
          triangulatedPressureHpa: fallbackPressureHpa,
          methodLabel: 'Sem série horária disponível',
          sources: const [],
        ),
        todayRainMm: fallbackRainTodayMm,
        tomorrowRainMm: fallbackRainTomorrowMm,
        todayEt0Mm: fallbackEt0Mm,
        hasAnyHighDivergence: false,
      );
    }

    // Detecta quais modelos estao presentes no payload
    final activeSpecs = <TriangulationModelSpec>[];
    for (final spec in defaultModels) {
      if (hourly['temperature_2m_${spec.id}'] is List) {
        activeSpecs.add(spec);
      }
    }
    final isMultiModel = activeSpecs.length >= 2;
    final modelKeys = isMultiModel
        ? activeSpecs.map((s) => s.id).toList(growable: false)
        : const <String>['']; // sufixo vazio -> modo single-model (`best_match`)

    final nowBrt = nowUtc.subtract(const Duration(hours: 3));
    final localDatePrefix =
        '${nowBrt.year}-${nowBrt.month.toString().padLeft(2, '0')}-${nowBrt.day.toString().padLeft(2, '0')}';
    final todayDateUtc = DateTime.utc(nowBrt.year, nowBrt.month, nowBrt.day);

    // Preserva a partir de 00:00 de Hoje (nao corta horas passadas do dia atual!)
    var startIdx = times.indexWhere((t) => t.startsWith('${localDatePrefix}T00'));
    if (startIdx < 0) {
      startIdx = times.indexWhere((t) => t.startsWith(localDatePrefix));
    }
    if (startIdx < 0) startIdx = 0;

    final currentHourIdx = times.indexWhere(
      (t) => t.startsWith(
        '${localDatePrefix}T${nowBrt.hour.toString().padLeft(2, '0')}',
      ),
    );
    final refNowIdx = currentHourIdx >= 0 ? currentHourIdx : startIdx;

    double? readModelNum(String varName, String suffix, int idx) {
      final key = suffix.isEmpty ? varName : '${varName}_$suffix';
      final list = hourly[key];
      if (list is! List || idx < 0 || idx >= list.length) return null;
      final v = InputSanitizer.parseDouble(list[idx]);
      return (v != null && v.isFinite) ? v : null;
    }

    List<double> collectNums(String varName, int idx) {
      final out = <double>[];
      for (final suffix in modelKeys) {
        final v = readModelNum(varName, suffix, idx);
        if (v != null) out.add(v);
      }
      return out;
    }

    final slots = <HourlyWeatherSlot>[];
    var todayRainAcc = 0.0;
    var tomorrowRainAcc = 0.0;
    var todayEt0Acc = 0.0;
    var hasEt0Hourly = false;
    var divergentHoursCount = 0;
    var maxTempSpreadNext48 = 0.0;
    var maxWindSpreadNext48 = 0.0;
    var maxHumiditySpreadNext48 = 0.0;

    for (var i = startIdx; i < times.length; i++) {
      final iso = times[i];
      final datePart = iso.length >= 10 ? iso.substring(0, 10) : localDatePrefix;
      final hourPart =
          iso.length >= 13 ? InputSanitizer.parseInt(iso.substring(11, 13)) : null;
      final slotDate = DateTime.tryParse('${datePart}T00:00:00Z');
      final dayOffset = (slotDate != null)
          ? slotDate.difference(todayDateUtc).inDays
          : (i - startIdx) ~/ 24;
      if (dayOffset < 0 || dayOffset > 6) continue;

      final h24 = hourPart ?? (i - startIdx) % 24;

      final temps = collectNums('temperature_2m', i);
      final rhs = collectNums('relative_humidity_2m', i);
      final dews = collectNums('dew_point_2m', i);
      final winds = collectNums('wind_speed_10m', i);
      final gusts = collectNums('wind_gusts_10m', i);
      final dirs = collectNums('wind_direction_10m', i);
      final rains = collectNums('precipitation', i);
      final rainProbs = collectNums('precipitation_probability', i);
      final clouds = collectNums('cloud_cover', i);
      final radiations = collectNums('shortwave_radiation', i);
      final vpds = collectNums('vapour_pressure_deficit', i);
      final et0s = collectNums('et0_fao_evapotranspiration', i);
      final temp80s = collectNums('temperature_80m', i);
      final codes = collectNums('weather_code', i);
      final isDays = collectNums('is_day', i);

      final validModelsHere = math.max(temps.length, winds.length);
      if (validModelsHere == 0) continue;

      final tempMed = _round1(_median(temps) ?? fallbackTempC);
      final rhMed = (_median(rhs) ?? fallbackHumidityPct.toDouble()).round().clamp(0, 100);
      final windMed = _round1(_median(winds) ?? fallbackWindKmh);
      final gustMed = gusts.isNotEmpty ? _round1(_median(gusts)!) : null;
      final dirAgg = dirs.isNotEmpty ? _circularMeanDeg(dirs).round() : null;
      final dewMed = dews.isNotEmpty
          ? _round1(_median(dews)!)
          : Psychrometrics.calculateDewPointC(tempMed, rhMed.toDouble());
      final vpdMed = vpds.isNotEmpty
          ? _round2(_median(vpds)!)
          : _round2(Psychrometrics.calculateVpdKpa(tempMed, rhMed.toDouble()));
      final et0Med = et0s.isNotEmpty ? _round2(math.max(0.0, _median(et0s)!)) : null;
      final radMed = radiations.isNotEmpty
          ? _round1(math.max(0.0, _median(radiations)!))
          : null;
      // temperature_80m existe apenas em GFS e ICON (ECMWF retorna null)
      final t80Agg = temp80s.isNotEmpty ? _round1(_mean(temp80s)!) : null;

      // Precipitacao separada: ocorrencia (k/n) vs volume (mediana + faixa)
      final rainMed = rains.isNotEmpty ? _round1(math.max(0.0, _median(rains)!)) : 0.0;
      final rainMin = rains.isNotEmpty ? _round1(rains.reduce(math.min)) : null;
      final rainMax = rains.isNotEmpty ? _round1(rains.reduce(math.max)) : null;
      final rainWetCount = rains.where((r) => r >= 0.3).length;
      final rainProbMed =
          rainProbs.isNotEmpty ? _median(rainProbs)!.round().clamp(0, 100) : null;

      final cloudMed =
          clouds.isNotEmpty ? _median(clouds)!.round().clamp(0, 100) : 0;
      // Para weatherCode, prioriza severidade mediana/pior se consenso >= 2
      final codeAgg = resolveConsistentWmoCode(
        code: codes.isNotEmpty ? _aggregateWmoCode(codes) : 2,
        rainMm: rains.isNotEmpty ? rainMed : null,
        cloudCoverPct: clouds.isNotEmpty ? cloudMed : null,
      );
      final slotIsNight = isDays.isNotEmpty
          ? (_median(isDays)! < 0.5)
          : AlertTimeParser.isHourNightTime(
              h24,
              sunriseTime: sunriseTime,
              sunsetTime: sunsetTime,
            );

      final tempSpread = temps.length >= 2
          ? _round1(temps.reduce(math.max) - temps.reduce(math.min))
          : 0.0;
      final windSpread = winds.length >= 2
          ? _round1(winds.reduce(math.max) - winds.reduce(math.min))
          : 0.0;
      final rhSpread = rhs.length >= 2
          ? (rhs.reduce(math.max) - rhs.reduce(math.min))
          : 0.0;
      final gustMax = gusts.length >= 2 ? gusts.reduce(math.max) : (gustMed ?? 0.0);

      final rainSplitDivergence =
          rains.length >= 2 && rainWetCount == 1 && (rainMax ?? 0) >= 1.0;
      final gustSplitDivergence =
          gusts.length >= 2 && gustMed != null && gustMed <= 15.0 && gustMax > 18.0;
      final hasDivergence = isMultiModel &&
          (tempSpread > 4.0 ||
              rhSpread > 20.0 ||
              windSpread > 10.0 ||
              rainSplitDivergence ||
              gustSplitDivergence);

      if (dayOffset <= 1) {
        if (tempSpread > maxTempSpreadNext48) maxTempSpreadNext48 = tempSpread;
        if (windSpread > maxWindSpreadNext48) maxWindSpreadNext48 = windSpread;
        if (rhSpread > maxHumiditySpreadNext48) maxHumiditySpreadNext48 = rhSpread;
        if (hasDivergence) divergentHoursCount++;
      }

      if (dayOffset == 0) {
        todayRainAcc += rainMed;
        if (et0Med != null) {
          todayEt0Acc += et0Med;
          hasEt0Hourly = true;
        }
      } else if (dayOffset == 1) {
        tomorrowRainAcc += rainMed;
      }

      slots.add(
        HourlyWeatherSlot(
          isoTime: iso,
          hour24: h24,
          dayOffset: dayOffset,
          tempC: tempMed,
          humidityPct: rhMed,
          rainMm: rainMed,
          rainProbPct: rainProbMed,
          windKmh: windMed,
          weatherCode: codeAgg,
          isNight: slotIsNight,
          cloudCoverPct: cloudMed,
          windGustKmh: gustMed,
          windDirectionDeg: dirAgg,
          dewPointC: dewMed,
          vpdKpa: vpdMed,
          et0Mm: et0Med,
          shortwaveRadiationWm2: radMed,
          temp80mC: t80Agg,
          modelsCount: validModelsHere,
          rainModelsWetCount: rainWetCount,
          rainMinMm: rainMin,
          rainMaxMm: rainMax,
          windSpreadKmh: winds.length >= 2 ? windSpread : null,
          tempSpreadC: temps.length >= 2 ? tempSpread : null,
          hasModelDivergence: hasDivergence,
        ),
      );
    }

    final modelsCount = isMultiModel ? activeSpecs.length : 1;
    final consensus = _classifyConsensus(
      modelsCount: modelsCount,
      maxTempSpread: maxTempSpreadNext48,
      maxHumiditySpread: maxHumiditySpreadNext48,
      maxWindSpread: maxWindSpreadNext48,
      divergentHoursCount: divergentHoursCount,
    );
    final hasHighDiv = consensus == TriangulationConsensusLevel.low;

    final quality = evaluateDataQuality(
      syncedAtUtc: nowUtc,
      modelUpdatedAtUtc: null,
      nowUtc: nowUtc,
      activeModelsCount: modelsCount,
      isFallbackProvider: false,
      hasHighDivergence: hasHighDiv,
      hasHourlyData: slots.isNotEmpty,
    );

    // Constroi o relatorio honesto de fontes reais (sem clones INMET/ANA!)
    final sourceEntries = <TriangulationSourceWeight>[];
    if (isMultiModel) {
      final eqPct = (100 / activeSpecs.length).round();
      for (final spec in activeSpecs) {
        final tNow = readModelNum('temperature_2m', spec.id, refNowIdx) ?? fallbackTempC;
        final hNow = (readModelNum('relative_humidity_2m', spec.id, refNowIdx) ??
                fallbackHumidityPct.toDouble())
            .round();
        final wNow = readModelNum('wind_speed_10m', spec.id, refNowIdx) ?? fallbackWindKmh;
        var modelTodayRain = 0.0;
        for (var i = startIdx; i < math.min(startIdx + 24, times.length); i++) {
          modelTodayRain += readModelNum('precipitation', spec.id, i) ?? 0.0;
        }
        sourceEntries.add(
          TriangulationSourceWeight(
            id: spec.id,
            name: spec.displayName,
            weightPct: eqPct,
            tempC: _round1(tNow),
            humidityPct: hNow,
            windKmh: _round1(wNow),
            rainMm: _round1(modelTodayRain),
            status: 'live',
          ),
        );
      }
    } else {
      sourceEntries.add(
        TriangulationSourceWeight(
          id: 'open_meteo_single',
          name: 'Open-Meteo (best_match)',
          weightPct: 100,
          tempC: _round1(fallbackTempC),
          humidityPct: fallbackHumidityPct,
          windKmh: _round1(fallbackWindKmh),
          rainMm: _round1(fallbackRainTodayMm),
          status: 'live',
        ),
      );
    }

    final nowSlot = slots.where((s) => s.dayOffset == 0 && s.hour24 == nowBrt.hour).firstOrNull ??
        (slots.isNotEmpty ? slots.first : null);

    // Nota: `confidencePct` mantido apenas para retrocompatibilidade do campo JSON,
    // mas a UI exibe o nivel categorico de consenso (`consensusLevel.labelPt`)!
    final compatScore = switch (consensus) {
      TriangulationConsensusLevel.high => 90,
      TriangulationConsensusLevel.moderate => 75,
      TriangulationConsensusLevel.low => 55,
      TriangulationConsensusLevel.singleSource => 65,
    };

    final report = TriangulationReport(
      confidencePct: compatScore,
      tempSpreadC: maxTempSpreadNext48,
      triangulatedTempC: nowSlot?.tempC ?? fallbackTempC,
      triangulatedHumidityPct: nowSlot?.humidityPct ?? fallbackHumidityPct,
      triangulatedWindKmh: nowSlot?.windKmh ?? fallbackWindKmh,
      triangulatedRainMm: _round1(todayRainAcc),
      triangulatedPressureHpa: fallbackPressureHpa,
      methodLabel: isMultiModel
          ? 'Mediana de $modelsCount modelos (ECMWF · GFS · ICON, pesos iguais 1/3) · ${consensus.labelPt}'
          : 'Open-Meteo (modelo único · modo economia/legado)',
      sources: sourceEntries,
    );

    return TriangulatedHourlyResult(
      slots: slots,
      activeModelsCount: modelsCount,
      consensusLevel: consensus,
      dataQuality: quality,
      report: report,
      todayRainMm: _round1(todayRainAcc > 0 ? todayRainAcc : fallbackRainTodayMm),
      tomorrowRainMm:
          _round1(tomorrowRainAcc > 0 ? tomorrowRainAcc : fallbackRainTomorrowMm),
      todayEt0Mm: hasEt0Hourly ? _round1(todayEt0Acc) : fallbackEt0Mm,
      hasAnyHighDivergence: hasHighDiv,
    );
  }

  /// Classifica a qualidade e idade efetiva dos dados (`EC-2026-01` §5.5).
  static WeatherDataQualityState evaluateDataQuality({
    required DateTime syncedAtUtc,
    required DateTime? modelUpdatedAtUtc,
    required DateTime nowUtc,
    required int activeModelsCount,
    required bool isFallbackProvider,
    required bool hasHighDivergence,
    required bool hasHourlyData,
    Duration maxDecisionAge = CachePolicies.maxAgeForSprayDecision,
  }) {
    if (!hasHourlyData || activeModelsCount <= 0) {
      return WeatherDataQualityState.insufficientData;
    }
    final fetchAge = nowUtc.difference(syncedAtUtc);
    final effectiveAge = modelUpdatedAtUtc != null
        ? (nowUtc.difference(modelUpdatedAtUtc) > fetchAge
            ? nowUtc.difference(modelUpdatedAtUtc)
            : fetchAge)
        : fetchAge;

    if (fetchAge > maxDecisionAge ||
        (modelUpdatedAtUtc != null &&
            effectiveAge > maxDecisionAge + const Duration(hours: 6))) {
      return WeatherDataQualityState.insufficientData;
    }
    if (fetchAge > CachePolicies.staleWarningAge) {
      return WeatherDataQualityState.staleWarning;
    }
    if (isFallbackProvider) {
      return WeatherDataQualityState.fallbackActive;
    }
    if (activeModelsCount < 2) {
      return WeatherDataQualityState.partialSources;
    }
    if (hasHighDivergence) {
      return WeatherDataQualityState.freshHighDivergence;
    }
    return WeatherDataQualityState.freshHighConsensus;
  }

  static TriangulationConsensusLevel _classifyConsensus({
    required int modelsCount,
    required double maxTempSpread,
    required double maxHumiditySpread,
    required double maxWindSpread,
    required int divergentHoursCount,
  }) {
    if (modelsCount < 2) return TriangulationConsensusLevel.singleSource;
    if (divergentHoursCount >= 4 ||
        maxTempSpread > 4.0 ||
        maxHumiditySpread > 20.0 ||
        maxWindSpread > 10.0) {
      return TriangulationConsensusLevel.low;
    }
    if (divergentHoursCount >= 1 ||
        maxTempSpread > 2.0 ||
        maxHumiditySpread > 10.0 ||
        maxWindSpread > 5.0) {
      return TriangulationConsensusLevel.moderate;
    }
    return TriangulationConsensusLevel.high;
  }

  static double? _median(List<double> values) {
    if (values.isEmpty) return null;
    final sorted = List<double>.of(values)..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid];
    return (sorted[mid - 1] + sorted[mid]) / 2.0;
  }

  static double? _mean(List<double> values) {
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a + b) / values.length;
  }

  static double _circularMeanDeg(List<double> degrees) {
    var sinSum = 0.0;
    var cosSum = 0.0;
    for (final d in degrees) {
      final rad = d * math.pi / 180.0;
      sinSum += math.sin(rad);
      cosSum += math.cos(rad);
    }
    final avg = math.atan2(sinSum, cosSum) * 180.0 / math.pi;
    return (avg + 360.0) % 360.0;
  }

  /// Volume horario minimo (mm) para a condicao ser exibida como garoa/chuva.
  static const double measurableRainMm = 0.1;

  /// Alinha o codigo WMO ao volume de chuva e a nebulosidade do mesmo horario,
  /// para que topo, animacao, 24 horas e widgets mostrem a mesma condicao.
  ///
  /// - Trovoada e neblina sao preservadas;
  /// - Garoa/chuva exige volume mensuravel (>= 0,1 mm); sem ele, vale o ceu;
  /// - Volume relevante (>= 0,4 mm) e exibido como chuva mesmo com codigo seco.
  ///
  /// [rainMm] ou [cloudCoverPct] nulos indicam dado ausente (nao zero).
  static int resolveConsistentWmoCode({
    required int code,
    double? rainMm,
    int? cloudCoverPct,
  }) {
    if (code >= 95 && code <= 99) return code;

    final isWetCode = code >= 51 && code <= 86;
    if (isWetCode && (rainMm == null || rainMm >= measurableRainMm)) return code;
    if (!isWetCode && rainMm != null && rainMm >= 0.4) {
      return rainMm >= 1.0 ? 61 : 51;
    }
    if (code == 45 || code == 48) return code;

    if (cloudCoverPct == null) return isWetCode ? 2 : code;
    if (code == 3 || cloudCoverPct >= 75) return 3;
    if (code == 0) return 0;
    if (cloudCoverPct < 25 && (isWetCode || code == 1)) return 1;
    return 2;
  }

  static int _aggregateWmoCode(List<double> codes) {
    final ints = codes.map((e) => e.round()).toList(growable: false);
    // Se >= 2 modelos indicam trovoada, preserva trovoada
    final thunderCount = ints.where((c) => c >= 95 && c <= 99).length;
    if (thunderCount >= 2 || (ints.length == 1 && thunderCount == 1)) {
      return ints.where((c) => c >= 95).reduce(math.max);
    }
    final sorted = List<int>.of(ints)..sort();
    return sorted[sorted.length ~/ 2];
  }

  static double _round1(double v) => (v * 10).round() / 10;
  static double _round2(double v) => (v * 100).round() / 100;
}
