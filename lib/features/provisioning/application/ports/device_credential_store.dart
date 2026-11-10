/// Segredos do dispositivo. Implementação de produção deve usar o Android Keystore;
/// a proteção por hardware precisa ser validada no aparelho real.
abstract interface class DeviceCredentialStore {
  /// Chave do banco em hexadecimal (64 caracteres) ou `null` se inexistente.
  Future<String?> readDatabaseKey();

  Future<void> writeDatabaseKey(String hexKey);

  /// Marca gravada só depois que o banco foi criado e migrado com sucesso.
  /// Permite distinguir "primeira instalação interrompida" de "banco perdido".
  Future<bool> isStorageInitialized();

  Future<void> markStorageInitialized();
}
