// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $DeviceProvisioningTableTable extends DeviceProvisioningTable
    with TableInfo<$DeviceProvisioningTableTable, ProvisioningRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeviceProvisioningTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    check: () => id.equals(1),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tenantIdMeta = const VerificationMeta(
    'tenantId',
  );
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
    'tenant_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _establishmentIdMeta = const VerificationMeta(
    'establishmentId',
  );
  @override
  late final GeneratedColumn<String> establishmentId = GeneratedColumn<String>(
    'establishment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _companyIdsJsonMeta = const VerificationMeta(
    'companyIdsJson',
  );
  @override
  late final GeneratedColumn<String> companyIdsJson = GeneratedColumn<String>(
    'company_ids_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeRevisionMeta = const VerificationMeta(
    'scopeRevision',
  );
  @override
  late final GeneratedColumn<int> scopeRevision = GeneratedColumn<int>(
    'scope_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contractVersionMeta = const VerificationMeta(
    'contractVersion',
  );
  @override
  late final GeneratedColumn<int> contractVersion = GeneratedColumn<int>(
    'contract_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    tenantId,
    deviceId,
    establishmentId,
    companyIdsJson,
    scopeRevision,
    status,
    contractVersion,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'device_provisioning';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProvisioningRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('tenant_id')) {
      context.handle(
        _tenantIdMeta,
        tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tenantIdMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('establishment_id')) {
      context.handle(
        _establishmentIdMeta,
        establishmentId.isAcceptableOrUnknown(
          data['establishment_id']!,
          _establishmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_establishmentIdMeta);
    }
    if (data.containsKey('company_ids_json')) {
      context.handle(
        _companyIdsJsonMeta,
        companyIdsJson.isAcceptableOrUnknown(
          data['company_ids_json']!,
          _companyIdsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_companyIdsJsonMeta);
    }
    if (data.containsKey('scope_revision')) {
      context.handle(
        _scopeRevisionMeta,
        scopeRevision.isAcceptableOrUnknown(
          data['scope_revision']!,
          _scopeRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scopeRevisionMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('contract_version')) {
      context.handle(
        _contractVersionMeta,
        contractVersion.isAcceptableOrUnknown(
          data['contract_version']!,
          _contractVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contractVersionMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProvisioningRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProvisioningRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      tenantId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tenant_id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      establishmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}establishment_id'],
      )!,
      companyIdsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}company_ids_json'],
      )!,
      scopeRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scope_revision'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      contractVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}contract_version'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $DeviceProvisioningTableTable createAlias(String alias) {
    return $DeviceProvisioningTableTable(attachedDatabase, alias);
  }
}

class ProvisioningRow extends DataClass implements Insertable<ProvisioningRow> {
  final int id;
  final String tenantId;
  final String deviceId;
  final String establishmentId;

  /// JSON array ordenado de companyIds autorizados.
  final String companyIdsJson;
  final int scopeRevision;
  final String status;
  final int contractVersion;
  final int updatedAtMs;
  const ProvisioningRow({
    required this.id,
    required this.tenantId,
    required this.deviceId,
    required this.establishmentId,
    required this.companyIdsJson,
    required this.scopeRevision,
    required this.status,
    required this.contractVersion,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['tenant_id'] = Variable<String>(tenantId);
    map['device_id'] = Variable<String>(deviceId);
    map['establishment_id'] = Variable<String>(establishmentId);
    map['company_ids_json'] = Variable<String>(companyIdsJson);
    map['scope_revision'] = Variable<int>(scopeRevision);
    map['status'] = Variable<String>(status);
    map['contract_version'] = Variable<int>(contractVersion);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  DeviceProvisioningTableCompanion toCompanion(bool nullToAbsent) {
    return DeviceProvisioningTableCompanion(
      id: Value(id),
      tenantId: Value(tenantId),
      deviceId: Value(deviceId),
      establishmentId: Value(establishmentId),
      companyIdsJson: Value(companyIdsJson),
      scopeRevision: Value(scopeRevision),
      status: Value(status),
      contractVersion: Value(contractVersion),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory ProvisioningRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProvisioningRow(
      id: serializer.fromJson<int>(json['id']),
      tenantId: serializer.fromJson<String>(json['tenantId']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      establishmentId: serializer.fromJson<String>(json['establishmentId']),
      companyIdsJson: serializer.fromJson<String>(json['companyIdsJson']),
      scopeRevision: serializer.fromJson<int>(json['scopeRevision']),
      status: serializer.fromJson<String>(json['status']),
      contractVersion: serializer.fromJson<int>(json['contractVersion']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'tenantId': serializer.toJson<String>(tenantId),
      'deviceId': serializer.toJson<String>(deviceId),
      'establishmentId': serializer.toJson<String>(establishmentId),
      'companyIdsJson': serializer.toJson<String>(companyIdsJson),
      'scopeRevision': serializer.toJson<int>(scopeRevision),
      'status': serializer.toJson<String>(status),
      'contractVersion': serializer.toJson<int>(contractVersion),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  ProvisioningRow copyWith({
    int? id,
    String? tenantId,
    String? deviceId,
    String? establishmentId,
    String? companyIdsJson,
    int? scopeRevision,
    String? status,
    int? contractVersion,
    int? updatedAtMs,
  }) => ProvisioningRow(
    id: id ?? this.id,
    tenantId: tenantId ?? this.tenantId,
    deviceId: deviceId ?? this.deviceId,
    establishmentId: establishmentId ?? this.establishmentId,
    companyIdsJson: companyIdsJson ?? this.companyIdsJson,
    scopeRevision: scopeRevision ?? this.scopeRevision,
    status: status ?? this.status,
    contractVersion: contractVersion ?? this.contractVersion,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  ProvisioningRow copyWithCompanion(DeviceProvisioningTableCompanion data) {
    return ProvisioningRow(
      id: data.id.present ? data.id.value : this.id,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      establishmentId: data.establishmentId.present
          ? data.establishmentId.value
          : this.establishmentId,
      companyIdsJson: data.companyIdsJson.present
          ? data.companyIdsJson.value
          : this.companyIdsJson,
      scopeRevision: data.scopeRevision.present
          ? data.scopeRevision.value
          : this.scopeRevision,
      status: data.status.present ? data.status.value : this.status,
      contractVersion: data.contractVersion.present
          ? data.contractVersion.value
          : this.contractVersion,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProvisioningRow(')
          ..write('id: $id, ')
          ..write('tenantId: $tenantId, ')
          ..write('deviceId: $deviceId, ')
          ..write('establishmentId: $establishmentId, ')
          ..write('companyIdsJson: $companyIdsJson, ')
          ..write('scopeRevision: $scopeRevision, ')
          ..write('status: $status, ')
          ..write('contractVersion: $contractVersion, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    tenantId,
    deviceId,
    establishmentId,
    companyIdsJson,
    scopeRevision,
    status,
    contractVersion,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProvisioningRow &&
          other.id == this.id &&
          other.tenantId == this.tenantId &&
          other.deviceId == this.deviceId &&
          other.establishmentId == this.establishmentId &&
          other.companyIdsJson == this.companyIdsJson &&
          other.scopeRevision == this.scopeRevision &&
          other.status == this.status &&
          other.contractVersion == this.contractVersion &&
          other.updatedAtMs == this.updatedAtMs);
}

class DeviceProvisioningTableCompanion
    extends UpdateCompanion<ProvisioningRow> {
  final Value<int> id;
  final Value<String> tenantId;
  final Value<String> deviceId;
  final Value<String> establishmentId;
  final Value<String> companyIdsJson;
  final Value<int> scopeRevision;
  final Value<String> status;
  final Value<int> contractVersion;
  final Value<int> updatedAtMs;
  const DeviceProvisioningTableCompanion({
    this.id = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.establishmentId = const Value.absent(),
    this.companyIdsJson = const Value.absent(),
    this.scopeRevision = const Value.absent(),
    this.status = const Value.absent(),
    this.contractVersion = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
  });
  DeviceProvisioningTableCompanion.insert({
    this.id = const Value.absent(),
    required String tenantId,
    required String deviceId,
    required String establishmentId,
    required String companyIdsJson,
    required int scopeRevision,
    required String status,
    required int contractVersion,
    required int updatedAtMs,
  }) : tenantId = Value(tenantId),
       deviceId = Value(deviceId),
       establishmentId = Value(establishmentId),
       companyIdsJson = Value(companyIdsJson),
       scopeRevision = Value(scopeRevision),
       status = Value(status),
       contractVersion = Value(contractVersion),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<ProvisioningRow> custom({
    Expression<int>? id,
    Expression<String>? tenantId,
    Expression<String>? deviceId,
    Expression<String>? establishmentId,
    Expression<String>? companyIdsJson,
    Expression<int>? scopeRevision,
    Expression<String>? status,
    Expression<int>? contractVersion,
    Expression<int>? updatedAtMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tenantId != null) 'tenant_id': tenantId,
      if (deviceId != null) 'device_id': deviceId,
      if (establishmentId != null) 'establishment_id': establishmentId,
      if (companyIdsJson != null) 'company_ids_json': companyIdsJson,
      if (scopeRevision != null) 'scope_revision': scopeRevision,
      if (status != null) 'status': status,
      if (contractVersion != null) 'contract_version': contractVersion,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
    });
  }

  DeviceProvisioningTableCompanion copyWith({
    Value<int>? id,
    Value<String>? tenantId,
    Value<String>? deviceId,
    Value<String>? establishmentId,
    Value<String>? companyIdsJson,
    Value<int>? scopeRevision,
    Value<String>? status,
    Value<int>? contractVersion,
    Value<int>? updatedAtMs,
  }) {
    return DeviceProvisioningTableCompanion(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      deviceId: deviceId ?? this.deviceId,
      establishmentId: establishmentId ?? this.establishmentId,
      companyIdsJson: companyIdsJson ?? this.companyIdsJson,
      scopeRevision: scopeRevision ?? this.scopeRevision,
      status: status ?? this.status,
      contractVersion: contractVersion ?? this.contractVersion,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (establishmentId.present) {
      map['establishment_id'] = Variable<String>(establishmentId.value);
    }
    if (companyIdsJson.present) {
      map['company_ids_json'] = Variable<String>(companyIdsJson.value);
    }
    if (scopeRevision.present) {
      map['scope_revision'] = Variable<int>(scopeRevision.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (contractVersion.present) {
      map['contract_version'] = Variable<int>(contractVersion.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeviceProvisioningTableCompanion(')
          ..write('id: $id, ')
          ..write('tenantId: $tenantId, ')
          ..write('deviceId: $deviceId, ')
          ..write('establishmentId: $establishmentId, ')
          ..write('companyIdsJson: $companyIdsJson, ')
          ..write('scopeRevision: $scopeRevision, ')
          ..write('status: $status, ')
          ..write('contractVersion: $contractVersion, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }
}

class $DeviceSequenceTableTable extends DeviceSequenceTable
    with TableInfo<$DeviceSequenceTableTable, SequenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeviceSequenceTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    check: () => id.equals(1),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextValueMeta = const VerificationMeta(
    'nextValue',
  );
  @override
  late final GeneratedColumn<int> nextValue = GeneratedColumn<int>(
    'next_value',
    aliasedName,
    false,
    check: () => ComparableExpr(nextValue).isBiggerOrEqualValue(1),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, nextValue];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'device_sequence';
  @override
  VerificationContext validateIntegrity(
    Insertable<SequenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('next_value')) {
      context.handle(
        _nextValueMeta,
        nextValue.isAcceptableOrUnknown(data['next_value']!, _nextValueMeta),
      );
    } else if (isInserting) {
      context.missing(_nextValueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SequenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SequenceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      nextValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_value'],
      )!,
    );
  }

  @override
  $DeviceSequenceTableTable createAlias(String alias) {
    return $DeviceSequenceTableTable(attachedDatabase, alias);
  }
}

class SequenceRow extends DataClass implements Insertable<SequenceRow> {
  final int id;
  final int nextValue;
  const SequenceRow({required this.id, required this.nextValue});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['next_value'] = Variable<int>(nextValue);
    return map;
  }

  DeviceSequenceTableCompanion toCompanion(bool nullToAbsent) {
    return DeviceSequenceTableCompanion(
      id: Value(id),
      nextValue: Value(nextValue),
    );
  }

  factory SequenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SequenceRow(
      id: serializer.fromJson<int>(json['id']),
      nextValue: serializer.fromJson<int>(json['nextValue']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'nextValue': serializer.toJson<int>(nextValue),
    };
  }

  SequenceRow copyWith({int? id, int? nextValue}) =>
      SequenceRow(id: id ?? this.id, nextValue: nextValue ?? this.nextValue);
  SequenceRow copyWithCompanion(DeviceSequenceTableCompanion data) {
    return SequenceRow(
      id: data.id.present ? data.id.value : this.id,
      nextValue: data.nextValue.present ? data.nextValue.value : this.nextValue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SequenceRow(')
          ..write('id: $id, ')
          ..write('nextValue: $nextValue')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, nextValue);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SequenceRow &&
          other.id == this.id &&
          other.nextValue == this.nextValue);
}

class DeviceSequenceTableCompanion extends UpdateCompanion<SequenceRow> {
  final Value<int> id;
  final Value<int> nextValue;
  const DeviceSequenceTableCompanion({
    this.id = const Value.absent(),
    this.nextValue = const Value.absent(),
  });
  DeviceSequenceTableCompanion.insert({
    this.id = const Value.absent(),
    required int nextValue,
  }) : nextValue = Value(nextValue);
  static Insertable<SequenceRow> custom({
    Expression<int>? id,
    Expression<int>? nextValue,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nextValue != null) 'next_value': nextValue,
    });
  }

  DeviceSequenceTableCompanion copyWith({
    Value<int>? id,
    Value<int>? nextValue,
  }) {
    return DeviceSequenceTableCompanion(
      id: id ?? this.id,
      nextValue: nextValue ?? this.nextValue,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (nextValue.present) {
      map['next_value'] = Variable<int>(nextValue.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeviceSequenceTableCompanion(')
          ..write('id: $id, ')
          ..write('nextValue: $nextValue')
          ..write(')'))
        .toString();
  }
}

class $PunchEventsTableTable extends PunchEventsTable
    with TableInfo<$PunchEventsTableTable, PunchEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PunchEventsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<String> eventId = GeneratedColumn<String>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceSequenceMeta = const VerificationMeta(
    'deviceSequence',
  );
  @override
  late final GeneratedColumn<int> deviceSequence = GeneratedColumn<int>(
    'device_sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _tenantIdMeta = const VerificationMeta(
    'tenantId',
  );
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
    'tenant_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _companyIdMeta = const VerificationMeta(
    'companyId',
  );
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
    'company_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtUtcMsMeta = const VerificationMeta(
    'occurredAtUtcMs',
  );
  @override
  late final GeneratedColumn<int> occurredAtUtcMs = GeneratedColumn<int>(
    'occurred_at_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clockQualityMeta = const VerificationMeta(
    'clockQuality',
  );
  @override
  late final GeneratedColumn<String> clockQuality = GeneratedColumn<String>(
    'clock_quality',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceTypeMeta = const VerificationMeta(
    'sourceType',
  );
  @override
  late final GeneratedColumn<String> sourceType = GeneratedColumn<String>(
    'source_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contractVersionMeta = const VerificationMeta(
    'contractVersion',
  );
  @override
  late final GeneratedColumn<int> contractVersion = GeneratedColumn<int>(
    'contract_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _canonicalPayloadMeta = const VerificationMeta(
    'canonicalPayload',
  );
  @override
  late final GeneratedColumn<String> canonicalPayload = GeneratedColumn<String>(
    'canonical_payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadSha256Meta = const VerificationMeta(
    'payloadSha256',
  );
  @override
  late final GeneratedColumn<String> payloadSha256 = GeneratedColumn<String>(
    'payload_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prevEventSha256Meta = const VerificationMeta(
    'prevEventSha256',
  );
  @override
  late final GeneratedColumn<String> prevEventSha256 = GeneratedColumn<String>(
    'prev_event_sha256',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recordedAtMsMeta = const VerificationMeta(
    'recordedAtMs',
  );
  @override
  late final GeneratedColumn<int> recordedAtMs = GeneratedColumn<int>(
    'recorded_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    eventId,
    deviceSequence,
    tenantId,
    companyId,
    deviceId,
    personId,
    occurredAtUtcMs,
    clockQuality,
    sourceType,
    contractVersion,
    canonicalPayload,
    payloadSha256,
    prevEventSha256,
    recordedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'punch_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<PunchEventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('device_sequence')) {
      context.handle(
        _deviceSequenceMeta,
        deviceSequence.isAcceptableOrUnknown(
          data['device_sequence']!,
          _deviceSequenceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_deviceSequenceMeta);
    }
    if (data.containsKey('tenant_id')) {
      context.handle(
        _tenantIdMeta,
        tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tenantIdMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(
        _companyIdMeta,
        companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta),
      );
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    } else if (isInserting) {
      context.missing(_personIdMeta);
    }
    if (data.containsKey('occurred_at_utc_ms')) {
      context.handle(
        _occurredAtUtcMsMeta,
        occurredAtUtcMs.isAcceptableOrUnknown(
          data['occurred_at_utc_ms']!,
          _occurredAtUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurredAtUtcMsMeta);
    }
    if (data.containsKey('clock_quality')) {
      context.handle(
        _clockQualityMeta,
        clockQuality.isAcceptableOrUnknown(
          data['clock_quality']!,
          _clockQualityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_clockQualityMeta);
    }
    if (data.containsKey('source_type')) {
      context.handle(
        _sourceTypeMeta,
        sourceType.isAcceptableOrUnknown(data['source_type']!, _sourceTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceTypeMeta);
    }
    if (data.containsKey('contract_version')) {
      context.handle(
        _contractVersionMeta,
        contractVersion.isAcceptableOrUnknown(
          data['contract_version']!,
          _contractVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contractVersionMeta);
    }
    if (data.containsKey('canonical_payload')) {
      context.handle(
        _canonicalPayloadMeta,
        canonicalPayload.isAcceptableOrUnknown(
          data['canonical_payload']!,
          _canonicalPayloadMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_canonicalPayloadMeta);
    }
    if (data.containsKey('payload_sha256')) {
      context.handle(
        _payloadSha256Meta,
        payloadSha256.isAcceptableOrUnknown(
          data['payload_sha256']!,
          _payloadSha256Meta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadSha256Meta);
    }
    if (data.containsKey('prev_event_sha256')) {
      context.handle(
        _prevEventSha256Meta,
        prevEventSha256.isAcceptableOrUnknown(
          data['prev_event_sha256']!,
          _prevEventSha256Meta,
        ),
      );
    }
    if (data.containsKey('recorded_at_ms')) {
      context.handle(
        _recordedAtMsMeta,
        recordedAtMs.isAcceptableOrUnknown(
          data['recorded_at_ms']!,
          _recordedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {eventId};
  @override
  PunchEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PunchEventRow(
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_id'],
      )!,
      deviceSequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}device_sequence'],
      )!,
      tenantId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tenant_id'],
      )!,
      companyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}company_id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_id'],
      )!,
      occurredAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}occurred_at_utc_ms'],
      )!,
      clockQuality: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clock_quality'],
      )!,
      sourceType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_type'],
      )!,
      contractVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}contract_version'],
      )!,
      canonicalPayload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}canonical_payload'],
      )!,
      payloadSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_sha256'],
      )!,
      prevEventSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prev_event_sha256'],
      ),
      recordedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_ms'],
      )!,
    );
  }

  @override
  $PunchEventsTableTable createAlias(String alias) {
    return $PunchEventsTableTable(attachedDatabase, alias);
  }
}

class PunchEventRow extends DataClass implements Insertable<PunchEventRow> {
  final String eventId;
  final int deviceSequence;
  final String tenantId;
  final String companyId;
  final String deviceId;
  final String personId;
  final int occurredAtUtcMs;
  final String clockQuality;
  final String sourceType;
  final int contractVersion;
  final String canonicalPayload;
  final String payloadSha256;
  final String? prevEventSha256;
  final int recordedAtMs;
  const PunchEventRow({
    required this.eventId,
    required this.deviceSequence,
    required this.tenantId,
    required this.companyId,
    required this.deviceId,
    required this.personId,
    required this.occurredAtUtcMs,
    required this.clockQuality,
    required this.sourceType,
    required this.contractVersion,
    required this.canonicalPayload,
    required this.payloadSha256,
    this.prevEventSha256,
    required this.recordedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['event_id'] = Variable<String>(eventId);
    map['device_sequence'] = Variable<int>(deviceSequence);
    map['tenant_id'] = Variable<String>(tenantId);
    map['company_id'] = Variable<String>(companyId);
    map['device_id'] = Variable<String>(deviceId);
    map['person_id'] = Variable<String>(personId);
    map['occurred_at_utc_ms'] = Variable<int>(occurredAtUtcMs);
    map['clock_quality'] = Variable<String>(clockQuality);
    map['source_type'] = Variable<String>(sourceType);
    map['contract_version'] = Variable<int>(contractVersion);
    map['canonical_payload'] = Variable<String>(canonicalPayload);
    map['payload_sha256'] = Variable<String>(payloadSha256);
    if (!nullToAbsent || prevEventSha256 != null) {
      map['prev_event_sha256'] = Variable<String>(prevEventSha256);
    }
    map['recorded_at_ms'] = Variable<int>(recordedAtMs);
    return map;
  }

  PunchEventsTableCompanion toCompanion(bool nullToAbsent) {
    return PunchEventsTableCompanion(
      eventId: Value(eventId),
      deviceSequence: Value(deviceSequence),
      tenantId: Value(tenantId),
      companyId: Value(companyId),
      deviceId: Value(deviceId),
      personId: Value(personId),
      occurredAtUtcMs: Value(occurredAtUtcMs),
      clockQuality: Value(clockQuality),
      sourceType: Value(sourceType),
      contractVersion: Value(contractVersion),
      canonicalPayload: Value(canonicalPayload),
      payloadSha256: Value(payloadSha256),
      prevEventSha256: prevEventSha256 == null && nullToAbsent
          ? const Value.absent()
          : Value(prevEventSha256),
      recordedAtMs: Value(recordedAtMs),
    );
  }

  factory PunchEventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PunchEventRow(
      eventId: serializer.fromJson<String>(json['eventId']),
      deviceSequence: serializer.fromJson<int>(json['deviceSequence']),
      tenantId: serializer.fromJson<String>(json['tenantId']),
      companyId: serializer.fromJson<String>(json['companyId']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      personId: serializer.fromJson<String>(json['personId']),
      occurredAtUtcMs: serializer.fromJson<int>(json['occurredAtUtcMs']),
      clockQuality: serializer.fromJson<String>(json['clockQuality']),
      sourceType: serializer.fromJson<String>(json['sourceType']),
      contractVersion: serializer.fromJson<int>(json['contractVersion']),
      canonicalPayload: serializer.fromJson<String>(json['canonicalPayload']),
      payloadSha256: serializer.fromJson<String>(json['payloadSha256']),
      prevEventSha256: serializer.fromJson<String?>(json['prevEventSha256']),
      recordedAtMs: serializer.fromJson<int>(json['recordedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'eventId': serializer.toJson<String>(eventId),
      'deviceSequence': serializer.toJson<int>(deviceSequence),
      'tenantId': serializer.toJson<String>(tenantId),
      'companyId': serializer.toJson<String>(companyId),
      'deviceId': serializer.toJson<String>(deviceId),
      'personId': serializer.toJson<String>(personId),
      'occurredAtUtcMs': serializer.toJson<int>(occurredAtUtcMs),
      'clockQuality': serializer.toJson<String>(clockQuality),
      'sourceType': serializer.toJson<String>(sourceType),
      'contractVersion': serializer.toJson<int>(contractVersion),
      'canonicalPayload': serializer.toJson<String>(canonicalPayload),
      'payloadSha256': serializer.toJson<String>(payloadSha256),
      'prevEventSha256': serializer.toJson<String?>(prevEventSha256),
      'recordedAtMs': serializer.toJson<int>(recordedAtMs),
    };
  }

  PunchEventRow copyWith({
    String? eventId,
    int? deviceSequence,
    String? tenantId,
    String? companyId,
    String? deviceId,
    String? personId,
    int? occurredAtUtcMs,
    String? clockQuality,
    String? sourceType,
    int? contractVersion,
    String? canonicalPayload,
    String? payloadSha256,
    Value<String?> prevEventSha256 = const Value.absent(),
    int? recordedAtMs,
  }) => PunchEventRow(
    eventId: eventId ?? this.eventId,
    deviceSequence: deviceSequence ?? this.deviceSequence,
    tenantId: tenantId ?? this.tenantId,
    companyId: companyId ?? this.companyId,
    deviceId: deviceId ?? this.deviceId,
    personId: personId ?? this.personId,
    occurredAtUtcMs: occurredAtUtcMs ?? this.occurredAtUtcMs,
    clockQuality: clockQuality ?? this.clockQuality,
    sourceType: sourceType ?? this.sourceType,
    contractVersion: contractVersion ?? this.contractVersion,
    canonicalPayload: canonicalPayload ?? this.canonicalPayload,
    payloadSha256: payloadSha256 ?? this.payloadSha256,
    prevEventSha256: prevEventSha256.present
        ? prevEventSha256.value
        : this.prevEventSha256,
    recordedAtMs: recordedAtMs ?? this.recordedAtMs,
  );
  PunchEventRow copyWithCompanion(PunchEventsTableCompanion data) {
    return PunchEventRow(
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      deviceSequence: data.deviceSequence.present
          ? data.deviceSequence.value
          : this.deviceSequence,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      personId: data.personId.present ? data.personId.value : this.personId,
      occurredAtUtcMs: data.occurredAtUtcMs.present
          ? data.occurredAtUtcMs.value
          : this.occurredAtUtcMs,
      clockQuality: data.clockQuality.present
          ? data.clockQuality.value
          : this.clockQuality,
      sourceType: data.sourceType.present
          ? data.sourceType.value
          : this.sourceType,
      contractVersion: data.contractVersion.present
          ? data.contractVersion.value
          : this.contractVersion,
      canonicalPayload: data.canonicalPayload.present
          ? data.canonicalPayload.value
          : this.canonicalPayload,
      payloadSha256: data.payloadSha256.present
          ? data.payloadSha256.value
          : this.payloadSha256,
      prevEventSha256: data.prevEventSha256.present
          ? data.prevEventSha256.value
          : this.prevEventSha256,
      recordedAtMs: data.recordedAtMs.present
          ? data.recordedAtMs.value
          : this.recordedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PunchEventRow(')
          ..write('eventId: $eventId, ')
          ..write('deviceSequence: $deviceSequence, ')
          ..write('tenantId: $tenantId, ')
          ..write('companyId: $companyId, ')
          ..write('deviceId: $deviceId, ')
          ..write('personId: $personId, ')
          ..write('occurredAtUtcMs: $occurredAtUtcMs, ')
          ..write('clockQuality: $clockQuality, ')
          ..write('sourceType: $sourceType, ')
          ..write('contractVersion: $contractVersion, ')
          ..write('canonicalPayload: $canonicalPayload, ')
          ..write('payloadSha256: $payloadSha256, ')
          ..write('prevEventSha256: $prevEventSha256, ')
          ..write('recordedAtMs: $recordedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    eventId,
    deviceSequence,
    tenantId,
    companyId,
    deviceId,
    personId,
    occurredAtUtcMs,
    clockQuality,
    sourceType,
    contractVersion,
    canonicalPayload,
    payloadSha256,
    prevEventSha256,
    recordedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PunchEventRow &&
          other.eventId == this.eventId &&
          other.deviceSequence == this.deviceSequence &&
          other.tenantId == this.tenantId &&
          other.companyId == this.companyId &&
          other.deviceId == this.deviceId &&
          other.personId == this.personId &&
          other.occurredAtUtcMs == this.occurredAtUtcMs &&
          other.clockQuality == this.clockQuality &&
          other.sourceType == this.sourceType &&
          other.contractVersion == this.contractVersion &&
          other.canonicalPayload == this.canonicalPayload &&
          other.payloadSha256 == this.payloadSha256 &&
          other.prevEventSha256 == this.prevEventSha256 &&
          other.recordedAtMs == this.recordedAtMs);
}

class PunchEventsTableCompanion extends UpdateCompanion<PunchEventRow> {
  final Value<String> eventId;
  final Value<int> deviceSequence;
  final Value<String> tenantId;
  final Value<String> companyId;
  final Value<String> deviceId;
  final Value<String> personId;
  final Value<int> occurredAtUtcMs;
  final Value<String> clockQuality;
  final Value<String> sourceType;
  final Value<int> contractVersion;
  final Value<String> canonicalPayload;
  final Value<String> payloadSha256;
  final Value<String?> prevEventSha256;
  final Value<int> recordedAtMs;
  final Value<int> rowid;
  const PunchEventsTableCompanion({
    this.eventId = const Value.absent(),
    this.deviceSequence = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.companyId = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.personId = const Value.absent(),
    this.occurredAtUtcMs = const Value.absent(),
    this.clockQuality = const Value.absent(),
    this.sourceType = const Value.absent(),
    this.contractVersion = const Value.absent(),
    this.canonicalPayload = const Value.absent(),
    this.payloadSha256 = const Value.absent(),
    this.prevEventSha256 = const Value.absent(),
    this.recordedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PunchEventsTableCompanion.insert({
    required String eventId,
    required int deviceSequence,
    required String tenantId,
    required String companyId,
    required String deviceId,
    required String personId,
    required int occurredAtUtcMs,
    required String clockQuality,
    required String sourceType,
    required int contractVersion,
    required String canonicalPayload,
    required String payloadSha256,
    this.prevEventSha256 = const Value.absent(),
    required int recordedAtMs,
    this.rowid = const Value.absent(),
  }) : eventId = Value(eventId),
       deviceSequence = Value(deviceSequence),
       tenantId = Value(tenantId),
       companyId = Value(companyId),
       deviceId = Value(deviceId),
       personId = Value(personId),
       occurredAtUtcMs = Value(occurredAtUtcMs),
       clockQuality = Value(clockQuality),
       sourceType = Value(sourceType),
       contractVersion = Value(contractVersion),
       canonicalPayload = Value(canonicalPayload),
       payloadSha256 = Value(payloadSha256),
       recordedAtMs = Value(recordedAtMs);
  static Insertable<PunchEventRow> custom({
    Expression<String>? eventId,
    Expression<int>? deviceSequence,
    Expression<String>? tenantId,
    Expression<String>? companyId,
    Expression<String>? deviceId,
    Expression<String>? personId,
    Expression<int>? occurredAtUtcMs,
    Expression<String>? clockQuality,
    Expression<String>? sourceType,
    Expression<int>? contractVersion,
    Expression<String>? canonicalPayload,
    Expression<String>? payloadSha256,
    Expression<String>? prevEventSha256,
    Expression<int>? recordedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (eventId != null) 'event_id': eventId,
      if (deviceSequence != null) 'device_sequence': deviceSequence,
      if (tenantId != null) 'tenant_id': tenantId,
      if (companyId != null) 'company_id': companyId,
      if (deviceId != null) 'device_id': deviceId,
      if (personId != null) 'person_id': personId,
      if (occurredAtUtcMs != null) 'occurred_at_utc_ms': occurredAtUtcMs,
      if (clockQuality != null) 'clock_quality': clockQuality,
      if (sourceType != null) 'source_type': sourceType,
      if (contractVersion != null) 'contract_version': contractVersion,
      if (canonicalPayload != null) 'canonical_payload': canonicalPayload,
      if (payloadSha256 != null) 'payload_sha256': payloadSha256,
      if (prevEventSha256 != null) 'prev_event_sha256': prevEventSha256,
      if (recordedAtMs != null) 'recorded_at_ms': recordedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PunchEventsTableCompanion copyWith({
    Value<String>? eventId,
    Value<int>? deviceSequence,
    Value<String>? tenantId,
    Value<String>? companyId,
    Value<String>? deviceId,
    Value<String>? personId,
    Value<int>? occurredAtUtcMs,
    Value<String>? clockQuality,
    Value<String>? sourceType,
    Value<int>? contractVersion,
    Value<String>? canonicalPayload,
    Value<String>? payloadSha256,
    Value<String?>? prevEventSha256,
    Value<int>? recordedAtMs,
    Value<int>? rowid,
  }) {
    return PunchEventsTableCompanion(
      eventId: eventId ?? this.eventId,
      deviceSequence: deviceSequence ?? this.deviceSequence,
      tenantId: tenantId ?? this.tenantId,
      companyId: companyId ?? this.companyId,
      deviceId: deviceId ?? this.deviceId,
      personId: personId ?? this.personId,
      occurredAtUtcMs: occurredAtUtcMs ?? this.occurredAtUtcMs,
      clockQuality: clockQuality ?? this.clockQuality,
      sourceType: sourceType ?? this.sourceType,
      contractVersion: contractVersion ?? this.contractVersion,
      canonicalPayload: canonicalPayload ?? this.canonicalPayload,
      payloadSha256: payloadSha256 ?? this.payloadSha256,
      prevEventSha256: prevEventSha256 ?? this.prevEventSha256,
      recordedAtMs: recordedAtMs ?? this.recordedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (eventId.present) {
      map['event_id'] = Variable<String>(eventId.value);
    }
    if (deviceSequence.present) {
      map['device_sequence'] = Variable<int>(deviceSequence.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (occurredAtUtcMs.present) {
      map['occurred_at_utc_ms'] = Variable<int>(occurredAtUtcMs.value);
    }
    if (clockQuality.present) {
      map['clock_quality'] = Variable<String>(clockQuality.value);
    }
    if (sourceType.present) {
      map['source_type'] = Variable<String>(sourceType.value);
    }
    if (contractVersion.present) {
      map['contract_version'] = Variable<int>(contractVersion.value);
    }
    if (canonicalPayload.present) {
      map['canonical_payload'] = Variable<String>(canonicalPayload.value);
    }
    if (payloadSha256.present) {
      map['payload_sha256'] = Variable<String>(payloadSha256.value);
    }
    if (prevEventSha256.present) {
      map['prev_event_sha256'] = Variable<String>(prevEventSha256.value);
    }
    if (recordedAtMs.present) {
      map['recorded_at_ms'] = Variable<int>(recordedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PunchEventsTableCompanion(')
          ..write('eventId: $eventId, ')
          ..write('deviceSequence: $deviceSequence, ')
          ..write('tenantId: $tenantId, ')
          ..write('companyId: $companyId, ')
          ..write('deviceId: $deviceId, ')
          ..write('personId: $personId, ')
          ..write('occurredAtUtcMs: $occurredAtUtcMs, ')
          ..write('clockQuality: $clockQuality, ')
          ..write('sourceType: $sourceType, ')
          ..write('contractVersion: $contractVersion, ')
          ..write('canonicalPayload: $canonicalPayload, ')
          ..write('payloadSha256: $payloadSha256, ')
          ..write('prevEventSha256: $prevEventSha256, ')
          ..write('recordedAtMs: $recordedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EventSyncTableTable extends EventSyncTable
    with TableInfo<$EventSyncTableTable, EventSyncRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventSyncTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<String> eventId = GeneratedColumn<String>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES punch_events (event_id)',
    ),
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextAttemptAtMsMeta = const VerificationMeta(
    'nextAttemptAtMs',
  );
  @override
  late final GeneratedColumn<int> nextAttemptAtMs = GeneratedColumn<int>(
    'next_attempt_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _leaseUntilMsMeta = const VerificationMeta(
    'leaseUntilMs',
  );
  @override
  late final GeneratedColumn<int> leaseUntilMs = GeneratedColumn<int>(
    'lease_until_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorCodeMeta = const VerificationMeta(
    'lastErrorCode',
  );
  @override
  late final GeneratedColumn<String> lastErrorCode = GeneratedColumn<String>(
    'last_error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorAtMsMeta = const VerificationMeta(
    'lastErrorAtMs',
  );
  @override
  late final GeneratedColumn<int> lastErrorAtMs = GeneratedColumn<int>(
    'last_error_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverStatusMeta = const VerificationMeta(
    'serverStatus',
  );
  @override
  late final GeneratedColumn<String> serverStatus = GeneratedColumn<String>(
    'server_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ackedAtMsMeta = const VerificationMeta(
    'ackedAtMs',
  );
  @override
  late final GeneratedColumn<int> ackedAtMs = GeneratedColumn<int>(
    'acked_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    eventId,
    state,
    attempts,
    nextAttemptAtMs,
    leaseUntilMs,
    lastErrorCode,
    lastErrorAtMs,
    serverStatus,
    ackedAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'event_sync';
  @override
  VerificationContext validateIntegrity(
    Insertable<EventSyncRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('next_attempt_at_ms')) {
      context.handle(
        _nextAttemptAtMsMeta,
        nextAttemptAtMs.isAcceptableOrUnknown(
          data['next_attempt_at_ms']!,
          _nextAttemptAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nextAttemptAtMsMeta);
    }
    if (data.containsKey('lease_until_ms')) {
      context.handle(
        _leaseUntilMsMeta,
        leaseUntilMs.isAcceptableOrUnknown(
          data['lease_until_ms']!,
          _leaseUntilMsMeta,
        ),
      );
    }
    if (data.containsKey('last_error_code')) {
      context.handle(
        _lastErrorCodeMeta,
        lastErrorCode.isAcceptableOrUnknown(
          data['last_error_code']!,
          _lastErrorCodeMeta,
        ),
      );
    }
    if (data.containsKey('last_error_at_ms')) {
      context.handle(
        _lastErrorAtMsMeta,
        lastErrorAtMs.isAcceptableOrUnknown(
          data['last_error_at_ms']!,
          _lastErrorAtMsMeta,
        ),
      );
    }
    if (data.containsKey('server_status')) {
      context.handle(
        _serverStatusMeta,
        serverStatus.isAcceptableOrUnknown(
          data['server_status']!,
          _serverStatusMeta,
        ),
      );
    }
    if (data.containsKey('acked_at_ms')) {
      context.handle(
        _ackedAtMsMeta,
        ackedAtMs.isAcceptableOrUnknown(data['acked_at_ms']!, _ackedAtMsMeta),
      );
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {eventId};
  @override
  EventSyncRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EventSyncRow(
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_id'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      nextAttemptAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_attempt_at_ms'],
      )!,
      leaseUntilMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lease_until_ms'],
      ),
      lastErrorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error_code'],
      ),
      lastErrorAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_error_at_ms'],
      ),
      serverStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_status'],
      ),
      ackedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}acked_at_ms'],
      ),
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $EventSyncTableTable createAlias(String alias) {
    return $EventSyncTableTable(attachedDatabase, alias);
  }
}

class EventSyncRow extends DataClass implements Insertable<EventSyncRow> {
  final String eventId;
  final String state;
  final int attempts;
  final int nextAttemptAtMs;
  final int? leaseUntilMs;
  final String? lastErrorCode;
  final int? lastErrorAtMs;
  final String? serverStatus;
  final int? ackedAtMs;
  final int updatedAtMs;
  const EventSyncRow({
    required this.eventId,
    required this.state,
    required this.attempts,
    required this.nextAttemptAtMs,
    this.leaseUntilMs,
    this.lastErrorCode,
    this.lastErrorAtMs,
    this.serverStatus,
    this.ackedAtMs,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['event_id'] = Variable<String>(eventId);
    map['state'] = Variable<String>(state);
    map['attempts'] = Variable<int>(attempts);
    map['next_attempt_at_ms'] = Variable<int>(nextAttemptAtMs);
    if (!nullToAbsent || leaseUntilMs != null) {
      map['lease_until_ms'] = Variable<int>(leaseUntilMs);
    }
    if (!nullToAbsent || lastErrorCode != null) {
      map['last_error_code'] = Variable<String>(lastErrorCode);
    }
    if (!nullToAbsent || lastErrorAtMs != null) {
      map['last_error_at_ms'] = Variable<int>(lastErrorAtMs);
    }
    if (!nullToAbsent || serverStatus != null) {
      map['server_status'] = Variable<String>(serverStatus);
    }
    if (!nullToAbsent || ackedAtMs != null) {
      map['acked_at_ms'] = Variable<int>(ackedAtMs);
    }
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  EventSyncTableCompanion toCompanion(bool nullToAbsent) {
    return EventSyncTableCompanion(
      eventId: Value(eventId),
      state: Value(state),
      attempts: Value(attempts),
      nextAttemptAtMs: Value(nextAttemptAtMs),
      leaseUntilMs: leaseUntilMs == null && nullToAbsent
          ? const Value.absent()
          : Value(leaseUntilMs),
      lastErrorCode: lastErrorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorCode),
      lastErrorAtMs: lastErrorAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorAtMs),
      serverStatus: serverStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(serverStatus),
      ackedAtMs: ackedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(ackedAtMs),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory EventSyncRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EventSyncRow(
      eventId: serializer.fromJson<String>(json['eventId']),
      state: serializer.fromJson<String>(json['state']),
      attempts: serializer.fromJson<int>(json['attempts']),
      nextAttemptAtMs: serializer.fromJson<int>(json['nextAttemptAtMs']),
      leaseUntilMs: serializer.fromJson<int?>(json['leaseUntilMs']),
      lastErrorCode: serializer.fromJson<String?>(json['lastErrorCode']),
      lastErrorAtMs: serializer.fromJson<int?>(json['lastErrorAtMs']),
      serverStatus: serializer.fromJson<String?>(json['serverStatus']),
      ackedAtMs: serializer.fromJson<int?>(json['ackedAtMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'eventId': serializer.toJson<String>(eventId),
      'state': serializer.toJson<String>(state),
      'attempts': serializer.toJson<int>(attempts),
      'nextAttemptAtMs': serializer.toJson<int>(nextAttemptAtMs),
      'leaseUntilMs': serializer.toJson<int?>(leaseUntilMs),
      'lastErrorCode': serializer.toJson<String?>(lastErrorCode),
      'lastErrorAtMs': serializer.toJson<int?>(lastErrorAtMs),
      'serverStatus': serializer.toJson<String?>(serverStatus),
      'ackedAtMs': serializer.toJson<int?>(ackedAtMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  EventSyncRow copyWith({
    String? eventId,
    String? state,
    int? attempts,
    int? nextAttemptAtMs,
    Value<int?> leaseUntilMs = const Value.absent(),
    Value<String?> lastErrorCode = const Value.absent(),
    Value<int?> lastErrorAtMs = const Value.absent(),
    Value<String?> serverStatus = const Value.absent(),
    Value<int?> ackedAtMs = const Value.absent(),
    int? updatedAtMs,
  }) => EventSyncRow(
    eventId: eventId ?? this.eventId,
    state: state ?? this.state,
    attempts: attempts ?? this.attempts,
    nextAttemptAtMs: nextAttemptAtMs ?? this.nextAttemptAtMs,
    leaseUntilMs: leaseUntilMs.present ? leaseUntilMs.value : this.leaseUntilMs,
    lastErrorCode: lastErrorCode.present
        ? lastErrorCode.value
        : this.lastErrorCode,
    lastErrorAtMs: lastErrorAtMs.present
        ? lastErrorAtMs.value
        : this.lastErrorAtMs,
    serverStatus: serverStatus.present ? serverStatus.value : this.serverStatus,
    ackedAtMs: ackedAtMs.present ? ackedAtMs.value : this.ackedAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  EventSyncRow copyWithCompanion(EventSyncTableCompanion data) {
    return EventSyncRow(
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      state: data.state.present ? data.state.value : this.state,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      nextAttemptAtMs: data.nextAttemptAtMs.present
          ? data.nextAttemptAtMs.value
          : this.nextAttemptAtMs,
      leaseUntilMs: data.leaseUntilMs.present
          ? data.leaseUntilMs.value
          : this.leaseUntilMs,
      lastErrorCode: data.lastErrorCode.present
          ? data.lastErrorCode.value
          : this.lastErrorCode,
      lastErrorAtMs: data.lastErrorAtMs.present
          ? data.lastErrorAtMs.value
          : this.lastErrorAtMs,
      serverStatus: data.serverStatus.present
          ? data.serverStatus.value
          : this.serverStatus,
      ackedAtMs: data.ackedAtMs.present ? data.ackedAtMs.value : this.ackedAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EventSyncRow(')
          ..write('eventId: $eventId, ')
          ..write('state: $state, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAtMs: $nextAttemptAtMs, ')
          ..write('leaseUntilMs: $leaseUntilMs, ')
          ..write('lastErrorCode: $lastErrorCode, ')
          ..write('lastErrorAtMs: $lastErrorAtMs, ')
          ..write('serverStatus: $serverStatus, ')
          ..write('ackedAtMs: $ackedAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    eventId,
    state,
    attempts,
    nextAttemptAtMs,
    leaseUntilMs,
    lastErrorCode,
    lastErrorAtMs,
    serverStatus,
    ackedAtMs,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EventSyncRow &&
          other.eventId == this.eventId &&
          other.state == this.state &&
          other.attempts == this.attempts &&
          other.nextAttemptAtMs == this.nextAttemptAtMs &&
          other.leaseUntilMs == this.leaseUntilMs &&
          other.lastErrorCode == this.lastErrorCode &&
          other.lastErrorAtMs == this.lastErrorAtMs &&
          other.serverStatus == this.serverStatus &&
          other.ackedAtMs == this.ackedAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class EventSyncTableCompanion extends UpdateCompanion<EventSyncRow> {
  final Value<String> eventId;
  final Value<String> state;
  final Value<int> attempts;
  final Value<int> nextAttemptAtMs;
  final Value<int?> leaseUntilMs;
  final Value<String?> lastErrorCode;
  final Value<int?> lastErrorAtMs;
  final Value<String?> serverStatus;
  final Value<int?> ackedAtMs;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const EventSyncTableCompanion({
    this.eventId = const Value.absent(),
    this.state = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextAttemptAtMs = const Value.absent(),
    this.leaseUntilMs = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.lastErrorAtMs = const Value.absent(),
    this.serverStatus = const Value.absent(),
    this.ackedAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EventSyncTableCompanion.insert({
    required String eventId,
    required String state,
    this.attempts = const Value.absent(),
    required int nextAttemptAtMs,
    this.leaseUntilMs = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.lastErrorAtMs = const Value.absent(),
    this.serverStatus = const Value.absent(),
    this.ackedAtMs = const Value.absent(),
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : eventId = Value(eventId),
       state = Value(state),
       nextAttemptAtMs = Value(nextAttemptAtMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<EventSyncRow> custom({
    Expression<String>? eventId,
    Expression<String>? state,
    Expression<int>? attempts,
    Expression<int>? nextAttemptAtMs,
    Expression<int>? leaseUntilMs,
    Expression<String>? lastErrorCode,
    Expression<int>? lastErrorAtMs,
    Expression<String>? serverStatus,
    Expression<int>? ackedAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (eventId != null) 'event_id': eventId,
      if (state != null) 'state': state,
      if (attempts != null) 'attempts': attempts,
      if (nextAttemptAtMs != null) 'next_attempt_at_ms': nextAttemptAtMs,
      if (leaseUntilMs != null) 'lease_until_ms': leaseUntilMs,
      if (lastErrorCode != null) 'last_error_code': lastErrorCode,
      if (lastErrorAtMs != null) 'last_error_at_ms': lastErrorAtMs,
      if (serverStatus != null) 'server_status': serverStatus,
      if (ackedAtMs != null) 'acked_at_ms': ackedAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EventSyncTableCompanion copyWith({
    Value<String>? eventId,
    Value<String>? state,
    Value<int>? attempts,
    Value<int>? nextAttemptAtMs,
    Value<int?>? leaseUntilMs,
    Value<String?>? lastErrorCode,
    Value<int?>? lastErrorAtMs,
    Value<String?>? serverStatus,
    Value<int?>? ackedAtMs,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return EventSyncTableCompanion(
      eventId: eventId ?? this.eventId,
      state: state ?? this.state,
      attempts: attempts ?? this.attempts,
      nextAttemptAtMs: nextAttemptAtMs ?? this.nextAttemptAtMs,
      leaseUntilMs: leaseUntilMs ?? this.leaseUntilMs,
      lastErrorCode: lastErrorCode ?? this.lastErrorCode,
      lastErrorAtMs: lastErrorAtMs ?? this.lastErrorAtMs,
      serverStatus: serverStatus ?? this.serverStatus,
      ackedAtMs: ackedAtMs ?? this.ackedAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (eventId.present) {
      map['event_id'] = Variable<String>(eventId.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (nextAttemptAtMs.present) {
      map['next_attempt_at_ms'] = Variable<int>(nextAttemptAtMs.value);
    }
    if (leaseUntilMs.present) {
      map['lease_until_ms'] = Variable<int>(leaseUntilMs.value);
    }
    if (lastErrorCode.present) {
      map['last_error_code'] = Variable<String>(lastErrorCode.value);
    }
    if (lastErrorAtMs.present) {
      map['last_error_at_ms'] = Variable<int>(lastErrorAtMs.value);
    }
    if (serverStatus.present) {
      map['server_status'] = Variable<String>(serverStatus.value);
    }
    if (ackedAtMs.present) {
      map['acked_at_ms'] = Variable<int>(ackedAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventSyncTableCompanion(')
          ..write('eventId: $eventId, ')
          ..write('state: $state, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAtMs: $nextAttemptAtMs, ')
          ..write('leaseUntilMs: $leaseUntilMs, ')
          ..write('lastErrorCode: $lastErrorCode, ')
          ..write('lastErrorAtMs: $lastErrorAtMs, ')
          ..write('serverStatus: $serverStatus, ')
          ..write('ackedAtMs: $ackedAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IncidentsTableTable extends IncidentsTable
    with TableInfo<$IncidentsTableTable, IncidentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IncidentsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMsMeta = const VerificationMeta(
    'occurredAtMs',
  );
  @override
  late final GeneratedColumn<int> occurredAtMs = GeneratedColumn<int>(
    'occurred_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailMeta = const VerificationMeta('detail');
  @override
  late final GeneratedColumn<String> detail = GeneratedColumn<String>(
    'detail',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, code, occurredAtMs, detail];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'incidents';
  @override
  VerificationContext validateIntegrity(
    Insertable<IncidentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('occurred_at_ms')) {
      context.handle(
        _occurredAtMsMeta,
        occurredAtMs.isAcceptableOrUnknown(
          data['occurred_at_ms']!,
          _occurredAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMsMeta);
    }
    if (data.containsKey('detail')) {
      context.handle(
        _detailMeta,
        detail.isAcceptableOrUnknown(data['detail']!, _detailMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IncidentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IncidentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      occurredAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}occurred_at_ms'],
      )!,
      detail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail'],
      ),
    );
  }

  @override
  $IncidentsTableTable createAlias(String alias) {
    return $IncidentsTableTable(attachedDatabase, alias);
  }
}

class IncidentRow extends DataClass implements Insertable<IncidentRow> {
  final int id;
  final String code;
  final int occurredAtMs;
  final String? detail;
  const IncidentRow({
    required this.id,
    required this.code,
    required this.occurredAtMs,
    this.detail,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['code'] = Variable<String>(code);
    map['occurred_at_ms'] = Variable<int>(occurredAtMs);
    if (!nullToAbsent || detail != null) {
      map['detail'] = Variable<String>(detail);
    }
    return map;
  }

  IncidentsTableCompanion toCompanion(bool nullToAbsent) {
    return IncidentsTableCompanion(
      id: Value(id),
      code: Value(code),
      occurredAtMs: Value(occurredAtMs),
      detail: detail == null && nullToAbsent
          ? const Value.absent()
          : Value(detail),
    );
  }

  factory IncidentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IncidentRow(
      id: serializer.fromJson<int>(json['id']),
      code: serializer.fromJson<String>(json['code']),
      occurredAtMs: serializer.fromJson<int>(json['occurredAtMs']),
      detail: serializer.fromJson<String?>(json['detail']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'code': serializer.toJson<String>(code),
      'occurredAtMs': serializer.toJson<int>(occurredAtMs),
      'detail': serializer.toJson<String?>(detail),
    };
  }

  IncidentRow copyWith({
    int? id,
    String? code,
    int? occurredAtMs,
    Value<String?> detail = const Value.absent(),
  }) => IncidentRow(
    id: id ?? this.id,
    code: code ?? this.code,
    occurredAtMs: occurredAtMs ?? this.occurredAtMs,
    detail: detail.present ? detail.value : this.detail,
  );
  IncidentRow copyWithCompanion(IncidentsTableCompanion data) {
    return IncidentRow(
      id: data.id.present ? data.id.value : this.id,
      code: data.code.present ? data.code.value : this.code,
      occurredAtMs: data.occurredAtMs.present
          ? data.occurredAtMs.value
          : this.occurredAtMs,
      detail: data.detail.present ? data.detail.value : this.detail,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IncidentRow(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('occurredAtMs: $occurredAtMs, ')
          ..write('detail: $detail')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, code, occurredAtMs, detail);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IncidentRow &&
          other.id == this.id &&
          other.code == this.code &&
          other.occurredAtMs == this.occurredAtMs &&
          other.detail == this.detail);
}

class IncidentsTableCompanion extends UpdateCompanion<IncidentRow> {
  final Value<int> id;
  final Value<String> code;
  final Value<int> occurredAtMs;
  final Value<String?> detail;
  const IncidentsTableCompanion({
    this.id = const Value.absent(),
    this.code = const Value.absent(),
    this.occurredAtMs = const Value.absent(),
    this.detail = const Value.absent(),
  });
  IncidentsTableCompanion.insert({
    this.id = const Value.absent(),
    required String code,
    required int occurredAtMs,
    this.detail = const Value.absent(),
  }) : code = Value(code),
       occurredAtMs = Value(occurredAtMs);
  static Insertable<IncidentRow> custom({
    Expression<int>? id,
    Expression<String>? code,
    Expression<int>? occurredAtMs,
    Expression<String>? detail,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (code != null) 'code': code,
      if (occurredAtMs != null) 'occurred_at_ms': occurredAtMs,
      if (detail != null) 'detail': detail,
    });
  }

  IncidentsTableCompanion copyWith({
    Value<int>? id,
    Value<String>? code,
    Value<int>? occurredAtMs,
    Value<String?>? detail,
  }) {
    return IncidentsTableCompanion(
      id: id ?? this.id,
      code: code ?? this.code,
      occurredAtMs: occurredAtMs ?? this.occurredAtMs,
      detail: detail ?? this.detail,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (occurredAtMs.present) {
      map['occurred_at_ms'] = Variable<int>(occurredAtMs.value);
    }
    if (detail.present) {
      map['detail'] = Variable<String>(detail.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IncidentsTableCompanion(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('occurredAtMs: $occurredAtMs, ')
          ..write('detail: $detail')
          ..write(')'))
        .toString();
  }
}

class $ClockReferenceTableTable extends ClockReferenceTable
    with TableInfo<$ClockReferenceTableTable, ClockReferenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClockReferenceTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    check: () => id.equals(1),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trustedUtcMsMeta = const VerificationMeta(
    'trustedUtcMs',
  );
  @override
  late final GeneratedColumn<int> trustedUtcMs = GeneratedColumn<int>(
    'trusted_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monotonicMsMeta = const VerificationMeta(
    'monotonicMs',
  );
  @override
  late final GeneratedColumn<int> monotonicMs = GeneratedColumn<int>(
    'monotonic_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bootCountMeta = const VerificationMeta(
    'bootCount',
  );
  @override
  late final GeneratedColumn<int> bootCount = GeneratedColumn<int>(
    'boot_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtMsMeta = const VerificationMeta(
    'recordedAtMs',
  );
  @override
  late final GeneratedColumn<int> recordedAtMs = GeneratedColumn<int>(
    'recorded_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    trustedUtcMs,
    monotonicMs,
    bootCount,
    recordedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'clock_reference';
  @override
  VerificationContext validateIntegrity(
    Insertable<ClockReferenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('trusted_utc_ms')) {
      context.handle(
        _trustedUtcMsMeta,
        trustedUtcMs.isAcceptableOrUnknown(
          data['trusted_utc_ms']!,
          _trustedUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_trustedUtcMsMeta);
    }
    if (data.containsKey('monotonic_ms')) {
      context.handle(
        _monotonicMsMeta,
        monotonicMs.isAcceptableOrUnknown(
          data['monotonic_ms']!,
          _monotonicMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_monotonicMsMeta);
    }
    if (data.containsKey('boot_count')) {
      context.handle(
        _bootCountMeta,
        bootCount.isAcceptableOrUnknown(data['boot_count']!, _bootCountMeta),
      );
    } else if (isInserting) {
      context.missing(_bootCountMeta);
    }
    if (data.containsKey('recorded_at_ms')) {
      context.handle(
        _recordedAtMsMeta,
        recordedAtMs.isAcceptableOrUnknown(
          data['recorded_at_ms']!,
          _recordedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ClockReferenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ClockReferenceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      trustedUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}trusted_utc_ms'],
      )!,
      monotonicMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}monotonic_ms'],
      )!,
      bootCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}boot_count'],
      )!,
      recordedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_ms'],
      )!,
    );
  }

  @override
  $ClockReferenceTableTable createAlias(String alias) {
    return $ClockReferenceTableTable(attachedDatabase, alias);
  }
}

class ClockReferenceRow extends DataClass
    implements Insertable<ClockReferenceRow> {
  final int id;
  final int trustedUtcMs;
  final int monotonicMs;
  final int bootCount;
  final int recordedAtMs;
  const ClockReferenceRow({
    required this.id,
    required this.trustedUtcMs,
    required this.monotonicMs,
    required this.bootCount,
    required this.recordedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['trusted_utc_ms'] = Variable<int>(trustedUtcMs);
    map['monotonic_ms'] = Variable<int>(monotonicMs);
    map['boot_count'] = Variable<int>(bootCount);
    map['recorded_at_ms'] = Variable<int>(recordedAtMs);
    return map;
  }

  ClockReferenceTableCompanion toCompanion(bool nullToAbsent) {
    return ClockReferenceTableCompanion(
      id: Value(id),
      trustedUtcMs: Value(trustedUtcMs),
      monotonicMs: Value(monotonicMs),
      bootCount: Value(bootCount),
      recordedAtMs: Value(recordedAtMs),
    );
  }

  factory ClockReferenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ClockReferenceRow(
      id: serializer.fromJson<int>(json['id']),
      trustedUtcMs: serializer.fromJson<int>(json['trustedUtcMs']),
      monotonicMs: serializer.fromJson<int>(json['monotonicMs']),
      bootCount: serializer.fromJson<int>(json['bootCount']),
      recordedAtMs: serializer.fromJson<int>(json['recordedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'trustedUtcMs': serializer.toJson<int>(trustedUtcMs),
      'monotonicMs': serializer.toJson<int>(monotonicMs),
      'bootCount': serializer.toJson<int>(bootCount),
      'recordedAtMs': serializer.toJson<int>(recordedAtMs),
    };
  }

  ClockReferenceRow copyWith({
    int? id,
    int? trustedUtcMs,
    int? monotonicMs,
    int? bootCount,
    int? recordedAtMs,
  }) => ClockReferenceRow(
    id: id ?? this.id,
    trustedUtcMs: trustedUtcMs ?? this.trustedUtcMs,
    monotonicMs: monotonicMs ?? this.monotonicMs,
    bootCount: bootCount ?? this.bootCount,
    recordedAtMs: recordedAtMs ?? this.recordedAtMs,
  );
  ClockReferenceRow copyWithCompanion(ClockReferenceTableCompanion data) {
    return ClockReferenceRow(
      id: data.id.present ? data.id.value : this.id,
      trustedUtcMs: data.trustedUtcMs.present
          ? data.trustedUtcMs.value
          : this.trustedUtcMs,
      monotonicMs: data.monotonicMs.present
          ? data.monotonicMs.value
          : this.monotonicMs,
      bootCount: data.bootCount.present ? data.bootCount.value : this.bootCount,
      recordedAtMs: data.recordedAtMs.present
          ? data.recordedAtMs.value
          : this.recordedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ClockReferenceRow(')
          ..write('id: $id, ')
          ..write('trustedUtcMs: $trustedUtcMs, ')
          ..write('monotonicMs: $monotonicMs, ')
          ..write('bootCount: $bootCount, ')
          ..write('recordedAtMs: $recordedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, trustedUtcMs, monotonicMs, bootCount, recordedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ClockReferenceRow &&
          other.id == this.id &&
          other.trustedUtcMs == this.trustedUtcMs &&
          other.monotonicMs == this.monotonicMs &&
          other.bootCount == this.bootCount &&
          other.recordedAtMs == this.recordedAtMs);
}

class ClockReferenceTableCompanion extends UpdateCompanion<ClockReferenceRow> {
  final Value<int> id;
  final Value<int> trustedUtcMs;
  final Value<int> monotonicMs;
  final Value<int> bootCount;
  final Value<int> recordedAtMs;
  const ClockReferenceTableCompanion({
    this.id = const Value.absent(),
    this.trustedUtcMs = const Value.absent(),
    this.monotonicMs = const Value.absent(),
    this.bootCount = const Value.absent(),
    this.recordedAtMs = const Value.absent(),
  });
  ClockReferenceTableCompanion.insert({
    this.id = const Value.absent(),
    required int trustedUtcMs,
    required int monotonicMs,
    required int bootCount,
    required int recordedAtMs,
  }) : trustedUtcMs = Value(trustedUtcMs),
       monotonicMs = Value(monotonicMs),
       bootCount = Value(bootCount),
       recordedAtMs = Value(recordedAtMs);
  static Insertable<ClockReferenceRow> custom({
    Expression<int>? id,
    Expression<int>? trustedUtcMs,
    Expression<int>? monotonicMs,
    Expression<int>? bootCount,
    Expression<int>? recordedAtMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (trustedUtcMs != null) 'trusted_utc_ms': trustedUtcMs,
      if (monotonicMs != null) 'monotonic_ms': monotonicMs,
      if (bootCount != null) 'boot_count': bootCount,
      if (recordedAtMs != null) 'recorded_at_ms': recordedAtMs,
    });
  }

  ClockReferenceTableCompanion copyWith({
    Value<int>? id,
    Value<int>? trustedUtcMs,
    Value<int>? monotonicMs,
    Value<int>? bootCount,
    Value<int>? recordedAtMs,
  }) {
    return ClockReferenceTableCompanion(
      id: id ?? this.id,
      trustedUtcMs: trustedUtcMs ?? this.trustedUtcMs,
      monotonicMs: monotonicMs ?? this.monotonicMs,
      bootCount: bootCount ?? this.bootCount,
      recordedAtMs: recordedAtMs ?? this.recordedAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (trustedUtcMs.present) {
      map['trusted_utc_ms'] = Variable<int>(trustedUtcMs.value);
    }
    if (monotonicMs.present) {
      map['monotonic_ms'] = Variable<int>(monotonicMs.value);
    }
    if (bootCount.present) {
      map['boot_count'] = Variable<int>(bootCount.value);
    }
    if (recordedAtMs.present) {
      map['recorded_at_ms'] = Variable<int>(recordedAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClockReferenceTableCompanion(')
          ..write('id: $id, ')
          ..write('trustedUtcMs: $trustedUtcMs, ')
          ..write('monotonicMs: $monotonicMs, ')
          ..write('bootCount: $bootCount, ')
          ..write('recordedAtMs: $recordedAtMs')
          ..write(')'))
        .toString();
  }
}

class $FaceRosterTableTable extends FaceRosterTable
    with TableInfo<$FaceRosterTableTable, FaceCredentialRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FaceRosterTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _credentialIdMeta = const VerificationMeta(
    'credentialId',
  );
  @override
  late final GeneratedColumn<String> credentialId = GeneratedColumn<String>(
    'credential_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _employmentLinkIdMeta = const VerificationMeta(
    'employmentLinkId',
  );
  @override
  late final GeneratedColumn<String> employmentLinkId = GeneratedColumn<String>(
    'employment_link_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _companyIdMeta = const VerificationMeta(
    'companyId',
  );
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
    'company_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateMeta = const VerificationMeta(
    'template',
  );
  @override
  late final GeneratedColumn<Uint8List> template = GeneratedColumn<Uint8List>(
    'template',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelVersionMeta = const VerificationMeta(
    'modelVersion',
  );
  @override
  late final GeneratedColumn<String> modelVersion = GeneratedColumn<String>(
    'model_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    credentialId,
    version,
    personId,
    employmentLinkId,
    companyId,
    displayName,
    template,
    modelVersion,
    revision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'face_roster';
  @override
  VerificationContext validateIntegrity(
    Insertable<FaceCredentialRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('credential_id')) {
      context.handle(
        _credentialIdMeta,
        credentialId.isAcceptableOrUnknown(
          data['credential_id']!,
          _credentialIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_credentialIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    } else if (isInserting) {
      context.missing(_personIdMeta);
    }
    if (data.containsKey('employment_link_id')) {
      context.handle(
        _employmentLinkIdMeta,
        employmentLinkId.isAcceptableOrUnknown(
          data['employment_link_id']!,
          _employmentLinkIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_employmentLinkIdMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(
        _companyIdMeta,
        companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta),
      );
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('template')) {
      context.handle(
        _templateMeta,
        template.isAcceptableOrUnknown(data['template']!, _templateMeta),
      );
    } else if (isInserting) {
      context.missing(_templateMeta);
    }
    if (data.containsKey('model_version')) {
      context.handle(
        _modelVersionMeta,
        modelVersion.isAcceptableOrUnknown(
          data['model_version']!,
          _modelVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_modelVersionMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {credentialId};
  @override
  FaceCredentialRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FaceCredentialRow(
      credentialId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}credential_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_id'],
      )!,
      employmentLinkId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}employment_link_id'],
      )!,
      companyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}company_id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      template: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}template'],
      )!,
      modelVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_version'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
    );
  }

  @override
  $FaceRosterTableTable createAlias(String alias) {
    return $FaceRosterTableTable(attachedDatabase, alias);
  }
}

class FaceCredentialRow extends DataClass
    implements Insertable<FaceCredentialRow> {
  final String credentialId;
  final int version;
  final String personId;
  final String employmentLinkId;
  final String companyId;
  final String displayName;

  /// 128 float32 little-endian (512 bytes), norma 1.
  final Uint8List template;
  final String modelVersion;
  final int revision;
  const FaceCredentialRow({
    required this.credentialId,
    required this.version,
    required this.personId,
    required this.employmentLinkId,
    required this.companyId,
    required this.displayName,
    required this.template,
    required this.modelVersion,
    required this.revision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['credential_id'] = Variable<String>(credentialId);
    map['version'] = Variable<int>(version);
    map['person_id'] = Variable<String>(personId);
    map['employment_link_id'] = Variable<String>(employmentLinkId);
    map['company_id'] = Variable<String>(companyId);
    map['display_name'] = Variable<String>(displayName);
    map['template'] = Variable<Uint8List>(template);
    map['model_version'] = Variable<String>(modelVersion);
    map['revision'] = Variable<int>(revision);
    return map;
  }

  FaceRosterTableCompanion toCompanion(bool nullToAbsent) {
    return FaceRosterTableCompanion(
      credentialId: Value(credentialId),
      version: Value(version),
      personId: Value(personId),
      employmentLinkId: Value(employmentLinkId),
      companyId: Value(companyId),
      displayName: Value(displayName),
      template: Value(template),
      modelVersion: Value(modelVersion),
      revision: Value(revision),
    );
  }

  factory FaceCredentialRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FaceCredentialRow(
      credentialId: serializer.fromJson<String>(json['credentialId']),
      version: serializer.fromJson<int>(json['version']),
      personId: serializer.fromJson<String>(json['personId']),
      employmentLinkId: serializer.fromJson<String>(json['employmentLinkId']),
      companyId: serializer.fromJson<String>(json['companyId']),
      displayName: serializer.fromJson<String>(json['displayName']),
      template: serializer.fromJson<Uint8List>(json['template']),
      modelVersion: serializer.fromJson<String>(json['modelVersion']),
      revision: serializer.fromJson<int>(json['revision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'credentialId': serializer.toJson<String>(credentialId),
      'version': serializer.toJson<int>(version),
      'personId': serializer.toJson<String>(personId),
      'employmentLinkId': serializer.toJson<String>(employmentLinkId),
      'companyId': serializer.toJson<String>(companyId),
      'displayName': serializer.toJson<String>(displayName),
      'template': serializer.toJson<Uint8List>(template),
      'modelVersion': serializer.toJson<String>(modelVersion),
      'revision': serializer.toJson<int>(revision),
    };
  }

  FaceCredentialRow copyWith({
    String? credentialId,
    int? version,
    String? personId,
    String? employmentLinkId,
    String? companyId,
    String? displayName,
    Uint8List? template,
    String? modelVersion,
    int? revision,
  }) => FaceCredentialRow(
    credentialId: credentialId ?? this.credentialId,
    version: version ?? this.version,
    personId: personId ?? this.personId,
    employmentLinkId: employmentLinkId ?? this.employmentLinkId,
    companyId: companyId ?? this.companyId,
    displayName: displayName ?? this.displayName,
    template: template ?? this.template,
    modelVersion: modelVersion ?? this.modelVersion,
    revision: revision ?? this.revision,
  );
  FaceCredentialRow copyWithCompanion(FaceRosterTableCompanion data) {
    return FaceCredentialRow(
      credentialId: data.credentialId.present
          ? data.credentialId.value
          : this.credentialId,
      version: data.version.present ? data.version.value : this.version,
      personId: data.personId.present ? data.personId.value : this.personId,
      employmentLinkId: data.employmentLinkId.present
          ? data.employmentLinkId.value
          : this.employmentLinkId,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      template: data.template.present ? data.template.value : this.template,
      modelVersion: data.modelVersion.present
          ? data.modelVersion.value
          : this.modelVersion,
      revision: data.revision.present ? data.revision.value : this.revision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FaceCredentialRow(')
          ..write('credentialId: $credentialId, ')
          ..write('version: $version, ')
          ..write('personId: $personId, ')
          ..write('employmentLinkId: $employmentLinkId, ')
          ..write('companyId: $companyId, ')
          ..write('displayName: $displayName, ')
          ..write('template: $template, ')
          ..write('modelVersion: $modelVersion, ')
          ..write('revision: $revision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    credentialId,
    version,
    personId,
    employmentLinkId,
    companyId,
    displayName,
    $driftBlobEquality.hash(template),
    modelVersion,
    revision,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FaceCredentialRow &&
          other.credentialId == this.credentialId &&
          other.version == this.version &&
          other.personId == this.personId &&
          other.employmentLinkId == this.employmentLinkId &&
          other.companyId == this.companyId &&
          other.displayName == this.displayName &&
          $driftBlobEquality.equals(other.template, this.template) &&
          other.modelVersion == this.modelVersion &&
          other.revision == this.revision);
}

class FaceRosterTableCompanion extends UpdateCompanion<FaceCredentialRow> {
  final Value<String> credentialId;
  final Value<int> version;
  final Value<String> personId;
  final Value<String> employmentLinkId;
  final Value<String> companyId;
  final Value<String> displayName;
  final Value<Uint8List> template;
  final Value<String> modelVersion;
  final Value<int> revision;
  final Value<int> rowid;
  const FaceRosterTableCompanion({
    this.credentialId = const Value.absent(),
    this.version = const Value.absent(),
    this.personId = const Value.absent(),
    this.employmentLinkId = const Value.absent(),
    this.companyId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.template = const Value.absent(),
    this.modelVersion = const Value.absent(),
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FaceRosterTableCompanion.insert({
    required String credentialId,
    required int version,
    required String personId,
    required String employmentLinkId,
    required String companyId,
    required String displayName,
    required Uint8List template,
    required String modelVersion,
    required int revision,
    this.rowid = const Value.absent(),
  }) : credentialId = Value(credentialId),
       version = Value(version),
       personId = Value(personId),
       employmentLinkId = Value(employmentLinkId),
       companyId = Value(companyId),
       displayName = Value(displayName),
       template = Value(template),
       modelVersion = Value(modelVersion),
       revision = Value(revision);
  static Insertable<FaceCredentialRow> custom({
    Expression<String>? credentialId,
    Expression<int>? version,
    Expression<String>? personId,
    Expression<String>? employmentLinkId,
    Expression<String>? companyId,
    Expression<String>? displayName,
    Expression<Uint8List>? template,
    Expression<String>? modelVersion,
    Expression<int>? revision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (credentialId != null) 'credential_id': credentialId,
      if (version != null) 'version': version,
      if (personId != null) 'person_id': personId,
      if (employmentLinkId != null) 'employment_link_id': employmentLinkId,
      if (companyId != null) 'company_id': companyId,
      if (displayName != null) 'display_name': displayName,
      if (template != null) 'template': template,
      if (modelVersion != null) 'model_version': modelVersion,
      if (revision != null) 'revision': revision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FaceRosterTableCompanion copyWith({
    Value<String>? credentialId,
    Value<int>? version,
    Value<String>? personId,
    Value<String>? employmentLinkId,
    Value<String>? companyId,
    Value<String>? displayName,
    Value<Uint8List>? template,
    Value<String>? modelVersion,
    Value<int>? revision,
    Value<int>? rowid,
  }) {
    return FaceRosterTableCompanion(
      credentialId: credentialId ?? this.credentialId,
      version: version ?? this.version,
      personId: personId ?? this.personId,
      employmentLinkId: employmentLinkId ?? this.employmentLinkId,
      companyId: companyId ?? this.companyId,
      displayName: displayName ?? this.displayName,
      template: template ?? this.template,
      modelVersion: modelVersion ?? this.modelVersion,
      revision: revision ?? this.revision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (credentialId.present) {
      map['credential_id'] = Variable<String>(credentialId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (employmentLinkId.present) {
      map['employment_link_id'] = Variable<String>(employmentLinkId.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (template.present) {
      map['template'] = Variable<Uint8List>(template.value);
    }
    if (modelVersion.present) {
      map['model_version'] = Variable<String>(modelVersion.value);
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
    return (StringBuffer('FaceRosterTableCompanion(')
          ..write('credentialId: $credentialId, ')
          ..write('version: $version, ')
          ..write('personId: $personId, ')
          ..write('employmentLinkId: $employmentLinkId, ')
          ..write('companyId: $companyId, ')
          ..write('displayName: $displayName, ')
          ..write('template: $template, ')
          ..write('modelVersion: $modelVersion, ')
          ..write('revision: $revision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FaceRosterStagingTableTable extends FaceRosterStagingTable
    with TableInfo<$FaceRosterStagingTableTable, FaceRosterStagingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FaceRosterStagingTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _opMeta = const VerificationMeta('op');
  @override
  late final GeneratedColumn<String> op = GeneratedColumn<String>(
    'op',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _credentialIdMeta = const VerificationMeta(
    'credentialId',
  );
  @override
  late final GeneratedColumn<String> credentialId = GeneratedColumn<String>(
    'credential_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _employmentLinkIdMeta = const VerificationMeta(
    'employmentLinkId',
  );
  @override
  late final GeneratedColumn<String> employmentLinkId = GeneratedColumn<String>(
    'employment_link_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _companyIdMeta = const VerificationMeta(
    'companyId',
  );
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
    'company_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _templateMeta = const VerificationMeta(
    'template',
  );
  @override
  late final GeneratedColumn<Uint8List> template = GeneratedColumn<Uint8List>(
    'template',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modelVersionMeta = const VerificationMeta(
    'modelVersion',
  );
  @override
  late final GeneratedColumn<String> modelVersion = GeneratedColumn<String>(
    'model_version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    seq,
    op,
    revision,
    credentialId,
    version,
    personId,
    employmentLinkId,
    companyId,
    displayName,
    template,
    modelVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'face_roster_staging';
  @override
  VerificationContext validateIntegrity(
    Insertable<FaceRosterStagingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    }
    if (data.containsKey('op')) {
      context.handle(_opMeta, op.isAcceptableOrUnknown(data['op']!, _opMeta));
    } else if (isInserting) {
      context.missing(_opMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('credential_id')) {
      context.handle(
        _credentialIdMeta,
        credentialId.isAcceptableOrUnknown(
          data['credential_id']!,
          _credentialIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_credentialIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    }
    if (data.containsKey('employment_link_id')) {
      context.handle(
        _employmentLinkIdMeta,
        employmentLinkId.isAcceptableOrUnknown(
          data['employment_link_id']!,
          _employmentLinkIdMeta,
        ),
      );
    }
    if (data.containsKey('company_id')) {
      context.handle(
        _companyIdMeta,
        companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta),
      );
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('template')) {
      context.handle(
        _templateMeta,
        template.isAcceptableOrUnknown(data['template']!, _templateMeta),
      );
    }
    if (data.containsKey('model_version')) {
      context.handle(
        _modelVersionMeta,
        modelVersion.isAcceptableOrUnknown(
          data['model_version']!,
          _modelVersionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {seq};
  @override
  FaceRosterStagingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FaceRosterStagingRow(
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      op: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      credentialId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}credential_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_id'],
      ),
      employmentLinkId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}employment_link_id'],
      ),
      companyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}company_id'],
      ),
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      ),
      template: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}template'],
      ),
      modelVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_version'],
      ),
    );
  }

  @override
  $FaceRosterStagingTableTable createAlias(String alias) {
    return $FaceRosterStagingTableTable(attachedDatabase, alias);
  }
}

class FaceRosterStagingRow extends DataClass
    implements Insertable<FaceRosterStagingRow> {
  final int seq;

  /// UPSERT ou REVOKE.
  final String op;
  final int revision;
  final String credentialId;
  final int version;
  final String? personId;
  final String? employmentLinkId;
  final String? companyId;
  final String? displayName;
  final Uint8List? template;
  final String? modelVersion;
  const FaceRosterStagingRow({
    required this.seq,
    required this.op,
    required this.revision,
    required this.credentialId,
    required this.version,
    this.personId,
    this.employmentLinkId,
    this.companyId,
    this.displayName,
    this.template,
    this.modelVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['seq'] = Variable<int>(seq);
    map['op'] = Variable<String>(op);
    map['revision'] = Variable<int>(revision);
    map['credential_id'] = Variable<String>(credentialId);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || personId != null) {
      map['person_id'] = Variable<String>(personId);
    }
    if (!nullToAbsent || employmentLinkId != null) {
      map['employment_link_id'] = Variable<String>(employmentLinkId);
    }
    if (!nullToAbsent || companyId != null) {
      map['company_id'] = Variable<String>(companyId);
    }
    if (!nullToAbsent || displayName != null) {
      map['display_name'] = Variable<String>(displayName);
    }
    if (!nullToAbsent || template != null) {
      map['template'] = Variable<Uint8List>(template);
    }
    if (!nullToAbsent || modelVersion != null) {
      map['model_version'] = Variable<String>(modelVersion);
    }
    return map;
  }

  FaceRosterStagingTableCompanion toCompanion(bool nullToAbsent) {
    return FaceRosterStagingTableCompanion(
      seq: Value(seq),
      op: Value(op),
      revision: Value(revision),
      credentialId: Value(credentialId),
      version: Value(version),
      personId: personId == null && nullToAbsent
          ? const Value.absent()
          : Value(personId),
      employmentLinkId: employmentLinkId == null && nullToAbsent
          ? const Value.absent()
          : Value(employmentLinkId),
      companyId: companyId == null && nullToAbsent
          ? const Value.absent()
          : Value(companyId),
      displayName: displayName == null && nullToAbsent
          ? const Value.absent()
          : Value(displayName),
      template: template == null && nullToAbsent
          ? const Value.absent()
          : Value(template),
      modelVersion: modelVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(modelVersion),
    );
  }

  factory FaceRosterStagingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FaceRosterStagingRow(
      seq: serializer.fromJson<int>(json['seq']),
      op: serializer.fromJson<String>(json['op']),
      revision: serializer.fromJson<int>(json['revision']),
      credentialId: serializer.fromJson<String>(json['credentialId']),
      version: serializer.fromJson<int>(json['version']),
      personId: serializer.fromJson<String?>(json['personId']),
      employmentLinkId: serializer.fromJson<String?>(json['employmentLinkId']),
      companyId: serializer.fromJson<String?>(json['companyId']),
      displayName: serializer.fromJson<String?>(json['displayName']),
      template: serializer.fromJson<Uint8List?>(json['template']),
      modelVersion: serializer.fromJson<String?>(json['modelVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'seq': serializer.toJson<int>(seq),
      'op': serializer.toJson<String>(op),
      'revision': serializer.toJson<int>(revision),
      'credentialId': serializer.toJson<String>(credentialId),
      'version': serializer.toJson<int>(version),
      'personId': serializer.toJson<String?>(personId),
      'employmentLinkId': serializer.toJson<String?>(employmentLinkId),
      'companyId': serializer.toJson<String?>(companyId),
      'displayName': serializer.toJson<String?>(displayName),
      'template': serializer.toJson<Uint8List?>(template),
      'modelVersion': serializer.toJson<String?>(modelVersion),
    };
  }

  FaceRosterStagingRow copyWith({
    int? seq,
    String? op,
    int? revision,
    String? credentialId,
    int? version,
    Value<String?> personId = const Value.absent(),
    Value<String?> employmentLinkId = const Value.absent(),
    Value<String?> companyId = const Value.absent(),
    Value<String?> displayName = const Value.absent(),
    Value<Uint8List?> template = const Value.absent(),
    Value<String?> modelVersion = const Value.absent(),
  }) => FaceRosterStagingRow(
    seq: seq ?? this.seq,
    op: op ?? this.op,
    revision: revision ?? this.revision,
    credentialId: credentialId ?? this.credentialId,
    version: version ?? this.version,
    personId: personId.present ? personId.value : this.personId,
    employmentLinkId: employmentLinkId.present
        ? employmentLinkId.value
        : this.employmentLinkId,
    companyId: companyId.present ? companyId.value : this.companyId,
    displayName: displayName.present ? displayName.value : this.displayName,
    template: template.present ? template.value : this.template,
    modelVersion: modelVersion.present ? modelVersion.value : this.modelVersion,
  );
  FaceRosterStagingRow copyWithCompanion(FaceRosterStagingTableCompanion data) {
    return FaceRosterStagingRow(
      seq: data.seq.present ? data.seq.value : this.seq,
      op: data.op.present ? data.op.value : this.op,
      revision: data.revision.present ? data.revision.value : this.revision,
      credentialId: data.credentialId.present
          ? data.credentialId.value
          : this.credentialId,
      version: data.version.present ? data.version.value : this.version,
      personId: data.personId.present ? data.personId.value : this.personId,
      employmentLinkId: data.employmentLinkId.present
          ? data.employmentLinkId.value
          : this.employmentLinkId,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      template: data.template.present ? data.template.value : this.template,
      modelVersion: data.modelVersion.present
          ? data.modelVersion.value
          : this.modelVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FaceRosterStagingRow(')
          ..write('seq: $seq, ')
          ..write('op: $op, ')
          ..write('revision: $revision, ')
          ..write('credentialId: $credentialId, ')
          ..write('version: $version, ')
          ..write('personId: $personId, ')
          ..write('employmentLinkId: $employmentLinkId, ')
          ..write('companyId: $companyId, ')
          ..write('displayName: $displayName, ')
          ..write('template: $template, ')
          ..write('modelVersion: $modelVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    seq,
    op,
    revision,
    credentialId,
    version,
    personId,
    employmentLinkId,
    companyId,
    displayName,
    $driftBlobEquality.hash(template),
    modelVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FaceRosterStagingRow &&
          other.seq == this.seq &&
          other.op == this.op &&
          other.revision == this.revision &&
          other.credentialId == this.credentialId &&
          other.version == this.version &&
          other.personId == this.personId &&
          other.employmentLinkId == this.employmentLinkId &&
          other.companyId == this.companyId &&
          other.displayName == this.displayName &&
          $driftBlobEquality.equals(other.template, this.template) &&
          other.modelVersion == this.modelVersion);
}

class FaceRosterStagingTableCompanion
    extends UpdateCompanion<FaceRosterStagingRow> {
  final Value<int> seq;
  final Value<String> op;
  final Value<int> revision;
  final Value<String> credentialId;
  final Value<int> version;
  final Value<String?> personId;
  final Value<String?> employmentLinkId;
  final Value<String?> companyId;
  final Value<String?> displayName;
  final Value<Uint8List?> template;
  final Value<String?> modelVersion;
  const FaceRosterStagingTableCompanion({
    this.seq = const Value.absent(),
    this.op = const Value.absent(),
    this.revision = const Value.absent(),
    this.credentialId = const Value.absent(),
    this.version = const Value.absent(),
    this.personId = const Value.absent(),
    this.employmentLinkId = const Value.absent(),
    this.companyId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.template = const Value.absent(),
    this.modelVersion = const Value.absent(),
  });
  FaceRosterStagingTableCompanion.insert({
    this.seq = const Value.absent(),
    required String op,
    required int revision,
    required String credentialId,
    required int version,
    this.personId = const Value.absent(),
    this.employmentLinkId = const Value.absent(),
    this.companyId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.template = const Value.absent(),
    this.modelVersion = const Value.absent(),
  }) : op = Value(op),
       revision = Value(revision),
       credentialId = Value(credentialId),
       version = Value(version);
  static Insertable<FaceRosterStagingRow> custom({
    Expression<int>? seq,
    Expression<String>? op,
    Expression<int>? revision,
    Expression<String>? credentialId,
    Expression<int>? version,
    Expression<String>? personId,
    Expression<String>? employmentLinkId,
    Expression<String>? companyId,
    Expression<String>? displayName,
    Expression<Uint8List>? template,
    Expression<String>? modelVersion,
  }) {
    return RawValuesInsertable({
      if (seq != null) 'seq': seq,
      if (op != null) 'op': op,
      if (revision != null) 'revision': revision,
      if (credentialId != null) 'credential_id': credentialId,
      if (version != null) 'version': version,
      if (personId != null) 'person_id': personId,
      if (employmentLinkId != null) 'employment_link_id': employmentLinkId,
      if (companyId != null) 'company_id': companyId,
      if (displayName != null) 'display_name': displayName,
      if (template != null) 'template': template,
      if (modelVersion != null) 'model_version': modelVersion,
    });
  }

  FaceRosterStagingTableCompanion copyWith({
    Value<int>? seq,
    Value<String>? op,
    Value<int>? revision,
    Value<String>? credentialId,
    Value<int>? version,
    Value<String?>? personId,
    Value<String?>? employmentLinkId,
    Value<String?>? companyId,
    Value<String?>? displayName,
    Value<Uint8List?>? template,
    Value<String?>? modelVersion,
  }) {
    return FaceRosterStagingTableCompanion(
      seq: seq ?? this.seq,
      op: op ?? this.op,
      revision: revision ?? this.revision,
      credentialId: credentialId ?? this.credentialId,
      version: version ?? this.version,
      personId: personId ?? this.personId,
      employmentLinkId: employmentLinkId ?? this.employmentLinkId,
      companyId: companyId ?? this.companyId,
      displayName: displayName ?? this.displayName,
      template: template ?? this.template,
      modelVersion: modelVersion ?? this.modelVersion,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (op.present) {
      map['op'] = Variable<String>(op.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (credentialId.present) {
      map['credential_id'] = Variable<String>(credentialId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (employmentLinkId.present) {
      map['employment_link_id'] = Variable<String>(employmentLinkId.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (template.present) {
      map['template'] = Variable<Uint8List>(template.value);
    }
    if (modelVersion.present) {
      map['model_version'] = Variable<String>(modelVersion.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FaceRosterStagingTableCompanion(')
          ..write('seq: $seq, ')
          ..write('op: $op, ')
          ..write('revision: $revision, ')
          ..write('credentialId: $credentialId, ')
          ..write('version: $version, ')
          ..write('personId: $personId, ')
          ..write('employmentLinkId: $employmentLinkId, ')
          ..write('companyId: $companyId, ')
          ..write('displayName: $displayName, ')
          ..write('template: $template, ')
          ..write('modelVersion: $modelVersion')
          ..write(')'))
        .toString();
  }
}

class $FaceRosterStateTableTable extends FaceRosterStateTable
    with TableInfo<$FaceRosterStateTableTable, FaceRosterStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FaceRosterStateTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    check: () => id.equals(1),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _appliedRevisionMeta = const VerificationMeta(
    'appliedRevision',
  );
  @override
  late final GeneratedColumn<int> appliedRevision = GeneratedColumn<int>(
    'applied_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeRevisionMeta = const VerificationMeta(
    'scopeRevision',
  );
  @override
  late final GeneratedColumn<int> scopeRevision = GeneratedColumn<int>(
    'scope_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reportedRevisionMeta = const VerificationMeta(
    'reportedRevision',
  );
  @override
  late final GeneratedColumn<int> reportedRevision = GeneratedColumn<int>(
    'reported_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    appliedRevision,
    scopeRevision,
    reportedRevision,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'face_roster_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<FaceRosterStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('applied_revision')) {
      context.handle(
        _appliedRevisionMeta,
        appliedRevision.isAcceptableOrUnknown(
          data['applied_revision']!,
          _appliedRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_appliedRevisionMeta);
    }
    if (data.containsKey('scope_revision')) {
      context.handle(
        _scopeRevisionMeta,
        scopeRevision.isAcceptableOrUnknown(
          data['scope_revision']!,
          _scopeRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scopeRevisionMeta);
    }
    if (data.containsKey('reported_revision')) {
      context.handle(
        _reportedRevisionMeta,
        reportedRevision.isAcceptableOrUnknown(
          data['reported_revision']!,
          _reportedRevisionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reportedRevisionMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FaceRosterStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FaceRosterStateRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      appliedRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}applied_revision'],
      )!,
      scopeRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scope_revision'],
      )!,
      reportedRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reported_revision'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $FaceRosterStateTableTable createAlias(String alias) {
    return $FaceRosterStateTableTable(attachedDatabase, alias);
  }
}

class FaceRosterStateRow extends DataClass
    implements Insertable<FaceRosterStateRow> {
  final int id;
  final int appliedRevision;
  final int scopeRevision;
  final int reportedRevision;
  final int updatedAtMs;
  const FaceRosterStateRow({
    required this.id,
    required this.appliedRevision,
    required this.scopeRevision,
    required this.reportedRevision,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['applied_revision'] = Variable<int>(appliedRevision);
    map['scope_revision'] = Variable<int>(scopeRevision);
    map['reported_revision'] = Variable<int>(reportedRevision);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  FaceRosterStateTableCompanion toCompanion(bool nullToAbsent) {
    return FaceRosterStateTableCompanion(
      id: Value(id),
      appliedRevision: Value(appliedRevision),
      scopeRevision: Value(scopeRevision),
      reportedRevision: Value(reportedRevision),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory FaceRosterStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FaceRosterStateRow(
      id: serializer.fromJson<int>(json['id']),
      appliedRevision: serializer.fromJson<int>(json['appliedRevision']),
      scopeRevision: serializer.fromJson<int>(json['scopeRevision']),
      reportedRevision: serializer.fromJson<int>(json['reportedRevision']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'appliedRevision': serializer.toJson<int>(appliedRevision),
      'scopeRevision': serializer.toJson<int>(scopeRevision),
      'reportedRevision': serializer.toJson<int>(reportedRevision),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  FaceRosterStateRow copyWith({
    int? id,
    int? appliedRevision,
    int? scopeRevision,
    int? reportedRevision,
    int? updatedAtMs,
  }) => FaceRosterStateRow(
    id: id ?? this.id,
    appliedRevision: appliedRevision ?? this.appliedRevision,
    scopeRevision: scopeRevision ?? this.scopeRevision,
    reportedRevision: reportedRevision ?? this.reportedRevision,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  FaceRosterStateRow copyWithCompanion(FaceRosterStateTableCompanion data) {
    return FaceRosterStateRow(
      id: data.id.present ? data.id.value : this.id,
      appliedRevision: data.appliedRevision.present
          ? data.appliedRevision.value
          : this.appliedRevision,
      scopeRevision: data.scopeRevision.present
          ? data.scopeRevision.value
          : this.scopeRevision,
      reportedRevision: data.reportedRevision.present
          ? data.reportedRevision.value
          : this.reportedRevision,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FaceRosterStateRow(')
          ..write('id: $id, ')
          ..write('appliedRevision: $appliedRevision, ')
          ..write('scopeRevision: $scopeRevision, ')
          ..write('reportedRevision: $reportedRevision, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    appliedRevision,
    scopeRevision,
    reportedRevision,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FaceRosterStateRow &&
          other.id == this.id &&
          other.appliedRevision == this.appliedRevision &&
          other.scopeRevision == this.scopeRevision &&
          other.reportedRevision == this.reportedRevision &&
          other.updatedAtMs == this.updatedAtMs);
}

class FaceRosterStateTableCompanion
    extends UpdateCompanion<FaceRosterStateRow> {
  final Value<int> id;
  final Value<int> appliedRevision;
  final Value<int> scopeRevision;
  final Value<int> reportedRevision;
  final Value<int> updatedAtMs;
  const FaceRosterStateTableCompanion({
    this.id = const Value.absent(),
    this.appliedRevision = const Value.absent(),
    this.scopeRevision = const Value.absent(),
    this.reportedRevision = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
  });
  FaceRosterStateTableCompanion.insert({
    this.id = const Value.absent(),
    required int appliedRevision,
    required int scopeRevision,
    required int reportedRevision,
    required int updatedAtMs,
  }) : appliedRevision = Value(appliedRevision),
       scopeRevision = Value(scopeRevision),
       reportedRevision = Value(reportedRevision),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<FaceRosterStateRow> custom({
    Expression<int>? id,
    Expression<int>? appliedRevision,
    Expression<int>? scopeRevision,
    Expression<int>? reportedRevision,
    Expression<int>? updatedAtMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (appliedRevision != null) 'applied_revision': appliedRevision,
      if (scopeRevision != null) 'scope_revision': scopeRevision,
      if (reportedRevision != null) 'reported_revision': reportedRevision,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
    });
  }

  FaceRosterStateTableCompanion copyWith({
    Value<int>? id,
    Value<int>? appliedRevision,
    Value<int>? scopeRevision,
    Value<int>? reportedRevision,
    Value<int>? updatedAtMs,
  }) {
    return FaceRosterStateTableCompanion(
      id: id ?? this.id,
      appliedRevision: appliedRevision ?? this.appliedRevision,
      scopeRevision: scopeRevision ?? this.scopeRevision,
      reportedRevision: reportedRevision ?? this.reportedRevision,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (appliedRevision.present) {
      map['applied_revision'] = Variable<int>(appliedRevision.value);
    }
    if (scopeRevision.present) {
      map['scope_revision'] = Variable<int>(scopeRevision.value);
    }
    if (reportedRevision.present) {
      map['reported_revision'] = Variable<int>(reportedRevision.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FaceRosterStateTableCompanion(')
          ..write('id: $id, ')
          ..write('appliedRevision: $appliedRevision, ')
          ..write('scopeRevision: $scopeRevision, ')
          ..write('reportedRevision: $reportedRevision, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }
}

class $CodeRosterTableTable extends CodeRosterTable
    with TableInfo<$CodeRosterTableTable, CodeRosterRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CodeRosterTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _codeIdMeta = const VerificationMeta('codeId');
  @override
  late final GeneratedColumn<String> codeId = GeneratedColumn<String>(
    'code_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _employmentLinkIdMeta = const VerificationMeta(
    'employmentLinkId',
  );
  @override
  late final GeneratedColumn<String> employmentLinkId = GeneratedColumn<String>(
    'employment_link_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _companyIdMeta = const VerificationMeta(
    'companyId',
  );
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
    'company_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _saltMeta = const VerificationMeta('salt');
  @override
  late final GeneratedColumn<String> salt = GeneratedColumn<String>(
    'salt',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeSha256Meta = const VerificationMeta(
    'codeSha256',
  );
  @override
  late final GeneratedColumn<String> codeSha256 = GeneratedColumn<String>(
    'code_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    codeId,
    version,
    personId,
    employmentLinkId,
    companyId,
    displayName,
    salt,
    codeSha256,
    revision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'code_roster';
  @override
  VerificationContext validateIntegrity(
    Insertable<CodeRosterRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('code_id')) {
      context.handle(
        _codeIdMeta,
        codeId.isAcceptableOrUnknown(data['code_id']!, _codeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_codeIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    } else if (isInserting) {
      context.missing(_personIdMeta);
    }
    if (data.containsKey('employment_link_id')) {
      context.handle(
        _employmentLinkIdMeta,
        employmentLinkId.isAcceptableOrUnknown(
          data['employment_link_id']!,
          _employmentLinkIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_employmentLinkIdMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(
        _companyIdMeta,
        companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta),
      );
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('salt')) {
      context.handle(
        _saltMeta,
        salt.isAcceptableOrUnknown(data['salt']!, _saltMeta),
      );
    } else if (isInserting) {
      context.missing(_saltMeta);
    }
    if (data.containsKey('code_sha256')) {
      context.handle(
        _codeSha256Meta,
        codeSha256.isAcceptableOrUnknown(data['code_sha256']!, _codeSha256Meta),
      );
    } else if (isInserting) {
      context.missing(_codeSha256Meta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {codeId};
  @override
  CodeRosterRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CodeRosterRow(
      codeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_id'],
      )!,
      employmentLinkId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}employment_link_id'],
      )!,
      companyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}company_id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      salt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}salt'],
      )!,
      codeSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code_sha256'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
    );
  }

  @override
  $CodeRosterTableTable createAlias(String alias) {
    return $CodeRosterTableTable(attachedDatabase, alias);
  }
}

class CodeRosterRow extends DataClass implements Insertable<CodeRosterRow> {
  final String codeId;
  final int version;
  final String personId;
  final String employmentLinkId;
  final String companyId;
  final String displayName;
  final String salt;
  final String codeSha256;
  final int revision;
  const CodeRosterRow({
    required this.codeId,
    required this.version,
    required this.personId,
    required this.employmentLinkId,
    required this.companyId,
    required this.displayName,
    required this.salt,
    required this.codeSha256,
    required this.revision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['code_id'] = Variable<String>(codeId);
    map['version'] = Variable<int>(version);
    map['person_id'] = Variable<String>(personId);
    map['employment_link_id'] = Variable<String>(employmentLinkId);
    map['company_id'] = Variable<String>(companyId);
    map['display_name'] = Variable<String>(displayName);
    map['salt'] = Variable<String>(salt);
    map['code_sha256'] = Variable<String>(codeSha256);
    map['revision'] = Variable<int>(revision);
    return map;
  }

  CodeRosterTableCompanion toCompanion(bool nullToAbsent) {
    return CodeRosterTableCompanion(
      codeId: Value(codeId),
      version: Value(version),
      personId: Value(personId),
      employmentLinkId: Value(employmentLinkId),
      companyId: Value(companyId),
      displayName: Value(displayName),
      salt: Value(salt),
      codeSha256: Value(codeSha256),
      revision: Value(revision),
    );
  }

  factory CodeRosterRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CodeRosterRow(
      codeId: serializer.fromJson<String>(json['codeId']),
      version: serializer.fromJson<int>(json['version']),
      personId: serializer.fromJson<String>(json['personId']),
      employmentLinkId: serializer.fromJson<String>(json['employmentLinkId']),
      companyId: serializer.fromJson<String>(json['companyId']),
      displayName: serializer.fromJson<String>(json['displayName']),
      salt: serializer.fromJson<String>(json['salt']),
      codeSha256: serializer.fromJson<String>(json['codeSha256']),
      revision: serializer.fromJson<int>(json['revision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'codeId': serializer.toJson<String>(codeId),
      'version': serializer.toJson<int>(version),
      'personId': serializer.toJson<String>(personId),
      'employmentLinkId': serializer.toJson<String>(employmentLinkId),
      'companyId': serializer.toJson<String>(companyId),
      'displayName': serializer.toJson<String>(displayName),
      'salt': serializer.toJson<String>(salt),
      'codeSha256': serializer.toJson<String>(codeSha256),
      'revision': serializer.toJson<int>(revision),
    };
  }

  CodeRosterRow copyWith({
    String? codeId,
    int? version,
    String? personId,
    String? employmentLinkId,
    String? companyId,
    String? displayName,
    String? salt,
    String? codeSha256,
    int? revision,
  }) => CodeRosterRow(
    codeId: codeId ?? this.codeId,
    version: version ?? this.version,
    personId: personId ?? this.personId,
    employmentLinkId: employmentLinkId ?? this.employmentLinkId,
    companyId: companyId ?? this.companyId,
    displayName: displayName ?? this.displayName,
    salt: salt ?? this.salt,
    codeSha256: codeSha256 ?? this.codeSha256,
    revision: revision ?? this.revision,
  );
  CodeRosterRow copyWithCompanion(CodeRosterTableCompanion data) {
    return CodeRosterRow(
      codeId: data.codeId.present ? data.codeId.value : this.codeId,
      version: data.version.present ? data.version.value : this.version,
      personId: data.personId.present ? data.personId.value : this.personId,
      employmentLinkId: data.employmentLinkId.present
          ? data.employmentLinkId.value
          : this.employmentLinkId,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      salt: data.salt.present ? data.salt.value : this.salt,
      codeSha256: data.codeSha256.present
          ? data.codeSha256.value
          : this.codeSha256,
      revision: data.revision.present ? data.revision.value : this.revision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CodeRosterRow(')
          ..write('codeId: $codeId, ')
          ..write('version: $version, ')
          ..write('personId: $personId, ')
          ..write('employmentLinkId: $employmentLinkId, ')
          ..write('companyId: $companyId, ')
          ..write('displayName: $displayName, ')
          ..write('salt: $salt, ')
          ..write('codeSha256: $codeSha256, ')
          ..write('revision: $revision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    codeId,
    version,
    personId,
    employmentLinkId,
    companyId,
    displayName,
    salt,
    codeSha256,
    revision,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CodeRosterRow &&
          other.codeId == this.codeId &&
          other.version == this.version &&
          other.personId == this.personId &&
          other.employmentLinkId == this.employmentLinkId &&
          other.companyId == this.companyId &&
          other.displayName == this.displayName &&
          other.salt == this.salt &&
          other.codeSha256 == this.codeSha256 &&
          other.revision == this.revision);
}

class CodeRosterTableCompanion extends UpdateCompanion<CodeRosterRow> {
  final Value<String> codeId;
  final Value<int> version;
  final Value<String> personId;
  final Value<String> employmentLinkId;
  final Value<String> companyId;
  final Value<String> displayName;
  final Value<String> salt;
  final Value<String> codeSha256;
  final Value<int> revision;
  final Value<int> rowid;
  const CodeRosterTableCompanion({
    this.codeId = const Value.absent(),
    this.version = const Value.absent(),
    this.personId = const Value.absent(),
    this.employmentLinkId = const Value.absent(),
    this.companyId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.salt = const Value.absent(),
    this.codeSha256 = const Value.absent(),
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CodeRosterTableCompanion.insert({
    required String codeId,
    required int version,
    required String personId,
    required String employmentLinkId,
    required String companyId,
    required String displayName,
    required String salt,
    required String codeSha256,
    required int revision,
    this.rowid = const Value.absent(),
  }) : codeId = Value(codeId),
       version = Value(version),
       personId = Value(personId),
       employmentLinkId = Value(employmentLinkId),
       companyId = Value(companyId),
       displayName = Value(displayName),
       salt = Value(salt),
       codeSha256 = Value(codeSha256),
       revision = Value(revision);
  static Insertable<CodeRosterRow> custom({
    Expression<String>? codeId,
    Expression<int>? version,
    Expression<String>? personId,
    Expression<String>? employmentLinkId,
    Expression<String>? companyId,
    Expression<String>? displayName,
    Expression<String>? salt,
    Expression<String>? codeSha256,
    Expression<int>? revision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (codeId != null) 'code_id': codeId,
      if (version != null) 'version': version,
      if (personId != null) 'person_id': personId,
      if (employmentLinkId != null) 'employment_link_id': employmentLinkId,
      if (companyId != null) 'company_id': companyId,
      if (displayName != null) 'display_name': displayName,
      if (salt != null) 'salt': salt,
      if (codeSha256 != null) 'code_sha256': codeSha256,
      if (revision != null) 'revision': revision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CodeRosterTableCompanion copyWith({
    Value<String>? codeId,
    Value<int>? version,
    Value<String>? personId,
    Value<String>? employmentLinkId,
    Value<String>? companyId,
    Value<String>? displayName,
    Value<String>? salt,
    Value<String>? codeSha256,
    Value<int>? revision,
    Value<int>? rowid,
  }) {
    return CodeRosterTableCompanion(
      codeId: codeId ?? this.codeId,
      version: version ?? this.version,
      personId: personId ?? this.personId,
      employmentLinkId: employmentLinkId ?? this.employmentLinkId,
      companyId: companyId ?? this.companyId,
      displayName: displayName ?? this.displayName,
      salt: salt ?? this.salt,
      codeSha256: codeSha256 ?? this.codeSha256,
      revision: revision ?? this.revision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (codeId.present) {
      map['code_id'] = Variable<String>(codeId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (employmentLinkId.present) {
      map['employment_link_id'] = Variable<String>(employmentLinkId.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (salt.present) {
      map['salt'] = Variable<String>(salt.value);
    }
    if (codeSha256.present) {
      map['code_sha256'] = Variable<String>(codeSha256.value);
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
    return (StringBuffer('CodeRosterTableCompanion(')
          ..write('codeId: $codeId, ')
          ..write('version: $version, ')
          ..write('personId: $personId, ')
          ..write('employmentLinkId: $employmentLinkId, ')
          ..write('companyId: $companyId, ')
          ..write('displayName: $displayName, ')
          ..write('salt: $salt, ')
          ..write('codeSha256: $codeSha256, ')
          ..write('revision: $revision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CodeRosterStagingTableTable extends CodeRosterStagingTable
    with TableInfo<$CodeRosterStagingTableTable, CodeRosterStagingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CodeRosterStagingTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _opMeta = const VerificationMeta('op');
  @override
  late final GeneratedColumn<String> op = GeneratedColumn<String>(
    'op',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeIdMeta = const VerificationMeta('codeId');
  @override
  late final GeneratedColumn<String> codeId = GeneratedColumn<String>(
    'code_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _employmentLinkIdMeta = const VerificationMeta(
    'employmentLinkId',
  );
  @override
  late final GeneratedColumn<String> employmentLinkId = GeneratedColumn<String>(
    'employment_link_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _companyIdMeta = const VerificationMeta(
    'companyId',
  );
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
    'company_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _saltMeta = const VerificationMeta('salt');
  @override
  late final GeneratedColumn<String> salt = GeneratedColumn<String>(
    'salt',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _codeSha256Meta = const VerificationMeta(
    'codeSha256',
  );
  @override
  late final GeneratedColumn<String> codeSha256 = GeneratedColumn<String>(
    'code_sha256',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    seq,
    op,
    revision,
    codeId,
    version,
    personId,
    employmentLinkId,
    companyId,
    displayName,
    salt,
    codeSha256,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'code_roster_staging';
  @override
  VerificationContext validateIntegrity(
    Insertable<CodeRosterStagingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    }
    if (data.containsKey('op')) {
      context.handle(_opMeta, op.isAcceptableOrUnknown(data['op']!, _opMeta));
    } else if (isInserting) {
      context.missing(_opMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('code_id')) {
      context.handle(
        _codeIdMeta,
        codeId.isAcceptableOrUnknown(data['code_id']!, _codeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_codeIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    }
    if (data.containsKey('employment_link_id')) {
      context.handle(
        _employmentLinkIdMeta,
        employmentLinkId.isAcceptableOrUnknown(
          data['employment_link_id']!,
          _employmentLinkIdMeta,
        ),
      );
    }
    if (data.containsKey('company_id')) {
      context.handle(
        _companyIdMeta,
        companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta),
      );
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('salt')) {
      context.handle(
        _saltMeta,
        salt.isAcceptableOrUnknown(data['salt']!, _saltMeta),
      );
    }
    if (data.containsKey('code_sha256')) {
      context.handle(
        _codeSha256Meta,
        codeSha256.isAcceptableOrUnknown(data['code_sha256']!, _codeSha256Meta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {seq};
  @override
  CodeRosterStagingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CodeRosterStagingRow(
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      op: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      codeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_id'],
      ),
      employmentLinkId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}employment_link_id'],
      ),
      companyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}company_id'],
      ),
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      ),
      salt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}salt'],
      ),
      codeSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code_sha256'],
      ),
    );
  }

  @override
  $CodeRosterStagingTableTable createAlias(String alias) {
    return $CodeRosterStagingTableTable(attachedDatabase, alias);
  }
}

class CodeRosterStagingRow extends DataClass
    implements Insertable<CodeRosterStagingRow> {
  final int seq;

  /// UPSERT ou REVOKE.
  final String op;
  final int revision;
  final String codeId;
  final int version;
  final String? personId;
  final String? employmentLinkId;
  final String? companyId;
  final String? displayName;
  final String? salt;
  final String? codeSha256;
  const CodeRosterStagingRow({
    required this.seq,
    required this.op,
    required this.revision,
    required this.codeId,
    required this.version,
    this.personId,
    this.employmentLinkId,
    this.companyId,
    this.displayName,
    this.salt,
    this.codeSha256,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['seq'] = Variable<int>(seq);
    map['op'] = Variable<String>(op);
    map['revision'] = Variable<int>(revision);
    map['code_id'] = Variable<String>(codeId);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || personId != null) {
      map['person_id'] = Variable<String>(personId);
    }
    if (!nullToAbsent || employmentLinkId != null) {
      map['employment_link_id'] = Variable<String>(employmentLinkId);
    }
    if (!nullToAbsent || companyId != null) {
      map['company_id'] = Variable<String>(companyId);
    }
    if (!nullToAbsent || displayName != null) {
      map['display_name'] = Variable<String>(displayName);
    }
    if (!nullToAbsent || salt != null) {
      map['salt'] = Variable<String>(salt);
    }
    if (!nullToAbsent || codeSha256 != null) {
      map['code_sha256'] = Variable<String>(codeSha256);
    }
    return map;
  }

  CodeRosterStagingTableCompanion toCompanion(bool nullToAbsent) {
    return CodeRosterStagingTableCompanion(
      seq: Value(seq),
      op: Value(op),
      revision: Value(revision),
      codeId: Value(codeId),
      version: Value(version),
      personId: personId == null && nullToAbsent
          ? const Value.absent()
          : Value(personId),
      employmentLinkId: employmentLinkId == null && nullToAbsent
          ? const Value.absent()
          : Value(employmentLinkId),
      companyId: companyId == null && nullToAbsent
          ? const Value.absent()
          : Value(companyId),
      displayName: displayName == null && nullToAbsent
          ? const Value.absent()
          : Value(displayName),
      salt: salt == null && nullToAbsent ? const Value.absent() : Value(salt),
      codeSha256: codeSha256 == null && nullToAbsent
          ? const Value.absent()
          : Value(codeSha256),
    );
  }

  factory CodeRosterStagingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CodeRosterStagingRow(
      seq: serializer.fromJson<int>(json['seq']),
      op: serializer.fromJson<String>(json['op']),
      revision: serializer.fromJson<int>(json['revision']),
      codeId: serializer.fromJson<String>(json['codeId']),
      version: serializer.fromJson<int>(json['version']),
      personId: serializer.fromJson<String?>(json['personId']),
      employmentLinkId: serializer.fromJson<String?>(json['employmentLinkId']),
      companyId: serializer.fromJson<String?>(json['companyId']),
      displayName: serializer.fromJson<String?>(json['displayName']),
      salt: serializer.fromJson<String?>(json['salt']),
      codeSha256: serializer.fromJson<String?>(json['codeSha256']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'seq': serializer.toJson<int>(seq),
      'op': serializer.toJson<String>(op),
      'revision': serializer.toJson<int>(revision),
      'codeId': serializer.toJson<String>(codeId),
      'version': serializer.toJson<int>(version),
      'personId': serializer.toJson<String?>(personId),
      'employmentLinkId': serializer.toJson<String?>(employmentLinkId),
      'companyId': serializer.toJson<String?>(companyId),
      'displayName': serializer.toJson<String?>(displayName),
      'salt': serializer.toJson<String?>(salt),
      'codeSha256': serializer.toJson<String?>(codeSha256),
    };
  }

  CodeRosterStagingRow copyWith({
    int? seq,
    String? op,
    int? revision,
    String? codeId,
    int? version,
    Value<String?> personId = const Value.absent(),
    Value<String?> employmentLinkId = const Value.absent(),
    Value<String?> companyId = const Value.absent(),
    Value<String?> displayName = const Value.absent(),
    Value<String?> salt = const Value.absent(),
    Value<String?> codeSha256 = const Value.absent(),
  }) => CodeRosterStagingRow(
    seq: seq ?? this.seq,
    op: op ?? this.op,
    revision: revision ?? this.revision,
    codeId: codeId ?? this.codeId,
    version: version ?? this.version,
    personId: personId.present ? personId.value : this.personId,
    employmentLinkId: employmentLinkId.present
        ? employmentLinkId.value
        : this.employmentLinkId,
    companyId: companyId.present ? companyId.value : this.companyId,
    displayName: displayName.present ? displayName.value : this.displayName,
    salt: salt.present ? salt.value : this.salt,
    codeSha256: codeSha256.present ? codeSha256.value : this.codeSha256,
  );
  CodeRosterStagingRow copyWithCompanion(CodeRosterStagingTableCompanion data) {
    return CodeRosterStagingRow(
      seq: data.seq.present ? data.seq.value : this.seq,
      op: data.op.present ? data.op.value : this.op,
      revision: data.revision.present ? data.revision.value : this.revision,
      codeId: data.codeId.present ? data.codeId.value : this.codeId,
      version: data.version.present ? data.version.value : this.version,
      personId: data.personId.present ? data.personId.value : this.personId,
      employmentLinkId: data.employmentLinkId.present
          ? data.employmentLinkId.value
          : this.employmentLinkId,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      salt: data.salt.present ? data.salt.value : this.salt,
      codeSha256: data.codeSha256.present
          ? data.codeSha256.value
          : this.codeSha256,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CodeRosterStagingRow(')
          ..write('seq: $seq, ')
          ..write('op: $op, ')
          ..write('revision: $revision, ')
          ..write('codeId: $codeId, ')
          ..write('version: $version, ')
          ..write('personId: $personId, ')
          ..write('employmentLinkId: $employmentLinkId, ')
          ..write('companyId: $companyId, ')
          ..write('displayName: $displayName, ')
          ..write('salt: $salt, ')
          ..write('codeSha256: $codeSha256')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    seq,
    op,
    revision,
    codeId,
    version,
    personId,
    employmentLinkId,
    companyId,
    displayName,
    salt,
    codeSha256,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CodeRosterStagingRow &&
          other.seq == this.seq &&
          other.op == this.op &&
          other.revision == this.revision &&
          other.codeId == this.codeId &&
          other.version == this.version &&
          other.personId == this.personId &&
          other.employmentLinkId == this.employmentLinkId &&
          other.companyId == this.companyId &&
          other.displayName == this.displayName &&
          other.salt == this.salt &&
          other.codeSha256 == this.codeSha256);
}

class CodeRosterStagingTableCompanion
    extends UpdateCompanion<CodeRosterStagingRow> {
  final Value<int> seq;
  final Value<String> op;
  final Value<int> revision;
  final Value<String> codeId;
  final Value<int> version;
  final Value<String?> personId;
  final Value<String?> employmentLinkId;
  final Value<String?> companyId;
  final Value<String?> displayName;
  final Value<String?> salt;
  final Value<String?> codeSha256;
  const CodeRosterStagingTableCompanion({
    this.seq = const Value.absent(),
    this.op = const Value.absent(),
    this.revision = const Value.absent(),
    this.codeId = const Value.absent(),
    this.version = const Value.absent(),
    this.personId = const Value.absent(),
    this.employmentLinkId = const Value.absent(),
    this.companyId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.salt = const Value.absent(),
    this.codeSha256 = const Value.absent(),
  });
  CodeRosterStagingTableCompanion.insert({
    this.seq = const Value.absent(),
    required String op,
    required int revision,
    required String codeId,
    required int version,
    this.personId = const Value.absent(),
    this.employmentLinkId = const Value.absent(),
    this.companyId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.salt = const Value.absent(),
    this.codeSha256 = const Value.absent(),
  }) : op = Value(op),
       revision = Value(revision),
       codeId = Value(codeId),
       version = Value(version);
  static Insertable<CodeRosterStagingRow> custom({
    Expression<int>? seq,
    Expression<String>? op,
    Expression<int>? revision,
    Expression<String>? codeId,
    Expression<int>? version,
    Expression<String>? personId,
    Expression<String>? employmentLinkId,
    Expression<String>? companyId,
    Expression<String>? displayName,
    Expression<String>? salt,
    Expression<String>? codeSha256,
  }) {
    return RawValuesInsertable({
      if (seq != null) 'seq': seq,
      if (op != null) 'op': op,
      if (revision != null) 'revision': revision,
      if (codeId != null) 'code_id': codeId,
      if (version != null) 'version': version,
      if (personId != null) 'person_id': personId,
      if (employmentLinkId != null) 'employment_link_id': employmentLinkId,
      if (companyId != null) 'company_id': companyId,
      if (displayName != null) 'display_name': displayName,
      if (salt != null) 'salt': salt,
      if (codeSha256 != null) 'code_sha256': codeSha256,
    });
  }

  CodeRosterStagingTableCompanion copyWith({
    Value<int>? seq,
    Value<String>? op,
    Value<int>? revision,
    Value<String>? codeId,
    Value<int>? version,
    Value<String?>? personId,
    Value<String?>? employmentLinkId,
    Value<String?>? companyId,
    Value<String?>? displayName,
    Value<String?>? salt,
    Value<String?>? codeSha256,
  }) {
    return CodeRosterStagingTableCompanion(
      seq: seq ?? this.seq,
      op: op ?? this.op,
      revision: revision ?? this.revision,
      codeId: codeId ?? this.codeId,
      version: version ?? this.version,
      personId: personId ?? this.personId,
      employmentLinkId: employmentLinkId ?? this.employmentLinkId,
      companyId: companyId ?? this.companyId,
      displayName: displayName ?? this.displayName,
      salt: salt ?? this.salt,
      codeSha256: codeSha256 ?? this.codeSha256,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (op.present) {
      map['op'] = Variable<String>(op.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (codeId.present) {
      map['code_id'] = Variable<String>(codeId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (employmentLinkId.present) {
      map['employment_link_id'] = Variable<String>(employmentLinkId.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (salt.present) {
      map['salt'] = Variable<String>(salt.value);
    }
    if (codeSha256.present) {
      map['code_sha256'] = Variable<String>(codeSha256.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CodeRosterStagingTableCompanion(')
          ..write('seq: $seq, ')
          ..write('op: $op, ')
          ..write('revision: $revision, ')
          ..write('codeId: $codeId, ')
          ..write('version: $version, ')
          ..write('personId: $personId, ')
          ..write('employmentLinkId: $employmentLinkId, ')
          ..write('companyId: $companyId, ')
          ..write('displayName: $displayName, ')
          ..write('salt: $salt, ')
          ..write('codeSha256: $codeSha256')
          ..write(')'))
        .toString();
  }
}

class $PendingPhotosTableTable extends PendingPhotosTable
    with TableInfo<$PendingPhotosTableTable, PendingPhotoRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingPhotosTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<String> eventId = GeneratedColumn<String>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES punch_events (event_id)',
    ),
  );
  static const VerificationMeta _jpegMeta = const VerificationMeta('jpeg');
  @override
  late final GeneratedColumn<Uint8List> jpeg = GeneratedColumn<Uint8List>(
    'jpeg',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [eventId, jpeg, sha256, createdAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingPhotoRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('jpeg')) {
      context.handle(
        _jpegMeta,
        jpeg.isAcceptableOrUnknown(data['jpeg']!, _jpegMeta),
      );
    } else if (isInserting) {
      context.missing(_jpegMeta);
    }
    if (data.containsKey('sha256')) {
      context.handle(
        _sha256Meta,
        sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta),
      );
    } else if (isInserting) {
      context.missing(_sha256Meta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {eventId};
  @override
  PendingPhotoRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingPhotoRow(
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_id'],
      )!,
      jpeg: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}jpeg'],
      )!,
      sha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  $PendingPhotosTableTable createAlias(String alias) {
    return $PendingPhotosTableTable(attachedDatabase, alias);
  }
}

class PendingPhotoRow extends DataClass implements Insertable<PendingPhotoRow> {
  final String eventId;
  final Uint8List jpeg;
  final String sha256;
  final int createdAtMs;
  const PendingPhotoRow({
    required this.eventId,
    required this.jpeg,
    required this.sha256,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['event_id'] = Variable<String>(eventId);
    map['jpeg'] = Variable<Uint8List>(jpeg);
    map['sha256'] = Variable<String>(sha256);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  PendingPhotosTableCompanion toCompanion(bool nullToAbsent) {
    return PendingPhotosTableCompanion(
      eventId: Value(eventId),
      jpeg: Value(jpeg),
      sha256: Value(sha256),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory PendingPhotoRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingPhotoRow(
      eventId: serializer.fromJson<String>(json['eventId']),
      jpeg: serializer.fromJson<Uint8List>(json['jpeg']),
      sha256: serializer.fromJson<String>(json['sha256']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'eventId': serializer.toJson<String>(eventId),
      'jpeg': serializer.toJson<Uint8List>(jpeg),
      'sha256': serializer.toJson<String>(sha256),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
    };
  }

  PendingPhotoRow copyWith({
    String? eventId,
    Uint8List? jpeg,
    String? sha256,
    int? createdAtMs,
  }) => PendingPhotoRow(
    eventId: eventId ?? this.eventId,
    jpeg: jpeg ?? this.jpeg,
    sha256: sha256 ?? this.sha256,
    createdAtMs: createdAtMs ?? this.createdAtMs,
  );
  PendingPhotoRow copyWithCompanion(PendingPhotosTableCompanion data) {
    return PendingPhotoRow(
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      jpeg: data.jpeg.present ? data.jpeg.value : this.jpeg,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingPhotoRow(')
          ..write('eventId: $eventId, ')
          ..write('jpeg: $jpeg, ')
          ..write('sha256: $sha256, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(eventId, $driftBlobEquality.hash(jpeg), sha256, createdAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingPhotoRow &&
          other.eventId == this.eventId &&
          $driftBlobEquality.equals(other.jpeg, this.jpeg) &&
          other.sha256 == this.sha256 &&
          other.createdAtMs == this.createdAtMs);
}

class PendingPhotosTableCompanion extends UpdateCompanion<PendingPhotoRow> {
  final Value<String> eventId;
  final Value<Uint8List> jpeg;
  final Value<String> sha256;
  final Value<int> createdAtMs;
  final Value<int> rowid;
  const PendingPhotosTableCompanion({
    this.eventId = const Value.absent(),
    this.jpeg = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingPhotosTableCompanion.insert({
    required String eventId,
    required Uint8List jpeg,
    required String sha256,
    required int createdAtMs,
    this.rowid = const Value.absent(),
  }) : eventId = Value(eventId),
       jpeg = Value(jpeg),
       sha256 = Value(sha256),
       createdAtMs = Value(createdAtMs);
  static Insertable<PendingPhotoRow> custom({
    Expression<String>? eventId,
    Expression<Uint8List>? jpeg,
    Expression<String>? sha256,
    Expression<int>? createdAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (eventId != null) 'event_id': eventId,
      if (jpeg != null) 'jpeg': jpeg,
      if (sha256 != null) 'sha256': sha256,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingPhotosTableCompanion copyWith({
    Value<String>? eventId,
    Value<Uint8List>? jpeg,
    Value<String>? sha256,
    Value<int>? createdAtMs,
    Value<int>? rowid,
  }) {
    return PendingPhotosTableCompanion(
      eventId: eventId ?? this.eventId,
      jpeg: jpeg ?? this.jpeg,
      sha256: sha256 ?? this.sha256,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (eventId.present) {
      map['event_id'] = Variable<String>(eventId.value);
    }
    if (jpeg.present) {
      map['jpeg'] = Variable<Uint8List>(jpeg.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingPhotosTableCompanion(')
          ..write('eventId: $eventId, ')
          ..write('jpeg: $jpeg, ')
          ..write('sha256: $sha256, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DeviceProvisioningTableTable deviceProvisioningTable =
      $DeviceProvisioningTableTable(this);
  late final $DeviceSequenceTableTable deviceSequenceTable =
      $DeviceSequenceTableTable(this);
  late final $PunchEventsTableTable punchEventsTable = $PunchEventsTableTable(
    this,
  );
  late final $EventSyncTableTable eventSyncTable = $EventSyncTableTable(this);
  late final $IncidentsTableTable incidentsTable = $IncidentsTableTable(this);
  late final $ClockReferenceTableTable clockReferenceTable =
      $ClockReferenceTableTable(this);
  late final $FaceRosterTableTable faceRosterTable = $FaceRosterTableTable(
    this,
  );
  late final $FaceRosterStagingTableTable faceRosterStagingTable =
      $FaceRosterStagingTableTable(this);
  late final $FaceRosterStateTableTable faceRosterStateTable =
      $FaceRosterStateTableTable(this);
  late final $CodeRosterTableTable codeRosterTable = $CodeRosterTableTable(
    this,
  );
  late final $CodeRosterStagingTableTable codeRosterStagingTable =
      $CodeRosterStagingTableTable(this);
  late final $PendingPhotosTableTable pendingPhotosTable =
      $PendingPhotosTableTable(this);
  late final Index eventSyncDue = Index(
    'event_sync_due',
    'CREATE INDEX event_sync_due ON event_sync (state, next_attempt_at_ms)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    deviceProvisioningTable,
    deviceSequenceTable,
    punchEventsTable,
    eventSyncTable,
    incidentsTable,
    clockReferenceTable,
    faceRosterTable,
    faceRosterStagingTable,
    faceRosterStateTable,
    codeRosterTable,
    codeRosterStagingTable,
    pendingPhotosTable,
    eventSyncDue,
  ];
}

typedef $$DeviceProvisioningTableTableCreateCompanionBuilder =
    DeviceProvisioningTableCompanion Function({
      Value<int> id,
      required String tenantId,
      required String deviceId,
      required String establishmentId,
      required String companyIdsJson,
      required int scopeRevision,
      required String status,
      required int contractVersion,
      required int updatedAtMs,
    });
typedef $$DeviceProvisioningTableTableUpdateCompanionBuilder =
    DeviceProvisioningTableCompanion Function({
      Value<int> id,
      Value<String> tenantId,
      Value<String> deviceId,
      Value<String> establishmentId,
      Value<String> companyIdsJson,
      Value<int> scopeRevision,
      Value<String> status,
      Value<int> contractVersion,
      Value<int> updatedAtMs,
    });

class $$DeviceProvisioningTableTableFilterComposer
    extends Composer<_$AppDatabase, $DeviceProvisioningTableTable> {
  $$DeviceProvisioningTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tenantId => $composableBuilder(
    column: $table.tenantId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get establishmentId => $composableBuilder(
    column: $table.establishmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get companyIdsJson => $composableBuilder(
    column: $table.companyIdsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scopeRevision => $composableBuilder(
    column: $table.scopeRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contractVersion => $composableBuilder(
    column: $table.contractVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DeviceProvisioningTableTableOrderingComposer
    extends Composer<_$AppDatabase, $DeviceProvisioningTableTable> {
  $$DeviceProvisioningTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tenantId => $composableBuilder(
    column: $table.tenantId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get establishmentId => $composableBuilder(
    column: $table.establishmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get companyIdsJson => $composableBuilder(
    column: $table.companyIdsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scopeRevision => $composableBuilder(
    column: $table.scopeRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contractVersion => $composableBuilder(
    column: $table.contractVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeviceProvisioningTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $DeviceProvisioningTableTable> {
  $$DeviceProvisioningTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get establishmentId => $composableBuilder(
    column: $table.establishmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get companyIdsJson => $composableBuilder(
    column: $table.companyIdsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get scopeRevision => $composableBuilder(
    column: $table.scopeRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get contractVersion => $composableBuilder(
    column: $table.contractVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $$DeviceProvisioningTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DeviceProvisioningTableTable,
          ProvisioningRow,
          $$DeviceProvisioningTableTableFilterComposer,
          $$DeviceProvisioningTableTableOrderingComposer,
          $$DeviceProvisioningTableTableAnnotationComposer,
          $$DeviceProvisioningTableTableCreateCompanionBuilder,
          $$DeviceProvisioningTableTableUpdateCompanionBuilder,
          (
            ProvisioningRow,
            BaseReferences<
              _$AppDatabase,
              $DeviceProvisioningTableTable,
              ProvisioningRow
            >,
          ),
          ProvisioningRow,
          PrefetchHooks Function()
        > {
  $$DeviceProvisioningTableTableTableManager(
    _$AppDatabase db,
    $DeviceProvisioningTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeviceProvisioningTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$DeviceProvisioningTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$DeviceProvisioningTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> tenantId = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String> establishmentId = const Value.absent(),
                Value<String> companyIdsJson = const Value.absent(),
                Value<int> scopeRevision = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> contractVersion = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
              }) => DeviceProvisioningTableCompanion(
                id: id,
                tenantId: tenantId,
                deviceId: deviceId,
                establishmentId: establishmentId,
                companyIdsJson: companyIdsJson,
                scopeRevision: scopeRevision,
                status: status,
                contractVersion: contractVersion,
                updatedAtMs: updatedAtMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String tenantId,
                required String deviceId,
                required String establishmentId,
                required String companyIdsJson,
                required int scopeRevision,
                required String status,
                required int contractVersion,
                required int updatedAtMs,
              }) => DeviceProvisioningTableCompanion.insert(
                id: id,
                tenantId: tenantId,
                deviceId: deviceId,
                establishmentId: establishmentId,
                companyIdsJson: companyIdsJson,
                scopeRevision: scopeRevision,
                status: status,
                contractVersion: contractVersion,
                updatedAtMs: updatedAtMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DeviceProvisioningTableTable, ProvisioningRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $DeviceProvisioningTableTable,
                    ProvisioningRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeviceProvisioningTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DeviceProvisioningTableTable,
      ProvisioningRow,
      $$DeviceProvisioningTableTableFilterComposer,
      $$DeviceProvisioningTableTableOrderingComposer,
      $$DeviceProvisioningTableTableAnnotationComposer,
      $$DeviceProvisioningTableTableCreateCompanionBuilder,
      $$DeviceProvisioningTableTableUpdateCompanionBuilder,
      (
        ProvisioningRow,
        BaseReferences<
          _$AppDatabase,
          $DeviceProvisioningTableTable,
          ProvisioningRow
        >,
      ),
      ProvisioningRow,
      PrefetchHooks Function()
    >;
typedef $$DeviceSequenceTableTableCreateCompanionBuilder =
    DeviceSequenceTableCompanion Function({
      Value<int> id,
      required int nextValue,
    });
typedef $$DeviceSequenceTableTableUpdateCompanionBuilder =
    DeviceSequenceTableCompanion Function({
      Value<int> id,
      Value<int> nextValue,
    });

class $$DeviceSequenceTableTableFilterComposer
    extends Composer<_$AppDatabase, $DeviceSequenceTableTable> {
  $$DeviceSequenceTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextValue => $composableBuilder(
    column: $table.nextValue,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DeviceSequenceTableTableOrderingComposer
    extends Composer<_$AppDatabase, $DeviceSequenceTableTable> {
  $$DeviceSequenceTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextValue => $composableBuilder(
    column: $table.nextValue,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeviceSequenceTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $DeviceSequenceTableTable> {
  $$DeviceSequenceTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get nextValue =>
      $composableBuilder(column: $table.nextValue, builder: (column) => column);
}

class $$DeviceSequenceTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DeviceSequenceTableTable,
          SequenceRow,
          $$DeviceSequenceTableTableFilterComposer,
          $$DeviceSequenceTableTableOrderingComposer,
          $$DeviceSequenceTableTableAnnotationComposer,
          $$DeviceSequenceTableTableCreateCompanionBuilder,
          $$DeviceSequenceTableTableUpdateCompanionBuilder,
          (
            SequenceRow,
            BaseReferences<
              _$AppDatabase,
              $DeviceSequenceTableTable,
              SequenceRow
            >,
          ),
          SequenceRow,
          PrefetchHooks Function()
        > {
  $$DeviceSequenceTableTableTableManager(
    _$AppDatabase db,
    $DeviceSequenceTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeviceSequenceTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeviceSequenceTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$DeviceSequenceTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> nextValue = const Value.absent(),
          }) => DeviceSequenceTableCompanion(id: id, nextValue: nextValue),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int nextValue,
              }) => DeviceSequenceTableCompanion.insert(
                id: id,
                nextValue: nextValue,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DeviceSequenceTableTable, SequenceRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DeviceSequenceTableTable,
                    SequenceRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeviceSequenceTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DeviceSequenceTableTable,
      SequenceRow,
      $$DeviceSequenceTableTableFilterComposer,
      $$DeviceSequenceTableTableOrderingComposer,
      $$DeviceSequenceTableTableAnnotationComposer,
      $$DeviceSequenceTableTableCreateCompanionBuilder,
      $$DeviceSequenceTableTableUpdateCompanionBuilder,
      (
        SequenceRow,
        BaseReferences<_$AppDatabase, $DeviceSequenceTableTable, SequenceRow>,
      ),
      SequenceRow,
      PrefetchHooks Function()
    >;
typedef $$PunchEventsTableTableCreateCompanionBuilder =
    PunchEventsTableCompanion Function({
      required String eventId,
      required int deviceSequence,
      required String tenantId,
      required String companyId,
      required String deviceId,
      required String personId,
      required int occurredAtUtcMs,
      required String clockQuality,
      required String sourceType,
      required int contractVersion,
      required String canonicalPayload,
      required String payloadSha256,
      Value<String?> prevEventSha256,
      required int recordedAtMs,
      Value<int> rowid,
    });
typedef $$PunchEventsTableTableUpdateCompanionBuilder =
    PunchEventsTableCompanion Function({
      Value<String> eventId,
      Value<int> deviceSequence,
      Value<String> tenantId,
      Value<String> companyId,
      Value<String> deviceId,
      Value<String> personId,
      Value<int> occurredAtUtcMs,
      Value<String> clockQuality,
      Value<String> sourceType,
      Value<int> contractVersion,
      Value<String> canonicalPayload,
      Value<String> payloadSha256,
      Value<String?> prevEventSha256,
      Value<int> recordedAtMs,
      Value<int> rowid,
    });

final class $$PunchEventsTableTableReferences
    extends
        BaseReferences<_$AppDatabase, $PunchEventsTableTable, PunchEventRow> {
  $$PunchEventsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$EventSyncTableTable, List<EventSyncRow>>
  _eventSyncTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.eventSyncTable,
    aliasName: 'punch_events__event_id__event_sync__event_id',
  );

  $$EventSyncTableTableProcessedTableManager get eventSyncTableRefs {
    final manager = $$EventSyncTableTableTableManager($_db, $_db.eventSyncTable)
        .filter(
          (f) => f.eventId.eventId.sqlEquals($_itemColumn<String>('event_id')!),
        );

    final cache = $_typedResult.readTableOrNull(_eventSyncTableRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PendingPhotosTableTable, List<PendingPhotoRow>>
  _pendingPhotosTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.pendingPhotosTable,
        aliasName: 'punch_events__event_id__pending_photos__event_id',
      );

  $$PendingPhotosTableTableProcessedTableManager get pendingPhotosTableRefs {
    final manager =
        $$PendingPhotosTableTableTableManager(
          $_db,
          $_db.pendingPhotosTable,
        ).filter(
          (f) => f.eventId.eventId.sqlEquals($_itemColumn<String>('event_id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _pendingPhotosTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PunchEventsTableTableFilterComposer
    extends Composer<_$AppDatabase, $PunchEventsTableTable> {
  $$PunchEventsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deviceSequence => $composableBuilder(
    column: $table.deviceSequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tenantId => $composableBuilder(
    column: $table.tenantId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get companyId => $composableBuilder(
    column: $table.companyId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get occurredAtUtcMs => $composableBuilder(
    column: $table.occurredAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clockQuality => $composableBuilder(
    column: $table.clockQuality,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contractVersion => $composableBuilder(
    column: $table.contractVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get canonicalPayload => $composableBuilder(
    column: $table.canonicalPayload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadSha256 => $composableBuilder(
    column: $table.payloadSha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prevEventSha256 => $composableBuilder(
    column: $table.prevEventSha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> eventSyncTableRefs(
    Expression<bool> Function($$EventSyncTableTableFilterComposer f) f,
  ) {
    final $$EventSyncTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.eventSyncTable,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EventSyncTableTableFilterComposer(
            $db: $db,
            $table: $db.eventSyncTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> pendingPhotosTableRefs(
    Expression<bool> Function($$PendingPhotosTableTableFilterComposer f) f,
  ) {
    final $$PendingPhotosTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.pendingPhotosTable,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PendingPhotosTableTableFilterComposer(
            $db: $db,
            $table: $db.pendingPhotosTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PunchEventsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $PunchEventsTableTable> {
  $$PunchEventsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deviceSequence => $composableBuilder(
    column: $table.deviceSequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tenantId => $composableBuilder(
    column: $table.tenantId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get companyId => $composableBuilder(
    column: $table.companyId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get occurredAtUtcMs => $composableBuilder(
    column: $table.occurredAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clockQuality => $composableBuilder(
    column: $table.clockQuality,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contractVersion => $composableBuilder(
    column: $table.contractVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get canonicalPayload => $composableBuilder(
    column: $table.canonicalPayload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadSha256 => $composableBuilder(
    column: $table.payloadSha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prevEventSha256 => $composableBuilder(
    column: $table.prevEventSha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PunchEventsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $PunchEventsTableTable> {
  $$PunchEventsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<int> get deviceSequence => $composableBuilder(
    column: $table.deviceSequence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get personId =>
      $composableBuilder(column: $table.personId, builder: (column) => column);

  GeneratedColumn<int> get occurredAtUtcMs => $composableBuilder(
    column: $table.occurredAtUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get clockQuality => $composableBuilder(
    column: $table.clockQuality,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get contractVersion => $composableBuilder(
    column: $table.contractVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get canonicalPayload => $composableBuilder(
    column: $table.canonicalPayload,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadSha256 => $composableBuilder(
    column: $table.payloadSha256,
    builder: (column) => column,
  );

  GeneratedColumn<String> get prevEventSha256 => $composableBuilder(
    column: $table.prevEventSha256,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => column,
  );

  Expression<T> eventSyncTableRefs<T extends Object>(
    Expression<T> Function($$EventSyncTableTableAnnotationComposer a) f,
  ) {
    final $$EventSyncTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.eventSyncTable,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EventSyncTableTableAnnotationComposer(
            $db: $db,
            $table: $db.eventSyncTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> pendingPhotosTableRefs<T extends Object>(
    Expression<T> Function($$PendingPhotosTableTableAnnotationComposer a) f,
  ) {
    final $$PendingPhotosTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.eventId,
          referencedTable: $db.pendingPhotosTable,
          getReferencedColumn: (t) => t.eventId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$PendingPhotosTableTableAnnotationComposer(
                $db: $db,
                $table: $db.pendingPhotosTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$PunchEventsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PunchEventsTableTable,
          PunchEventRow,
          $$PunchEventsTableTableFilterComposer,
          $$PunchEventsTableTableOrderingComposer,
          $$PunchEventsTableTableAnnotationComposer,
          $$PunchEventsTableTableCreateCompanionBuilder,
          $$PunchEventsTableTableUpdateCompanionBuilder,
          (PunchEventRow, $$PunchEventsTableTableReferences),
          PunchEventRow,
          PrefetchHooks Function({
            bool eventSyncTableRefs,
            bool pendingPhotosTableRefs,
          })
        > {
  $$PunchEventsTableTableTableManager(
    _$AppDatabase db,
    $PunchEventsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PunchEventsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PunchEventsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PunchEventsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> eventId = const Value.absent(),
                Value<int> deviceSequence = const Value.absent(),
                Value<String> tenantId = const Value.absent(),
                Value<String> companyId = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String> personId = const Value.absent(),
                Value<int> occurredAtUtcMs = const Value.absent(),
                Value<String> clockQuality = const Value.absent(),
                Value<String> sourceType = const Value.absent(),
                Value<int> contractVersion = const Value.absent(),
                Value<String> canonicalPayload = const Value.absent(),
                Value<String> payloadSha256 = const Value.absent(),
                Value<String?> prevEventSha256 = const Value.absent(),
                Value<int> recordedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PunchEventsTableCompanion(
                eventId: eventId,
                deviceSequence: deviceSequence,
                tenantId: tenantId,
                companyId: companyId,
                deviceId: deviceId,
                personId: personId,
                occurredAtUtcMs: occurredAtUtcMs,
                clockQuality: clockQuality,
                sourceType: sourceType,
                contractVersion: contractVersion,
                canonicalPayload: canonicalPayload,
                payloadSha256: payloadSha256,
                prevEventSha256: prevEventSha256,
                recordedAtMs: recordedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String eventId,
                required int deviceSequence,
                required String tenantId,
                required String companyId,
                required String deviceId,
                required String personId,
                required int occurredAtUtcMs,
                required String clockQuality,
                required String sourceType,
                required int contractVersion,
                required String canonicalPayload,
                required String payloadSha256,
                Value<String?> prevEventSha256 = const Value.absent(),
                required int recordedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => PunchEventsTableCompanion.insert(
                eventId: eventId,
                deviceSequence: deviceSequence,
                tenantId: tenantId,
                companyId: companyId,
                deviceId: deviceId,
                personId: personId,
                occurredAtUtcMs: occurredAtUtcMs,
                clockQuality: clockQuality,
                sourceType: sourceType,
                contractVersion: contractVersion,
                canonicalPayload: canonicalPayload,
                payloadSha256: payloadSha256,
                prevEventSha256: prevEventSha256,
                recordedAtMs: recordedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PunchEventsTableTable, PunchEventRow>(table),
                  $$PunchEventsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({eventSyncTableRefs = false, pendingPhotosTableRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (eventSyncTableRefs) db.eventSyncTable,
                    if (pendingPhotosTableRefs) db.pendingPhotosTable,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (eventSyncTableRefs)
                        await $_getPrefetchedDataByColumns<
                          PunchEventRow,
                          $PunchEventsTableTable,
                          EventSyncRow,
                          $EventSyncTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$PunchEventsTableTableReferences
                              ._eventSyncTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PunchEventsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).eventSyncTableRefs,
                          currentColumn: 'event_id',
                          referencedColumn: 'event_id',
                          typedResults: items,
                        ),
                      if (pendingPhotosTableRefs)
                        await $_getPrefetchedDataByColumns<
                          PunchEventRow,
                          $PunchEventsTableTable,
                          PendingPhotoRow,
                          $PendingPhotosTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$PunchEventsTableTableReferences
                              ._pendingPhotosTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PunchEventsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).pendingPhotosTableRefs,
                          currentColumn: 'event_id',
                          referencedColumn: 'event_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PunchEventsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PunchEventsTableTable,
      PunchEventRow,
      $$PunchEventsTableTableFilterComposer,
      $$PunchEventsTableTableOrderingComposer,
      $$PunchEventsTableTableAnnotationComposer,
      $$PunchEventsTableTableCreateCompanionBuilder,
      $$PunchEventsTableTableUpdateCompanionBuilder,
      (PunchEventRow, $$PunchEventsTableTableReferences),
      PunchEventRow,
      PrefetchHooks Function({
        bool eventSyncTableRefs,
        bool pendingPhotosTableRefs,
      })
    >;
typedef $$EventSyncTableTableCreateCompanionBuilder =
    EventSyncTableCompanion Function({
      required String eventId,
      required String state,
      Value<int> attempts,
      required int nextAttemptAtMs,
      Value<int?> leaseUntilMs,
      Value<String?> lastErrorCode,
      Value<int?> lastErrorAtMs,
      Value<String?> serverStatus,
      Value<int?> ackedAtMs,
      required int updatedAtMs,
      Value<int> rowid,
    });
typedef $$EventSyncTableTableUpdateCompanionBuilder =
    EventSyncTableCompanion Function({
      Value<String> eventId,
      Value<String> state,
      Value<int> attempts,
      Value<int> nextAttemptAtMs,
      Value<int?> leaseUntilMs,
      Value<String?> lastErrorCode,
      Value<int?> lastErrorAtMs,
      Value<String?> serverStatus,
      Value<int?> ackedAtMs,
      Value<int> updatedAtMs,
      Value<int> rowid,
    });

final class $$EventSyncTableTableReferences
    extends BaseReferences<_$AppDatabase, $EventSyncTableTable, EventSyncRow> {
  $$EventSyncTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PunchEventsTableTable _eventIdTable(_$AppDatabase db) => db
      .punchEventsTable
      .createAlias('event_sync__event_id__punch_events__event_id');

  $$PunchEventsTableTableProcessedTableManager get eventId {
    final $_column = $_itemColumn<String>('event_id')!;

    final manager = $$PunchEventsTableTableTableManager(
      $_db,
      $_db.punchEventsTable,
    ).filter((f) => f.eventId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_eventIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$EventSyncTableTableFilterComposer
    extends Composer<_$AppDatabase, $EventSyncTableTable> {
  $$EventSyncTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextAttemptAtMs => $composableBuilder(
    column: $table.nextAttemptAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get leaseUntilMs => $composableBuilder(
    column: $table.leaseUntilMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastErrorAtMs => $composableBuilder(
    column: $table.lastErrorAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverStatus => $composableBuilder(
    column: $table.serverStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ackedAtMs => $composableBuilder(
    column: $table.ackedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $$PunchEventsTableTableFilterComposer get eventId {
    final $$PunchEventsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.punchEventsTable,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PunchEventsTableTableFilterComposer(
            $db: $db,
            $table: $db.punchEventsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EventSyncTableTableOrderingComposer
    extends Composer<_$AppDatabase, $EventSyncTableTable> {
  $$EventSyncTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextAttemptAtMs => $composableBuilder(
    column: $table.nextAttemptAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get leaseUntilMs => $composableBuilder(
    column: $table.leaseUntilMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastErrorAtMs => $composableBuilder(
    column: $table.lastErrorAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverStatus => $composableBuilder(
    column: $table.serverStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ackedAtMs => $composableBuilder(
    column: $table.ackedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$PunchEventsTableTableOrderingComposer get eventId {
    final $$PunchEventsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.punchEventsTable,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PunchEventsTableTableOrderingComposer(
            $db: $db,
            $table: $db.punchEventsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EventSyncTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventSyncTableTable> {
  $$EventSyncTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<int> get nextAttemptAtMs => $composableBuilder(
    column: $table.nextAttemptAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get leaseUntilMs => $composableBuilder(
    column: $table.leaseUntilMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastErrorAtMs => $composableBuilder(
    column: $table.lastErrorAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serverStatus => $composableBuilder(
    column: $table.serverStatus,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ackedAtMs =>
      $composableBuilder(column: $table.ackedAtMs, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  $$PunchEventsTableTableAnnotationComposer get eventId {
    final $$PunchEventsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.punchEventsTable,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PunchEventsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.punchEventsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EventSyncTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EventSyncTableTable,
          EventSyncRow,
          $$EventSyncTableTableFilterComposer,
          $$EventSyncTableTableOrderingComposer,
          $$EventSyncTableTableAnnotationComposer,
          $$EventSyncTableTableCreateCompanionBuilder,
          $$EventSyncTableTableUpdateCompanionBuilder,
          (EventSyncRow, $$EventSyncTableTableReferences),
          EventSyncRow,
          PrefetchHooks Function({bool eventId})
        > {
  $$EventSyncTableTableTableManager(
    _$AppDatabase db,
    $EventSyncTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventSyncTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventSyncTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventSyncTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> eventId = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<int> nextAttemptAtMs = const Value.absent(),
                Value<int?> leaseUntilMs = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<int?> lastErrorAtMs = const Value.absent(),
                Value<String?> serverStatus = const Value.absent(),
                Value<int?> ackedAtMs = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EventSyncTableCompanion(
                eventId: eventId,
                state: state,
                attempts: attempts,
                nextAttemptAtMs: nextAttemptAtMs,
                leaseUntilMs: leaseUntilMs,
                lastErrorCode: lastErrorCode,
                lastErrorAtMs: lastErrorAtMs,
                serverStatus: serverStatus,
                ackedAtMs: ackedAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String eventId,
                required String state,
                Value<int> attempts = const Value.absent(),
                required int nextAttemptAtMs,
                Value<int?> leaseUntilMs = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<int?> lastErrorAtMs = const Value.absent(),
                Value<String?> serverStatus = const Value.absent(),
                Value<int?> ackedAtMs = const Value.absent(),
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => EventSyncTableCompanion.insert(
                eventId: eventId,
                state: state,
                attempts: attempts,
                nextAttemptAtMs: nextAttemptAtMs,
                leaseUntilMs: leaseUntilMs,
                lastErrorCode: lastErrorCode,
                lastErrorAtMs: lastErrorAtMs,
                serverStatus: serverStatus,
                ackedAtMs: ackedAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EventSyncTableTable, EventSyncRow>(table),
                  $$EventSyncTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({eventId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (eventId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.eventId,
                        referencedTable: $$EventSyncTableTableReferences
                            ._eventIdTable(db),
                        referencedColumn: $$EventSyncTableTableReferences
                            ._eventIdTable(db)
                            .eventId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$EventSyncTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EventSyncTableTable,
      EventSyncRow,
      $$EventSyncTableTableFilterComposer,
      $$EventSyncTableTableOrderingComposer,
      $$EventSyncTableTableAnnotationComposer,
      $$EventSyncTableTableCreateCompanionBuilder,
      $$EventSyncTableTableUpdateCompanionBuilder,
      (EventSyncRow, $$EventSyncTableTableReferences),
      EventSyncRow,
      PrefetchHooks Function({bool eventId})
    >;
typedef $$IncidentsTableTableCreateCompanionBuilder =
    IncidentsTableCompanion Function({
      Value<int> id,
      required String code,
      required int occurredAtMs,
      Value<String?> detail,
    });
typedef $$IncidentsTableTableUpdateCompanionBuilder =
    IncidentsTableCompanion Function({
      Value<int> id,
      Value<String> code,
      Value<int> occurredAtMs,
      Value<String?> detail,
    });

class $$IncidentsTableTableFilterComposer
    extends Composer<_$AppDatabase, $IncidentsTableTable> {
  $$IncidentsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get occurredAtMs => $composableBuilder(
    column: $table.occurredAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IncidentsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $IncidentsTableTable> {
  $$IncidentsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get occurredAtMs => $composableBuilder(
    column: $table.occurredAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IncidentsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $IncidentsTableTable> {
  $$IncidentsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<int> get occurredAtMs => $composableBuilder(
    column: $table.occurredAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get detail =>
      $composableBuilder(column: $table.detail, builder: (column) => column);
}

class $$IncidentsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $IncidentsTableTable,
          IncidentRow,
          $$IncidentsTableTableFilterComposer,
          $$IncidentsTableTableOrderingComposer,
          $$IncidentsTableTableAnnotationComposer,
          $$IncidentsTableTableCreateCompanionBuilder,
          $$IncidentsTableTableUpdateCompanionBuilder,
          (
            IncidentRow,
            BaseReferences<_$AppDatabase, $IncidentsTableTable, IncidentRow>,
          ),
          IncidentRow,
          PrefetchHooks Function()
        > {
  $$IncidentsTableTableTableManager(
    _$AppDatabase db,
    $IncidentsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IncidentsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IncidentsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IncidentsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<int> occurredAtMs = const Value.absent(),
                Value<String?> detail = const Value.absent(),
              }) => IncidentsTableCompanion(
                id: id,
                code: code,
                occurredAtMs: occurredAtMs,
                detail: detail,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String code,
                required int occurredAtMs,
                Value<String?> detail = const Value.absent(),
              }) => IncidentsTableCompanion.insert(
                id: id,
                code: code,
                occurredAtMs: occurredAtMs,
                detail: detail,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IncidentsTableTable, IncidentRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $IncidentsTableTable,
                    IncidentRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IncidentsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $IncidentsTableTable,
      IncidentRow,
      $$IncidentsTableTableFilterComposer,
      $$IncidentsTableTableOrderingComposer,
      $$IncidentsTableTableAnnotationComposer,
      $$IncidentsTableTableCreateCompanionBuilder,
      $$IncidentsTableTableUpdateCompanionBuilder,
      (
        IncidentRow,
        BaseReferences<_$AppDatabase, $IncidentsTableTable, IncidentRow>,
      ),
      IncidentRow,
      PrefetchHooks Function()
    >;
typedef $$ClockReferenceTableTableCreateCompanionBuilder =
    ClockReferenceTableCompanion Function({
      Value<int> id,
      required int trustedUtcMs,
      required int monotonicMs,
      required int bootCount,
      required int recordedAtMs,
    });
typedef $$ClockReferenceTableTableUpdateCompanionBuilder =
    ClockReferenceTableCompanion Function({
      Value<int> id,
      Value<int> trustedUtcMs,
      Value<int> monotonicMs,
      Value<int> bootCount,
      Value<int> recordedAtMs,
    });

class $$ClockReferenceTableTableFilterComposer
    extends Composer<_$AppDatabase, $ClockReferenceTableTable> {
  $$ClockReferenceTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trustedUtcMs => $composableBuilder(
    column: $table.trustedUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monotonicMs => $composableBuilder(
    column: $table.monotonicMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bootCount => $composableBuilder(
    column: $table.bootCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ClockReferenceTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ClockReferenceTableTable> {
  $$ClockReferenceTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trustedUtcMs => $composableBuilder(
    column: $table.trustedUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monotonicMs => $composableBuilder(
    column: $table.monotonicMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bootCount => $composableBuilder(
    column: $table.bootCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ClockReferenceTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ClockReferenceTableTable> {
  $$ClockReferenceTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get trustedUtcMs => $composableBuilder(
    column: $table.trustedUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get monotonicMs => $composableBuilder(
    column: $table.monotonicMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bootCount =>
      $composableBuilder(column: $table.bootCount, builder: (column) => column);

  GeneratedColumn<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => column,
  );
}

class $$ClockReferenceTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ClockReferenceTableTable,
          ClockReferenceRow,
          $$ClockReferenceTableTableFilterComposer,
          $$ClockReferenceTableTableOrderingComposer,
          $$ClockReferenceTableTableAnnotationComposer,
          $$ClockReferenceTableTableCreateCompanionBuilder,
          $$ClockReferenceTableTableUpdateCompanionBuilder,
          (
            ClockReferenceRow,
            BaseReferences<
              _$AppDatabase,
              $ClockReferenceTableTable,
              ClockReferenceRow
            >,
          ),
          ClockReferenceRow,
          PrefetchHooks Function()
        > {
  $$ClockReferenceTableTableTableManager(
    _$AppDatabase db,
    $ClockReferenceTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClockReferenceTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClockReferenceTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ClockReferenceTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> trustedUtcMs = const Value.absent(),
                Value<int> monotonicMs = const Value.absent(),
                Value<int> bootCount = const Value.absent(),
                Value<int> recordedAtMs = const Value.absent(),
              }) => ClockReferenceTableCompanion(
                id: id,
                trustedUtcMs: trustedUtcMs,
                monotonicMs: monotonicMs,
                bootCount: bootCount,
                recordedAtMs: recordedAtMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int trustedUtcMs,
                required int monotonicMs,
                required int bootCount,
                required int recordedAtMs,
              }) => ClockReferenceTableCompanion.insert(
                id: id,
                trustedUtcMs: trustedUtcMs,
                monotonicMs: monotonicMs,
                bootCount: bootCount,
                recordedAtMs: recordedAtMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ClockReferenceTableTable, ClockReferenceRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $ClockReferenceTableTable,
                    ClockReferenceRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ClockReferenceTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ClockReferenceTableTable,
      ClockReferenceRow,
      $$ClockReferenceTableTableFilterComposer,
      $$ClockReferenceTableTableOrderingComposer,
      $$ClockReferenceTableTableAnnotationComposer,
      $$ClockReferenceTableTableCreateCompanionBuilder,
      $$ClockReferenceTableTableUpdateCompanionBuilder,
      (
        ClockReferenceRow,
        BaseReferences<
          _$AppDatabase,
          $ClockReferenceTableTable,
          ClockReferenceRow
        >,
      ),
      ClockReferenceRow,
      PrefetchHooks Function()
    >;
typedef $$FaceRosterTableTableCreateCompanionBuilder =
    FaceRosterTableCompanion Function({
      required String credentialId,
      required int version,
      required String personId,
      required String employmentLinkId,
      required String companyId,
      required String displayName,
      required Uint8List template,
      required String modelVersion,
      required int revision,
      Value<int> rowid,
    });
typedef $$FaceRosterTableTableUpdateCompanionBuilder =
    FaceRosterTableCompanion Function({
      Value<String> credentialId,
      Value<int> version,
      Value<String> personId,
      Value<String> employmentLinkId,
      Value<String> companyId,
      Value<String> displayName,
      Value<Uint8List> template,
      Value<String> modelVersion,
      Value<int> revision,
      Value<int> rowid,
    });

class $$FaceRosterTableTableFilterComposer
    extends Composer<_$AppDatabase, $FaceRosterTableTable> {
  $$FaceRosterTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get credentialId => $composableBuilder(
    column: $table.credentialId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get employmentLinkId => $composableBuilder(
    column: $table.employmentLinkId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get companyId => $composableBuilder(
    column: $table.companyId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get template => $composableBuilder(
    column: $table.template,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelVersion => $composableBuilder(
    column: $table.modelVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FaceRosterTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FaceRosterTableTable> {
  $$FaceRosterTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get credentialId => $composableBuilder(
    column: $table.credentialId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get employmentLinkId => $composableBuilder(
    column: $table.employmentLinkId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get companyId => $composableBuilder(
    column: $table.companyId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get template => $composableBuilder(
    column: $table.template,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelVersion => $composableBuilder(
    column: $table.modelVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FaceRosterTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FaceRosterTableTable> {
  $$FaceRosterTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get credentialId => $composableBuilder(
    column: $table.credentialId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get personId =>
      $composableBuilder(column: $table.personId, builder: (column) => column);

  GeneratedColumn<String> get employmentLinkId => $composableBuilder(
    column: $table.employmentLinkId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get template =>
      $composableBuilder(column: $table.template, builder: (column) => column);

  GeneratedColumn<String> get modelVersion => $composableBuilder(
    column: $table.modelVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);
}

class $$FaceRosterTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FaceRosterTableTable,
          FaceCredentialRow,
          $$FaceRosterTableTableFilterComposer,
          $$FaceRosterTableTableOrderingComposer,
          $$FaceRosterTableTableAnnotationComposer,
          $$FaceRosterTableTableCreateCompanionBuilder,
          $$FaceRosterTableTableUpdateCompanionBuilder,
          (
            FaceCredentialRow,
            BaseReferences<
              _$AppDatabase,
              $FaceRosterTableTable,
              FaceCredentialRow
            >,
          ),
          FaceCredentialRow,
          PrefetchHooks Function()
        > {
  $$FaceRosterTableTableTableManager(
    _$AppDatabase db,
    $FaceRosterTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FaceRosterTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FaceRosterTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FaceRosterTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> credentialId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> personId = const Value.absent(),
                Value<String> employmentLinkId = const Value.absent(),
                Value<String> companyId = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<Uint8List> template = const Value.absent(),
                Value<String> modelVersion = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FaceRosterTableCompanion(
                credentialId: credentialId,
                version: version,
                personId: personId,
                employmentLinkId: employmentLinkId,
                companyId: companyId,
                displayName: displayName,
                template: template,
                modelVersion: modelVersion,
                revision: revision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String credentialId,
                required int version,
                required String personId,
                required String employmentLinkId,
                required String companyId,
                required String displayName,
                required Uint8List template,
                required String modelVersion,
                required int revision,
                Value<int> rowid = const Value.absent(),
              }) => FaceRosterTableCompanion.insert(
                credentialId: credentialId,
                version: version,
                personId: personId,
                employmentLinkId: employmentLinkId,
                companyId: companyId,
                displayName: displayName,
                template: template,
                modelVersion: modelVersion,
                revision: revision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FaceRosterTableTable, FaceCredentialRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $FaceRosterTableTable,
                    FaceCredentialRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FaceRosterTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FaceRosterTableTable,
      FaceCredentialRow,
      $$FaceRosterTableTableFilterComposer,
      $$FaceRosterTableTableOrderingComposer,
      $$FaceRosterTableTableAnnotationComposer,
      $$FaceRosterTableTableCreateCompanionBuilder,
      $$FaceRosterTableTableUpdateCompanionBuilder,
      (
        FaceCredentialRow,
        BaseReferences<_$AppDatabase, $FaceRosterTableTable, FaceCredentialRow>,
      ),
      FaceCredentialRow,
      PrefetchHooks Function()
    >;
typedef $$FaceRosterStagingTableTableCreateCompanionBuilder =
    FaceRosterStagingTableCompanion Function({
      Value<int> seq,
      required String op,
      required int revision,
      required String credentialId,
      required int version,
      Value<String?> personId,
      Value<String?> employmentLinkId,
      Value<String?> companyId,
      Value<String?> displayName,
      Value<Uint8List?> template,
      Value<String?> modelVersion,
    });
typedef $$FaceRosterStagingTableTableUpdateCompanionBuilder =
    FaceRosterStagingTableCompanion Function({
      Value<int> seq,
      Value<String> op,
      Value<int> revision,
      Value<String> credentialId,
      Value<int> version,
      Value<String?> personId,
      Value<String?> employmentLinkId,
      Value<String?> companyId,
      Value<String?> displayName,
      Value<Uint8List?> template,
      Value<String?> modelVersion,
    });

class $$FaceRosterStagingTableTableFilterComposer
    extends Composer<_$AppDatabase, $FaceRosterStagingTableTable> {
  $$FaceRosterStagingTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get op => $composableBuilder(
    column: $table.op,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get credentialId => $composableBuilder(
    column: $table.credentialId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get employmentLinkId => $composableBuilder(
    column: $table.employmentLinkId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get companyId => $composableBuilder(
    column: $table.companyId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get template => $composableBuilder(
    column: $table.template,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelVersion => $composableBuilder(
    column: $table.modelVersion,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FaceRosterStagingTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FaceRosterStagingTableTable> {
  $$FaceRosterStagingTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get op => $composableBuilder(
    column: $table.op,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get credentialId => $composableBuilder(
    column: $table.credentialId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get employmentLinkId => $composableBuilder(
    column: $table.employmentLinkId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get companyId => $composableBuilder(
    column: $table.companyId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get template => $composableBuilder(
    column: $table.template,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelVersion => $composableBuilder(
    column: $table.modelVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FaceRosterStagingTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FaceRosterStagingTableTable> {
  $$FaceRosterStagingTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get op =>
      $composableBuilder(column: $table.op, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get credentialId => $composableBuilder(
    column: $table.credentialId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get personId =>
      $composableBuilder(column: $table.personId, builder: (column) => column);

  GeneratedColumn<String> get employmentLinkId => $composableBuilder(
    column: $table.employmentLinkId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get template =>
      $composableBuilder(column: $table.template, builder: (column) => column);

  GeneratedColumn<String> get modelVersion => $composableBuilder(
    column: $table.modelVersion,
    builder: (column) => column,
  );
}

class $$FaceRosterStagingTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FaceRosterStagingTableTable,
          FaceRosterStagingRow,
          $$FaceRosterStagingTableTableFilterComposer,
          $$FaceRosterStagingTableTableOrderingComposer,
          $$FaceRosterStagingTableTableAnnotationComposer,
          $$FaceRosterStagingTableTableCreateCompanionBuilder,
          $$FaceRosterStagingTableTableUpdateCompanionBuilder,
          (
            FaceRosterStagingRow,
            BaseReferences<
              _$AppDatabase,
              $FaceRosterStagingTableTable,
              FaceRosterStagingRow
            >,
          ),
          FaceRosterStagingRow,
          PrefetchHooks Function()
        > {
  $$FaceRosterStagingTableTableTableManager(
    _$AppDatabase db,
    $FaceRosterStagingTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FaceRosterStagingTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$FaceRosterStagingTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$FaceRosterStagingTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                Value<String> op = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String> credentialId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String?> personId = const Value.absent(),
                Value<String?> employmentLinkId = const Value.absent(),
                Value<String?> companyId = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<Uint8List?> template = const Value.absent(),
                Value<String?> modelVersion = const Value.absent(),
              }) => FaceRosterStagingTableCompanion(
                seq: seq,
                op: op,
                revision: revision,
                credentialId: credentialId,
                version: version,
                personId: personId,
                employmentLinkId: employmentLinkId,
                companyId: companyId,
                displayName: displayName,
                template: template,
                modelVersion: modelVersion,
              ),
          createCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                required String op,
                required int revision,
                required String credentialId,
                required int version,
                Value<String?> personId = const Value.absent(),
                Value<String?> employmentLinkId = const Value.absent(),
                Value<String?> companyId = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<Uint8List?> template = const Value.absent(),
                Value<String?> modelVersion = const Value.absent(),
              }) => FaceRosterStagingTableCompanion.insert(
                seq: seq,
                op: op,
                revision: revision,
                credentialId: credentialId,
                version: version,
                personId: personId,
                employmentLinkId: employmentLinkId,
                companyId: companyId,
                displayName: displayName,
                template: template,
                modelVersion: modelVersion,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $FaceRosterStagingTableTable,
                    FaceRosterStagingRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $FaceRosterStagingTableTable,
                    FaceRosterStagingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FaceRosterStagingTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FaceRosterStagingTableTable,
      FaceRosterStagingRow,
      $$FaceRosterStagingTableTableFilterComposer,
      $$FaceRosterStagingTableTableOrderingComposer,
      $$FaceRosterStagingTableTableAnnotationComposer,
      $$FaceRosterStagingTableTableCreateCompanionBuilder,
      $$FaceRosterStagingTableTableUpdateCompanionBuilder,
      (
        FaceRosterStagingRow,
        BaseReferences<
          _$AppDatabase,
          $FaceRosterStagingTableTable,
          FaceRosterStagingRow
        >,
      ),
      FaceRosterStagingRow,
      PrefetchHooks Function()
    >;
typedef $$FaceRosterStateTableTableCreateCompanionBuilder =
    FaceRosterStateTableCompanion Function({
      Value<int> id,
      required int appliedRevision,
      required int scopeRevision,
      required int reportedRevision,
      required int updatedAtMs,
    });
typedef $$FaceRosterStateTableTableUpdateCompanionBuilder =
    FaceRosterStateTableCompanion Function({
      Value<int> id,
      Value<int> appliedRevision,
      Value<int> scopeRevision,
      Value<int> reportedRevision,
      Value<int> updatedAtMs,
    });

class $$FaceRosterStateTableTableFilterComposer
    extends Composer<_$AppDatabase, $FaceRosterStateTableTable> {
  $$FaceRosterStateTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get appliedRevision => $composableBuilder(
    column: $table.appliedRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scopeRevision => $composableBuilder(
    column: $table.scopeRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reportedRevision => $composableBuilder(
    column: $table.reportedRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FaceRosterStateTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FaceRosterStateTableTable> {
  $$FaceRosterStateTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get appliedRevision => $composableBuilder(
    column: $table.appliedRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scopeRevision => $composableBuilder(
    column: $table.scopeRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reportedRevision => $composableBuilder(
    column: $table.reportedRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FaceRosterStateTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FaceRosterStateTableTable> {
  $$FaceRosterStateTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get appliedRevision => $composableBuilder(
    column: $table.appliedRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get scopeRevision => $composableBuilder(
    column: $table.scopeRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reportedRevision => $composableBuilder(
    column: $table.reportedRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $$FaceRosterStateTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FaceRosterStateTableTable,
          FaceRosterStateRow,
          $$FaceRosterStateTableTableFilterComposer,
          $$FaceRosterStateTableTableOrderingComposer,
          $$FaceRosterStateTableTableAnnotationComposer,
          $$FaceRosterStateTableTableCreateCompanionBuilder,
          $$FaceRosterStateTableTableUpdateCompanionBuilder,
          (
            FaceRosterStateRow,
            BaseReferences<
              _$AppDatabase,
              $FaceRosterStateTableTable,
              FaceRosterStateRow
            >,
          ),
          FaceRosterStateRow,
          PrefetchHooks Function()
        > {
  $$FaceRosterStateTableTableTableManager(
    _$AppDatabase db,
    $FaceRosterStateTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FaceRosterStateTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FaceRosterStateTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$FaceRosterStateTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> appliedRevision = const Value.absent(),
                Value<int> scopeRevision = const Value.absent(),
                Value<int> reportedRevision = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
              }) => FaceRosterStateTableCompanion(
                id: id,
                appliedRevision: appliedRevision,
                scopeRevision: scopeRevision,
                reportedRevision: reportedRevision,
                updatedAtMs: updatedAtMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int appliedRevision,
                required int scopeRevision,
                required int reportedRevision,
                required int updatedAtMs,
              }) => FaceRosterStateTableCompanion.insert(
                id: id,
                appliedRevision: appliedRevision,
                scopeRevision: scopeRevision,
                reportedRevision: reportedRevision,
                updatedAtMs: updatedAtMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FaceRosterStateTableTable, FaceRosterStateRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $FaceRosterStateTableTable,
                    FaceRosterStateRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FaceRosterStateTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FaceRosterStateTableTable,
      FaceRosterStateRow,
      $$FaceRosterStateTableTableFilterComposer,
      $$FaceRosterStateTableTableOrderingComposer,
      $$FaceRosterStateTableTableAnnotationComposer,
      $$FaceRosterStateTableTableCreateCompanionBuilder,
      $$FaceRosterStateTableTableUpdateCompanionBuilder,
      (
        FaceRosterStateRow,
        BaseReferences<
          _$AppDatabase,
          $FaceRosterStateTableTable,
          FaceRosterStateRow
        >,
      ),
      FaceRosterStateRow,
      PrefetchHooks Function()
    >;
typedef $$CodeRosterTableTableCreateCompanionBuilder =
    CodeRosterTableCompanion Function({
      required String codeId,
      required int version,
      required String personId,
      required String employmentLinkId,
      required String companyId,
      required String displayName,
      required String salt,
      required String codeSha256,
      required int revision,
      Value<int> rowid,
    });
typedef $$CodeRosterTableTableUpdateCompanionBuilder =
    CodeRosterTableCompanion Function({
      Value<String> codeId,
      Value<int> version,
      Value<String> personId,
      Value<String> employmentLinkId,
      Value<String> companyId,
      Value<String> displayName,
      Value<String> salt,
      Value<String> codeSha256,
      Value<int> revision,
      Value<int> rowid,
    });

class $$CodeRosterTableTableFilterComposer
    extends Composer<_$AppDatabase, $CodeRosterTableTable> {
  $$CodeRosterTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get codeId => $composableBuilder(
    column: $table.codeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get employmentLinkId => $composableBuilder(
    column: $table.employmentLinkId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get companyId => $composableBuilder(
    column: $table.companyId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get salt => $composableBuilder(
    column: $table.salt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get codeSha256 => $composableBuilder(
    column: $table.codeSha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CodeRosterTableTableOrderingComposer
    extends Composer<_$AppDatabase, $CodeRosterTableTable> {
  $$CodeRosterTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get codeId => $composableBuilder(
    column: $table.codeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get employmentLinkId => $composableBuilder(
    column: $table.employmentLinkId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get companyId => $composableBuilder(
    column: $table.companyId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get salt => $composableBuilder(
    column: $table.salt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get codeSha256 => $composableBuilder(
    column: $table.codeSha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CodeRosterTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $CodeRosterTableTable> {
  $$CodeRosterTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get codeId =>
      $composableBuilder(column: $table.codeId, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get personId =>
      $composableBuilder(column: $table.personId, builder: (column) => column);

  GeneratedColumn<String> get employmentLinkId => $composableBuilder(
    column: $table.employmentLinkId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get salt =>
      $composableBuilder(column: $table.salt, builder: (column) => column);

  GeneratedColumn<String> get codeSha256 => $composableBuilder(
    column: $table.codeSha256,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);
}

class $$CodeRosterTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CodeRosterTableTable,
          CodeRosterRow,
          $$CodeRosterTableTableFilterComposer,
          $$CodeRosterTableTableOrderingComposer,
          $$CodeRosterTableTableAnnotationComposer,
          $$CodeRosterTableTableCreateCompanionBuilder,
          $$CodeRosterTableTableUpdateCompanionBuilder,
          (
            CodeRosterRow,
            BaseReferences<_$AppDatabase, $CodeRosterTableTable, CodeRosterRow>,
          ),
          CodeRosterRow,
          PrefetchHooks Function()
        > {
  $$CodeRosterTableTableTableManager(
    _$AppDatabase db,
    $CodeRosterTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CodeRosterTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CodeRosterTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CodeRosterTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> codeId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> personId = const Value.absent(),
                Value<String> employmentLinkId = const Value.absent(),
                Value<String> companyId = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> salt = const Value.absent(),
                Value<String> codeSha256 = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CodeRosterTableCompanion(
                codeId: codeId,
                version: version,
                personId: personId,
                employmentLinkId: employmentLinkId,
                companyId: companyId,
                displayName: displayName,
                salt: salt,
                codeSha256: codeSha256,
                revision: revision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String codeId,
                required int version,
                required String personId,
                required String employmentLinkId,
                required String companyId,
                required String displayName,
                required String salt,
                required String codeSha256,
                required int revision,
                Value<int> rowid = const Value.absent(),
              }) => CodeRosterTableCompanion.insert(
                codeId: codeId,
                version: version,
                personId: personId,
                employmentLinkId: employmentLinkId,
                companyId: companyId,
                displayName: displayName,
                salt: salt,
                codeSha256: codeSha256,
                revision: revision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CodeRosterTableTable, CodeRosterRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CodeRosterTableTable,
                    CodeRosterRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CodeRosterTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CodeRosterTableTable,
      CodeRosterRow,
      $$CodeRosterTableTableFilterComposer,
      $$CodeRosterTableTableOrderingComposer,
      $$CodeRosterTableTableAnnotationComposer,
      $$CodeRosterTableTableCreateCompanionBuilder,
      $$CodeRosterTableTableUpdateCompanionBuilder,
      (
        CodeRosterRow,
        BaseReferences<_$AppDatabase, $CodeRosterTableTable, CodeRosterRow>,
      ),
      CodeRosterRow,
      PrefetchHooks Function()
    >;
typedef $$CodeRosterStagingTableTableCreateCompanionBuilder =
    CodeRosterStagingTableCompanion Function({
      Value<int> seq,
      required String op,
      required int revision,
      required String codeId,
      required int version,
      Value<String?> personId,
      Value<String?> employmentLinkId,
      Value<String?> companyId,
      Value<String?> displayName,
      Value<String?> salt,
      Value<String?> codeSha256,
    });
typedef $$CodeRosterStagingTableTableUpdateCompanionBuilder =
    CodeRosterStagingTableCompanion Function({
      Value<int> seq,
      Value<String> op,
      Value<int> revision,
      Value<String> codeId,
      Value<int> version,
      Value<String?> personId,
      Value<String?> employmentLinkId,
      Value<String?> companyId,
      Value<String?> displayName,
      Value<String?> salt,
      Value<String?> codeSha256,
    });

class $$CodeRosterStagingTableTableFilterComposer
    extends Composer<_$AppDatabase, $CodeRosterStagingTableTable> {
  $$CodeRosterStagingTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get op => $composableBuilder(
    column: $table.op,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get codeId => $composableBuilder(
    column: $table.codeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get employmentLinkId => $composableBuilder(
    column: $table.employmentLinkId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get companyId => $composableBuilder(
    column: $table.companyId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get salt => $composableBuilder(
    column: $table.salt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get codeSha256 => $composableBuilder(
    column: $table.codeSha256,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CodeRosterStagingTableTableOrderingComposer
    extends Composer<_$AppDatabase, $CodeRosterStagingTableTable> {
  $$CodeRosterStagingTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get op => $composableBuilder(
    column: $table.op,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get codeId => $composableBuilder(
    column: $table.codeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get employmentLinkId => $composableBuilder(
    column: $table.employmentLinkId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get companyId => $composableBuilder(
    column: $table.companyId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get salt => $composableBuilder(
    column: $table.salt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get codeSha256 => $composableBuilder(
    column: $table.codeSha256,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CodeRosterStagingTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $CodeRosterStagingTableTable> {
  $$CodeRosterStagingTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get op =>
      $composableBuilder(column: $table.op, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get codeId =>
      $composableBuilder(column: $table.codeId, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get personId =>
      $composableBuilder(column: $table.personId, builder: (column) => column);

  GeneratedColumn<String> get employmentLinkId => $composableBuilder(
    column: $table.employmentLinkId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get salt =>
      $composableBuilder(column: $table.salt, builder: (column) => column);

  GeneratedColumn<String> get codeSha256 => $composableBuilder(
    column: $table.codeSha256,
    builder: (column) => column,
  );
}

class $$CodeRosterStagingTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CodeRosterStagingTableTable,
          CodeRosterStagingRow,
          $$CodeRosterStagingTableTableFilterComposer,
          $$CodeRosterStagingTableTableOrderingComposer,
          $$CodeRosterStagingTableTableAnnotationComposer,
          $$CodeRosterStagingTableTableCreateCompanionBuilder,
          $$CodeRosterStagingTableTableUpdateCompanionBuilder,
          (
            CodeRosterStagingRow,
            BaseReferences<
              _$AppDatabase,
              $CodeRosterStagingTableTable,
              CodeRosterStagingRow
            >,
          ),
          CodeRosterStagingRow,
          PrefetchHooks Function()
        > {
  $$CodeRosterStagingTableTableTableManager(
    _$AppDatabase db,
    $CodeRosterStagingTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CodeRosterStagingTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CodeRosterStagingTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CodeRosterStagingTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                Value<String> op = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String> codeId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String?> personId = const Value.absent(),
                Value<String?> employmentLinkId = const Value.absent(),
                Value<String?> companyId = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<String?> salt = const Value.absent(),
                Value<String?> codeSha256 = const Value.absent(),
              }) => CodeRosterStagingTableCompanion(
                seq: seq,
                op: op,
                revision: revision,
                codeId: codeId,
                version: version,
                personId: personId,
                employmentLinkId: employmentLinkId,
                companyId: companyId,
                displayName: displayName,
                salt: salt,
                codeSha256: codeSha256,
              ),
          createCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                required String op,
                required int revision,
                required String codeId,
                required int version,
                Value<String?> personId = const Value.absent(),
                Value<String?> employmentLinkId = const Value.absent(),
                Value<String?> companyId = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<String?> salt = const Value.absent(),
                Value<String?> codeSha256 = const Value.absent(),
              }) => CodeRosterStagingTableCompanion.insert(
                seq: seq,
                op: op,
                revision: revision,
                codeId: codeId,
                version: version,
                personId: personId,
                employmentLinkId: employmentLinkId,
                companyId: companyId,
                displayName: displayName,
                salt: salt,
                codeSha256: codeSha256,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CodeRosterStagingTableTable,
                    CodeRosterStagingRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CodeRosterStagingTableTable,
                    CodeRosterStagingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CodeRosterStagingTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CodeRosterStagingTableTable,
      CodeRosterStagingRow,
      $$CodeRosterStagingTableTableFilterComposer,
      $$CodeRosterStagingTableTableOrderingComposer,
      $$CodeRosterStagingTableTableAnnotationComposer,
      $$CodeRosterStagingTableTableCreateCompanionBuilder,
      $$CodeRosterStagingTableTableUpdateCompanionBuilder,
      (
        CodeRosterStagingRow,
        BaseReferences<
          _$AppDatabase,
          $CodeRosterStagingTableTable,
          CodeRosterStagingRow
        >,
      ),
      CodeRosterStagingRow,
      PrefetchHooks Function()
    >;
typedef $$PendingPhotosTableTableCreateCompanionBuilder =
    PendingPhotosTableCompanion Function({
      required String eventId,
      required Uint8List jpeg,
      required String sha256,
      required int createdAtMs,
      Value<int> rowid,
    });
typedef $$PendingPhotosTableTableUpdateCompanionBuilder =
    PendingPhotosTableCompanion Function({
      Value<String> eventId,
      Value<Uint8List> jpeg,
      Value<String> sha256,
      Value<int> createdAtMs,
      Value<int> rowid,
    });

final class $$PendingPhotosTableTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $PendingPhotosTableTable,
          PendingPhotoRow
        > {
  $$PendingPhotosTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PunchEventsTableTable _eventIdTable(_$AppDatabase db) => db
      .punchEventsTable
      .createAlias('pending_photos__event_id__punch_events__event_id');

  $$PunchEventsTableTableProcessedTableManager get eventId {
    final $_column = $_itemColumn<String>('event_id')!;

    final manager = $$PunchEventsTableTableTableManager(
      $_db,
      $_db.punchEventsTable,
    ).filter((f) => f.eventId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_eventIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PendingPhotosTableTableFilterComposer
    extends Composer<_$AppDatabase, $PendingPhotosTableTable> {
  $$PendingPhotosTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<Uint8List> get jpeg => $composableBuilder(
    column: $table.jpeg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $$PunchEventsTableTableFilterComposer get eventId {
    final $$PunchEventsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.punchEventsTable,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PunchEventsTableTableFilterComposer(
            $db: $db,
            $table: $db.punchEventsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PendingPhotosTableTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingPhotosTableTable> {
  $$PendingPhotosTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<Uint8List> get jpeg => $composableBuilder(
    column: $table.jpeg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$PunchEventsTableTableOrderingComposer get eventId {
    final $$PunchEventsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.punchEventsTable,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PunchEventsTableTableOrderingComposer(
            $db: $db,
            $table: $db.punchEventsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PendingPhotosTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingPhotosTableTable> {
  $$PendingPhotosTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<Uint8List> get jpeg =>
      $composableBuilder(column: $table.jpeg, builder: (column) => column);

  GeneratedColumn<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  $$PunchEventsTableTableAnnotationComposer get eventId {
    final $$PunchEventsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.punchEventsTable,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PunchEventsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.punchEventsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PendingPhotosTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingPhotosTableTable,
          PendingPhotoRow,
          $$PendingPhotosTableTableFilterComposer,
          $$PendingPhotosTableTableOrderingComposer,
          $$PendingPhotosTableTableAnnotationComposer,
          $$PendingPhotosTableTableCreateCompanionBuilder,
          $$PendingPhotosTableTableUpdateCompanionBuilder,
          (PendingPhotoRow, $$PendingPhotosTableTableReferences),
          PendingPhotoRow,
          PrefetchHooks Function({bool eventId})
        > {
  $$PendingPhotosTableTableTableManager(
    _$AppDatabase db,
    $PendingPhotosTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingPhotosTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingPhotosTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingPhotosTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> eventId = const Value.absent(),
                Value<Uint8List> jpeg = const Value.absent(),
                Value<String> sha256 = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingPhotosTableCompanion(
                eventId: eventId,
                jpeg: jpeg,
                sha256: sha256,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String eventId,
                required Uint8List jpeg,
                required String sha256,
                required int createdAtMs,
                Value<int> rowid = const Value.absent(),
              }) => PendingPhotosTableCompanion.insert(
                eventId: eventId,
                jpeg: jpeg,
                sha256: sha256,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PendingPhotosTableTable, PendingPhotoRow>(table),
                  $$PendingPhotosTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({eventId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (eventId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.eventId,
                        referencedTable: $$PendingPhotosTableTableReferences
                            ._eventIdTable(db),
                        referencedColumn: $$PendingPhotosTableTableReferences
                            ._eventIdTable(db)
                            .eventId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PendingPhotosTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingPhotosTableTable,
      PendingPhotoRow,
      $$PendingPhotosTableTableFilterComposer,
      $$PendingPhotosTableTableOrderingComposer,
      $$PendingPhotosTableTableAnnotationComposer,
      $$PendingPhotosTableTableCreateCompanionBuilder,
      $$PendingPhotosTableTableUpdateCompanionBuilder,
      (PendingPhotoRow, $$PendingPhotosTableTableReferences),
      PendingPhotoRow,
      PrefetchHooks Function({bool eventId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DeviceProvisioningTableTableTableManager get deviceProvisioningTable =>
      $$DeviceProvisioningTableTableTableManager(
        _db,
        _db.deviceProvisioningTable,
      );
  $$DeviceSequenceTableTableTableManager get deviceSequenceTable =>
      $$DeviceSequenceTableTableTableManager(_db, _db.deviceSequenceTable);
  $$PunchEventsTableTableTableManager get punchEventsTable =>
      $$PunchEventsTableTableTableManager(_db, _db.punchEventsTable);
  $$EventSyncTableTableTableManager get eventSyncTable =>
      $$EventSyncTableTableTableManager(_db, _db.eventSyncTable);
  $$IncidentsTableTableTableManager get incidentsTable =>
      $$IncidentsTableTableTableManager(_db, _db.incidentsTable);
  $$ClockReferenceTableTableTableManager get clockReferenceTable =>
      $$ClockReferenceTableTableTableManager(_db, _db.clockReferenceTable);
  $$FaceRosterTableTableTableManager get faceRosterTable =>
      $$FaceRosterTableTableTableManager(_db, _db.faceRosterTable);
  $$FaceRosterStagingTableTableTableManager get faceRosterStagingTable =>
      $$FaceRosterStagingTableTableTableManager(
        _db,
        _db.faceRosterStagingTable,
      );
  $$FaceRosterStateTableTableTableManager get faceRosterStateTable =>
      $$FaceRosterStateTableTableTableManager(_db, _db.faceRosterStateTable);
  $$CodeRosterTableTableTableManager get codeRosterTable =>
      $$CodeRosterTableTableTableManager(_db, _db.codeRosterTable);
  $$CodeRosterStagingTableTableTableManager get codeRosterStagingTable =>
      $$CodeRosterStagingTableTableTableManager(
        _db,
        _db.codeRosterStagingTable,
      );
  $$PendingPhotosTableTableTableManager get pendingPhotosTable =>
      $$PendingPhotosTableTableTableManager(_db, _db.pendingPhotosTable);
}
