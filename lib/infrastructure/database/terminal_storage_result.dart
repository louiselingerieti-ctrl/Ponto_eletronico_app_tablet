import 'app_database.dart';

/// Resultado de abrir o banco do terminal (Android e navegador).
enum StorageBlockReason {
  /// Banco existe, chave não. Nunca recriar: pode haver pendências.
  keyLost,

  /// Já houve banco inicializado com esta chave, mas o arquivo sumiu.
  databaseMissing,

  /// A chave guardada não abre o banco.
  keyRejected,

  /// Armazenamento seguro indisponível.
  keyStoreUnavailable,

  /// O navegador só guarda em memória (janela anônima): batida sumiria ao fechar.
  volatileOnly,

  /// Falha ao abrir/migrar por outro motivo.
  openFailed,
}

sealed class StorageOpenResult {
  const StorageOpenResult();
}

final class StorageOpened extends StorageOpenResult {
  const StorageOpened(this.database, {required this.createdNow});
  final AppDatabase database;
  final bool createdNow;
}

/// Terminal não pode capturar. Exige recuperação/provisionamento controlado.
final class StorageBlocked extends StorageOpenResult {
  const StorageBlocked(this.reason, [this.cause]);
  final StorageBlockReason reason;
  final Object? cause;
}
