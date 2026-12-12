import 'dart:io';

import 'package:face_engine/face_engine.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../features/activation/adapters/outbound/android_keystore_device_key.dart';
import '../features/activation/adapters/outbound/http_device_api.dart';
import '../features/activation/adapters/outbound/secure_storage_profile_store.dart';
import '../features/activation/application/ports/device_api.dart';
import '../features/activation/application/ports/device_key.dart';
import '../features/activation/application/ports/device_profile_store.dart';
import '../features/activation/application/use_cases/terminal_session.dart';
import '../features/device_health/adapters/outbound/android_clock_signal_source.dart';
import '../features/device_health/adapters/outbound/drift_device_health_stores.dart';
import '../features/device_health/application/ports/device_health_ports.dart';
import '../features/device_health/application/use_cases/evaluated_clock_monitor.dart';
import '../features/device_health/application/use_cases/terminal_startup.dart';
import '../features/face/adapters/outbound/drift_roster_store.dart';
import '../features/face/application/ports/face_api.dart';
import '../features/face/application/use_cases/code_punch.dart';
import '../features/face/application/use_cases/recognize_and_punch.dart';
import '../features/face/application/use_cases/roster_sync.dart';
import '../features/provisioning/adapters/outbound/drift_provisioning_store.dart';
import '../features/provisioning/adapters/outbound/secure_storage_credential_store.dart';
import '../features/provisioning/application/ports/device_credential_store.dart';
import '../features/punch/adapters/outbound/drift_local_event_store.dart';
import '../features/punch/application/use_cases/register_punch.dart';
import '../features/report/adapters/outbound/drift_terminal_report.dart';
import '../features/report/application/ports/terminal_report.dart';
import '../features/sync/adapters/outbound/drift_photo_queue.dart';
import '../features/sync/adapters/outbound/drift_sync_queue.dart';
import '../features/sync/application/ports/events_api.dart';
import '../features/sync/application/use_cases/send_pending_events.dart';
import '../features/update/adapters/android_update_installer.dart';
import '../features/update/adapters/file_update_store.dart';
import '../features/update/adapters/github_update_source.dart';
import '../features/update/application/app_updater.dart';
import '../features/update/domain/update_manifest.dart';
import '../infrastructure/database/app_database.dart';
import '../infrastructure/database/instance_lock.dart';
import '../infrastructure/database/terminal_storage.dart';
import 'app_updates.dart';
import 'face_terminal.dart';
import 'ui/photo_light.dart';
import 'ui/settings_pin_gate.dart';

/// Versão informada ao servidor (heartbeat). Igual ao `version` do pubspec.yaml
/// (há teste que confere).
const appVersion = '0.5.6+26';

/// Origem da API (sem `/v1`). Em desenvolvimento:
/// `--dart-define=PONTO_API_BASE_URL=http://10.0.2.2:3000` (emulador → backend local).
const apiBaseUrl = String.fromEnvironment('PONTO_API_BASE_URL', defaultValue: 'https://api-ponto.margemshop.com.br');

/// Repositório público com as releases do tablet. A atualização automática só
/// considera a release OFICIAL (Latest) que tiver o anexo `update.json`.
const updateRepo = 'louiselingerieti-ctrl/Ponto_eletronico_app_tablet';

/// Serviços prontos para a UI. Widgets só falam com estes casos de uso.
class TerminalServices {
  TerminalServices._(this.database, this.lock, this.registerPunch, this.startup, this.session, this.face, this.report, this.updates);

  final AppDatabase database;
  final InstanceLock lock;
  final RegisterPunch registerPunch;
  final TerminalStartup startup;
  final TerminalSession session;
  final FaceTerminal face;

  /// Leitura para o painel de configurações (só consulta).
  final TerminalReport report;

  /// Atualização automática (só no Android). Null = desligada.
  final AppUpdates? updates;

  Future<void> dispose() async {
    updates?.dispose();
    face.dispose();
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
  DeviceApi? deviceApi,
  FaceApi? faceApi,
  EventsApi? eventsApi,
  DeviceKey? deviceKey,
  DeviceProfileStore? profiles,
  FaceEngine? faceEngine,
}) async {
  // Application Support: fora de Documents/compartilhamento; backup desligado no manifest.
  final dir = dataDirectory ?? await getApplicationSupportDirectory();
  final lock = await InstanceLock.tryAcquire(File('${dir.path}/terminal.lock'));
  if (lock == null) return const BootBlocked('ANOTHER_INSTANCE');
  // Preferências do tablet (luz na hora da foto). Falhar aqui não impede o ponto.
  await photoLight.load(File('${dir.path}/terminal-prefs.json'));
  // Tentativas erradas do PIN das Configurações: reiniciar o app não zera a trava.
  await settingsPinAttempts.load(File('${dir.path}/settings-pin-attempts.json'));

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
      // A mesma fonte serve a marcação e a referência de hora do servidor.
      final ClockSignalSource clockSignals = Platform.isAndroid
          ? AndroidClockSignalSource(onFallback: (code) {
              // Um incidente por execução basta; sem isso cada marcação gravaria um.
              if (clockFallbackReported) return;
              clockFallbackReported = true;
              incidents.record(code, at: DateTime.now()).ignore();
            })
          : DartClockSignalSource();
      final clock = EvaluatedClockMonitor(
        signals: clockSignals,
        references: DriftClockReferenceStore(database),
      );
      final startup = TerminalStartup(
        queue: queue,
        events: events,
        provisioning: provisioning,
        incidents: incidents,
        now: DateTime.now,
      );
      final platform = Platform.isAndroid ? await _androidPlatform() : (model: null, sdkInt: null);
      // Um cliente HTTP só, com o token do terminal, para todas as rotas.
      final http = HttpDeviceApi(apiBaseUrl);
      final session = TerminalSession(
        api: deviceApi ?? http,
        key: deviceKey ?? AndroidKeystoreDeviceKey(),
        provisioning: provisioning,
        profiles: profiles ?? SecureStorageProfileStore(logoFile: File('${dir.path}/company-logo.img')),
        queue: queue,
        clock: clock,
        clockSignals: clockSignals,
        clockReferences: DriftClockReferenceStore(database),
        incidents: incidents,
        newJti: const Uuid().v4,
        now: DateTime.now,
        appVersion: appVersion,
        os: Platform.isAndroid ? 'android' : Platform.operatingSystem,
        model: platform.model,
        sdkInt: platform.sdkInt,
      );
      final registerPunch = RegisterPunch(
        provisioning: provisioning,
        events: events,
        clock: clock,
        incidents: incidents,
        newEventId: const Uuid().v4,
        now: DateTime.now,
      );
      final rosterStore = DriftRosterStore(database);
      final roster = RosterCache(rosterStore);
      final rosterSync = RosterSync(
        api: faceApi ?? http,
        auth: session,
        store: rosterStore,
        cache: roster,
        provisioning: provisioning,
        incidents: incidents,
        now: DateTime.now,
      );
      final face = FaceTerminal(
        engine: faceEngine ?? FaceEngine(),
        roster: roster,
        rosterSync: rosterSync,
        events: SendPendingEvents(api: eventsApi ?? http, auth: session, queue: queue, photos: DriftPhotoQueue(database), incidents: incidents, now: DateTime.now),
        recognizer: RecognizeAndPunch(roster: roster, registerPunch: registerPunch, provisioning: provisioning, ledger: events, now: DateTime.now),
        session: session,
        incidents: incidents,
        codes: CodePunch(roster: roster, registerPunch: registerPunch, provisioning: provisioning, ledger: events, now: DateTime.now),
      );
      final updates = Platform.isAndroid ? await _androidUpdates(incidents) : null;
      final services = TerminalServices._(database, lock, registerPunch, startup, session, face, DriftTerminalReport(database), updates);
      return Booted(services, await startup.run());
  }
}

/// Atualização pela release oficial do GitHub. Falhar aqui não impede o ponto.
Future<AppUpdates?> _androidUpdates(IncidentLog incidents) async {
  try {
    final dir = await AndroidUpdateInstaller.updatesDir();
    return AppUpdates(AppUpdater(
      source: GitHubUpdateSource(repo: updateRepo, requireHttps: true),
      store: FileUpdateStore(Directory(dir), freeBytes: AndroidUpdateInstaller.freeBytes),
      installer: const AndroidUpdateInstaller(),
      installedCode: buildNumberOf(appVersion)!,
      incidents: incidents,
      now: DateTime.now,
    ));
  } catch (_) {
    return null;
  }
}

Future<({String? model, int? sdkInt})> _androidPlatform() async {
  try {
    final r = await const MethodChannel('br.com.ponto.terminal/device_key').invokeMapMethod<String, Object?>('platform');
    final model = r?['model'], sdk = r?['sdkInt'];
    return (model: model is String && model.isNotEmpty ? (model.length > 120 ? model.substring(0, 120) : model) : null, sdkInt: sdk is int ? sdk : null);
  } catch (_) {
    return (model: null, sdkInt: null); // informação de apoio: sem ela a ativação segue
  }
}
