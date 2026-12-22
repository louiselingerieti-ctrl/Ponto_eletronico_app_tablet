import 'package:web/web.dart' as web;

import '../../features/activation/adapters/outbound/secure_storage_profile_store.dart';
import '../../features/activation/adapters/outbound/web_crypto_device_key.dart';
import '../../features/activation/application/ports/device_key.dart';
import '../../features/activation/application/ports/device_profile_store.dart';
import '../../features/device_health/adapters/outbound/session_clock_signal_source.dart';
import '../../features/device_health/application/ports/device_health_ports.dart';
import '../../features/provisioning/adapters/outbound/secure_storage_credential_store.dart';
import '../../features/provisioning/application/ports/device_credential_store.dart';
import '../../infrastructure/database/terminal_storage_result.dart';
import '../../infrastructure/database/terminal_storage_web.dart';
import '../../infrastructure/database/web_instance_lock.dart';
import '../../shared/storage/prefs_store.dart';
import '../app_updates.dart';
import 'browser_label.dart';
import 'secure_storage_bytes_slot.dart';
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
  Future<({String? model, int? sdkInt})> describe() async => (model: browserLabel(web.window.navigator.userAgent), sdkInt: null);

  @override
  Future<InstanceGuard?> acquireInstance() => WebInstanceLock.tryAcquire('ponto-terminal');

  @override
  final PrefsStore prefs = const WebPrefsStore();

  @override
  late final DeviceCredentialStore credentials = SecureStorageCredentialStore();

  @override
  Future<StorageOpenResult> openStorage(DeviceCredentialStore credentials) => openWebTerminalStorage(credentials: credentials);

  @override
  late final DeviceKey deviceKey = WebCryptoDeviceKey();

  @override
  late final DeviceProfileStore profiles = SecureStorageProfileStore(logo: SecureStorageBytesSlot('company_logo'));

  @override
  ClockSignalSource clockSignals(void Function(String code) onFallback) => SessionClockSignalSource(monotonicMs: () => web.window.performance.now().floor());

  @override
  bool get faceRecognition => false;

  /// Na web cada publicação já vale para todos: não há APK para atualizar.
  @override
  Future<AppUpdates?> updates(IncidentLog incidents) async => null;
}
