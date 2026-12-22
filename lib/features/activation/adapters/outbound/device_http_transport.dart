/// Uma ida e volta HTTP do terminal, sem saber se é Android (dart:io) ou
/// navegador (fetch). Erro de rede vira `DeviceApiFailure(network, code: …)`.
class TransportResponse {
  const TransportResponse({required this.status, required this.body, this.date, this.requestId, this.retryAfter});
  final int status;
  final String body;

  /// Header `Date` já lido; null = ausente ou ilegível.
  final DateTime? date;
  final String? requestId, retryAfter;
}

abstract interface class DeviceHttpTransport {
  Future<TransportResponse> send(String method, Uri url, {required Map<String, String> headers, List<int>? body, required Duration timeout});
  void close();
}
