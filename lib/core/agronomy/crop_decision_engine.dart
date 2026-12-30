import 'dart:math' as math;

import '../../data/models/alert_models.dart';
import '../../data/models/weather_models.dart';
import '../../data/sync/weather_triangulation_service.dart';
import '../config/cache_policies.dart';
import '../utils/input_sanitizer.dart';
import 'crop_knowledge_base.dart';
import 'crop_models.dart';
import 'irrigation_level2_models.dart';
import 'psychrometrics.dart';

/// Motor agronomico revisado conforme auditoria `EC-2026-01` (`OS-2026-04-R1`).
///
/// Garantias centrais:
/// 1. Formula psicrometrica unica: **Stull (2011)** sem piso artificial de 0,5 °C;
/// 2. **Zero dados sinteticos para decisao segura:** se faltam dados horarios reais ou
///    o snapshot esta velho demais (> 12h pulverizacao / > 24h irrigacao), retorna
///    estado explicito **`Indeterminado`** (nunca fabrica clima offline!);
/// 3. **Irrigacao em 2 etapas:** separa Demanda de Referencia (`ET0 × Kc`) + sinal de
///    chuva (sem `1,4 × ETc` nem veto por solo sintetico) das **0, 1 ou 2 oportunidades
///    operacionais alternativas** do dia;
/// 4. **Pulverizacao em 3 estados:** `Favorável nos critérios`, `Desfavorável` e
///    `Indeterminado`, janela continua unica (2h–4h) nos 5 dias fixos, `★ Melhor dia`
///    (excluindo Hoje se encerrado), `actualRainFreeHours` real da previsao, triagem
///    auxiliar de possivel inversao termica, alertas filtrados por geocode IBGE e
///    aviso obrigatorio de prevalencia da bula.
class CropDecisionEngine {
  const CropDecisionEngine._();

  static const AgronomyRuleConfig defaultConfig = AgronomyRuleConfig();

  static const List<String> _weekdaysPt = [
    'Dom.',
    'Seg.',
    'Ter.',
    'Qua.',
    'Qui.',
    'Sex.',
    'Sáb.',
  ];

  static const String bulaDisclaimerPt =
      'Orientação meteorológica de apoio — confirme as condições no campo e siga sempre a bula do produto.';

  static int _clampScore(double value) => value.round().clamp(0, 100);

  static String _formatHourRange(double startHour, double endHour) {
    String fmt(double h) {
      final whole = h.floor();
      final mins = ((h - whole) * 60).round();
      final hh = whole.toString().padLeft(2, '0');
      return mins == 30 ? '${hh}h30' : '${hh}h';
    }

    return '${fmt(startHour)}–${fmt(endHour)}';
  }

  static String _fmtNum(double val) {
    final rounded = (val * 10).round() / 10;
    return rounded.toString().replaceAll(RegExp(r'\.0$'), '').replaceAll('.', ',');
  }

  /// Verifica se um alerta oficial afeta a propriedade naquele horario (UTC + geocode IBGE).
  static OfficialCivilDefenseAlert? _findMatchingAlert({
    required IntegratedWeatherSnapshot telemetry,
    required DateTime slotUtc,
    required RegExp hazardPattern,
    String? propertyIbgeCode,
  }) {
    final ibgeInt = int.tryParse(
      (propertyIbgeCode ?? telemetry.ibgeCode ?? '').trim(),
    );
    final ufNorm = InputSanitizer.normalizeBrazilianUf(telemetry.stateUf);

    for (final alert in telemetry.officialAlerts) {
      if (alert.isExpiredAt(slotUtc)) continue;
      if (alert.startsAtUtc != null &&
          slotUtc.isBefore(alert.startsAtUtc!.subtract(const Duration(hours: 1)))) {
        continue;
      }
      if (alert.endsAtUtc != null &&
          slotUtc.isAfter(alert.endsAtUtc!.add(const Duration(hours: 1)))) {
        continue;
      }

      // Valida proximidade geografica (nao bloqueia por alerta de outro extremo do estado)
      if (alert.geocodes.isNotEmpty) {
        if (ibgeInt != null && !alert.geocodes.contains(ibgeInt)) {
          continue;
        }
      } else if (alert.states.isNotEmpty && ufNorm.isNotEmpty) {
        final normStates =
            alert.states.map(InputSanitizer.normalizeBrazilianUf).toSet();
        if (!normStates.contains(ufNorm)) continue;
        // Sem geocode especifico, so aplica se severidade >= Perigo (nivel 2+)
        if (alert.level < 2) continue;
      }

      final text = '${alert.event} ${alert.risks.join(' ')}';
      if (hazardPattern.hasMatch(text)) return alert;
    }
    return null;
  }

  static DateTime _slotToUtc(HourlyWeatherSlot slot, DateTime nowLocal) {
    final parsed = DateTime.tryParse(slot.isoTime);
    if (parsed != null) {
      // isoTime local BRT (-03:00) -> UTC (+3h)
      return DateTime.utc(
        parsed.year,
        parsed.month,
        parsed.day,
        parsed.hour,
        parsed.minute,
      ).add(const Duration(hours: 3));
    }
    final baseDay = DateTime(nowLocal.year, nowLocal.month, nowLocal.day)
        .add(Duration(days: slot.dayOffset));
    return DateTime.utc(baseDay.year, baseDay.month, baseDay.day, slot.hour24)
        .add(const Duration(hours: 3));
  }

  /// Calcula quantas horas seguidas a partir do slot atual estao livres de chuva
  /// com base na previsao real (substitui o bug do valor estatico do JSON).
  static ({int hoursFree, bool hasSingleModelRainSplit}) computeActualRainFreeHours(
    HourlyWeatherSlot current,
    List<HourlyWeatherSlot> upcomingSlots, {
    int maxLookAhead = 12,
  }) {
    var hasSingleSplit = current.modelsCount >= 2 &&
        current.rainModelsWetCount == 1 &&
        (current.rainMaxMm ?? 0) >= 1.0;

    bool isWet(HourlyWeatherSlot s) {
      if (s.rainMm >= 0.3) return true;
      if (s.modelsCount >= 2 && s.rainModelsWetCount >= 2) return true;
      if ((s.rainProbPct ?? 0) >= 75 && s.rainMm >= 0.1) return true;
      return false;
    }

    if (isWet(current)) {
      return (hoursFree: 0, hasSingleModelRainSplit: hasSingleSplit);
    }

    var free = 1;
    final limit = math.min(maxLookAhead - 1, upcomingSlots.length);
    for (var i = 0; i < limit; i++) {
      final s = upcomingSlots[i];
      if (s.modelsCount >= 2 &&
          s.rainModelsWetCount == 1 &&
          (s.rainMaxMm ?? 0) >= 1.0) {
        hasSingleSplit = true;
      }
      if (isWet(s)) break;
      free++;
    }
    return (hoursFree: free, hasSingleModelRainSplit: hasSingleSplit);
  }

  /// Triagem auxiliar de possivel inversao termica (`EC-2026-01` §8.4).
  /// Nunca apresentada como prova fisica confirmada de inversao local.
  static ThermalInversionScreening screenThermalInversion(
    HourlyWeatherSlot slot,
    double deltaTStullC,
  ) {
    final isTwilightOrNight = slot.hour24 <= 7 || slot.hour24 >= 18;
    final hasUpper = slot.temp80mC != null;
    final tempDiff = hasUpper ? (slot.temp80mC! - slot.tempC) : null;
    final upperPositive = tempDiff != null && tempDiff > 1.0;
    final clearSky = slot.cloudCoverPct < 55;
    final calmWind = slot.windKmh < 3.0;
    final lowDeltaT = deltaTStullC < 2.2;

    if (isTwilightOrNight &&
        ((calmWind && (clearSky || lowDeltaT)) || (upperPositive && slot.windKmh < 8.0))) {
      final detail = upperPositive
          ? 'Indício de possível inversão térmica (vento fraco e T80m +${_fmtNum(tempDiff)} °C acima de T2m) — verifique no campo (poeira/fumaça/orvalho).'
          : 'Ar parado ao amanhecer/anoitecer (vento ${_fmtNum(slot.windKmh)} km/h) favorece inversão térmica local — verifique no campo antes de aplicar.';
      return ThermalInversionScreening(
        possibleRisk: true,
        summary: detail,
        temp80mDeltaC: tempDiff != null ? (tempDiff * 10).round() / 10 : null,
        hasUpperAirData: hasUpper,
      );
    }
    return ThermalInversionScreening(
      possibleRisk: false,
      summary: '',
      temp80mDeltaC: tempDiff != null ? (tempDiff * 10).round() / 10 : null,
      hasUpperAirData: hasUpper,
    );
  }

  /// Pontua uma hora especifica para pulverizacao usando **Delta-T Stull (2011)**,
  /// rajadas, janela real sem chuva, temperatura/UR e alertas oficiais.
  static SprayHourEvaluation evaluateSpraySlot(
    HourlyWeatherSlot slot,
    List<HourlyWeatherSlot> upcomingSlots,
    CropNormalizedProfile crop, {
    AgronomyRuleConfig config = defaultConfig,
    OfficialCivilDefenseAlert? matchingAlert,
  }) {
    final deltaT = Psychrometrics.tryCalculateDeltaTStull(
      slot.tempC,
      slot.humidityPct.toDouble(),
    );
    if (deltaT == null) {
      return const SprayHourEvaluation(
        score: 0,
        level: SpraySafetyLevel.indeterminate,
        statusLabel: 'Indeterminado',
        shortReason: 'Dados inválidos',
        detailedReason:
            'Temperatura ou umidade fora da faixa válida para cálculo de ΔT (Stull).',
        deltaTStullC: 0,
      );
    }

    // 0. Veto por alerta oficial vigente na area/horario
    if (matchingAlert != null) {
      return SprayHourEvaluation(
        score: 0,
        level: SpraySafetyLevel.avoid,
        statusLabel: 'Evitar',
        shortReason: 'Alerta oficial',
        detailedReason:
            'Alerta oficial ativo (${matchingAlert.event} · ${matchingAlert.issuerOrg}) no período — suspenda a pulverização por segurança.',
        deltaTStullC: deltaT,
      );
    }

    final gust = slot.windGustKmh;
    final windLimit = crop.sprayWindMaxKmh;
    final windVeto = math.max(windLimit + 5.0, 15.0);
    final gustCaution = config.sprayGustCautionKmh;
    final gustVeto = config.sprayGustVetoKmh;

    // 1. Delta-T Stull (max 30 + veto; referencia GRDC/Embrapa: 2,0 a 8,0 °C)
    var deltaScore = 30.0;
    var deltaIssue = '';
    var hasDeltaVeto = false;
    if (deltaT > config.sprayDeltaTVetoC) {
      deltaScore = 0;
      hasDeltaVeto = true;
      deltaIssue =
          'Ar muito seco (ΔT ${_fmtNum(deltaT)} °C > ${_fmtNum(config.sprayDeltaTVetoC)} °C) acelera a evaporação das gotas';
    } else if (deltaT < config.sprayDeltaTMinC) {
      deltaScore = 0;
      hasDeltaVeto = true;
      deltaIssue =
          'Umidade muito alta / orvalho (ΔT ${_fmtNum(deltaT)} °C < ${_fmtNum(config.sprayDeltaTMinC)} °C) — risco de escorrimento e inversão térmica';
    } else if (deltaT > config.sprayDeltaTMaxIdealC) {
      deltaScore = 15;
      deltaIssue =
          'Ar secando (ΔT ${_fmtNum(deltaT)} °C) — use ponta/gota adequada conforme bula';
    }

    // 2. Vento medio + Rajadas (max 25 + veto)
    var windScore = 25.0;
    var windIssue = '';
    var hasWindVeto = false;
    if (slot.windKmh > windVeto || (gust != null && gust > gustVeto)) {
      windScore = 0;
      hasWindVeto = true;
      windIssue = gust != null && gust > gustVeto
          ? 'Rajadas de ${_fmtNum(gust)} km/h (limite ${_fmtNum(gustVeto)} km/h) elevam o risco de deriva'
          : 'Vento forte (${_fmtNum(slot.windKmh)} km/h a 10m) espalha a calda para fora do alvo';
    } else if (slot.windKmh > windLimit || (gust != null && gust > gustCaution)) {
      windScore = 13;
      windIssue = gust != null && gust > gustCaution
          ? 'Vento ${_fmtNum(slot.windKmh)} km/h com rajadas de ${_fmtNum(gust)} km/h — atenção à deriva'
          : 'Vento acima do ideal (${_fmtNum(slot.windKmh)} km/h; referência até ${_fmtNum(windLimit)} km/h)';
    } else if (slot.windKmh < math.max(2.5, crop.sprayWindMinKmh)) {
      windScore = 14;
      windIssue =
          'Ar muito parado (${_fmtNum(slot.windKmh)} km/h) — risco de inversão térmica (verifique no campo)';
    }

    // 3. Janela real sem chuva pos-aplicacao (max 25 + veto)
    final reqRainFree = math.max(2, crop.rainFreeHoursMin.round());
    final rainInfo = computeActualRainFreeHours(slot, upcomingSlots);
    var rainScore = 25.0;
    var rainIssue = '';
    var hasRainVeto = false;
    if (rainInfo.hoursFree < reqRainFree) {
      rainScore = 0;
      hasRainVeto = true;
      rainIssue = rainInfo.hoursFree == 0
          ? 'Chuva prevista neste horário — risco de lavagem do produto'
          : 'Chuva prevista em ${rainInfo.hoursFree}h (referência mínima: ${reqRainFree}h sem chuva; confira a bula)';
    } else if (rainInfo.hasSingleModelRainSplit) {
      rainScore = 15;
      rainIssue =
          'Divergência entre modelos quanto à chuva nas próximas horas — acompanhe o radar';
    }

    // 4. Temperatura + Umidade (max 20 + veto)
    var tempHumScore = 20.0;
    var tempHumIssue = '';
    var hasTempHumVeto = false;
    if (slot.tempC > crop.sprayTempMaxC + 3 || slot.humidityPct < crop.sprayHumidityMinPct - 12) {
      tempHumScore = 0;
      hasTempHumVeto = true;
      tempHumIssue = slot.tempC > crop.sprayTempMaxC + 3
          ? 'Temperatura elevada (${slot.tempC.round()} °C; ref. até ${_fmtNum(crop.sprayTempMaxC)} °C) para ${crop.name}'
          : 'Umidade muito baixa (${slot.humidityPct}%) aumenta a perda por evaporação';
    } else if (slot.tempC > crop.sprayTempMaxC || slot.humidityPct < crop.sprayHumidityMinPct) {
      tempHumScore = 11;
      tempHumIssue =
          'Temperatura/umidade no limite (${slot.tempC.round()} °C · UR ${slot.humidityPct}%)';
    } else if (slot.tempC < crop.sprayTempMinC - 2) {
      tempHumScore = 10;
      tempHumIssue = 'Temperatura baixa (${slot.tempC.round()} °C) reduz absorção foliar';
    }

    // Triagem auxiliar de inversao termica (penaliza sem afirmar prova absoluta)
    final inversion = screenThermalInversion(slot, deltaT);
    var penalty = 0.0;
    if (inversion.possibleRisk) penalty += 12.0;
    if (slot.hasModelDivergence) penalty += 10.0;

    final hasHardVeto = hasDeltaVeto || hasWindVeto || hasRainVeto || hasTempHumVeto;
    var rawTotal = deltaScore + windScore + rainScore + tempHumScore - penalty;
    if (hasHardVeto) {
      rawTotal = math.min(rawTotal, 42);
    }
    final score = _clampScore(rawTotal);

    final blockers = <(String, String, int)>[
      if (rainIssue.isNotEmpty) (rainIssue, 'Chuva', hasRainVeto ? 4 : 2),
      if (windIssue.isNotEmpty) (windIssue, 'Vento/Rajada', hasWindVeto ? 4 : 2),
      if (deltaIssue.isNotEmpty) (deltaIssue, 'Condição gota', hasDeltaVeto ? 4 : 2),
      if (tempHumIssue.isNotEmpty) (tempHumIssue, 'Temp./UR', hasTempHumVeto ? 4 : 2),
      if (inversion.possibleRisk) (inversion.summary, 'Possível inversão', 3),
    ]..sort((a, b) => b.$3.compareTo(a.$3));

    final primary = blockers.isNotEmpty ? blockers.first : null;
    final dirStr = slot.windDirectionDeg != null
        ? ' ${InputSanitizer.degToCardinalPt(slot.windDirectionDeg!.toDouble())}'
        : '';

    if (!hasHardVeto && score >= 74) {
      return SprayHourEvaluation(
        score: score,
        level: SpraySafetyLevel.ideal,
        statusLabel: 'Favorável',
        shortReason: '${_fmtNum(slot.windKmh)} km/h$dirStr',
        detailedReason:
            'Condição favorável nos critérios avaliados para ${crop.name}: ${slot.tempC.round()} °C, '
            'UR ${slot.humidityPct}%, ΔT ${_fmtNum(deltaT)} °C (Stull), vento ${_fmtNum(slot.windKmh)} km/h'
            '${gust != null ? ' (raj. ${_fmtNum(gust)} km/h)' : ''} e ${rainInfo.hoursFree}h previstas sem chuva.',
        deltaTStullC: deltaT,
      );
    }

    if (!hasHardVeto && score >= 58) {
      return SprayHourEvaluation(
        score: score,
        level: SpraySafetyLevel.caution,
        statusLabel: 'Com atenção',
        shortReason: primary?.$2 ?? 'Atenção',
        detailedReason: primary?.$1 ??
            'Condição intermediária — avalie ponta, volume e restrições da bula antes de aplicar.',
        deltaTStullC: deltaT,
      );
    }

    return SprayHourEvaluation(
      score: score,
      level: SpraySafetyLevel.avoid,
      statusLabel: 'Evitar',
      shortReason: primary?.$2 ?? 'Desfavorável',
      detailedReason: primary?.$1 ??
          'Condições meteorológicas fora da faixa configurada para ${crop.name}.',
      deltaTStullC: deltaT,
    );
  }

  /// Motor revisado de Pulverizacao para os **5 dias fixos (`Hoje` + 4 dias)**:
  /// - 1 unica melhor janela continua (2h–4h) por dia;
  /// - Se a janela de Hoje ja encerrou, NAO caca janela pior a tarde e Hoje NAO vence `★ Melhor dia`;
  /// - 3 estados explicitos: `Favorável nos critérios`, `Desfavorável` e `Indeterminado`.
  static SprayingEvaluation evaluateSprayingWeek(
    IntegratedWeatherSnapshot telemetry,
    CropNormalizedProfile crop, {
    DateTime? nowLocal,
    DateTime? nowUtc,
    String? propertyIbgeCode,
    AgronomyRuleConfig config = defaultConfig,
  }) {
    final now = nowLocal ?? DateTime.now();
    final refNowUtc = (nowUtc ?? now.toUtc()).toUtc();
    final realSlots = telemetry.hourlySlots;

    final quality = WeatherTriangulationService.evaluateDataQuality(
      syncedAtUtc: telemetry.syncedAtUtc,
      modelUpdatedAtUtc: telemetry.modelUpdatedAtUtc,
      nowUtc: refNowUtc,
      activeModelsCount: telemetry.activeModelsCount,
      isFallbackProvider: telemetry.isFallbackProvider,
      hasHighDivergence: telemetry.consensusLevel == TriangulationConsensusLevel.low,
      hasHourlyData: realSlots.isNotEmpty,
      maxDecisionAge: CachePolicies.maxAgeForSprayDecision,
    );

    final consensusSummary = _buildConsensusFooter(telemetry, quality);
    final todayWeekday = now.weekday % 7;

    // Estado global Indeterminado se nao houver serie horaria real ou cache > 12h
    if (quality == WeatherDataQualityState.insufficientData || realSlots.isEmpty) {
      final emptyDays = List<EvaluatedSprayDay>.generate(7, (d) {
        final label = d == 0 ? 'Hoje' : _weekdaysPt[(todayWeekday + d) % 7];
        return EvaluatedSprayDay(
          dayOffset: d,
          dayLabel: label,
          bestWindowRange: 'Indeterminado',
          headline: 'Dados insuficientes para recomendar',
          startHour: 6,
          endHour: 9,
          hasWindow: false,
          score: 0,
          status: AdvisoryTemporalStatus.indeterminate,
          statusLabel: 'Indeterminado',
          conditionSummary: 'Atualize',
          plainReason:
              'Previsão horária ausente ou desatualizada (acima de 12h). Conecte-se para atualizar antes de planejar a pulverização.',
          windKmh: telemetry.windSpeedKmh,
          windGustKmh: telemetry.windGustKmh,
          windDirectionDeg: telemetry.windDirectionDeg,
          windCardinal: telemetry.windCardinal,
          tempC: telemetry.currentTempC,
          humidityPct: telemetry.humidityPct,
          deltaTStullC: telemetry.deltaTStullC,
          rainFreeHours: 0,
          actualRainFreeHours: null,
          rainFreeLabel: 'Sem dados',
          decisionState: SprayDecisionState.indeterminate,
          isBest: false,
          isNext: false,
        );
      });
      return SprayingEvaluation(
        currentScore: 0,
        currentLevel: SpraySafetyLevel.indeterminate,
        decisionState: SprayDecisionState.indeterminate,
        bestWeekDayHeadline: 'Dados insuficientes para recomendar',
        bestWeekScore: 0,
        nextWindowLabel: 'Atualize a previsão com internet',
        statusLabel: 'Indeterminado',
        temporalStatus: AdvisoryTemporalStatus.indeterminate,
        deltaTNowStullC: telemetry.deltaTStullC,
        plainReason:
            'Sem previsão horária recente (limite de 12h para pulverização). Dados ausentes ou antigos não são tratados como condição segura.',
        days: emptyDays,
        bestDayIndex: -1,
        dataQuality: quality,
        consensusSummary: consensusSummary,
        bulaDisclaimer: bulaDisclaimerPt,
      );
    }

    // Avaliacao do momento atual
    final nowSlotIdx = realSlots.indexWhere(
      (s) => s.dayOffset == 0 && s.hour24 >= now.hour,
    );
    final refNowSlotIdx = nowSlotIdx >= 0 ? nowSlotIdx : 0;
    final nowSlot = realSlots[refNowSlotIdx];
    final sprayAlertRegex = RegExp(
      r'tempestade|raio|descarga|granizo|vendaval|vento|chuvas intensas',
      caseSensitive: false,
    );
    final nowAlert = _findMatchingAlert(
      telemetry: telemetry,
      slotUtc: _slotToUtc(nowSlot, now),
      hazardPattern: sprayAlertRegex,
      propertyIbgeCode: propertyIbgeCode,
    );
    final nowEval = evaluateSpraySlot(
      nowSlot,
      refNowSlotIdx + 1 < realSlots.length
          ? realSlots.sublist(refNowSlotIdx + 1)
          : const [],
      crop,
      config: config,
      matchingAlert: nowAlert,
    );

    final days = <EvaluatedSprayDay>[];

    for (var dayOffset = 0; dayOffset < 7; dayOffset++) {
      final dayLabel =
          dayOffset == 0 ? 'Hoje' : _weekdaysPt[(todayWeekday + dayOffset) % 7];

      // Coleta indices reais das horas elegiveis (05h-19h) deste dia civil
      final dayIndices = <int>[];
      for (var i = 0; i < realSlots.length; i++) {
        final s = realSlots[i];
        if (s.dayOffset == dayOffset && s.hour24 >= 5 && s.hour24 <= 19) {
          dayIndices.add(i);
        }
      }

      // Se o dia nao tem serie horaria (ex.: Dias 3-4 no fallback MET Norway -> Indeterminado!)
      if (dayIndices.length < config.sprayMinWindowHours) {
        days.add(
          EvaluatedSprayDay(
            dayOffset: dayOffset,
            dayLabel: dayLabel,
            bestWindowRange: 'Indeterminado',
            headline: 'Sem detalhamento horário para $dayLabel',
            startHour: 6,
            endHour: 9,
            hasWindow: false,
            score: 0,
            status: AdvisoryTemporalStatus.indeterminate,
            statusLabel: 'Indeterminado',
            conditionSummary: 'Sem dados 1h',
            plainReason: telemetry.isFallbackProvider
                ? 'Em modo contingência (MET Norway), a previsão horária cobre apenas ~48h; $dayLabel está em resolução de 6h (indeterminado para pulverização).'
                : 'Dados horários insuficientes para avaliar janelas seguras em $dayLabel.',
            windKmh: telemetry.windSpeedKmh,
            windGustKmh: telemetry.windGustKmh,
            windDirectionDeg: telemetry.windDirectionDeg,
            windCardinal: telemetry.windCardinal,
            tempC: telemetry.currentTempC,
            humidityPct: telemetry.humidityPct,
            deltaTStullC: telemetry.deltaTStullC,
            rainFreeHours: 0,
            actualRainFreeHours: null,
            rainFreeLabel: 'Sem dados',
            decisionState: SprayDecisionState.indeterminate,
            isBest: false,
            isNext: false,
          ),
        );
        continue;
      }

      // Avalia cada hora do dia uma unica vez
      final hourEvals = <({
        int idx,
        HourlyWeatherSlot slot,
        SprayHourEvaluation ev,
        OfficialCivilDefenseAlert? alert,
      })>[];
      for (final idx in dayIndices) {
        final s = realSlots[idx];
        final alert = _findMatchingAlert(
          telemetry: telemetry,
          slotUtc: _slotToUtc(s, now),
          hazardPattern: sprayAlertRegex,
          propertyIbgeCode: propertyIbgeCode,
        );
        final ev = evaluateSpraySlot(
          s,
          idx + 1 < realSlots.length ? realSlots.sublist(idx + 1) : const [],
          crop,
          config: config,
          matchingAlert: alert,
        );
        hourEvals.add((idx: idx, slot: s, ev: ev, alert: alert));
      }

      // Sliding window continuo (min 2h, max 4h) sem misturar dias e sem nenhum veto interno
      ({
        int startHour,
        int endHour,
        double compositeScore,
        int scoreInt,
        int startPos,
        int endPos,
      })? bestWindow;

      for (var i = 0; i < hourEvals.length; i++) {
        for (var len = config.sprayMinWindowHours;
            len <= config.sprayMaxWindowHours && i + len <= hourEvals.length;
            len++) {
          var contiguous = true;
          var valid = true;
          var sum = 0.0;
          var minScore = 100;
          for (var k = 0; k < len; k++) {
            final item = hourEvals[i + k];
            if (k > 0 && item.slot.hour24 != hourEvals[i + k - 1].slot.hour24 + 1) {
              contiguous = false;
              break;
            }
            if (item.ev.level == SpraySafetyLevel.avoid ||
                item.ev.level == SpraySafetyLevel.indeterminate ||
                item.ev.score < 58) {
              valid = false;
              break;
            }
            sum += item.ev.score;
            if (item.ev.score < minScore) minScore = item.ev.score;
          }
          if (!contiguous || !valid) continue;

          final avg = sum / len;
          final durationBonus = len >= 3 ? 3.5 : 0.0;
          final composite = avg * 0.65 + minScore * 0.35 + durationBonus;
          if (bestWindow == null || composite > bestWindow.compositeScore) {
            bestWindow = (
              startHour: hourEvals[i].slot.hour24,
              endHour: hourEvals[i + len - 1].slot.hour24 + 1,
              compositeScore: composite,
              scoreInt: _clampScore(composite),
              startPos: i,
              endPos: i + len - 1,
            );
          }
        }
      }

      // Se nenhuma janela continua valida existe, escolhe a melhor hora (ou hora atual) para telemetria do motivo
      final fallbackRef = dayOffset == 0
          ? hourEvals.firstWhere(
              (e) => e.slot.hour24 >= now.hour,
              orElse: () => hourEvals.last,
            )
          : (List.of(hourEvals)..sort((a, b) => b.ev.score.compareTo(a.ev.score)))
              .first;

      if (bestWindow != null) {
        final winSlice = hourEvals.sublist(bestWindow.startPos, bestWindow.endPos + 1);
        final rangeText = _formatHourRange(
          bestWindow.startHour.toDouble(),
          bestWindow.endHour.toDouble(),
        );

        // Regra obrigatoria para Hoje: se a melhor janela ja encerrou (ou restam < minHours),
        // NAO caca outra janela ruim a tarde!
        final isPassedToday = dayOffset == 0 &&
            (now.hour >= bestWindow.endHour ||
                (bestWindow.endHour - now.hour) < config.sprayMinWindowHours &&
                    now.hour > bestWindow.startHour);

        final repSlot = isPassedToday ? fallbackRef.slot : winSlice.first.slot;
        final repIdx = isPassedToday ? fallbackRef.idx : winSlice.first.idx;
        final repEval = isPassedToday ? fallbackRef.ev : winSlice.first.ev;
        final avgWind =
            winSlice.fold<double>(0, (a, e) => a + e.slot.windKmh) / winSlice.length;
        final maxGust = winSlice
            .map((e) => e.slot.windGustKmh)
            .whereType<double>()
            .fold<double?>(null, (acc, g) => acc == null || g > acc ? g : acc);
        final avgDeltaT =
            winSlice.fold<double>(0, (a, e) => a + e.ev.deltaTStullC) / winSlice.length;
        final avgTemp =
            winSlice.fold<double>(0, (a, e) => a + e.slot.tempC) / winSlice.length;
        final avgRh =
            (winSlice.fold<double>(0, (a, e) => a + e.slot.humidityPct) / winSlice.length)
                .round();
        final anyDiv = winSlice.any((e) => e.slot.hasModelDivergence);
        final anyInversion = winSlice
            .map((e) => screenThermalInversion(e.slot, e.ev.deltaTStullC))
            .firstWhere((inv) => inv.possibleRisk, orElse: () => const ThermalInversionScreening());
        final rainInfo = computeActualRainFreeHours(
          repSlot,
          repIdx + 1 < realSlots.length ? realSlots.sublist(repIdx + 1) : const [],
        );
        final dirDeg = repSlot.windDirectionDeg;
        final cardinal = dirDeg != null
            ? InputSanitizer.degToCardinalPt(dirDeg.toDouble())
            : telemetry.windCardinal;

        if (isPassedToday) {
          days.add(
            EvaluatedSprayDay(
              dayOffset: 0,
              dayLabel: 'Hoje',
              bestWindowRange: 'Janela encerrada',
              headline: 'Fora do horário ideal agora',
              passedWindowRange: rangeText,
              isTodayWindowPassed: true,
              startHour: bestWindow.startHour,
              endHour: bestWindow.endHour,
              hasWindow: false,
              score: fallbackRef.ev.score,
              status: AdvisoryTemporalStatus.missed,
              statusLabel: 'Janela encerrada',
              conditionSummary: 'Era $rangeText',
              plainReason:
                  'O melhor horário de hoje era $rangeText. Agora: ${repEval.detailedReason}',
              windKmh: repSlot.windKmh,
              windGustKmh: repSlot.windGustKmh,
              windDirectionDeg: dirDeg,
              windCardinal: cardinal,
              tempC: repSlot.tempC,
              humidityPct: repSlot.humidityPct,
              deltaTStullC: repEval.deltaTStullC,
              rainFreeHours: rainInfo.hoursFree,
              actualRainFreeHours: rainInfo.hoursFree,
              rainFreeLabel: rainInfo.hoursFree >= 12
                  ? '12h+ livres'
                  : (rainInfo.hoursFree == 0
                      ? 'Chuva agora'
                      : '${rainInfo.hoursFree}h livres'),
              inversionScreening: screenThermalInversion(repSlot, repEval.deltaTStullC),
              activeAlertBlockReason: fallbackRef.alert?.event,
              hasModelDivergence: repSlot.hasModelDivergence,
              decisionState: SprayDecisionState.unfavorable,
              isBest: false,
              isNext: false,
            ),
          );
        } else {
          final isStaleDowngrade = quality == WeatherDataQualityState.staleWarning;
          final effectiveScore = isStaleDowngrade
              ? math.min(bestWindow.scoreInt, 65)
              : bestWindow.scoreInt;
          final isInNow = dayOffset == 0 &&
              now.hour >= bestWindow.startHour &&
              now.hour < bestWindow.endHour;

          final statusEnum = isInNow
              ? AdvisoryTemporalStatus.inProgress
              : (effectiveScore >= 74 && !anyDiv
                  ? AdvisoryTemporalStatus.available
                  : AdvisoryTemporalStatus.nextWindow);
          final statusLbl = isInNow
              ? 'Janela aberta'
              : (anyDiv
                  ? 'Com atenção'
                  : (effectiveScore >= 74 ? 'Favorável' : 'Regular'));

          final divNote = anyDiv
              ? ' Atenção: há divergência moderada entre modelos nesse horário.'
              : '';
          final invNote = anyInversion.possibleRisk ? ' ${anyInversion.summary}' : '';

          days.add(
            EvaluatedSprayDay(
              dayOffset: dayOffset,
              dayLabel: dayLabel,
              bestWindowRange: rangeText,
              headline: '$dayLabel · $rangeText',
              startHour: bestWindow.startHour,
              endHour: bestWindow.endHour,
              hasWindow: true,
              score: effectiveScore,
              status: statusEnum,
              statusLabel: statusLbl,
              conditionSummary: '${_fmtNum(avgWind)} km/h',
              plainReason:
                  'Janela contínua favorável nos critérios avaliados ($rangeText): '
                  'ΔT ${_fmtNum(avgDeltaT)} °C (Stull), vento ${_fmtNum(avgWind)} km/h'
                  '${maxGust != null ? ' (raj. ${_fmtNum(maxGust)} km/h)' : ''} e '
                  '${rainInfo.hoursFree >= 12 ? '12h+' : '${rainInfo.hoursFree}h'} previstas sem chuva.$divNote$invNote',
              windKmh: (avgWind * 10).round() / 10,
              windGustKmh: maxGust,
              windDirectionDeg: dirDeg,
              windCardinal: cardinal,
              tempC: (avgTemp * 10).round() / 10,
              humidityPct: avgRh,
              deltaTStullC: (avgDeltaT * 10).round() / 10,
              rainFreeHours: rainInfo.hoursFree,
              actualRainFreeHours: rainInfo.hoursFree,
              rainFreeLabel: rainInfo.hoursFree >= 12
                  ? '12h+ livres'
                  : '${rainInfo.hoursFree}h livres',
              inversionScreening: anyInversion,
              hasModelDivergence: anyDiv,
              decisionState: SprayDecisionState.favorableWithinCriteria,
              isBest: false,
              isNext: false,
            ),
          );
        }
      } else {
        // Nenhum bloco continuo de >= 2h atendeu aos criterios
        final refSlot = fallbackRef.slot;
        final refEval = fallbackRef.ev;
        final rainInfo = computeActualRainFreeHours(
          refSlot,
          fallbackRef.idx + 1 < realSlots.length
              ? realSlots.sublist(fallbackRef.idx + 1)
              : const [],
        );
        final dirDeg = refSlot.windDirectionDeg;
        final cardinal = dirDeg != null
            ? InputSanitizer.degToCardinalPt(dirDeg.toDouble())
            : telemetry.windCardinal;

        days.add(
          EvaluatedSprayDay(
            dayOffset: dayOffset,
            dayLabel: dayLabel,
            bestWindowRange: 'Desfavorável',
            headline: dayOffset == 0
                ? 'Fora do horário ideal hoje'
                : 'Dia desfavorável para aplicar',
            startHour: refSlot.hour24,
            endHour: math.min(20, refSlot.hour24 + 2),
            hasWindow: false,
            score: refEval.score,
            status: AdvisoryTemporalStatus.unfavorable,
            statusLabel: refEval.shortReason,
            conditionSummary: refEval.shortReason,
            plainReason:
                '${refEval.detailedReason} Sem janela contínua de ${config.sprayMinWindowHours}h+ nos critérios em $dayLabel.',
            windKmh: refSlot.windKmh,
            windGustKmh: refSlot.windGustKmh,
            windDirectionDeg: dirDeg,
            windCardinal: cardinal,
            tempC: refSlot.tempC,
            humidityPct: refSlot.humidityPct,
            deltaTStullC: refEval.deltaTStullC,
            rainFreeHours: rainInfo.hoursFree,
            actualRainFreeHours: rainInfo.hoursFree,
            rainFreeLabel: rainInfo.hoursFree == 0
                ? 'Chuva prevista'
                : '${rainInfo.hoursFree}h livres',
            inversionScreening: screenThermalInversion(refSlot, refEval.deltaTStullC),
            activeAlertBlockReason: fallbackRef.alert?.event,
            hasModelDivergence: refSlot.hasModelDivergence,
            decisionState: SprayDecisionState.unfavorable,
            isBest: false,
            isNext: false,
          ),
        );
      }
    }

    // Elege o ★ Melhor dia apenas entre dias com janela elegivel (Hoje encerrado NAO concorre!)
    final eligibleDays = days
        .where(
          (d) =>
              d.hasWindow &&
              d.decisionState == SprayDecisionState.favorableWithinCriteria,
        )
        .toList()
      ..sort((a, b) {
        final cmp = b.score.compareTo(a.score);
        return cmp != 0 ? cmp : a.dayOffset.compareTo(b.dayOffset);
      });

    final champion = eligibleDays.isNotEmpty ? eligibleDays.first : null;
    final backup = eligibleDays.length >= 2 ? eligibleDays[1] : null;

    final markedDays = days.map((d) {
      final isChamp = champion != null && d.dayOffset == champion.dayOffset;
      final isBak = backup != null && d.dayOffset == backup.dayOffset;

      // Enriquece o texto de Hoje encerrado indicando o proximo dia recomendado
      var updatedReason = d.plainReason;
      if (d.dayOffset == 0 && d.isTodayWindowPassed && champion != null) {
        updatedReason =
            'O melhor horário de hoje era ${d.passedWindowRange}. Para segurança da aplicação, prefira ${champion.dayLabel} (${champion.bestWindowRange}).';
      } else if (!d.hasWindow &&
          d.decisionState == SprayDecisionState.unfavorable &&
          champion != null &&
          champion.dayOffset != d.dayOffset) {
        updatedReason =
            '${d.plainReason} Melhor alternativa: ${champion.dayLabel} · ${champion.bestWindowRange}.';
      }

      return EvaluatedSprayDay(
        dayOffset: d.dayOffset,
        dayLabel: d.dayLabel,
        bestWindowRange: d.bestWindowRange,
        startHour: d.startHour,
        endHour: d.endHour,
        hasWindow: d.hasWindow,
        score: d.score,
        status: d.status,
        statusLabel: d.statusLabel,
        conditionSummary: d.conditionSummary,
        plainReason: updatedReason,
        windKmh: d.windKmh,
        deltaTStullC: d.deltaTStullC,
        rainFreeHours: d.rainFreeHours,
        isBest: isChamp,
        isNext: isBak,
        decisionState: d.decisionState,
        headline: d.headline,
        passedWindowRange: d.passedWindowRange,
        isTodayWindowPassed: d.isTodayWindowPassed,
        windGustKmh: d.windGustKmh,
        windDirectionDeg: d.windDirectionDeg,
        windCardinal: d.windCardinal,
        tempC: d.tempC,
        humidityPct: d.humidityPct,
        actualRainFreeHours: d.actualRainFreeHours,
        rainFreeLabel: d.rainFreeLabel,
        inversionScreening: d.inversionScreening,
        activeAlertBlockReason: d.activeAlertBlockReason,
        hasModelDivergence: d.hasModelDivergence,
      );
    }).toList(growable: false);

    final hasViable = champion != null;
    final todayDay = markedDays.first;
    final globalDecisionState = !hasViable
        ? (markedDays.every((d) => d.decisionState == SprayDecisionState.indeterminate)
            ? SprayDecisionState.indeterminate
            : SprayDecisionState.unfavorable)
        : SprayDecisionState.favorableWithinCriteria;

    final bestHeadline = hasViable
        ? '${champion.dayLabel} · ${champion.bestWindowRange}'
        : 'Sem dia favorável nos próximos 7 dias';

    final statusLabel = nowEval.level == SpraySafetyLevel.ideal && todayDay.hasWindow
        ? 'Favorável agora · ${nowEval.score}/100'
        : (hasViable ? 'Melhor: ${champion.dayLabel}' : 'Desfavorável');

    final nextLabel = backup != null
        ? 'Alternativa: ${backup.dayLabel} · ${backup.bestWindowRange}'
        : (hasViable
            ? 'Melhor dia: ${champion.dayLabel} · ${champion.bestWindowRange}'
            : 'Acompanhe o radar antes de aplicar');

    return SprayingEvaluation(
      currentScore: nowEval.score,
      currentLevel: nowEval.level,
      decisionState: globalDecisionState,
      bestWeekDayHeadline: bestHeadline,
      bestWeekScore: champion?.score ?? 0,
      nextWindowLabel: nextLabel,
      statusLabel: statusLabel,
      temporalStatus: nowEval.level == SpraySafetyLevel.ideal && todayDay.hasWindow
          ? AdvisoryTemporalStatus.available
          : (hasViable
              ? AdvisoryTemporalStatus.nextWindow
              : AdvisoryTemporalStatus.unfavorable),
      deltaTNowStullC: nowEval.deltaTStullC,
      plainReason: todayDay.plainReason,
      days: markedDays,
      bestDayIndex: champion?.dayOffset ?? -1,
      bestDayLabel: champion?.dayLabel ?? '',
      bestDayWindowRange: champion?.bestWindowRange ?? '',
      dataQuality: quality,
      consensusSummary: consensusSummary,
      bulaDisclaimer: bulaDisclaimerPt,
    );
  }

  /// Motor revisado de Irrigacao em **2 etapas independentes** (Nivel 1 — `EC-2026-01`):
  /// - **Etapa 1 (Demanda de Referencia + Sinal de Chuva):** `ETc = ET0 × Kc pico`
  ///   (sem `1,4 × ETc`, sem veto por umidade de solo sintetica);
  /// - **Etapa 2 (Janelas Operacionais):** avalia bloco Manha (`04h–10h`) e Tarde/Noite
  ///   (`16h–22h/23h`) hora a hora com VPD, ET0, vento/rajadas, radiacao, chuva, risco
  ///   foliar noturno e alertas de seguranca operacional (raios/vendaval), oferecendo
  ///   **0, 1 ou 2 oportunidades alternativas** para aplicar a mesma rega do dia.
  static IrrigationEvaluation evaluateIrrigationToday(
    IntegratedWeatherSnapshot telemetry,
    CropNormalizedProfile crop, {
    LocalRainConfirmationKind recentRainConfirmation =
        LocalRainConfirmationKind.none,
    LocalRainReportContext? localRainContext,
    IrrigationFieldProfile? fieldProfile,
    List<IrrigationAppliedEvent> recentIrrigations = const [],
    DateTime? nowLocal,
    DateTime? nowUtc,
    String? propertyIbgeCode,
    AgronomyRuleConfig config = defaultConfig,
  }) {
    final now = nowLocal ?? DateTime.now();
    final nowHour = now.hour + now.minute / 60.0;
    final refNowUtc = (nowUtc ?? now.toUtc()).toUtc();
    final effectiveRainKind = localRainContext?.kind ?? recentRainConfirmation;
    final activeProfile =
        (fieldProfile != null && fieldProfile.isEnabled) ? fieldProfile : null;
    final effectiveKc = activeProfile != null
        ? activeProfile.kcForCrop(crop)
        : crop.kcPeak;
    final kcStageLabel = activeProfile != null
        ? 'Kc ${_fmtNum(effectiveKc)} (${activeProfile.stage.shortLabel})'
        : 'Ref. Kc ${_fmtNum(effectiveKc)} (pico)';
    final primaryMethod = activeProfile != null
        ? activeProfile.systemType.labelPt
        : (crop.irrigationMethods.isNotEmpty
            ? crop.irrigationMethods.first
            : 'Gotejamento');
    final isDripLike = activeProfile != null
        ? !activeProfile.systemType.windSensitive &&
            !activeProfile.systemType.wetsFoliage
        : RegExp(r'gotej|localiz', caseSensitive: false).hasMatch(primaryMethod);
    final realSlots = telemetry.hourlySlots;

    final quality = WeatherTriangulationService.evaluateDataQuality(
      syncedAtUtc: telemetry.syncedAtUtc,
      modelUpdatedAtUtc: telemetry.modelUpdatedAtUtc,
      nowUtc: refNowUtc,
      activeModelsCount: telemetry.activeModelsCount,
      isFallbackProvider: telemetry.isFallbackProvider,
      hasHighDivergence: telemetry.consensusLevel == TriangulationConsensusLevel.low,
      hasHourlyData: realSlots.isNotEmpty,
      maxDecisionAge: CachePolicies.maxAgeForIrrigationDecision,
    );
    final consensusSummary = _buildConsensusFooter(telemetry, quality);
    final todayWeekday = now.weekday % 7;

    // Se sem serie horaria ou cache > 24h -> Indeterminado (nao fabrica curva offline!)
    if (quality == WeatherDataQualityState.insufficientData || realSlots.isEmpty) {
      final hasLocalRain = effectiveRainKind != LocalRainConfirmationKind.none;
      final baseDemand = ((telemetry.et0Mm * crop.kcPeak) * 10).round() / 10;
      final indDays = List<EvaluatedIrrigationDay>.generate(7, (d) {
        final label = d == 0 ? 'Hoje' : _weekdaysPt[(todayWeekday + d) % 7];
        return EvaluatedIrrigationDay(
          dayOffset: d,
          dayLabel: label,
          bestWindowRange: 'Indeterminado',
          startHour: crop.irrigationMorningStart,
          endHour: crop.irrigationMorningEnd,
          status: hasLocalRain && d == 0
              ? AdvisoryTemporalStatus.unfavorable
              : AdvisoryTemporalStatus.indeterminate,
          statusLabel: hasLocalRain && d == 0 ? 'Avaliar solo' : 'Indeterminado',
          headline: hasLocalRain && d == 0
              ? 'Chuva confirmada na área'
              : 'Dados horários insuficientes',
          plainReason: hasLocalRain && d == 0
              ? 'Você confirmou chuva recente na propriedade — confira a umidade do solo antes de irrigar.'
              : 'Previsão horária ausente ou desatualizada (acima de 24h). Atualize os dados para avaliar as janelas de irrigação.',
          waterDemandMmDay: baseDemand,
          rainMm: d == 0 ? telemetry.todayRainMm : 0,
          rainProbPct: null,
          et0Mm: telemetry.et0Mm,
          isIndeterminate: !(hasLocalRain && d == 0),
        );
      });
      final first = indDays.first;
      return IrrigationEvaluation(
        score: hasLocalRain ? 35 : 0,
        status: first.status,
        statusLabel: first.statusLabel,
        headline: first.headline,
        nextWindowLabel: 'Atualize a previsão com internet',
        waterDemandMmDay: baseDemand,
        primaryMethod: primaryMethod,
        plainReason: first.plainReason,
        bestTimeToday: first.bestWindowRange,
        bestStartHourToday: first.startHour,
        bestEndHourToday: first.endHour,
        bestTimeTomorrow: 'Indeterminado',
        periods: const [],
        days: indDays,
        kcReferenceUsed: crop.kcPeak,
        dataQuality: quality,
        consensusSummary: consensusSummary,
        isIndeterminate: first.isIndeterminate,
      );
    }

    final irrAlertRegex = RegExp(
      r'tempestade|raio|descarga|granizo|vendaval',
      caseSensitive: false,
    );
    final floodAlertRegex = RegExp(
      r'chuvas intensas|alagamento|enchente|inunda',
      caseSensitive: false,
    );

    final irrigationDays = <EvaluatedIrrigationDay>[];

    for (var dayOffset = 0; dayOffset < 7; dayOffset++) {
      final dayLabel =
          dayOffset == 0 ? 'Hoje' : _weekdaysPt[(todayWeekday + dayOffset) % 7];
      final daySlots = realSlots
          .where((s) => s.dayOffset == dayOffset)
          .toList(growable: false);
      final dayRef =
          dayOffset < telemetry.daily.length ? telemetry.daily[dayOffset] : null;

      if (daySlots.length < 4) {
        final fallbackDemand = ((telemetry.et0Mm * crop.kcPeak) * 10).round() / 10;
        irrigationDays.add(
          EvaluatedIrrigationDay(
            dayOffset: dayOffset,
            dayLabel: dayLabel,
            bestWindowRange: 'Indeterminado',
            startHour: crop.irrigationMorningStart,
            endHour: crop.irrigationMorningEnd,
            status: AdvisoryTemporalStatus.indeterminate,
            statusLabel: 'Indeterminado',
            headline: 'Sem detalhamento horário para $dayLabel',
            plainReason: telemetry.isFallbackProvider
                ? 'Em modo contingência (MET Norway), a resolução horária cobre ~48h; $dayLabel está sem detalhamento horário.'
                : 'Previsão horária insuficiente para pontuar as janelas de $dayLabel.',
            waterDemandMmDay: fallbackDemand,
            rainMm: dayRef?.rainSumMm ?? 0,
            rainProbPct: dayRef?.rainProbPct,
            et0Mm: telemetry.et0Mm,
            isIndeterminate: true,
          ),
        );
        continue;
      }

      // === ETAPA 1: DEMANDA DE REFERENCIA (ET0 * Kc) + SINAL DE CHUVA ===
      final et0Sum = daySlots
          .map((s) => s.et0Mm)
          .whereType<double>()
          .fold<double>(0.0, (a, b) => a + b);
      final dayEt0 = et0Sum > 0.2
          ? (et0Sum * 10).round() / 10
          : (dayOffset == 0 ? telemetry.et0Mm : telemetry.et0Mm);
      final dayDemand = ((dayEt0 * effectiveKc) * 10).round() / 10;

      final dayRainSumHourly =
          (daySlots.fold<double>(0.0, (a, s) => a + s.rainMm) * 10).round() / 10;
      final dayRainMm = dayRainSumHourly > 0
          ? dayRainSumHourly
          : (dayRef?.rainSumMm ?? (dayOffset == 0 ? telemetry.todayRainMm : 0.0));
      final slotRainProbs = daySlots.map((s) => s.rainProbPct).nonNulls;
      final dayRainProb = slotRainProbs.isNotEmpty
          ? slotRainProbs.reduce(math.max)
          : dayRef?.rainProbPct;

      // Faixa intermodelo de chuva diaria quando ha multi-modelo
      final rainMinSum = daySlots
          .map((s) => s.rainMinMm)
          .whereType<double>()
          .fold<double>(0.0, (a, b) => a + b);
      final rainMaxSum = daySlots
          .map((s) => s.rainMaxMm)
          .whereType<double>()
          .fold<double>(0.0, (a, b) => a + b);
      final hasRainRange =
          telemetry.activeModelsCount >= 2 && (rainMaxSum - rainMinSum) >= 5.0;
      final rainRangeLabel = hasRainRange
          ? 'modelos: ${_fmtNum(rainMinSum)}–${_fmtNum(rainMaxSum)} mm'
          : null;

      final wetModelHours = daySlots.where((s) => s.rainModelsWetCount >= 2).length;
      final strongRainConsensus = dayRainMm >= 10.0 &&
          (telemetry.activeModelsCount < 2 || wetModelHours >= 2 || (dayRainProb ?? 0) >= 65);

      final hasLocalHeavyRain =
          dayOffset == 0 && effectiveRainKind == LocalRainConfirmationKind.heavyRain;
      final hasLocalLightRain =
          dayOffset == 0 && effectiveRainKind == LocalRainConfirmationKind.lightRain;

      // Alertas operacionais no dia (separados da necessidade hidrica!)
      final midSlot = daySlots[daySlots.length ~/ 2];
      final stormSafetyAlert = _findMatchingAlert(
        telemetry: telemetry,
        slotUtc: _slotToUtc(midSlot, now),
        hazardPattern: irrAlertRegex,
        propertyIbgeCode: propertyIbgeCode,
      );
      final floodAlert = _findMatchingAlert(
        telemetry: telemetry,
        slotUtc: _slotToUtc(midSlot, now),
        hazardPattern: floodAlertRegex,
        propertyIbgeCode: propertyIbgeCode,
      );
      final opAlertNotice = stormSafetyAlert != null
          ? 'Segurança operacional: ${stormSafetyAlert.event} (${stormSafetyAlert.issuerOrg}) — evite operar pivô/bombas ou trabalho a céu aberto durante raios/vendaval.'
          : (floodAlert != null
              ? 'Alerta de ${floodAlert.event} (${floodAlert.issuerOrg}) — atenção a erosão e drenagem no terreno.'
              : null);

      String? rainNotice;
      if (hasLocalHeavyRain) {
        final volStr = localRainContext?.volumeMm != null
            ? ' (${_fmtNum(localRainContext!.volumeMm!)} mm)'
            : '';
        rainNotice =
            'Chuva forte confirmada na área$volStr — confira a umidade do solo antes de irrigar.';
      } else if (hasLocalLightRain) {
        rainNotice =
            'Chuva leve confirmada localmente — verifique o solo antes de definir a lâmina.';
      } else if (strongRainConsensus) {
        rainNotice =
            'Chuva relevante prevista (${_fmtNum(dayRainMm)} mm${rainRangeLabel != null ? ' · $rainRangeLabel' : ''}) — reavalie o solo antes de irrigar.';
      } else if (dayRainMm >= 4.0) {
        rainNotice =
            'Chuva moderada prevista (${_fmtNum(dayRainMm)} mm · $dayRainProb%) — acompanhe antes de ligar.';
      }

      // === ETAPA 2: JANELAS OPERACIONAIS (0, 1 ou 2 OPORTUNIDADES ALTERNATIVAS) ===
      final morningWin = _evaluateIrrigationBlock(
        daySlots: daySlots,
        allSlots: realSlots,
        startH: config.irrigationMorningBlockStart,
        endH: config.irrigationMorningBlockEnd,
        periodLabel: 'Manhã',
        crop: crop,
        isDripLike: isDripLike,
        isNightBlock: false,
        isToday: dayOffset == 0,
        nowHour: nowHour,
      );

      final eveningEnd = isDripLike
          ? config.irrigationDripNightEnd
          : config.irrigationEveningBlockEnd;
      final eveningWin = _evaluateIrrigationBlock(
        daySlots: daySlots,
        allSlots: realSlots,
        startH: config.irrigationEveningBlockStart,
        endH: eveningEnd,
        periodLabel: isDripLike ? 'Tarde/Noite' : 'Fim de tarde',
        crop: crop,
        isDripLike: isDripLike,
        isNightBlock: true,
        isToday: dayOffset == 0,
        nowHour: nowHour,
      );

      final windows = <IrrigationWindowOption>[
        ?morningWin,
        if (eveningWin != null)
          IrrigationWindowOption(
            periodLabel: eveningWin.periodLabel,
            timeRange: eveningWin.timeRange,
            startHour: eveningWin.startHour,
            endHour: eveningWin.endHour,
            score: eveningWin.score,
            status: eveningWin.status,
            statusLabel: eveningWin.statusLabel,
            avgWindKmh: eveningWin.avgWindKmh,
            avgVpdKpa: eveningWin.avgVpdKpa,
            isAlternative: morningWin != null,
          ),
      ];

      // Metricas de telemetria para os mini-cards 2x2
      final activeWinForMetrics = windows.isNotEmpty
          ? windows.firstWhere(
              (w) => w.status != AdvisoryTemporalStatus.missed,
              orElse: () => windows.first,
            )
          : null;
      final dayAvgWind = activeWinForMetrics?.avgWindKmh ??
          (daySlots.fold<double>(0.0, (a, s) => a + s.windKmh) / daySlots.length);
      final dayMaxGust = daySlots
          .map((s) => s.windGustKmh)
          .whereType<double>()
          .fold<double?>(null, (acc, g) => acc == null || g > acc ? g : acc);
      final dayAvgVpd = activeWinForMetrics?.avgVpdKpa ??
          (daySlots.fold<double>(
                0.0,
                (a, s) =>
                    a +
                    (s.vpdKpa ??
                        Psychrometrics.calculateVpdKpa(
                          s.tempC,
                          s.humidityPct.toDouble(),
                        )),
              ) /
              daySlots.length);

      // Definicao de status, headline e escrita humana clara
      final AdvisoryTemporalStatus status;
      final String statusLabel;
      final String headline;
      final String plainReason;
      final double bestStart;
      final double bestEnd;
      final String bestRange;
      String? passedRange;

      if (hasLocalHeavyRain || strongRainConsensus) {
        status = AdvisoryTemporalStatus.unfavorable;
        statusLabel = 'Avaliar solo';
        headline = hasLocalHeavyRain
            ? 'Chuva confirmada na área'
            : (dayOffset == 0
                ? 'Chuva relevante prevista hoje'
                : '$dayLabel · Chuva prevista');
        plainReason = hasLocalHeavyRain
            ? 'Você confirmou chuva forte na área. Confira a umidade do solo antes de irrigar ${crop.name} (demanda ref.: ${_fmtNum(dayDemand)} mm com Kc ${_fmtNum(crop.kcPeak)}).'
            : 'Previsão de ${_fmtNum(dayRainMm)} mm ($dayRainProb%) — não dispensa checagem no solo, mas reavalie antes de ligar a irrigação (demanda ref.: ${_fmtNum(dayDemand)} mm).';
        bestStart = activeWinForMetrics?.startHour ?? crop.irrigationMorningStart;
        bestEnd = activeWinForMetrics?.endHour ?? crop.irrigationMorningEnd;
        bestRange = activeWinForMetrics?.timeRange ?? 'Avaliar solo';
      } else if (windows.isEmpty) {
        status = AdvisoryTemporalStatus.unfavorable;
        statusLabel = 'Desfavorável';
        headline = dayOffset == 0
            ? 'Fora do horário ideal hoje'
            : '$dayLabel · Condições desfavoráveis';
        plainReason =
            'Vento forte, chuva nos blocos frescos ou risco foliar noturno reduzem a eficiência de irrigação em $dayLabel. Avalie o solo e consulte o próximo dia.';
        bestStart = crop.irrigationMorningStart;
        bestEnd = crop.irrigationMorningEnd;
        bestRange = 'Sem janela ideal';
      } else if (dayOffset == 0) {
        // Logica temporal precisa para Hoje (0, 1 ou 2 oportunidades alternativas)
        final openWins = windows
            .where((w) => w.status != AdvisoryTemporalStatus.missed)
            .toList(growable: false);
        final passedWins = windows
            .where((w) => w.status == AdvisoryTemporalStatus.missed)
            .toList(growable: false);

        if (openWins.isEmpty) {
          // Todas as janelas de hoje ja passaram!
          passedRange = passedWins.map((w) => w.timeRange).join(' e ');
          status = AdvisoryTemporalStatus.missed;
          statusLabel = 'Fora do horário';
          headline = 'Fora do horário ideal hoje';
          plainReason = passedWins.length >= 2
              ? 'As oportunidades de hoje ($passedRange) já encerraram. Confira amanhã no seletor acima.'
              : 'O melhor horário de hoje era $passedRange. Restante do dia desfavorável (calor/vento ou risco foliar à noite) — prefira o próximo dia.';
          bestStart = passedWins.first.startHour;
          bestEnd = passedWins.first.endHour;
          bestRange = passedRange;
        } else {
          final currentOrNext = openWins.first;
          final inProgress = currentOrNext.status == AdvisoryTemporalStatus.inProgress;
          bestStart = currentOrNext.startHour;
          bestEnd = currentOrNext.endHour;
          bestRange = currentOrNext.timeRange;

          if (passedWins.isNotEmpty) {
            // Manha ja passou, mas existe 2a oportunidade alternativa hoje!
            passedRange = passedWins.first.timeRange;
            status = inProgress
                ? AdvisoryTemporalStatus.inProgress
                : AdvisoryTemporalStatus.nextWindow;
            statusLabel = inProgress ? 'Janela aberta' : '2ª opção hoje';
            headline = inProgress
                ? 'Agora · até ${currentOrNext.endHour.round()}h'
                : 'Fora do horário ideal agora';
            plainReason = inProgress
                ? 'O melhor horário da manhã era $passedRange. Você está na 2ª oportunidade alternativa do dia (${currentOrNext.timeRange}) para aplicar a rega de hoje.'
                : 'O melhor horário da manhã era $passedRange. Nova opção alternativa hoje às ${currentOrNext.timeRange} (para aplicar a mesma rega do dia, sem dobrar a lâmina) — ou amanhã cedo.';
          } else {
            status = inProgress
                ? AdvisoryTemporalStatus.inProgress
                : AdvisoryTemporalStatus.available;
            statusLabel = inProgress
                ? 'Melhor hora agora'
                : (windows.length == 2 ? '2 opções hoje' : 'Horário ideal');
            headline = inProgress
                ? 'Agora · até ${currentOrNext.endHour.round()}h'
                : 'Hoje · ${currentOrNext.timeRange}';
            final altNote = windows.length == 2
                ? ' Alternativa hoje (${windows[1].periodLabel.toLowerCase()}): ${windows[1].timeRange} — escolha 1 turno ou fracione a mesma lâmina.'
                : '';
            plainReason =
                'Demanda de referência de ${_fmtNum(dayDemand)} mm/dia (Kc ${_fmtNum(crop.kcPeak)} · ${primaryMethod.toLowerCase()}).$altNote';
          }
        }
      } else {
        // Dias futuros (1..4)
        final primaryWin = windows.first;
        bestStart = primaryWin.startHour;
        bestEnd = primaryWin.endHour;
        bestRange = primaryWin.timeRange;
        status = AdvisoryTemporalStatus.available;
        statusLabel = windows.length == 2 ? '2 opções' : 'Horário ideal';
        headline = '$dayLabel · ${primaryWin.timeRange}';
        final altNote = windows.length == 2
            ? ' Alternativa: ${windows[1].timeRange} (mesma rega do dia).'
            : '';
        plainReason =
            'Melhor janela de $dayLabel: ${primaryWin.timeRange} (demanda ref. ${_fmtNum(dayDemand)} mm/dia · vento ${_fmtNum(primaryWin.avgWindKmh)} km/h).$altNote';
      }

      irrigationDays.add(
        EvaluatedIrrigationDay(
          dayOffset: dayOffset,
          dayLabel: dayLabel,
          bestWindowRange: bestRange,
          startHour: bestStart,
          endHour: bestEnd,
          status: status,
          statusLabel: statusLabel,
          headline: headline,
          plainReason: plainReason,
          waterDemandMmDay: dayDemand,
          rainMm: dayRainMm,
          rainProbPct: dayRainProb,
          rainNotice: rainNotice,
          windows: windows,
          passedWindowRange: passedRange,
          demandStageSummary: kcStageLabel,
          windKmh: (dayAvgWind * 10).round() / 10,
          windGustKmh: dayMaxGust,
          vpdKpa: (dayAvgVpd * 100).round() / 100,
          et0Mm: dayEt0,
          rainRangeLabel: rainRangeLabel,
          operationalAlertNotice: opAlertNotice,
          isIndeterminate: false,
        ),
      );
    }

    final today = irrigationDays.first;
    final tomorrow = irrigationDays.length > 1 ? irrigationDays[1] : null;
    final tomorrowBestTime = tomorrow != null && !tomorrow.isIndeterminate
        ? tomorrow.bestWindowRange
        : _formatHourRange(crop.irrigationMorningStart, crop.irrigationMorningEnd);

    // Enriquece o motivo de Hoje com comparativo claro entre janela que passou,
    // 2a opcao de hoje e amanha cedo (quando amanha tiver condicoes melhores!).
    var todayReasonFinal = today.plainReason;
    if (today.status == AdvisoryTemporalStatus.missed && tomorrow != null) {
      todayReasonFinal =
          'O melhor horário de hoje era ${today.passedWindowRange}. Próxima opção recomendada: ${tomorrow.dayLabel} (${tomorrow.bestWindowRange}).';
    } else if (today.passedWindowRange != null &&
        today.windows.length >= 2 &&
        tomorrow != null &&
        tomorrow.windows.isNotEmpty) {
      final passedWin = today.windows.first;
      final remainingWin = today.windows[1];
      final tomorrowBest = tomorrow.windows.first;
      final tomorrowIsBetter = tomorrowBest.score >= remainingWin.score + 4;
      final compareNote = tomorrowIsBetter
          ? 'Porém ${tomorrow.dayLabel} (${tomorrowBest.timeRange}, nota ${tomorrowBest.score}/100) terá condições ainda melhores — se o solo permitir aguardar, prefira amanhã.'
          : 'Esta janela de hoje (${remainingWin.timeRange}, nota ${remainingWin.score}/100) já oferece boa eficiência para aplicar a rega do dia (sem dobrar a lâmina).';
      todayReasonFinal =
          'O melhor horário de hoje era ${passedWin.timeRange} (nota ${passedWin.score}/100). '
          'Próxima janela hoje: ${remainingWin.timeRange} (nota ${remainingWin.score}/100). $compareNote';
    }

    final finalDays = [
      EvaluatedIrrigationDay(
        dayOffset: today.dayOffset,
        dayLabel: today.dayLabel,
        bestWindowRange: today.bestWindowRange,
        startHour: today.startHour,
        endHour: today.endHour,
        status: today.status,
        statusLabel: today.statusLabel,
        headline: today.headline,
        plainReason: todayReasonFinal,
        waterDemandMmDay: today.waterDemandMmDay,
        rainMm: today.rainMm,
        rainProbPct: today.rainProbPct,
        rainNotice: today.rainNotice,
        windows: today.windows,
        passedWindowRange: today.passedWindowRange,
        demandStageSummary: today.demandStageSummary,
        windKmh: today.windKmh,
        windGustKmh: today.windGustKmh,
        vpdKpa: today.vpdKpa,
        et0Mm: today.et0Mm,
        rainRangeLabel: today.rainRangeLabel,
        operationalAlertNotice: today.operationalAlertNotice,
        isIndeterminate: today.isIndeterminate,
      ),
      ...irrigationDays.skip(1),
    ];

    // === NIVEL 2: BALANCO HIDRICO FAO-56 SIMPLIFICADO (quando talhao configurado) ===
    Fao56WaterBalanceSummary? level2Balance;
    if (activeProfile != null) {
      level2Balance = _computeFao56Level2Balance(
        profile: activeProfile,
        crop: crop,
        todayDemandMm: today.waterDemandMmDay,
        todayRainMm: today.rainMm,
        localRainContext: localRainContext,
        recentIrrigations: recentIrrigations,
        nowUtc: refNowUtc,
      );
    }

    final periods = today.windows
        .map(
          (w) => IrrigationPeriodEvaluation(
            id: 'irr-${w.periodLabel.toLowerCase()}',
            periodLabel: w.periodLabel,
            timeRange: w.timeRange,
            status: w.status,
            statusLabel: w.statusLabel,
            conditionSummary: '${_fmtNum(w.avgWindKmh)} km/h',
            isRecommendedTarget: !w.isAlternative,
            isNextBackup: w.isAlternative,
          ),
        )
        .toList(growable: false);

    return IrrigationEvaluation(
      score: today.windows.isNotEmpty
          ? today.windows.map((w) => w.score).reduce(math.max)
          : (today.status == AdvisoryTemporalStatus.unfavorable ? 30 : 0),
      status: today.status,
      statusLabel: level2Balance != null &&
              today.status != AdvisoryTemporalStatus.missed &&
              today.status != AdvisoryTemporalStatus.indeterminate
          ? level2Balance.needLevel.labelPt
          : today.statusLabel,
      headline: today.headline,
      nextWindowLabel: 'Amanhã: $tomorrowBestTime · $primaryMethod',
      waterDemandMmDay: today.waterDemandMmDay,
      primaryMethod: primaryMethod,
      plainReason: todayReasonFinal,
      bestTimeToday: today.bestWindowRange,
      bestStartHourToday: today.startHour,
      bestEndHourToday: today.endHour,
      bestTimeTomorrow: tomorrowBestTime,
      rainNotice: today.rainNotice,
      tomorrowRainNotice: tomorrow?.rainNotice,
      periods: periods,
      days: finalDays,
      kcReferenceUsed: effectiveKc,
      dataQuality: quality,
      consensusSummary: consensusSummary,
      isIndeterminate: today.isIndeterminate,
      level2Balance: level2Balance,
    );
  }

  /// Calcula o Balanco Hidrico Simplificado FAO-56 (Nivel 2) usando:
  /// - TAW e RAW derivados da textura do solo (FAO-56 Tabela 19) e profundidade radicular;
  /// - ETc efetiva com Kc do estagio fenologico selecionado;
  /// - Precipitacao efetiva (`P_eff`) + relato local "Choveu?" (se houver volume);
  /// - Irrigacoes reais registradas pelo produtor nos ultimos 7 dias (`I_i = bruta * Ea`).
  static Fao56WaterBalanceSummary _computeFao56Level2Balance({
    required IrrigationFieldProfile profile,
    required CropNormalizedProfile crop,
    required double todayDemandMm,
    required double todayRainMm,
    required LocalRainReportContext? localRainContext,
    required List<IrrigationAppliedEvent> recentIrrigations,
    required DateTime nowUtc,
  }) {
    final taw = math.max(10.0, profile.tawMm);
    final raw = math.max(5.0, profile.rawMmFor(crop));
    final kcEff = profile.kcForCrop(crop);

    // Filtra regas dos ultimos 7 dias apenas para a localizacao do perfil
    final cutoff7d = nowUtc.subtract(const Duration(days: 7));
    final validEvents = recentIrrigations
        .where(
          (e) =>
              e.locationId == profile.locationId &&
              e.appliedAtUtc.isAfter(cutoff7d) &&
              !e.appliedAtUtc.isAfter(nowUtc.add(const Duration(minutes: 5))),
        )
        .toList(growable: false)
      ..sort((a, b) => b.appliedAtUtc.compareTo(a.appliedAtUtc));

    final lastEvent = validEvents.isNotEmpty ? validEvents.first : null;
    final totalNetIrr7d =
        validEvents.fold<double>(0.0, (acc, e) => acc + e.netDepthMm);

    // Chuva efetiva do dia (prioriza volume medido localmente no relato "Choveu?")
    final localVol = (localRainContext != null && localRainContext.hasRain)
        ? (localRainContext.volumeMm ??
            (localRainContext.kind == LocalRainConfirmationKind.heavyRain
                ? 15.0
                : 5.0))
        : 0.0;
    final effectiveRainToday =
        profile.effectiveRainMm(math.max(todayRainMm, localVol));

    // Estimativa de deplecao acumulada D_i na zona radicular:
    // - Se o produtor registrou regas recentes: evolui a partir do dia da ultima rega
    //   (partindo da deplecao pos-rega: max(0, RAW*0.6 - netDepth) + diasDecorridos * ETc - P_eff).
    // - Se nao ha rega registrada ainda: usa ponto de partida conservador (0.65 * RAW)
    //   + ETc de hoje - P_eff de hoje, deixando claro que e estimativa inicial!
    double depletionMm;
    if (lastEvent != null) {
      final hoursSince =
          math.max(0.0, nowUtc.difference(lastEvent.appliedAtUtc).inMinutes / 60.0);
      final daysSince = (hoursSince / 24.0).clamp(0.0, 7.0);
      final residualAfterLast =
          math.max(0.0, raw * 0.65 - lastEvent.netDepthMm);
      depletionMm = residualAfterLast +
          (daysSince * todayDemandMm) +
          (daysSince < 0.5 ? 0.0 : todayDemandMm * 0.5) -
          effectiveRainToday;
    } else {
      depletionMm = (raw * 0.65) + todayDemandMm - effectiveRainToday;
    }
    depletionMm = depletionMm.clamp(0.0, taw);

    final availableWaterPct =
        (((taw - depletionMm) / taw) * 100.0).round().clamp(0, 100);
    final IrrigationNeedLevel needLevel;
    if (depletionMm >= raw * 0.85) {
      needLevel = IrrigationNeedLevel.replenishRecommended;
    } else if (depletionMm >= raw * 0.50) {
      needLevel = IrrigationNeedLevel.monitor;
    } else {
      needLevel = IrrigationNeedLevel.comfortable;
    }

    final recNet =
        needLevel == IrrigationNeedLevel.comfortable ? 0.0 : depletionMm;
    final recGross =
        recNet > 0 ? (recNet / profile.systemType.efficiency) : 0.0;

    final lastRegNote = lastEvent != null
        ? 'Última rega registrada: ${_fmtNum(lastEvent.grossDepthMm)} mm.'
        : 'Registre sua última rega para calibrar a reserva inicial.';

    return Fao56WaterBalanceSummary(
      tawMm: (taw * 10).round() / 10,
      rawMm: (raw * 10).round() / 10,
      estimatedDepletionMm: (depletionMm * 10).round() / 10,
      availableWaterPct: availableWaterPct,
      needLevel: needLevel,
      recommendedNetDepthMm: (recNet * 10).round() / 10,
      recommendedGrossDepthMm: (recGross * 10).round() / 10,
      effectiveRainTodayMm: effectiveRainToday,
      recentIrrigationNetMm: (totalNetIrr7d * 10).round() / 10,
      kcEffective: kcEff,
      stageLabel: profile.stage.shortLabel,
      systemLabel: profile.systemType.labelPt,
      soilLabel: profile.soilTexture.labelPt,
      rootDepthCm: profile.rootDepthCm,
      efficiencyPct: profile.systemType.efficiencyPct,
      lastIrrigationAtUtc: lastEvent?.appliedAtUtc,
      honestyNote:
          'Balanço FAO-56 (Nível 2) · Solo ${profile.soilTexture.labelPt.toLowerCase()} · '
          'Raiz ${profile.rootDepthCm} cm · ${profile.systemType.labelPt} (${profile.systemType.efficiencyPct}%). '
          '$lastRegNote Confirme no solo antes de irrigar.',
    );
  }

  /// Pontua um bloco de irrigacao (Manha ou Tarde/Noite) hora a hora e retorna
  /// a melhor janela continua de 2h–4h se atender aos criterios (>= 62 pts).
  static IrrigationWindowOption? _evaluateIrrigationBlock({
    required List<HourlyWeatherSlot> daySlots,
    required List<HourlyWeatherSlot> allSlots,
    required int startH,
    required int endH,
    required String periodLabel,
    required CropNormalizedProfile crop,
    required bool isDripLike,
    required bool isNightBlock,
    required bool isToday,
    required double nowHour,
  }) {
    final blockSlots = daySlots
        .where((s) => s.hour24 >= startH && s.hour24 < endH)
        .toList(growable: false);
    if (blockSlots.length < 2) return null;

    // Pontua cada hora do bloco (0..100)
    final scores = <int>[];
    final vpds = <double>[];
    for (final s in blockSlots) {
      final vpd = s.vpdKpa ??
          Psychrometrics.calculateVpdKpa(s.tempC, s.humidityPct.toDouble());
      vpds.add(vpd);
      final dew = s.dewPointC ??
          Psychrometrics.calculateDewPointC(s.tempC, s.humidityPct.toDouble());

      // Veto por chuva ativa no bloco
      if (s.rainMm >= 0.8 || (s.modelsCount >= 2 && s.rainModelsWetCount >= 2)) {
        scores.add(0);
        continue;
      }

      // Veto fitossanitario noturno para culturas sensiveis a molhamento foliar
      // (em aspersao/nao-gotejamento, evita molhar folha com UR > 85% ou T-Td < 2 °C a noite)
      if (isNightBlock &&
          crop.irrigationPreferMorningOnly &&
          !isDripLike &&
          (s.humidityPct >= 85 || (s.tempC - dew) < 2.0)) {
        scores.add(0);
        continue;
      }

      // 1. Perda evaporativa (35 pts): VPD + temperatura + radiacao solar
      var evapPts = 35.0;
      if (vpd > 2.2 || s.tempC >= 33) {
        evapPts = 8;
      } else if (vpd > 1.5 || s.tempC >= 30) {
        evapPts = 20;
      } else if (vpd > 1.1) {
        evapPts = 28;
      }
      if (!isDripLike && (s.shortwaveRadiationWm2 ?? 0) > 650) {
        evapPts = math.max(5, evapPts - 10);
      }

      // 2. Vento / rajadas (25 pts): peso alto para aspersao/pivo, leve para gotejamento
      final gust = s.windGustKmh ?? s.windKmh;
      var windPts = 25.0;
      if (isDripLike) {
        if (s.windKmh > 25) windPts = 18;
      } else {
        if (s.windKmh > 18 || gust > 24) {
          windPts = 0; // veto deriva severa em aspersao
        } else if (s.windKmh > 13 || gust > 18) {
          windPts = 12;
        } else if (s.windKmh > 10) {
          windPts = 19;
        }
      }
      if (windPts == 0) {
        scores.add(0);
        continue;
      }

      // 3. Chuva leve / probabilidade no horario (25 pts)
      var rainPts = 25.0;
      final rainProb = s.rainProbPct ?? 0;
      if (s.rainMm >= 0.3 || rainProb >= 65) {
        rainPts = 10;
      } else if (rainProb >= 45) {
        rainPts = 18;
      }

      // 4. Risco foliar / conforto (15 pts)
      var foliarPts = 15.0;
      if (isNightBlock && crop.irrigationPreferMorningOnly) {
        foliarPts = isDripLike ? 12 : 4;
      } else if (isNightBlock && !isDripLike && s.humidityPct >= 88) {
        foliarPts = 8;
      }

      scores.add(_clampScore(evapPts + windPts + rainPts + foliarPts));
    }

    // Melhor janela continua de 2h a 4h no bloco
    ({int startIdx, int len, double avgScore})? best;
    for (var i = 0; i < blockSlots.length; i++) {
      for (var len = 2; len <= 4 && i + len <= blockSlots.length; len++) {
        var valid = true;
        var sum = 0.0;
        for (var k = 0; k < len; k++) {
          if (k > 0 && blockSlots[i + k].hour24 != blockSlots[i + k - 1].hour24 + 1) {
            valid = false;
            break;
          }
          if (scores[i + k] < 60) {
            valid = false;
            break;
          }
          sum += scores[i + k];
        }
        if (!valid) continue;
        final avg = sum / len + (len >= 3 ? 2.5 : 0.0);
        if (best == null || avg > best.avgScore) {
          best = (startIdx: i, len: len, avgScore: avg);
        }
      }
    }

    if (best == null || best.avgScore < 62) return null;

    final startHour = blockSlots[best.startIdx].hour24.toDouble();
    final endHour = (blockSlots[best.startIdx + best.len - 1].hour24 + 1).toDouble();
    final sliceSlots = blockSlots.sublist(best.startIdx, best.startIdx + best.len);
    final sliceVpds = vpds.sublist(best.startIdx, best.startIdx + best.len);
    final avgWind =
        sliceSlots.fold<double>(0.0, (a, s) => a + s.windKmh) / sliceSlots.length;
    final avgVpd = sliceVpds.reduce((a, b) => a + b) / sliceVpds.length;

    final AdvisoryTemporalStatus st;
    final String stLabel;
    if (isToday) {
      if (nowHour >= endHour) {
        st = AdvisoryTemporalStatus.missed;
        stLabel = 'Passou';
      } else if (nowHour >= startHour && nowHour < endHour) {
        st = AdvisoryTemporalStatus.inProgress;
        stLabel = 'Agora';
      } else {
        st = AdvisoryTemporalStatus.available;
        stLabel = 'Ideal';
      }
    } else {
      st = AdvisoryTemporalStatus.available;
      stLabel = 'Ideal';
    }

    return IrrigationWindowOption(
      periodLabel: periodLabel,
      timeRange: _formatHourRange(startHour, endHour),
      startHour: startHour,
      endHour: endHour,
      score: _clampScore(best.avgScore),
      status: st,
      statusLabel: stLabel,
      avgWindKmh: (avgWind * 10).round() / 10,
      avgVpdKpa: (avgVpd * 100).round() / 100,
    );
  }

  static String _buildConsensusFooter(
    IntegratedWeatherSnapshot telemetry,
    WeatherDataQualityState quality,
  ) {
    if (quality == WeatherDataQualityState.insufficientData) {
      return 'Dados insuficientes ou desatualizados';
    }
    if (telemetry.isFallbackProvider) {
      return 'Contingência MET Norway (CC BY 4.0) · horário até ~48h';
    }
    if (telemetry.activeModelsCount >= 2) {
      return '${telemetry.activeModelsCount} modelos (ECMWF · GFS · ICON) · ${telemetry.consensusLevel.labelPt} · CC BY 4.0';
    }
    return 'Open-Meteo (1 modelo) · CC BY 4.0';
  }

  static CropHealthDiagnosis evaluateCropHealthAndAlerts(
    IntegratedWeatherSnapshot telemetry,
    CropNormalizedProfile crop,
  ) {
    var thermalStatus = AdvisorySeverityLevel.ok;
    var thermalBadge = 'Na faixa ideal';
    var thermalPlainText =
        'Temperatura atual de ${_fmtNum(telemetry.currentTempC)}°C (máx. ${telemetry.highTempC}°C) '
        'dentro do conforto de ${crop.name} (${_fmtNum(crop.idealTempMinC)}–${_fmtNum(crop.idealTempMaxC)}°C).';

    if (telemetry.highTempC >= crop.criticalTempMaxC) {
      thermalStatus = AdvisorySeverityLevel.urgent;
      thermalBadge = 'Calor crítico';
      thermalPlainText =
          'Máxima de ${telemetry.highTempC}°C ultrapassa o limite crítico de ${crop.name} '
          '(${_fmtNum(crop.criticalTempMaxC)}°C). Risco de abortamento floral e escaldadura.';
    } else if (telemetry.lowTempC <= crop.criticalTempMinC + 3) {
      thermalStatus = AdvisorySeverityLevel.urgent;
      thermalBadge = 'Risco de frio';
      thermalPlainText =
          'Mínima de ${telemetry.lowTempC}°C aproxima-se do limite crítico de ${crop.name} '
          '(${_fmtNum(crop.criticalTempMinC)}°C).';
    } else if (telemetry.highTempC > crop.idealTempMaxC + 2) {
      thermalStatus = AdvisorySeverityLevel.attention;
      thermalBadge = 'Acima do ideal';
      thermalPlainText =
          'Máxima de ${telemetry.highTempC}°C acima da faixa ideal de ${crop.name} '
          '(${_fmtNum(crop.idealTempMinC)}–${_fmtNum(crop.idealTempMaxC)}°C). Mantenha solo úmido cedo.';
    } else if (telemetry.lowTempC < crop.idealTempMinC - 2) {
      thermalStatus = AdvisorySeverityLevel.attention;
      thermalBadge = 'Noite fria';
      thermalPlainText =
          'Madrugada fria (${telemetry.lowTempC}°C) abaixo do conforto de ${crop.name}. Evite regar tarde da noite.';
    }

    var windRiskStatus = AdvisorySeverityLevel.ok;
    var windRiskText =
        'Ventos dentro da segurança estrutural de ${crop.name} (limite crítico: ${_fmtNum(crop.criticalWindKmh)} km/h).';
    if (telemetry.windGustKmh >= crop.criticalWindKmh) {
      windRiskStatus = AdvisorySeverityLevel.urgent;
      windRiskText =
          'Rajadas de ${_fmtNum(telemetry.windGustKmh)} km/h passam do limite de ${crop.name} '
          '(${_fmtNum(crop.criticalWindKmh)} km/h). Risco de dano estrutural.';
    } else if (telemetry.windGustKmh >= crop.criticalWindKmh * 0.65) {
      windRiskStatus = AdvisorySeverityLevel.attention;
      windRiskText =
          'Rajadas de ${_fmtNum(telemetry.windGustKmh)} km/h exigem atenção em tutores e brotações.';
    }

    final sensitiveWaterlog =
        crop.waterloggingSensitivity == CropSensitivityLevel.extreme ||
            crop.waterloggingSensitivity == CropSensitivityLevel.high;
    // OS-2026-04-R1: usa apenas chuva prevista real (>= 15 mm), nunca solo sintetico!
    final waterloggingAlert = sensitiveWaterlog && telemetry.todayRainMm >= 15;
    final waterloggingText = waterloggingAlert
        ? 'Atenção: ${crop.name} é sensível a encharcamento e há previsão de ${_fmtNum(telemetry.todayRainMm)} mm hoje. Confira drenagem.'
        : (sensitiveWaterlog
            ? '${crop.name} prefere solo bem drenado sem poças d\'água.'
            : 'Boa tolerância natural, evitando apenas água parada prolongada.');

    final isHumid = telemetry.humidityPct >= 74 || telemetry.todayRainMm >= 8;
    final isDry = telemetry.humidityPct <= 54 && telemetry.todayRainMm < 2;
    final isHot = telemetry.highTempC >= 29;
    final isCool = telemetry.lowTempC <= 17;

    final matched = crop.diseases.where((d) {
      return (isHumid && d.favoredByHumid) ||
          (isDry && d.favoredByDry) ||
          (isHot && d.favoredByHeat) ||
          (isCool && d.favoredByCold);
    }).toList(growable: false);

    final activeDiseases = (matched.isNotEmpty ? matched : crop.diseases)
        .take(2)
        .toList(growable: false);
    final diseaseAlertLevel =
        matched.isNotEmpty && (isHumid || isHot || isDry)
            ? AdvisorySeverityLevel.attention
            : AdvisorySeverityLevel.ok;
    final diseaseNames = activeDiseases.map((d) => d.name).join(' e ');
    final diseasePlainAdvice =
        diseaseAlertLevel == AdvisorySeverityLevel.attention &&
                diseaseNames.isNotEmpty
            ? 'O clima de hoje (UR ${telemetry.humidityPct}%, máx. ${telemetry.highTempC}°C) pode favorecer $diseaseNames em ${crop.name}.'
            : (diseaseNames.isNotEmpty
                ? 'Principais doenças a monitorar em ${crop.name}: $diseaseNames.'
                : 'Faça vistorias semanais nas folhas e frutos de ${crop.name}.');

    final firstPhase = crop.criticalWaterPhases.isNotEmpty
        ? crop.criticalWaterPhases.first
        : 'Floração e enchimento de frutos';
    final practicalTips = [
      PracticalAgronomyTip(
        title: 'Melhor método e horário',
        text:
            '${crop.irrigationMethods.isNotEmpty ? crop.irrigationMethods.first : 'Irrigação localizada'} (${crop.bestIrrigationWindowText}).',
      ),
      PracticalAgronomyTip(
        title: 'Fase mais sensível à água',
        text: 'Priorize umidade em: $firstPhase.',
      ),
      PracticalAgronomyTip(
        title: 'Janela sem chuva pós-aplicação',
        text:
            'Referência genérica de ${_fmtNum(crop.rainFreeHoursMin)} a ${_fmtNum(crop.rainFreeHoursMax)}h sem chuva — confirme sempre na bula.',
      ),
    ];

    return CropHealthDiagnosis(
      thermalStatus: thermalStatus,
      thermalBadge: thermalBadge,
      thermalPlainText: thermalPlainText,
      windRiskStatus: windRiskStatus,
      windRiskText: windRiskText,
      waterloggingAlert: waterloggingAlert,
      waterloggingText: waterloggingText,
      diseaseAlertLevel: diseaseAlertLevel,
      activeDiseases: activeDiseases,
      diseasePlainAdvice: diseasePlainAdvice,
      practicalTips: practicalTips,
    );
  }

  static CropAdvisoryDigest buildCropAdvisoryDigest({
    required IntegratedWeatherSnapshot telemetry,
    required CropKnowledgeBase knowledgeBase,
    required String cropNameOrId,
    LocalRainConfirmationKind recentRainConfirmation =
        LocalRainConfirmationKind.none,
    LocalRainReportContext? localRainContext,
    IrrigationFieldProfile? fieldProfile,
    List<IrrigationAppliedEvent> recentIrrigations = const [],
    DateTime? nowLocal,
    DateTime? nowUtc,
    String? propertyIbgeCode,
    AgronomyRuleConfig config = defaultConfig,
  }) {
    final resolved = knowledgeBase.resolve(cropNameOrId);
    final crop = resolved.profile;
    final irrigation = evaluateIrrigationToday(
      telemetry,
      crop,
      recentRainConfirmation: recentRainConfirmation,
      localRainContext: localRainContext,
      fieldProfile: fieldProfile,
      recentIrrigations: recentIrrigations,
      nowLocal: nowLocal,
      nowUtc: nowUtc,
      propertyIbgeCode: propertyIbgeCode,
      config: config,
    );
    final spraying = evaluateSprayingWeek(
      telemetry,
      crop,
      nowLocal: nowLocal,
      nowUtc: nowUtc,
      propertyIbgeCode: propertyIbgeCode,
      config: config,
    );
    final health = evaluateCropHealthAndAlerts(telemetry, crop);

    var overallLevel = AdvisorySeverityLevel.ok;
    if (health.thermalStatus == AdvisorySeverityLevel.urgent ||
        health.windRiskStatus == AdvisorySeverityLevel.urgent ||
        health.waterloggingAlert) {
      overallLevel = AdvisorySeverityLevel.urgent;
    } else if (health.thermalStatus == AdvisorySeverityLevel.attention ||
        health.diseaseAlertLevel == AdvisorySeverityLevel.attention ||
        spraying.currentLevel == SpraySafetyLevel.avoid ||
        spraying.decisionState == SprayDecisionState.indeterminate) {
      overallLevel = AdvisorySeverityLevel.attention;
    }

    var overallHeadline =
        'Condições avaliadas dentro da faixa de referência para ${crop.name}.';
    if (resolved.isCustomUnknown && resolved.requestedName.trim().isNotEmpty) {
      overallHeadline =
          'Cultura "$cropNameOrId" sem ficha específica — exibindo diretrizes gerais.';
    } else if (spraying.decisionState == SprayDecisionState.indeterminate &&
        irrigation.isIndeterminate) {
      overallHeadline =
          'Dados horários ausentes ou antigos — atualize a previsão antes de decidir.';
    } else if (overallLevel == AdvisorySeverityLevel.urgent) {
      overallHeadline = health.waterloggingAlert
          ? 'Cuidado com excesso de chuva em ${crop.name} hoje.'
          : (health.thermalStatus == AdvisorySeverityLevel.urgent
              ? 'Temperatura crítica para ${crop.name} hoje.'
              : 'Risco de vento forte em ${crop.name}.');
    } else if (spraying.currentLevel == SpraySafetyLevel.ideal &&
        spraying.decisionState == SprayDecisionState.favorableWithinCriteria) {
      overallHeadline =
          'Condição favorável nos critérios para pulverizar ${crop.name} agora (nota ${spraying.currentScore}/100).';
    } else if (irrigation.status == AdvisoryTemporalStatus.available ||
        irrigation.status == AdvisoryTemporalStatus.inProgress) {
      overallHeadline =
          'Oportunidade de irrigação para ${crop.name}: ${irrigation.headline}.';
    }

    return CropAdvisoryDigest(
      crop: crop,
      isCustomFallback: resolved.isCustomUnknown,
      requestedCropName: resolved.requestedName,
      irrigation: irrigation,
      spraying: spraying,
      health: health,
      overallHeadline: overallHeadline,
      overallLevel: overallLevel,
    );
  }
}
