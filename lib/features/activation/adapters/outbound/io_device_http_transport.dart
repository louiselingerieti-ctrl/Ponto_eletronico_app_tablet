import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../application/ports/device_api.dart';
import 'device_http_transport.dart';

/// Transporte do Android (dart:io). É o mesmo código que o terminal sempre usou.
class IoDeviceHttpTransport implements DeviceHttpTransport {
  IoDeviceHttpTransport({HttpClient? client}) : _client = client ?? (HttpClient()..connectionTimeout = const Duration(seconds: 10));
  final HttpClient _client;

  @override
  Future<TransportResponse> send(String method, Uri url, {required Map<String, String> headers, List<int>? body, required Duration timeout}) async {
    try {
      final req = await _client.openUrl(method, url).timeout(timeout);
      headers.forEach(req.headers.set);
      if (body != null) req.add(body);
      final res = await req.close().timeout(timeout);
      final date = _date(res.headers.value(HttpHeaders.dateHeader));
      final requestId = res.headers.value('x-request-id');
      final retryAfter = res.headers.value('retry-after');
      final text = await res.transform(utf8.decoder).join().timeout(timeout);
      return TransportResponse(status: res.statusCode, body: text, date: date, requestId: requestId, retryAfter: retryAfter);
    } on SocketException {
      throw const DeviceApiFailure(DeviceApiFailureKind.network, code: 'socket');
    } on HandshakeException {
      throw const DeviceApiFailure(DeviceApiFailureKind.network, code: 'tls');
    } on TimeoutException {
      throw const DeviceApiFailure(DeviceApiFailureKind.network, code: 'timeout');
    } on HttpException {
      throw const DeviceApiFailure(DeviceApiFailureKind.network, code: 'http');
    }
  }

  /// Header `Date` tem resolução de 1 s: suficiente perto da tolerância de 5 min do servidor.
  static DateTime? _date(String? header) {
    if (header == null) return null;
    try {
      return HttpDate.parse(header);
    } on HttpException {
      return null; // header ilegível: mantém a estimativa anterior
    } on FormatException {
      return null;
    }
  }

  @override
  void close() => _client.close(force: true);
}
