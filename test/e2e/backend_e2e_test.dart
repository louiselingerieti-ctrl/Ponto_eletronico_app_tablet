import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/activation/adapters/outbound/http_device_api.dart';
import 'package:ponto_terminal/features/activation/application/terminal_state.dart';
import 'package:ponto_terminal/features/activation/application/use_cases/terminal_session.dart';
import 'package:ponto_terminal/features/device_health/application/use_cases/evaluated_clock_monitor.dart';
import 'package:ponto_terminal/infrastructure/database/app_database.dart';
import 'package:uuid/uuid.dart';

import '../support/activation_fakes.dart';
import '../support/fixtures.dart';
import '../support/storage_helpers.dart';

/// Ensaio de ponta a ponta contra um backend LOCAL (dados sintéticos):
///   PONTO_E2E_API=http://127.0.0.1:3000 PONTO_E2E_EMAIL=... PONTO_E2E_PASSWORD=... PONTO_E2E_ORIGIN=http://localhost:5173
/// Sem essas variáveis o teste é pulado. URL que não seja local é recusada.
final _env = Platform.environment;
final _api = _env['PONTO_E2E_API'];
final _skip = _api == null ? 'defina PONTO_E2E_API (backend local) para o ensaio de ponta a ponta' : null;

/// "RH" pela API humana (cookie de sessão), para preparar e conferir.
class _Portal {
  _Portal(this.base, this.origin);
  final String base, origin;
  final _client = HttpClient();
  String? cookie, tenant;

  Future<(int, dynamic)> call(String method, String path, [Object? body]) async {
    final req = await _client.openUrl(method, Uri.parse('$base$path'));
    req.headers.set('origin', origin);
    if (cookie != null) req.headers.set('cookie', cookie!);
    if (tenant != null) req.headers.set('x-tenant-id', tenant!);
    if (body != null) {
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(body));
    }
    final res = await req.close();
    if (path.contains('sign-in')) cookie = res.cookies.map((c) => '${c.name}=${c.value}').join('; ');
    final text = await utf8.decoder.bind(res).join();
    return (res.statusCode, text.isEmpty ? null : jsonDecode(text));
  }

  Future<dynamic> ok(String method, String path, [Object? body]) async {
    final (status, json) = await call(method, path, body);
    if (status >= 300) throw StateError('$method $path → $status ${jsonEncode(json)}');
    return json;
  }
}

void main() {
  late TempStorage storage;
  late AppDatabase db;
  late Harness h;
  late _Portal rh;
  late TerminalSession session;
  late HttpDeviceApi api;
  late String companyId, establishmentId, deviceId;

  setUpAll(() async {
    if (_skip != null) return;
    final host = Uri.parse(_api!).host;
    if (!{'127.0.0.1', 'localhost'}.contains(host)) throw StateError('O ensaio só roda contra backend local (recebido: $host).');
    rh = _Portal(_api!, _env['PONTO_E2E_ORIGIN'] ?? 'http://localhost:5173');
    await rh.ok('POST', '/v1/auth/sign-in/email', {'email': _env['PONTO_E2E_EMAIL'], 'password': _env['PONTO_E2E_PASSWORD']});
    rh.tenant = (await rh.ok('GET', '/v1/me/memberships'))['items'][0]['tenantId'] as String;
    companyId = (await rh.ok('GET', '/v1/companies'))['items'][0]['id'] as String;
    final name = 'Loja E2E ${DateTime.now().millisecondsSinceEpoch}';
    establishmentId = (await rh.ok('POST', '/v1/companies/$companyId/establishments', {'name': name}))['id'] as String;
  });

  setUp(() async {
    if (_skip != null) return;
    storage = TempStorage();
    db = await storage.openOrFail();
    h = Harness(db, start: DateTime.now().toUtc());
    h.signals
      ..monotonicMs = 5000000
      ..bootCount = 3;
    api = HttpDeviceApi(_api!);
    session = TerminalSession(
      api: api,
      key: SoftwareDeviceKey(),
      provisioning: h.provisioning,
      profiles: InMemoryProfileStore(),
      queue: h.queue,
      clock: EvaluatedClockMonitor(signals: h.signals, references: h.references),
      clockSignals: h.signals,
      clockReferences: h.references,
      incidents: h.incidents,
      newJti: const Uuid().v4,
      now: () => DateTime.now().toUtc(),
      appVersion: '0.2.0+2',
      os: 'android',
      model: 'Ensaio E2E',
      sdkInt: 34,
    );
  });

  tearDown(() async {
    if (_skip != null) return;
    api.close();
    await db.close();
    storage.dispose();
  });

  test('tablet com o relógio 1 hora atrasado ainda ativa e obtém token', () async {
    final skewed = TerminalSession(
      api: api,
      key: SoftwareDeviceKey(),
      provisioning: h.provisioning,
      profiles: InMemoryProfileStore(),
      queue: h.queue,
      clock: EvaluatedClockMonitor(signals: h.signals, references: h.references),
      clockSignals: h.signals,
      clockReferences: h.references,
      incidents: h.incidents,
      newJti: const Uuid().v4,
      now: () => DateTime.now().toUtc().subtract(const Duration(hours: 1)),
      appVersion: '0.2.0+2',
      os: 'android',
    );
    final created = await rh.ok('POST', '/v1/companies/$companyId/devices', {'name': 'Tablet relógio errado ${DateTime.now().millisecondsSinceEpoch}', 'establishmentId': establishmentId});
    await skewed.activate(created['activationCode']['code'] as String);
    expect(skewed.state, isA<Ready>());
    expect((skewed.state as Ready).online, isTrue);
    await rh.ok('POST', '/v1/devices/${created['device']['id']}/revoke');
  }, skip: _skip);

  test('ativar → online no portal → suspender/reativar → escopo desativado → revogar', () async {
    // RH cadastra o terminal e recebe o código.
    final created = await rh.ok('POST', '/v1/companies/$companyId/devices', {'name': 'Tablet E2E ${DateTime.now().millisecondsSinceEpoch}', 'establishmentId': establishmentId});
    deviceId = created['device']['id'] as String;
    final code = created['activationCode']['code'] as String;

    // Tablet: código digitado em minúsculas, sem hífen.
    await session.activate(code.toLowerCase().replaceAll('-', ''));
    final ready = session.state as Ready;
    expect(ready.online, isTrue);
    expect(ready.profile.name, created['device']['name']);
    expect(ready.profile.establishmentName, startsWith('Loja E2E'));
    expect(ready.clockQuality, isNot('UNCERTAIN'), reason: 'a hora do servidor virou referência');

    // Portal: o terminal aparece ativo, online, com a saúde que o tablet mandou.
    final d = await rh.ok('GET', '/v1/devices/$deviceId');
    expect(d['status'], 'active');
    expect(d['connection'], 'online');
    expect(d['appVersion'], '0.2.0+2');
    expect(d['platform'], {'os': 'android', 'model': 'Ensaio E2E', 'sdk': 34});
    expect(d['health']['pendingCount'], 0);
    expect(d['pendingActivationCode'], isNull);

    // O mesmo código não ativa outro tablet.
    final (again, againBody) = await rh.call('POST', '/v1/devices/activate', {
      'activationCode': code,
      'devicePublicKey': (await SoftwareDeviceKey().ensure()).publicKey.toJson(),
      'appVersion': '1',
      'platform': {'os': 'android'},
    });
    expect([again, againBody['error']['code']], [404, 'activation_code_invalid']);

    // Suspender no portal → o tablet bloqueia; reativar → volta sozinho.
    await rh.ok('POST', '/v1/devices/$deviceId/suspend');
    await session.sync();
    expect((session.state as Blocked).reason, BlockedReason.suspended);
    await rh.ok('POST', '/v1/devices/$deviceId/reactivate');
    await session.sync();
    expect(session.state, isA<Ready>());

    // Estabelecimento desativado → bloqueia; reativado → volta.
    await rh.ok('POST', '/v1/establishments/$establishmentId/deactivate');
    await session.sync();
    expect((session.state as Blocked).reason, BlockedReason.scopeInactive);
    await rh.ok('POST', '/v1/establishments/$establishmentId/reactivate');
    await session.sync();
    expect(session.state, isA<Ready>());

    // Revogar → final: o tablet para de chamar a API.
    await rh.ok('POST', '/v1/devices/$deviceId/revoke');
    expect(await session.sync(), isNull);
    expect((session.state as Blocked).reason, BlockedReason.revoked);
  }, skip: _skip);
}
