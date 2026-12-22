import '../../features/activation/application/ports/device_key.dart';
import '../../features/activation/application/ports/device_profile_store.dart';
import '../../features/device_health/adapters/outbound/drift_device_health_stores.dart';
import '../../features/device_health/application/ports/device_health_ports.dart';
import '../../features/provisioning/adapters/outbound/secure_storage_credential_store.dart';
import '../../features/provisioning/application/ports/device_credential_store.dart';
import '../../infrastructure/database/terminal_storage_result.dart';
import '../../infrastructure/database/terminal_storage_web.dart';
import '../../infrastructure/database/web_instance_lock.dart';
import '../../shared/storage/prefs_store.dart';
import '../app_updates.dart';
import 'terminal_platform.dart';
import 'web_prefs_store.dart';

TerminalPlatform createTerminalPlatform() => WebTerminalPlatform();

/// Terminal no navegador: banco no OPFS/IndexedDB, uma aba só, sem APK para atualizar.
class WebTerminalPlatform implements TerminalPlatform {
  @override
  Future<void> prepare() async {}

  @override
  String get os => 'web';

  @override
  Future<({String? model, int? sdkInt})> describe() async => (model: null, sdkInt: null);

  @override
  Future<InstanceGuard?> acquireInstance() => WebInstanceLock.tryAcquire('ponto-terminal');

  @override
  final PrefsStore prefs = const WebPrefsStore();

  @override
  late final DeviceCredentialStore credentials = SecureStorageCredentialStore();

  @override
  Future<StorageOpenResult> openStorage(DeviceCredentialStore credentials) => openWebTerminalStorage(credentials: credentials);

  @override
  DeviceKey get deviceKey => throw UnimplementedError('chave do terminal web: próxima etapa');

  @override
  DeviceProfileStore get profiles => throw UnimplementedError('perfil do terminal web: próxima etapa');

  @override
  ClockSignalSource clockSignals(void Function(String code) onFallback) => DartClockSignalSource();

  @override
  bool get faceRecognition => false;

  /// Na web cada publicação já vale para todos: não há APK para atualizar.
  @override
  Future<AppUpdates?> updates(IncidentLog incidents) async => null;
}
