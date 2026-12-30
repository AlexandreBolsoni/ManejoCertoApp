import 'package:flutter/foundation.dart';

import '../../data/models/weather_models.dart';
import 'irrigation_level2_models.dart';

/// Nivel de sensibilidade hidrica da cultura.
enum CropSensitivityLevel { extreme, high, moderate, low }

/// Confirmação local recente enviada pelo produtor via botão "Choveu?".
enum LocalRainConfirmationKind { none, lightRain, heavyRain }

/// Contexto completo do relato local "Choveu?" filtrado por `locationId` (OS-2026-04-R1).
@immutable
class LocalRainReportContext {
  const LocalRainReportContext({
    this.kind = LocalRainConfirmationKind.none,
    this.volumeMm,
    this.measuredAtUtc,
    this.locationId,
  });

  final LocalRainConfirmationKind kind;
  final double? volumeMm;
  final DateTime? measuredAtUtc;
  final String? locationId;

  bool get hasRain => kind != LocalRainConfirmationKind.none;
}

/// Status operacional de uma avaliacao temporal.
enum AdvisoryTemporalStatus {
  available,
  inProgress,
  missed,
  nextWindow,
  unfavorable,
  indeterminate,
}

/// Nivel de avaliacao para pulverizacao horaria.
enum SpraySafetyLevel { ideal, caution, avoid, indeterminate }

/// Os 3 estados explicitos de seguranca exigidos pela auditoria `EC-2026-01` §8.7.
enum SprayDecisionState {
  /// Atende aos criterios meteorologicos configurados (nunca garantia absoluta).
  favorableWithinCriteria('Favorável nos critérios'),

  /// Violacao documentada de limite (chuva, vento/rajada, ΔT, temp/UR ou alerta).
  unfavorable('Desfavorável'),

  /// Dados ausentes, antigos (> 12h), nulos ou divergencia extrema sem consenso.
  indeterminate('Indeterminado');

  const SprayDecisionState(this.labelPt);
  final String labelPt;
}

/// Parametros configuraveis dos motores (sem constantes ocultas — `EC-2026-01`).
@immutable
class AgronomyRuleConfig {
  const AgronomyRuleConfig({
    this.sprayMinWindowHours = 2,
    this.sprayMaxWindowHours = 4,
    this.sprayGustCautionKmh = 15.0,
    this.sprayGustVetoKmh = 18.0,
    this.sprayDeltaTMinC = 2.0,
    this.sprayDeltaTMaxIdealC = 8.0,
    this.sprayDeltaTVetoC = 10.0,
    this.irrigationMorningBlockStart = 4,
    this.irrigationMorningBlockEnd = 10,
    this.irrigationEveningBlockStart = 16,
    this.irrigationEveningBlockEnd = 22,
    this.irrigationDripNightEnd = 23,
  });

  final int sprayMinWindowHours;
  final int sprayMaxWindowHours;
  final double sprayGustCautionKmh;
  final double sprayGustVetoKmh;
  final double sprayDeltaTMinC;
  final double sprayDeltaTMaxIdealC;
  final double sprayDeltaTVetoC;
  final int irrigationMorningBlockStart;
  final int irrigationMorningBlockEnd;
  final int irrigationEveningBlockStart;
  final int irrigationEveningBlockEnd;
  final int irrigationDripNightEnd;
}

/// Triagem auxiliar de possivel inversao termica (`EC-2026-01` §8.4).
/// NUNCA apresentada como prova fisica confirmada de inversao local.
@immutable
class ThermalInversionScreening {
  const ThermalInversionScreening({
    this.possibleRisk = false,
    this.summary = '',
    this.temp80mDeltaC,
    this.hasUpperAirData = false,
  });

  final bool possibleRisk;
  final String summary;
  final double? temp80mDeltaC;
  final bool hasUpperAirData;
}

/// Uma oportunidade operacional de irrigacao (manha ou fim de tarde/noite).
/// 2 janelas = 2 oportunidades alternativas para a mesma rega do dia (nunca dobrar lamina).
@immutable
class IrrigationWindowOption {
  const IrrigationWindowOption({
    required this.periodLabel,
    required this.timeRange,
    required this.startHour,
    required this.endHour,
    required this.score,
    required this.status,
    required this.statusLabel,
    required this.avgWindKmh,
    required this.avgVpdKpa,
    this.isAlternative = false,
  });

  final String periodLabel;
  final String timeRange;
  final double startHour;
  final double endHour;
  final int score;
  final AdvisoryTemporalStatus status;
  final String statusLabel;
  final double avgWindKmh;
  final double avgVpdKpa;
  final bool isAlternative;
}

/// Nivel global de diagnostico / alerta agronomico.
enum AdvisorySeverityLevel { ok, attention, urgent }

@immutable
class CropSourceCitation {
  const CropSourceCitation({required this.title, required this.url});

  final String title;
  final String url;
}

@immutable
class CropDiseaseGuideItem {
  const CropDiseaseGuideItem({
    required this.name,
    required this.summary,
    required this.favoredByHumid,
    required this.favoredByDry,
    required this.favoredByHeat,
    required this.favoredByCold,
  });

  final String name;
  final String summary;
  final bool favoredByHumid;
  final bool favoredByDry;
  final bool favoredByHeat;
  final bool favoredByCold;
}

@immutable
class CropNormalizedProfile {
  const CropNormalizedProfile({
    required this.id,
    required this.name,
    required this.scientificName,
    required this.category,
    required this.idealTempMinC,
    required this.idealTempMaxC,
    required this.criticalTempMinC,
    required this.criticalTempMaxC,
    required this.idealHumidityMinPct,
    required this.idealHumidityMaxPct,
    required this.kcInitial,
    required this.kcPeak,
    required this.waterNeedsDailyNote,
    required this.bestIrrigationWindowText,
    required this.irrigationReasonSimple,
    required this.irrigationPreferMorningOnly,
    required this.irrigationMorningStart,
    required this.irrigationMorningEnd,
    required this.irrigationEveningStart,
    required this.irrigationEveningEnd,
    required this.irrigationMethods,
    required this.droughtSensitivity,
    required this.droughtSensitivityNote,
    required this.waterloggingSensitivity,
    required this.waterloggingSensitivityNote,
    required this.criticalWaterPhases,
    required this.bestSprayWindowText,
    required this.sprayReasonSimple,
    required this.sprayMorningStart,
    required this.sprayMorningEnd,
    required this.sprayEveningStart,
    required this.sprayEveningEnd,
    required this.sprayTempMinC,
    required this.sprayTempMaxC,
    required this.sprayHumidityMinPct,
    required this.sprayHumidityMaxPct,
    required this.sprayWindMinKmh,
    required this.sprayWindMaxKmh,
    required this.deltaTMinC,
    required this.deltaTMaxC,
    required this.rainFreeHoursMin,
    required this.rainFreeHoursMax,
    required this.criticalWindKmh,
    required this.frostNote,
    required this.heatStressNote,
    required this.heavyRainNote,
    required this.cycleSummary,
    required this.diseases,
    required this.sources,
  });

  final String id;
  final String name;
  final String scientificName;
  final String category;
  final double idealTempMinC;
  final double idealTempMaxC;
  final double criticalTempMinC;
  final double criticalTempMaxC;
  final double idealHumidityMinPct;
  final double idealHumidityMaxPct;
  final double kcInitial;
  final double kcPeak;
  final String waterNeedsDailyNote;
  final String bestIrrigationWindowText;
  final String irrigationReasonSimple;
  final bool irrigationPreferMorningOnly;
  final double irrigationMorningStart;
  final double irrigationMorningEnd;
  final double? irrigationEveningStart;
  final double? irrigationEveningEnd;
  final List<String> irrigationMethods;
  final CropSensitivityLevel droughtSensitivity;
  final String droughtSensitivityNote;
  final CropSensitivityLevel waterloggingSensitivity;
  final String waterloggingSensitivityNote;
  final List<String> criticalWaterPhases;
  final String bestSprayWindowText;
  final String sprayReasonSimple;
  final double sprayMorningStart;
  final double sprayMorningEnd;
  final double sprayEveningStart;
  final double sprayEveningEnd;
  final double sprayTempMinC;
  final double sprayTempMaxC;
  final double sprayHumidityMinPct;
  final double sprayHumidityMaxPct;
  final double sprayWindMinKmh;
  final double sprayWindMaxKmh;
  final double deltaTMinC;
  final double deltaTMaxC;
  final double rainFreeHoursMin;
  final double rainFreeHoursMax;
  final double criticalWindKmh;
  final String frostNote;
  final String heatStressNote;
  final String heavyRainNote;
  final String cycleSummary;
  final List<CropDiseaseGuideItem> diseases;
  final List<CropSourceCitation> sources;

  bool get hasEveningIrrigationWindow =>
      irrigationEveningStart != null && irrigationEveningEnd != null;
}

/// Resultado explicito da resolucao de cultura (impede fallback silencioso).
@immutable
class CropResolutionResult {
  const CropResolutionResult({
    required this.requestedName,
    required this.profile,
    required this.isMatched,
    required this.isLivestock,
  });

  final String requestedName;
  final CropNormalizedProfile profile;

  /// `false` quando a cultura digitada nao correspondeu a nenhuma das 46 fichas.
  final bool isMatched;
  final bool isLivestock;

  bool get isCustomUnknown => !isMatched && !isLivestock;
}

@immutable
class SprayHourEvaluation {
  const SprayHourEvaluation({
    required this.score,
    required this.level,
    required this.statusLabel,
    required this.shortReason,
    required this.detailedReason,
    required this.deltaTStullC,
  });

  final int score;
  final SpraySafetyLevel level;
  final String statusLabel;
  final String shortReason;
  final String detailedReason;
  final double deltaTStullC;
}

@immutable
class EvaluatedSprayDay {
  const EvaluatedSprayDay({
    required this.dayOffset,
    required this.dayLabel,
    required this.bestWindowRange,
    required this.startHour,
    required this.endHour,
    required this.hasWindow,
    required this.score,
    required this.status,
    required this.statusLabel,
    required this.conditionSummary,
    required this.plainReason,
    required this.windKmh,
    required this.deltaTStullC,
    required this.rainFreeHours,
    required this.isBest,
    required this.isNext,
    this.decisionState = SprayDecisionState.unfavorable,
    this.headline = '',
    this.passedWindowRange,
    this.isTodayWindowPassed = false,
    this.windGustKmh,
    this.windDirectionDeg,
    this.windCardinal = '',
    this.tempC = 0,
    this.humidityPct = 0,
    this.actualRainFreeHours,
    this.rainFreeLabel = '',
    this.inversionScreening = const ThermalInversionScreening(),
    this.activeAlertBlockReason,
    this.hasModelDivergence = false,
  });

  final int dayOffset;
  final String dayLabel;
  final String bestWindowRange;
  final int startHour;
  final int endHour;
  final bool hasWindow;
  final int score;
  final AdvisoryTemporalStatus status;
  final String statusLabel;
  final String conditionSummary;
  final String plainReason;
  final double windKmh;
  final double deltaTStullC;
  final int rainFreeHours;
  final bool isBest;
  final bool isNext;
  final SprayDecisionState decisionState;
  final String headline;
  final String? passedWindowRange;
  final bool isTodayWindowPassed;
  final double? windGustKmh;
  final int? windDirectionDeg;
  final String windCardinal;
  final double tempC;
  final int humidityPct;
  final int? actualRainFreeHours;
  final String rainFreeLabel;
  final ThermalInversionScreening inversionScreening;
  final String? activeAlertBlockReason;
  final bool hasModelDivergence;

  EvaluatedSprayDay copyWith({bool? isBest, bool? isNext}) {
    return EvaluatedSprayDay(
      dayOffset: dayOffset,
      dayLabel: dayLabel,
      bestWindowRange: bestWindowRange,
      startHour: startHour,
      endHour: endHour,
      hasWindow: hasWindow,
      score: score,
      status: status,
      statusLabel: statusLabel,
      conditionSummary: conditionSummary,
      plainReason: plainReason,
      windKmh: windKmh,
      deltaTStullC: deltaTStullC,
      rainFreeHours: rainFreeHours,
      isBest: isBest ?? this.isBest,
      isNext: isNext ?? this.isNext,
      decisionState: decisionState,
      headline: headline,
      passedWindowRange: passedWindowRange,
      isTodayWindowPassed: isTodayWindowPassed,
      windGustKmh: windGustKmh,
      windDirectionDeg: windDirectionDeg,
      windCardinal: windCardinal,
      tempC: tempC,
      humidityPct: humidityPct,
      actualRainFreeHours: actualRainFreeHours,
      rainFreeLabel: rainFreeLabel,
      inversionScreening: inversionScreening,
      activeAlertBlockReason: activeAlertBlockReason,
      hasModelDivergence: hasModelDivergence,
    );
  }
}

@immutable
class IrrigationPeriodEvaluation {
  const IrrigationPeriodEvaluation({
    required this.id,
    required this.periodLabel,
    required this.timeRange,
    required this.status,
    required this.statusLabel,
    required this.conditionSummary,
    required this.isRecommendedTarget,
    this.isNextBackup = false,
  });

  final String id;
  final String periodLabel;
  final String timeRange;
  final AdvisoryTemporalStatus status;
  final String statusLabel;
  final String conditionSummary;
  final bool isRecommendedTarget;
  final bool isNextBackup;
}

@immutable
class EvaluatedIrrigationDay {
  const EvaluatedIrrigationDay({
    required this.dayOffset,
    required this.dayLabel,
    required this.bestWindowRange,
    required this.startHour,
    required this.endHour,
    required this.status,
    required this.statusLabel,
    required this.headline,
    required this.plainReason,
    required this.waterDemandMmDay,
    required this.rainMm,
    required this.rainProbPct,
    this.rainNotice,
    this.windows = const [],
    this.passedWindowRange,
    this.demandStageSummary = '',
    this.windKmh = 0,
    this.windGustKmh,
    this.vpdKpa = 0,
    this.et0Mm = 0,
    this.rainRangeLabel,
    this.operationalAlertNotice,
    this.isIndeterminate = false,
  });

  final int dayOffset;
  final String dayLabel;
  final String bestWindowRange;
  final double startHour;
  final double endHour;
  final AdvisoryTemporalStatus status;
  final String statusLabel;
  final String headline;
  final String plainReason;
  final double waterDemandMmDay;
  final double rainMm;
  final int? rainProbPct;
  final String? rainNotice;
  final List<IrrigationWindowOption> windows;
  final String? passedWindowRange;
  final String demandStageSummary;
  final double windKmh;
  final double? windGustKmh;
  final double vpdKpa;
  final double et0Mm;
  final String? rainRangeLabel;
  final String? operationalAlertNotice;
  final bool isIndeterminate;
}

@immutable
class IrrigationEvaluation {
  const IrrigationEvaluation({
    required this.score,
    required this.status,
    required this.statusLabel,
    required this.headline,
    required this.nextWindowLabel,
    required this.waterDemandMmDay,
    required this.primaryMethod,
    required this.plainReason,
    required this.bestTimeToday,
    required this.bestStartHourToday,
    required this.bestEndHourToday,
    required this.bestTimeTomorrow,
    required this.periods,
    this.days = const [],
    this.rainNotice,
    this.tomorrowRainNotice,
    this.kcReferenceUsed = 1.0,
    this.dataQuality = WeatherDataQualityState.partialSources,
    this.consensusSummary = '',
    this.isIndeterminate = false,
    this.level2Balance,
  });

  final int score;
  final AdvisoryTemporalStatus status;
  final String statusLabel;
  final String headline;
  final String nextWindowLabel;
  final double waterDemandMmDay;
  final String primaryMethod;
  final String plainReason;
  final String bestTimeToday;
  final double bestStartHourToday;
  final double bestEndHourToday;
  final String bestTimeTomorrow;
  final String? rainNotice;
  final String? tomorrowRainNotice;
  final List<IrrigationPeriodEvaluation> periods;
  final List<EvaluatedIrrigationDay> days;
  final double kcReferenceUsed;
  final WeatherDataQualityState dataQuality;
  final String consensusSummary;
  final bool isIndeterminate;
  final Fao56WaterBalanceSummary? level2Balance;

  bool get isLevel2Active => level2Balance != null;
}

@immutable
class SprayingEvaluation {
  const SprayingEvaluation({
    required this.currentScore,
    required this.currentLevel,
    required this.bestWeekDayHeadline,
    required this.bestWeekScore,
    required this.nextWindowLabel,
    required this.statusLabel,
    required this.temporalStatus,
    required this.deltaTNowStullC,
    required this.plainReason,
    required this.days,
    this.decisionState = SprayDecisionState.unfavorable,
    this.bestDayIndex = -1,
    this.bestDayLabel = '',
    this.bestDayWindowRange = '',
    this.dataQuality = WeatherDataQualityState.partialSources,
    this.consensusSummary = '',
    this.bulaDisclaimer =
        'Orientação meteorológica de apoio — confira sempre as condições no campo e a bula do produto.',
  });

  final int currentScore;
  final SpraySafetyLevel currentLevel;
  final String bestWeekDayHeadline;
  final int bestWeekScore;
  final String nextWindowLabel;
  final String statusLabel;
  final AdvisoryTemporalStatus temporalStatus;
  final double deltaTNowStullC;
  final String plainReason;
  final List<EvaluatedSprayDay> days;
  final SprayDecisionState decisionState;
  final int bestDayIndex;
  final String bestDayLabel;
  final String bestDayWindowRange;
  final WeatherDataQualityState dataQuality;
  final String consensusSummary;
  final String bulaDisclaimer;
}

@immutable
class PracticalAgronomyTip {
  const PracticalAgronomyTip({required this.title, required this.text});

  final String title;
  final String text;
}

@immutable
class CropHealthDiagnosis {
  const CropHealthDiagnosis({
    required this.thermalStatus,
    required this.thermalBadge,
    required this.thermalPlainText,
    required this.windRiskStatus,
    required this.windRiskText,
    required this.waterloggingAlert,
    required this.waterloggingText,
    required this.diseaseAlertLevel,
    required this.activeDiseases,
    required this.diseasePlainAdvice,
    required this.practicalTips,
  });

  final AdvisorySeverityLevel thermalStatus;
  final String thermalBadge;
  final String thermalPlainText;
  final AdvisorySeverityLevel windRiskStatus;
  final String windRiskText;
  final bool waterloggingAlert;
  final String waterloggingText;
  final AdvisorySeverityLevel diseaseAlertLevel;
  final List<CropDiseaseGuideItem> activeDiseases;
  final String diseasePlainAdvice;
  final List<PracticalAgronomyTip> practicalTips;
}

@immutable
class CropAdvisoryDigest {
  const CropAdvisoryDigest({
    required this.crop,
    required this.isCustomFallback,
    required this.requestedCropName,
    required this.irrigation,
    required this.spraying,
    required this.health,
    required this.overallHeadline,
    required this.overallLevel,
  });

  final CropNormalizedProfile crop;
  final bool isCustomFallback;
  final String requestedCropName;
  final IrrigationEvaluation irrigation;
  final SprayingEvaluation spraying;
  final CropHealthDiagnosis health;
  final String overallHeadline;
  final AdvisorySeverityLevel overallLevel;
}
