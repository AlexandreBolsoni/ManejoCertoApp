import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../utils/input_sanitizer.dart';
import 'crop_models.dart';

/// Sistema de irrigacao real da propriedade (eficiencia FAO-56 / Embrapa).
enum IrrigationSystemType {
  drip(
    'drip',
    'Gotejamento',
    efficiency: 0.90,
    wetsFoliage: false,
    windSensitive: false,
  ),
  microSprinkler(
    'micro_sprinkler',
    'Microaspersão',
    efficiency: 0.85,
    wetsFoliage: false,
    windSensitive: false,
  ),
  centerPivot(
    'center_pivot',
    'Pivô central',
    efficiency: 0.82,
    wetsFoliage: true,
    windSensitive: true,
  ),
  conventionalSprinkler(
    'sprinkler',
    'Aspersão convencional',
    efficiency: 0.75,
    wetsFoliage: true,
    windSensitive: true,
  ),
  furrow(
    'furrow',
    'Sulco / Gravidade',
    efficiency: 0.60,
    wetsFoliage: false,
    windSensitive: false,
  );

  const IrrigationSystemType(
    this.wireValue,
    this.labelPt, {
    required this.efficiency,
    required this.wetsFoliage,
    required this.windSensitive,
  });

  final String wireValue;
  final String labelPt;
  final double efficiency;
  final bool wetsFoliage;
  final bool windSensitive;

  int get efficiencyPct => (efficiency * 100).round();

  static IrrigationSystemType fromWire(Object? raw) {
    return IrrigationSystemType.values.firstWhere(
      (e) => e.wireValue == raw,
      orElse: () => IrrigationSystemType.drip,
    );
  }
}

/// Estagio fenologico atual da lavoura (seleciona Kc real — FAO-56).
enum CropPhenologicalStage {
  initial('initial', 'Inicial / Implantação', shortLabel: 'Inicial'),
  vegetative('vegetative', 'Desenvolvimento vegetativo', shortLabel: 'Vegetativo'),
  floweringFruiting('flowering', 'Floração / Enchimento', shortLabel: 'Pico'),
  maturation('maturation', 'Maturação / Final', shortLabel: 'Maturação');

  const CropPhenologicalStage(
    this.wireValue,
    this.labelPt, {
    required this.shortLabel,
  });

  final String wireValue;
  final String labelPt;
  final String shortLabel;

  static CropPhenologicalStage fromWire(Object? raw) {
    return CropPhenologicalStage.values.firstWhere(
      (e) => e.wireValue == raw,
      orElse: () => CropPhenologicalStage.floweringFruiting,
    );
  }
}

/// Classe de textura do solo com parametros hidraulicos FAO-56 (Tabela 19, Allen et al. 1998).
/// Valores de referencia tipicos em mm de agua disponivel por metro de profundidade (AWC).
enum SoilTextureClass {
  sandy(
    'sandy',
    'Arenoso',
    awcMmPerM: 70.0,
    effectiveRainFactor: 0.85,
    descriptionPt: 'Baixa retenção (~70 mm/m), seca mais rápido',
  ),
  medium(
    'medium',
    'Médio / Franco',
    awcMmPerM: 140.0,
    effectiveRainFactor: 0.80,
    descriptionPt: 'Retenção equilibrada (~140 mm/m)',
  ),
  clay(
    'clay',
    'Argiloso / Latossolo',
    awcMmPerM: 160.0,
    effectiveRainFactor: 0.72,
    descriptionPt: 'Alta retenção (~160 mm/m), atenção à drenagem',
  );

  const SoilTextureClass(
    this.wireValue,
    this.labelPt, {
    required this.awcMmPerM,
    required this.effectiveRainFactor,
    required this.descriptionPt,
  });

  final String wireValue;
  final String labelPt;

  /// Agua total disponivel por metro de solo: 1000 * (theta_FC - theta_PWP).
  final double awcMmPerM;

  /// Fator empirico de precipitacao efetiva em chuvas leves/moderadas.
  final double effectiveRainFactor;
  final String descriptionPt;

  static SoilTextureClass fromWire(Object? raw) {
    return SoilTextureClass.values.firstWhere(
      (e) => e.wireValue == raw,
      orElse: () => SoilTextureClass.medium,
    );
  }
}

/// Perfil agronomico opcional por talhao/localizacao para **Irrigacao Nivel 2 (FAO-56)**.
@immutable
class IrrigationFieldProfile {
  const IrrigationFieldProfile({
    required this.locationId,
    required this.systemType,
    required this.stage,
    required this.soilTexture,
    required this.rootDepthCm,
    required this.updatedAtUtc,
    this.isEnabled = true,
  });

  factory IrrigationFieldProfile.defaultForLocation(String locationId) {
    return IrrigationFieldProfile(
      locationId: locationId,
      systemType: IrrigationSystemType.drip,
      stage: CropPhenologicalStage.floweringFruiting,
      soilTexture: SoilTextureClass.medium,
      rootDepthCm: 40,
      updatedAtUtc: DateTime.now().toUtc(),
      isEnabled: true,
    );
  }

  static IrrigationFieldProfile? tryFromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    final locId = (json['locationId'] ?? '').toString().trim();
    if (locId.isEmpty) return null;
    return IrrigationFieldProfile(
      locationId: locId,
      systemType: IrrigationSystemType.fromWire(json['systemType']),
      stage: CropPhenologicalStage.fromWire(json['stage']),
      soilTexture: SoilTextureClass.fromWire(json['soilTexture']),
      rootDepthCm: (InputSanitizer.parseInt(json['rootDepthCm']) ?? 40).clamp(15, 150),
      updatedAtUtc: json['updatedAtIso'] is String
          ? (DateTime.tryParse(json['updatedAtIso'] as String)?.toUtc() ??
              DateTime.now().toUtc())
          : DateTime.now().toUtc(),
      isEnabled: json['isEnabled'] != false,
    );
  }

  final String locationId;
  final IrrigationSystemType systemType;
  final CropPhenologicalStage stage;
  final SoilTextureClass soilTexture;
  final int rootDepthCm;
  final DateTime updatedAtUtc;
  final bool isEnabled;

  /// Total Available Water (TAW em mm) na profundidade radicular efetiva.
  double get tawMm =>
      ((soilTexture.awcMmPerM * (rootDepthCm / 100.0)) * 10).round() / 10;

  /// Fracao de deplecao permitida sem estresse (`p` FAO-56) ajustada pela sensibilidade da cultura.
  double depletionFractionFor(CropNormalizedProfile crop) {
    return switch (crop.droughtSensitivity) {
      CropSensitivityLevel.extreme => 0.35,
      CropSensitivityLevel.high => 0.40,
      CropSensitivityLevel.moderate => 0.50,
      CropSensitivityLevel.low => 0.55,
    };
  }

  /// Readily Available Water (RAW em mm) = p * TAW.
  double rawMmFor(CropNormalizedProfile crop) {
    final val = tawMm * depletionFractionFor(crop);
    return (val * 10).round() / 10;
  }

  /// Coeficiente de cultura (`Kc`) efetivo conforme estagio fenologico cadastrado.
  double kcForCrop(CropNormalizedProfile crop) {
    final kcIni = crop.kcInitial.clamp(0.30, 1.20);
    final kcPeak = math.max(kcIni, crop.kcPeak.clamp(0.45, 1.35));
    final rawKc = switch (stage) {
      CropPhenologicalStage.initial => kcIni,
      CropPhenologicalStage.vegetative => (kcIni + kcPeak) / 2.0,
      CropPhenologicalStage.floweringFruiting => kcPeak,
      CropPhenologicalStage.maturation => math.max(kcIni, kcPeak * 0.85),
    };
    return (rawKc * 100).round() / 100;
  }

  /// Estimativa conservadora de precipitacao efetiva (`P_eff`) considerando
  /// classe de solo e perda por escorrimento em chuvas intensas (> 25 mm/dia).
  double effectiveRainMm(double totalRainMm) {
    if (totalRainMm <= 0.5) return 0.0;
    final base = math.min(totalRainMm, 25.0) * soilTexture.effectiveRainFactor;
    final excess = math.max(0.0, totalRainMm - 25.0) *
        (soilTexture.effectiveRainFactor * 0.45);
    return ((base + excess) * 10).round() / 10;
  }

  Map<String, dynamic> toJson() => {
        'locationId': locationId,
        'systemType': systemType.wireValue,
        'stage': stage.wireValue,
        'soilTexture': soilTexture.wireValue,
        'rootDepthCm': rootDepthCm,
        'updatedAtIso': updatedAtUtc.toIso8601String(),
        'isEnabled': isEnabled,
      };

  IrrigationFieldProfile copyWith({
    IrrigationSystemType? systemType,
    CropPhenologicalStage? stage,
    SoilTextureClass? soilTexture,
    int? rootDepthCm,
    DateTime? updatedAtUtc,
    bool? isEnabled,
  }) {
    return IrrigationFieldProfile(
      locationId: locationId,
      systemType: systemType ?? this.systemType,
      stage: stage ?? this.stage,
      soilTexture: soilTexture ?? this.soilTexture,
      rootDepthCm: rootDepthCm ?? this.rootDepthCm,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }
}

/// Registro manual de irrigacao aplicada pelo produtor (alimenta `I_i` do balanco FAO-56).
@immutable
class IrrigationAppliedEvent {
  const IrrigationAppliedEvent({
    required this.id,
    required this.locationId,
    required this.appliedAtUtc,
    required this.grossDepthMm,
    required this.systemEfficiency,
    this.note = '',
  });

  static IrrigationAppliedEvent? tryFromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    final id = (json['id'] ?? '').toString().trim();
    final locId = (json['locationId'] ?? '').toString().trim();
    final applied = json['appliedAtIso'] is String
        ? DateTime.tryParse(json['appliedAtIso'] as String)?.toUtc()
        : null;
    final gross = InputSanitizer.parseDouble(json['grossDepthMm']);
    if (id.isEmpty || locId.isEmpty || applied == null || gross == null || gross <= 0) {
      return null;
    }
    return IrrigationAppliedEvent(
      id: id,
      locationId: locId,
      appliedAtUtc: applied,
      grossDepthMm: (gross * 10).round() / 10,
      systemEfficiency:
          (InputSanitizer.parseDouble(json['systemEfficiency']) ?? 0.85)
              .clamp(0.45, 0.98),
      note: InputSanitizer.sanitizePlainText(json['note'], maxLength: 100),
    );
  }

  final String id;
  final String locationId;
  final DateTime appliedAtUtc;
  final double grossDepthMm;
  final double systemEfficiency;
  final String note;

  /// Lamina liquida efetivamente entregue a zona radicular (`I_i = bruta * Ea`).
  double get netDepthMm => ((grossDepthMm * systemEfficiency) * 10).round() / 10;

  Map<String, dynamic> toJson() => {
        'id': id,
        'locationId': locationId,
        'appliedAtIso': appliedAtUtc.toIso8601String(),
        'grossDepthMm': grossDepthMm,
        'systemEfficiency': systemEfficiency,
        if (note.isNotEmpty) 'note': note,
      };
}

/// Nivel de necessidade hidrica estimado pelo balanco FAO-56 Nivel 2.
enum IrrigationNeedLevel {
  /// Deplecao abaixo de 50% da RAW — reserva confortavel.
  comfortable('Reserva adequada'),

  /// Deplecao entre 50% e 85% da RAW — aproximando do gatilho.
  monitor('Monitorar solo'),

  /// Deplecao >= 85% da RAW — reposicao indicada na proxima janela eficiente.
  replenishRecommended('Reposição indicada');

  const IrrigationNeedLevel(this.labelPt);
  final String labelPt;
}

/// Resumo transparente do Balanco Hidrico Simplificado FAO-56 (Nivel 2).
@immutable
class Fao56WaterBalanceSummary {
  const Fao56WaterBalanceSummary({
    required this.tawMm,
    required this.rawMm,
    required this.estimatedDepletionMm,
    required this.availableWaterPct,
    required this.needLevel,
    required this.recommendedNetDepthMm,
    required this.recommendedGrossDepthMm,
    required this.effectiveRainTodayMm,
    required this.recentIrrigationNetMm,
    required this.kcEffective,
    required this.stageLabel,
    required this.systemLabel,
    required this.soilLabel,
    required this.rootDepthCm,
    required this.efficiencyPct,
    required this.honestyNote,
    this.lastIrrigationAtUtc,
  });

  final double tawMm;
  final double rawMm;
  final double estimatedDepletionMm;
  final int availableWaterPct;
  final IrrigationNeedLevel needLevel;
  final double recommendedNetDepthMm;
  final double recommendedGrossDepthMm;
  final double effectiveRainTodayMm;
  final double recentIrrigationNetMm;
  final double kcEffective;
  final String stageLabel;
  final String systemLabel;
  final String soilLabel;
  final int rootDepthCm;
  final int efficiencyPct;
  final String honestyNote;
  final DateTime? lastIrrigationAtUtc;

  bool get needsIrrigation =>
      needLevel == IrrigationNeedLevel.replenishRecommended;
}
