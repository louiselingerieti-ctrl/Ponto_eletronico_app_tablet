import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../features/activation/adapters/outbound/android_keystore_device_key.dart';
import '../../features/activation/adapters/outbound/secure_storage_profile_store.dart';
import '../../features/activation/application/ports/device_key.dart';
import '../../features/activation/application/ports/device_profile_store.dart';
import '../../features/device_health/adapters/outbound/android_clock_signal_source.dart';
import '../../features/device_health/adapters/outbound/drift_device_health_stores.dart';
import '../../features/device_health/application/ports/device_health_ports.dart';
import '../../features/provisioning/adapters/outbound/secure_storage_credential_store.dart';
import '../../features/provisioning/application/ports/device_credential_store.dart';
import '../../features/update/adapters/android_update_installer.dart';
import '../../features/update/adapters/file_update_store.dart';
import '../../features/update/adapters/github_update_source.dart';
import '../../features/update/application/app_updater.dart';
import '../../features/update/domain/update_manifest.dart';
import '../../infrastructure/database/instance_lock.dart';
import '../../infrastructure/database/terminal_storage.dart';
import '../../shared/storage/prefs_store.dart';
import '../app_updates.dart';
import '../composition_root.dart' show appVersion, updateRepo;
import 'file_prefs_store.dart';
import 'terminal_platform.dart';

TerminalPlatform createTerminalPlatform() => IoTerminalPlatform();

/// Terminal Android (e os testes na VM): é o comportamento de sempre, só reunido aqui.
class IoTerminalPlatform implements TerminalPlatform {
  IoTerminalPlatform({Directory? dataDirectory}) : _dir = dataDirectory;
  Directory? _dir;

  Directory get _data => _dir ?? (throw StateError('prepare() antes de usar a plataforma'));

  @override
  Future<void> prepare() async {
    // Application Support: fora de Documents/compartilhamento; backup desligado no manifest.
    _dir ??= await getApplicationSupportDirectory();
  }

  @override
  String get os => Platform.isAndroid ? 'android' : Platform.operatingSystem;

  @override
  Future<({String? model, int? sdkInt})> describe() async {
    if (!Platform.isAndroid) return (model: null, sdkInt: null);
    try {
      final r = await const MethodChannel('br.com.ponto.terminal/device_key').invokeMapMethod<String, Object?>('platform');
      final model = r?['model'], sdk = r?['sdkInt'];
      return (model: model is String && model.isNotEmpty ? (model.length > 120 ? model.substring(0, 120) : model) : null, sdkInt: sdk is int ? sdk : null);
    } catch (_) {
      return (model: null, sdkInt: null); // informação de apoio: sem ela a ativação segue
    }
  }

  @override
  Future<InstanceGuard?> acquireInstance() => InstanceLock.tryAcquire(File('${_data.path}/terminal.lock'));

  @override
  late final PrefsStore prefs = FilePrefsStore(_data);

  @override
  late final DeviceCredentialStore credentials = SecureStorageCredentialStore();

  @override
  Future<StorageOpenResult> openStorage(DeviceCredentialStore credentials) =>
      openTerminalStorage(databaseFile: File('${_data.path}/terminal.db'), credentials: credentials);

  @override
  late final DeviceKey deviceKey = AndroidKeystoreDeviceKey();

  @override
  late final DeviceProfileStore profiles = SecureStorageProfileStore(logo: FileBytesSlot(File('${_data.path}/company-logo.img')));

  @override
  ClockSignalSource clockSignals(void Function(String code) onFallback) =>
      Platform.isAndroid ? AndroidClockSignalSource(onFallback: onFallback) : DartClockSignalSource();

  @override
  bool get faceRecognition => true;

  /// Atualização pela release oficial do GitHub. Falhar aqui não impede o ponto.
  @override
  Future<AppUpdates?> updates(IncidentLog incidents) async {
    if (!Platform.isAndroid) return null;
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
}
