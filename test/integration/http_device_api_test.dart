import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/activation/adapters/outbound/http_device_api.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_api.dart';
import 'package:ponto_terminal/features/activation/domain/device_assertion.dart';
import 'package:ponto_terminal/features/face/application/ports/face_api.dart';
import 'package:ponto_terminal/features/face/domain/roster.dart';
import 'package:ponto_terminal/features/sync/application/ports/events_api.dart';
import 'package:ponto_terminal/features/sync/application/ports/sync_queue.dart';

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

  test('marca da empresa: nome e versão da logo na configuração; logo em base64; sem logo = 404 = null', () async {
    final png = [0x89, 0x50, 0x4E, 0x47, 7];
    var hasLogo = true;
    respond = (req) async {
      if (req.uri.path == '/v1/device/company-photo') {
        await (hasLogo
            ? json(200, {'mime': 'image/png', 'dataBase64': base64Encode(png), 'updatedAt': '2026-12-01T10:00:00.000Z'})
            : json(404, error('company_photo_not_found')))(req);
        return;
      }
      await json(200, {
        'deviceId': 'd', 'tenantId': 't', 'companyIds': ['c'], 'establishmentId': 'e', 'establishmentName': 'Loja Centro', 'name': 'Tablet',
        'scopeRevision': 3, 'status': 'ACTIVE', 'heartbeatIntervalSeconds': 300, 'serverTime': '2026-11-30T17:32:00.000Z',
        'companyName': ' Loja A1 ', 'companyPhotoUpdatedAt': '2026-12-01T10:00:00.000Z',
        'settingsPin': {
          'algorithm': 'pbkdf2-sha256', 'iterations': 60000, 'saltBase64': 'AAECAwQFBgcICQoLDA0ODw==',
          'hashBase64': 'lbmAcntBHY0KoNXTgvxyixbEr1MQN6Aj1Q8FllRWcbE=', 'updatedAt': '2026-12-08T13:00:00.000Z',
        },
      })(req);
    };
    final cfg = await api.config('tok');
    expect([cfg.companyName, cfg.companyLogoVersion], ['Loja A1', '2026-12-01T10:00:00.000Z']);
    expect([cfg.settingsPin!.iterations, cfg.settingsPin!.salt.length, cfg.settingsPin!.hash.length], [60000, 16, 32]);
    final logo = await api.companyLogo('tok');
    expect([logo!.bytes, logo.version], [png, '2026-12-01T10:00:00.000Z']);
    expect(received.last.headers['authorization'], 'Bearer tok');
    hasLogo = false;
    expect(await api.companyLogo('tok'), isNull);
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

  group('facial e eventos (contrato facial v1)', () {
    test('lote de eventos: payload como TEXTO + sha256; resultados por item', () async {
      respond = json(200, {
        'results': [
          {'index': 0, 'eventId': 'e1', 'status': 'ACCEPTED', 'code': null, 'serverReceivedAt': '2026-12-01T11:02:34.000Z', 'punch': {'id': 'p', 'kind': 'entry', 'workDate': '2026-12-01'}},
          {'index': 1, 'eventId': null, 'status': 'REJECTED', 'code': 'payload_invalid', 'serverReceivedAt': '2026-12-01T11:02:34.000Z'},
        ],
      });
      final r = await api.sendEvents('tok', const [
        OutboundEvent(eventId: 'e1', canonicalPayload: '{"a":1}', payloadSha256: 'ab', attempts: 0),
        OutboundEvent(eventId: 'e2', canonicalPayload: '{"b":"ç"}', payloadSha256: 'cd', attempts: 2),
      ]);
      final req = received.single;
      expect([req.method, req.path, req.headers['authorization']], ['POST', '/v1/device-events/batch', 'Bearer tok']);
      expect(req.body, {
        'events': [
          {'payload': '{"a":1}', 'payloadSha256': 'ab'},
          {'payload': '{"b":"ç"}', 'payloadSha256': 'cd'},
        ],
      });
      expect(r.map((e) => (e.index, e.eventId, e.status, e.code)), [(0, 'e1', EventResultStatus.accepted, null), (1, null, EventResultStatus.rejected, 'payload_invalid')]);
    });

    test('400 do lote chega com o status', () async {
      respond = json(400, error('batch_too_large'));
      await expectLater(api.sendEvents('tok', const []), throwsA(isA<DeviceApiFailure>().having((f) => f.status, 'status', 400).having((f) => f.code, 'code', 'batch_too_large')));
    });

    test('roster: manifest sem sinceRevision para SNAPSHOT; items com os parâmetros; applied 200 ou 204', () async {
      final queries = <Map<String, String>>[];
      respond = (req) async {
        queries.add(req.uri.queryParameters);
        switch (req.uri.path) {
          case '/v1/device/roster/manifest':
            await json(200, {
              'rosterRevision': 43, 'baseRevision': 0, 'mode': 'SNAPSHOT', 'itemCount': 2, 'scopeRevision': 2,
              'model': {'version': 'sface-2021dec-fp32', 'templateFormat': 'f32le-128-l2'}, 'issuedAt': '2026-12-01T11:00:00.000Z',
            })(req);
          case '/v1/device/roster/items':
            await json(200, {
              'items': [
                {'op': 'UPSERT', 'revision': 41, 'credentialId': 'c1', 'version': 2, 'personId': 'p', 'employmentLinkId': 'l', 'companyId': 'co', 'displayName': 'Maria S.', 'modelVersion': 'sface-2021dec-fp32', 'template': 'AAAA'},
                {'op': 'REVOKE', 'revision': 42, 'credentialId': 'c0', 'version': 1},
              ],
              'page': {'nextCursor': null},
            })(req);
          default:
            await json(200, {'rosterRevision': 43})(req);
        }
      };
      final m = await api.rosterManifest('tok', sinceRevision: 0);
      expect([m.rosterRevision, m.mode, m.itemCount, m.scopeRevision, m.modelVersion], [43, RosterMode.snapshot, 2, 2, 'sface-2021dec-fp32']);
      await api.rosterManifest('tok', sinceRevision: 40);
      final page = await api.rosterItems('tok', sinceRevision: 0, rosterRevision: 43, limit: 100);
      expect(page.items.first, isA<RosterUpsertDto>().having((u) => u.displayName, 'displayName', 'Maria S.'));
      expect(page.items.last, isA<RosterRevokeDto>().having((u) => u.credentialId, 'credentialId', 'c0'));
      expect(page.nextCursor, isNull);
      await api.rosterApplied('tok', 43);
      expect(queries.take(3), [
        {'features': 'codes'},
        {'sinceRevision': '40', 'features': 'codes'},
        {'sinceRevision': '0', 'rosterRevision': '43', 'limit': '100', 'features': 'codes'},
      ]);
      expect(received.last.body, {'rosterRevision': 43});
      // 204 sem corpo também é sucesso (qualquer 2xx).
      respond = (req) async {
        req.response.statusCode = 204;
        await req.response.close();
      };
      await api.rosterApplied('tok', 44);
    });

    test('roster: UPSERT_CODE e REVOKE_CODE viram DTOs de código', () async {
      respond = json(200, {
        'items': [
          {'op': 'UPSERT_CODE', 'revision': 41, 'codeId': 'k1', 'version': 2, 'personId': 'p', 'employmentLinkId': 'l', 'companyId': 'co', 'displayName': 'Maria S.', 'salt': '0123456789abcdef0123456789abcdef', 'codeSha256': 'a' * 64},
          {'op': 'REVOKE_CODE', 'revision': 42, 'codeId': 'k0', 'version': 1},
        ],
        'page': {'nextCursor': null},
      });
      final page = await api.rosterItems('tok', sinceRevision: 0, rosterRevision: 43);
      expect(page.items.first, isA<RosterUpsertCodeDto>().having((u) => u.codeId, 'codeId', 'k1').having((u) => u.salt, 'salt', '0123456789abcdef0123456789abcdef').having((u) => u.codeSha256, 'codeSha256', 'a' * 64));
      expect(page.items.last, isA<RosterRevokeCodeDto>().having((u) => u.codeId, 'codeId', 'k0').having((u) => u.version, 'version', 1));
    });

    test('roster: parse de op desconhecido continua erro de contrato', () async {
      respond = json(200, {
        'items': [{'op': 'UPSERT_PIN', 'revision': 41}],
        'page': {'nextCursor': null},
      });
      await expectLater(api.rosterItems('tok', sinceRevision: 0, rosterRevision: 43), throwsA(isA<DeviceApiFailure>().having((f) => f.code, 'code', 'invalid_response:op')));
    });

    test('roster: UPSERT_CODE com hash malformado é erro de contrato', () async {
      respond = json(200, {
        'items': [
          {'op': 'UPSERT_CODE', 'revision': 41, 'codeId': 'k1', 'version': 2, 'personId': 'p', 'employmentLinkId': 'l', 'companyId': 'co', 'displayName': 'Maria S.', 'salt': 'xyz', 'codeSha256': 'abc'},
        ],
        'page': {'nextCursor': null},
      });
      await expectLater(api.rosterItems('tok', sinceRevision: 0, rosterRevision: 43), throwsA(isA<DeviceApiFailure>()));
    });

    test('foto: PUT /v1/device-events/<id>/photo com dataBase64; 200 ok, 404 notFound, 422/409 rejected', () async {
      final paths = <String>[];
      var status = 200;
      respond = (req) async {
        paths.add('${req.method} ${req.uri.path}');
        await json(status, status == 200 ? {'status': 'stored'} : error(status == 404 ? 'event_not_found' : 'photo_hash_mismatch'))(req);
      };
      final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 1]);
      expect(await api.putEventPhoto('tok', 'e1', jpeg), PhotoUploadResult.ok);
      expect(received.last.body, {'dataBase64': base64Encode(jpeg)});
      expect(paths.last, 'PUT /v1/device-events/e1/photo');
      status = 404;
      expect(await api.putEventPhoto('tok', 'e1', jpeg), PhotoUploadResult.notFound);
      status = 422;
      expect(await api.putEventPhoto('tok', 'e1', jpeg), PhotoUploadResult.rejected);
      status = 409;
      expect(await api.putEventPhoto('tok', 'e1', jpeg), PhotoUploadResult.rejected);
      status = 503;
      await expectLater(api.putEventPhoto('tok', 'e1', jpeg), throwsA(isA<DeviceApiFailure>()));
    });
  });
}
