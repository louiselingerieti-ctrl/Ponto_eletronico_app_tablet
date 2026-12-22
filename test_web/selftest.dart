import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// Mini executor de testes para o navegador: `flutter test --platform chrome`
/// não carrega nesta máquina, então as peças web são conferidas num app de
/// autoteste aberto pelo Playwright (Chrome e WebKit). O resultado vai para
/// `window.pontoSelftest` (JSON) e para o título da página.
final _results = <Map<String, Object?>>[];

Future<void> check(String name, FutureOr<void> Function() body) async {
  final sw = Stopwatch()..start();
  try {
    await body();
    _results.add({'name': name, 'ok': true, 'ms': sw.elapsedMilliseconds});
  } catch (e, st) {
    _results.add({'name': name, 'ok': false, 'error': '$e', 'stack': '$st'.split('\n').take(6).join('\n')});
  }
}

void expectThat(bool cond, String what) {
  if (!cond) throw StateError('falhou: $what');
}

void publish() {
  final failed = _results.where((r) => r['ok'] != true).length;
  final json = jsonEncode({'done': true, 'failed': failed, 'results': _results, 'userAgent': web.window.navigator.userAgent});
  (web.window as JSObject).setProperty('pontoSelftest'.toJS, json.toJS);
  web.document.title = failed == 0 ? 'SELFTEST OK' : 'SELFTEST FALHOU ($failed)';
}
