import 'dart:async';

import '../../../../shared/kernel/http_date.dart';
import '../../application/ports/device_api.dart';
import 'device_http_transport.dart';

/// O que o fetch do navegador devolveu (o necessário para o contrato).
class FetchResult {
  const FetchResult({required this.status, required this.body, required this.header});
  final int status;
  final String body;

  /// Header da resposta pelo nome em minúsculas; null = ausente (ou escondido pelo CORS).
  final String? Function(String name) header;
}

/// Uma chamada ao fetch. Quem implementa cancela o pedido quando passar o [timeout].
typedef FetchFn = Future<FetchResult> Function(String method, String url, Map<String, String> headers, List<int>? body, Duration timeout);

/// Transporte do terminal no navegador. Sem cookie: a autenticação é o
/// `Authorization: Bearer` do terminal. A ligação com o fetch real fica em
/// `browser_fetch.dart`; aqui só as regras, testáveis fora do navegador.
class WebDeviceHttpTransport implements DeviceHttpTransport {
  WebDeviceHttpTransport({required FetchFn fetch}) : _fetch = fetch;
  final FetchFn _fetch;

  @override
  Future<TransportResponse> send(String method, Uri url, {required Map<String, String> headers, List<int>? body, required Duration timeout}) async {
    final FetchResult r;
    try {
      // O prazo vale para o pedido inteiro (conexão + corpo), como no Android.
      r = await _fetch(method, url.toString(), headers, body, timeout).timeout(timeout);
    } on TimeoutException {
      throw const DeviceApiFailure(DeviceApiFailureKind.network, code: 'timeout');
    } on DeviceApiFailure {
      rethrow;
    } catch (_) {
      // Sem internet, DNS, TLS ou CORS: o navegador não diz qual (TypeError: Failed to fetch).
      throw const DeviceApiFailure(DeviceApiFailureKind.network, code: 'fetch');
    }
    final date = r.header('date');
    return TransportResponse(
      status: r.status,
      body: r.body,
      date: date == null ? null : parseHttpDate(date),
      requestId: r.header('x-request-id'),
      retryAfter: r.header('retry-after'),
    );
  }

  @override
  void close() {}
}
