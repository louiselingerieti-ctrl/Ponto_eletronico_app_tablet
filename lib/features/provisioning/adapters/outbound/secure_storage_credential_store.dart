import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../application/ports/device_credential_store.dart';

/// Segredos no armazenamento seguro do Android (cifra com chave do Keystore).
///
/// PENDENTE DE HOMOLOGAÇÃO: confirmar no tablet real que a chave do Keystore é
/// protegida por hardware (TEE/StrongBox) e não exportável. O plugin por si só
/// não garante isso.
class SecureStorageCredentialStore implements DeviceCredentialStore {
  SecureStorageCredentialStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                // O padrão do plugin (true) APAGA todos os segredos em caso de
                // erro. Aqui um erro precisa virar bloqueio + incidente, nunca
                // perda silenciosa da chave de um banco com pendências.
                resetOnError: false,
                migrateOnAlgorithmChange: true,
                migrateWithBackup: true,
              ),
            );

  final FlutterSecureStorage _storage;

  static const _dbKey = 'ponto.db_key.v1';
  static const _initKey = 'ponto.storage_initialized.v1';

  @override
  Future<String?> readDatabaseKey() => _storage.read(key: _dbKey);

  @override
  Future<void> writeDatabaseKey(String hexKey) =>
      _storage.write(key: _dbKey, value: hexKey);

  @override
  Future<bool> isStorageInitialized() async =>
      await _storage.read(key: _initKey) == 'true';

  @override
  Future<void> markStorageInitialized() =>
      _storage.write(key: _initKey, value: 'true');
}
