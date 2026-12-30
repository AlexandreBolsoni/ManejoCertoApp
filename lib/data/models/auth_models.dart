import 'package:flutter/foundation.dart';

import '../../core/utils/input_sanitizer.dart';

enum AuthProviderKind {
  password('password'),
  google('google');

  const AuthProviderKind(this.storageKey);
  final String storageKey;

  static AuthProviderKind fromStorage(Object? raw) {
    return raw == 'google' ? AuthProviderKind.google : AuthProviderKind.password;
  }
}

@immutable
class AuthUserModel {
  const AuthUserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.provider,
    this.photoUrl,
    this.customPhotoUrl,
    this.photoRemoved = false,
    this.roleLabel,
    this.phone,
  });

  factory AuthUserModel.fromJson(Map<String, dynamic> json, {String? fallbackUid}) {
    final uid = InputSanitizer.sanitizeSafeId(
      (json['uid'] ?? fallbackUid ?? '').toString(),
      maxLength: 128,
    );
    final email = InputSanitizer.sanitizeEmail(json['email']);
    final fallbackName = email.contains('@')
        ? email.split('@').first.replaceAll(RegExp(r'[._-]'), ' ')
        : 'Produtor Rural';
    final rawName = InputSanitizer.sanitizePlainText(json['name'], maxLength: 100);
    final photoRemoved = json['photoRemoved'] == true;
    final customPhoto = _safeOptionalPhoto(json['customPhotoUrl']);
    final photo = photoRemoved
        ? null
        : (customPhoto ?? _safeOptionalPhoto(json['photoUrl']));

    return AuthUserModel(
      uid: uid,
      name: rawName.isNotEmpty ? rawName : fallbackName,
      email: email,
      photoUrl: photo,
      customPhotoUrl: customPhoto,
      photoRemoved: photoRemoved,
      roleLabel: _optionalText(json['roleLabel'], maxLength: 80),
      phone: _optionalPhone(json['phone']),
      provider: AuthProviderKind.fromStorage(json['provider']),
    );
  }

  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final String? customPhotoUrl;
  final bool photoRemoved;
  final String? roleLabel;
  final String? phone;
  final AuthProviderKind provider;

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'name': name,
        'email': email,
        'photoUrl': photoUrl,
        'customPhotoUrl': customPhotoUrl,
        'photoRemoved': photoRemoved,
        'roleLabel': roleLabel,
        'phone': phone,
        'provider': provider.storageKey,
      };

  /// Somente os campos do perfil. O documento `users/{uid}` e gravado com merge,
  /// entao qualquer chave a mais aqui apagaria a propriedade ou o cadastro.
  Map<String, dynamic> toFirestoreProfilePayload() => {
        'uid': uid,
        'name': InputSanitizer.sanitizePlainText(name, maxLength: 100),
        'email': InputSanitizer.sanitizeEmail(email),
        'photoUrl': InputSanitizer.isValidPhotoField(photoUrl) ? photoUrl : null,
        'customPhotoUrl': InputSanitizer.isValidPhotoField(customPhotoUrl)
            ? customPhotoUrl
            : null,
        'photoRemoved': photoRemoved,
        'roleLabel': roleLabel != null
            ? InputSanitizer.sanitizePlainText(roleLabel, maxLength: 80)
            : null,
        'phone': phone != null ? InputSanitizer.sanitizePhone(phone) : null,
        'provider': provider.storageKey,
        'updatedAtIso': DateTime.now().toUtc().toIso8601String(),
      };

  AuthUserModel copyWith({
    String? name,
    String? email,
    String? photoUrl,
    bool clearPhotoUrl = false,
    String? customPhotoUrl,
    bool clearCustomPhoto = false,
    bool? photoRemoved,
    String? roleLabel,
    String? phone,
  }) {
    return AuthUserModel(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
      customPhotoUrl:
          clearCustomPhoto ? null : (customPhotoUrl ?? this.customPhotoUrl),
      photoRemoved: photoRemoved ?? this.photoRemoved,
      roleLabel: roleLabel ?? this.roleLabel,
      phone: phone ?? this.phone,
      provider: provider,
    );
  }
}

@immutable
class UserPermissionsConsent {
  const UserPermissionsConsent({
    required this.geolocationGranted,
    required this.cookiesAccepted,
    required this.weatherAlertsAccepted,
    required this.telemetryAccepted,
    required this.acceptedAtUtc,
  });

  factory UserPermissionsConsent.fromJson(Map<String, dynamic> json) {
    final rawDate = json['acceptedAt'];
    final parsed = rawDate is String ? DateTime.tryParse(rawDate)?.toUtc() : null;
    return UserPermissionsConsent(
      geolocationGranted: json['geolocationGranted'] == true,
      cookiesAccepted: json['cookiesAccepted'] == true,
      weatherAlertsAccepted: json['weatherAlertsAccepted'] == true,
      telemetryAccepted: json['telemetryAccepted'] == true,
      acceptedAtUtc: parsed ?? DateTime.now().toUtc(),
    );
  }

  final bool geolocationGranted;
  final bool cookiesAccepted;
  final bool weatherAlertsAccepted;
  final bool telemetryAccepted;
  final DateTime acceptedAtUtc;

  Map<String, dynamic> toJson() => {
        'geolocationGranted': geolocationGranted,
        'cookiesAccepted': cookiesAccepted,
        'weatherAlertsAccepted': weatherAlertsAccepted,
        'telemetryAccepted': telemetryAccepted,
        'acceptedAt': acceptedAtUtc.toIso8601String(),
      };
}

/// Modelo unificado oficial de localizacao/talhao (`users/{uid}/locations/{id}` — Q6).
/// Substitui a duplicidade legada `field.repository.ts` + `auth.repository.ts`.
@immutable
class SavedLocationModel {
  const SavedLocationModel({
    required this.id,
    required this.accountId,
    required this.cep,
    required this.propertyName,
    required this.city,
    required this.stateUf,
    required this.neighborhood,
    required this.streetOrReference,
    required this.cropName,
    required this.crops,
    required this.areaHa,
    required this.latitude,
    required this.longitude,
    required this.registeredAtUtc,
    required this.updatedAtUtc,
    this.ibgeCode,
    this.isActive = false,
    this.isDeleted = false,
    this.revision = 0,
    this.syncStatus = 'pending',
    this.deviceId,
  });

  /// Parsing defensivo a partir de documentos Firestore (`users/{uid}/locations/{id}`)
  /// ou JSON local legado (`user_locations_<uid>`).
  static SavedLocationModel? tryFromJson(
    Map<String, dynamic> json, {
    required String id,
    required String accountId,
  }) {
    final lat = InputSanitizer.parseDouble(json['latitude']);
    final lon = InputSanitizer.parseDouble(json['longitude']);
    if (!InputSanitizer.isValidCoordinates(lat, lon)) {
      return null;
    }

    final rawCrops = json['crops'];
    final parsedCrops = rawCrops is List
        ? rawCrops
            .map((e) => InputSanitizer.sanitizePlainText(e, maxLength: 60))
            .where((e) => e.isNotEmpty)
            .take(20)
            .toList(growable: false)
        : const <String>[];

    final cropName = InputSanitizer.sanitizePlainText(
      json['cropName'] ?? json['primaryCrop'],
      maxLength: 80,
    );
    final rawUf = InputSanitizer.normalizeBrazilianUf(
      (json['state'] ?? json['stateUf'])?.toString(),
    );
    final regDate = DateTime.tryParse(
          (json['registeredAt'] ?? '').toString(),
        )?.toUtc() ??
        DateTime.now().toUtc();
    final updDate = DateTime.tryParse(
          (json['updatedAtIso'] ?? json['updatedAt'] ?? '').toString(),
        )?.toUtc() ??
        regDate;
    final areaRaw = InputSanitizer.parseDouble(json['areaHa']) ?? 0;

    return SavedLocationModel(
      id: InputSanitizer.sanitizeSafeId(id, maxLength: 64),
      accountId: accountId,
      cep: InputSanitizer.sanitizeCep(json['cep']),
      propertyName: InputSanitizer.sanitizePlainText(
        json['propertyName'],
        maxLength: 100,
      ),
      city: InputSanitizer.sanitizePlainText(json['city'], maxLength: 100),
      stateUf: rawUf,
      ibgeCode: _optionalDigits(json['ibgeCode']),
      neighborhood: InputSanitizer.sanitizePlainText(
        json['neighborhood'],
        maxLength: 80,
      ),
      streetOrReference: InputSanitizer.sanitizePlainText(
        json['streetOrReference'],
        maxLength: 180,
      ),
      cropName: cropName.isNotEmpty
          ? cropName
          : (parsedCrops.isNotEmpty ? parsedCrops.first : ''),
      crops: parsedCrops,
      areaHa: areaRaw.clamp(0.0, 500000.0),
      latitude: (lat! * 100000).round() / 100000,
      longitude: (lon! * 100000).round() / 100000,
      registeredAtUtc: regDate,
      updatedAtUtc: updDate,
      isActive: json['isActive'] == true,
      isDeleted: json['isDeleted'] == true,
      revision: InputSanitizer.parseInt(json['revision']) ?? 0,
      syncStatus: (json['syncStatus'] ?? 'synced').toString(),
      deviceId: json['deviceId']?.toString(),
    );
  }

  final String id;
  final String accountId;
  final String cep;
  final String propertyName;
  final String city;
  final String stateUf;
  final String? ibgeCode;
  final String neighborhood;
  final String streetOrReference;
  final String cropName;
  final List<String> crops;
  final double areaHa;
  final double latitude;
  final double longitude;
  final DateTime registeredAtUtc;
  final DateTime updatedAtUtc;
  final bool isActive;
  final bool isDeleted;
  final int revision;
  final String syncStatus;
  final String? deviceId;

  /// Lista normalizada de culturas individuais, separando strings legadas
  /// concatenadas (ex.: `"Cafe Conilon, Cacau"` -> `["Cafe Conilon", "Cacau"]`).
  List<String> get individualCrops {
    final seen = <String>{};
    final result = <String>[];
    void addRaw(String raw) {
      for (final part in raw.split(RegExp(r'[,;•|]'))) {
        final clean = part.trim();
        if (clean.isEmpty) continue;
        final key = InputSanitizer.normalizeSearchText(clean);
        if (key.isEmpty || !seen.add(key)) continue;
        result.add(clean);
      }
    }

    for (final c in crops) {
      addRaw(c);
    }
    addRaw(cropName);
    return result;
  }

  /// Propriedade principal espelhada em `users/{uid}.location`, que o site le.
  Map<String, dynamic> toUserDocumentLocation() => {
        'cep': cep,
        'propertyName': propertyName,
        'city': city,
        'state': stateUf,
        'ibgeCode': ibgeCode,
        'neighborhood': neighborhood,
        'streetOrReference': streetOrReference,
        'cropName': cropName,
        'crops': crops,
        'areaHa': areaHa,
        'latitude': latitude,
        'longitude': longitude,
        'registeredAt': registeredAtUtc.toIso8601String(),
      };

  /// Mapa estritamente compativel com `isValidLocationPayload()` (<= 28 campos).
  Map<String, dynamic> toFirestorePayload({required String uid}) => {
        'id': id,
        'uid': uid,
        'cep': InputSanitizer.sanitizeCep(cep),
        'propertyName':
            InputSanitizer.sanitizePlainText(propertyName, maxLength: 100),
        'city': InputSanitizer.sanitizePlainText(city, maxLength: 100),
        'state': InputSanitizer.normalizeBrazilianUf(stateUf),
        'ibgeCode': ibgeCode,
        'neighborhood':
            InputSanitizer.sanitizePlainText(neighborhood, maxLength: 80),
        'streetOrReference': InputSanitizer.sanitizePlainText(
          streetOrReference,
          maxLength: 180,
        ),
        'cropName': InputSanitizer.sanitizePlainText(cropName, maxLength: 80),
        'crops': crops
            .map((c) => InputSanitizer.sanitizePlainText(c, maxLength: 60))
            .where((c) => c.isNotEmpty)
            .take(20)
            .toList(growable: false),
        'areaHa': areaHa.clamp(0.0, 500000.0),
        'latitude': latitude,
        'longitude': longitude,
        'registeredAt': registeredAtUtc.toIso8601String(),
        'updatedAtIso': updatedAtUtc.toIso8601String(),
        'isActive': isActive,
        if (deviceId != null) 'deviceId': deviceId,
      };

  SavedLocationModel copyWith({
    String? propertyName,
    String? cep,
    String? city,
    String? stateUf,
    String? ibgeCode,
    String? neighborhood,
    String? streetOrReference,
    String? cropName,
    List<String>? crops,
    double? areaHa,
    double? latitude,
    double? longitude,
    DateTime? updatedAtUtc,
    bool? isActive,
    bool? isDeleted,
    int? revision,
    String? syncStatus,
    String? deviceId,
  }) {
    return SavedLocationModel(
      id: id,
      accountId: accountId,
      cep: cep ?? this.cep,
      propertyName: propertyName ?? this.propertyName,
      city: city ?? this.city,
      stateUf: stateUf ?? this.stateUf,
      ibgeCode: ibgeCode ?? this.ibgeCode,
      neighborhood: neighborhood ?? this.neighborhood,
      streetOrReference: streetOrReference ?? this.streetOrReference,
      cropName: cropName ?? this.cropName,
      crops: crops ?? this.crops,
      areaHa: areaHa ?? this.areaHa,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      registeredAtUtc: registeredAtUtc,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
      isActive: isActive ?? this.isActive,
      isDeleted: isDeleted ?? this.isDeleted,
      revision: revision ?? this.revision,
      syncStatus: syncStatus ?? this.syncStatus,
      deviceId: deviceId ?? this.deviceId,
    );
  }
}

@immutable
class CompleteUserRecord {
  const CompleteUserRecord({
    required this.user,
    required this.permissions,
    required this.activeLocation,
    required this.onboardingCompleted,
  });

  final AuthUserModel user;
  final UserPermissionsConsent? permissions;
  final SavedLocationModel? activeLocation;
  final bool onboardingCompleted;

  /// Payload completo, usado apenas ao criar a conta. Para editar o perfil use
  /// [AuthUserModel.toFirestoreProfilePayload], que nao toca na propriedade.
  Map<String, dynamic> toFirestoreUserPayload() {
    final loc = activeLocation;
    return {
      ...user.toFirestoreProfilePayload(),
      'permissions': permissions?.toJson(),
      'location': loc?.toUserDocumentLocation(),
      'crops': loc?.crops ?? const <String>[],
      'onboardingCompleted': onboardingCompleted,
    };
  }
}

String? _safeOptionalPhoto(Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  return InputSanitizer.isValidPhotoField(raw) ? raw : null;
}

String? _optionalText(Object? raw, {required int maxLength}) {
  final cleaned = InputSanitizer.sanitizePlainText(raw, maxLength: maxLength);
  return cleaned.isEmpty ? null : cleaned;
}

String? _optionalPhone(Object? raw) {
  final cleaned = InputSanitizer.sanitizePhone(raw);
  return cleaned.isEmpty ? null : cleaned;
}

String? _optionalDigits(Object? raw) {
  if (raw == null) return null;
  final digits = raw.toString().replaceAll(RegExp(r'\D'), '');
  return digits.isEmpty ? null : digits;
}
