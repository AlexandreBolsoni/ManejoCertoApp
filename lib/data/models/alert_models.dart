import 'package:flutter/foundation.dart';

import '../../core/utils/alert_time_parser.dart';
import '../../core/utils/input_sanitizer.dart';

enum AlertGeoScope {
  municipality('municipality', 'Apenas meu município'),
  microregion('microregion', 'Minha microrregião'),
  mesoregion('mesoregion', 'Minha mesorregião'),
  state('state', 'Todo o estado');

  const AlertGeoScope(this.storageKey, this.label);
  final String storageKey;
  final String label;

  static AlertGeoScope fromStorage(Object? raw) {
    return AlertGeoScope.values.firstWhere(
      (item) => item.storageKey == raw,
      orElse: () => AlertGeoScope.microregion,
    );
  }
}

enum AlertProximityLevel {
  municipality(1),
  microregion(2),
  mesoregion(3),
  state(4),
  statewideFallback(4);

  const AlertProximityLevel(this.rank);
  final int rank;
}

@immutable
class OfficialCivilDefenseAlert {
  const OfficialCivilDefenseAlert({
    required this.id,
    required this.event,
    required this.severity,
    required this.level,
    required this.startsAt,
    required this.endsAt,
    required this.issuerOrg,
    required this.risks,
    required this.instructions,
    required this.source,
    required this.url,
    this.updatedAt,
    this.isFuture = false,
    this.states = const [],
    this.geocodes = const [],
    this.startsAtUtc,
    this.endsAtUtc,
  });

  /// Parsing defensivo do endpoint `https://radarmeteorologico.com.br/api/v1/alertas?uf=XX`.
  static OfficialCivilDefenseAlert? tryFromApiJson(
    Map<String, dynamic> item, {
    required String rootSource,
    required String rootUpdatedAt,
    required DateTime nowUtc,
  }) {
    final rawStates = item['estados'];
    final states = rawStates is List
        ? rawStates
            .map((e) => InputSanitizer.normalizeBrazilianUf(e?.toString()))
            .where((uf) => uf.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    final rawGeocodes = item['geocodes'];
    final geocodes = rawGeocodes is List
        ? rawGeocodes
            .map(InputSanitizer.parseInt)
            .whereType<int>()
            .where((code) => code > 0)
            .toList(growable: false)
        : const <int>[];

    final rawLevel = InputSanitizer.parseInt(item['nivel']) ?? 1;
    final level = rawLevel >= 3 ? 3 : (rawLevel == 2 ? 2 : 1);

    final sourceRaw =
        (item['orgao'] ?? item['fonte'] ?? rootSource).toString().trim();
    final isDefesaCivil = RegExp(r'defesa\s*civil', caseSensitive: false)
            .hasMatch(sourceRaw) &&
        !RegExp(r'inmet', caseSensitive: false).hasMatch(sourceRaw);
    final issuerOrg = isDefesaCivil ? 'Defesa Civil' : 'INMET';

    final startsAt = (item['inicio'] ?? '').toString().trim();
    final endsAt = (item['fim'] ?? '').toString().trim();
    final startsAtUtc =
        AlertTimeParser.parseAlertTimestampBrtUtc(startsAt);
    final endsAtUtc = AlertTimeParser.parseAlertTimestampBrtUtc(
      endsAt,
      isEndBoundary: true,
    );

    final rawUpdated = (item['atualizado_em'] ??
            item['updated_at'] ??
            item['data_atualizacao'] ??
            item['publicado_em'] ??
            rootUpdatedAt)
        .toString()
        .trim();

    final event = InputSanitizer.sanitizePlainText(
      item['evento'],
      maxLength: 160,
    );
    final idSeed = (item['id'] ?? event).toString().trim();
    if (idSeed.isEmpty) return null;

    final isFuture =
        startsAtUtc != null ? startsAtUtc.isAfter(nowUtc) : item['futuro'] == true;

    return OfficialCivilDefenseAlert(
      id: 'inmet_dc_${InputSanitizer.sanitizeSafeId(idSeed, maxLength: 80)}',
      event: event.isNotEmpty ? event : 'Aviso meteorológico oficial',
      severity: InputSanitizer.sanitizePlainText(
            item['severidade'],
            maxLength: 80,
          ).isNotEmpty
          ? InputSanitizer.sanitizePlainText(item['severidade'], maxLength: 80)
          : 'Perigo Potencial',
      level: level,
      startsAt: startsAt,
      endsAt: endsAt,
      startsAtUtc: startsAtUtc,
      endsAtUtc: endsAtUtc,
      updatedAt: rawUpdated.isNotEmpty ? rawUpdated : null,
      isFuture: isFuture,
      states: states,
      geocodes: geocodes,
      issuerOrg: issuerOrg,
      risks: _stringList(item['riscos']),
      instructions: _stringList(item['instrucoes']),
      source: issuerOrg == 'Defesa Civil'
          ? 'Defesa Civil (199)'
          : '$sourceRaw · Defesa Civil (199)',
      url: AlertTimeParser.resolveOfficialAlertUrl(
        item['url']?.toString(),
        sourceHint: sourceRaw,
      ),
    );
  }

  factory OfficialCivilDefenseAlert.fromJson(Map<String, dynamic> json) {
    final startsAt = (json['startsAt'] ?? '').toString();
    final endsAt = (json['endsAt'] ?? '').toString();
    return OfficialCivilDefenseAlert(
      id: (json['id'] ?? '').toString(),
      event: (json['event'] ?? 'Aviso meteorológico oficial').toString(),
      severity: (json['severity'] ?? 'Perigo Potencial').toString(),
      level: (InputSanitizer.parseInt(json['level']) ?? 1).clamp(1, 3),
      startsAt: startsAt,
      endsAt: endsAt,
      startsAtUtc: json['startsAtUtc'] is String
          ? DateTime.tryParse(json['startsAtUtc'] as String)?.toUtc()
          : AlertTimeParser.parseAlertTimestampBrtUtc(startsAt),
      endsAtUtc: json['endsAtUtc'] is String
          ? DateTime.tryParse(json['endsAtUtc'] as String)?.toUtc()
          : AlertTimeParser.parseAlertTimestampBrtUtc(
              endsAt,
              isEndBoundary: true,
            ),
      updatedAt: json['updatedAt']?.toString(),
      isFuture: json['isFuture'] == true,
      states: _stringList(json['states']),
      geocodes: json['geocodes'] is List
          ? (json['geocodes'] as List)
              .map(InputSanitizer.parseInt)
              .whereType<int>()
              .toList(growable: false)
          : const [],
      issuerOrg: (json['issuerOrg'] ?? 'INMET').toString(),
      risks: _stringList(json['risks']),
      instructions: _stringList(json['instructions']),
      source: (json['source'] ?? 'INMET').toString(),
      url: AlertTimeParser.resolveOfficialAlertUrl(
        json['url']?.toString(),
        sourceHint: json['source']?.toString(),
      ),
    );
  }

  final String id;
  final String event;
  final String severity;
  final int level;
  final String startsAt;
  final String endsAt;
  final DateTime? startsAtUtc;
  final DateTime? endsAtUtc;
  final String? updatedAt;
  final bool isFuture;
  final List<String> states;
  final List<int> geocodes;
  final String issuerOrg;
  final List<String> risks;
  final List<String> instructions;
  final String source;
  final String url;

  bool isExpiredAt(DateTime nowUtc) {
    final end = endsAtUtc ??
        AlertTimeParser.parseAlertTimestampBrtUtc(endsAt, isEndBoundary: true);
    if (end == null) return false;
    return end.isBefore(nowUtc);
  }

  bool isFutureAt(DateTime nowUtc) {
    final start =
        startsAtUtc ?? AlertTimeParser.parseAlertTimestampBrtUtc(startsAt);
    if (start != null) return start.isAfter(nowUtc);
    return isFuture;
  }

  OfficialCivilDefenseAlert copyWith({bool? isFuture}) {
    return OfficialCivilDefenseAlert(
      id: id,
      event: event,
      severity: severity,
      level: level,
      startsAt: startsAt,
      endsAt: endsAt,
      startsAtUtc: startsAtUtc,
      endsAtUtc: endsAtUtc,
      updatedAt: updatedAt,
      isFuture: isFuture ?? this.isFuture,
      states: states,
      geocodes: geocodes,
      issuerOrg: issuerOrg,
      risks: risks,
      instructions: instructions,
      source: source,
      url: url,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'event': event,
        'severity': severity,
        'level': level,
        'startsAt': startsAt,
        'endsAt': endsAt,
        'startsAtUtc': startsAtUtc?.toIso8601String(),
        'endsAtUtc': endsAtUtc?.toIso8601String(),
        'updatedAt': updatedAt,
        'isFuture': isFuture,
        'states': states,
        'geocodes': geocodes,
        'issuerOrg': issuerOrg,
        'risks': risks,
        'instructions': instructions,
        'source': source,
        'url': url,
      };
}

@immutable
class ClassifiedOfficialAlert {
  const ClassifiedOfficialAlert({
    required this.alert,
    required this.proximityLevel,
    required this.proximityLabel,
    this.matchedMunicipalitiesCount,
  });

  final OfficialCivilDefenseAlert alert;
  final AlertProximityLevel proximityLevel;
  final String proximityLabel;
  final int? matchedMunicipalitiesCount;

  int get proximityRank => proximityLevel.rank;
}

/// Registro sincronizavel de acoes de alerta (`users/{uid}/alert_actions/{id}` — Q6).
@immutable
class AlertActionRecord {
  const AlertActionRecord({
    required this.accountId,
    required this.alertId,
    required this.updatedAtUtc,
    this.isRead = false,
    this.isResolved = false,
    this.isDeleted = false,
    this.deletedAtUtc,
    this.syncStatus = 'pending',
  });

  factory AlertActionRecord.fromJson(
    Map<String, dynamic> json, {
    required String accountId,
    required String alertId,
  }) {
    final deletedAt = json['deletedAtIso'] is String
        ? DateTime.tryParse(json['deletedAtIso'] as String)?.toUtc()
        : null;
    final updatedAt = json['updatedAtIso'] is String
        ? DateTime.tryParse(json['updatedAtIso'] as String)?.toUtc()
        : null;
    return AlertActionRecord(
      accountId: accountId,
      alertId: alertId,
      isRead: json['isRead'] == true,
      isResolved: json['isResolved'] == true,
      isDeleted: json['isDeleted'] == true,
      deletedAtUtc: deletedAt,
      updatedAtUtc: updatedAt ?? DateTime.now().toUtc(),
      syncStatus: (json['syncStatus'] ?? 'synced').toString(),
    );
  }

  final String accountId;
  final String alertId;
  final bool isRead;
  final bool isResolved;
  final bool isDeleted;
  final DateTime? deletedAtUtc;
  final DateTime updatedAtUtc;
  final String syncStatus;

  Map<String, dynamic> toFirestorePayload({required String uid}) => {
        'uid': uid,
        'alertId': alertId,
        'isRead': isRead,
        'isResolved': isResolved,
        'isDeleted': isDeleted,
        'deletedAtIso': deletedAtUtc?.toIso8601String(),
        'updatedAtIso': updatedAtUtc.toIso8601String(),
      };
}

@immutable
class NotificationChannelPreferences {
  const NotificationChannelPreferences({
    this.sprayAndIrrigationWindows = true,
    this.severeWeatherAndWind = true,
    this.cropHealthAndDiseases = true,
  });

  factory NotificationChannelPreferences.fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) {
      return const NotificationChannelPreferences();
    }
    return NotificationChannelPreferences(
      sprayAndIrrigationWindows: raw['sprayAndIrrigationWindows'] != false,
      severeWeatherAndWind: raw['severeWeatherAndWind'] != false,
      cropHealthAndDiseases: raw['cropHealthAndDiseases'] != false,
    );
  }

  final bool sprayAndIrrigationWindows;
  final bool severeWeatherAndWind;
  final bool cropHealthAndDiseases;

  Map<String, dynamic> toJson() => {
        'sprayAndIrrigationWindows': sprayAndIrrigationWindows,
        'severeWeatherAndWind': severeWeatherAndWind,
        'cropHealthAndDiseases': cropHealthAndDiseases,
      };
}

List<String> _stringList(Object? raw) {
  if (raw is! List) return const [];
  return raw
      .map((e) => e?.toString().trim() ?? '')
      .where((s) => s.isNotEmpty)
      .toList(growable: false);
}
