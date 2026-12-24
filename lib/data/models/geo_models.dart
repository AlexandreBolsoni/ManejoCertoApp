import 'package:flutter/foundation.dart';

import '../../core/utils/input_sanitizer.dart';

@immutable
class PostalCodeEntry {
  const PostalCodeEntry({
    required this.cep,
    required this.city,
    required this.stateUf,
    required this.neighborhood,
    required this.street,
    required this.ibgeCode,
    required this.latitude,
    required this.longitude,
    required this.regionLabel,
  });

  factory PostalCodeEntry.fromJson(Map<String, dynamic> json) {
    return PostalCodeEntry(
      cep: InputSanitizer.sanitizeCep(json['cep']),
      city: (json['city'] ?? '').toString(),
      stateUf: InputSanitizer.normalizeBrazilianUf(
        (json['state'] ?? json['stateUf'])?.toString(),
      ),
      neighborhood: (json['neighborhood'] ?? '').toString(),
      street: (json['street'] ?? '').toString(),
      ibgeCode: (json['ibgeCode'] ?? '').toString(),
      latitude: InputSanitizer.parseDouble(json['latitude']) ?? 0,
      longitude: InputSanitizer.parseDouble(json['longitude']) ?? 0,
      regionLabel: (json['regionLabel'] ?? '').toString(),
    );
  }

  final String cep;
  final String city;
  final String stateUf;
  final String neighborhood;
  final String street;
  final String ibgeCode;
  final double latitude;
  final double longitude;
  final String regionLabel;

  PostalCodeEntry copyWith({String? cep}) => PostalCodeEntry(
        cep: cep ?? this.cep,
        city: city,
        stateUf: stateUf,
        neighborhood: neighborhood,
        street: street,
        ibgeCode: ibgeCode,
        latitude: latitude,
        longitude: longitude,
        regionLabel: regionLabel,
      );

  Map<String, dynamic> toJson() => {
        'cep': cep,
        'city': city,
        'state': stateUf,
        'neighborhood': neighborhood,
        'street': street,
        'ibgeCode': ibgeCode,
        'latitude': latitude,
        'longitude': longitude,
        'regionLabel': regionLabel,
      };
}

@immutable
class ReverseGeocodeResult {
  const ReverseGeocodeResult({
    required this.source,
    this.city,
    this.stateUf,
    this.neighborhood,
    this.street,
    this.cep,
  });

  factory ReverseGeocodeResult.fromJson(Map<String, dynamic> json) {
    return ReverseGeocodeResult(
      city: json['city']?.toString(),
      stateUf: json['state']?.toString(),
      neighborhood: json['neighborhood']?.toString(),
      street: json['street']?.toString(),
      cep: json['cep']?.toString(),
      source: (json['source'] ?? 'none').toString(),
    );
  }

  final String? city;
  final String? stateUf;
  final String? neighborhood;
  final String? street;
  final String? cep;
  final String source; // 'nominatim' | 'postal_fallback' | 'none'

  Map<String, dynamic> toJson() => {
        'city': city,
        'state': stateUf,
        'neighborhood': neighborhood,
        'street': street,
        'cep': cep,
        'source': source,
      };
}

@immutable
class DetectedCoordinatesResult {
  const DetectedCoordinatesResult({
    required this.latitude,
    required this.longitude,
    required this.source,
    this.city,
    this.stateUf,
    this.cep,
  });

  final double latitude;
  final double longitude;
  final String? city;
  final String? stateUf;
  final String? cep;
  final String source; // 'gps' | 'ip'
}

@immutable
class IbgeMunicipalityTerritory {
  const IbgeMunicipalityTerritory({
    required this.ibgeCode,
    required this.name,
    required this.normalizedName,
    required this.uf,
    this.microregionId,
    this.microregionName,
    this.mesoregionId,
    this.mesoregionName,
  });

  factory IbgeMunicipalityTerritory.fromJson(Map<String, dynamic> json) {
    return IbgeMunicipalityTerritory(
      ibgeCode: InputSanitizer.parseInt(json['ibgeCode']) ?? 0,
      name: (json['name'] ?? '').toString(),
      normalizedName: (json['normalizedName'] ?? '').toString(),
      uf: (json['uf'] ?? '').toString(),
      microregionId: InputSanitizer.parseInt(json['microregionId']),
      microregionName: json['microregionName']?.toString(),
      mesoregionId: InputSanitizer.parseInt(json['mesoregionId']),
      mesoregionName: json['mesoregionName']?.toString(),
    );
  }

  final int ibgeCode;
  final String name;
  final String normalizedName;
  final String uf;
  final int? microregionId;
  final String? microregionName;
  final int? mesoregionId;
  final String? mesoregionName;

  Map<String, dynamic> toJson() => {
        'ibgeCode': ibgeCode,
        'name': name,
        'normalizedName': normalizedName,
        'uf': uf,
        'microregionId': microregionId,
        'microregionName': microregionName,
        'mesoregionId': mesoregionId,
        'mesoregionName': mesoregionName,
      };
}

@immutable
class IbgeUfTerritoryRecord {
  const IbgeUfTerritoryRecord({
    required this.uf,
    required this.cachedAtUtc,
    required this.byIbge,
    required this.byNormalizedName,
    required this.microregionMembers,
    required this.mesoregionMembers,
  });

  factory IbgeUfTerritoryRecord.fromJson(Map<String, dynamic> json) {
    final byIbgeRaw = json['byIbge'];
    final byIbge = <String, IbgeMunicipalityTerritory>{};
    if (byIbgeRaw is Map) {
      byIbgeRaw.forEach((key, value) {
        if (value is Map<String, dynamic>) {
          byIbge[key.toString()] = IbgeMunicipalityTerritory.fromJson(value);
        }
      });
    }

    final byNameRaw = json['byNormalizedName'];
    final byName = <String, int>{};
    if (byNameRaw is Map) {
      byNameRaw.forEach((key, value) {
        final code = InputSanitizer.parseInt(value);
        if (code != null) byName[key.toString()] = code;
      });
    }

    Map<String, List<int>> parseMembers(Object? raw) {
      final result = <String, List<int>>{};
      if (raw is Map) {
        raw.forEach((key, value) {
          if (value is List) {
            result[key.toString()] = value
                .map(InputSanitizer.parseInt)
                .whereType<int>()
                .toList(growable: false);
          }
        });
      }
      return result;
    }

    final cachedAtRaw = json['cachedAtIso'];
    return IbgeUfTerritoryRecord(
      uf: (json['uf'] ?? '').toString(),
      cachedAtUtc: cachedAtRaw is String
          ? (DateTime.tryParse(cachedAtRaw)?.toUtc() ?? DateTime.now().toUtc())
          : DateTime.now().toUtc(),
      byIbge: byIbge,
      byNormalizedName: byName,
      microregionMembers: parseMembers(json['microregionMembers']),
      mesoregionMembers: parseMembers(json['mesoregionMembers']),
    );
  }

  final String uf;
  final DateTime cachedAtUtc;
  final Map<String, IbgeMunicipalityTerritory> byIbge;
  final Map<String, int> byNormalizedName;
  final Map<String, List<int>> microregionMembers;
  final Map<String, List<int>> mesoregionMembers;

  Map<String, dynamic> toJson() => {
        'uf': uf,
        'cachedAtIso': cachedAtUtc.toIso8601String(),
        'byIbge': byIbge.map((k, v) => MapEntry(k, v.toJson())),
        'byNormalizedName': byNormalizedName,
        'microregionMembers': microregionMembers,
        'mesoregionMembers': mesoregionMembers,
      };
}
