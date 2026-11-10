import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../features/device_health/adapters/outbound/android_clock_signal_source.dart';
import '../features/device_health/adapters/outbound/drift_device_health_stores.dart';
import '../features/device_health/application/use_cases/evaluated_clock_monitor.dart';
import '../features/device_health/application/use_cases/terminal_startup.dart';
import '../features/provisioning/adapters/outbound/drift_provisioning_store.dart';
import '../features/provisioning/adapters/outbound/secure_storage_credential_store.dart';
import '../features/provisioning/application/ports/device_credential_store.dart';
import '../features/punch/adapters/outbound/drift_local_event_store.dart';
import '../features/punch/application/use_cases/register_punch.dart';
import '../features/sync/adapters/outbound/drift_sync_queue.dart';
import '../infrastructure/database/app_database.dart';
import '../infrastructure/database/instance_lock.dart';
import '../infrastructure/database/terminal_storage.dart';

/// Serviços prontos para a UI. Widgets só falam com estes casos de uso.
class TerminalServices {
  TerminalServices._(this.database, this.lock, this.registerPunch, this.startup);

  final AppDatabase database;
  final InstanceLock lock;
  final RegisterPunch registerPunch;
  final TerminalStartup startup;

  Future<void> dispose() async {
    await database.close();
    await lock.release();
  }
}

sealed class BootResult {
  const BootResult();
}

final class Booted extends BootResult {
  const Booted(this.services, this.readiness);
  final TerminalServices services;
  final TerminalReadiness readiness;
}

/// Armazenamento não pôde ser aberto com segurança: terminal em manutenção.
final class BootBlocked extends BootResult {
  const BootBlocked(this.reason);
  final String reason;
}

/// Ordem exigida pelo guia: lock → chave → banco → migrações → recuperar envios
/// → verificar configuração → só então liberar captura.
Future<BootResult> bootTerminal({
  Directory? dataDirectory,
  DeviceCredentialStore? credentials,
}) async {
  // Application Support: fora de Documents/compartilhamento; backup desligado no manifest.
  final dir = dataDirectory ?? await getApplicationSupportDirectory();
  final lock = await InstanceLock.tryAcquire(File('${dir.path}/terminal.lock'));
  if (lock == null) return const BootBlocked('ANOTHER_INSTANCE');

  final storage = await openTerminalStorage(
    databaseFile: File('${dir.path}/terminal.db'),
    credentials: credentials ?? SecureStorageCredentialStore(),
  );
  switch (storage) {
    case StorageBlocked(:final reason):
      await lock.release();
      return BootBlocked('STORAGE_${reason.name}');
    case StorageOpened(:final database):
      final events = DriftLocalEventStore(database);
      final queue = DriftSyncQueue(database);
      final provisioning = DriftProvisioningStore(database);
      final incidents = DriftIncidentLog(database);
      var clockFallbackReported = false;
      final clock = EvaluatedClockMonitor(
        signals: Platform.isAndroid
            ? AndroidClockSignalSource(onFallback: (code) {
                // Um incidente por execução basta; sem isso cada marcação gravaria um.
                if (clockFallbackReported) return;
                clockFallbackReported = true;
                incidents.record(code, at: DateTime.now()).ignore();
              })
            : DartClockSignalSource(),
        references: DriftClockReferenceStore(database),
      );
      final startup = TerminalStartup(
        queue: queue,
        events: events,
        provisioning: provisioning,
        incidents: incidents,
        now: DateTime.now,
      );
      final services = TerminalServices._(
        database,
        lock,
        RegisterPunch(
          provisioning: provisioning,
          events: events,
          clock: clock,
          incidents: incidents,
          newEventId: const Uuid().v4,
          now: DateTime.now,
        ),
        startup,
      );
      return Booted(services, await startup.run());
  }
}
