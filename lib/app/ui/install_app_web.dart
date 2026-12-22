import 'dart:js_interop';

import 'package:flutter/foundation.dart';

import 'install_app_port.dart';

export 'install_app_port.dart';

InstallApp? createInstallApp() {
  final js = _pontoInstall;
  return js == null ? null : _WebInstallApp(js);
}

@JS('pontoInstall')
external _PontoInstall? get _pontoInstall;

/// web/install/ponto_install.js
extension type _PontoInstall(JSObject _) implements JSObject {
  external bool available();
  external JSPromise<JSAny?> prompt();
  external set onChange(JSFunction? callback);
  external set onInstalled(JSFunction? callback);
}

class _WebInstallApp implements InstallApp {
  _WebInstallApp(this._js) : available = ValueNotifier(_js.available()) {
    _js.onChange = (() => available.value = _js.available()).toJS;
  }
  final _PontoInstall _js;

  @override
  final ValueNotifier<bool> available;

  @override
  set onInstalled(VoidCallback? callback) => _js.onInstalled = callback?.toJS;

  @override
  Future<void> prompt() async {
    try {
      await _js.prompt().toDart;
    } catch (_) {
      // O navegador recusou o pedido: o terminal segue igual na aba.
    }
  }
}
