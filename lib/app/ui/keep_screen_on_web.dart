import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Tela sempre acesa no navegador (Screen Wake Lock). O navegador solta o
/// pedido quando a aba some da frente; ao voltar, pede de novo enquanto ligado.
/// Navegador sem Wake Lock: não faz nada (o botão só muda o visual).
web.WakeLockSentinel? _sentinel;
var _wanted = false;
var _listening = false;

Future<void> setKeepScreenOn(bool on) async {
  _wanted = on;
  if (!_listening) {
    _listening = true;
    web.document.addEventListener(
      'visibilitychange',
      ((web.Event _) {
        if (_wanted && web.document.visibilityState == 'visible') _request();
      }).toJS,
    );
  }
  if (on) {
    await _request();
  } else {
    final s = _sentinel;
    _sentinel = null;
    try {
      await s?.release().toDart;
    } catch (_) {}
  }
}

Future<void> _request() async {
  if (_sentinel != null && !_sentinel!.released) return;
  try {
    _sentinel = await web.window.navigator.wakeLock.request('screen').toDart;
  } catch (_) {
    // Sem suporte, sem permissão ou aba em segundo plano: tenta de novo ao voltar.
  }
}
