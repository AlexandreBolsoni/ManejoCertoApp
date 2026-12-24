import 'dart:math' as math;

import '../../data/models/weather_models.dart';
import 'crop_knowledge_base.dart';
import 'crop_models.dart';
import 'psychrometrics.dart';

/// Motor agronomico completo (portado de `ManejoCerto/src/core/agronomy/cropDecisionEngine.ts`).
///
/// Decisao oficial travada (**Q7**): utiliza **exclusivamente** a equacao
/// psicrometrica de **Stull (2011)** (`Psychrometrics.calculateDeltaTStull`)
/// em vez da aproximacao linear `(100 - UR) / 5`.
class CropDecisionEngine {
  const CropDecisionEngine._();

  static const List<String> _weekdaysPt = [
    'Dom',
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sáb',
  ];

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

  static List<HourlyWeatherSlot> ensureHourlyMatrix(
    IntegratedWeatherSnapshot telemetry, {
    DateTime? nowLocal,
  }) {
    if (telemetry.hourlySlots.length >= 24) return telemetry.hourlySlots;

    final now = nowLocal ?? DateTime.now();
    final slots = <HourlyWeatherSlot>[];
    final days = telemetry.daily.isNotEmpty
        ? telemetry.daily
        : [
            DailyForecastItem(
              dateIso: '',
              dayLabel: 'Hoje',
              iconName: telemetry.conditionIcon,
              rainProbPct: telemetry.todayRainMm >= 4 ? 60 : 25,
              rainSumMm: telemetry.todayRainMm,
              minTempC: telemetry.lowTempC,
              maxTempC: telemetry.highTempC,
              rangeStartPct: 10,
              rangeWidthPct: 60,
            ),
          ];

    for (var dayOffset = 0; dayOffset < 7; dayOffset++) {
      final dayRef = days[math.min(dayOffset, days.length - 1)];
      final minT = dayRef.minTempC.toDouble();
      final maxT = dayRef.maxTempC.toDouble();
      final rainProb = dayRef.rainProbPct;
      final rainMmEstimate = dayOffset == 0
          ? telemetry.todayRainMm
          : dayOffset == 1
              ? telemetry.tomorrowRainMm
              : (rainProb >= 65
                  ? 14.0
                  : rainProb >= 40
                      ? 4.0
                      : 0.0);

      final startH = dayOffset == 0 ? now.hour : 0;
      for (var h = startH; h < 24; h++) {
        final phase = ((h - 5) / 24.0) * math.pi * 2;
        final ratio = (1 - math.cos(phase)) / 2;
        final tempC = ((minT + (maxT - minT) * ratio) * 10).round() / 10;
        final humidityPct =
            _clampScore(telemetry.humidityPct + (0.5 - ratio) * 26);
        final windFactor = (h >= 10 && h <= 17) ? 1.25 : 0.72;
        final windKmh =
            ((math.max(2.0, telemetry.windSpeedKmh * windFactor)) * 10).round() /
                10;
        final afternoonRainSlot = h >= 15 && h <= 21;
        final rainMm = (afternoonRainSlot && rainMmEstimate >= 4)
            ? ((rainMmEstimate / 4) * 10).round() / 10
            : 0.0;

        slots.add(
          HourlyWeatherSlot(
            isoTime: 'offline-d$dayOffset-h$h',
            hour24: h,
            dayOffset: dayOffset,
            tempC: tempC,
            humidityPct: humidityPct,
            rainMm: rainMm,
            rainProbPct: afternoonRainSlot ? rainProb : (rainProb * 0.6).round(),
            windKmh: windKmh,
          ),
        );
      }
    }
    return slots;
  }

  /// Pontua uma hora especifica para pulverizacao usando **Delta-T Stull (2011)**.
  static SprayHourEvaluation evaluateSpraySlot(
    HourlyWeatherSlot slot,
    List<HourlyWeatherSlot> upcomingSlots,
    CropNormalizedProfile crop,
  ) {
    final deltaT = Psychrometrics.calculateDeltaTStull(
      slot.tempC,
      slot.humidityPct.toDouble(),
    );

    // 1. Vento (max 30)
    var windScore = 30.0;
    var windIssue = '';
    if (slot.windKmh > crop.sprayWindMaxKmh + 6) {
      windScore = 0;
      windIssue =
          'Vento forte (${_fmtNum(slot.windKmh)} km/h) espalha o produto para fora da planta';
    } else if (slot.windKmh > crop.sprayWindMaxKmh) {
      final excess = slot.windKmh - crop.sprayWindMaxKmh;
      windScore = math.max(4, 24 - excess * 3.5);
      windIssue =
          'Vento acima do ideal (${_fmtNum(slot.windKmh)} km/h; bom até ${_fmtNum(crop.sprayWindMaxKmh)} km/h)';
    } else if (slot.windKmh < math.max(1.5, crop.sprayWindMinKmh - 1)) {
      windScore = 17;
      windIssue =
          'Ar parado demais — a nuvem fina pode ficar boiando sem descer para a folha';
    }

    // 2. Temperatura (max 25)
    var tempScore = 25.0;
    var tempIssue = '';
    if (slot.tempC > crop.sprayTempMaxC + 3) {
      tempScore = 0;
      tempIssue =
          'Calor forte (${slot.tempC.round()}°C) queima folhas ou evapora a gota no ${crop.name}';
    } else if (slot.tempC > crop.sprayTempMaxC) {
      tempScore = math.max(6, 20 - (slot.tempC - crop.sprayTempMaxC) * 4.5);
      tempIssue =
          'Um pouco quente para aplicar no ${crop.name} (${slot.tempC.round()}°C; ideal até ${_fmtNum(crop.sprayTempMaxC)}°C)';
    } else if (slot.tempC < crop.sprayTempMinC - 2) {
      tempScore = 10;
      tempIssue =
          'Frio demais (${slot.tempC.round()}°C) reduz absorção do produto';
    } else if (slot.tempC < crop.sprayTempMinC) {
      tempScore = 18;
    }

    // 3. Umidade + Delta-T Stull (max 25)
    var humidityScore = 25.0;
    var humidityIssue = '';
    if (slot.humidityPct < crop.sprayHumidityMinPct - 10 || deltaT > 10.0) {
      humidityScore = 2;
      humidityIssue =
          'Ar muito seco (UR ${slot.humidityPct}%, ΔT ${_fmtNum(deltaT)} °C) faz a gota evaporar no ar';
    } else if (slot.humidityPct < crop.sprayHumidityMinPct ||
        deltaT > crop.deltaTMaxC) {
      humidityScore = 12;
      humidityIssue =
          'Ar ficando seco (UR ${slot.humidityPct}%, ΔT ${_fmtNum(deltaT)} °C) — risco de evaporar rápido';
    } else if (slot.humidityPct > crop.sprayHumidityMaxPct + 5 ||
        deltaT < crop.deltaTMinC) {
      humidityScore = 14;
      humidityIssue =
          'Muita umidade/orvalho (UR ${slot.humidityPct}%, ΔT ${_fmtNum(deltaT)} °C) pode escorrer a calda';
    }

    // 4. Janela sem chuva (max 20 + veto)
    final lookAheadHours = math.max(2, crop.rainFreeHoursMin.round());
    final futureWindow = upcomingSlots.take(lookAheadHours).toList(growable: false);
    var maxRainAheadMm = 0.0;
    var totalRainAheadMm = 0.0;
    var maxRainProbAhead = slot.rainProbPct;
    for (final s in futureWindow) {
      if (s.rainMm > maxRainAheadMm) maxRainAheadMm = s.rainMm;
      totalRainAheadMm += s.rainMm;
      if (s.rainProbPct > maxRainProbAhead) maxRainProbAhead = s.rainProbPct;
    }

    var rainScore = 20.0;
    var rainIssue = '';
    final isRainingNow = slot.rainMm >= 0.4 || slot.rainProbPct >= 75;
    if (isRainingNow || totalRainAheadMm >= 2.0 || maxRainAheadMm >= 1.2) {
      rainScore = 0;
      rainIssue =
          'Vai chover dentro de ${lookAheadHours}h e lavar o produto antes de secar';
    } else if (maxRainProbAhead >= 60) {
      rainScore = 6;
      rainIssue =
          'Alta chance de chuva ($maxRainProbAhead%) nas próximas ${lookAheadHours}h';
    } else if (maxRainProbAhead >= 45) {
      rainScore = 14;
    }

    final daylightBonus =
        (slot.hour24 >= 5 && slot.hour24 <= 10) ||
                (slot.hour24 >= 16 && slot.hour24 <= 19)
            ? 0.0
            : (slot.hour24 > 10 && slot.hour24 < 16 ? -4.0 : -14.0);

    var rawTotal =
        windScore + tempScore + humidityScore + rainScore + daylightBonus;
    if (rainScore == 0 ||
        windScore == 0 ||
        tempScore == 0 ||
        humidityScore <= 2) {
      rawTotal = math.min(rawTotal, 45);
    }
    final score = _clampScore(rawTotal);

    final blockers = <(String, String, int)>[
      if (rainIssue.isNotEmpty) (rainIssue, 'Chuva', rainScore == 0 ? 3 : 1),
      if (windIssue.isNotEmpty) (windIssue, 'Vento', windScore <= 5 ? 3 : 1),
      if (tempIssue.isNotEmpty) (tempIssue, 'Calor', tempScore <= 5 ? 3 : 1),
      if (humidityIssue.isNotEmpty)
        (humidityIssue, 'Ar seco', humidityScore <= 5 ? 3 : 1),
    ]..sort((a, b) => b.$3.compareTo(a.$3));

    final primary = blockers.isNotEmpty ? blockers.first : null;

    if (score >= 76) {
      return SprayHourEvaluation(
        score: score,
        level: SpraySafetyLevel.ideal,
        statusLabel: 'Bom agora',
        shortReason: '${_fmtNum(slot.windKmh)} km/h',
        detailedReason:
            'Condição boa para ${crop.name}: ${slot.tempC.round()}°C, UR ${slot.humidityPct}%, '
            'ΔT ${_fmtNum(deltaT)} °C (Stull), vento de ${_fmtNum(slot.windKmh)} km/h '
            'e janela de ${lookAheadHours}h sem chuva.',
        deltaTStullC: deltaT,
      );
    }

    if (score >= 56) {
      return SprayHourEvaluation(
        score: score,
        level: SpraySafetyLevel.caution,
        statusLabel: 'Com cuidado',
        shortReason: primary?.$2 ?? '${slot.tempC.round()}°C',
        detailedReason: primary?.$1 ??
            'Dá para aplicar com cuidado em ${crop.name}, usando bico de gota mais grossa.',
        deltaTStullC: deltaT,
      );
    }

    return SprayHourEvaluation(
      score: score,
      level: SpraySafetyLevel.avoid,
      statusLabel: 'Evitar',
      shortReason: primary?.$2 ?? '${slot.tempC.round()}°C',
      detailedReason: primary?.$1 ??
          'Clima fora da faixa segura para pulverizar ${crop.name} neste horário.',
      deltaTStullC: deltaT,
    );
  }

  static SprayingEvaluation evaluateSprayingWeek(
    IntegratedWeatherSnapshot telemetry,
    CropNormalizedProfile crop, {
    DateTime? nowLocal,
  }) {
    final now = nowLocal ?? DateTime.now();
    final matrix = ensureHourlyMatrix(telemetry, nowLocal: now);
    final rawIdx = matrix.indexWhere(
      (s) => s.dayOffset == 0 && s.hour24 >= now.hour,
    );
    final todayBaseIdx = rawIdx >= 0 ? rawIdx : 0;

    final nowSlot = matrix.isNotEmpty
        ? matrix[todayBaseIdx]
        : HourlyWeatherSlot(
            isoTime: 'now',
            hour24: now.hour,
            dayOffset: 0,
            tempC: telemetry.currentTempC,
            humidityPct: telemetry.humidityPct,
            rainMm: telemetry.todayRainMm >= 12 ? 2.0 : 0.0,
            rainProbPct: telemetry.todayRainMm >= 8 ? 65 : 25,
            windKmh: telemetry.windSpeedKmh,
          );
    final nowEval = evaluateSpraySlot(
      nowSlot,
      todayBaseIdx + 1 < matrix.length ? matrix.sublist(todayBaseIdx + 1) : const [],
      crop,
    );

    final todayWeekday = now.weekday % 7; // 0 = Dom
    final days = <EvaluatedSprayDay>[];

    for (var dayOffset = 0; dayOffset < 7; dayOffset++) {
      ({int startHour, int endHour, SprayHourEvaluation ev, HourlyWeatherSlot slot})?
          best;

      for (var idx = 0; idx < matrix.length; idx++) {
        final s = matrix[idx];
        if (s.dayOffset != dayOffset || s.hour24 < 6 || s.hour24 > 19) continue;
        final ev = evaluateSpraySlot(
          s,
          idx + 1 < matrix.length ? matrix.sublist(idx + 1) : const [],
          crop,
        );
        if (best == null || ev.score > best.ev.score) {
          best = (
            startHour: s.hour24,
            endHour: math.min(20, s.hour24 + 3),
            ev: ev,
            slot: s,
          );
        }
      }

      final fallbackHour = crop.sprayMorningStart.round();
      final fallbackRange = _formatHourRange(
        crop.sprayMorningStart,
        crop.sprayMorningEnd,
      );
      final chosenScore = best?.ev.score ?? 45;
      final hasWindow = chosenScore >= 58 && best != null;
      final bestWindowRange = hasWindow
          ? _formatHourRange(best.startHour.toDouble(), best.endHour.toDouble())
          : 'Sem janela';

      final dayLabel = dayOffset == 0
          ? 'Hoje'
          : _weekdaysPt[(todayWeekday + dayOffset) % 7];

      days.add(
        EvaluatedSprayDay(
          dayOffset: dayOffset,
          dayLabel: dayLabel,
          bestWindowRange: bestWindowRange,
          startHour: best?.startHour ?? fallbackHour,
          endHour: best?.endHour ?? crop.sprayMorningEnd.round(),
          hasWindow: hasWindow,
          score: chosenScore,
          status: chosenScore >= 74
              ? AdvisoryTemporalStatus.available
              : (chosenScore >= 58
                  ? AdvisoryTemporalStatus.nextWindow
                  : AdvisoryTemporalStatus.unfavorable),
          statusLabel: chosenScore >= 74
              ? 'Bom'
              : (chosenScore >= 58
                  ? 'Regular'
                  : (best?.ev.shortReason ?? 'Evitar')),
          conditionSummary: best?.ev.shortReason ??
              (chosenScore >= 58 ? fallbackRange : 'Instável'),
          plainReason: best?.ev.detailedReason ??
              'Sem janela firme prevista para ${crop.name} neste dia.',
          windKmh: best?.slot.windKmh ?? telemetry.windSpeedKmh,
          deltaTStullC: best?.ev.deltaTStullC ?? nowEval.deltaTStullC,
          rainFreeHours: crop.rainFreeHoursMax.round(),
          isBest: false,
          isNext: false,
        ),
      );
    }

    final ranked = List<EvaluatedSprayDay>.of(days)
      ..sort((a, b) => b.score.compareTo(a.score));
    final champion = ranked.first;
    final backup = ranked.firstWhere(
      (d) => d.dayOffset != champion.dayOffset,
      orElse: () => champion,
    );

    final markedDays = days.map((d) {
      return d.copyWith(
        isBest: champion.score >= 58 && d.dayOffset == champion.dayOffset,
        isNext: backup.dayOffset != champion.dayOffset &&
            backup.score >= 56 &&
            d.dayOffset == backup.dayOffset,
      );
    }).toList(growable: false);

    final hasViableDay = champion.score >= 58;
    final bestHeadline = hasViableDay
        ? '${champion.dayLabel} · ${champion.bestWindowRange}'
        : 'Sem horário seguro na semana';
    final nextWindowLabel =
        backup.dayOffset != champion.dayOffset && backup.score >= 56
            ? 'Outra opção: ${backup.dayLabel} ${backup.bestWindowRange}'
            : (nowEval.level == SpraySafetyLevel.ideal
                ? 'Nota agora: ${nowEval.score}/100'
                : 'Aguarde melhora do vento/chuva');
    final plainReason = nowEval.level == SpraySafetyLevel.ideal
        ? '${nowEval.detailedReason} Nota do momento: ${nowEval.score}/100.'
        : (hasViableDay
            ? '${nowEval.detailedReason} Melhor horário: ${champion.dayLabel} (${champion.bestWindowRange}, nota ${champion.score}/100).'
            : '${nowEval.detailedReason} A semana segue instável — acompanhe o radar antes de aplicar.');

    return SprayingEvaluation(
      currentScore: nowEval.score,
      currentLevel: nowEval.level,
      bestWeekDayHeadline: bestHeadline,
      bestWeekScore: champion.score,
      nextWindowLabel: nextWindowLabel,
      statusLabel: nowEval.level == SpraySafetyLevel.ideal
          ? 'Bom agora · ${nowEval.score}/100'
          : (hasViableDay ? 'Melhor ${champion.dayLabel}' : 'Evitar aplicar'),
      temporalStatus: nowEval.level == SpraySafetyLevel.ideal
          ? AdvisoryTemporalStatus.available
          : (hasViableDay
              ? AdvisoryTemporalStatus.nextWindow
              : AdvisoryTemporalStatus.unfavorable),
      deltaTNowStullC: nowEval.deltaTStullC,
      plainReason: plainReason,
      days: markedDays,
    );
  }

  static IrrigationEvaluation evaluateIrrigationToday(
    IntegratedWeatherSnapshot telemetry,
    CropNormalizedProfile crop, {
    LocalRainConfirmationKind recentRainConfirmation =
        LocalRainConfirmationKind.none,
    DateTime? nowLocal,
  }) {
    final now = nowLocal ?? DateTime.now();
    final nowHour = now.hour + now.minute / 60.0;
    final waterDemandMmDay = ((telemetry.et0Mm * crop.kcPeak) * 10).round() / 10;
    final soilPct = telemetry.embrapa.soilMoisturePct;
    final primaryMethod = crop.irrigationMethods.isNotEmpty
        ? crop.irrigationMethods.first
        : 'Gotejamento';

    final sensitiveWaterlog =
        crop.waterloggingSensitivity == CropSensitivityLevel.extreme ||
            crop.waterloggingSensitivity == CropSensitivityLevel.high;

    final effectiveRainHold =
        recentRainConfirmation == LocalRainConfirmationKind.heavyRain ||
            telemetry.todayRainMm >= 12 ||
            (recentRainConfirmation == LocalRainConfirmationKind.lightRain &&
                telemetry.todayRainMm >= 5);
    final soilTooWet =
        soilPct >= 72 || (sensitiveWaterlog && soilPct >= 64);
    final holdIrrigationToday = effectiveRainHold || soilTooWet;

    final morningRange = _formatHourRange(
      crop.irrigationMorningStart,
      crop.irrigationMorningEnd,
    );
    final eveningRange = crop.hasEveningIrrigationWindow
        ? _formatHourRange(
            crop.irrigationEveningStart!,
            crop.irrigationEveningEnd!,
          )
        : 'Não regar';

    var score = 84;
    var status = AdvisoryTemporalStatus.available;
    var statusLabel = 'Pode irrigar';
    var headline = 'Hoje · $morningRange';
    var nextWindowLabel = 'Melhor método: $primaryMethod';
    var plainReason = '';

    if (holdIrrigationToday) {
      score = 22;
      status = AdvisoryTemporalStatus.unfavorable;
      statusLabel = 'Segurar rega';
      headline = 'Não precisa irrigar hoje';
      nextWindowLabel = telemetry.tomorrowRainMm >= 10
          ? 'Amanhã também há chuva prevista'
          : 'Reavaliar amanhã $morningRange';

      if (recentRainConfirmation != LocalRainConfirmationKind.none) {
        plainReason =
            'Você confirmou chuva na área — segure a irrigação de ${crop.name} hoje para economizar água e evitar encharcamento.';
      } else if (soilTooWet && sensitiveWaterlog) {
        plainReason =
            '${crop.name} é sensível a encharcamento e o solo estimado já está em $soilPct%. Aguarde secagem parcial.';
      } else {
        plainReason =
            'Chuva prevista de ${_fmtNum(telemetry.todayRainMm)} mm hoje cobre parte da demanda (~${_fmtNum(waterDemandMmDay)} mm).';
      }
    } else {
      final afternoonHot = telemetry.highTempC >= 28 || telemetry.et0Mm >= 4.2;
      final morningPassed = nowHour >= crop.irrigationMorningEnd;
      final inMorningNow = nowHour >= crop.irrigationMorningStart &&
          nowHour < crop.irrigationMorningEnd;

      if (inMorningNow) {
        score = 93;
        status = AdvisoryTemporalStatus.inProgress;
        statusLabel = 'Melhor hora agora';
        headline = 'Agora · até ${crop.irrigationMorningEnd.round()}h';
        plainReason =
            'Aproveite o frescor da manhã para irrigar ${crop.name} por ${primaryMethod.toLowerCase()} (demanda ~${_fmtNum(waterDemandMmDay)} mm/dia).';
      } else if (!morningPassed) {
        score = 90;
        status = AdvisoryTemporalStatus.available;
        statusLabel = 'Horário ideal hoje';
        headline = 'Hoje · $morningRange';
        plainReason =
            'Demanda estimada de ${_fmtNum(waterDemandMmDay)} mm hoje. Regar cedo ($morningRange) aproveita melhor a água.';
      } else if (crop.hasEveningIrrigationWindow &&
          nowHour < crop.irrigationEveningEnd!) {
        score = 84;
        status = AdvisoryTemporalStatus.nextWindow;
        statusLabel = 'Fim da tarde';
        headline = 'Hoje · $eveningRange';
        plainReason =
            'Após o pico de calor, irrigar a partir de ${crop.irrigationEveningStart!.round()}h reduz perdas por evaporação.';
      } else {
        score = 72;
        status = AdvisoryTemporalStatus.nextWindow;
        statusLabel = 'Próxima amanhã';
        headline = 'Amanhã · $morningRange';
        plainReason = crop.irrigationPreferMorningOnly
            ? 'Para ${crop.name}, evite molhar à noite para reduzir doenças foliares. Programe para amanhã ($morningRange).'
            : 'Janelas frescas de hoje encerradas. Programe a próxima rega para amanhã ($morningRange).';
      }

      if (afternoonHot) {
        nextWindowLabel = 'Evite 11h–15h · Use $primaryMethod';
      }
    }

    final morningDone = nowHour >= crop.irrigationMorningEnd;
    final morningNow = nowHour >= crop.irrigationMorningStart &&
        nowHour < crop.irrigationMorningEnd;
    final useEveningToday = morningDone &&
        crop.hasEveningIrrigationWindow &&
        nowHour < crop.irrigationEveningEnd!;

    final bestStart = useEveningToday
        ? crop.irrigationEveningStart!
        : crop.irrigationMorningStart;
    final bestEnd = useEveningToday
        ? crop.irrigationEveningEnd!
        : crop.irrigationMorningEnd;

    String? rainNotice;
    if (recentRainConfirmation != LocalRainConfirmationKind.none) {
      rainNotice =
          'Chuva registrada localmente — horário mantido para sua decisão.';
    } else if (telemetry.todayRainMm >= 4) {
      rainNotice =
          'Chuva prevista hoje (${_fmtNum(telemetry.todayRainMm)} mm) — avalie o solo antes de ligar.';
    }

    final tomorrowRainNotice = telemetry.tomorrowRainMm >= 4
        ? 'Chuva prevista (${_fmtNum(telemetry.tomorrowRainMm)} mm)'
        : null;

    final periods = [
      IrrigationPeriodEvaluation(
        id: 'irr-morning',
        periodLabel: 'Manhã',
        timeRange: morningRange,
        status: morningNow
            ? AdvisoryTemporalStatus.inProgress
            : (morningDone
                ? AdvisoryTemporalStatus.missed
                : AdvisoryTemporalStatus.available),
        statusLabel: morningNow ? 'Agora' : (morningDone ? 'Passou' : 'Ideal'),
        conditionSummary: '${telemetry.lowTempC + 2}°C',
        isRecommendedTarget: !useEveningToday,
      ),
      IrrigationPeriodEvaluation(
        id: 'irr-evening',
        periodLabel: 'Fim tarde',
        timeRange: crop.hasEveningIrrigationWindow ? eveningRange : '—',
        status: crop.hasEveningIrrigationWindow
            ? (useEveningToday
                ? AdvisoryTemporalStatus.nextWindow
                : AdvisoryTemporalStatus.available)
            : AdvisoryTemporalStatus.missed,
        statusLabel: crop.hasEveningIrrigationWindow ? 'Alternativo' : '—',
        conditionSummary:
            '${((telemetry.highTempC + telemetry.lowTempC) / 2).round()}°C',
        isRecommendedTarget: useEveningToday,
        isNextBackup: crop.hasEveningIrrigationWindow,
      ),
      IrrigationPeriodEvaluation(
        id: 'irr-tomorrow',
        periodLabel: 'Amanhã',
        timeRange: morningRange,
        status: AdvisoryTemporalStatus.nextWindow,
        statusLabel: 'Amanhã',
        conditionSummary: '${telemetry.lowTempC}°C',
        isRecommendedTarget: false,
        isNextBackup: true,
      ),
    ];

    // Avaliacao dia a dia para os 7 dias da semana (com Hoje como padrao).
    // Nao destaca "melhor dia": mostra sempre Hoje primeiro e permite consultar
    // as melhores horas de cada outro dia ao tocar no seletor.
    final todayWeekday = now.weekday % 7; // 0 = Dom
    final matrix = ensureHourlyMatrix(telemetry, nowLocal: now);
    final irrigationDays = <EvaluatedIrrigationDay>[
      EvaluatedIrrigationDay(
        dayOffset: 0,
        dayLabel: 'Hoje',
        bestWindowRange: _formatHourRange(bestStart, bestEnd),
        startHour: bestStart,
        endHour: bestEnd,
        status: status,
        statusLabel: statusLabel,
        headline: headline,
        plainReason: plainReason,
        waterDemandMmDay: waterDemandMmDay,
        rainMm: telemetry.todayRainMm,
        rainProbPct: telemetry.daily.isNotEmpty
            ? telemetry.daily.first.rainProbPct
            : (telemetry.todayRainMm >= 4 ? 65 : 20),
        rainNotice: rainNotice,
      ),
    ];

    var rollingSoilPct = soilPct.toDouble();
    for (var dayOffset = 1; dayOffset < 7; dayOffset++) {
      final dayRef = dayOffset < telemetry.daily.length
          ? telemetry.daily[dayOffset]
          : null;
      final dayLabel = _weekdaysPt[(todayWeekday + dayOffset) % 7];
      final dayRainMm = dayRef?.rainSumMm ??
          (dayOffset == 1 ? telemetry.tomorrowRainMm : 0.0);
      final dayRainProb = dayRef?.rainProbPct ?? (dayRainMm >= 4 ? 60 : 20);
      final dayMaxT = (dayRef?.maxTempC ?? telemetry.highTempC).toDouble();
      final dayMinT = (dayRef?.minTempC ?? telemetry.lowTempC).toDouble();
      final tempScale = ((dayMaxT - dayMinT + 8) /
              math.max(6.0, telemetry.highTempC - telemetry.lowTempC + 8))
          .clamp(0.75, 1.35);
      final dayDemand =
          ((waterDemandMmDay * tempScale) * 10).round() / 10;

      // Atualiza balanco hidrico simples de solo entre dias
      rollingSoilPct = (rollingSoilPct + dayRainMm * 2.2 - dayDemand * 2.4)
          .clamp(22.0, 92.0);

      final daySlots = matrix
          .where((s) => s.dayOffset == dayOffset)
          .toList(growable: false);
      final morningRainMm = daySlots
          .where(
            (s) =>
                s.hour24 >= crop.irrigationMorningStart.floor() &&
                s.hour24 <= crop.irrigationMorningEnd.ceil(),
          )
          .fold<double>(0.0, (acc, s) => acc + s.rainMm);
      final eveningRainMm = crop.hasEveningIrrigationWindow
          ? daySlots
              .where(
                (s) =>
                    s.hour24 >= crop.irrigationEveningStart!.floor() &&
                    s.hour24 <= crop.irrigationEveningEnd!.ceil(),
              )
              .fold<double>(0.0, (acc, s) => acc + s.rainMm)
          : 99.0;

      final holdDay = dayRainMm >= 12.0 ||
          (dayRainMm >= 7.0 && dayRainProb >= 70) ||
          (sensitiveWaterlog && rollingSoilPct >= 68);

      final useEvening = !holdDay &&
          !crop.irrigationPreferMorningOnly &&
          crop.hasEveningIrrigationWindow &&
          morningRainMm >= 2.0 &&
          eveningRainMm < 1.5;

      final dayStart = useEvening
          ? crop.irrigationEveningStart!
          : crop.irrigationMorningStart;
      final dayEnd = useEvening
          ? crop.irrigationEveningEnd!
          : crop.irrigationMorningEnd;
      final dayRange = _formatHourRange(dayStart, dayEnd);

      final AdvisoryTemporalStatus dayStatus;
      final String dayStatusLabel;
      final String dayHeadline;
      final String dayReason;
      if (holdDay) {
        dayStatus = AdvisoryTemporalStatus.unfavorable;
        dayStatusLabel = 'Segurar rega';
        dayHeadline = '$dayLabel · Não precisa irrigar';
        dayReason = dayRainMm >= 7.0
            ? 'Chuva prevista de ${_fmtNum(dayRainMm)} mm ($dayRainProb%) cobre a demanda de ${crop.name} (~${_fmtNum(dayDemand)} mm).'
            : 'Solo tende a seguir úmido após a chuva anterior. Avalie antes de ligar a irrigação.';
      } else if (useEvening) {
        dayStatus = AdvisoryTemporalStatus.nextWindow;
        dayStatusLabel = 'Fim da tarde';
        dayHeadline = '$dayLabel · $dayRange';
        dayReason =
            'Previsão de chuva na manhã de $dayLabel — melhor horário deslocado para $dayRange (demanda ~${_fmtNum(dayDemand)} mm).';
      } else {
        dayStatus = AdvisoryTemporalStatus.available;
        dayStatusLabel = 'Horário ideal';
        dayHeadline = '$dayLabel · $dayRange';
        dayReason =
            'Melhor janela de $dayLabel pela manhã ($dayRange) por ${primaryMethod.toLowerCase()}, reduzindo evaporação (demanda ~${_fmtNum(dayDemand)} mm).';
      }

      final dayRainNotice = dayRainMm >= 4.0
          ? 'Chuva prevista em $dayLabel (${_fmtNum(dayRainMm)} mm · $dayRainProb%) — avalie o solo antes de ligar.'
          : null;

      irrigationDays.add(
        EvaluatedIrrigationDay(
          dayOffset: dayOffset,
          dayLabel: dayLabel,
          bestWindowRange: dayRange,
          startHour: dayStart,
          endHour: dayEnd,
          status: dayStatus,
          statusLabel: dayStatusLabel,
          headline: dayHeadline,
          plainReason: dayReason,
          waterDemandMmDay: dayDemand,
          rainMm: dayRainMm,
          rainProbPct: dayRainProb,
          rainNotice: dayRainNotice,
        ),
      );
    }

    return IrrigationEvaluation(
      score: score,
      status: status,
      statusLabel: statusLabel,
      headline: headline,
      nextWindowLabel: nextWindowLabel,
      waterDemandMmDay: waterDemandMmDay,
      primaryMethod: primaryMethod,
      plainReason: plainReason,
      bestTimeToday: _formatHourRange(bestStart, bestEnd),
      bestStartHourToday: bestStart,
      bestEndHourToday: bestEnd,
      bestTimeTomorrow: morningRange,
      rainNotice: rainNotice,
      tomorrowRainNotice: tomorrowRainNotice,
      periods: periods,
      days: irrigationDays,
    );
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
    final waterloggingAlert = sensitiveWaterlog &&
        (telemetry.todayRainMm >= 15 || telemetry.embrapa.soilMoisturePct >= 70);
    final waterloggingText = waterloggingAlert
        ? 'Atenção: ${crop.name} não tolera solo encharcado e a umidade estimada está em ${telemetry.embrapa.soilMoisturePct}%. Confira drenagem.'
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
            'Garanta ${_fmtNum(crop.rainFreeHoursMin)} a ${_fmtNum(crop.rainFreeHoursMax)} horas sem chuva após pulverizar.',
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
    DateTime? nowLocal,
  }) {
    final resolved = knowledgeBase.resolve(cropNameOrId);
    final crop = resolved.profile;
    final irrigation = evaluateIrrigationToday(
      telemetry,
      crop,
      recentRainConfirmation: recentRainConfirmation,
      nowLocal: nowLocal,
    );
    final spraying = evaluateSprayingWeek(
      telemetry,
      crop,
      nowLocal: nowLocal,
    );
    final health = evaluateCropHealthAndAlerts(telemetry, crop);

    var overallLevel = AdvisorySeverityLevel.ok;
    if (health.thermalStatus == AdvisorySeverityLevel.urgent ||
        health.windRiskStatus == AdvisorySeverityLevel.urgent ||
        health.waterloggingAlert) {
      overallLevel = AdvisorySeverityLevel.urgent;
    } else if (health.thermalStatus == AdvisorySeverityLevel.attention ||
        health.diseaseAlertLevel == AdvisorySeverityLevel.attention ||
        spraying.currentLevel == SpraySafetyLevel.avoid) {
      overallLevel = AdvisorySeverityLevel.attention;
    }

    var overallHeadline = 'Tudo favorável para o manejo de ${crop.name} hoje.';
    if (resolved.isCustomUnknown && resolved.requestedName.trim().isNotEmpty) {
      overallHeadline =
          'Cultura "$cropNameOrId" sem ficha específica — exibindo diretrizes gerais.';
    } else if (overallLevel == AdvisorySeverityLevel.urgent) {
      overallHeadline = health.waterloggingAlert
          ? 'Cuidado com excesso de água em ${crop.name} hoje.'
          : (health.thermalStatus == AdvisorySeverityLevel.urgent
              ? 'Temperatura crítica para ${crop.name} hoje.'
              : 'Risco de vento forte em ${crop.name}.');
    } else if (spraying.currentLevel == SpraySafetyLevel.ideal) {
      overallHeadline =
          'Boa janela agora para pulverizar ${crop.name} (nota ${spraying.currentScore}/100).';
    } else if (irrigation.status == AdvisoryTemporalStatus.available ||
        irrigation.status == AdvisoryTemporalStatus.inProgress) {
      overallHeadline =
          'Melhor horário de rega para ${crop.name}: ${irrigation.headline}.';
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
