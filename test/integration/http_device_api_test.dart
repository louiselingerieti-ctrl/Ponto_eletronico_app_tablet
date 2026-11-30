import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/activation/adapters/outbound/http_device_api.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_api.dart';
import 'package:ponto_terminal/features/activation/domain/device_assertion.dart';

/// Cliente HTTP contra um servidor local que responde como o backend.
void main() {
  late HttpServer server;
  late HttpDeviceApi api;
  late List<({String method, String path, Map<String, String> headers, Object? body})> received;
  late Future<void> Function(HttpRequest) respond;

  setUp(() async {
    received = [];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final text = await utf8.decoder.bind(req).join();
      final headers = <String, String>{};
      req.headers.forEach((k, v) => headers[k] = v.join(','));
      received.add((method: req.method, path: req.uri.path, headers: headers, body: text.isEmpty ? null : jsonDecode(text)));
      await respond(req);
    });
    api = HttpDeviceApi('http://127.0.0.1:${server.port}');
  });
  tearDown(() async {
    api.close();
    await server.close(force: true);
  });

  Future<void> Function(HttpRequest) json(int status, Object body, {Map<String, String> headers = const {}}) => (req) async {
        req.response.statusCode = status;
        req.response.headers.contentType = ContentType.json;
        headers.forEach(req.response.headers.set);
        req.response.write(jsonEncode(body));
        await req.response.close();
      };
  Map<String, Object> error(String code) => {
        'error': {'code': code, 'message': 'x', 'requestId': 'req-1'}
      };

  test('ativação: corpo do contrato, só a chave pública, sem cookie', () async {
    respond = json(201, {'deviceId': 'd', 'tenantId': 't', 'companyId': 'c', 'establishmentId': 'e', 'scopeRevision': 1});
    final r = await api.activate(activationCode: 'K7QM3XPA', publicKey: const PublicJwk(x: 'X', y: 'Y'), appVersion: '0.2.0+2', os: 'android', model: 'M', sdkInt: 34);
    expect(r.deviceId, 'd');
    final req = received.single;
    expect([req.method, req.path], ['POST', '/v1/devices/activate']);
    expect(req.body, {
      'activationCode': 'K7QM3XPA',
      'devicePublicKey': {'kty': 'EC', 'crv': 'P-256', 'x': 'X', 'y': 'Y'},
      'appVersion': '0.2.0+2',
      'platform': {'os': 'android', 'model': 'M', 'sdkInt': 34},
    });
    expect(req.headers.containsKey('cookie'), isFalse);
    expect(req.headers['x-contract-version'], '1');
  });

  test('rotas com token: Authorization Bearer e leitura das respostas', () async {
    respond = (req) async {
      final body = switch (req.uri.path) {
        '/v1/device/config' => {
            'deviceId': 'd',
            'tenantId': 't',
            'companyIds': ['c'],
            'establishmentId': 'e',
            'establishmentName': 'Loja Centro',
            'name': 'Tablet',
            'scopeRevision': 3,
            'status': 'ACTIVE',
            'heartbeatIntervalSeconds': 300,
            'offlinePolicy': {'rosterMaxAgeHours': null, 'warnAfterHours': null},
            'serverTime': '2026-11-30T17:32:00.000Z',
          },
        _ => {'nextHeartbeatInSeconds': 300, 'serverTime': '2026-11-30T17:32:00.000Z'},
      };
      await json(200, body)(req);
    };
    final cfg = await api.config('tok');
    expect([cfg.name, cfg.establishmentName, cfg.scopeRevision, cfg.heartbeatInterval], ['Tablet', 'Loja Centro', 3, const Duration(minutes: 5)]);
    final ack = await api.health('tok', const HealthReport(appVersion: '1', pendingCount: 2, clockQuality: 'TRUSTED'));
    expect(ack.serverTime, DateTime.utc(2026, 11, 30, 17, 32));
    expect(received.map((r) => r.headers['authorization']), ['Bearer tok', 'Bearer tok']);
    expect(received.last.body, {'appVersion': '1', 'pendingCount': 2, 'clockQuality': 'TRUSTED', 'lastIncidentCodes': <String>[]});
  });

  test('códigos de erro do backend viram casos do terminal', () async {
    final cases = {
      (404, 'activation_code_invalid'): DeviceApiFailureKind.invalidCode,
      (422, 'device_scope_inactive'): DeviceApiFailureKind.scopeInactive,
      (401, 'device_scope_inactive'): DeviceApiFailureKind.scopeInactive,
      (401, 'device_suspended'): DeviceApiFailureKind.suspended,
      (401, 'device_revoked'): DeviceApiFailureKind.revoked,
      (401, 'device_token_invalid'): DeviceApiFailureKind.tokenInvalid,
      (401, 'device_credentials_invalid'): DeviceApiFailureKind.credentialsInvalid,
      (401, 'device_assertion_replayed'): DeviceApiFailureKind.assertionReplayed,
      (400, 'validation_failed'): DeviceApiFailureKind.unexpected,
      (503, 'unavailable'): DeviceApiFailureKind.network,
    };
    for (final MapEntry(key: (status, code), value: kind) in cases.entries) {
      respond = json(status, error(code));
      await expectLater(api.config('t'), throwsA(isA<DeviceApiFailure>().having((f) => f.kind, '$status $code', kind).having((f) => f.requestId, 'requestId', isNull)));
    }
  });

  test('aprende a diferença de relógio pelo header Date (inclusive em erro)', () async {
    expect(api.lastServerDate, isNull);
    respond = json(401, error('device_token_invalid'), headers: {'date': HttpDate.format(DateTime.now().toUtc().add(const Duration(hours: 1)))});
    await expectLater(api.config('t'), throwsA(isA<DeviceApiFailure>()));
    expect(api.lastServerDate!.difference(DateTime.now().toUtc()).inMinutes, inInclusiveRange(59, 60));
  });

  test('429 traz o tempo de espera do Retry-After', () async {
    respond = json(429, error('rate_limited'), headers: {'retry-after': '420'});
    await expectLater(
      api.token(deviceId: 'd', tenantId: 't', signedAssertion: 'a.b.c'),
      throwsA(isA<DeviceApiFailure>().having((f) => f.kind, 'kind', DeviceApiFailureKind.rateLimited).having((f) => f.retryAfter, 'retryAfter', const Duration(minutes: 7))),
    );
  });

  test('resposta fora do contrato não passa como sucesso', () async {
    respond = json(200, {'deviceId': 'd'});
    await expectLater(api.config('t'), throwsA(isA<DeviceApiFailure>().having((f) => f.kind, 'kind', DeviceApiFailureKind.unexpected)));
  });

  test('servidor fora do ar = rede', () async {
    final port = server.port;
    await server.close(force: true);
    final dead = HttpDeviceApi('http://127.0.0.1:$port');
    await expectLater(dead.config('t'), throwsA(isA<DeviceApiFailure>().having((f) => f.kind, 'kind', DeviceApiFailureKind.network)));
    dead.close();
  });

  test('só HTTPS, salvo o próprio computador ou o emulador', () {
    expect(() => HttpDeviceApi('http://api-ponto.margemshop.com.br'), throwsArgumentError);
    expect(() => HttpDeviceApi('https://api-ponto.margemshop.com.br/v1'), throwsArgumentError, reason: 'sem caminho');
    HttpDeviceApi('https://api-ponto.margemshop.com.br').close();
    HttpDeviceApi('http://10.0.2.2:3000').close();
  });
}
