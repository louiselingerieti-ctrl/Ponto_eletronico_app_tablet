import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Um valor por nome no IndexedDB, guardado como o navegador o entrega
/// (um par de CryptoKey vai inteiro, sem passar por bytes).
class WebKeyStore {
  const WebKeyStore(this.database, {this.store = 'keys'});
  final String database;
  final String store;

  Future<web.IDBDatabase> _open() async {
    final req = web.window.indexedDB.open(database, 1);
    req.onupgradeneeded = ((web.Event _) {
      (req.result as web.IDBDatabase).createObjectStore(store);
    }).toJS;
    return (await _await(req)) as web.IDBDatabase;
  }

  Future<JSAny?> read(String key) async {
    final db = await _open();
    try {
      return await _await(db.transaction(store.toJS, 'readonly').objectStore(store).get(key.toJS));
    } finally {
      db.close();
    }
  }

  /// Grava só se ainda não houver nada no nome. `false` = já existia (outra
  /// aba ou chamada chegou antes); quem perdeu lê o que ficou.
  Future<bool> addIfAbsent(String key, JSAny value) async {
    final db = await _open();
    try {
      await _await(db.transaction(store.toJS, 'readwrite').objectStore(store).add(value, key.toJS));
      return true;
    } on IndexedDbError catch (e) {
      if (e.name == 'ConstraintError') return false;
      rethrow;
    } finally {
      db.close();
    }
  }

  static Future<JSAny?> _await(web.IDBRequest req) {
    final done = Completer<JSAny?>();
    req.onsuccess = ((web.Event _) => done.complete(req.result)).toJS;
    req.onerror = ((web.Event e) {
      e.preventDefault(); // não deixa o erro de um pedido derrubar a página
      final err = req.error;
      done.completeError(IndexedDbError(err?.name ?? 'UnknownError', err?.message ?? ''));
    }).toJS;
    return done.future;
  }
}

/// Falha do IndexedDB, com o nome do DOMException (ex.: ConstraintError, QuotaExceededError).
class IndexedDbError implements Exception {
  const IndexedDbError(this.name, this.message);
  final String name;
  final String message;
  @override
  String toString() => 'IndexedDB $name: $message';
}
