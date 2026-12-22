import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/activation/adapters/outbound/device_http_transport.dart';
import 'package:ponto_terminal/features/activation/adapters/outbound/http_device_api.dart';
import 'package:ponto_terminal/features/activation/adapters/outbound/web_device_http_transport.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_api.dart';
import 'package:ponto_terminal/features/activation/domain/device_assertion.dart';
import 'package:ponto_terminal/shared/kernel/http_date.dart';

/// Transporte falso: grava o pedido e devolve a resposta combinada.
class _FakeTransport implements DeviceHttpTransport {
  _FakeTransport(this.response);
  final TransportResponse response;
  final sent = <({String method, Uri url, Map<String, String> headers, String? body})>[];

  @override
  Future<TransportResponse> send(String method, Uri url, {required Map<String, String> headers, List<int>? body, required Duration timeout}) async {
    sent.add((method: method, url: url, headers: headers, body: body == null ? null : utf8.decode(body)));
    return response;
  }

  @override
  void close() {}
}

const _config = {
  'deviceId': 'd', 'tenantId': 't', 'companyIds': ['c'], 'establishmentId': 'e', 'establishmentName': 'Loja', 'name': 'Recepção',
  'scopeRevision': 1, 'heartbeatIntervalSeconds': 300, 'serverTime': '2026-12-22T12:00:00.000Z',
};

void main() {
  group('HttpDeviceApi com transporte trocado', () {
    test('usa o transporte dado: método, URL, Bearer, contrato e a hora do servidor', () async {
      final t = _FakeTransport(TransportResponse(status: 200, body: jsonEncode(_config), date: DateTime.utc(2026, 12, 22, 12, 0, 5)));
      final api = HttpDeviceApi('https://api.exemplo.com.br', transport: t);
      final c = await api.config('tok');
      expect(c.name, 'Recepção');
      final s = t.sent.single;
      expect([s.method, s.url.toString()], ['GET', 'https://api.exemplo.com.br/v1/device/config']);
      expect(s.headers['authorization'], 'Bearer tok');
      expect(s.headers['x-contract-version'], '1');
      expect(api.lastServerDate, DateTime.utc(2026, 12, 22, 12, 0, 5));
    });

    test('corpo JSON e content-type no POST', () async {
      final t = _FakeTransport(const TransportResponse(status: 201, body: '{"deviceId":"d","tenantId":"t","companyId":"c","establishmentId":"e","scopeRevision":1}'));
      final api = HttpDeviceApi('https://api.exemplo.com.br', transport: t);
      await api.activate(activationCode: 'K7QM3XPA', publicKey: const PublicJwk(x: 'X', y: 'Y'), appVersion: '1', os: 'web');
      expect(t.sent.single.headers['content-type'], 'application/json; charset=utf-8');
      expect(jsonDecode(t.sent.single.body!)['platform'], {'os': 'web', 'model': null, 'sdkInt': null});
    });

    test('429 com retry-after vira rateLimited com a espera', () async {
      final t = _FakeTransport(const TransportResponse(status: 429, body: '', retryAfter: '30'));
      final api = HttpDeviceApi('https://api.exemplo.com.br', transport: t);
      await expectLater(api.config('tok'), throwsA(isA<DeviceApiFailure>().having((f) => f.retryAfter, 'retryAfter', const Duration(seconds: 30))));
    });
  });

  group('transporte web (fetch injetável)', () {
    test('lê status, corpo e os headers date, x-request-id e retry-after', () async {
      late ({String method, String url, Map<String, String> headers, List<int>? body}) got;
      final t = WebDeviceHttpTransport(fetch: (method, url, headers, body, timeout) async {
        got = (method: method, url: url, headers: headers, body: body);
        return FetchResult(status: 200, body: '{}', header: (n) => {'date': 'Tue, 22 Dec 2026 12:00:05 GMT', 'x-request-id': 'req-9', 'retry-after': '7'}[n]);
      });
      final r = await t.send('POST', Uri.parse('https://api.exemplo.com.br/v1/device-events/batch'), headers: const {'authorization': 'Bearer x'}, body: utf8.encode('{}'), timeout: const Duration(seconds: 15));
      expect([got.method, got.url, got.headers['authorization'], utf8.decode(got.body!)], ['POST', 'https://api.exemplo.com.br/v1/device-events/batch', 'Bearer x', '{}']);
      expect([r.status, r.body, r.requestId, r.retryAfter], [200, '{}', 'req-9', '7']);
      expect(r.date, DateTime.utc(2026, 12, 22, 12, 0, 5));
    });

    test('sem resposta no prazo = rede (timeout)', () async {
      final t = WebDeviceHttpTransport(fetch: (m, u, h, b, timeout) => Completer<FetchResult>().future);
      await expectLater(
        t.send('GET', Uri.parse('https://x.com.br/v1/device/config'), headers: const {}, timeout: const Duration(milliseconds: 20)),
        throwsA(isA<DeviceApiFailure>().having((f) => f.kind, 'kind', DeviceApiFailureKind.network).having((f) => f.code, 'code', 'timeout')),
      );
    });

    test('fetch recusado (sem internet, CORS) = rede (fetch)', () async {
      final t = WebDeviceHttpTransport(fetch: (m, u, h, b, timeout) async => throw StateError('TypeError: Failed to fetch'));
      await expectLater(
        t.send('GET', Uri.parse('https://x.com.br/v1/device/config'), headers: const {}, timeout: const Duration(seconds: 1)),
        throwsA(isA<DeviceApiFailure>().having((f) => f.kind, 'kind', DeviceApiFailureKind.network).having((f) => f.code, 'code', 'fetch')),
      );
    });

    test('date ilegível não derruba a resposta', () async {
      final t = WebDeviceHttpTransport(fetch: (m, u, h, b, timeout) async => FetchResult(status: 200, body: '{}', header: (n) => n == 'date' ? 'ontem' : null));
      final r = await t.send('GET', Uri.parse('https://x.com.br/v1/device/config'), headers: const {}, timeout: const Duration(seconds: 1));
      expect(r.date, isNull);
    });
  });

  group('parseHttpDate', () {
    test('IMF-fixdate (RFC 9110)', () {
      expect(parseHttpDate('Tue, 22 Dec 2026 12:00:05 GMT'), DateTime.utc(2026, 12, 22, 12, 0, 5));
      expect(parseHttpDate('Sun, 06 Nov 1994 08:49:37 GMT'), DateTime.utc(1994, 11, 6, 8, 49, 37));
    });
    test('formatos fora do padrão = null', () {
      for (final bad in ['', 'ontem', '2026-12-22T12:00:05Z', 'Tue, 32 Dec 2026 12:00:05 GMT', 'Tue, 22 Foo 2026 12:00:05 GMT', 'Tue, 22 Dec 2026 25:00:05 GMT']) {
        expect(parseHttpDate(bad), isNull, reason: bad);
      }
    });
  });
}

