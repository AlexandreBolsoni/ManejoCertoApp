import 'package:flutter/foundation.dart';

import '../../core/utils/input_sanitizer.dart';
import 'alert_models.dart';

@immutable
class ApiProviderMetadata {
  const ApiProviderMetadata({
    required this.id,
    required this.category,
    required this.name,
    required this.docsUrl,
    required this.endpointPattern,
    required this.status,
    required this.lastSyncAt,
    required this.isLiveSource,
  });

  factory ApiProviderMetadata.fromJson(Map<String, dynamic> json) {
    return ApiProviderMetadata(
      id: (json['id'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      docsUrl: (json['docsUrl'] ?? '').toString(),
      endpointPattern: (json['endpointPattern'] ?? '').toString(),
      status: (json['status'] ?? 'standby').toString(),
      lastSyncAt: (json['lastSyncAt'] ?? '').toString(),
      isLiveSource: json['isLiveSource'] == true,
    );
  }

  final String id;
  final String category;
  final String name;
  final String docsUrl;
  final String endpointPattern;
  final String status; // 'online' | 'cached' | 'standby'
  final String lastSyncAt;
  final bool isLiveSource;

  ApiProviderMetadata copyWith({String? lastSyncAt, String? status}) {
    return ApiProviderMetadata(
      id: id,
      category: category,
      name: name,
      docsUrl: docsUrl,
      endpointPattern: endpointPattern,
      status: status ?? this.status,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      isLiveSource: isLiveSource,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'name': name,
        'docsUrl': docsUrl,
        'endpointPattern': endpointPattern,
        'status': status,
        'lastSyncAt': lastSyncAt,
        'isLiveSource': isLiveSource,
      };
}

/// Estado explicito de qualidade e idade dos dados meteorologicos (OS-2026-04-R1).
enum WeatherDataQualityState {
  freshHighConsensus('fresh_high_consensus', 'Consenso alto'),
  freshHighDivergence('fresh_high_divergence', 'Divergência entre modelos'),
  partialSources('partial_sources', 'Fonte única'),
  fallbackActive('fallback_active', 'Fallback MET Norway'),
  staleWarning('stale_warning', 'Previsão desatualizada'),
  insufficientData('insufficient_data', 'Dados insuficientes');

  const WeatherDataQualityState(this.wireValue, this.labelPt);
  final String wireValue;
  final String labelPt;

  static WeatherDataQualityState fromWire(Object? raw) {
    return WeatherDataQualityState.values.firstWhere(
      (e) => e.wireValue == raw,
      orElse: () => WeatherDataQualityState.partialSources,
    );
  }
}

/// Nivel categorico de consenso entre modelos NWP (nunca probabilidade de acerto).
enum TriangulationConsensusLevel {
  high('high', 'Consenso alto'),
  moderate('moderate', 'Consenso moderado'),
  low('low', 'Divergência elevada'),
  singleSource('single_source', '1 fonte (sem cruzamento)');

  const TriangulationConsensusLevel(this.wireValue, this.labelPt);
  final String wireValue;
  final String labelPt;

  static TriangulationConsensusLevel fromWire(Object? raw) {
    return TriangulationConsensusLevel.values.firstWhere(
      (e) => e.wireValue == raw,
      orElse: () => TriangulationConsensusLevel.singleSource,
    );
  }
}

@immutable
class HourlyWeatherSlot {
  const HourlyWeatherSlot({
    required this.isoTime,
    required this.hour24,
    required this.dayOffset,
    required this.tempC,
    required this.humidityPct,
    required this.rainMm,
    required this.rainProbPct,
    required this.windKmh,
    this.weatherCode = 2,
    this.isNight = false,
    this.cloudCoverPct = 0,
    this.windGustKmh,
    this.windDirectionDeg,
    this.dewPointC,
    this.vpdKpa,
    this.et0Mm,
    this.shortwaveRadiationWm2,
    this.temp80mC,
    this.modelsCount = 1,
    this.rainModelsWetCount = 0,
    this.rainMinMm,
    this.rainMaxMm,
    this.windSpreadKmh,
    this.tempSpreadC,
    this.hasModelDivergence = false,
  });

  factory HourlyWeatherSlot.fromJson(Map<String, dynamic> json) {
    return HourlyWeatherSlot(
      isoTime: (json['isoTime'] ?? '').toString(),
      hour24: InputSanitizer.parseInt(json['hour24']) ?? 0,
      dayOffset: InputSanitizer.parseInt(json['dayOffset']) ?? 0,
      tempC: InputSanitizer.parseDouble(json['tempC']) ?? 0,
      humidityPct: InputSanitizer.parseInt(json['humidityPct']) ?? 0,
      rainMm: InputSanitizer.parseDouble(json['rainMm']) ?? 0,
      rainProbPct: InputSanitizer.parseInt(json['rainProbPct']) ?? 0,
      windKmh: InputSanitizer.parseDouble(json['windKmh']) ?? 0,
      weatherCode: InputSanitizer.parseInt(json['weatherCode']) ?? 2,
      isNight: json['isNight'] == true,
      cloudCoverPct: (InputSanitizer.parseInt(json['cloudCoverPct']) ?? 0).clamp(0, 100),
      windGustKmh: InputSanitizer.parseDouble(json['windGustKmh']),
      windDirectionDeg: InputSanitizer.parseInt(json['windDirectionDeg']),
      dewPointC: InputSanitizer.parseDouble(json['dewPointC']),
      vpdKpa: InputSanitizer.parseDouble(json['vpdKpa']),
      et0Mm: InputSanitizer.parseDouble(json['et0Mm']),
      shortwaveRadiationWm2: InputSanitizer.parseDouble(json['shortwaveRadiationWm2']),
      temp80mC: InputSanitizer.parseDouble(json['temp80mC']),
      modelsCount: (InputSanitizer.parseInt(json['modelsCount']) ?? 1).clamp(1, 6),
      rainModelsWetCount: (InputSanitizer.parseInt(json['rainModelsWetCount']) ?? 0).clamp(0, 6),
      rainMinMm: InputSanitizer.parseDouble(json['rainMinMm']),
      rainMaxMm: InputSanitizer.parseDouble(json['rainMaxMm']),
      windSpreadKmh: InputSanitizer.parseDouble(json['windSpreadKmh']),
      tempSpreadC: InputSanitizer.parseDouble(json['tempSpreadC']),
      hasModelDivergence: json['hasModelDivergence'] == true,
    );
  }

  final String isoTime;
  final int hour24;
  final int dayOffset;
  final double tempC;
  final int humidityPct;
  final double rainMm;
  final int rainProbPct;
  final double windKmh;
  final int weatherCode;
  final bool isNight;
  final int cloudCoverPct;
  final double? windGustKmh;
  final int? windDirectionDeg;
  final double? dewPointC;
  final double? vpdKpa;
  final double? et0Mm;
  final double? shortwaveRadiationWm2;
  final double? temp80mC;
  final int modelsCount;
  final int rainModelsWetCount;
  final double? rainMinMm;
  final double? rainMaxMm;
  final double? windSpreadKmh;
  final double? tempSpreadC;
  final bool hasModelDivergence;

  Map<String, dynamic> toJson() => {
        'isoTime': isoTime,
        'hour24': hour24,
        'dayOffset': dayOffset,
        'tempC': tempC,
        'humidityPct': humidityPct,
        'rainMm': rainMm,
        'rainProbPct': rainProbPct,
        'windKmh': windKmh,
        'weatherCode': weatherCode,
        'isNight': isNight,
        'cloudCoverPct': cloudCoverPct,
        if (windGustKmh != null) 'windGustKmh': windGustKmh,
        if (windDirectionDeg != null) 'windDirectionDeg': windDirectionDeg,
        if (dewPointC != null) 'dewPointC': dewPointC,
        if (vpdKpa != null) 'vpdKpa': vpdKpa,
        if (et0Mm != null) 'et0Mm': et0Mm,
        if (shortwaveRadiationWm2 != null)
          'shortwaveRadiationWm2': shortwaveRadiationWm2,
        if (temp80mC != null) 'temp80mC': temp80mC,
        'modelsCount': modelsCount,
        'rainModelsWetCount': rainModelsWetCount,
        if (rainMinMm != null) 'rainMinMm': rainMinMm,
        if (rainMaxMm != null) 'rainMaxMm': rainMaxMm,
        if (windSpreadKmh != null) 'windSpreadKmh': windSpreadKmh,
        if (tempSpreadC != null) 'tempSpreadC': tempSpreadC,
        'hasModelDivergence': hasModelDivergence,
      };
}

@immutable
class DailyForecastItem {
  const DailyForecastItem({
    required this.dateIso,
    required this.dayLabel,
    required this.iconName,
    required this.rainProbPct,
    required this.rainSumMm,
    required this.minTempC,
    required this.maxTempC,
    required this.rangeStartPct,
    required this.rangeWidthPct,
    this.currentDotPct,
    this.conditionLabel = '',
    this.cloudCoverPct = 0,
    this.windMaxKmh = 0,
  });

  factory DailyForecastItem.fromJson(Map<String, dynamic> json) {
    return DailyForecastItem(
      dateIso: (json['dateIso'] ?? '').toString(),
      dayLabel: (json['dayLabel'] ?? '').toString(),
      iconName: (json['iconName'] ?? 'cloudSun').toString(),
      rainProbPct: InputSanitizer.parseInt(json['rainProbPct']) ?? 0,
      rainSumMm: InputSanitizer.parseDouble(json['rainSumMm']) ?? 0,
      minTempC: InputSanitizer.parseInt(json['minTempC']) ?? 0,
      maxTempC: InputSanitizer.parseInt(json['maxTempC']) ?? 0,
      rangeStartPct: InputSanitizer.parseInt(json['rangeStartPct']) ?? 4,
      rangeWidthPct: InputSanitizer.parseInt(json['rangeWidthPct']) ?? 18,
      currentDotPct: InputSanitizer.parseInt(json['currentDotPct']),
      conditionLabel: (json['conditionLabel'] ?? '').toString(),
      cloudCoverPct: (InputSanitizer.parseInt(json['cloudCoverPct']) ?? 0).clamp(0, 100),
      windMaxKmh: InputSanitizer.parseDouble(json['windMaxKmh']) ?? 0,
    );
  }

  final String dateIso;
  final String dayLabel;
  final String iconName;
  final int rainProbPct;
  final double rainSumMm;
  final int minTempC;
  final int maxTempC;
  final int rangeStartPct;
  final int rangeWidthPct;
  final int? currentDotPct;
  final String conditionLabel;
  final int cloudCoverPct;
  final double windMaxKmh;

  Map<String, dynamic> toJson() => {
        'dateIso': dateIso,
        'dayLabel': dayLabel,
        'iconName': iconName,
        'rainProbPct': rainProbPct,
        'rainSumMm': rainSumMm,
        'minTempC': minTempC,
        'maxTempC': maxTempC,
        'rangeStartPct': rangeStartPct,
        'rangeWidthPct': rangeWidthPct,
        'currentDotPct': currentDotPct,
        'conditionLabel': conditionLabel,
        'cloudCoverPct': cloudCoverPct,
        'windMaxKmh': windMaxKmh,
      };
}

@immutable
class InmetStationTelemetry {
  const InmetStationTelemetry({
    required this.stationCode,
    required this.stationName,
    required this.municipality,
    required this.uf,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.temperatureC,
    required this.humidityPct,
    required this.dewPointC,
    required this.pressureHpa,
    required this.windSpeedKmh,
    required this.windGustKmh,
    required this.windDirectionDeg,
    required this.solarRadiationKj,
    required this.rainLastHourMm,
    required this.rain24hMm,
    required this.measuredAt,
  });

  factory InmetStationTelemetry.fromJson(Map<String, dynamic> json) {
    return InmetStationTelemetry(
      stationCode: (json['stationCode'] ?? '').toString(),
      stationName: (json['stationName'] ?? '').toString(),
      municipality: (json['municipality'] ?? '').toString(),
      uf: (json['uf'] ?? '').toString(),
      latitude: InputSanitizer.parseDouble(json['latitude']) ?? 0,
      longitude: InputSanitizer.parseDouble(json['longitude']) ?? 0,
      distanceKm: InputSanitizer.parseDouble(json['distanceKm']) ?? 0,
      temperatureC: InputSanitizer.parseDouble(json['temperatureC']) ?? 0,
      humidityPct: InputSanitizer.parseInt(json['humidityPct']) ?? 0,
      dewPointC: InputSanitizer.parseDouble(json['dewPointC']) ?? 0,
      pressureHpa: InputSanitizer.parseInt(json['pressureHpa']) ?? 1013,
      windSpeedKmh: InputSanitizer.parseDouble(json['windSpeedKmh']) ?? 0,
      windGustKmh: InputSanitizer.parseDouble(json['windGustKmh']) ?? 0,
      windDirectionDeg: InputSanitizer.parseInt(json['windDirectionDeg']) ?? 0,
      solarRadiationKj: InputSanitizer.parseDouble(json['solarRadiationKj']) ?? 0,
      rainLastHourMm: InputSanitizer.parseDouble(json['rainLastHourMm']) ?? 0,
      rain24hMm: InputSanitizer.parseDouble(json['rain24hMm']) ?? 0,
      measuredAt: (json['measuredAt'] ?? '').toString(),
    );
  }

  final String stationCode;
  final String stationName;
  final String municipality;
  final String uf;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final double temperatureC;
  final int humidityPct;
  final double dewPointC;
  final int pressureHpa;
  final double windSpeedKmh;
  final double windGustKmh;
  final int windDirectionDeg;
  final double solarRadiationKj;
  final double rainLastHourMm;
  final double rain24hMm;
  final String measuredAt;

  InmetStationTelemetry copyWith({
    double? distanceKm,
    double? temperatureC,
    int? humidityPct,
    double? dewPointC,
    int? pressureHpa,
    double? windSpeedKmh,
    String? measuredAt,
  }) {
    return InmetStationTelemetry(
      stationCode: stationCode,
      stationName: stationName,
      municipality: municipality,
      uf: uf,
      latitude: latitude,
      longitude: longitude,
      distanceKm: distanceKm ?? this.distanceKm,
      temperatureC: temperatureC ?? this.temperatureC,
      humidityPct: humidityPct ?? this.humidityPct,
      dewPointC: dewPointC ?? this.dewPointC,
      pressureHpa: pressureHpa ?? this.pressureHpa,
      windSpeedKmh: windSpeedKmh ?? this.windSpeedKmh,
      windGustKmh: windGustKmh,
      windDirectionDeg: windDirectionDeg,
      solarRadiationKj: solarRadiationKj,
      rainLastHourMm: rainLastHourMm,
      rain24hMm: rain24hMm,
      measuredAt: measuredAt ?? this.measuredAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'stationCode': stationCode,
        'stationName': stationName,
        'municipality': municipality,
        'uf': uf,
        'latitude': latitude,
        'longitude': longitude,
        'distanceKm': distanceKm,
        'temperatureC': temperatureC,
        'humidityPct': humidityPct,
        'dewPointC': dewPointC,
        'pressureHpa': pressureHpa,
        'windSpeedKmh': windSpeedKmh,
        'windGustKmh': windGustKmh,
        'windDirectionDeg': windDirectionDeg,
        'solarRadiationKj': solarRadiationKj,
        'rainLastHourMm': rainLastHourMm,
        'rain24hMm': rain24hMm,
        'measuredAt': measuredAt,
      };
}

@immutable
class AnaHydroStationTelemetry {
  const AnaHydroStationTelemetry({
    required this.stationCode,
    required this.stationName,
    required this.riverName,
    required this.basinName,
    required this.municipality,
    required this.uf,
    required this.riverLevelCm,
    required this.alertLevelCm,
    required this.flowRateM3s,
    required this.accumulatedRain24hMm,
    required this.accumulatedRain72hMm,
    required this.hydroStatus,
    required this.measuredAt,
  });

  factory AnaHydroStationTelemetry.fromJson(Map<String, dynamic> json) {
    return AnaHydroStationTelemetry(
      stationCode: (json['stationCode'] ?? '').toString(),
      stationName: (json['stationName'] ?? '').toString(),
      riverName: (json['riverName'] ?? '').toString(),
      basinName: (json['basinName'] ?? '').toString(),
      municipality: (json['municipality'] ?? '').toString(),
      uf: (json['uf'] ?? '').toString(),
      riverLevelCm: InputSanitizer.parseInt(json['riverLevelCm']) ?? 0,
      alertLevelCm: InputSanitizer.parseInt(json['alertLevelCm']) ?? 0,
      flowRateM3s: InputSanitizer.parseDouble(json['flowRateM3s']) ?? 0,
      accumulatedRain24hMm:
          InputSanitizer.parseDouble(json['accumulatedRain24hMm']) ?? 0,
      accumulatedRain72hMm:
          InputSanitizer.parseDouble(json['accumulatedRain72hMm']) ?? 0,
      hydroStatus: (json['hydroStatus'] ?? 'Normal').toString(),
      measuredAt: (json['measuredAt'] ?? '').toString(),
    );
  }

  final String stationCode;
  final String stationName;
  final String riverName;
  final String basinName;
  final String municipality;
  final String uf;
  final int riverLevelCm;
  final int alertLevelCm;
  final double flowRateM3s;
  final double accumulatedRain24hMm;
  final double accumulatedRain72hMm;
  final String hydroStatus;
  final String measuredAt;

  AnaHydroStationTelemetry copyWith({double? accumulatedRain24hMm}) {
    return AnaHydroStationTelemetry(
      stationCode: stationCode,
      stationName: stationName,
      riverName: riverName,
      basinName: basinName,
      municipality: municipality,
      uf: uf,
      riverLevelCm: riverLevelCm,
      alertLevelCm: alertLevelCm,
      flowRateM3s: flowRateM3s,
      accumulatedRain24hMm: accumulatedRain24hMm ?? this.accumulatedRain24hMm,
      accumulatedRain72hMm: accumulatedRain72hMm,
      hydroStatus: hydroStatus,
      measuredAt: measuredAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'stationCode': stationCode,
        'stationName': stationName,
        'riverName': riverName,
        'basinName': basinName,
        'municipality': municipality,
        'uf': uf,
        'riverLevelCm': riverLevelCm,
        'alertLevelCm': alertLevelCm,
        'flowRateM3s': flowRateM3s,
        'accumulatedRain24hMm': accumulatedRain24hMm,
        'accumulatedRain72hMm': accumulatedRain72hMm,
        'hydroStatus': hydroStatus,
        'measuredAt': measuredAt,
      };
}

@immutable
class EmbrapaAgritempoTelemetry {
  const EmbrapaAgritempoTelemetry({
    required this.et0PenmanMm,
    required this.waterBalanceMm,
    required this.soilMoisturePct,
    required this.driftRiskLabel,
    required this.agronomicSummary,
    required this.updatedAtIso,
  });

  factory EmbrapaAgritempoTelemetry.fromJson(Map<String, dynamic> json) {
    return EmbrapaAgritempoTelemetry(
      et0PenmanMm: InputSanitizer.parseDouble(json['et0PenmanMm']) ?? 0,
      waterBalanceMm: InputSanitizer.parseDouble(json['waterBalanceMm']) ?? 0,
      soilMoisturePct: InputSanitizer.parseInt(json['soilMoisturePct']) ?? 0,
      driftRiskLabel: (json['driftRiskLabel'] ?? 'Moderado').toString(),
      agronomicSummary: (json['agronomicSummary'] ?? '').toString(),
      updatedAtIso: (json['updatedAtIso'] ?? '').toString(),
    );
  }

  final double et0PenmanMm;
  final double waterBalanceMm;
  final int soilMoisturePct;
  final String driftRiskLabel;
  final String agronomicSummary;
  final String updatedAtIso;

  Map<String, dynamic> toJson() => {
        'et0PenmanMm': et0PenmanMm,
        'waterBalanceMm': waterBalanceMm,
        'soilMoisturePct': soilMoisturePct,
        'driftRiskLabel': driftRiskLabel,
        'agronomicSummary': agronomicSummary,
        'updatedAtIso': updatedAtIso,
      };
}

@immutable
class TriangulationSourceWeight {
  const TriangulationSourceWeight({
    required this.id,
    required this.name,
    required this.weightPct,
    required this.tempC,
    required this.humidityPct,
    required this.windKmh,
    required this.rainMm,
    required this.status,
    this.distanceKm,
  });

  factory TriangulationSourceWeight.fromJson(Map<String, dynamic> json) {
    return TriangulationSourceWeight(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      weightPct: InputSanitizer.parseInt(json['weightPct']) ?? 0,
      tempC: InputSanitizer.parseDouble(json['tempC']) ?? 0,
      humidityPct: InputSanitizer.parseInt(json['humidityPct']) ?? 0,
      windKmh: InputSanitizer.parseDouble(json['windKmh']) ?? 0,
      rainMm: InputSanitizer.parseDouble(json['rainMm']) ?? 0,
      distanceKm: InputSanitizer.parseDouble(json['distanceKm']),
      status: (json['status'] ?? 'calibrated').toString(),
    );
  }

  final String id;
  final String name;
  final int weightPct;
  final double tempC;
  final int humidityPct;
  final double windKmh;
  final double rainMm;
  final double? distanceKm;
  final String status;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'weightPct': weightPct,
        'tempC': tempC,
        'humidityPct': humidityPct,
        'windKmh': windKmh,
        'rainMm': rainMm,
        'distanceKm': distanceKm,
        'status': status,
      };
}

@immutable
class TriangulationReport {
  const TriangulationReport({
    required this.confidencePct,
    required this.tempSpreadC,
    required this.triangulatedTempC,
    required this.triangulatedHumidityPct,
    required this.triangulatedWindKmh,
    required this.triangulatedRainMm,
    required this.triangulatedPressureHpa,
    required this.methodLabel,
    required this.sources,
  });

  factory TriangulationReport.fromJson(Map<String, dynamic> json) {
    final sourcesRaw = json['sources'];
    final sources = sourcesRaw is List
        ? sourcesRaw
            .whereType<Map<String, dynamic>>()
            .map(TriangulationSourceWeight.fromJson)
            .toList(growable: false)
        : const <TriangulationSourceWeight>[];
    return TriangulationReport(
      confidencePct: InputSanitizer.parseInt(json['confidencePct']) ?? 0,
      tempSpreadC: InputSanitizer.parseDouble(json['tempSpreadC']) ?? 0,
      triangulatedTempC:
          InputSanitizer.parseDouble(json['triangulatedTempC']) ?? 0,
      triangulatedHumidityPct:
          InputSanitizer.parseInt(json['triangulatedHumidityPct']) ?? 0,
      triangulatedWindKmh:
          InputSanitizer.parseDouble(json['triangulatedWindKmh']) ?? 0,
      triangulatedRainMm:
          InputSanitizer.parseDouble(json['triangulatedRainMm']) ?? 0,
      triangulatedPressureHpa:
          InputSanitizer.parseInt(json['triangulatedPressureHpa']) ?? 1013,
      methodLabel: (json['methodLabel'] ?? '').toString(),
      sources: sources,
    );
  }

  final int confidencePct;
  final double tempSpreadC;
  final double triangulatedTempC;
  final int triangulatedHumidityPct;
  final double triangulatedWindKmh;
  final double triangulatedRainMm;
  final int triangulatedPressureHpa;
  final String methodLabel;
  final List<TriangulationSourceWeight> sources;

  Map<String, dynamic> toJson() => {
        'confidencePct': confidencePct,
        'tempSpreadC': tempSpreadC,
        'triangulatedTempC': triangulatedTempC,
        'triangulatedHumidityPct': triangulatedHumidityPct,
        'triangulatedWindKmh': triangulatedWindKmh,
        'triangulatedRainMm': triangulatedRainMm,
        'triangulatedPressureHpa': triangulatedPressureHpa,
        'methodLabel': methodLabel,
        'sources': sources.map((s) => s.toJson()).toList(growable: false),
      };
}

@immutable
class LiveLightningTelemetry {
  const LiveLightningTelemetry({
    required this.activeNow,
    required this.upcomingSoon,
    required this.wmoCode,
    required this.capeJkg,
    required this.currentRainMmH,
    required this.riskLevel,
    required this.summary,
  });

  factory LiveLightningTelemetry.fromJson(Map<String, dynamic> json) {
    return LiveLightningTelemetry(
      activeNow: json['activeNow'] == true,
      upcomingSoon: json['upcomingSoon'] == true,
      wmoCode: InputSanitizer.parseInt(json['wmoCode']) ?? 0,
      capeJkg: InputSanitizer.parseInt(json['capeJkg']) ?? 0,
      currentRainMmH: InputSanitizer.parseDouble(json['currentRainMmH']) ?? 0,
      riskLevel: (json['riskLevel'] ?? 'none').toString(),
      summary: (json['summary'] ?? '').toString(),
    );
  }

  final bool activeNow;
  final bool upcomingSoon;
  final int wmoCode;
  final int capeJkg;
  final double currentRainMmH;
  final String riskLevel; // 'none' | 'attention' | 'urgent'
  final String summary;

  Map<String, dynamic> toJson() => {
        'activeNow': activeNow,
        'upcomingSoon': upcomingSoon,
        'wmoCode': wmoCode,
        'capeJkg': capeJkg,
        'currentRainMmH': currentRainMmH,
        'riskLevel': riskLevel,
        'summary': summary,
      };
}

@immutable
class IntegratedWeatherSnapshot {
  const IntegratedWeatherSnapshot({
    required this.id,
    required this.farmName,
    required this.city,
    required this.stateUf,
    required this.latitude,
    required this.longitude,
    required this.syncedAtUtc,
    required this.forecastSource,
    required this.currentTempC,
    required this.feelsLikeC,
    required this.conditionText,
    required this.conditionIcon,
    required this.weatherCode,
    required this.isDay,
    required this.humidityPct,
    required this.dewPointC,
    required this.deltaTStullC,
    required this.pressureHpa,
    required this.windSpeedKmh,
    required this.windGustKmh,
    required this.windDirectionDeg,
    required this.windCardinal,
    required this.uvIndex,
    required this.visibilityKm,
    required this.todayRainMm,
    required this.tomorrowRainMm,
    required this.et0Mm,
    required this.sunriseTime,
    required this.sunsetTime,
    required this.highTempC,
    required this.lowTempC,
    required this.hourlySlots,
    required this.daily,
    required this.inmetStation,
    required this.nearbyStations,
    required this.anaHydro,
    required this.embrapa,
    required this.triangulation,
    required this.officialAlerts,
    required this.lightningRisk,
    required this.providers,
    this.ibgeCode,
    this.alertsSyncedAtUtc,
    this.modelUpdatedAtUtc,
    this.dataQuality = WeatherDataQualityState.partialSources,
    this.consensusLevel = TriangulationConsensusLevel.singleSource,
    this.activeModelsCount = 1,
    this.isFallbackProvider = false,
    this.elevationM,
  });

  factory IntegratedWeatherSnapshot.fromJson(Map<String, dynamic> json) {
    final hourlyRaw = json['hourlySlots'];
    final dailyRaw = json['daily'];
    final nearbyRaw = json['nearbyStations'];
    final alertsRaw = json['officialAlerts'];
    final providersRaw = json['providers'];
    final syncedRaw = json['syncedAtIso'];
    final alertsSyncedRaw = json['alertsSyncedAtIso'];

    return IntegratedWeatherSnapshot(
      id: (json['id'] ?? '').toString(),
      farmName: (json['farmName'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      stateUf: (json['stateUf'] ?? '').toString(),
      ibgeCode: json['ibgeCode']?.toString(),
      latitude: InputSanitizer.parseDouble(json['latitude']) ?? 0,
      longitude: InputSanitizer.parseDouble(json['longitude']) ?? 0,
      syncedAtUtc: syncedRaw is String
          ? (DateTime.tryParse(syncedRaw)?.toUtc() ?? DateTime.now().toUtc())
          : DateTime.now().toUtc(),
      alertsSyncedAtUtc: alertsSyncedRaw is String
          ? DateTime.tryParse(alertsSyncedRaw)?.toUtc()
          : null,
      modelUpdatedAtUtc: json['modelUpdatedAtIso'] is String
          ? DateTime.tryParse(json['modelUpdatedAtIso'] as String)?.toUtc()
          : null,
      dataQuality: WeatherDataQualityState.fromWire(json['dataQuality']),
      consensusLevel: TriangulationConsensusLevel.fromWire(json['consensusLevel']),
      activeModelsCount: (InputSanitizer.parseInt(json['activeModelsCount']) ?? 1).clamp(0, 6),
      isFallbackProvider: json['isFallbackProvider'] == true,
      elevationM: InputSanitizer.parseDouble(json['elevationM']),
      forecastSource: (json['forecastSource'] ?? 'Open-Meteo API').toString(),
      currentTempC: InputSanitizer.parseDouble(json['currentTempC']) ?? 0,
      feelsLikeC: InputSanitizer.parseDouble(json['feelsLikeC']) ?? 0,
      conditionText: (json['conditionText'] ?? '').toString(),
      conditionIcon: (json['conditionIcon'] ?? 'cloudSun').toString(),
      weatherCode: InputSanitizer.parseInt(json['weatherCode']) ?? 2,
      isDay: json['isDay'] != false,
      humidityPct: InputSanitizer.parseInt(json['humidityPct']) ?? 0,
      dewPointC: InputSanitizer.parseDouble(json['dewPointC']) ?? 0,
      deltaTStullC: InputSanitizer.parseDouble(json['deltaTStullC']) ?? 0,
      pressureHpa: InputSanitizer.parseInt(json['pressureHpa']) ?? 1013,
      windSpeedKmh: InputSanitizer.parseDouble(json['windSpeedKmh']) ?? 0,
      windGustKmh: InputSanitizer.parseDouble(json['windGustKmh']) ?? 0,
      windDirectionDeg: InputSanitizer.parseInt(json['windDirectionDeg']) ?? 0,
      windCardinal: (json['windCardinal'] ?? 'N').toString(),
      uvIndex: InputSanitizer.parseInt(json['uvIndex']) ?? 0,
      visibilityKm: InputSanitizer.parseInt(json['visibilityKm']) ?? 10,
      todayRainMm: InputSanitizer.parseDouble(json['todayRainMm']) ?? 0,
      tomorrowRainMm: InputSanitizer.parseDouble(json['tomorrowRainMm']) ?? 0,
      et0Mm: InputSanitizer.parseDouble(json['et0Mm']) ?? 0,
      sunriseTime: (json['sunriseTime'] ?? '05:30').toString(),
      sunsetTime: (json['sunsetTime'] ?? '18:15').toString(),
      highTempC: InputSanitizer.parseInt(json['highTempC']) ?? 0,
      lowTempC: InputSanitizer.parseInt(json['lowTempC']) ?? 0,
      hourlySlots: hourlyRaw is List
          ? hourlyRaw
              .whereType<Map<String, dynamic>>()
              .map(HourlyWeatherSlot.fromJson)
              .toList(growable: false)
          : const [],
      daily: dailyRaw is List
          ? dailyRaw
              .whereType<Map<String, dynamic>>()
              .map(DailyForecastItem.fromJson)
              .toList(growable: false)
          : const [],
      inmetStation: InmetStationTelemetry.fromJson(
        json['inmetStation'] is Map<String, dynamic>
            ? json['inmetStation'] as Map<String, dynamic>
            : const {},
      ),
      nearbyStations: nearbyRaw is List
          ? nearbyRaw
              .whereType<Map<String, dynamic>>()
              .map(InmetStationTelemetry.fromJson)
              .toList(growable: false)
          : const [],
      anaHydro: AnaHydroStationTelemetry.fromJson(
        json['anaHydro'] is Map<String, dynamic>
            ? json['anaHydro'] as Map<String, dynamic>
            : const {},
      ),
      embrapa: EmbrapaAgritempoTelemetry.fromJson(
        json['embrapa'] is Map<String, dynamic>
            ? json['embrapa'] as Map<String, dynamic>
            : const {},
      ),
      triangulation: TriangulationReport.fromJson(
        json['triangulation'] is Map<String, dynamic>
            ? json['triangulation'] as Map<String, dynamic>
            : const {},
      ),
      officialAlerts: alertsRaw is List
          ? alertsRaw
              .whereType<Map<String, dynamic>>()
              .map(OfficialCivilDefenseAlert.fromJson)
              .toList(growable: false)
          : const [],
      lightningRisk: LiveLightningTelemetry.fromJson(
        json['lightningRisk'] is Map<String, dynamic>
            ? json['lightningRisk'] as Map<String, dynamic>
            : const {},
      ),
      providers: providersRaw is List
          ? providersRaw
              .whereType<Map<String, dynamic>>()
              .map(ApiProviderMetadata.fromJson)
              .toList(growable: false)
          : const [],
    );
  }

  final String id;
  final String farmName;
  final String city;
  final String stateUf;
  final String? ibgeCode;
  final double latitude;
  final double longitude;
  final DateTime syncedAtUtc;
  final DateTime? alertsSyncedAtUtc;
  final DateTime? modelUpdatedAtUtc;
  final WeatherDataQualityState dataQuality;
  final TriangulationConsensusLevel consensusLevel;
  final int activeModelsCount;
  final bool isFallbackProvider;
  final double? elevationM;
  final String forecastSource;
  final double currentTempC;
  final double feelsLikeC;
  final String conditionText;
  final String conditionIcon;
  final int weatherCode;
  final bool isDay;
  final int humidityPct;
  final double dewPointC;
  final double deltaTStullC;
  final int pressureHpa;
  final double windSpeedKmh;
  final double windGustKmh;
  final int windDirectionDeg;
  final String windCardinal;
  final int uvIndex;
  final int visibilityKm;
  final double todayRainMm;
  final double tomorrowRainMm;
  final double et0Mm;
  final String sunriseTime;
  final String sunsetTime;
  final int highTempC;
  final int lowTempC;
  final List<HourlyWeatherSlot> hourlySlots;
  final List<DailyForecastItem> daily;
  final InmetStationTelemetry inmetStation;
  final List<InmetStationTelemetry> nearbyStations;
  final AnaHydroStationTelemetry anaHydro;
  final EmbrapaAgritempoTelemetry embrapa;
  final TriangulationReport triangulation;
  final List<OfficialCivilDefenseAlert> officialAlerts;
  final LiveLightningTelemetry lightningRisk;
  final List<ApiProviderMetadata> providers;

  IntegratedWeatherSnapshot copyWith({
    List<OfficialCivilDefenseAlert>? officialAlerts,
    DateTime? alertsSyncedAtUtc,
  }) {
    return IntegratedWeatherSnapshot(
      id: id,
      farmName: farmName,
      city: city,
      stateUf: stateUf,
      ibgeCode: ibgeCode,
      latitude: latitude,
      longitude: longitude,
      syncedAtUtc: syncedAtUtc,
      alertsSyncedAtUtc: alertsSyncedAtUtc ?? this.alertsSyncedAtUtc,
      modelUpdatedAtUtc: modelUpdatedAtUtc,
      dataQuality: dataQuality,
      consensusLevel: consensusLevel,
      activeModelsCount: activeModelsCount,
      isFallbackProvider: isFallbackProvider,
      elevationM: elevationM,
      forecastSource: forecastSource,
      currentTempC: currentTempC,
      feelsLikeC: feelsLikeC,
      conditionText: conditionText,
      conditionIcon: conditionIcon,
      weatherCode: weatherCode,
      isDay: isDay,
      humidityPct: humidityPct,
      dewPointC: dewPointC,
      deltaTStullC: deltaTStullC,
      pressureHpa: pressureHpa,
      windSpeedKmh: windSpeedKmh,
      windGustKmh: windGustKmh,
      windDirectionDeg: windDirectionDeg,
      windCardinal: windCardinal,
      uvIndex: uvIndex,
      visibilityKm: visibilityKm,
      todayRainMm: todayRainMm,
      tomorrowRainMm: tomorrowRainMm,
      et0Mm: et0Mm,
      sunriseTime: sunriseTime,
      sunsetTime: sunsetTime,
      highTempC: highTempC,
      lowTempC: lowTempC,
      hourlySlots: hourlySlots,
      daily: daily,
      inmetStation: inmetStation,
      nearbyStations: nearbyStations,
      anaHydro: anaHydro,
      embrapa: embrapa,
      triangulation: triangulation,
      officialAlerts: officialAlerts ?? this.officialAlerts,
      lightningRisk: lightningRisk,
      providers: providers,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'farmName': farmName,
        'city': city,
        'stateUf': stateUf,
        'ibgeCode': ibgeCode,
        'latitude': latitude,
        'longitude': longitude,
        'syncedAtIso': syncedAtUtc.toIso8601String(),
        'alertsSyncedAtIso': alertsSyncedAtUtc?.toIso8601String(),
        if (modelUpdatedAtUtc != null)
          'modelUpdatedAtIso': modelUpdatedAtUtc!.toIso8601String(),
        'dataQuality': dataQuality.wireValue,
        'consensusLevel': consensusLevel.wireValue,
        'activeModelsCount': activeModelsCount,
        'isFallbackProvider': isFallbackProvider,
        if (elevationM != null) 'elevationM': elevationM,
        'forecastSource': forecastSource,
        'currentTempC': currentTempC,
        'feelsLikeC': feelsLikeC,
        'conditionText': conditionText,
        'conditionIcon': conditionIcon,
        'weatherCode': weatherCode,
        'isDay': isDay,
        'humidityPct': humidityPct,
        'dewPointC': dewPointC,
        'deltaTStullC': deltaTStullC,
        'pressureHpa': pressureHpa,
        'windSpeedKmh': windSpeedKmh,
        'windGustKmh': windGustKmh,
        'windDirectionDeg': windDirectionDeg,
        'windCardinal': windCardinal,
        'uvIndex': uvIndex,
        'visibilityKm': visibilityKm,
        'todayRainMm': todayRainMm,
        'tomorrowRainMm': tomorrowRainMm,
        'et0Mm': et0Mm,
        'sunriseTime': sunriseTime,
        'sunsetTime': sunsetTime,
        'highTempC': highTempC,
        'lowTempC': lowTempC,
        'hourlySlots':
            hourlySlots.map((e) => e.toJson()).toList(growable: false),
        'daily': daily.map((e) => e.toJson()).toList(growable: false),
        'inmetStation': inmetStation.toJson(),
        'nearbyStations':
            nearbyStations.map((e) => e.toJson()).toList(growable: false),
        'anaHydro': anaHydro.toJson(),
        'embrapa': embrapa.toJson(),
        'triangulation': triangulation.toJson(),
        'officialAlerts':
            officialAlerts.map((e) => e.toJson()).toList(growable: false),
        'lightningRisk': lightningRisk.toJson(),
        'providers': providers.map((e) => e.toJson()).toList(growable: false),
      };
}

/// Registro de chuva append-only (`rain_submissions/{uid}_rain_{clientUuid}` <= 12 campos).
@immutable
class RainReportModel {
  const RainReportModel({
    required this.clientUuid,
    required this.accountId,
    required this.locationId,
    required this.didRain,
    required this.measuredAtUtc,
    required this.createdAtUtc,
    this.volumeMm,
    this.syncStatus = 'pending',
  });

  final String clientUuid;
  final String accountId;
  final String locationId;
  final bool didRain;
  final double? volumeMm;
  final DateTime measuredAtUtc;
  final DateTime createdAtUtc;
  final String syncStatus;

  /// `volume` e validado em `firestore.rules` como string <= 16 chars.
  Map<String, dynamic> toFirestorePayload({required String uid}) => {
        'uid': uid,
        'clientUuid': clientUuid,
        'locationId': locationId,
        'response': didRain ? 'yes' : 'no',
        'volume': volumeMm != null
            ? volumeMm!.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')
            : '0',
        'recordedAt': measuredAtUtc.toIso8601String(),
        'createdAtIso': createdAtUtc.toIso8601String(),
      };
}

@immutable
class LiveRadarFrame {
  const LiveRadarFrame({
    required this.timeEpochSec,
    required this.path,
    required this.label,
    required this.isForecast,
  });

  factory LiveRadarFrame.fromJson(Map<String, dynamic> json) {
    return LiveRadarFrame(
      timeEpochSec: InputSanitizer.parseInt(json['time']) ?? 0,
      path: (json['path'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      isForecast: json['isForecast'] == true,
    );
  }

  final int timeEpochSec;
  final String path;
  final String label;
  final bool isForecast;

  Map<String, dynamic> toJson() => {
        'time': timeEpochSec,
        'path': path,
        'label': label,
        'isForecast': isForecast,
      };
}

@immutable
class LiveRadarTimeline {
  const LiveRadarTimeline({
    required this.host,
    required this.frames,
    required this.satelliteFrames,
    required this.isLive,
    required this.fetchedAtUtc,
  });

  factory LiveRadarTimeline.fromJson(Map<String, dynamic> json) {
    List<LiveRadarFrame> parseFrames(Object? raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(LiveRadarFrame.fromJson)
          .toList(growable: false);
    }

    final fetchedRaw = json['fetchedAtIso'];
    return LiveRadarTimeline(
      host: (json['host'] ?? '').toString(),
      frames: parseFrames(json['frames']),
      satelliteFrames: parseFrames(json['satelliteFrames']),
      isLive: json['isLive'] == true,
      fetchedAtUtc: fetchedRaw is String
          ? (DateTime.tryParse(fetchedRaw)?.toUtc() ?? DateTime.now().toUtc())
          : DateTime.now().toUtc(),
    );
  }

  final String host;
  final List<LiveRadarFrame> frames;
  final List<LiveRadarFrame> satelliteFrames;
  final bool isLive;
  final DateTime fetchedAtUtc;

  Map<String, dynamic> toJson() => {
        'host': host,
        'frames': frames.map((e) => e.toJson()).toList(growable: false),
        'satelliteFrames':
            satelliteFrames.map((e) => e.toJson()).toList(growable: false),
        'isLive': isLive,
        'fetchedAtIso': fetchedAtUtc.toIso8601String(),
      };
}

@immutable
class SpatialBounds {
  const SpatialBounds({
    required this.minLat,
    required this.maxLat,
    required this.minLon,
    required this.maxLon,
  });

  final double minLat;
  final double maxLat;
  final double minLon;
  final double maxLon;
}

@immutable
class SpatialGridPoint {
  const SpatialGridPoint({
    required this.lat,
    required this.lon,
    required this.hourlyTemp,
    required this.hourlyHumidity,
    required this.hourlyRain,
    required this.hourlyCloudTotal,
    required this.hourlyCloudHigh,
    required this.hourlyWindSpeed,
    required this.hourlyWindGust,
    required this.hourlyWindDir,
    required this.hourlyPressure,
    required this.dailyRainSum,
  });

  factory SpatialGridPoint.fromJson(Map<String, dynamic> json) {
    List<double> numList(Object? raw) {
      if (raw is! List) return const [];
      return raw.map((e) => InputSanitizer.parseDouble(e) ?? 0).toList(growable: false);
    }

    return SpatialGridPoint(
      lat: InputSanitizer.parseDouble(json['lat']) ?? 0,
      lon: InputSanitizer.parseDouble(json['lon']) ?? 0,
      hourlyTemp: numList(json['hourlyTemp']),
      hourlyHumidity: numList(json['hourlyHumidity']),
      hourlyRain: numList(json['hourlyRain']),
      hourlyCloudTotal: numList(json['hourlyCloudTotal']),
      hourlyCloudHigh: numList(json['hourlyCloudHigh']),
      hourlyWindSpeed: numList(json['hourlyWindSpeed']),
      hourlyWindGust: numList(json['hourlyWindGust']),
      hourlyWindDir: numList(json['hourlyWindDir']),
      hourlyPressure: numList(json['hourlyPressure']),
      dailyRainSum: numList(json['dailyRainSum']),
    );
  }

  final double lat;
  final double lon;
  final List<double> hourlyTemp;
  final List<double> hourlyHumidity;
  final List<double> hourlyRain;
  final List<double> hourlyCloudTotal;
  final List<double> hourlyCloudHigh;
  final List<double> hourlyWindSpeed;
  final List<double> hourlyWindGust;
  final List<double> hourlyWindDir;
  final List<double> hourlyPressure;
  final List<double> dailyRainSum;

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lon': lon,
        'hourlyTemp': hourlyTemp,
        'hourlyHumidity': hourlyHumidity,
        'hourlyRain': hourlyRain,
        'hourlyCloudTotal': hourlyCloudTotal,
        'hourlyCloudHigh': hourlyCloudHigh,
        'hourlyWindSpeed': hourlyWindSpeed,
        'hourlyWindGust': hourlyWindGust,
        'hourlyWindDir': hourlyWindDir,
        'hourlyPressure': hourlyPressure,
        'dailyRainSum': dailyRainSum,
      };
}

@immutable
class SpatialWeatherGrid {
  const SpatialWeatherGrid({
    required this.rows,
    required this.cols,
    required this.minLat,
    required this.maxLat,
    required this.minLon,
    required this.maxLon,
    required this.resolutionKm,
    required this.hourlyIso,
    required this.dailyIso,
    required this.currentHourIndex,
    required this.points,
    required this.syncedAtUtc,
  });

  factory SpatialWeatherGrid.fromJson(Map<String, dynamic> json) {
    final pointsRaw = json['points'];
    final points = <List<SpatialGridPoint>>[];
    if (pointsRaw is List) {
      for (final row in pointsRaw) {
        if (row is List) {
          points.add(
            row
                .whereType<Map<String, dynamic>>()
                .map(SpatialGridPoint.fromJson)
                .toList(growable: false),
          );
        }
      }
    }
    List<String> strList(Object? raw) {
      if (raw is! List) return const [];
      return raw.map((e) => e.toString()).toList(growable: false);
    }

    final syncedRaw = json['syncedAtIso'];
    return SpatialWeatherGrid(
      rows: InputSanitizer.parseInt(json['rows']) ?? 0,
      cols: InputSanitizer.parseInt(json['cols']) ?? 0,
      minLat: InputSanitizer.parseDouble(json['minLat']) ?? 0,
      maxLat: InputSanitizer.parseDouble(json['maxLat']) ?? 0,
      minLon: InputSanitizer.parseDouble(json['minLon']) ?? 0,
      maxLon: InputSanitizer.parseDouble(json['maxLon']) ?? 0,
      resolutionKm: InputSanitizer.parseInt(json['resolutionKm']) ?? 10,
      hourlyIso: strList(json['hourlyIso']),
      dailyIso: strList(json['dailyIso']),
      currentHourIndex: InputSanitizer.parseInt(json['currentHourIndex']) ?? 0,
      points: points,
      syncedAtUtc: syncedRaw is String
          ? (DateTime.tryParse(syncedRaw)?.toUtc() ?? DateTime.now().toUtc())
          : DateTime.now().toUtc(),
    );
  }

  final int rows;
  final int cols;
  final double minLat;
  final double maxLat;
  final double minLon;
  final double maxLon;
  final int resolutionKm;
  final List<String> hourlyIso;
  final List<String> dailyIso;
  final int currentHourIndex;
  final List<List<SpatialGridPoint>> points;
  final DateTime syncedAtUtc;

  Map<String, dynamic> toJson() => {
        'rows': rows,
        'cols': cols,
        'minLat': minLat,
        'maxLat': maxLat,
        'minLon': minLon,
        'maxLon': maxLon,
        'resolutionKm': resolutionKm,
        'hourlyIso': hourlyIso,
        'dailyIso': dailyIso,
        'currentHourIndex': currentHourIndex,
        'points': points
            .map((r) => r.map((p) => p.toJson()).toList(growable: false))
            .toList(growable: false),
        'syncedAtIso': syncedAtUtc.toIso8601String(),
      };
}
