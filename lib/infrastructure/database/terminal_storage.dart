import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import '../../features/provisioning/application/ports/device_credential_store.dart';
import 'app_database.dart';

final _hexKey = RegExp(r'^[0-9a-f]{64}$');

String generateDatabaseKey([Random? random]) {
  final r = random ?? Random.secure();
  return List.generate(32, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'))
      .join();
}

enum StorageBlockReason {
  /// Banco existe, chave não. Nunca recriar: pode haver pendências.
  keyLost,

  /// Já houve banco inicializado com esta chave, mas o arquivo sumiu.
  databaseMissing,

  /// A chave guardada não abre o banco.
  keyRejected,

  /// Armazenamento seguro indisponível.
  keyStoreUnavailable,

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

/// Abre o banco cifrado aplicando a tabela de decisão de chave/arquivo.
///
/// | banco | chave | inicializado | ação |
/// |---|---|---|---|
/// | não | não | — | cria chave e banco |
/// | não | sim | não | 1ª instalação interrompida: cria banco |
/// | não | sim | sim | BLOQUEIA (databaseMissing) |
/// | sim | não | — | BLOQUEIA (keyLost), arquivo preservado |
/// | sim | sim | não | criação interrompida antes de qualquer evento: recria |
/// | sim | sim | sim | abre; chave errada BLOQUEIA (keyRejected) |
Future<StorageOpenResult> openTerminalStorage({
  required File databaseFile,
  required DeviceCredentialStore credentials,
  String Function() newKey = generateDatabaseKey,
}) async {
  String? key;
  bool initialized;
  try {
    key = await credentials.readDatabaseKey();
    initialized = await credentials.isStorageInitialized();
  } catch (e) {
    return StorageBlocked(StorageBlockReason.keyStoreUnavailable, e);
  }

  final exists = databaseFile.existsSync();
  if (exists && key == null) return const StorageBlocked(StorageBlockReason.keyLost);
  if (!exists && key != null && initialized) {
    return const StorageBlocked(StorageBlockReason.databaseMissing);
  }
  if (exists && key != null && !initialized) {
    // A marca só é gravada após criar+migrar; e a captura só é liberada depois
    // dela. Logo, nenhum evento pode existir aqui.
    _deleteDatabaseFiles(databaseFile);
  }

  if (key == null) {
    key = newKey();
    try {
      await credentials.writeDatabaseKey(key);
    } catch (e) {
      return StorageBlocked(StorageBlockReason.keyStoreUnavailable, e);
    }
  }
  if (!_hexKey.hasMatch(key)) {
    return const StorageBlocked(StorageBlockReason.keyRejected);
  }

  final createdNow = !databaseFile.existsSync();
  final db = AppDatabase(openEncryptedExecutor(databaseFile, key));
  try {
    // Força abertura, verificação da chave e migrações agora, não na 1ª marcação.
    await db.customSelect('SELECT count(*) FROM sqlite_master').get();
  } catch (e) {
    await db.close();
    return StorageBlocked(
        _isNotADatabase(e) ? StorageBlockReason.keyRejected : StorageBlockReason.openFailed,
        e);
  }

  if (!initialized) {
    try {
      await credentials.markStorageInitialized();
    } catch (e) {
      await db.close();
      return StorageBlocked(StorageBlockReason.keyStoreUnavailable, e);
    }
  }
  return StorageOpened(db, createdNow: createdNow);
}

/// Executor Drift com SQLite3MultipleCiphers. A chave é aplicada antes de
/// qualquer outra instrução e validada com uma leitura.
QueryExecutor openEncryptedExecutor(File file, String hexKey) {
  if (!_hexKey.hasMatch(hexKey)) throw ArgumentError('Chave em formato inválido');
  return NativeDatabase.createInBackground(
    file,
    setup: (raw) {
      raw.execute("PRAGMA hexkey = '$hexKey'");
      raw.select('SELECT count(*) FROM sqlite_master');
      raw.execute('PRAGMA journal_mode = WAL');
      // FULL em WAL: commit sobrevive a queda de energia, não só a crash do processo.
      raw.execute('PRAGMA synchronous = FULL');
      raw.execute('PRAGMA foreign_keys = ON');
    },
  );
}

bool _isNotADatabase(Object e) {
  if (e is SqliteException) return e.resultCode == 26; // SQLITE_NOTADB
  return e.toString().contains('file is not a database');
}

void _deleteDatabaseFiles(File db) {
  for (final suffix in ['', '-wal', '-shm', '-journal']) {
    final f = File('${db.path}$suffix');
    if (f.existsSync()) f.deleteSync();
  }
}
