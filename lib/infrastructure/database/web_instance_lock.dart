import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'instance_guard.dart';

/// Uma aba só por terminal (Web Locks API). Duas abas mandariam a fila em dobro.
/// O lock é do navegador: some sozinho se a aba fechar ou travar.
class WebInstanceLock implements InstanceGuard {
  WebInstanceLock._(this._held);
  final Completer<void> _held;

  /// null = outra aba já tem o terminal aberto.
  static Future<WebInstanceLock?> tryAcquire(String name) async {
    final granted = Completer<WebInstanceLock?>();
    final held = Completer<void>();
    JSPromise<JSAny?>? onLock(web.Lock? lock) {
      if (lock == null) {
        granted.complete(null);
        return null;
      }
      granted.complete(WebInstanceLock._(held));
      // Enquanto esta Promise não resolver, o lock fica com esta aba.
      return held.future.then((_) => null).toJS;
    }

    try {
      web.window.navigator.locks.request(name, web.LockOptions(ifAvailable: true), onLock.toJS);
    } catch (_) {
      // Navegador sem Web Locks (muito antigo): segue sem a trava.
      return WebInstanceLock._(held);
    }
    return granted.future;
  }

  @override
  Future<void> release() async {
    if (!_held.isCompleted) _held.complete();
  }
}
