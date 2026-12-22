import '../../features/activation/application/ports/device_key.dart';
import '../../features/activation/application/ports/device_profile_store.dart';
import '../../features/device_health/application/ports/device_health_ports.dart';
import '../../features/provisioning/application/ports/device_credential_store.dart';
import '../../infrastructure/database/instance_guard.dart';
import '../../infrastructure/database/terminal_storage_result.dart';
import '../../shared/storage/prefs_store.dart';
import '../app_updates.dart';

export '../../infrastructure/database/instance_guard.dart';

/// O que muda entre o terminal Android (APK) e o terminal no navegador.
/// O resto do app (regras, fila, telas) é o mesmo nos dois.
abstract interface class TerminalPlatform {
  /// Preparo antes de qualquer outro membro (ex.: achar a pasta de dados no Android).
  Future<void> prepare();

  /// O que vai para o servidor em `platform.os`: 'android', 'web' ou o sistema do computador.
  String get os;

  /// Modelo do aparelho (ou do navegador) e versão do Android. Só informação de apoio.
  Future<({String? model, int? sdkInt})> describe();

  /// null = outra instância do terminal já está aberta.
  Future<InstanceGuard?> acquireInstance();

  PrefsStore get prefs;
  DeviceCredentialStore get credentials;
  Future<StorageOpenResult> openStorage(DeviceCredentialStore credentials);
  DeviceKey get deviceKey;
  DeviceProfileStore get profiles;

  /// Fonte da hora local. [onFallback] recebe o código quando o sinal confiável falta.
  ClockSignalSource clockSignals(void Function(String code) onFallback);

  /// Reconhecimento facial 1:N ligado (Android) ou só código + foto (navegador).
  bool get faceRecognition;

  /// Atualização automática; null = desligada.
  Future<AppUpdates?> updates(IncidentLog incidents);
}
