// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LocationsTableTable extends LocationsTable
    with TableInfo<$LocationsTableTable, LocationsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocationsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _propertyNameMeta = const VerificationMeta(
    'propertyName',
  );
  @override
  late final GeneratedColumn<String> propertyName = GeneratedColumn<String>(
    'property_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cepMeta = const VerificationMeta('cep');
  @override
  late final GeneratedColumn<String> cep = GeneratedColumn<String>(
    'cep',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cityMeta = const VerificationMeta('city');
  @override
  late final GeneratedColumn<String> city = GeneratedColumn<String>(
    'city',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateUfMeta = const VerificationMeta(
    'stateUf',
  );
  @override
  late final GeneratedColumn<String> stateUf = GeneratedColumn<String>(
    'state_uf',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ibgeCodeMeta = const VerificationMeta(
    'ibgeCode',
  );
  @override
  late final GeneratedColumn<String> ibgeCode = GeneratedColumn<String>(
    'ibge_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _neighborhoodMeta = const VerificationMeta(
    'neighborhood',
  );
  @override
  late final GeneratedColumn<String> neighborhood = GeneratedColumn<String>(
    'neighborhood',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _streetOrReferenceMeta = const VerificationMeta(
    'streetOrReference',
  );
  @override
  late final GeneratedColumn<String> streetOrReference =
      GeneratedColumn<String>(
        'street_or_reference',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
      );
  static const VerificationMeta _primaryCropMeta = const VerificationMeta(
    'primaryCrop',
  );
  @override
  late final GeneratedColumn<String> primaryCrop = GeneratedColumn<String>(
    'primary_crop',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cropsJsonMeta = const VerificationMeta(
    'cropsJson',
  );
  @override
  late final GeneratedColumn<String> cropsJson = GeneratedColumn<String>(
    'crops_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _areaHaMeta = const VerificationMeta('areaHa');
  @override
  late final GeneratedColumn<double> areaHa = GeneratedColumn<double>(
    'area_ha',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _registeredAtUtcMeta = const VerificationMeta(
    'registeredAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> registeredAtUtc =
      GeneratedColumn<DateTime>(
        'registered_at_utc',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _updatedAtUtcMeta = const VerificationMeta(
    'updatedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAtUtc = GeneratedColumn<DateTime>(
    'updated_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    propertyName,
    cep,
    city,
    stateUf,
    ibgeCode,
    neighborhood,
    streetOrReference,
    primaryCrop,
    cropsJson,
    areaHa,
    latitude,
    longitude,
    isActive,
    isDeleted,
    registeredAtUtc,
    updatedAtUtc,
    revision,
    syncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'locations';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocationsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('property_name')) {
      context.handle(
        _propertyNameMeta,
        propertyName.isAcceptableOrUnknown(
          data['property_name']!,
          _propertyNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_propertyNameMeta);
    }
    if (data.containsKey('cep')) {
      context.handle(
        _cepMeta,
        cep.isAcceptableOrUnknown(data['cep']!, _cepMeta),
      );
    } else if (isInserting) {
      context.missing(_cepMeta);
    }
    if (data.containsKey('city')) {
      context.handle(
        _cityMeta,
        city.isAcceptableOrUnknown(data['city']!, _cityMeta),
      );
    } else if (isInserting) {
      context.missing(_cityMeta);
    }
    if (data.containsKey('state_uf')) {
      context.handle(
        _stateUfMeta,
        stateUf.isAcceptableOrUnknown(data['state_uf']!, _stateUfMeta),
      );
    } else if (isInserting) {
      context.missing(_stateUfMeta);
    }
    if (data.containsKey('ibge_code')) {
      context.handle(
        _ibgeCodeMeta,
        ibgeCode.isAcceptableOrUnknown(data['ibge_code']!, _ibgeCodeMeta),
      );
    }
    if (data.containsKey('neighborhood')) {
      context.handle(
        _neighborhoodMeta,
        neighborhood.isAcceptableOrUnknown(
          data['neighborhood']!,
          _neighborhoodMeta,
        ),
      );
    }
    if (data.containsKey('street_or_reference')) {
      context.handle(
        _streetOrReferenceMeta,
        streetOrReference.isAcceptableOrUnknown(
          data['street_or_reference']!,
          _streetOrReferenceMeta,
        ),
      );
    }
    if (data.containsKey('primary_crop')) {
      context.handle(
        _primaryCropMeta,
        primaryCrop.isAcceptableOrUnknown(
          data['primary_crop']!,
          _primaryCropMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_primaryCropMeta);
    }
    if (data.containsKey('crops_json')) {
      context.handle(
        _cropsJsonMeta,
        cropsJson.isAcceptableOrUnknown(data['crops_json']!, _cropsJsonMeta),
      );
    }
    if (data.containsKey('area_ha')) {
      context.handle(
        _areaHaMeta,
        areaHa.isAcceptableOrUnknown(data['area_ha']!, _areaHaMeta),
      );
    } else if (isInserting) {
      context.missing(_areaHaMeta);
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_latitudeMeta);
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_longitudeMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    if (data.containsKey('registered_at_utc')) {
      context.handle(
        _registeredAtUtcMeta,
        registeredAtUtc.isAcceptableOrUnknown(
          data['registered_at_utc']!,
          _registeredAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_registeredAtUtcMeta);
    }
    if (data.containsKey('updated_at_utc')) {
      context.handle(
        _updatedAtUtcMeta,
        updatedAtUtc.isAcceptableOrUnknown(
          data['updated_at_utc']!,
          _updatedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtUtcMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocationsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocationsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      propertyName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}property_name'],
      )!,
      cep: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cep'],
      )!,
      city: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}city'],
      )!,
      stateUf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state_uf'],
      )!,
      ibgeCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ibge_code'],
      ),
      neighborhood: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}neighborhood'],
      )!,
      streetOrReference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}street_or_reference'],
      )!,
      primaryCrop: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}primary_crop'],
      )!,
      cropsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}crops_json'],
      )!,
      areaHa: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}area_ha'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      )!,
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
      registeredAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}registered_at_utc'],
      )!,
      updatedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at_utc'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
    );
  }

  @override
  $LocationsTableTable createAlias(String alias) {
    return $LocationsTableTable(attachedDatabase, alias);
  }
}

class LocationsTableData extends DataClass
    implements Insertable<LocationsTableData> {
  final String id;
  final String accountId;
  final String propertyName;
  final String cep;
  final String city;
  final String stateUf;
  final String? ibgeCode;
  final String neighborhood;
  final String streetOrReference;
  final String primaryCrop;
  final String cropsJson;
  final double areaHa;
  final double latitude;
  final double longitude;
  final bool isActive;
  final bool isDeleted;
  final DateTime registeredAtUtc;
  final DateTime updatedAtUtc;
  final int revision;
  final String syncStatus;
  const LocationsTableData({
    required this.id,
    required this.accountId,
    required this.propertyName,
    required this.cep,
    required this.city,
    required this.stateUf,
    this.ibgeCode,
    required this.neighborhood,
    required this.streetOrReference,
    required this.primaryCrop,
    required this.cropsJson,
    required this.areaHa,
    required this.latitude,
    required this.longitude,
    required this.isActive,
    required this.isDeleted,
    required this.registeredAtUtc,
    required this.updatedAtUtc,
    required this.revision,
    required this.syncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['property_name'] = Variable<String>(propertyName);
    map['cep'] = Variable<String>(cep);
    map['city'] = Variable<String>(city);
    map['state_uf'] = Variable<String>(stateUf);
    if (!nullToAbsent || ibgeCode != null) {
      map['ibge_code'] = Variable<String>(ibgeCode);
    }
    map['neighborhood'] = Variable<String>(neighborhood);
    map['street_or_reference'] = Variable<String>(streetOrReference);
    map['primary_crop'] = Variable<String>(primaryCrop);
    map['crops_json'] = Variable<String>(cropsJson);
    map['area_ha'] = Variable<double>(areaHa);
    map['latitude'] = Variable<double>(latitude);
    map['longitude'] = Variable<double>(longitude);
    map['is_active'] = Variable<bool>(isActive);
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['registered_at_utc'] = Variable<DateTime>(registeredAtUtc);
    map['updated_at_utc'] = Variable<DateTime>(updatedAtUtc);
    map['revision'] = Variable<int>(revision);
    map['sync_status'] = Variable<String>(syncStatus);
    return map;
  }

  LocationsTableCompanion toCompanion(bool nullToAbsent) {
    return LocationsTableCompanion(
      id: Value(id),
      accountId: Value(accountId),
      propertyName: Value(propertyName),
      cep: Value(cep),
      city: Value(city),
      stateUf: Value(stateUf),
      ibgeCode: ibgeCode == null && nullToAbsent
          ? const Value.absent()
          : Value(ibgeCode),
      neighborhood: Value(neighborhood),
      streetOrReference: Value(streetOrReference),
      primaryCrop: Value(primaryCrop),
      cropsJson: Value(cropsJson),
      areaHa: Value(areaHa),
      latitude: Value(latitude),
      longitude: Value(longitude),
      isActive: Value(isActive),
      isDeleted: Value(isDeleted),
      registeredAtUtc: Value(registeredAtUtc),
      updatedAtUtc: Value(updatedAtUtc),
      revision: Value(revision),
      syncStatus: Value(syncStatus),
    );
  }

  factory LocationsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocationsTableData(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      propertyName: serializer.fromJson<String>(json['propertyName']),
      cep: serializer.fromJson<String>(json['cep']),
      city: serializer.fromJson<String>(json['city']),
      stateUf: serializer.fromJson<String>(json['stateUf']),
      ibgeCode: serializer.fromJson<String?>(json['ibgeCode']),
      neighborhood: serializer.fromJson<String>(json['neighborhood']),
      streetOrReference: serializer.fromJson<String>(json['streetOrReference']),
      primaryCrop: serializer.fromJson<String>(json['primaryCrop']),
      cropsJson: serializer.fromJson<String>(json['cropsJson']),
      areaHa: serializer.fromJson<double>(json['areaHa']),
      latitude: serializer.fromJson<double>(json['latitude']),
      longitude: serializer.fromJson<double>(json['longitude']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      registeredAtUtc: serializer.fromJson<DateTime>(json['registeredAtUtc']),
      updatedAtUtc: serializer.fromJson<DateTime>(json['updatedAtUtc']),
      revision: serializer.fromJson<int>(json['revision']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'propertyName': serializer.toJson<String>(propertyName),
      'cep': serializer.toJson<String>(cep),
      'city': serializer.toJson<String>(city),
      'stateUf': serializer.toJson<String>(stateUf),
      'ibgeCode': serializer.toJson<String?>(ibgeCode),
      'neighborhood': serializer.toJson<String>(neighborhood),
      'streetOrReference': serializer.toJson<String>(streetOrReference),
      'primaryCrop': serializer.toJson<String>(primaryCrop),
      'cropsJson': serializer.toJson<String>(cropsJson),
      'areaHa': serializer.toJson<double>(areaHa),
      'latitude': serializer.toJson<double>(latitude),
      'longitude': serializer.toJson<double>(longitude),
      'isActive': serializer.toJson<bool>(isActive),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'registeredAtUtc': serializer.toJson<DateTime>(registeredAtUtc),
      'updatedAtUtc': serializer.toJson<DateTime>(updatedAtUtc),
      'revision': serializer.toJson<int>(revision),
      'syncStatus': serializer.toJson<String>(syncStatus),
    };
  }

  LocationsTableData copyWith({
    String? id,
    String? accountId,
    String? propertyName,
    String? cep,
    String? city,
    String? stateUf,
    Value<String?> ibgeCode = const Value.absent(),
    String? neighborhood,
    String? streetOrReference,
    String? primaryCrop,
    String? cropsJson,
    double? areaHa,
    double? latitude,
    double? longitude,
    bool? isActive,
    bool? isDeleted,
    DateTime? registeredAtUtc,
    DateTime? updatedAtUtc,
    int? revision,
    String? syncStatus,
  }) => LocationsTableData(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    propertyName: propertyName ?? this.propertyName,
    cep: cep ?? this.cep,
    city: city ?? this.city,
    stateUf: stateUf ?? this.stateUf,
    ibgeCode: ibgeCode.present ? ibgeCode.value : this.ibgeCode,
    neighborhood: neighborhood ?? this.neighborhood,
    streetOrReference: streetOrReference ?? this.streetOrReference,
    primaryCrop: primaryCrop ?? this.primaryCrop,
    cropsJson: cropsJson ?? this.cropsJson,
    areaHa: areaHa ?? this.areaHa,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    isActive: isActive ?? this.isActive,
    isDeleted: isDeleted ?? this.isDeleted,
    registeredAtUtc: registeredAtUtc ?? this.registeredAtUtc,
    updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
    revision: revision ?? this.revision,
    syncStatus: syncStatus ?? this.syncStatus,
  );
  LocationsTableData copyWithCompanion(LocationsTableCompanion data) {
    return LocationsTableData(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      propertyName: data.propertyName.present
          ? data.propertyName.value
          : this.propertyName,
      cep: data.cep.present ? data.cep.value : this.cep,
      city: data.city.present ? data.city.value : this.city,
      stateUf: data.stateUf.present ? data.stateUf.value : this.stateUf,
      ibgeCode: data.ibgeCode.present ? data.ibgeCode.value : this.ibgeCode,
      neighborhood: data.neighborhood.present
          ? data.neighborhood.value
          : this.neighborhood,
      streetOrReference: data.streetOrReference.present
          ? data.streetOrReference.value
          : this.streetOrReference,
      primaryCrop: data.primaryCrop.present
          ? data.primaryCrop.value
          : this.primaryCrop,
      cropsJson: data.cropsJson.present ? data.cropsJson.value : this.cropsJson,
      areaHa: data.areaHa.present ? data.areaHa.value : this.areaHa,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      registeredAtUtc: data.registeredAtUtc.present
          ? data.registeredAtUtc.value
          : this.registeredAtUtc,
      updatedAtUtc: data.updatedAtUtc.present
          ? data.updatedAtUtc.value
          : this.updatedAtUtc,
      revision: data.revision.present ? data.revision.value : this.revision,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocationsTableData(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('propertyName: $propertyName, ')
          ..write('cep: $cep, ')
          ..write('city: $city, ')
          ..write('stateUf: $stateUf, ')
          ..write('ibgeCode: $ibgeCode, ')
          ..write('neighborhood: $neighborhood, ')
          ..write('streetOrReference: $streetOrReference, ')
          ..write('primaryCrop: $primaryCrop, ')
          ..write('cropsJson: $cropsJson, ')
          ..write('areaHa: $areaHa, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('isActive: $isActive, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('registeredAtUtc: $registeredAtUtc, ')
          ..write('updatedAtUtc: $updatedAtUtc, ')
          ..write('revision: $revision, ')
          ..write('syncStatus: $syncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    propertyName,
    cep,
    city,
    stateUf,
    ibgeCode,
    neighborhood,
    streetOrReference,
    primaryCrop,
    cropsJson,
    areaHa,
    latitude,
    longitude,
    isActive,
    isDeleted,
    registeredAtUtc,
    updatedAtUtc,
    revision,
    syncStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocationsTableData &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.propertyName == this.propertyName &&
          other.cep == this.cep &&
          other.city == this.city &&
          other.stateUf == this.stateUf &&
          other.ibgeCode == this.ibgeCode &&
          other.neighborhood == this.neighborhood &&
          other.streetOrReference == this.streetOrReference &&
          other.primaryCrop == this.primaryCrop &&
          other.cropsJson == this.cropsJson &&
          other.areaHa == this.areaHa &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.isActive == this.isActive &&
          other.isDeleted == this.isDeleted &&
          other.registeredAtUtc == this.registeredAtUtc &&
          other.updatedAtUtc == this.updatedAtUtc &&
          other.revision == this.revision &&
          other.syncStatus == this.syncStatus);
}

class LocationsTableCompanion extends UpdateCompanion<LocationsTableData> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String> propertyName;
  final Value<String> cep;
  final Value<String> city;
  final Value<String> stateUf;
  final Value<String?> ibgeCode;
  final Value<String> neighborhood;
  final Value<String> streetOrReference;
  final Value<String> primaryCrop;
  final Value<String> cropsJson;
  final Value<double> areaHa;
  final Value<double> latitude;
  final Value<double> longitude;
  final Value<bool> isActive;
  final Value<bool> isDeleted;
  final Value<DateTime> registeredAtUtc;
  final Value<DateTime> updatedAtUtc;
  final Value<int> revision;
  final Value<String> syncStatus;
  final Value<int> rowid;
  const LocationsTableCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.propertyName = const Value.absent(),
    this.cep = const Value.absent(),
    this.city = const Value.absent(),
    this.stateUf = const Value.absent(),
    this.ibgeCode = const Value.absent(),
    this.neighborhood = const Value.absent(),
    this.streetOrReference = const Value.absent(),
    this.primaryCrop = const Value.absent(),
    this.cropsJson = const Value.absent(),
    this.areaHa = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.isActive = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.registeredAtUtc = const Value.absent(),
    this.updatedAtUtc = const Value.absent(),
    this.revision = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocationsTableCompanion.insert({
    required String id,
    required String accountId,
    required String propertyName,
    required String cep,
    required String city,
    required String stateUf,
    this.ibgeCode = const Value.absent(),
    this.neighborhood = const Value.absent(),
    this.streetOrReference = const Value.absent(),
    required String primaryCrop,
    this.cropsJson = const Value.absent(),
    required double areaHa,
    required double latitude,
    required double longitude,
    this.isActive = const Value.absent(),
    this.isDeleted = const Value.absent(),
    required DateTime registeredAtUtc,
    required DateTime updatedAtUtc,
    this.revision = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       propertyName = Value(propertyName),
       cep = Value(cep),
       city = Value(city),
       stateUf = Value(stateUf),
       primaryCrop = Value(primaryCrop),
       areaHa = Value(areaHa),
       latitude = Value(latitude),
       longitude = Value(longitude),
       registeredAtUtc = Value(registeredAtUtc),
       updatedAtUtc = Value(updatedAtUtc);
  static Insertable<LocationsTableData> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? propertyName,
    Expression<String>? cep,
    Expression<String>? city,
    Expression<String>? stateUf,
    Expression<String>? ibgeCode,
    Expression<String>? neighborhood,
    Expression<String>? streetOrReference,
    Expression<String>? primaryCrop,
    Expression<String>? cropsJson,
    Expression<double>? areaHa,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<bool>? isActive,
    Expression<bool>? isDeleted,
    Expression<DateTime>? registeredAtUtc,
    Expression<DateTime>? updatedAtUtc,
    Expression<int>? revision,
    Expression<String>? syncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (propertyName != null) 'property_name': propertyName,
      if (cep != null) 'cep': cep,
      if (city != null) 'city': city,
      if (stateUf != null) 'state_uf': stateUf,
      if (ibgeCode != null) 'ibge_code': ibgeCode,
      if (neighborhood != null) 'neighborhood': neighborhood,
      if (streetOrReference != null) 'street_or_reference': streetOrReference,
      if (primaryCrop != null) 'primary_crop': primaryCrop,
      if (cropsJson != null) 'crops_json': cropsJson,
      if (areaHa != null) 'area_ha': areaHa,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (isActive != null) 'is_active': isActive,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (registeredAtUtc != null) 'registered_at_utc': registeredAtUtc,
      if (updatedAtUtc != null) 'updated_at_utc': updatedAtUtc,
      if (revision != null) 'revision': revision,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocationsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<String>? propertyName,
    Value<String>? cep,
    Value<String>? city,
    Value<String>? stateUf,
    Value<String?>? ibgeCode,
    Value<String>? neighborhood,
    Value<String>? streetOrReference,
    Value<String>? primaryCrop,
    Value<String>? cropsJson,
    Value<double>? areaHa,
    Value<double>? latitude,
    Value<double>? longitude,
    Value<bool>? isActive,
    Value<bool>? isDeleted,
    Value<DateTime>? registeredAtUtc,
    Value<DateTime>? updatedAtUtc,
    Value<int>? revision,
    Value<String>? syncStatus,
    Value<int>? rowid,
  }) {
    return LocationsTableCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      propertyName: propertyName ?? this.propertyName,
      cep: cep ?? this.cep,
      city: city ?? this.city,
      stateUf: stateUf ?? this.stateUf,
      ibgeCode: ibgeCode ?? this.ibgeCode,
      neighborhood: neighborhood ?? this.neighborhood,
      streetOrReference: streetOrReference ?? this.streetOrReference,
      primaryCrop: primaryCrop ?? this.primaryCrop,
      cropsJson: cropsJson ?? this.cropsJson,
      areaHa: areaHa ?? this.areaHa,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isActive: isActive ?? this.isActive,
      isDeleted: isDeleted ?? this.isDeleted,
      registeredAtUtc: registeredAtUtc ?? this.registeredAtUtc,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
      revision: revision ?? this.revision,
      syncStatus: syncStatus ?? this.syncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (propertyName.present) {
      map['property_name'] = Variable<String>(propertyName.value);
    }
    if (cep.present) {
      map['cep'] = Variable<String>(cep.value);
    }
    if (city.present) {
      map['city'] = Variable<String>(city.value);
    }
    if (stateUf.present) {
      map['state_uf'] = Variable<String>(stateUf.value);
    }
    if (ibgeCode.present) {
      map['ibge_code'] = Variable<String>(ibgeCode.value);
    }
    if (neighborhood.present) {
      map['neighborhood'] = Variable<String>(neighborhood.value);
    }
    if (streetOrReference.present) {
      map['street_or_reference'] = Variable<String>(streetOrReference.value);
    }
    if (primaryCrop.present) {
      map['primary_crop'] = Variable<String>(primaryCrop.value);
    }
    if (cropsJson.present) {
      map['crops_json'] = Variable<String>(cropsJson.value);
    }
    if (areaHa.present) {
      map['area_ha'] = Variable<double>(areaHa.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (registeredAtUtc.present) {
      map['registered_at_utc'] = Variable<DateTime>(registeredAtUtc.value);
    }
    if (updatedAtUtc.present) {
      map['updated_at_utc'] = Variable<DateTime>(updatedAtUtc.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocationsTableCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('propertyName: $propertyName, ')
          ..write('cep: $cep, ')
          ..write('city: $city, ')
          ..write('stateUf: $stateUf, ')
          ..write('ibgeCode: $ibgeCode, ')
          ..write('neighborhood: $neighborhood, ')
          ..write('streetOrReference: $streetOrReference, ')
          ..write('primaryCrop: $primaryCrop, ')
          ..write('cropsJson: $cropsJson, ')
          ..write('areaHa: $areaHa, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('isActive: $isActive, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('registeredAtUtc: $registeredAtUtc, ')
          ..write('updatedAtUtc: $updatedAtUtc, ')
          ..write('revision: $revision, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WeatherSnapshotsTableTable extends WeatherSnapshotsTable
    with TableInfo<$WeatherSnapshotsTableTable, WeatherSnapshotsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WeatherSnapshotsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _locationIdMeta = const VerificationMeta(
    'locationId',
  );
  @override
  late final GeneratedColumn<String> locationId = GeneratedColumn<String>(
    'location_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latitudeRoundedMeta = const VerificationMeta(
    'latitudeRounded',
  );
  @override
  late final GeneratedColumn<double> latitudeRounded = GeneratedColumn<double>(
    'latitude_rounded',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _longitudeRoundedMeta = const VerificationMeta(
    'longitudeRounded',
  );
  @override
  late final GeneratedColumn<double> longitudeRounded = GeneratedColumn<double>(
    'longitude_rounded',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceNameMeta = const VerificationMeta(
    'sourceName',
  );
  @override
  late final GeneratedColumn<String> sourceName = GeneratedColumn<String>(
    'source_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtUtcMeta = const VerificationMeta(
    'fetchedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAtUtc = GeneratedColumn<DateTime>(
    'fetched_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _validUntilUtcMeta = const VerificationMeta(
    'validUntilUtc',
  );
  @override
  late final GeneratedColumn<DateTime> validUntilUtc =
      GeneratedColumn<DateTime>(
        'valid_until_utc',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _schemaVersionMeta = const VerificationMeta(
    'schemaVersion',
  );
  @override
  late final GeneratedColumn<int> schemaVersion = GeneratedColumn<int>(
    'schema_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    locationId,
    latitudeRounded,
    longitudeRounded,
    sourceName,
    fetchedAtUtc,
    validUntilUtc,
    payloadJson,
    lastError,
    schemaVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'weather_snapshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<WeatherSnapshotsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('location_id')) {
      context.handle(
        _locationIdMeta,
        locationId.isAcceptableOrUnknown(data['location_id']!, _locationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_locationIdMeta);
    }
    if (data.containsKey('latitude_rounded')) {
      context.handle(
        _latitudeRoundedMeta,
        latitudeRounded.isAcceptableOrUnknown(
          data['latitude_rounded']!,
          _latitudeRoundedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_latitudeRoundedMeta);
    }
    if (data.containsKey('longitude_rounded')) {
      context.handle(
        _longitudeRoundedMeta,
        longitudeRounded.isAcceptableOrUnknown(
          data['longitude_rounded']!,
          _longitudeRoundedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_longitudeRoundedMeta);
    }
    if (data.containsKey('source_name')) {
      context.handle(
        _sourceNameMeta,
        sourceName.isAcceptableOrUnknown(data['source_name']!, _sourceNameMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceNameMeta);
    }
    if (data.containsKey('fetched_at_utc')) {
      context.handle(
        _fetchedAtUtcMeta,
        fetchedAtUtc.isAcceptableOrUnknown(
          data['fetched_at_utc']!,
          _fetchedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtUtcMeta);
    }
    if (data.containsKey('valid_until_utc')) {
      context.handle(
        _validUntilUtcMeta,
        validUntilUtc.isAcceptableOrUnknown(
          data['valid_until_utc']!,
          _validUntilUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_validUntilUtcMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('schema_version')) {
      context.handle(
        _schemaVersionMeta,
        schemaVersion.isAcceptableOrUnknown(
          data['schema_version']!,
          _schemaVersionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WeatherSnapshotsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WeatherSnapshotsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      locationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_id'],
      )!,
      latitudeRounded: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude_rounded'],
      )!,
      longitudeRounded: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude_rounded'],
      )!,
      sourceName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_name'],
      )!,
      fetchedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at_utc'],
      )!,
      validUntilUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}valid_until_utc'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      schemaVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}schema_version'],
      )!,
    );
  }

  @override
  $WeatherSnapshotsTableTable createAlias(String alias) {
    return $WeatherSnapshotsTableTable(attachedDatabase, alias);
  }
}

class WeatherSnapshotsTableData extends DataClass
    implements Insertable<WeatherSnapshotsTableData> {
  final String id;
  final String accountId;
  final String locationId;
  final double latitudeRounded;
  final double longitudeRounded;
  final String sourceName;
  final DateTime fetchedAtUtc;
  final DateTime validUntilUtc;
  final String payloadJson;
  final String? lastError;
  final int schemaVersion;
  const WeatherSnapshotsTableData({
    required this.id,
    required this.accountId,
    required this.locationId,
    required this.latitudeRounded,
    required this.longitudeRounded,
    required this.sourceName,
    required this.fetchedAtUtc,
    required this.validUntilUtc,
    required this.payloadJson,
    this.lastError,
    required this.schemaVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['location_id'] = Variable<String>(locationId);
    map['latitude_rounded'] = Variable<double>(latitudeRounded);
    map['longitude_rounded'] = Variable<double>(longitudeRounded);
    map['source_name'] = Variable<String>(sourceName);
    map['fetched_at_utc'] = Variable<DateTime>(fetchedAtUtc);
    map['valid_until_utc'] = Variable<DateTime>(validUntilUtc);
    map['payload_json'] = Variable<String>(payloadJson);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['schema_version'] = Variable<int>(schemaVersion);
    return map;
  }

  WeatherSnapshotsTableCompanion toCompanion(bool nullToAbsent) {
    return WeatherSnapshotsTableCompanion(
      id: Value(id),
      accountId: Value(accountId),
      locationId: Value(locationId),
      latitudeRounded: Value(latitudeRounded),
      longitudeRounded: Value(longitudeRounded),
      sourceName: Value(sourceName),
      fetchedAtUtc: Value(fetchedAtUtc),
      validUntilUtc: Value(validUntilUtc),
      payloadJson: Value(payloadJson),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      schemaVersion: Value(schemaVersion),
    );
  }

  factory WeatherSnapshotsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WeatherSnapshotsTableData(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      locationId: serializer.fromJson<String>(json['locationId']),
      latitudeRounded: serializer.fromJson<double>(json['latitudeRounded']),
      longitudeRounded: serializer.fromJson<double>(json['longitudeRounded']),
      sourceName: serializer.fromJson<String>(json['sourceName']),
      fetchedAtUtc: serializer.fromJson<DateTime>(json['fetchedAtUtc']),
      validUntilUtc: serializer.fromJson<DateTime>(json['validUntilUtc']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      schemaVersion: serializer.fromJson<int>(json['schemaVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'locationId': serializer.toJson<String>(locationId),
      'latitudeRounded': serializer.toJson<double>(latitudeRounded),
      'longitudeRounded': serializer.toJson<double>(longitudeRounded),
      'sourceName': serializer.toJson<String>(sourceName),
      'fetchedAtUtc': serializer.toJson<DateTime>(fetchedAtUtc),
      'validUntilUtc': serializer.toJson<DateTime>(validUntilUtc),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'lastError': serializer.toJson<String?>(lastError),
      'schemaVersion': serializer.toJson<int>(schemaVersion),
    };
  }

  WeatherSnapshotsTableData copyWith({
    String? id,
    String? accountId,
    String? locationId,
    double? latitudeRounded,
    double? longitudeRounded,
    String? sourceName,
    DateTime? fetchedAtUtc,
    DateTime? validUntilUtc,
    String? payloadJson,
    Value<String?> lastError = const Value.absent(),
    int? schemaVersion,
  }) => WeatherSnapshotsTableData(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    locationId: locationId ?? this.locationId,
    latitudeRounded: latitudeRounded ?? this.latitudeRounded,
    longitudeRounded: longitudeRounded ?? this.longitudeRounded,
    sourceName: sourceName ?? this.sourceName,
    fetchedAtUtc: fetchedAtUtc ?? this.fetchedAtUtc,
    validUntilUtc: validUntilUtc ?? this.validUntilUtc,
    payloadJson: payloadJson ?? this.payloadJson,
    lastError: lastError.present ? lastError.value : this.lastError,
    schemaVersion: schemaVersion ?? this.schemaVersion,
  );
  WeatherSnapshotsTableData copyWithCompanion(
    WeatherSnapshotsTableCompanion data,
  ) {
    return WeatherSnapshotsTableData(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      locationId: data.locationId.present
          ? data.locationId.value
          : this.locationId,
      latitudeRounded: data.latitudeRounded.present
          ? data.latitudeRounded.value
          : this.latitudeRounded,
      longitudeRounded: data.longitudeRounded.present
          ? data.longitudeRounded.value
          : this.longitudeRounded,
      sourceName: data.sourceName.present
          ? data.sourceName.value
          : this.sourceName,
      fetchedAtUtc: data.fetchedAtUtc.present
          ? data.fetchedAtUtc.value
          : this.fetchedAtUtc,
      validUntilUtc: data.validUntilUtc.present
          ? data.validUntilUtc.value
          : this.validUntilUtc,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      schemaVersion: data.schemaVersion.present
          ? data.schemaVersion.value
          : this.schemaVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WeatherSnapshotsTableData(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('locationId: $locationId, ')
          ..write('latitudeRounded: $latitudeRounded, ')
          ..write('longitudeRounded: $longitudeRounded, ')
          ..write('sourceName: $sourceName, ')
          ..write('fetchedAtUtc: $fetchedAtUtc, ')
          ..write('validUntilUtc: $validUntilUtc, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('lastError: $lastError, ')
          ..write('schemaVersion: $schemaVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    locationId,
    latitudeRounded,
    longitudeRounded,
    sourceName,
    fetchedAtUtc,
    validUntilUtc,
    payloadJson,
    lastError,
    schemaVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WeatherSnapshotsTableData &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.locationId == this.locationId &&
          other.latitudeRounded == this.latitudeRounded &&
          other.longitudeRounded == this.longitudeRounded &&
          other.sourceName == this.sourceName &&
          other.fetchedAtUtc == this.fetchedAtUtc &&
          other.validUntilUtc == this.validUntilUtc &&
          other.payloadJson == this.payloadJson &&
          other.lastError == this.lastError &&
          other.schemaVersion == this.schemaVersion);
}

class WeatherSnapshotsTableCompanion
    extends UpdateCompanion<WeatherSnapshotsTableData> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String> locationId;
  final Value<double> latitudeRounded;
  final Value<double> longitudeRounded;
  final Value<String> sourceName;
  final Value<DateTime> fetchedAtUtc;
  final Value<DateTime> validUntilUtc;
  final Value<String> payloadJson;
  final Value<String?> lastError;
  final Value<int> schemaVersion;
  final Value<int> rowid;
  const WeatherSnapshotsTableCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.locationId = const Value.absent(),
    this.latitudeRounded = const Value.absent(),
    this.longitudeRounded = const Value.absent(),
    this.sourceName = const Value.absent(),
    this.fetchedAtUtc = const Value.absent(),
    this.validUntilUtc = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.lastError = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WeatherSnapshotsTableCompanion.insert({
    required String id,
    required String accountId,
    required String locationId,
    required double latitudeRounded,
    required double longitudeRounded,
    required String sourceName,
    required DateTime fetchedAtUtc,
    required DateTime validUntilUtc,
    required String payloadJson,
    this.lastError = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       locationId = Value(locationId),
       latitudeRounded = Value(latitudeRounded),
       longitudeRounded = Value(longitudeRounded),
       sourceName = Value(sourceName),
       fetchedAtUtc = Value(fetchedAtUtc),
       validUntilUtc = Value(validUntilUtc),
       payloadJson = Value(payloadJson);
  static Insertable<WeatherSnapshotsTableData> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? locationId,
    Expression<double>? latitudeRounded,
    Expression<double>? longitudeRounded,
    Expression<String>? sourceName,
    Expression<DateTime>? fetchedAtUtc,
    Expression<DateTime>? validUntilUtc,
    Expression<String>? payloadJson,
    Expression<String>? lastError,
    Expression<int>? schemaVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (locationId != null) 'location_id': locationId,
      if (latitudeRounded != null) 'latitude_rounded': latitudeRounded,
      if (longitudeRounded != null) 'longitude_rounded': longitudeRounded,
      if (sourceName != null) 'source_name': sourceName,
      if (fetchedAtUtc != null) 'fetched_at_utc': fetchedAtUtc,
      if (validUntilUtc != null) 'valid_until_utc': validUntilUtc,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (lastError != null) 'last_error': lastError,
      if (schemaVersion != null) 'schema_version': schemaVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WeatherSnapshotsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<String>? locationId,
    Value<double>? latitudeRounded,
    Value<double>? longitudeRounded,
    Value<String>? sourceName,
    Value<DateTime>? fetchedAtUtc,
    Value<DateTime>? validUntilUtc,
    Value<String>? payloadJson,
    Value<String?>? lastError,
    Value<int>? schemaVersion,
    Value<int>? rowid,
  }) {
    return WeatherSnapshotsTableCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      locationId: locationId ?? this.locationId,
      latitudeRounded: latitudeRounded ?? this.latitudeRounded,
      longitudeRounded: longitudeRounded ?? this.longitudeRounded,
      sourceName: sourceName ?? this.sourceName,
      fetchedAtUtc: fetchedAtUtc ?? this.fetchedAtUtc,
      validUntilUtc: validUntilUtc ?? this.validUntilUtc,
      payloadJson: payloadJson ?? this.payloadJson,
      lastError: lastError ?? this.lastError,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (locationId.present) {
      map['location_id'] = Variable<String>(locationId.value);
    }
    if (latitudeRounded.present) {
      map['latitude_rounded'] = Variable<double>(latitudeRounded.value);
    }
    if (longitudeRounded.present) {
      map['longitude_rounded'] = Variable<double>(longitudeRounded.value);
    }
    if (sourceName.present) {
      map['source_name'] = Variable<String>(sourceName.value);
    }
    if (fetchedAtUtc.present) {
      map['fetched_at_utc'] = Variable<DateTime>(fetchedAtUtc.value);
    }
    if (validUntilUtc.present) {
      map['valid_until_utc'] = Variable<DateTime>(validUntilUtc.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (schemaVersion.present) {
      map['schema_version'] = Variable<int>(schemaVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WeatherSnapshotsTableCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('locationId: $locationId, ')
          ..write('latitudeRounded: $latitudeRounded, ')
          ..write('longitudeRounded: $longitudeRounded, ')
          ..write('sourceName: $sourceName, ')
          ..write('fetchedAtUtc: $fetchedAtUtc, ')
          ..write('validUntilUtc: $validUntilUtc, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('lastError: $lastError, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OfficialAlertsTableTable extends OfficialAlertsTable
    with TableInfo<$OfficialAlertsTableTable, OfficialAlertsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OfficialAlertsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateUfMeta = const VerificationMeta(
    'stateUf',
  );
  @override
  late final GeneratedColumn<String> stateUf = GeneratedColumn<String>(
    'state_uf',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _issuerOrgMeta = const VerificationMeta(
    'issuerOrg',
  );
  @override
  late final GeneratedColumn<String> issuerOrg = GeneratedColumn<String>(
    'issuer_org',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventMeta = const VerificationMeta('event');
  @override
  late final GeneratedColumn<String> event = GeneratedColumn<String>(
    'event',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _severityMeta = const VerificationMeta(
    'severity',
  );
  @override
  late final GeneratedColumn<String> severity = GeneratedColumn<String>(
    'severity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<int> level = GeneratedColumn<int>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startsAtUtcMeta = const VerificationMeta(
    'startsAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> startsAtUtc = GeneratedColumn<DateTime>(
    'starts_at_utc',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endsAtUtcMeta = const VerificationMeta(
    'endsAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> endsAtUtc = GeneratedColumn<DateTime>(
    'ends_at_utc',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fetchedAtUtcMeta = const VerificationMeta(
    'fetchedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAtUtc = GeneratedColumn<DateTime>(
    'fetched_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isOfficialSourceMeta = const VerificationMeta(
    'isOfficialSource',
  );
  @override
  late final GeneratedColumn<bool> isOfficialSource = GeneratedColumn<bool>(
    'is_official_source',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_official_source" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    stateUf,
    issuerOrg,
    event,
    severity,
    level,
    startsAtUtc,
    endsAtUtc,
    fetchedAtUtc,
    isOfficialSource,
    payloadJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'official_alerts';
  @override
  VerificationContext validateIntegrity(
    Insertable<OfficialAlertsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('state_uf')) {
      context.handle(
        _stateUfMeta,
        stateUf.isAcceptableOrUnknown(data['state_uf']!, _stateUfMeta),
      );
    } else if (isInserting) {
      context.missing(_stateUfMeta);
    }
    if (data.containsKey('issuer_org')) {
      context.handle(
        _issuerOrgMeta,
        issuerOrg.isAcceptableOrUnknown(data['issuer_org']!, _issuerOrgMeta),
      );
    } else if (isInserting) {
      context.missing(_issuerOrgMeta);
    }
    if (data.containsKey('event')) {
      context.handle(
        _eventMeta,
        event.isAcceptableOrUnknown(data['event']!, _eventMeta),
      );
    } else if (isInserting) {
      context.missing(_eventMeta);
    }
    if (data.containsKey('severity')) {
      context.handle(
        _severityMeta,
        severity.isAcceptableOrUnknown(data['severity']!, _severityMeta),
      );
    } else if (isInserting) {
      context.missing(_severityMeta);
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('starts_at_utc')) {
      context.handle(
        _startsAtUtcMeta,
        startsAtUtc.isAcceptableOrUnknown(
          data['starts_at_utc']!,
          _startsAtUtcMeta,
        ),
      );
    }
    if (data.containsKey('ends_at_utc')) {
      context.handle(
        _endsAtUtcMeta,
        endsAtUtc.isAcceptableOrUnknown(data['ends_at_utc']!, _endsAtUtcMeta),
      );
    }
    if (data.containsKey('fetched_at_utc')) {
      context.handle(
        _fetchedAtUtcMeta,
        fetchedAtUtc.isAcceptableOrUnknown(
          data['fetched_at_utc']!,
          _fetchedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtUtcMeta);
    }
    if (data.containsKey('is_official_source')) {
      context.handle(
        _isOfficialSourceMeta,
        isOfficialSource.isAcceptableOrUnknown(
          data['is_official_source']!,
          _isOfficialSourceMeta,
        ),
      );
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OfficialAlertsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OfficialAlertsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      stateUf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state_uf'],
      )!,
      issuerOrg: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}issuer_org'],
      )!,
      event: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event'],
      )!,
      severity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}severity'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}level'],
      )!,
      startsAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}starts_at_utc'],
      ),
      endsAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ends_at_utc'],
      ),
      fetchedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at_utc'],
      )!,
      isOfficialSource: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_official_source'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
    );
  }

  @override
  $OfficialAlertsTableTable createAlias(String alias) {
    return $OfficialAlertsTableTable(attachedDatabase, alias);
  }
}

class OfficialAlertsTableData extends DataClass
    implements Insertable<OfficialAlertsTableData> {
  final String id;
  final String stateUf;
  final String issuerOrg;
  final String event;
  final String severity;
  final int level;
  final DateTime? startsAtUtc;
  final DateTime? endsAtUtc;
  final DateTime fetchedAtUtc;
  final bool isOfficialSource;
  final String payloadJson;
  const OfficialAlertsTableData({
    required this.id,
    required this.stateUf,
    required this.issuerOrg,
    required this.event,
    required this.severity,
    required this.level,
    this.startsAtUtc,
    this.endsAtUtc,
    required this.fetchedAtUtc,
    required this.isOfficialSource,
    required this.payloadJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['state_uf'] = Variable<String>(stateUf);
    map['issuer_org'] = Variable<String>(issuerOrg);
    map['event'] = Variable<String>(event);
    map['severity'] = Variable<String>(severity);
    map['level'] = Variable<int>(level);
    if (!nullToAbsent || startsAtUtc != null) {
      map['starts_at_utc'] = Variable<DateTime>(startsAtUtc);
    }
    if (!nullToAbsent || endsAtUtc != null) {
      map['ends_at_utc'] = Variable<DateTime>(endsAtUtc);
    }
    map['fetched_at_utc'] = Variable<DateTime>(fetchedAtUtc);
    map['is_official_source'] = Variable<bool>(isOfficialSource);
    map['payload_json'] = Variable<String>(payloadJson);
    return map;
  }

  OfficialAlertsTableCompanion toCompanion(bool nullToAbsent) {
    return OfficialAlertsTableCompanion(
      id: Value(id),
      stateUf: Value(stateUf),
      issuerOrg: Value(issuerOrg),
      event: Value(event),
      severity: Value(severity),
      level: Value(level),
      startsAtUtc: startsAtUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(startsAtUtc),
      endsAtUtc: endsAtUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(endsAtUtc),
      fetchedAtUtc: Value(fetchedAtUtc),
      isOfficialSource: Value(isOfficialSource),
      payloadJson: Value(payloadJson),
    );
  }

  factory OfficialAlertsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OfficialAlertsTableData(
      id: serializer.fromJson<String>(json['id']),
      stateUf: serializer.fromJson<String>(json['stateUf']),
      issuerOrg: serializer.fromJson<String>(json['issuerOrg']),
      event: serializer.fromJson<String>(json['event']),
      severity: serializer.fromJson<String>(json['severity']),
      level: serializer.fromJson<int>(json['level']),
      startsAtUtc: serializer.fromJson<DateTime?>(json['startsAtUtc']),
      endsAtUtc: serializer.fromJson<DateTime?>(json['endsAtUtc']),
      fetchedAtUtc: serializer.fromJson<DateTime>(json['fetchedAtUtc']),
      isOfficialSource: serializer.fromJson<bool>(json['isOfficialSource']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'stateUf': serializer.toJson<String>(stateUf),
      'issuerOrg': serializer.toJson<String>(issuerOrg),
      'event': serializer.toJson<String>(event),
      'severity': serializer.toJson<String>(severity),
      'level': serializer.toJson<int>(level),
      'startsAtUtc': serializer.toJson<DateTime?>(startsAtUtc),
      'endsAtUtc': serializer.toJson<DateTime?>(endsAtUtc),
      'fetchedAtUtc': serializer.toJson<DateTime>(fetchedAtUtc),
      'isOfficialSource': serializer.toJson<bool>(isOfficialSource),
      'payloadJson': serializer.toJson<String>(payloadJson),
    };
  }

  OfficialAlertsTableData copyWith({
    String? id,
    String? stateUf,
    String? issuerOrg,
    String? event,
    String? severity,
    int? level,
    Value<DateTime?> startsAtUtc = const Value.absent(),
    Value<DateTime?> endsAtUtc = const Value.absent(),
    DateTime? fetchedAtUtc,
    bool? isOfficialSource,
    String? payloadJson,
  }) => OfficialAlertsTableData(
    id: id ?? this.id,
    stateUf: stateUf ?? this.stateUf,
    issuerOrg: issuerOrg ?? this.issuerOrg,
    event: event ?? this.event,
    severity: severity ?? this.severity,
    level: level ?? this.level,
    startsAtUtc: startsAtUtc.present ? startsAtUtc.value : this.startsAtUtc,
    endsAtUtc: endsAtUtc.present ? endsAtUtc.value : this.endsAtUtc,
    fetchedAtUtc: fetchedAtUtc ?? this.fetchedAtUtc,
    isOfficialSource: isOfficialSource ?? this.isOfficialSource,
    payloadJson: payloadJson ?? this.payloadJson,
  );
  OfficialAlertsTableData copyWithCompanion(OfficialAlertsTableCompanion data) {
    return OfficialAlertsTableData(
      id: data.id.present ? data.id.value : this.id,
      stateUf: data.stateUf.present ? data.stateUf.value : this.stateUf,
      issuerOrg: data.issuerOrg.present ? data.issuerOrg.value : this.issuerOrg,
      event: data.event.present ? data.event.value : this.event,
      severity: data.severity.present ? data.severity.value : this.severity,
      level: data.level.present ? data.level.value : this.level,
      startsAtUtc: data.startsAtUtc.present
          ? data.startsAtUtc.value
          : this.startsAtUtc,
      endsAtUtc: data.endsAtUtc.present ? data.endsAtUtc.value : this.endsAtUtc,
      fetchedAtUtc: data.fetchedAtUtc.present
          ? data.fetchedAtUtc.value
          : this.fetchedAtUtc,
      isOfficialSource: data.isOfficialSource.present
          ? data.isOfficialSource.value
          : this.isOfficialSource,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OfficialAlertsTableData(')
          ..write('id: $id, ')
          ..write('stateUf: $stateUf, ')
          ..write('issuerOrg: $issuerOrg, ')
          ..write('event: $event, ')
          ..write('severity: $severity, ')
          ..write('level: $level, ')
          ..write('startsAtUtc: $startsAtUtc, ')
          ..write('endsAtUtc: $endsAtUtc, ')
          ..write('fetchedAtUtc: $fetchedAtUtc, ')
          ..write('isOfficialSource: $isOfficialSource, ')
          ..write('payloadJson: $payloadJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    stateUf,
    issuerOrg,
    event,
    severity,
    level,
    startsAtUtc,
    endsAtUtc,
    fetchedAtUtc,
    isOfficialSource,
    payloadJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OfficialAlertsTableData &&
          other.id == this.id &&
          other.stateUf == this.stateUf &&
          other.issuerOrg == this.issuerOrg &&
          other.event == this.event &&
          other.severity == this.severity &&
          other.level == this.level &&
          other.startsAtUtc == this.startsAtUtc &&
          other.endsAtUtc == this.endsAtUtc &&
          other.fetchedAtUtc == this.fetchedAtUtc &&
          other.isOfficialSource == this.isOfficialSource &&
          other.payloadJson == this.payloadJson);
}

class OfficialAlertsTableCompanion
    extends UpdateCompanion<OfficialAlertsTableData> {
  final Value<String> id;
  final Value<String> stateUf;
  final Value<String> issuerOrg;
  final Value<String> event;
  final Value<String> severity;
  final Value<int> level;
  final Value<DateTime?> startsAtUtc;
  final Value<DateTime?> endsAtUtc;
  final Value<DateTime> fetchedAtUtc;
  final Value<bool> isOfficialSource;
  final Value<String> payloadJson;
  final Value<int> rowid;
  const OfficialAlertsTableCompanion({
    this.id = const Value.absent(),
    this.stateUf = const Value.absent(),
    this.issuerOrg = const Value.absent(),
    this.event = const Value.absent(),
    this.severity = const Value.absent(),
    this.level = const Value.absent(),
    this.startsAtUtc = const Value.absent(),
    this.endsAtUtc = const Value.absent(),
    this.fetchedAtUtc = const Value.absent(),
    this.isOfficialSource = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OfficialAlertsTableCompanion.insert({
    required String id,
    required String stateUf,
    required String issuerOrg,
    required String event,
    required String severity,
    required int level,
    this.startsAtUtc = const Value.absent(),
    this.endsAtUtc = const Value.absent(),
    required DateTime fetchedAtUtc,
    this.isOfficialSource = const Value.absent(),
    required String payloadJson,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       stateUf = Value(stateUf),
       issuerOrg = Value(issuerOrg),
       event = Value(event),
       severity = Value(severity),
       level = Value(level),
       fetchedAtUtc = Value(fetchedAtUtc),
       payloadJson = Value(payloadJson);
  static Insertable<OfficialAlertsTableData> custom({
    Expression<String>? id,
    Expression<String>? stateUf,
    Expression<String>? issuerOrg,
    Expression<String>? event,
    Expression<String>? severity,
    Expression<int>? level,
    Expression<DateTime>? startsAtUtc,
    Expression<DateTime>? endsAtUtc,
    Expression<DateTime>? fetchedAtUtc,
    Expression<bool>? isOfficialSource,
    Expression<String>? payloadJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (stateUf != null) 'state_uf': stateUf,
      if (issuerOrg != null) 'issuer_org': issuerOrg,
      if (event != null) 'event': event,
      if (severity != null) 'severity': severity,
      if (level != null) 'level': level,
      if (startsAtUtc != null) 'starts_at_utc': startsAtUtc,
      if (endsAtUtc != null) 'ends_at_utc': endsAtUtc,
      if (fetchedAtUtc != null) 'fetched_at_utc': fetchedAtUtc,
      if (isOfficialSource != null) 'is_official_source': isOfficialSource,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OfficialAlertsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? stateUf,
    Value<String>? issuerOrg,
    Value<String>? event,
    Value<String>? severity,
    Value<int>? level,
    Value<DateTime?>? startsAtUtc,
    Value<DateTime?>? endsAtUtc,
    Value<DateTime>? fetchedAtUtc,
    Value<bool>? isOfficialSource,
    Value<String>? payloadJson,
    Value<int>? rowid,
  }) {
    return OfficialAlertsTableCompanion(
      id: id ?? this.id,
      stateUf: stateUf ?? this.stateUf,
      issuerOrg: issuerOrg ?? this.issuerOrg,
      event: event ?? this.event,
      severity: severity ?? this.severity,
      level: level ?? this.level,
      startsAtUtc: startsAtUtc ?? this.startsAtUtc,
      endsAtUtc: endsAtUtc ?? this.endsAtUtc,
      fetchedAtUtc: fetchedAtUtc ?? this.fetchedAtUtc,
      isOfficialSource: isOfficialSource ?? this.isOfficialSource,
      payloadJson: payloadJson ?? this.payloadJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (stateUf.present) {
      map['state_uf'] = Variable<String>(stateUf.value);
    }
    if (issuerOrg.present) {
      map['issuer_org'] = Variable<String>(issuerOrg.value);
    }
    if (event.present) {
      map['event'] = Variable<String>(event.value);
    }
    if (severity.present) {
      map['severity'] = Variable<String>(severity.value);
    }
    if (level.present) {
      map['level'] = Variable<int>(level.value);
    }
    if (startsAtUtc.present) {
      map['starts_at_utc'] = Variable<DateTime>(startsAtUtc.value);
    }
    if (endsAtUtc.present) {
      map['ends_at_utc'] = Variable<DateTime>(endsAtUtc.value);
    }
    if (fetchedAtUtc.present) {
      map['fetched_at_utc'] = Variable<DateTime>(fetchedAtUtc.value);
    }
    if (isOfficialSource.present) {
      map['is_official_source'] = Variable<bool>(isOfficialSource.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OfficialAlertsTableCompanion(')
          ..write('id: $id, ')
          ..write('stateUf: $stateUf, ')
          ..write('issuerOrg: $issuerOrg, ')
          ..write('event: $event, ')
          ..write('severity: $severity, ')
          ..write('level: $level, ')
          ..write('startsAtUtc: $startsAtUtc, ')
          ..write('endsAtUtc: $endsAtUtc, ')
          ..write('fetchedAtUtc: $fetchedAtUtc, ')
          ..write('isOfficialSource: $isOfficialSource, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MarketQuotesTableTable extends MarketQuotesTable
    with TableInfo<$MarketQuotesTableTable, MarketQuotesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MarketQuotesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupKindMeta = const VerificationMeta(
    'groupKind',
  );
  @override
  late final GeneratedColumn<String> groupKind = GeneratedColumn<String>(
    'group_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceNameMeta = const VerificationMeta(
    'sourceName',
  );
  @override
  late final GeneratedColumn<String> sourceName = GeneratedColumn<String>(
    'source_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isLiveMeta = const VerificationMeta('isLive');
  @override
  late final GeneratedColumn<bool> isLive = GeneratedColumn<bool>(
    'is_live',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_live" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _fetchedAtUtcMeta = const VerificationMeta(
    'fetchedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAtUtc = GeneratedColumn<DateTime>(
    'fetched_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    groupKind,
    sourceName,
    isLive,
    fetchedAtUtc,
    payloadJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'market_quotes';
  @override
  VerificationContext validateIntegrity(
    Insertable<MarketQuotesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('group_kind')) {
      context.handle(
        _groupKindMeta,
        groupKind.isAcceptableOrUnknown(data['group_kind']!, _groupKindMeta),
      );
    } else if (isInserting) {
      context.missing(_groupKindMeta);
    }
    if (data.containsKey('source_name')) {
      context.handle(
        _sourceNameMeta,
        sourceName.isAcceptableOrUnknown(data['source_name']!, _sourceNameMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceNameMeta);
    }
    if (data.containsKey('is_live')) {
      context.handle(
        _isLiveMeta,
        isLive.isAcceptableOrUnknown(data['is_live']!, _isLiveMeta),
      );
    }
    if (data.containsKey('fetched_at_utc')) {
      context.handle(
        _fetchedAtUtcMeta,
        fetchedAtUtc.isAcceptableOrUnknown(
          data['fetched_at_utc']!,
          _fetchedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtUtcMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MarketQuotesTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MarketQuotesTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      groupKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_kind'],
      )!,
      sourceName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_name'],
      )!,
      isLive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_live'],
      )!,
      fetchedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at_utc'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
    );
  }

  @override
  $MarketQuotesTableTable createAlias(String alias) {
    return $MarketQuotesTableTable(attachedDatabase, alias);
  }
}

class MarketQuotesTableData extends DataClass
    implements Insertable<MarketQuotesTableData> {
  final String id;
  final String groupKind;
  final String sourceName;
  final bool isLive;
  final DateTime fetchedAtUtc;
  final String payloadJson;
  const MarketQuotesTableData({
    required this.id,
    required this.groupKind,
    required this.sourceName,
    required this.isLive,
    required this.fetchedAtUtc,
    required this.payloadJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['group_kind'] = Variable<String>(groupKind);
    map['source_name'] = Variable<String>(sourceName);
    map['is_live'] = Variable<bool>(isLive);
    map['fetched_at_utc'] = Variable<DateTime>(fetchedAtUtc);
    map['payload_json'] = Variable<String>(payloadJson);
    return map;
  }

  MarketQuotesTableCompanion toCompanion(bool nullToAbsent) {
    return MarketQuotesTableCompanion(
      id: Value(id),
      groupKind: Value(groupKind),
      sourceName: Value(sourceName),
      isLive: Value(isLive),
      fetchedAtUtc: Value(fetchedAtUtc),
      payloadJson: Value(payloadJson),
    );
  }

  factory MarketQuotesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MarketQuotesTableData(
      id: serializer.fromJson<String>(json['id']),
      groupKind: serializer.fromJson<String>(json['groupKind']),
      sourceName: serializer.fromJson<String>(json['sourceName']),
      isLive: serializer.fromJson<bool>(json['isLive']),
      fetchedAtUtc: serializer.fromJson<DateTime>(json['fetchedAtUtc']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'groupKind': serializer.toJson<String>(groupKind),
      'sourceName': serializer.toJson<String>(sourceName),
      'isLive': serializer.toJson<bool>(isLive),
      'fetchedAtUtc': serializer.toJson<DateTime>(fetchedAtUtc),
      'payloadJson': serializer.toJson<String>(payloadJson),
    };
  }

  MarketQuotesTableData copyWith({
    String? id,
    String? groupKind,
    String? sourceName,
    bool? isLive,
    DateTime? fetchedAtUtc,
    String? payloadJson,
  }) => MarketQuotesTableData(
    id: id ?? this.id,
    groupKind: groupKind ?? this.groupKind,
    sourceName: sourceName ?? this.sourceName,
    isLive: isLive ?? this.isLive,
    fetchedAtUtc: fetchedAtUtc ?? this.fetchedAtUtc,
    payloadJson: payloadJson ?? this.payloadJson,
  );
  MarketQuotesTableData copyWithCompanion(MarketQuotesTableCompanion data) {
    return MarketQuotesTableData(
      id: data.id.present ? data.id.value : this.id,
      groupKind: data.groupKind.present ? data.groupKind.value : this.groupKind,
      sourceName: data.sourceName.present
          ? data.sourceName.value
          : this.sourceName,
      isLive: data.isLive.present ? data.isLive.value : this.isLive,
      fetchedAtUtc: data.fetchedAtUtc.present
          ? data.fetchedAtUtc.value
          : this.fetchedAtUtc,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MarketQuotesTableData(')
          ..write('id: $id, ')
          ..write('groupKind: $groupKind, ')
          ..write('sourceName: $sourceName, ')
          ..write('isLive: $isLive, ')
          ..write('fetchedAtUtc: $fetchedAtUtc, ')
          ..write('payloadJson: $payloadJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, groupKind, sourceName, isLive, fetchedAtUtc, payloadJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MarketQuotesTableData &&
          other.id == this.id &&
          other.groupKind == this.groupKind &&
          other.sourceName == this.sourceName &&
          other.isLive == this.isLive &&
          other.fetchedAtUtc == this.fetchedAtUtc &&
          other.payloadJson == this.payloadJson);
}

class MarketQuotesTableCompanion
    extends UpdateCompanion<MarketQuotesTableData> {
  final Value<String> id;
  final Value<String> groupKind;
  final Value<String> sourceName;
  final Value<bool> isLive;
  final Value<DateTime> fetchedAtUtc;
  final Value<String> payloadJson;
  final Value<int> rowid;
  const MarketQuotesTableCompanion({
    this.id = const Value.absent(),
    this.groupKind = const Value.absent(),
    this.sourceName = const Value.absent(),
    this.isLive = const Value.absent(),
    this.fetchedAtUtc = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MarketQuotesTableCompanion.insert({
    required String id,
    required String groupKind,
    required String sourceName,
    this.isLive = const Value.absent(),
    required DateTime fetchedAtUtc,
    required String payloadJson,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       groupKind = Value(groupKind),
       sourceName = Value(sourceName),
       fetchedAtUtc = Value(fetchedAtUtc),
       payloadJson = Value(payloadJson);
  static Insertable<MarketQuotesTableData> custom({
    Expression<String>? id,
    Expression<String>? groupKind,
    Expression<String>? sourceName,
    Expression<bool>? isLive,
    Expression<DateTime>? fetchedAtUtc,
    Expression<String>? payloadJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (groupKind != null) 'group_kind': groupKind,
      if (sourceName != null) 'source_name': sourceName,
      if (isLive != null) 'is_live': isLive,
      if (fetchedAtUtc != null) 'fetched_at_utc': fetchedAtUtc,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MarketQuotesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? groupKind,
    Value<String>? sourceName,
    Value<bool>? isLive,
    Value<DateTime>? fetchedAtUtc,
    Value<String>? payloadJson,
    Value<int>? rowid,
  }) {
    return MarketQuotesTableCompanion(
      id: id ?? this.id,
      groupKind: groupKind ?? this.groupKind,
      sourceName: sourceName ?? this.sourceName,
      isLive: isLive ?? this.isLive,
      fetchedAtUtc: fetchedAtUtc ?? this.fetchedAtUtc,
      payloadJson: payloadJson ?? this.payloadJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (groupKind.present) {
      map['group_kind'] = Variable<String>(groupKind.value);
    }
    if (sourceName.present) {
      map['source_name'] = Variable<String>(sourceName.value);
    }
    if (isLive.present) {
      map['is_live'] = Variable<bool>(isLive.value);
    }
    if (fetchedAtUtc.present) {
      map['fetched_at_utc'] = Variable<DateTime>(fetchedAtUtc.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MarketQuotesTableCompanion(')
          ..write('id: $id, ')
          ..write('groupKind: $groupKind, ')
          ..write('sourceName: $sourceName, ')
          ..write('isLive: $isLive, ')
          ..write('fetchedAtUtc: $fetchedAtUtc, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RainReportsTableTable extends RainReportsTable
    with TableInfo<$RainReportsTableTable, RainReportsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RainReportsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientUuidMeta = const VerificationMeta(
    'clientUuid',
  );
  @override
  late final GeneratedColumn<String> clientUuid = GeneratedColumn<String>(
    'client_uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _locationIdMeta = const VerificationMeta(
    'locationId',
  );
  @override
  late final GeneratedColumn<String> locationId = GeneratedColumn<String>(
    'location_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _didRainMeta = const VerificationMeta(
    'didRain',
  );
  @override
  late final GeneratedColumn<bool> didRain = GeneratedColumn<bool>(
    'did_rain',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("did_rain" IN (0, 1))',
    ),
  );
  static const VerificationMeta _volumeMmMeta = const VerificationMeta(
    'volumeMm',
  );
  @override
  late final GeneratedColumn<double> volumeMm = GeneratedColumn<double>(
    'volume_mm',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _measuredAtUtcMeta = const VerificationMeta(
    'measuredAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> measuredAtUtc =
      GeneratedColumn<DateTime>(
        'measured_at_utc',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _createdAtUtcMeta = const VerificationMeta(
    'createdAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> createdAtUtc = GeneratedColumn<DateTime>(
    'created_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientUuid,
    accountId,
    locationId,
    didRain,
    volumeMm,
    measuredAtUtc,
    createdAtUtc,
    syncStatus,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rain_reports';
  @override
  VerificationContext validateIntegrity(
    Insertable<RainReportsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_uuid')) {
      context.handle(
        _clientUuidMeta,
        clientUuid.isAcceptableOrUnknown(data['client_uuid']!, _clientUuidMeta),
      );
    } else if (isInserting) {
      context.missing(_clientUuidMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('location_id')) {
      context.handle(
        _locationIdMeta,
        locationId.isAcceptableOrUnknown(data['location_id']!, _locationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_locationIdMeta);
    }
    if (data.containsKey('did_rain')) {
      context.handle(
        _didRainMeta,
        didRain.isAcceptableOrUnknown(data['did_rain']!, _didRainMeta),
      );
    } else if (isInserting) {
      context.missing(_didRainMeta);
    }
    if (data.containsKey('volume_mm')) {
      context.handle(
        _volumeMmMeta,
        volumeMm.isAcceptableOrUnknown(data['volume_mm']!, _volumeMmMeta),
      );
    }
    if (data.containsKey('measured_at_utc')) {
      context.handle(
        _measuredAtUtcMeta,
        measuredAtUtc.isAcceptableOrUnknown(
          data['measured_at_utc']!,
          _measuredAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_measuredAtUtcMeta);
    }
    if (data.containsKey('created_at_utc')) {
      context.handle(
        _createdAtUtcMeta,
        createdAtUtc.isAcceptableOrUnknown(
          data['created_at_utc']!,
          _createdAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtUtcMeta);
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientUuid};
  @override
  RainReportsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RainReportsTableData(
      clientUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_uuid'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      locationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_id'],
      )!,
      didRain: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}did_rain'],
      )!,
      volumeMm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}volume_mm'],
      ),
      measuredAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}measured_at_utc'],
      )!,
      createdAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at_utc'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $RainReportsTableTable createAlias(String alias) {
    return $RainReportsTableTable(attachedDatabase, alias);
  }
}

class RainReportsTableData extends DataClass
    implements Insertable<RainReportsTableData> {
  final String clientUuid;
  final String accountId;
  final String locationId;
  final bool didRain;
  final double? volumeMm;
  final DateTime measuredAtUtc;
  final DateTime createdAtUtc;
  final String syncStatus;
  final String? lastError;
  const RainReportsTableData({
    required this.clientUuid,
    required this.accountId,
    required this.locationId,
    required this.didRain,
    this.volumeMm,
    required this.measuredAtUtc,
    required this.createdAtUtc,
    required this.syncStatus,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_uuid'] = Variable<String>(clientUuid);
    map['account_id'] = Variable<String>(accountId);
    map['location_id'] = Variable<String>(locationId);
    map['did_rain'] = Variable<bool>(didRain);
    if (!nullToAbsent || volumeMm != null) {
      map['volume_mm'] = Variable<double>(volumeMm);
    }
    map['measured_at_utc'] = Variable<DateTime>(measuredAtUtc);
    map['created_at_utc'] = Variable<DateTime>(createdAtUtc);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  RainReportsTableCompanion toCompanion(bool nullToAbsent) {
    return RainReportsTableCompanion(
      clientUuid: Value(clientUuid),
      accountId: Value(accountId),
      locationId: Value(locationId),
      didRain: Value(didRain),
      volumeMm: volumeMm == null && nullToAbsent
          ? const Value.absent()
          : Value(volumeMm),
      measuredAtUtc: Value(measuredAtUtc),
      createdAtUtc: Value(createdAtUtc),
      syncStatus: Value(syncStatus),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory RainReportsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RainReportsTableData(
      clientUuid: serializer.fromJson<String>(json['clientUuid']),
      accountId: serializer.fromJson<String>(json['accountId']),
      locationId: serializer.fromJson<String>(json['locationId']),
      didRain: serializer.fromJson<bool>(json['didRain']),
      volumeMm: serializer.fromJson<double?>(json['volumeMm']),
      measuredAtUtc: serializer.fromJson<DateTime>(json['measuredAtUtc']),
      createdAtUtc: serializer.fromJson<DateTime>(json['createdAtUtc']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientUuid': serializer.toJson<String>(clientUuid),
      'accountId': serializer.toJson<String>(accountId),
      'locationId': serializer.toJson<String>(locationId),
      'didRain': serializer.toJson<bool>(didRain),
      'volumeMm': serializer.toJson<double?>(volumeMm),
      'measuredAtUtc': serializer.toJson<DateTime>(measuredAtUtc),
      'createdAtUtc': serializer.toJson<DateTime>(createdAtUtc),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  RainReportsTableData copyWith({
    String? clientUuid,
    String? accountId,
    String? locationId,
    bool? didRain,
    Value<double?> volumeMm = const Value.absent(),
    DateTime? measuredAtUtc,
    DateTime? createdAtUtc,
    String? syncStatus,
    Value<String?> lastError = const Value.absent(),
  }) => RainReportsTableData(
    clientUuid: clientUuid ?? this.clientUuid,
    accountId: accountId ?? this.accountId,
    locationId: locationId ?? this.locationId,
    didRain: didRain ?? this.didRain,
    volumeMm: volumeMm.present ? volumeMm.value : this.volumeMm,
    measuredAtUtc: measuredAtUtc ?? this.measuredAtUtc,
    createdAtUtc: createdAtUtc ?? this.createdAtUtc,
    syncStatus: syncStatus ?? this.syncStatus,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  RainReportsTableData copyWithCompanion(RainReportsTableCompanion data) {
    return RainReportsTableData(
      clientUuid: data.clientUuid.present
          ? data.clientUuid.value
          : this.clientUuid,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      locationId: data.locationId.present
          ? data.locationId.value
          : this.locationId,
      didRain: data.didRain.present ? data.didRain.value : this.didRain,
      volumeMm: data.volumeMm.present ? data.volumeMm.value : this.volumeMm,
      measuredAtUtc: data.measuredAtUtc.present
          ? data.measuredAtUtc.value
          : this.measuredAtUtc,
      createdAtUtc: data.createdAtUtc.present
          ? data.createdAtUtc.value
          : this.createdAtUtc,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RainReportsTableData(')
          ..write('clientUuid: $clientUuid, ')
          ..write('accountId: $accountId, ')
          ..write('locationId: $locationId, ')
          ..write('didRain: $didRain, ')
          ..write('volumeMm: $volumeMm, ')
          ..write('measuredAtUtc: $measuredAtUtc, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientUuid,
    accountId,
    locationId,
    didRain,
    volumeMm,
    measuredAtUtc,
    createdAtUtc,
    syncStatus,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RainReportsTableData &&
          other.clientUuid == this.clientUuid &&
          other.accountId == this.accountId &&
          other.locationId == this.locationId &&
          other.didRain == this.didRain &&
          other.volumeMm == this.volumeMm &&
          other.measuredAtUtc == this.measuredAtUtc &&
          other.createdAtUtc == this.createdAtUtc &&
          other.syncStatus == this.syncStatus &&
          other.lastError == this.lastError);
}

class RainReportsTableCompanion extends UpdateCompanion<RainReportsTableData> {
  final Value<String> clientUuid;
  final Value<String> accountId;
  final Value<String> locationId;
  final Value<bool> didRain;
  final Value<double?> volumeMm;
  final Value<DateTime> measuredAtUtc;
  final Value<DateTime> createdAtUtc;
  final Value<String> syncStatus;
  final Value<String?> lastError;
  final Value<int> rowid;
  const RainReportsTableCompanion({
    this.clientUuid = const Value.absent(),
    this.accountId = const Value.absent(),
    this.locationId = const Value.absent(),
    this.didRain = const Value.absent(),
    this.volumeMm = const Value.absent(),
    this.measuredAtUtc = const Value.absent(),
    this.createdAtUtc = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RainReportsTableCompanion.insert({
    required String clientUuid,
    required String accountId,
    required String locationId,
    required bool didRain,
    this.volumeMm = const Value.absent(),
    required DateTime measuredAtUtc,
    required DateTime createdAtUtc,
    this.syncStatus = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientUuid = Value(clientUuid),
       accountId = Value(accountId),
       locationId = Value(locationId),
       didRain = Value(didRain),
       measuredAtUtc = Value(measuredAtUtc),
       createdAtUtc = Value(createdAtUtc);
  static Insertable<RainReportsTableData> custom({
    Expression<String>? clientUuid,
    Expression<String>? accountId,
    Expression<String>? locationId,
    Expression<bool>? didRain,
    Expression<double>? volumeMm,
    Expression<DateTime>? measuredAtUtc,
    Expression<DateTime>? createdAtUtc,
    Expression<String>? syncStatus,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientUuid != null) 'client_uuid': clientUuid,
      if (accountId != null) 'account_id': accountId,
      if (locationId != null) 'location_id': locationId,
      if (didRain != null) 'did_rain': didRain,
      if (volumeMm != null) 'volume_mm': volumeMm,
      if (measuredAtUtc != null) 'measured_at_utc': measuredAtUtc,
      if (createdAtUtc != null) 'created_at_utc': createdAtUtc,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RainReportsTableCompanion copyWith({
    Value<String>? clientUuid,
    Value<String>? accountId,
    Value<String>? locationId,
    Value<bool>? didRain,
    Value<double?>? volumeMm,
    Value<DateTime>? measuredAtUtc,
    Value<DateTime>? createdAtUtc,
    Value<String>? syncStatus,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return RainReportsTableCompanion(
      clientUuid: clientUuid ?? this.clientUuid,
      accountId: accountId ?? this.accountId,
      locationId: locationId ?? this.locationId,
      didRain: didRain ?? this.didRain,
      volumeMm: volumeMm ?? this.volumeMm,
      measuredAtUtc: measuredAtUtc ?? this.measuredAtUtc,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
      syncStatus: syncStatus ?? this.syncStatus,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientUuid.present) {
      map['client_uuid'] = Variable<String>(clientUuid.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (locationId.present) {
      map['location_id'] = Variable<String>(locationId.value);
    }
    if (didRain.present) {
      map['did_rain'] = Variable<bool>(didRain.value);
    }
    if (volumeMm.present) {
      map['volume_mm'] = Variable<double>(volumeMm.value);
    }
    if (measuredAtUtc.present) {
      map['measured_at_utc'] = Variable<DateTime>(measuredAtUtc.value);
    }
    if (createdAtUtc.present) {
      map['created_at_utc'] = Variable<DateTime>(createdAtUtc.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RainReportsTableCompanion(')
          ..write('clientUuid: $clientUuid, ')
          ..write('accountId: $accountId, ')
          ..write('locationId: $locationId, ')
          ..write('didRain: $didRain, ')
          ..write('volumeMm: $volumeMm, ')
          ..write('measuredAtUtc: $measuredAtUtc, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AlertActionsTableTable extends AlertActionsTable
    with TableInfo<$AlertActionsTableTable, AlertActionsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AlertActionsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _alertIdMeta = const VerificationMeta(
    'alertId',
  );
  @override
  late final GeneratedColumn<String> alertId = GeneratedColumn<String>(
    'alert_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isReadMeta = const VerificationMeta('isRead');
  @override
  late final GeneratedColumn<bool> isRead = GeneratedColumn<bool>(
    'is_read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_read" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isResolvedMeta = const VerificationMeta(
    'isResolved',
  );
  @override
  late final GeneratedColumn<bool> isResolved = GeneratedColumn<bool>(
    'is_resolved',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_resolved" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _deletedAtUtcMeta = const VerificationMeta(
    'deletedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAtUtc = GeneratedColumn<DateTime>(
    'deleted_at_utc',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtUtcMeta = const VerificationMeta(
    'updatedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAtUtc = GeneratedColumn<DateTime>(
    'updated_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    alertId,
    isRead,
    isResolved,
    isDeleted,
    deletedAtUtc,
    updatedAtUtc,
    syncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'alert_actions';
  @override
  VerificationContext validateIntegrity(
    Insertable<AlertActionsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('alert_id')) {
      context.handle(
        _alertIdMeta,
        alertId.isAcceptableOrUnknown(data['alert_id']!, _alertIdMeta),
      );
    } else if (isInserting) {
      context.missing(_alertIdMeta);
    }
    if (data.containsKey('is_read')) {
      context.handle(
        _isReadMeta,
        isRead.isAcceptableOrUnknown(data['is_read']!, _isReadMeta),
      );
    }
    if (data.containsKey('is_resolved')) {
      context.handle(
        _isResolvedMeta,
        isResolved.isAcceptableOrUnknown(data['is_resolved']!, _isResolvedMeta),
      );
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    if (data.containsKey('deleted_at_utc')) {
      context.handle(
        _deletedAtUtcMeta,
        deletedAtUtc.isAcceptableOrUnknown(
          data['deleted_at_utc']!,
          _deletedAtUtcMeta,
        ),
      );
    }
    if (data.containsKey('updated_at_utc')) {
      context.handle(
        _updatedAtUtcMeta,
        updatedAtUtc.isAcceptableOrUnknown(
          data['updated_at_utc']!,
          _updatedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtUtcMeta);
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, alertId};
  @override
  AlertActionsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AlertActionsTableData(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      alertId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alert_id'],
      )!,
      isRead: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_read'],
      )!,
      isResolved: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_resolved'],
      )!,
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
      deletedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at_utc'],
      ),
      updatedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at_utc'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
    );
  }

  @override
  $AlertActionsTableTable createAlias(String alias) {
    return $AlertActionsTableTable(attachedDatabase, alias);
  }
}

class AlertActionsTableData extends DataClass
    implements Insertable<AlertActionsTableData> {
  final String accountId;
  final String alertId;
  final bool isRead;
  final bool isResolved;
  final bool isDeleted;
  final DateTime? deletedAtUtc;
  final DateTime updatedAtUtc;
  final String syncStatus;
  const AlertActionsTableData({
    required this.accountId,
    required this.alertId,
    required this.isRead,
    required this.isResolved,
    required this.isDeleted,
    this.deletedAtUtc,
    required this.updatedAtUtc,
    required this.syncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['alert_id'] = Variable<String>(alertId);
    map['is_read'] = Variable<bool>(isRead);
    map['is_resolved'] = Variable<bool>(isResolved);
    map['is_deleted'] = Variable<bool>(isDeleted);
    if (!nullToAbsent || deletedAtUtc != null) {
      map['deleted_at_utc'] = Variable<DateTime>(deletedAtUtc);
    }
    map['updated_at_utc'] = Variable<DateTime>(updatedAtUtc);
    map['sync_status'] = Variable<String>(syncStatus);
    return map;
  }

  AlertActionsTableCompanion toCompanion(bool nullToAbsent) {
    return AlertActionsTableCompanion(
      accountId: Value(accountId),
      alertId: Value(alertId),
      isRead: Value(isRead),
      isResolved: Value(isResolved),
      isDeleted: Value(isDeleted),
      deletedAtUtc: deletedAtUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAtUtc),
      updatedAtUtc: Value(updatedAtUtc),
      syncStatus: Value(syncStatus),
    );
  }

  factory AlertActionsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AlertActionsTableData(
      accountId: serializer.fromJson<String>(json['accountId']),
      alertId: serializer.fromJson<String>(json['alertId']),
      isRead: serializer.fromJson<bool>(json['isRead']),
      isResolved: serializer.fromJson<bool>(json['isResolved']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      deletedAtUtc: serializer.fromJson<DateTime?>(json['deletedAtUtc']),
      updatedAtUtc: serializer.fromJson<DateTime>(json['updatedAtUtc']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'alertId': serializer.toJson<String>(alertId),
      'isRead': serializer.toJson<bool>(isRead),
      'isResolved': serializer.toJson<bool>(isResolved),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'deletedAtUtc': serializer.toJson<DateTime?>(deletedAtUtc),
      'updatedAtUtc': serializer.toJson<DateTime>(updatedAtUtc),
      'syncStatus': serializer.toJson<String>(syncStatus),
    };
  }

  AlertActionsTableData copyWith({
    String? accountId,
    String? alertId,
    bool? isRead,
    bool? isResolved,
    bool? isDeleted,
    Value<DateTime?> deletedAtUtc = const Value.absent(),
    DateTime? updatedAtUtc,
    String? syncStatus,
  }) => AlertActionsTableData(
    accountId: accountId ?? this.accountId,
    alertId: alertId ?? this.alertId,
    isRead: isRead ?? this.isRead,
    isResolved: isResolved ?? this.isResolved,
    isDeleted: isDeleted ?? this.isDeleted,
    deletedAtUtc: deletedAtUtc.present ? deletedAtUtc.value : this.deletedAtUtc,
    updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
    syncStatus: syncStatus ?? this.syncStatus,
  );
  AlertActionsTableData copyWithCompanion(AlertActionsTableCompanion data) {
    return AlertActionsTableData(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      alertId: data.alertId.present ? data.alertId.value : this.alertId,
      isRead: data.isRead.present ? data.isRead.value : this.isRead,
      isResolved: data.isResolved.present
          ? data.isResolved.value
          : this.isResolved,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      deletedAtUtc: data.deletedAtUtc.present
          ? data.deletedAtUtc.value
          : this.deletedAtUtc,
      updatedAtUtc: data.updatedAtUtc.present
          ? data.updatedAtUtc.value
          : this.updatedAtUtc,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AlertActionsTableData(')
          ..write('accountId: $accountId, ')
          ..write('alertId: $alertId, ')
          ..write('isRead: $isRead, ')
          ..write('isResolved: $isResolved, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('deletedAtUtc: $deletedAtUtc, ')
          ..write('updatedAtUtc: $updatedAtUtc, ')
          ..write('syncStatus: $syncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    alertId,
    isRead,
    isResolved,
    isDeleted,
    deletedAtUtc,
    updatedAtUtc,
    syncStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AlertActionsTableData &&
          other.accountId == this.accountId &&
          other.alertId == this.alertId &&
          other.isRead == this.isRead &&
          other.isResolved == this.isResolved &&
          other.isDeleted == this.isDeleted &&
          other.deletedAtUtc == this.deletedAtUtc &&
          other.updatedAtUtc == this.updatedAtUtc &&
          other.syncStatus == this.syncStatus);
}

class AlertActionsTableCompanion
    extends UpdateCompanion<AlertActionsTableData> {
  final Value<String> accountId;
  final Value<String> alertId;
  final Value<bool> isRead;
  final Value<bool> isResolved;
  final Value<bool> isDeleted;
  final Value<DateTime?> deletedAtUtc;
  final Value<DateTime> updatedAtUtc;
  final Value<String> syncStatus;
  final Value<int> rowid;
  const AlertActionsTableCompanion({
    this.accountId = const Value.absent(),
    this.alertId = const Value.absent(),
    this.isRead = const Value.absent(),
    this.isResolved = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.deletedAtUtc = const Value.absent(),
    this.updatedAtUtc = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AlertActionsTableCompanion.insert({
    required String accountId,
    required String alertId,
    this.isRead = const Value.absent(),
    this.isResolved = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.deletedAtUtc = const Value.absent(),
    required DateTime updatedAtUtc,
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       alertId = Value(alertId),
       updatedAtUtc = Value(updatedAtUtc);
  static Insertable<AlertActionsTableData> custom({
    Expression<String>? accountId,
    Expression<String>? alertId,
    Expression<bool>? isRead,
    Expression<bool>? isResolved,
    Expression<bool>? isDeleted,
    Expression<DateTime>? deletedAtUtc,
    Expression<DateTime>? updatedAtUtc,
    Expression<String>? syncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (alertId != null) 'alert_id': alertId,
      if (isRead != null) 'is_read': isRead,
      if (isResolved != null) 'is_resolved': isResolved,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (deletedAtUtc != null) 'deleted_at_utc': deletedAtUtc,
      if (updatedAtUtc != null) 'updated_at_utc': updatedAtUtc,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AlertActionsTableCompanion copyWith({
    Value<String>? accountId,
    Value<String>? alertId,
    Value<bool>? isRead,
    Value<bool>? isResolved,
    Value<bool>? isDeleted,
    Value<DateTime?>? deletedAtUtc,
    Value<DateTime>? updatedAtUtc,
    Value<String>? syncStatus,
    Value<int>? rowid,
  }) {
    return AlertActionsTableCompanion(
      accountId: accountId ?? this.accountId,
      alertId: alertId ?? this.alertId,
      isRead: isRead ?? this.isRead,
      isResolved: isResolved ?? this.isResolved,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAtUtc: deletedAtUtc ?? this.deletedAtUtc,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
      syncStatus: syncStatus ?? this.syncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (alertId.present) {
      map['alert_id'] = Variable<String>(alertId.value);
    }
    if (isRead.present) {
      map['is_read'] = Variable<bool>(isRead.value);
    }
    if (isResolved.present) {
      map['is_resolved'] = Variable<bool>(isResolved.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (deletedAtUtc.present) {
      map['deleted_at_utc'] = Variable<DateTime>(deletedAtUtc.value);
    }
    if (updatedAtUtc.present) {
      map['updated_at_utc'] = Variable<DateTime>(updatedAtUtc.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AlertActionsTableCompanion(')
          ..write('accountId: $accountId, ')
          ..write('alertId: $alertId, ')
          ..write('isRead: $isRead, ')
          ..write('isResolved: $isResolved, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('deletedAtUtc: $deletedAtUtc, ')
          ..write('updatedAtUtc: $updatedAtUtc, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PreferencesTableTable extends PreferencesTable
    with TableInfo<$PreferencesTableTable, PreferencesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PreferencesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueJsonMeta = const VerificationMeta(
    'valueJson',
  );
  @override
  late final GeneratedColumn<String> valueJson = GeneratedColumn<String>(
    'value_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtUtcMeta = const VerificationMeta(
    'updatedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAtUtc = GeneratedColumn<DateTime>(
    'updated_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    scope,
    key,
    valueJson,
    updatedAtUtc,
    revision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<PreferencesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value_json')) {
      context.handle(
        _valueJsonMeta,
        valueJson.isAcceptableOrUnknown(data['value_json']!, _valueJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_valueJsonMeta);
    }
    if (data.containsKey('updated_at_utc')) {
      context.handle(
        _updatedAtUtcMeta,
        updatedAtUtc.isAcceptableOrUnknown(
          data['updated_at_utc']!,
          _updatedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtUtcMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope, key};
  @override
  PreferencesTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PreferencesTableData(
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      valueJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value_json'],
      )!,
      updatedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at_utc'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
    );
  }

  @override
  $PreferencesTableTable createAlias(String alias) {
    return $PreferencesTableTable(attachedDatabase, alias);
  }
}

class PreferencesTableData extends DataClass
    implements Insertable<PreferencesTableData> {
  final String scope;
  final String key;
  final String valueJson;
  final DateTime updatedAtUtc;
  final int revision;
  const PreferencesTableData({
    required this.scope,
    required this.key,
    required this.valueJson,
    required this.updatedAtUtc,
    required this.revision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    map['key'] = Variable<String>(key);
    map['value_json'] = Variable<String>(valueJson);
    map['updated_at_utc'] = Variable<DateTime>(updatedAtUtc);
    map['revision'] = Variable<int>(revision);
    return map;
  }

  PreferencesTableCompanion toCompanion(bool nullToAbsent) {
    return PreferencesTableCompanion(
      scope: Value(scope),
      key: Value(key),
      valueJson: Value(valueJson),
      updatedAtUtc: Value(updatedAtUtc),
      revision: Value(revision),
    );
  }

  factory PreferencesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PreferencesTableData(
      scope: serializer.fromJson<String>(json['scope']),
      key: serializer.fromJson<String>(json['key']),
      valueJson: serializer.fromJson<String>(json['valueJson']),
      updatedAtUtc: serializer.fromJson<DateTime>(json['updatedAtUtc']),
      revision: serializer.fromJson<int>(json['revision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'key': serializer.toJson<String>(key),
      'valueJson': serializer.toJson<String>(valueJson),
      'updatedAtUtc': serializer.toJson<DateTime>(updatedAtUtc),
      'revision': serializer.toJson<int>(revision),
    };
  }

  PreferencesTableData copyWith({
    String? scope,
    String? key,
    String? valueJson,
    DateTime? updatedAtUtc,
    int? revision,
  }) => PreferencesTableData(
    scope: scope ?? this.scope,
    key: key ?? this.key,
    valueJson: valueJson ?? this.valueJson,
    updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
    revision: revision ?? this.revision,
  );
  PreferencesTableData copyWithCompanion(PreferencesTableCompanion data) {
    return PreferencesTableData(
      scope: data.scope.present ? data.scope.value : this.scope,
      key: data.key.present ? data.key.value : this.key,
      valueJson: data.valueJson.present ? data.valueJson.value : this.valueJson,
      updatedAtUtc: data.updatedAtUtc.present
          ? data.updatedAtUtc.value
          : this.updatedAtUtc,
      revision: data.revision.present ? data.revision.value : this.revision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PreferencesTableData(')
          ..write('scope: $scope, ')
          ..write('key: $key, ')
          ..write('valueJson: $valueJson, ')
          ..write('updatedAtUtc: $updatedAtUtc, ')
          ..write('revision: $revision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(scope, key, valueJson, updatedAtUtc, revision);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PreferencesTableData &&
          other.scope == this.scope &&
          other.key == this.key &&
          other.valueJson == this.valueJson &&
          other.updatedAtUtc == this.updatedAtUtc &&
          other.revision == this.revision);
}

class PreferencesTableCompanion extends UpdateCompanion<PreferencesTableData> {
  final Value<String> scope;
  final Value<String> key;
  final Value<String> valueJson;
  final Value<DateTime> updatedAtUtc;
  final Value<int> revision;
  final Value<int> rowid;
  const PreferencesTableCompanion({
    this.scope = const Value.absent(),
    this.key = const Value.absent(),
    this.valueJson = const Value.absent(),
    this.updatedAtUtc = const Value.absent(),
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PreferencesTableCompanion.insert({
    required String scope,
    required String key,
    required String valueJson,
    required DateTime updatedAtUtc,
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : scope = Value(scope),
       key = Value(key),
       valueJson = Value(valueJson),
       updatedAtUtc = Value(updatedAtUtc);
  static Insertable<PreferencesTableData> custom({
    Expression<String>? scope,
    Expression<String>? key,
    Expression<String>? valueJson,
    Expression<DateTime>? updatedAtUtc,
    Expression<int>? revision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (key != null) 'key': key,
      if (valueJson != null) 'value_json': valueJson,
      if (updatedAtUtc != null) 'updated_at_utc': updatedAtUtc,
      if (revision != null) 'revision': revision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PreferencesTableCompanion copyWith({
    Value<String>? scope,
    Value<String>? key,
    Value<String>? valueJson,
    Value<DateTime>? updatedAtUtc,
    Value<int>? revision,
    Value<int>? rowid,
  }) {
    return PreferencesTableCompanion(
      scope: scope ?? this.scope,
      key: key ?? this.key,
      valueJson: valueJson ?? this.valueJson,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
      revision: revision ?? this.revision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (valueJson.present) {
      map['value_json'] = Variable<String>(valueJson.value);
    }
    if (updatedAtUtc.present) {
      map['updated_at_utc'] = Variable<DateTime>(updatedAtUtc.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PreferencesTableCompanion(')
          ..write('scope: $scope, ')
          ..write('key: $key, ')
          ..write('valueJson: $valueJson, ')
          ..write('updatedAtUtc: $updatedAtUtc, ')
          ..write('revision: $revision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxOperationsTableTable extends OutboxOperationsTable
    with TableInfo<$OutboxOperationsTableTable, OutboxOperationsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxOperationsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aggregateTypeMeta = const VerificationMeta(
    'aggregateType',
  );
  @override
  late final GeneratedColumn<String> aggregateType = GeneratedColumn<String>(
    'aggregate_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aggregateIdMeta = const VerificationMeta(
    'aggregateId',
  );
  @override
  late final GeneratedColumn<String> aggregateId = GeneratedColumn<String>(
    'aggregate_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationTypeMeta = const VerificationMeta(
    'operationType',
  );
  @override
  late final GeneratedColumn<String> operationType = GeneratedColumn<String>(
    'operation_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadVersionMeta = const VerificationMeta(
    'payloadVersion',
  );
  @override
  late final GeneratedColumn<int> payloadVersion = GeneratedColumn<int>(
    'payload_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _baseRevisionMeta = const VerificationMeta(
    'baseRevision',
  );
  @override
  late final GeneratedColumn<int> baseRevision = GeneratedColumn<int>(
    'base_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _attemptCountMeta = const VerificationMeta(
    'attemptCount',
  );
  @override
  late final GeneratedColumn<int> attemptCount = GeneratedColumn<int>(
    'attempt_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextRetryAtUtcMeta = const VerificationMeta(
    'nextRetryAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> nextRetryAtUtc =
      GeneratedColumn<DateTime>(
        'next_retry_at_utc',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtUtcMeta = const VerificationMeta(
    'createdAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> createdAtUtc = GeneratedColumn<DateTime>(
    'created_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    aggregateType,
    aggregateId,
    operationType,
    payloadJson,
    payloadVersion,
    baseRevision,
    attemptCount,
    nextRetryAtUtc,
    status,
    lastError,
    createdAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox_operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxOperationsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('aggregate_type')) {
      context.handle(
        _aggregateTypeMeta,
        aggregateType.isAcceptableOrUnknown(
          data['aggregate_type']!,
          _aggregateTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_aggregateTypeMeta);
    }
    if (data.containsKey('aggregate_id')) {
      context.handle(
        _aggregateIdMeta,
        aggregateId.isAcceptableOrUnknown(
          data['aggregate_id']!,
          _aggregateIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_aggregateIdMeta);
    }
    if (data.containsKey('operation_type')) {
      context.handle(
        _operationTypeMeta,
        operationType.isAcceptableOrUnknown(
          data['operation_type']!,
          _operationTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationTypeMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('payload_version')) {
      context.handle(
        _payloadVersionMeta,
        payloadVersion.isAcceptableOrUnknown(
          data['payload_version']!,
          _payloadVersionMeta,
        ),
      );
    }
    if (data.containsKey('base_revision')) {
      context.handle(
        _baseRevisionMeta,
        baseRevision.isAcceptableOrUnknown(
          data['base_revision']!,
          _baseRevisionMeta,
        ),
      );
    }
    if (data.containsKey('attempt_count')) {
      context.handle(
        _attemptCountMeta,
        attemptCount.isAcceptableOrUnknown(
          data['attempt_count']!,
          _attemptCountMeta,
        ),
      );
    }
    if (data.containsKey('next_retry_at_utc')) {
      context.handle(
        _nextRetryAtUtcMeta,
        nextRetryAtUtc.isAcceptableOrUnknown(
          data['next_retry_at_utc']!,
          _nextRetryAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nextRetryAtUtcMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('created_at_utc')) {
      context.handle(
        _createdAtUtcMeta,
        createdAtUtc.isAcceptableOrUnknown(
          data['created_at_utc']!,
          _createdAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OutboxOperationsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxOperationsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      aggregateType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aggregate_type'],
      )!,
      aggregateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aggregate_id'],
      )!,
      operationType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_type'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      payloadVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}payload_version'],
      )!,
      baseRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_revision'],
      )!,
      attemptCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt_count'],
      )!,
      nextRetryAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_retry_at_utc'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      createdAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at_utc'],
      )!,
    );
  }

  @override
  $OutboxOperationsTableTable createAlias(String alias) {
    return $OutboxOperationsTableTable(attachedDatabase, alias);
  }
}

class OutboxOperationsTableData extends DataClass
    implements Insertable<OutboxOperationsTableData> {
  final String id;
  final String accountId;
  final String aggregateType;
  final String aggregateId;
  final String operationType;
  final String payloadJson;
  final int payloadVersion;
  final int baseRevision;
  final int attemptCount;
  final DateTime nextRetryAtUtc;
  final String status;
  final String? lastError;
  final DateTime createdAtUtc;
  const OutboxOperationsTableData({
    required this.id,
    required this.accountId,
    required this.aggregateType,
    required this.aggregateId,
    required this.operationType,
    required this.payloadJson,
    required this.payloadVersion,
    required this.baseRevision,
    required this.attemptCount,
    required this.nextRetryAtUtc,
    required this.status,
    this.lastError,
    required this.createdAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['aggregate_type'] = Variable<String>(aggregateType);
    map['aggregate_id'] = Variable<String>(aggregateId);
    map['operation_type'] = Variable<String>(operationType);
    map['payload_json'] = Variable<String>(payloadJson);
    map['payload_version'] = Variable<int>(payloadVersion);
    map['base_revision'] = Variable<int>(baseRevision);
    map['attempt_count'] = Variable<int>(attemptCount);
    map['next_retry_at_utc'] = Variable<DateTime>(nextRetryAtUtc);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['created_at_utc'] = Variable<DateTime>(createdAtUtc);
    return map;
  }

  OutboxOperationsTableCompanion toCompanion(bool nullToAbsent) {
    return OutboxOperationsTableCompanion(
      id: Value(id),
      accountId: Value(accountId),
      aggregateType: Value(aggregateType),
      aggregateId: Value(aggregateId),
      operationType: Value(operationType),
      payloadJson: Value(payloadJson),
      payloadVersion: Value(payloadVersion),
      baseRevision: Value(baseRevision),
      attemptCount: Value(attemptCount),
      nextRetryAtUtc: Value(nextRetryAtUtc),
      status: Value(status),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      createdAtUtc: Value(createdAtUtc),
    );
  }

  factory OutboxOperationsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxOperationsTableData(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      aggregateType: serializer.fromJson<String>(json['aggregateType']),
      aggregateId: serializer.fromJson<String>(json['aggregateId']),
      operationType: serializer.fromJson<String>(json['operationType']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      payloadVersion: serializer.fromJson<int>(json['payloadVersion']),
      baseRevision: serializer.fromJson<int>(json['baseRevision']),
      attemptCount: serializer.fromJson<int>(json['attemptCount']),
      nextRetryAtUtc: serializer.fromJson<DateTime>(json['nextRetryAtUtc']),
      status: serializer.fromJson<String>(json['status']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      createdAtUtc: serializer.fromJson<DateTime>(json['createdAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'aggregateType': serializer.toJson<String>(aggregateType),
      'aggregateId': serializer.toJson<String>(aggregateId),
      'operationType': serializer.toJson<String>(operationType),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'payloadVersion': serializer.toJson<int>(payloadVersion),
      'baseRevision': serializer.toJson<int>(baseRevision),
      'attemptCount': serializer.toJson<int>(attemptCount),
      'nextRetryAtUtc': serializer.toJson<DateTime>(nextRetryAtUtc),
      'status': serializer.toJson<String>(status),
      'lastError': serializer.toJson<String?>(lastError),
      'createdAtUtc': serializer.toJson<DateTime>(createdAtUtc),
    };
  }

  OutboxOperationsTableData copyWith({
    String? id,
    String? accountId,
    String? aggregateType,
    String? aggregateId,
    String? operationType,
    String? payloadJson,
    int? payloadVersion,
    int? baseRevision,
    int? attemptCount,
    DateTime? nextRetryAtUtc,
    String? status,
    Value<String?> lastError = const Value.absent(),
    DateTime? createdAtUtc,
  }) => OutboxOperationsTableData(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    aggregateType: aggregateType ?? this.aggregateType,
    aggregateId: aggregateId ?? this.aggregateId,
    operationType: operationType ?? this.operationType,
    payloadJson: payloadJson ?? this.payloadJson,
    payloadVersion: payloadVersion ?? this.payloadVersion,
    baseRevision: baseRevision ?? this.baseRevision,
    attemptCount: attemptCount ?? this.attemptCount,
    nextRetryAtUtc: nextRetryAtUtc ?? this.nextRetryAtUtc,
    status: status ?? this.status,
    lastError: lastError.present ? lastError.value : this.lastError,
    createdAtUtc: createdAtUtc ?? this.createdAtUtc,
  );
  OutboxOperationsTableData copyWithCompanion(
    OutboxOperationsTableCompanion data,
  ) {
    return OutboxOperationsTableData(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      aggregateType: data.aggregateType.present
          ? data.aggregateType.value
          : this.aggregateType,
      aggregateId: data.aggregateId.present
          ? data.aggregateId.value
          : this.aggregateId,
      operationType: data.operationType.present
          ? data.operationType.value
          : this.operationType,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      payloadVersion: data.payloadVersion.present
          ? data.payloadVersion.value
          : this.payloadVersion,
      baseRevision: data.baseRevision.present
          ? data.baseRevision.value
          : this.baseRevision,
      attemptCount: data.attemptCount.present
          ? data.attemptCount.value
          : this.attemptCount,
      nextRetryAtUtc: data.nextRetryAtUtc.present
          ? data.nextRetryAtUtc.value
          : this.nextRetryAtUtc,
      status: data.status.present ? data.status.value : this.status,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      createdAtUtc: data.createdAtUtc.present
          ? data.createdAtUtc.value
          : this.createdAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxOperationsTableData(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('aggregateType: $aggregateType, ')
          ..write('aggregateId: $aggregateId, ')
          ..write('operationType: $operationType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('payloadVersion: $payloadVersion, ')
          ..write('baseRevision: $baseRevision, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('nextRetryAtUtc: $nextRetryAtUtc, ')
          ..write('status: $status, ')
          ..write('lastError: $lastError, ')
          ..write('createdAtUtc: $createdAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    aggregateType,
    aggregateId,
    operationType,
    payloadJson,
    payloadVersion,
    baseRevision,
    attemptCount,
    nextRetryAtUtc,
    status,
    lastError,
    createdAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxOperationsTableData &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.aggregateType == this.aggregateType &&
          other.aggregateId == this.aggregateId &&
          other.operationType == this.operationType &&
          other.payloadJson == this.payloadJson &&
          other.payloadVersion == this.payloadVersion &&
          other.baseRevision == this.baseRevision &&
          other.attemptCount == this.attemptCount &&
          other.nextRetryAtUtc == this.nextRetryAtUtc &&
          other.status == this.status &&
          other.lastError == this.lastError &&
          other.createdAtUtc == this.createdAtUtc);
}

class OutboxOperationsTableCompanion
    extends UpdateCompanion<OutboxOperationsTableData> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String> aggregateType;
  final Value<String> aggregateId;
  final Value<String> operationType;
  final Value<String> payloadJson;
  final Value<int> payloadVersion;
  final Value<int> baseRevision;
  final Value<int> attemptCount;
  final Value<DateTime> nextRetryAtUtc;
  final Value<String> status;
  final Value<String?> lastError;
  final Value<DateTime> createdAtUtc;
  final Value<int> rowid;
  const OutboxOperationsTableCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.aggregateType = const Value.absent(),
    this.aggregateId = const Value.absent(),
    this.operationType = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.payloadVersion = const Value.absent(),
    this.baseRevision = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.nextRetryAtUtc = const Value.absent(),
    this.status = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxOperationsTableCompanion.insert({
    required String id,
    required String accountId,
    required String aggregateType,
    required String aggregateId,
    required String operationType,
    required String payloadJson,
    this.payloadVersion = const Value.absent(),
    this.baseRevision = const Value.absent(),
    this.attemptCount = const Value.absent(),
    required DateTime nextRetryAtUtc,
    this.status = const Value.absent(),
    this.lastError = const Value.absent(),
    required DateTime createdAtUtc,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       aggregateType = Value(aggregateType),
       aggregateId = Value(aggregateId),
       operationType = Value(operationType),
       payloadJson = Value(payloadJson),
       nextRetryAtUtc = Value(nextRetryAtUtc),
       createdAtUtc = Value(createdAtUtc);
  static Insertable<OutboxOperationsTableData> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? aggregateType,
    Expression<String>? aggregateId,
    Expression<String>? operationType,
    Expression<String>? payloadJson,
    Expression<int>? payloadVersion,
    Expression<int>? baseRevision,
    Expression<int>? attemptCount,
    Expression<DateTime>? nextRetryAtUtc,
    Expression<String>? status,
    Expression<String>? lastError,
    Expression<DateTime>? createdAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (aggregateType != null) 'aggregate_type': aggregateType,
      if (aggregateId != null) 'aggregate_id': aggregateId,
      if (operationType != null) 'operation_type': operationType,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (payloadVersion != null) 'payload_version': payloadVersion,
      if (baseRevision != null) 'base_revision': baseRevision,
      if (attemptCount != null) 'attempt_count': attemptCount,
      if (nextRetryAtUtc != null) 'next_retry_at_utc': nextRetryAtUtc,
      if (status != null) 'status': status,
      if (lastError != null) 'last_error': lastError,
      if (createdAtUtc != null) 'created_at_utc': createdAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxOperationsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<String>? aggregateType,
    Value<String>? aggregateId,
    Value<String>? operationType,
    Value<String>? payloadJson,
    Value<int>? payloadVersion,
    Value<int>? baseRevision,
    Value<int>? attemptCount,
    Value<DateTime>? nextRetryAtUtc,
    Value<String>? status,
    Value<String?>? lastError,
    Value<DateTime>? createdAtUtc,
    Value<int>? rowid,
  }) {
    return OutboxOperationsTableCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      aggregateType: aggregateType ?? this.aggregateType,
      aggregateId: aggregateId ?? this.aggregateId,
      operationType: operationType ?? this.operationType,
      payloadJson: payloadJson ?? this.payloadJson,
      payloadVersion: payloadVersion ?? this.payloadVersion,
      baseRevision: baseRevision ?? this.baseRevision,
      attemptCount: attemptCount ?? this.attemptCount,
      nextRetryAtUtc: nextRetryAtUtc ?? this.nextRetryAtUtc,
      status: status ?? this.status,
      lastError: lastError ?? this.lastError,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (aggregateType.present) {
      map['aggregate_type'] = Variable<String>(aggregateType.value);
    }
    if (aggregateId.present) {
      map['aggregate_id'] = Variable<String>(aggregateId.value);
    }
    if (operationType.present) {
      map['operation_type'] = Variable<String>(operationType.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (payloadVersion.present) {
      map['payload_version'] = Variable<int>(payloadVersion.value);
    }
    if (baseRevision.present) {
      map['base_revision'] = Variable<int>(baseRevision.value);
    }
    if (attemptCount.present) {
      map['attempt_count'] = Variable<int>(attemptCount.value);
    }
    if (nextRetryAtUtc.present) {
      map['next_retry_at_utc'] = Variable<DateTime>(nextRetryAtUtc.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (createdAtUtc.present) {
      map['created_at_utc'] = Variable<DateTime>(createdAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxOperationsTableCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('aggregateType: $aggregateType, ')
          ..write('aggregateId: $aggregateId, ')
          ..write('operationType: $operationType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('payloadVersion: $payloadVersion, ')
          ..write('baseRevision: $baseRevision, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('nextRetryAtUtc: $nextRetryAtUtc, ')
          ..write('status: $status, ')
          ..write('lastError: $lastError, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncStateTableTable extends SyncStateTable
    with TableInfo<$SyncStateTableTable, SyncStateTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aggregateKeyMeta = const VerificationMeta(
    'aggregateKey',
  );
  @override
  late final GeneratedColumn<String> aggregateKey = GeneratedColumn<String>(
    'aggregate_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSuccessAtUtcMeta = const VerificationMeta(
    'lastSuccessAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> lastSuccessAtUtc =
      GeneratedColumn<DateTime>(
        'last_success_at_utc',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastAttemptAtUtcMeta = const VerificationMeta(
    'lastAttemptAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> lastAttemptAtUtc =
      GeneratedColumn<DateTime>(
        'last_attempt_at_utc',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _cursorTokenMeta = const VerificationMeta(
    'cursorToken',
  );
  @override
  late final GeneratedColumn<String> cursorToken = GeneratedColumn<String>(
    'cursor_token',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    aggregateKey,
    lastSuccessAtUtc,
    lastAttemptAtUtc,
    cursorToken,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('aggregate_key')) {
      context.handle(
        _aggregateKeyMeta,
        aggregateKey.isAcceptableOrUnknown(
          data['aggregate_key']!,
          _aggregateKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_aggregateKeyMeta);
    }
    if (data.containsKey('last_success_at_utc')) {
      context.handle(
        _lastSuccessAtUtcMeta,
        lastSuccessAtUtc.isAcceptableOrUnknown(
          data['last_success_at_utc']!,
          _lastSuccessAtUtcMeta,
        ),
      );
    }
    if (data.containsKey('last_attempt_at_utc')) {
      context.handle(
        _lastAttemptAtUtcMeta,
        lastAttemptAtUtc.isAcceptableOrUnknown(
          data['last_attempt_at_utc']!,
          _lastAttemptAtUtcMeta,
        ),
      );
    }
    if (data.containsKey('cursor_token')) {
      context.handle(
        _cursorTokenMeta,
        cursorToken.isAcceptableOrUnknown(
          data['cursor_token']!,
          _cursorTokenMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, aggregateKey};
  @override
  SyncStateTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateTableData(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      aggregateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aggregate_key'],
      )!,
      lastSuccessAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_success_at_utc'],
      ),
      lastAttemptAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_attempt_at_utc'],
      ),
      cursorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cursor_token'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $SyncStateTableTable createAlias(String alias) {
    return $SyncStateTableTable(attachedDatabase, alias);
  }
}

class SyncStateTableData extends DataClass
    implements Insertable<SyncStateTableData> {
  final String accountId;
  final String aggregateKey;
  final DateTime? lastSuccessAtUtc;
  final DateTime? lastAttemptAtUtc;
  final String? cursorToken;
  final String? lastError;
  const SyncStateTableData({
    required this.accountId,
    required this.aggregateKey,
    this.lastSuccessAtUtc,
    this.lastAttemptAtUtc,
    this.cursorToken,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['aggregate_key'] = Variable<String>(aggregateKey);
    if (!nullToAbsent || lastSuccessAtUtc != null) {
      map['last_success_at_utc'] = Variable<DateTime>(lastSuccessAtUtc);
    }
    if (!nullToAbsent || lastAttemptAtUtc != null) {
      map['last_attempt_at_utc'] = Variable<DateTime>(lastAttemptAtUtc);
    }
    if (!nullToAbsent || cursorToken != null) {
      map['cursor_token'] = Variable<String>(cursorToken);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  SyncStateTableCompanion toCompanion(bool nullToAbsent) {
    return SyncStateTableCompanion(
      accountId: Value(accountId),
      aggregateKey: Value(aggregateKey),
      lastSuccessAtUtc: lastSuccessAtUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSuccessAtUtc),
      lastAttemptAtUtc: lastAttemptAtUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAttemptAtUtc),
      cursorToken: cursorToken == null && nullToAbsent
          ? const Value.absent()
          : Value(cursorToken),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory SyncStateTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateTableData(
      accountId: serializer.fromJson<String>(json['accountId']),
      aggregateKey: serializer.fromJson<String>(json['aggregateKey']),
      lastSuccessAtUtc: serializer.fromJson<DateTime?>(
        json['lastSuccessAtUtc'],
      ),
      lastAttemptAtUtc: serializer.fromJson<DateTime?>(
        json['lastAttemptAtUtc'],
      ),
      cursorToken: serializer.fromJson<String?>(json['cursorToken']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'aggregateKey': serializer.toJson<String>(aggregateKey),
      'lastSuccessAtUtc': serializer.toJson<DateTime?>(lastSuccessAtUtc),
      'lastAttemptAtUtc': serializer.toJson<DateTime?>(lastAttemptAtUtc),
      'cursorToken': serializer.toJson<String?>(cursorToken),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  SyncStateTableData copyWith({
    String? accountId,
    String? aggregateKey,
    Value<DateTime?> lastSuccessAtUtc = const Value.absent(),
    Value<DateTime?> lastAttemptAtUtc = const Value.absent(),
    Value<String?> cursorToken = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
  }) => SyncStateTableData(
    accountId: accountId ?? this.accountId,
    aggregateKey: aggregateKey ?? this.aggregateKey,
    lastSuccessAtUtc: lastSuccessAtUtc.present
        ? lastSuccessAtUtc.value
        : this.lastSuccessAtUtc,
    lastAttemptAtUtc: lastAttemptAtUtc.present
        ? lastAttemptAtUtc.value
        : this.lastAttemptAtUtc,
    cursorToken: cursorToken.present ? cursorToken.value : this.cursorToken,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  SyncStateTableData copyWithCompanion(SyncStateTableCompanion data) {
    return SyncStateTableData(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      aggregateKey: data.aggregateKey.present
          ? data.aggregateKey.value
          : this.aggregateKey,
      lastSuccessAtUtc: data.lastSuccessAtUtc.present
          ? data.lastSuccessAtUtc.value
          : this.lastSuccessAtUtc,
      lastAttemptAtUtc: data.lastAttemptAtUtc.present
          ? data.lastAttemptAtUtc.value
          : this.lastAttemptAtUtc,
      cursorToken: data.cursorToken.present
          ? data.cursorToken.value
          : this.cursorToken,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateTableData(')
          ..write('accountId: $accountId, ')
          ..write('aggregateKey: $aggregateKey, ')
          ..write('lastSuccessAtUtc: $lastSuccessAtUtc, ')
          ..write('lastAttemptAtUtc: $lastAttemptAtUtc, ')
          ..write('cursorToken: $cursorToken, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    aggregateKey,
    lastSuccessAtUtc,
    lastAttemptAtUtc,
    cursorToken,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateTableData &&
          other.accountId == this.accountId &&
          other.aggregateKey == this.aggregateKey &&
          other.lastSuccessAtUtc == this.lastSuccessAtUtc &&
          other.lastAttemptAtUtc == this.lastAttemptAtUtc &&
          other.cursorToken == this.cursorToken &&
          other.lastError == this.lastError);
}

class SyncStateTableCompanion extends UpdateCompanion<SyncStateTableData> {
  final Value<String> accountId;
  final Value<String> aggregateKey;
  final Value<DateTime?> lastSuccessAtUtc;
  final Value<DateTime?> lastAttemptAtUtc;
  final Value<String?> cursorToken;
  final Value<String?> lastError;
  final Value<int> rowid;
  const SyncStateTableCompanion({
    this.accountId = const Value.absent(),
    this.aggregateKey = const Value.absent(),
    this.lastSuccessAtUtc = const Value.absent(),
    this.lastAttemptAtUtc = const Value.absent(),
    this.cursorToken = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStateTableCompanion.insert({
    required String accountId,
    required String aggregateKey,
    this.lastSuccessAtUtc = const Value.absent(),
    this.lastAttemptAtUtc = const Value.absent(),
    this.cursorToken = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       aggregateKey = Value(aggregateKey);
  static Insertable<SyncStateTableData> custom({
    Expression<String>? accountId,
    Expression<String>? aggregateKey,
    Expression<DateTime>? lastSuccessAtUtc,
    Expression<DateTime>? lastAttemptAtUtc,
    Expression<String>? cursorToken,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (aggregateKey != null) 'aggregate_key': aggregateKey,
      if (lastSuccessAtUtc != null) 'last_success_at_utc': lastSuccessAtUtc,
      if (lastAttemptAtUtc != null) 'last_attempt_at_utc': lastAttemptAtUtc,
      if (cursorToken != null) 'cursor_token': cursorToken,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStateTableCompanion copyWith({
    Value<String>? accountId,
    Value<String>? aggregateKey,
    Value<DateTime?>? lastSuccessAtUtc,
    Value<DateTime?>? lastAttemptAtUtc,
    Value<String?>? cursorToken,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return SyncStateTableCompanion(
      accountId: accountId ?? this.accountId,
      aggregateKey: aggregateKey ?? this.aggregateKey,
      lastSuccessAtUtc: lastSuccessAtUtc ?? this.lastSuccessAtUtc,
      lastAttemptAtUtc: lastAttemptAtUtc ?? this.lastAttemptAtUtc,
      cursorToken: cursorToken ?? this.cursorToken,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (aggregateKey.present) {
      map['aggregate_key'] = Variable<String>(aggregateKey.value);
    }
    if (lastSuccessAtUtc.present) {
      map['last_success_at_utc'] = Variable<DateTime>(lastSuccessAtUtc.value);
    }
    if (lastAttemptAtUtc.present) {
      map['last_attempt_at_utc'] = Variable<DateTime>(lastAttemptAtUtc.value);
    }
    if (cursorToken.present) {
      map['cursor_token'] = Variable<String>(cursorToken.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateTableCompanion(')
          ..write('accountId: $accountId, ')
          ..write('aggregateKey: $aggregateKey, ')
          ..write('lastSuccessAtUtc: $lastSuccessAtUtc, ')
          ..write('lastAttemptAtUtc: $lastAttemptAtUtc, ')
          ..write('cursorToken: $cursorToken, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedPostalEntriesTableTable extends CachedPostalEntriesTable
    with
        TableInfo<
          $CachedPostalEntriesTableTable,
          CachedPostalEntriesTableData
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedPostalEntriesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cacheKeyMeta = const VerificationMeta(
    'cacheKey',
  );
  @override
  late final GeneratedColumn<String> cacheKey = GeneratedColumn<String>(
    'cache_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cachedAtUtcMeta = const VerificationMeta(
    'cachedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAtUtc = GeneratedColumn<DateTime>(
    'cached_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [cacheKey, payloadJson, cachedAtUtc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_postal_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedPostalEntriesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('cache_key')) {
      context.handle(
        _cacheKeyMeta,
        cacheKey.isAcceptableOrUnknown(data['cache_key']!, _cacheKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_cacheKeyMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('cached_at_utc')) {
      context.handle(
        _cachedAtUtcMeta,
        cachedAtUtc.isAcceptableOrUnknown(
          data['cached_at_utc']!,
          _cachedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cachedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cacheKey};
  @override
  CachedPostalEntriesTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedPostalEntriesTableData(
      cacheKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cache_key'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      cachedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at_utc'],
      )!,
    );
  }

  @override
  $CachedPostalEntriesTableTable createAlias(String alias) {
    return $CachedPostalEntriesTableTable(attachedDatabase, alias);
  }
}

class CachedPostalEntriesTableData extends DataClass
    implements Insertable<CachedPostalEntriesTableData> {
  final String cacheKey;
  final String payloadJson;
  final DateTime cachedAtUtc;
  const CachedPostalEntriesTableData({
    required this.cacheKey,
    required this.payloadJson,
    required this.cachedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['cache_key'] = Variable<String>(cacheKey);
    map['payload_json'] = Variable<String>(payloadJson);
    map['cached_at_utc'] = Variable<DateTime>(cachedAtUtc);
    return map;
  }

  CachedPostalEntriesTableCompanion toCompanion(bool nullToAbsent) {
    return CachedPostalEntriesTableCompanion(
      cacheKey: Value(cacheKey),
      payloadJson: Value(payloadJson),
      cachedAtUtc: Value(cachedAtUtc),
    );
  }

  factory CachedPostalEntriesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedPostalEntriesTableData(
      cacheKey: serializer.fromJson<String>(json['cacheKey']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      cachedAtUtc: serializer.fromJson<DateTime>(json['cachedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cacheKey': serializer.toJson<String>(cacheKey),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'cachedAtUtc': serializer.toJson<DateTime>(cachedAtUtc),
    };
  }

  CachedPostalEntriesTableData copyWith({
    String? cacheKey,
    String? payloadJson,
    DateTime? cachedAtUtc,
  }) => CachedPostalEntriesTableData(
    cacheKey: cacheKey ?? this.cacheKey,
    payloadJson: payloadJson ?? this.payloadJson,
    cachedAtUtc: cachedAtUtc ?? this.cachedAtUtc,
  );
  CachedPostalEntriesTableData copyWithCompanion(
    CachedPostalEntriesTableCompanion data,
  ) {
    return CachedPostalEntriesTableData(
      cacheKey: data.cacheKey.present ? data.cacheKey.value : this.cacheKey,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      cachedAtUtc: data.cachedAtUtc.present
          ? data.cachedAtUtc.value
          : this.cachedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedPostalEntriesTableData(')
          ..write('cacheKey: $cacheKey, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('cachedAtUtc: $cachedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(cacheKey, payloadJson, cachedAtUtc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedPostalEntriesTableData &&
          other.cacheKey == this.cacheKey &&
          other.payloadJson == this.payloadJson &&
          other.cachedAtUtc == this.cachedAtUtc);
}

class CachedPostalEntriesTableCompanion
    extends UpdateCompanion<CachedPostalEntriesTableData> {
  final Value<String> cacheKey;
  final Value<String> payloadJson;
  final Value<DateTime> cachedAtUtc;
  final Value<int> rowid;
  const CachedPostalEntriesTableCompanion({
    this.cacheKey = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.cachedAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedPostalEntriesTableCompanion.insert({
    required String cacheKey,
    required String payloadJson,
    required DateTime cachedAtUtc,
    this.rowid = const Value.absent(),
  }) : cacheKey = Value(cacheKey),
       payloadJson = Value(payloadJson),
       cachedAtUtc = Value(cachedAtUtc);
  static Insertable<CachedPostalEntriesTableData> custom({
    Expression<String>? cacheKey,
    Expression<String>? payloadJson,
    Expression<DateTime>? cachedAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cacheKey != null) 'cache_key': cacheKey,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (cachedAtUtc != null) 'cached_at_utc': cachedAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedPostalEntriesTableCompanion copyWith({
    Value<String>? cacheKey,
    Value<String>? payloadJson,
    Value<DateTime>? cachedAtUtc,
    Value<int>? rowid,
  }) {
    return CachedPostalEntriesTableCompanion(
      cacheKey: cacheKey ?? this.cacheKey,
      payloadJson: payloadJson ?? this.payloadJson,
      cachedAtUtc: cachedAtUtc ?? this.cachedAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cacheKey.present) {
      map['cache_key'] = Variable<String>(cacheKey.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (cachedAtUtc.present) {
      map['cached_at_utc'] = Variable<DateTime>(cachedAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedPostalEntriesTableCompanion(')
          ..write('cacheKey: $cacheKey, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('cachedAtUtc: $cachedAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IbgeTerritoriesTableTable extends IbgeTerritoriesTable
    with TableInfo<$IbgeTerritoriesTableTable, IbgeTerritoriesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IbgeTerritoriesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _stateUfMeta = const VerificationMeta(
    'stateUf',
  );
  @override
  late final GeneratedColumn<String> stateUf = GeneratedColumn<String>(
    'state_uf',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cachedAtUtcMeta = const VerificationMeta(
    'cachedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAtUtc = GeneratedColumn<DateTime>(
    'cached_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [stateUf, payloadJson, cachedAtUtc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ibge_territories';
  @override
  VerificationContext validateIntegrity(
    Insertable<IbgeTerritoriesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('state_uf')) {
      context.handle(
        _stateUfMeta,
        stateUf.isAcceptableOrUnknown(data['state_uf']!, _stateUfMeta),
      );
    } else if (isInserting) {
      context.missing(_stateUfMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('cached_at_utc')) {
      context.handle(
        _cachedAtUtcMeta,
        cachedAtUtc.isAcceptableOrUnknown(
          data['cached_at_utc']!,
          _cachedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cachedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {stateUf};
  @override
  IbgeTerritoriesTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IbgeTerritoriesTableData(
      stateUf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state_uf'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      cachedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at_utc'],
      )!,
    );
  }

  @override
  $IbgeTerritoriesTableTable createAlias(String alias) {
    return $IbgeTerritoriesTableTable(attachedDatabase, alias);
  }
}

class IbgeTerritoriesTableData extends DataClass
    implements Insertable<IbgeTerritoriesTableData> {
  final String stateUf;
  final String payloadJson;
  final DateTime cachedAtUtc;
  const IbgeTerritoriesTableData({
    required this.stateUf,
    required this.payloadJson,
    required this.cachedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['state_uf'] = Variable<String>(stateUf);
    map['payload_json'] = Variable<String>(payloadJson);
    map['cached_at_utc'] = Variable<DateTime>(cachedAtUtc);
    return map;
  }

  IbgeTerritoriesTableCompanion toCompanion(bool nullToAbsent) {
    return IbgeTerritoriesTableCompanion(
      stateUf: Value(stateUf),
      payloadJson: Value(payloadJson),
      cachedAtUtc: Value(cachedAtUtc),
    );
  }

  factory IbgeTerritoriesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IbgeTerritoriesTableData(
      stateUf: serializer.fromJson<String>(json['stateUf']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      cachedAtUtc: serializer.fromJson<DateTime>(json['cachedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stateUf': serializer.toJson<String>(stateUf),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'cachedAtUtc': serializer.toJson<DateTime>(cachedAtUtc),
    };
  }

  IbgeTerritoriesTableData copyWith({
    String? stateUf,
    String? payloadJson,
    DateTime? cachedAtUtc,
  }) => IbgeTerritoriesTableData(
    stateUf: stateUf ?? this.stateUf,
    payloadJson: payloadJson ?? this.payloadJson,
    cachedAtUtc: cachedAtUtc ?? this.cachedAtUtc,
  );
  IbgeTerritoriesTableData copyWithCompanion(
    IbgeTerritoriesTableCompanion data,
  ) {
    return IbgeTerritoriesTableData(
      stateUf: data.stateUf.present ? data.stateUf.value : this.stateUf,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      cachedAtUtc: data.cachedAtUtc.present
          ? data.cachedAtUtc.value
          : this.cachedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IbgeTerritoriesTableData(')
          ..write('stateUf: $stateUf, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('cachedAtUtc: $cachedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(stateUf, payloadJson, cachedAtUtc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IbgeTerritoriesTableData &&
          other.stateUf == this.stateUf &&
          other.payloadJson == this.payloadJson &&
          other.cachedAtUtc == this.cachedAtUtc);
}

class IbgeTerritoriesTableCompanion
    extends UpdateCompanion<IbgeTerritoriesTableData> {
  final Value<String> stateUf;
  final Value<String> payloadJson;
  final Value<DateTime> cachedAtUtc;
  final Value<int> rowid;
  const IbgeTerritoriesTableCompanion({
    this.stateUf = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.cachedAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IbgeTerritoriesTableCompanion.insert({
    required String stateUf,
    required String payloadJson,
    required DateTime cachedAtUtc,
    this.rowid = const Value.absent(),
  }) : stateUf = Value(stateUf),
       payloadJson = Value(payloadJson),
       cachedAtUtc = Value(cachedAtUtc);
  static Insertable<IbgeTerritoriesTableData> custom({
    Expression<String>? stateUf,
    Expression<String>? payloadJson,
    Expression<DateTime>? cachedAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stateUf != null) 'state_uf': stateUf,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (cachedAtUtc != null) 'cached_at_utc': cachedAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IbgeTerritoriesTableCompanion copyWith({
    Value<String>? stateUf,
    Value<String>? payloadJson,
    Value<DateTime>? cachedAtUtc,
    Value<int>? rowid,
  }) {
    return IbgeTerritoriesTableCompanion(
      stateUf: stateUf ?? this.stateUf,
      payloadJson: payloadJson ?? this.payloadJson,
      cachedAtUtc: cachedAtUtc ?? this.cachedAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stateUf.present) {
      map['state_uf'] = Variable<String>(stateUf.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (cachedAtUtc.present) {
      map['cached_at_utc'] = Variable<DateTime>(cachedAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IbgeTerritoriesTableCompanion(')
          ..write('stateUf: $stateUf, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('cachedAtUtc: $cachedAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LocationsTableTable locationsTable = $LocationsTableTable(this);
  late final $WeatherSnapshotsTableTable weatherSnapshotsTable =
      $WeatherSnapshotsTableTable(this);
  late final $OfficialAlertsTableTable officialAlertsTable =
      $OfficialAlertsTableTable(this);
  late final $MarketQuotesTableTable marketQuotesTable =
      $MarketQuotesTableTable(this);
  late final $RainReportsTableTable rainReportsTable = $RainReportsTableTable(
    this,
  );
  late final $AlertActionsTableTable alertActionsTable =
      $AlertActionsTableTable(this);
  late final $PreferencesTableTable preferencesTable = $PreferencesTableTable(
    this,
  );
  late final $OutboxOperationsTableTable outboxOperationsTable =
      $OutboxOperationsTableTable(this);
  late final $SyncStateTableTable syncStateTable = $SyncStateTableTable(this);
  late final $CachedPostalEntriesTableTable cachedPostalEntriesTable =
      $CachedPostalEntriesTableTable(this);
  late final $IbgeTerritoriesTableTable ibgeTerritoriesTable =
      $IbgeTerritoriesTableTable(this);
  late final Index idxLocationsAccountActive = Index(
    'idx_locations_account_active',
    'CREATE INDEX idx_locations_account_active ON locations (account_id, is_active)',
  );
  late final Index idxWeatherSnapshotsLocFetched = Index(
    'idx_weather_snapshots_loc_fetched',
    'CREATE INDEX idx_weather_snapshots_loc_fetched ON weather_snapshots (account_id, location_id, fetched_at_utc)',
  );
  late final Index idxOfficialAlertsUfEnds = Index(
    'idx_official_alerts_uf_ends',
    'CREATE INDEX idx_official_alerts_uf_ends ON official_alerts (state_uf, ends_at_utc)',
  );
  late final Index idxRainReportsLocCreated = Index(
    'idx_rain_reports_loc_created',
    'CREATE INDEX idx_rain_reports_loc_created ON rain_reports (account_id, location_id, created_at_utc)',
  );
  late final Index idxOutboxStatusNextRetry = Index(
    'idx_outbox_status_next_retry',
    'CREATE INDEX idx_outbox_status_next_retry ON outbox_operations (status, next_retry_at_utc)',
  );
  late final PreferencesDao preferencesDao = PreferencesDao(
    this as AppDatabase,
  );
  late final OutboxDao outboxDao = OutboxDao(this as AppDatabase);
  late final SyncStateDao syncStateDao = SyncStateDao(this as AppDatabase);
  late final LocationsDao locationsDao = LocationsDao(this as AppDatabase);
  late final WeatherDao weatherDao = WeatherDao(this as AppDatabase);
  late final AlertsDao alertsDao = AlertsDao(this as AppDatabase);
  late final MarketDao marketDao = MarketDao(this as AppDatabase);
  late final RainReportsDao rainReportsDao = RainReportsDao(
    this as AppDatabase,
  );
  late final GeoCacheDao geoCacheDao = GeoCacheDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    locationsTable,
    weatherSnapshotsTable,
    officialAlertsTable,
    marketQuotesTable,
    rainReportsTable,
    alertActionsTable,
    preferencesTable,
    outboxOperationsTable,
    syncStateTable,
    cachedPostalEntriesTable,
    ibgeTerritoriesTable,
    idxLocationsAccountActive,
    idxWeatherSnapshotsLocFetched,
    idxOfficialAlertsUfEnds,
    idxRainReportsLocCreated,
    idxOutboxStatusNextRetry,
  ];
}

typedef $$LocationsTableTableCreateCompanionBuilder =
    LocationsTableCompanion Function({
      required String id,
      required String accountId,
      required String propertyName,
      required String cep,
      required String city,
      required String stateUf,
      Value<String?> ibgeCode,
      Value<String> neighborhood,
      Value<String> streetOrReference,
      required String primaryCrop,
      Value<String> cropsJson,
      required double areaHa,
      required double latitude,
      required double longitude,
      Value<bool> isActive,
      Value<bool> isDeleted,
      required DateTime registeredAtUtc,
      required DateTime updatedAtUtc,
      Value<int> revision,
      Value<String> syncStatus,
      Value<int> rowid,
    });
typedef $$LocationsTableTableUpdateCompanionBuilder =
    LocationsTableCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<String> propertyName,
      Value<String> cep,
      Value<String> city,
      Value<String> stateUf,
      Value<String?> ibgeCode,
      Value<String> neighborhood,
      Value<String> streetOrReference,
      Value<String> primaryCrop,
      Value<String> cropsJson,
      Value<double> areaHa,
      Value<double> latitude,
      Value<double> longitude,
      Value<bool> isActive,
      Value<bool> isDeleted,
      Value<DateTime> registeredAtUtc,
      Value<DateTime> updatedAtUtc,
      Value<int> revision,
      Value<String> syncStatus,
      Value<int> rowid,
    });

class $$LocationsTableTableFilterComposer
    extends Composer<_$AppDatabase, $LocationsTableTable> {
  $$LocationsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get propertyName => $composableBuilder(
    column: $table.propertyName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cep => $composableBuilder(
    column: $table.cep,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stateUf => $composableBuilder(
    column: $table.stateUf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ibgeCode => $composableBuilder(
    column: $table.ibgeCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get neighborhood => $composableBuilder(
    column: $table.neighborhood,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get streetOrReference => $composableBuilder(
    column: $table.streetOrReference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get primaryCrop => $composableBuilder(
    column: $table.primaryCrop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cropsJson => $composableBuilder(
    column: $table.cropsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get areaHa => $composableBuilder(
    column: $table.areaHa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get registeredAtUtc => $composableBuilder(
    column: $table.registeredAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocationsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $LocationsTableTable> {
  $$LocationsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get propertyName => $composableBuilder(
    column: $table.propertyName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cep => $composableBuilder(
    column: $table.cep,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stateUf => $composableBuilder(
    column: $table.stateUf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ibgeCode => $composableBuilder(
    column: $table.ibgeCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get neighborhood => $composableBuilder(
    column: $table.neighborhood,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get streetOrReference => $composableBuilder(
    column: $table.streetOrReference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get primaryCrop => $composableBuilder(
    column: $table.primaryCrop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cropsJson => $composableBuilder(
    column: $table.cropsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get areaHa => $composableBuilder(
    column: $table.areaHa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get registeredAtUtc => $composableBuilder(
    column: $table.registeredAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocationsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocationsTableTable> {
  $$LocationsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get propertyName => $composableBuilder(
    column: $table.propertyName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cep =>
      $composableBuilder(column: $table.cep, builder: (column) => column);

  GeneratedColumn<String> get city =>
      $composableBuilder(column: $table.city, builder: (column) => column);

  GeneratedColumn<String> get stateUf =>
      $composableBuilder(column: $table.stateUf, builder: (column) => column);

  GeneratedColumn<String> get ibgeCode =>
      $composableBuilder(column: $table.ibgeCode, builder: (column) => column);

  GeneratedColumn<String> get neighborhood => $composableBuilder(
    column: $table.neighborhood,
    builder: (column) => column,
  );

  GeneratedColumn<String> get streetOrReference => $composableBuilder(
    column: $table.streetOrReference,
    builder: (column) => column,
  );

  GeneratedColumn<String> get primaryCrop => $composableBuilder(
    column: $table.primaryCrop,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cropsJson =>
      $composableBuilder(column: $table.cropsJson, builder: (column) => column);

  GeneratedColumn<double> get areaHa =>
      $composableBuilder(column: $table.areaHa, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<DateTime> get registeredAtUtc => $composableBuilder(
    column: $table.registeredAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );
}

class $$LocationsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocationsTableTable,
          LocationsTableData,
          $$LocationsTableTableFilterComposer,
          $$LocationsTableTableOrderingComposer,
          $$LocationsTableTableAnnotationComposer,
          $$LocationsTableTableCreateCompanionBuilder,
          $$LocationsTableTableUpdateCompanionBuilder,
          (
            LocationsTableData,
            BaseReferences<
              _$AppDatabase,
              $LocationsTableTable,
              LocationsTableData
            >,
          ),
          LocationsTableData,
          PrefetchHooks Function()
        > {
  $$LocationsTableTableTableManager(
    _$AppDatabase db,
    $LocationsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocationsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocationsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocationsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> propertyName = const Value.absent(),
                Value<String> cep = const Value.absent(),
                Value<String> city = const Value.absent(),
                Value<String> stateUf = const Value.absent(),
                Value<String?> ibgeCode = const Value.absent(),
                Value<String> neighborhood = const Value.absent(),
                Value<String> streetOrReference = const Value.absent(),
                Value<String> primaryCrop = const Value.absent(),
                Value<String> cropsJson = const Value.absent(),
                Value<double> areaHa = const Value.absent(),
                Value<double> latitude = const Value.absent(),
                Value<double> longitude = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<DateTime> registeredAtUtc = const Value.absent(),
                Value<DateTime> updatedAtUtc = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocationsTableCompanion(
                id: id,
                accountId: accountId,
                propertyName: propertyName,
                cep: cep,
                city: city,
                stateUf: stateUf,
                ibgeCode: ibgeCode,
                neighborhood: neighborhood,
                streetOrReference: streetOrReference,
                primaryCrop: primaryCrop,
                cropsJson: cropsJson,
                areaHa: areaHa,
                latitude: latitude,
                longitude: longitude,
                isActive: isActive,
                isDeleted: isDeleted,
                registeredAtUtc: registeredAtUtc,
                updatedAtUtc: updatedAtUtc,
                revision: revision,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required String propertyName,
                required String cep,
                required String city,
                required String stateUf,
                Value<String?> ibgeCode = const Value.absent(),
                Value<String> neighborhood = const Value.absent(),
                Value<String> streetOrReference = const Value.absent(),
                required String primaryCrop,
                Value<String> cropsJson = const Value.absent(),
                required double areaHa,
                required double latitude,
                required double longitude,
                Value<bool> isActive = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                required DateTime registeredAtUtc,
                required DateTime updatedAtUtc,
                Value<int> revision = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocationsTableCompanion.insert(
                id: id,
                accountId: accountId,
                propertyName: propertyName,
                cep: cep,
                city: city,
                stateUf: stateUf,
                ibgeCode: ibgeCode,
                neighborhood: neighborhood,
                streetOrReference: streetOrReference,
                primaryCrop: primaryCrop,
                cropsJson: cropsJson,
                areaHa: areaHa,
                latitude: latitude,
                longitude: longitude,
                isActive: isActive,
                isDeleted: isDeleted,
                registeredAtUtc: registeredAtUtc,
                updatedAtUtc: updatedAtUtc,
                revision: revision,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocationsTableTable, LocationsTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocationsTableTable,
                    LocationsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocationsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocationsTableTable,
      LocationsTableData,
      $$LocationsTableTableFilterComposer,
      $$LocationsTableTableOrderingComposer,
      $$LocationsTableTableAnnotationComposer,
      $$LocationsTableTableCreateCompanionBuilder,
      $$LocationsTableTableUpdateCompanionBuilder,
      (
        LocationsTableData,
        BaseReferences<_$AppDatabase, $LocationsTableTable, LocationsTableData>,
      ),
      LocationsTableData,
      PrefetchHooks Function()
    >;
typedef $$WeatherSnapshotsTableTableCreateCompanionBuilder =
    WeatherSnapshotsTableCompanion Function({
      required String id,
      required String accountId,
      required String locationId,
      required double latitudeRounded,
      required double longitudeRounded,
      required String sourceName,
      required DateTime fetchedAtUtc,
      required DateTime validUntilUtc,
      required String payloadJson,
      Value<String?> lastError,
      Value<int> schemaVersion,
      Value<int> rowid,
    });
typedef $$WeatherSnapshotsTableTableUpdateCompanionBuilder =
    WeatherSnapshotsTableCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<String> locationId,
      Value<double> latitudeRounded,
      Value<double> longitudeRounded,
      Value<String> sourceName,
      Value<DateTime> fetchedAtUtc,
      Value<DateTime> validUntilUtc,
      Value<String> payloadJson,
      Value<String?> lastError,
      Value<int> schemaVersion,
      Value<int> rowid,
    });

class $$WeatherSnapshotsTableTableFilterComposer
    extends Composer<_$AppDatabase, $WeatherSnapshotsTableTable> {
  $$WeatherSnapshotsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locationId => $composableBuilder(
    column: $table.locationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitudeRounded => $composableBuilder(
    column: $table.latitudeRounded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitudeRounded => $composableBuilder(
    column: $table.longitudeRounded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAtUtc => $composableBuilder(
    column: $table.fetchedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get validUntilUtc => $composableBuilder(
    column: $table.validUntilUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WeatherSnapshotsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $WeatherSnapshotsTableTable> {
  $$WeatherSnapshotsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locationId => $composableBuilder(
    column: $table.locationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitudeRounded => $composableBuilder(
    column: $table.latitudeRounded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitudeRounded => $composableBuilder(
    column: $table.longitudeRounded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAtUtc => $composableBuilder(
    column: $table.fetchedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get validUntilUtc => $composableBuilder(
    column: $table.validUntilUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WeatherSnapshotsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $WeatherSnapshotsTableTable> {
  $$WeatherSnapshotsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get locationId => $composableBuilder(
    column: $table.locationId,
    builder: (column) => column,
  );

  GeneratedColumn<double> get latitudeRounded => $composableBuilder(
    column: $table.latitudeRounded,
    builder: (column) => column,
  );

  GeneratedColumn<double> get longitudeRounded => $composableBuilder(
    column: $table.longitudeRounded,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAtUtc => $composableBuilder(
    column: $table.fetchedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get validUntilUtc => $composableBuilder(
    column: $table.validUntilUtc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => column,
  );
}

class $$WeatherSnapshotsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WeatherSnapshotsTableTable,
          WeatherSnapshotsTableData,
          $$WeatherSnapshotsTableTableFilterComposer,
          $$WeatherSnapshotsTableTableOrderingComposer,
          $$WeatherSnapshotsTableTableAnnotationComposer,
          $$WeatherSnapshotsTableTableCreateCompanionBuilder,
          $$WeatherSnapshotsTableTableUpdateCompanionBuilder,
          (
            WeatherSnapshotsTableData,
            BaseReferences<
              _$AppDatabase,
              $WeatherSnapshotsTableTable,
              WeatherSnapshotsTableData
            >,
          ),
          WeatherSnapshotsTableData,
          PrefetchHooks Function()
        > {
  $$WeatherSnapshotsTableTableTableManager(
    _$AppDatabase db,
    $WeatherSnapshotsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WeatherSnapshotsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$WeatherSnapshotsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$WeatherSnapshotsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> locationId = const Value.absent(),
                Value<double> latitudeRounded = const Value.absent(),
                Value<double> longitudeRounded = const Value.absent(),
                Value<String> sourceName = const Value.absent(),
                Value<DateTime> fetchedAtUtc = const Value.absent(),
                Value<DateTime> validUntilUtc = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WeatherSnapshotsTableCompanion(
                id: id,
                accountId: accountId,
                locationId: locationId,
                latitudeRounded: latitudeRounded,
                longitudeRounded: longitudeRounded,
                sourceName: sourceName,
                fetchedAtUtc: fetchedAtUtc,
                validUntilUtc: validUntilUtc,
                payloadJson: payloadJson,
                lastError: lastError,
                schemaVersion: schemaVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required String locationId,
                required double latitudeRounded,
                required double longitudeRounded,
                required String sourceName,
                required DateTime fetchedAtUtc,
                required DateTime validUntilUtc,
                required String payloadJson,
                Value<String?> lastError = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WeatherSnapshotsTableCompanion.insert(
                id: id,
                accountId: accountId,
                locationId: locationId,
                latitudeRounded: latitudeRounded,
                longitudeRounded: longitudeRounded,
                sourceName: sourceName,
                fetchedAtUtc: fetchedAtUtc,
                validUntilUtc: validUntilUtc,
                payloadJson: payloadJson,
                lastError: lastError,
                schemaVersion: schemaVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $WeatherSnapshotsTableTable,
                    WeatherSnapshotsTableData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $WeatherSnapshotsTableTable,
                    WeatherSnapshotsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WeatherSnapshotsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WeatherSnapshotsTableTable,
      WeatherSnapshotsTableData,
      $$WeatherSnapshotsTableTableFilterComposer,
      $$WeatherSnapshotsTableTableOrderingComposer,
      $$WeatherSnapshotsTableTableAnnotationComposer,
      $$WeatherSnapshotsTableTableCreateCompanionBuilder,
      $$WeatherSnapshotsTableTableUpdateCompanionBuilder,
      (
        WeatherSnapshotsTableData,
        BaseReferences<
          _$AppDatabase,
          $WeatherSnapshotsTableTable,
          WeatherSnapshotsTableData
        >,
      ),
      WeatherSnapshotsTableData,
      PrefetchHooks Function()
    >;
typedef $$OfficialAlertsTableTableCreateCompanionBuilder =
    OfficialAlertsTableCompanion Function({
      required String id,
      required String stateUf,
      required String issuerOrg,
      required String event,
      required String severity,
      required int level,
      Value<DateTime?> startsAtUtc,
      Value<DateTime?> endsAtUtc,
      required DateTime fetchedAtUtc,
      Value<bool> isOfficialSource,
      required String payloadJson,
      Value<int> rowid,
    });
typedef $$OfficialAlertsTableTableUpdateCompanionBuilder =
    OfficialAlertsTableCompanion Function({
      Value<String> id,
      Value<String> stateUf,
      Value<String> issuerOrg,
      Value<String> event,
      Value<String> severity,
      Value<int> level,
      Value<DateTime?> startsAtUtc,
      Value<DateTime?> endsAtUtc,
      Value<DateTime> fetchedAtUtc,
      Value<bool> isOfficialSource,
      Value<String> payloadJson,
      Value<int> rowid,
    });

class $$OfficialAlertsTableTableFilterComposer
    extends Composer<_$AppDatabase, $OfficialAlertsTableTable> {
  $$OfficialAlertsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stateUf => $composableBuilder(
    column: $table.stateUf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get issuerOrg => $composableBuilder(
    column: $table.issuerOrg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get event => $composableBuilder(
    column: $table.event,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startsAtUtc => $composableBuilder(
    column: $table.startsAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endsAtUtc => $composableBuilder(
    column: $table.endsAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAtUtc => $composableBuilder(
    column: $table.fetchedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isOfficialSource => $composableBuilder(
    column: $table.isOfficialSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OfficialAlertsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $OfficialAlertsTableTable> {
  $$OfficialAlertsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stateUf => $composableBuilder(
    column: $table.stateUf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get issuerOrg => $composableBuilder(
    column: $table.issuerOrg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get event => $composableBuilder(
    column: $table.event,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startsAtUtc => $composableBuilder(
    column: $table.startsAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endsAtUtc => $composableBuilder(
    column: $table.endsAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAtUtc => $composableBuilder(
    column: $table.fetchedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isOfficialSource => $composableBuilder(
    column: $table.isOfficialSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OfficialAlertsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $OfficialAlertsTableTable> {
  $$OfficialAlertsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get stateUf =>
      $composableBuilder(column: $table.stateUf, builder: (column) => column);

  GeneratedColumn<String> get issuerOrg =>
      $composableBuilder(column: $table.issuerOrg, builder: (column) => column);

  GeneratedColumn<String> get event =>
      $composableBuilder(column: $table.event, builder: (column) => column);

  GeneratedColumn<String> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => column);

  GeneratedColumn<int> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<DateTime> get startsAtUtc => $composableBuilder(
    column: $table.startsAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get endsAtUtc =>
      $composableBuilder(column: $table.endsAtUtc, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAtUtc => $composableBuilder(
    column: $table.fetchedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isOfficialSource => $composableBuilder(
    column: $table.isOfficialSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );
}

class $$OfficialAlertsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OfficialAlertsTableTable,
          OfficialAlertsTableData,
          $$OfficialAlertsTableTableFilterComposer,
          $$OfficialAlertsTableTableOrderingComposer,
          $$OfficialAlertsTableTableAnnotationComposer,
          $$OfficialAlertsTableTableCreateCompanionBuilder,
          $$OfficialAlertsTableTableUpdateCompanionBuilder,
          (
            OfficialAlertsTableData,
            BaseReferences<
              _$AppDatabase,
              $OfficialAlertsTableTable,
              OfficialAlertsTableData
            >,
          ),
          OfficialAlertsTableData,
          PrefetchHooks Function()
        > {
  $$OfficialAlertsTableTableTableManager(
    _$AppDatabase db,
    $OfficialAlertsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OfficialAlertsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OfficialAlertsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$OfficialAlertsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> stateUf = const Value.absent(),
                Value<String> issuerOrg = const Value.absent(),
                Value<String> event = const Value.absent(),
                Value<String> severity = const Value.absent(),
                Value<int> level = const Value.absent(),
                Value<DateTime?> startsAtUtc = const Value.absent(),
                Value<DateTime?> endsAtUtc = const Value.absent(),
                Value<DateTime> fetchedAtUtc = const Value.absent(),
                Value<bool> isOfficialSource = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OfficialAlertsTableCompanion(
                id: id,
                stateUf: stateUf,
                issuerOrg: issuerOrg,
                event: event,
                severity: severity,
                level: level,
                startsAtUtc: startsAtUtc,
                endsAtUtc: endsAtUtc,
                fetchedAtUtc: fetchedAtUtc,
                isOfficialSource: isOfficialSource,
                payloadJson: payloadJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String stateUf,
                required String issuerOrg,
                required String event,
                required String severity,
                required int level,
                Value<DateTime?> startsAtUtc = const Value.absent(),
                Value<DateTime?> endsAtUtc = const Value.absent(),
                required DateTime fetchedAtUtc,
                Value<bool> isOfficialSource = const Value.absent(),
                required String payloadJson,
                Value<int> rowid = const Value.absent(),
              }) => OfficialAlertsTableCompanion.insert(
                id: id,
                stateUf: stateUf,
                issuerOrg: issuerOrg,
                event: event,
                severity: severity,
                level: level,
                startsAtUtc: startsAtUtc,
                endsAtUtc: endsAtUtc,
                fetchedAtUtc: fetchedAtUtc,
                isOfficialSource: isOfficialSource,
                payloadJson: payloadJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $OfficialAlertsTableTable,
                    OfficialAlertsTableData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $OfficialAlertsTableTable,
                    OfficialAlertsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OfficialAlertsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OfficialAlertsTableTable,
      OfficialAlertsTableData,
      $$OfficialAlertsTableTableFilterComposer,
      $$OfficialAlertsTableTableOrderingComposer,
      $$OfficialAlertsTableTableAnnotationComposer,
      $$OfficialAlertsTableTableCreateCompanionBuilder,
      $$OfficialAlertsTableTableUpdateCompanionBuilder,
      (
        OfficialAlertsTableData,
        BaseReferences<
          _$AppDatabase,
          $OfficialAlertsTableTable,
          OfficialAlertsTableData
        >,
      ),
      OfficialAlertsTableData,
      PrefetchHooks Function()
    >;
typedef $$MarketQuotesTableTableCreateCompanionBuilder =
    MarketQuotesTableCompanion Function({
      required String id,
      required String groupKind,
      required String sourceName,
      Value<bool> isLive,
      required DateTime fetchedAtUtc,
      required String payloadJson,
      Value<int> rowid,
    });
typedef $$MarketQuotesTableTableUpdateCompanionBuilder =
    MarketQuotesTableCompanion Function({
      Value<String> id,
      Value<String> groupKind,
      Value<String> sourceName,
      Value<bool> isLive,
      Value<DateTime> fetchedAtUtc,
      Value<String> payloadJson,
      Value<int> rowid,
    });

class $$MarketQuotesTableTableFilterComposer
    extends Composer<_$AppDatabase, $MarketQuotesTableTable> {
  $$MarketQuotesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupKind => $composableBuilder(
    column: $table.groupKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isLive => $composableBuilder(
    column: $table.isLive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAtUtc => $composableBuilder(
    column: $table.fetchedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MarketQuotesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $MarketQuotesTableTable> {
  $$MarketQuotesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupKind => $composableBuilder(
    column: $table.groupKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isLive => $composableBuilder(
    column: $table.isLive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAtUtc => $composableBuilder(
    column: $table.fetchedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MarketQuotesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $MarketQuotesTableTable> {
  $$MarketQuotesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get groupKind =>
      $composableBuilder(column: $table.groupKind, builder: (column) => column);

  GeneratedColumn<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isLive =>
      $composableBuilder(column: $table.isLive, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAtUtc => $composableBuilder(
    column: $table.fetchedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );
}

class $$MarketQuotesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MarketQuotesTableTable,
          MarketQuotesTableData,
          $$MarketQuotesTableTableFilterComposer,
          $$MarketQuotesTableTableOrderingComposer,
          $$MarketQuotesTableTableAnnotationComposer,
          $$MarketQuotesTableTableCreateCompanionBuilder,
          $$MarketQuotesTableTableUpdateCompanionBuilder,
          (
            MarketQuotesTableData,
            BaseReferences<
              _$AppDatabase,
              $MarketQuotesTableTable,
              MarketQuotesTableData
            >,
          ),
          MarketQuotesTableData,
          PrefetchHooks Function()
        > {
  $$MarketQuotesTableTableTableManager(
    _$AppDatabase db,
    $MarketQuotesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MarketQuotesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MarketQuotesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MarketQuotesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> groupKind = const Value.absent(),
                Value<String> sourceName = const Value.absent(),
                Value<bool> isLive = const Value.absent(),
                Value<DateTime> fetchedAtUtc = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MarketQuotesTableCompanion(
                id: id,
                groupKind: groupKind,
                sourceName: sourceName,
                isLive: isLive,
                fetchedAtUtc: fetchedAtUtc,
                payloadJson: payloadJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String groupKind,
                required String sourceName,
                Value<bool> isLive = const Value.absent(),
                required DateTime fetchedAtUtc,
                required String payloadJson,
                Value<int> rowid = const Value.absent(),
              }) => MarketQuotesTableCompanion.insert(
                id: id,
                groupKind: groupKind,
                sourceName: sourceName,
                isLive: isLive,
                fetchedAtUtc: fetchedAtUtc,
                payloadJson: payloadJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MarketQuotesTableTable, MarketQuotesTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $MarketQuotesTableTable,
                    MarketQuotesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MarketQuotesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MarketQuotesTableTable,
      MarketQuotesTableData,
      $$MarketQuotesTableTableFilterComposer,
      $$MarketQuotesTableTableOrderingComposer,
      $$MarketQuotesTableTableAnnotationComposer,
      $$MarketQuotesTableTableCreateCompanionBuilder,
      $$MarketQuotesTableTableUpdateCompanionBuilder,
      (
        MarketQuotesTableData,
        BaseReferences<
          _$AppDatabase,
          $MarketQuotesTableTable,
          MarketQuotesTableData
        >,
      ),
      MarketQuotesTableData,
      PrefetchHooks Function()
    >;
typedef $$RainReportsTableTableCreateCompanionBuilder =
    RainReportsTableCompanion Function({
      required String clientUuid,
      required String accountId,
      required String locationId,
      required bool didRain,
      Value<double?> volumeMm,
      required DateTime measuredAtUtc,
      required DateTime createdAtUtc,
      Value<String> syncStatus,
      Value<String?> lastError,
      Value<int> rowid,
    });
typedef $$RainReportsTableTableUpdateCompanionBuilder =
    RainReportsTableCompanion Function({
      Value<String> clientUuid,
      Value<String> accountId,
      Value<String> locationId,
      Value<bool> didRain,
      Value<double?> volumeMm,
      Value<DateTime> measuredAtUtc,
      Value<DateTime> createdAtUtc,
      Value<String> syncStatus,
      Value<String?> lastError,
      Value<int> rowid,
    });

class $$RainReportsTableTableFilterComposer
    extends Composer<_$AppDatabase, $RainReportsTableTable> {
  $$RainReportsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locationId => $composableBuilder(
    column: $table.locationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get didRain => $composableBuilder(
    column: $table.didRain,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get volumeMm => $composableBuilder(
    column: $table.volumeMm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get measuredAtUtc => $composableBuilder(
    column: $table.measuredAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RainReportsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $RainReportsTableTable> {
  $$RainReportsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locationId => $composableBuilder(
    column: $table.locationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get didRain => $composableBuilder(
    column: $table.didRain,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get volumeMm => $composableBuilder(
    column: $table.volumeMm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get measuredAtUtc => $composableBuilder(
    column: $table.measuredAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RainReportsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $RainReportsTableTable> {
  $$RainReportsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get locationId => $composableBuilder(
    column: $table.locationId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get didRain =>
      $composableBuilder(column: $table.didRain, builder: (column) => column);

  GeneratedColumn<double> get volumeMm =>
      $composableBuilder(column: $table.volumeMm, builder: (column) => column);

  GeneratedColumn<DateTime> get measuredAtUtc => $composableBuilder(
    column: $table.measuredAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $$RainReportsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RainReportsTableTable,
          RainReportsTableData,
          $$RainReportsTableTableFilterComposer,
          $$RainReportsTableTableOrderingComposer,
          $$RainReportsTableTableAnnotationComposer,
          $$RainReportsTableTableCreateCompanionBuilder,
          $$RainReportsTableTableUpdateCompanionBuilder,
          (
            RainReportsTableData,
            BaseReferences<
              _$AppDatabase,
              $RainReportsTableTable,
              RainReportsTableData
            >,
          ),
          RainReportsTableData,
          PrefetchHooks Function()
        > {
  $$RainReportsTableTableTableManager(
    _$AppDatabase db,
    $RainReportsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RainReportsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RainReportsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RainReportsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> clientUuid = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> locationId = const Value.absent(),
                Value<bool> didRain = const Value.absent(),
                Value<double?> volumeMm = const Value.absent(),
                Value<DateTime> measuredAtUtc = const Value.absent(),
                Value<DateTime> createdAtUtc = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RainReportsTableCompanion(
                clientUuid: clientUuid,
                accountId: accountId,
                locationId: locationId,
                didRain: didRain,
                volumeMm: volumeMm,
                measuredAtUtc: measuredAtUtc,
                createdAtUtc: createdAtUtc,
                syncStatus: syncStatus,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clientUuid,
                required String accountId,
                required String locationId,
                required bool didRain,
                Value<double?> volumeMm = const Value.absent(),
                required DateTime measuredAtUtc,
                required DateTime createdAtUtc,
                Value<String> syncStatus = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RainReportsTableCompanion.insert(
                clientUuid: clientUuid,
                accountId: accountId,
                locationId: locationId,
                didRain: didRain,
                volumeMm: volumeMm,
                measuredAtUtc: measuredAtUtc,
                createdAtUtc: createdAtUtc,
                syncStatus: syncStatus,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RainReportsTableTable, RainReportsTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $RainReportsTableTable,
                    RainReportsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RainReportsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RainReportsTableTable,
      RainReportsTableData,
      $$RainReportsTableTableFilterComposer,
      $$RainReportsTableTableOrderingComposer,
      $$RainReportsTableTableAnnotationComposer,
      $$RainReportsTableTableCreateCompanionBuilder,
      $$RainReportsTableTableUpdateCompanionBuilder,
      (
        RainReportsTableData,
        BaseReferences<
          _$AppDatabase,
          $RainReportsTableTable,
          RainReportsTableData
        >,
      ),
      RainReportsTableData,
      PrefetchHooks Function()
    >;
typedef $$AlertActionsTableTableCreateCompanionBuilder =
    AlertActionsTableCompanion Function({
      required String accountId,
      required String alertId,
      Value<bool> isRead,
      Value<bool> isResolved,
      Value<bool> isDeleted,
      Value<DateTime?> deletedAtUtc,
      required DateTime updatedAtUtc,
      Value<String> syncStatus,
      Value<int> rowid,
    });
typedef $$AlertActionsTableTableUpdateCompanionBuilder =
    AlertActionsTableCompanion Function({
      Value<String> accountId,
      Value<String> alertId,
      Value<bool> isRead,
      Value<bool> isResolved,
      Value<bool> isDeleted,
      Value<DateTime?> deletedAtUtc,
      Value<DateTime> updatedAtUtc,
      Value<String> syncStatus,
      Value<int> rowid,
    });

class $$AlertActionsTableTableFilterComposer
    extends Composer<_$AppDatabase, $AlertActionsTableTable> {
  $$AlertActionsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get alertId => $composableBuilder(
    column: $table.alertId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isResolved => $composableBuilder(
    column: $table.isResolved,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAtUtc => $composableBuilder(
    column: $table.deletedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AlertActionsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $AlertActionsTableTable> {
  $$AlertActionsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get alertId => $composableBuilder(
    column: $table.alertId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isResolved => $composableBuilder(
    column: $table.isResolved,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAtUtc => $composableBuilder(
    column: $table.deletedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AlertActionsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $AlertActionsTableTable> {
  $$AlertActionsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get alertId =>
      $composableBuilder(column: $table.alertId, builder: (column) => column);

  GeneratedColumn<bool> get isRead =>
      $composableBuilder(column: $table.isRead, builder: (column) => column);

  GeneratedColumn<bool> get isResolved => $composableBuilder(
    column: $table.isResolved,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAtUtc => $composableBuilder(
    column: $table.deletedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );
}

class $$AlertActionsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AlertActionsTableTable,
          AlertActionsTableData,
          $$AlertActionsTableTableFilterComposer,
          $$AlertActionsTableTableOrderingComposer,
          $$AlertActionsTableTableAnnotationComposer,
          $$AlertActionsTableTableCreateCompanionBuilder,
          $$AlertActionsTableTableUpdateCompanionBuilder,
          (
            AlertActionsTableData,
            BaseReferences<
              _$AppDatabase,
              $AlertActionsTableTable,
              AlertActionsTableData
            >,
          ),
          AlertActionsTableData,
          PrefetchHooks Function()
        > {
  $$AlertActionsTableTableTableManager(
    _$AppDatabase db,
    $AlertActionsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AlertActionsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AlertActionsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AlertActionsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> alertId = const Value.absent(),
                Value<bool> isRead = const Value.absent(),
                Value<bool> isResolved = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<DateTime?> deletedAtUtc = const Value.absent(),
                Value<DateTime> updatedAtUtc = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AlertActionsTableCompanion(
                accountId: accountId,
                alertId: alertId,
                isRead: isRead,
                isResolved: isResolved,
                isDeleted: isDeleted,
                deletedAtUtc: deletedAtUtc,
                updatedAtUtc: updatedAtUtc,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String alertId,
                Value<bool> isRead = const Value.absent(),
                Value<bool> isResolved = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<DateTime?> deletedAtUtc = const Value.absent(),
                required DateTime updatedAtUtc,
                Value<String> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AlertActionsTableCompanion.insert(
                accountId: accountId,
                alertId: alertId,
                isRead: isRead,
                isResolved: isResolved,
                isDeleted: isDeleted,
                deletedAtUtc: deletedAtUtc,
                updatedAtUtc: updatedAtUtc,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AlertActionsTableTable, AlertActionsTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $AlertActionsTableTable,
                    AlertActionsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AlertActionsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AlertActionsTableTable,
      AlertActionsTableData,
      $$AlertActionsTableTableFilterComposer,
      $$AlertActionsTableTableOrderingComposer,
      $$AlertActionsTableTableAnnotationComposer,
      $$AlertActionsTableTableCreateCompanionBuilder,
      $$AlertActionsTableTableUpdateCompanionBuilder,
      (
        AlertActionsTableData,
        BaseReferences<
          _$AppDatabase,
          $AlertActionsTableTable,
          AlertActionsTableData
        >,
      ),
      AlertActionsTableData,
      PrefetchHooks Function()
    >;
typedef $$PreferencesTableTableCreateCompanionBuilder =
    PreferencesTableCompanion Function({
      required String scope,
      required String key,
      required String valueJson,
      required DateTime updatedAtUtc,
      Value<int> revision,
      Value<int> rowid,
    });
typedef $$PreferencesTableTableUpdateCompanionBuilder =
    PreferencesTableCompanion Function({
      Value<String> scope,
      Value<String> key,
      Value<String> valueJson,
      Value<DateTime> updatedAtUtc,
      Value<int> revision,
      Value<int> rowid,
    });

class $$PreferencesTableTableFilterComposer
    extends Composer<_$AppDatabase, $PreferencesTableTable> {
  $$PreferencesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PreferencesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $PreferencesTableTable> {
  $$PreferencesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PreferencesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $PreferencesTableTable> {
  $$PreferencesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get valueJson =>
      $composableBuilder(column: $table.valueJson, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);
}

class $$PreferencesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PreferencesTableTable,
          PreferencesTableData,
          $$PreferencesTableTableFilterComposer,
          $$PreferencesTableTableOrderingComposer,
          $$PreferencesTableTableAnnotationComposer,
          $$PreferencesTableTableCreateCompanionBuilder,
          $$PreferencesTableTableUpdateCompanionBuilder,
          (
            PreferencesTableData,
            BaseReferences<
              _$AppDatabase,
              $PreferencesTableTable,
              PreferencesTableData
            >,
          ),
          PreferencesTableData,
          PrefetchHooks Function()
        > {
  $$PreferencesTableTableTableManager(
    _$AppDatabase db,
    $PreferencesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PreferencesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PreferencesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PreferencesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scope = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<String> valueJson = const Value.absent(),
                Value<DateTime> updatedAtUtc = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PreferencesTableCompanion(
                scope: scope,
                key: key,
                valueJson: valueJson,
                updatedAtUtc: updatedAtUtc,
                revision: revision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scope,
                required String key,
                required String valueJson,
                required DateTime updatedAtUtc,
                Value<int> revision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PreferencesTableCompanion.insert(
                scope: scope,
                key: key,
                valueJson: valueJson,
                updatedAtUtc: updatedAtUtc,
                revision: revision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PreferencesTableTable, PreferencesTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $PreferencesTableTable,
                    PreferencesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PreferencesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PreferencesTableTable,
      PreferencesTableData,
      $$PreferencesTableTableFilterComposer,
      $$PreferencesTableTableOrderingComposer,
      $$PreferencesTableTableAnnotationComposer,
      $$PreferencesTableTableCreateCompanionBuilder,
      $$PreferencesTableTableUpdateCompanionBuilder,
      (
        PreferencesTableData,
        BaseReferences<
          _$AppDatabase,
          $PreferencesTableTable,
          PreferencesTableData
        >,
      ),
      PreferencesTableData,
      PrefetchHooks Function()
    >;
typedef $$OutboxOperationsTableTableCreateCompanionBuilder =
    OutboxOperationsTableCompanion Function({
      required String id,
      required String accountId,
      required String aggregateType,
      required String aggregateId,
      required String operationType,
      required String payloadJson,
      Value<int> payloadVersion,
      Value<int> baseRevision,
      Value<int> attemptCount,
      required DateTime nextRetryAtUtc,
      Value<String> status,
      Value<String?> lastError,
      required DateTime createdAtUtc,
      Value<int> rowid,
    });
typedef $$OutboxOperationsTableTableUpdateCompanionBuilder =
    OutboxOperationsTableCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<String> aggregateType,
      Value<String> aggregateId,
      Value<String> operationType,
      Value<String> payloadJson,
      Value<int> payloadVersion,
      Value<int> baseRevision,
      Value<int> attemptCount,
      Value<DateTime> nextRetryAtUtc,
      Value<String> status,
      Value<String?> lastError,
      Value<DateTime> createdAtUtc,
      Value<int> rowid,
    });

class $$OutboxOperationsTableTableFilterComposer
    extends Composer<_$AppDatabase, $OutboxOperationsTableTable> {
  $$OutboxOperationsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aggregateType => $composableBuilder(
    column: $table.aggregateType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aggregateId => $composableBuilder(
    column: $table.aggregateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get payloadVersion => $composableBuilder(
    column: $table.payloadVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseRevision => $composableBuilder(
    column: $table.baseRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextRetryAtUtc => $composableBuilder(
    column: $table.nextRetryAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxOperationsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $OutboxOperationsTableTable> {
  $$OutboxOperationsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aggregateType => $composableBuilder(
    column: $table.aggregateType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aggregateId => $composableBuilder(
    column: $table.aggregateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get payloadVersion => $composableBuilder(
    column: $table.payloadVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseRevision => $composableBuilder(
    column: $table.baseRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextRetryAtUtc => $composableBuilder(
    column: $table.nextRetryAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxOperationsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutboxOperationsTableTable> {
  $$OutboxOperationsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get aggregateType => $composableBuilder(
    column: $table.aggregateType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get aggregateId => $composableBuilder(
    column: $table.aggregateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get payloadVersion => $composableBuilder(
    column: $table.payloadVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get baseRevision => $composableBuilder(
    column: $table.baseRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextRetryAtUtc => $composableBuilder(
    column: $table.nextRetryAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => column,
  );
}

class $$OutboxOperationsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxOperationsTableTable,
          OutboxOperationsTableData,
          $$OutboxOperationsTableTableFilterComposer,
          $$OutboxOperationsTableTableOrderingComposer,
          $$OutboxOperationsTableTableAnnotationComposer,
          $$OutboxOperationsTableTableCreateCompanionBuilder,
          $$OutboxOperationsTableTableUpdateCompanionBuilder,
          (
            OutboxOperationsTableData,
            BaseReferences<
              _$AppDatabase,
              $OutboxOperationsTableTable,
              OutboxOperationsTableData
            >,
          ),
          OutboxOperationsTableData,
          PrefetchHooks Function()
        > {
  $$OutboxOperationsTableTableTableManager(
    _$AppDatabase db,
    $OutboxOperationsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxOperationsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$OutboxOperationsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$OutboxOperationsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> aggregateType = const Value.absent(),
                Value<String> aggregateId = const Value.absent(),
                Value<String> operationType = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> payloadVersion = const Value.absent(),
                Value<int> baseRevision = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                Value<DateTime> nextRetryAtUtc = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<DateTime> createdAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxOperationsTableCompanion(
                id: id,
                accountId: accountId,
                aggregateType: aggregateType,
                aggregateId: aggregateId,
                operationType: operationType,
                payloadJson: payloadJson,
                payloadVersion: payloadVersion,
                baseRevision: baseRevision,
                attemptCount: attemptCount,
                nextRetryAtUtc: nextRetryAtUtc,
                status: status,
                lastError: lastError,
                createdAtUtc: createdAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required String aggregateType,
                required String aggregateId,
                required String operationType,
                required String payloadJson,
                Value<int> payloadVersion = const Value.absent(),
                Value<int> baseRevision = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                required DateTime nextRetryAtUtc,
                Value<String> status = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                required DateTime createdAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => OutboxOperationsTableCompanion.insert(
                id: id,
                accountId: accountId,
                aggregateType: aggregateType,
                aggregateId: aggregateId,
                operationType: operationType,
                payloadJson: payloadJson,
                payloadVersion: payloadVersion,
                baseRevision: baseRevision,
                attemptCount: attemptCount,
                nextRetryAtUtc: nextRetryAtUtc,
                status: status,
                lastError: lastError,
                createdAtUtc: createdAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $OutboxOperationsTableTable,
                    OutboxOperationsTableData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $OutboxOperationsTableTable,
                    OutboxOperationsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxOperationsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxOperationsTableTable,
      OutboxOperationsTableData,
      $$OutboxOperationsTableTableFilterComposer,
      $$OutboxOperationsTableTableOrderingComposer,
      $$OutboxOperationsTableTableAnnotationComposer,
      $$OutboxOperationsTableTableCreateCompanionBuilder,
      $$OutboxOperationsTableTableUpdateCompanionBuilder,
      (
        OutboxOperationsTableData,
        BaseReferences<
          _$AppDatabase,
          $OutboxOperationsTableTable,
          OutboxOperationsTableData
        >,
      ),
      OutboxOperationsTableData,
      PrefetchHooks Function()
    >;
typedef $$SyncStateTableTableCreateCompanionBuilder =
    SyncStateTableCompanion Function({
      required String accountId,
      required String aggregateKey,
      Value<DateTime?> lastSuccessAtUtc,
      Value<DateTime?> lastAttemptAtUtc,
      Value<String?> cursorToken,
      Value<String?> lastError,
      Value<int> rowid,
    });
typedef $$SyncStateTableTableUpdateCompanionBuilder =
    SyncStateTableCompanion Function({
      Value<String> accountId,
      Value<String> aggregateKey,
      Value<DateTime?> lastSuccessAtUtc,
      Value<DateTime?> lastAttemptAtUtc,
      Value<String?> cursorToken,
      Value<String?> lastError,
      Value<int> rowid,
    });

class $$SyncStateTableTableFilterComposer
    extends Composer<_$AppDatabase, $SyncStateTableTable> {
  $$SyncStateTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aggregateKey => $composableBuilder(
    column: $table.aggregateKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSuccessAtUtc => $composableBuilder(
    column: $table.lastSuccessAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastAttemptAtUtc => $composableBuilder(
    column: $table.lastAttemptAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cursorToken => $composableBuilder(
    column: $table.cursorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncStateTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncStateTableTable> {
  $$SyncStateTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aggregateKey => $composableBuilder(
    column: $table.aggregateKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSuccessAtUtc => $composableBuilder(
    column: $table.lastSuccessAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastAttemptAtUtc => $composableBuilder(
    column: $table.lastAttemptAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cursorToken => $composableBuilder(
    column: $table.cursorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncStateTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncStateTableTable> {
  $$SyncStateTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get aggregateKey => $composableBuilder(
    column: $table.aggregateKey,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastSuccessAtUtc => $composableBuilder(
    column: $table.lastSuccessAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastAttemptAtUtc => $composableBuilder(
    column: $table.lastAttemptAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cursorToken => $composableBuilder(
    column: $table.cursorToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $$SyncStateTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncStateTableTable,
          SyncStateTableData,
          $$SyncStateTableTableFilterComposer,
          $$SyncStateTableTableOrderingComposer,
          $$SyncStateTableTableAnnotationComposer,
          $$SyncStateTableTableCreateCompanionBuilder,
          $$SyncStateTableTableUpdateCompanionBuilder,
          (
            SyncStateTableData,
            BaseReferences<
              _$AppDatabase,
              $SyncStateTableTable,
              SyncStateTableData
            >,
          ),
          SyncStateTableData,
          PrefetchHooks Function()
        > {
  $$SyncStateTableTableTableManager(
    _$AppDatabase db,
    $SyncStateTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStateTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStateTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStateTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> aggregateKey = const Value.absent(),
                Value<DateTime?> lastSuccessAtUtc = const Value.absent(),
                Value<DateTime?> lastAttemptAtUtc = const Value.absent(),
                Value<String?> cursorToken = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncStateTableCompanion(
                accountId: accountId,
                aggregateKey: aggregateKey,
                lastSuccessAtUtc: lastSuccessAtUtc,
                lastAttemptAtUtc: lastAttemptAtUtc,
                cursorToken: cursorToken,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String aggregateKey,
                Value<DateTime?> lastSuccessAtUtc = const Value.absent(),
                Value<DateTime?> lastAttemptAtUtc = const Value.absent(),
                Value<String?> cursorToken = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncStateTableCompanion.insert(
                accountId: accountId,
                aggregateKey: aggregateKey,
                lastSuccessAtUtc: lastSuccessAtUtc,
                lastAttemptAtUtc: lastAttemptAtUtc,
                cursorToken: cursorToken,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncStateTableTable, SyncStateTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncStateTableTable,
                    SyncStateTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncStateTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncStateTableTable,
      SyncStateTableData,
      $$SyncStateTableTableFilterComposer,
      $$SyncStateTableTableOrderingComposer,
      $$SyncStateTableTableAnnotationComposer,
      $$SyncStateTableTableCreateCompanionBuilder,
      $$SyncStateTableTableUpdateCompanionBuilder,
      (
        SyncStateTableData,
        BaseReferences<_$AppDatabase, $SyncStateTableTable, SyncStateTableData>,
      ),
      SyncStateTableData,
      PrefetchHooks Function()
    >;
typedef $$CachedPostalEntriesTableTableCreateCompanionBuilder =
    CachedPostalEntriesTableCompanion Function({
      required String cacheKey,
      required String payloadJson,
      required DateTime cachedAtUtc,
      Value<int> rowid,
    });
typedef $$CachedPostalEntriesTableTableUpdateCompanionBuilder =
    CachedPostalEntriesTableCompanion Function({
      Value<String> cacheKey,
      Value<String> payloadJson,
      Value<DateTime> cachedAtUtc,
      Value<int> rowid,
    });

class $$CachedPostalEntriesTableTableFilterComposer
    extends Composer<_$AppDatabase, $CachedPostalEntriesTableTable> {
  $$CachedPostalEntriesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAtUtc => $composableBuilder(
    column: $table.cachedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedPostalEntriesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedPostalEntriesTableTable> {
  $$CachedPostalEntriesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAtUtc => $composableBuilder(
    column: $table.cachedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedPostalEntriesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedPostalEntriesTableTable> {
  $$CachedPostalEntriesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cacheKey =>
      $composableBuilder(column: $table.cacheKey, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAtUtc => $composableBuilder(
    column: $table.cachedAtUtc,
    builder: (column) => column,
  );
}

class $$CachedPostalEntriesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedPostalEntriesTableTable,
          CachedPostalEntriesTableData,
          $$CachedPostalEntriesTableTableFilterComposer,
          $$CachedPostalEntriesTableTableOrderingComposer,
          $$CachedPostalEntriesTableTableAnnotationComposer,
          $$CachedPostalEntriesTableTableCreateCompanionBuilder,
          $$CachedPostalEntriesTableTableUpdateCompanionBuilder,
          (
            CachedPostalEntriesTableData,
            BaseReferences<
              _$AppDatabase,
              $CachedPostalEntriesTableTable,
              CachedPostalEntriesTableData
            >,
          ),
          CachedPostalEntriesTableData,
          PrefetchHooks Function()
        > {
  $$CachedPostalEntriesTableTableTableManager(
    _$AppDatabase db,
    $CachedPostalEntriesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedPostalEntriesTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedPostalEntriesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedPostalEntriesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> cacheKey = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> cachedAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedPostalEntriesTableCompanion(
                cacheKey: cacheKey,
                payloadJson: payloadJson,
                cachedAtUtc: cachedAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cacheKey,
                required String payloadJson,
                required DateTime cachedAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => CachedPostalEntriesTableCompanion.insert(
                cacheKey: cacheKey,
                payloadJson: payloadJson,
                cachedAtUtc: cachedAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedPostalEntriesTableTable,
                    CachedPostalEntriesTableData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedPostalEntriesTableTable,
                    CachedPostalEntriesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedPostalEntriesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedPostalEntriesTableTable,
      CachedPostalEntriesTableData,
      $$CachedPostalEntriesTableTableFilterComposer,
      $$CachedPostalEntriesTableTableOrderingComposer,
      $$CachedPostalEntriesTableTableAnnotationComposer,
      $$CachedPostalEntriesTableTableCreateCompanionBuilder,
      $$CachedPostalEntriesTableTableUpdateCompanionBuilder,
      (
        CachedPostalEntriesTableData,
        BaseReferences<
          _$AppDatabase,
          $CachedPostalEntriesTableTable,
          CachedPostalEntriesTableData
        >,
      ),
      CachedPostalEntriesTableData,
      PrefetchHooks Function()
    >;
typedef $$IbgeTerritoriesTableTableCreateCompanionBuilder =
    IbgeTerritoriesTableCompanion Function({
      required String stateUf,
      required String payloadJson,
      required DateTime cachedAtUtc,
      Value<int> rowid,
    });
typedef $$IbgeTerritoriesTableTableUpdateCompanionBuilder =
    IbgeTerritoriesTableCompanion Function({
      Value<String> stateUf,
      Value<String> payloadJson,
      Value<DateTime> cachedAtUtc,
      Value<int> rowid,
    });

class $$IbgeTerritoriesTableTableFilterComposer
    extends Composer<_$AppDatabase, $IbgeTerritoriesTableTable> {
  $$IbgeTerritoriesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stateUf => $composableBuilder(
    column: $table.stateUf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAtUtc => $composableBuilder(
    column: $table.cachedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IbgeTerritoriesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $IbgeTerritoriesTableTable> {
  $$IbgeTerritoriesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stateUf => $composableBuilder(
    column: $table.stateUf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAtUtc => $composableBuilder(
    column: $table.cachedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IbgeTerritoriesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $IbgeTerritoriesTableTable> {
  $$IbgeTerritoriesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stateUf =>
      $composableBuilder(column: $table.stateUf, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAtUtc => $composableBuilder(
    column: $table.cachedAtUtc,
    builder: (column) => column,
  );
}

class $$IbgeTerritoriesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $IbgeTerritoriesTableTable,
          IbgeTerritoriesTableData,
          $$IbgeTerritoriesTableTableFilterComposer,
          $$IbgeTerritoriesTableTableOrderingComposer,
          $$IbgeTerritoriesTableTableAnnotationComposer,
          $$IbgeTerritoriesTableTableCreateCompanionBuilder,
          $$IbgeTerritoriesTableTableUpdateCompanionBuilder,
          (
            IbgeTerritoriesTableData,
            BaseReferences<
              _$AppDatabase,
              $IbgeTerritoriesTableTable,
              IbgeTerritoriesTableData
            >,
          ),
          IbgeTerritoriesTableData,
          PrefetchHooks Function()
        > {
  $$IbgeTerritoriesTableTableTableManager(
    _$AppDatabase db,
    $IbgeTerritoriesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IbgeTerritoriesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IbgeTerritoriesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$IbgeTerritoriesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> stateUf = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> cachedAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IbgeTerritoriesTableCompanion(
                stateUf: stateUf,
                payloadJson: payloadJson,
                cachedAtUtc: cachedAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String stateUf,
                required String payloadJson,
                required DateTime cachedAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => IbgeTerritoriesTableCompanion.insert(
                stateUf: stateUf,
                payloadJson: payloadJson,
                cachedAtUtc: cachedAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $IbgeTerritoriesTableTable,
                    IbgeTerritoriesTableData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $IbgeTerritoriesTableTable,
                    IbgeTerritoriesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IbgeTerritoriesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $IbgeTerritoriesTableTable,
      IbgeTerritoriesTableData,
      $$IbgeTerritoriesTableTableFilterComposer,
      $$IbgeTerritoriesTableTableOrderingComposer,
      $$IbgeTerritoriesTableTableAnnotationComposer,
      $$IbgeTerritoriesTableTableCreateCompanionBuilder,
      $$IbgeTerritoriesTableTableUpdateCompanionBuilder,
      (
        IbgeTerritoriesTableData,
        BaseReferences<
          _$AppDatabase,
          $IbgeTerritoriesTableTable,
          IbgeTerritoriesTableData
        >,
      ),
      IbgeTerritoriesTableData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LocationsTableTableTableManager get locationsTable =>
      $$LocationsTableTableTableManager(_db, _db.locationsTable);
  $$WeatherSnapshotsTableTableTableManager get weatherSnapshotsTable =>
      $$WeatherSnapshotsTableTableTableManager(_db, _db.weatherSnapshotsTable);
  $$OfficialAlertsTableTableTableManager get officialAlertsTable =>
      $$OfficialAlertsTableTableTableManager(_db, _db.officialAlertsTable);
  $$MarketQuotesTableTableTableManager get marketQuotesTable =>
      $$MarketQuotesTableTableTableManager(_db, _db.marketQuotesTable);
  $$RainReportsTableTableTableManager get rainReportsTable =>
      $$RainReportsTableTableTableManager(_db, _db.rainReportsTable);
  $$AlertActionsTableTableTableManager get alertActionsTable =>
      $$AlertActionsTableTableTableManager(_db, _db.alertActionsTable);
  $$PreferencesTableTableTableManager get preferencesTable =>
      $$PreferencesTableTableTableManager(_db, _db.preferencesTable);
  $$OutboxOperationsTableTableTableManager get outboxOperationsTable =>
      $$OutboxOperationsTableTableTableManager(_db, _db.outboxOperationsTable);
  $$SyncStateTableTableTableManager get syncStateTable =>
      $$SyncStateTableTableTableManager(_db, _db.syncStateTable);
  $$CachedPostalEntriesTableTableTableManager get cachedPostalEntriesTable =>
      $$CachedPostalEntriesTableTableTableManager(
        _db,
        _db.cachedPostalEntriesTable,
      );
  $$IbgeTerritoriesTableTableTableManager get ibgeTerritoriesTable =>
      $$IbgeTerritoriesTableTableTableManager(_db, _db.ibgeTerritoriesTable);
}
