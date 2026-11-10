import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../infrastructure/database/app_database.dart';
import '../../application/ports/provisioning_store.dart';
import '../../domain/device_provisioning.dart';

class DriftProvisioningStore implements ProvisioningStore {
  DriftProvisioningStore(this._db, {DateTime Function()? now})
      : _now = now ?? DateTime.now;
  final AppDatabase _db;
  final DateTime Function() _now;

  @override
  Future<DeviceProvisioning?> load() async {
    final row = await (_db.select(_db.deviceProvisioningTable)
          ..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    if (row == null) return null;
    final ids = (jsonDecode(row.companyIdsJson) as List).cast<String>();
    return DeviceProvisioning(
      tenantId: row.tenantId,
      deviceId: row.deviceId,
      establishmentId: row.establishmentId,
      companyIds: ids.toSet(),
      scopeRevision: row.scopeRevision,
      status: DeviceStatus.fromWire(row.status),
      contractVersion: row.contractVersion,
    );
  }

  @override
  Future<void> save(DeviceProvisioning p) async {
    final ids = p.companyIds.toList()..sort();
    await _db.into(_db.deviceProvisioningTable).insertOnConflictUpdate(
          DeviceProvisioningTableCompanion.insert(
            id: const Value(1),
            tenantId: p.tenantId,
            deviceId: p.deviceId,
            establishmentId: p.establishmentId,
            companyIdsJson: jsonEncode(ids),
            scopeRevision: p.scopeRevision,
            status: p.status.wire,
            contractVersion: p.contractVersion,
            updatedAtMs: _now().millisecondsSinceEpoch,
          ),
        );
  }
}
