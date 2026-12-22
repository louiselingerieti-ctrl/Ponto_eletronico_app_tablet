import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'web_device_http_transport.dart';

/// O fetch do navegador, sem cookie (`credentials: omit`) e sem cache. Passado
/// o [timeout], o pedido é cancelado de verdade (AbortController), não só esquecido.
Future<FetchResult> browserFetch(String method, String url, Map<String, String> headers, List<int>? body, Duration timeout) async {
  final abort = web.AbortController();
  var timedOut = false;
  final timer = Timer(timeout, () {
    timedOut = true;
    abort.abort();
  });
  try {
    final h = web.Headers();
    headers.forEach((k, v) => h.set(k, v));
    final init = web.RequestInit(
      method: method,
      headers: h,
      credentials: 'omit',
      cache: 'no-store',
      redirect: 'error',
      signal: abort.signal,
    );
    if (body != null) init.body = Uint8List.fromList(body).toJS;
    final res = await web.window.fetch(url.toJS, init).toDart;
    final text = (await res.text().toDart).toDart;
    return FetchResult(status: res.status, body: text, header: (n) => res.headers.get(n));
  } catch (_) {
    // O cancelamento pelo prazo chega como AbortError: é tempo esgotado, não falta de rede.
    if (timedOut) throw TimeoutException('fetch', timeout);
    rethrow;
  } finally {
    timer.cancel();
  }
}
