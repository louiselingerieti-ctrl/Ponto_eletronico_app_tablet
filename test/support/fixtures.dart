// Auxiliares de teste SEM dependência de flutter_test, para poderem rodar
// também no processo filho do teste de queda (dart run).
import 'dart:convert';
import 'dart:io';

import 'package:ponto_terminal/features/device_health/adapters/outbound/drift_device_health_stores.dart';
import 'package:ponto_terminal/features/device_health/application/ports/device_health_ports.dart';
import 'package:ponto_terminal/features/device_health/application/use_cases/evaluated_clock_monitor.dart';
import 'package:ponto_terminal/features/device_health/domain/clock.dart';
import 'package:ponto_terminal/features/provisioning/adapters/outbound/drift_provisioning_store.dart';
import 'package:ponto_terminal/features/provisioning/application/ports/device_credential_store.dart';
import 'package:ponto_terminal/features/provisioning/domain/device_provisioning.dart';
import 'package:ponto_terminal/features/punch/adapters/outbound/drift_local_event_store.dart';
import 'package:ponto_terminal/features/punch/application/use_cases/register_punch.dart';
import 'package:ponto_terminal/features/punch/domain/punch_event.dart';
import 'package:ponto_terminal/features/sync/adapters/outbound/drift_sync_queue.dart';
import 'package:ponto_terminal/infrastructure/database/app_database.dart';
import 'package:uuid/uuid.dart';

// IDs sintéticos. Nenhum dado pessoal real.
const tenantA = '00000000-0000-4000-8000-00000000000a';
const tenantB = '00000000-0000-4000-8000-00000000000b';
const companyA1 = '00000000-0000-4000-8000-0000000000a1';
const companyA2 = '00000000-0000-4000-8000-0000000000a2';
const deviceA = '00000000-0000-4000-8000-0000000000d1';
const establishmentA = '00000000-0000-4000-8000-0000000000e1';

DeviceProvisioning syntheticProvisioning(
        {DeviceStatus status = DeviceStatus.active}) =>
    DeviceProvisioning(
      tenantId: tenantA,
      deviceId: deviceA,
      establishmentId: establishmentA,
      companyIds: {companyA1},
      scopeRevision: 3,
      status: status,
      contractVersion: 1,
    );

PunchRequest syntheticRequest(
    {int person = 1, String tenantId = tenantA, String companyId = companyA1}) {
  final p = person.toString().padLeft(12, '0');
  return PunchRequest(
    candidate: IdentifiedCandidate(
      tenantId: tenantId,
      companyId: companyId,
      personId: '00000000-0000-4000-8000-$p',
      employmentLinkId: '00000000-0000-4000-9000-$p',
      credentialVersion: 1,
      rosterRevision: 42,
    ),
    sourceType: PunchSourceType.biometric1N,
    identification: const IdentificationEvidence(
      score: 0.91,
      threshold: 0.8,
      modelVersion: 'mock-not-secure-0',
      liveness: LivenessResult.notEvaluated,
    ),
  );
}

class InMemoryCredentialStore implements DeviceCredentialStore {
  String? key;
  bool initialized = false;
  bool unavailable = false;

  void _check() {
    if (unavailable) throw StateError('keystore unavailable');
  }

  @override
  Future<String?> readDatabaseKey() async {
    _check();
    return key;
  }

  @override
  Future<void> writeDatabaseKey(String hexKey) async {
    _check();
    key = hexKey;
  }

  @override
  Future<bool> isStorageInitialized() async {
    _check();
    return initialized;
  }

  @override
  Future<void> markStorageInitialized() async {
    _check();
    initialized = true;
  }
}

/// Credenciais em arquivo: permite que processos distintos usem a mesma chave.
class FileCredentialStore implements DeviceCredentialStore {
  FileCredentialStore(this.file);
  final File file;

  Map<String, Object?> _read() => file.existsSync()
      ? (jsonDecode(file.readAsStringSync()) as Map).cast<String, Object?>()
      : <String, Object?>{};
  void _write(Map<String, Object?> m) => file.writeAsStringSync(jsonEncode(m), flush: true);

  @override
  Future<String?> readDatabaseKey() async => _read()['key'] as String?;
  @override
  Future<void> writeDatabaseKey(String hexKey) async => _write({..._read(), 'key': hexKey});
  @override
  Future<bool> isStorageInitialized() async => _read()['init'] == true;
  @override
  Future<void> markStorageInitialized() async => _write({..._read(), 'init': true});
}

class FixedClockSignals implements ClockSignalSource {
  FixedClockSignals(this.wallUtc);
  DateTime wallUtc;
  int? monotonicMs;
  int? bootCount;

  @override
  Future<ClockSignals> read() async => ClockSignals(
        wallUtc: wallUtc,
        utcOffset: const Duration(hours: -3),
        timeZoneName: '-03',
        monotonicMs: monotonicMs,
        bootCount: bootCount,
      );
}

/// Conjunto de adaptadores reais sobre um banco aberto.
class Harness {
  Harness(this.db, {DateTime? start})
      : now = start ?? DateTime.utc(2026, 11, 9, 14),
        events = DriftLocalEventStore(db),
        queue = DriftSyncQueue(db),
        provisioning = DriftProvisioningStore(db),
        incidents = DriftIncidentLog(db) {
    signals = FixedClockSignals(now);
    references = DriftClockReferenceStore(db);
  }

  final AppDatabase db;
  DateTime now;
  final DriftLocalEventStore events;
  final DriftSyncQueue queue;
  final DriftProvisioningStore provisioning;
  final DriftIncidentLog incidents;
  late final FixedClockSignals signals;
  late final DriftClockReferenceStore references;

  RegisterPunch registerPunch() => RegisterPunch(
        provisioning: provisioning,
        events: events,
        clock: EvaluatedClockMonitor(signals: signals, references: references),
        incidents: incidents,
        newEventId: const Uuid().v4,
        now: () => now,
      );
}
