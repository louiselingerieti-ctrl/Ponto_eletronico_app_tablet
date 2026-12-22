import 'dart:js_interop';

import 'package:drift/wasm.dart';
import 'package:web/web.dart' as web;

import '../../features/provisioning/application/ports/device_credential_store.dart';
import 'app_database.dart';
import 'terminal_storage_result.dart';
import 'web_storage_rules.dart';

/// Abre o banco do terminal no navegador (drift + sqlite3.wasm, OPFS ou
/// IndexedDB). Sem chave: o banco do navegador não é cifrado (limitação
/// aceita no desenho). A marca "inicializado" fica no armazenamento seguro,
/// como no Android, para distinguir "primeira vez" de "dados do site apagados".
Future<StorageOpenResult> openWebTerminalStorage({
  required DeviceCredentialStore credentials,
  String name = 'ponto-terminal',
  Uri? sqlite3Uri,
  Uri? driftWorkerUri,
}) async {
  final wasm = sqlite3Uri ?? Uri.parse('sqlite3.wasm');
  final worker = driftWorkerUri ?? Uri.parse('drift_worker.js');
  bool initialized;
  try {
    initialized = await credentials.isStorageInitialized();
  } catch (e) {
    return StorageBlocked(StorageBlockReason.keyStoreUnavailable, e);
  }

  final WasmProbeResult probe;
  try {
    probe = await WasmDatabase.probe(sqlite3Uri: wasm, driftWorkerUri: worker, databaseName: name);
  } catch (e) {
    return StorageBlocked(StorageBlockReason.openFailed, e);
  }
  final existing = probe.existingDatabases.where((d) => d.$2 == name).toList();
  switch (decideWebStorage(exists: existing.isNotEmpty, initialized: initialized)) {
    case WebStorageAction.blockMissing:
      return const StorageBlocked(StorageBlockReason.databaseMissing);
    case WebStorageAction.create || WebStorageAction.open:
      // Nunca apaga um banco que existe: pode ter batida sem enviar.
      break;
  }

  final WasmDatabaseResult opened;
  try {
    opened = await WasmDatabase.open(databaseName: name, sqlite3Uri: wasm, driftWorkerUri: worker);
  } catch (e) {
    return StorageBlocked(StorageBlockReason.openFailed, e);
  }
  final db = AppDatabase(opened.resolvedExecutor);
  if (isVolatileStorage(opened.chosenImplementation.name)) {
    await db.close();
    return StorageBlocked(StorageBlockReason.volatileOnly, opened.missingFeatures.map((f) => f.name).join(','));
  }
  final existingApis = [for (final d in existing) d.$1.name];
  final chosenApi = opened.chosenImplementation.storageApi?.name;
  if (isStrandedStorage(existingApis: existingApis, chosenApi: chosenApi)) {
    await db.close();
    return StorageBlocked(StorageBlockReason.openFailed, 'banco em ${existingApis.join(',')}, navegador ofereceu $chosenApi');
  }
  try {
    // Força abertura e migrações agora, não na 1ª marcação.
    await db.customSelect('SELECT count(*) FROM sqlite_master').get();
  } catch (e) {
    await db.close();
    return StorageBlocked(StorageBlockReason.openFailed, e);
  }
  if (!initialized) {
    try {
      await credentials.markStorageInitialized();
    } catch (e) {
      await db.close();
      return StorageBlocked(StorageBlockReason.keyStoreUnavailable, e);
    }
  }
  _requestPersistence();
  return StorageOpened(db, createdNow: existing.isEmpty);
}

/// Pede ao navegador para não apagar os dados do site quando faltar disco.
/// Sem esperar a resposta: o Firefox pode perguntar na tela.
void _requestPersistence() {
  try {
    web.window.navigator.storage.persist().toDart.ignore();
  } catch (_) {}
}
