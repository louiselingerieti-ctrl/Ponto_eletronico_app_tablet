import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_api.dart';
import 'package:ponto_terminal/features/activation/application/terminal_state.dart';
import 'package:ponto_terminal/features/activation/application/use_cases/terminal_session.dart';
import 'package:ponto_terminal/features/activation/domain/device_assertion.dart';
import 'package:ponto_terminal/features/device_health/application/use_cases/evaluated_clock_monitor.dart';
import 'package:ponto_terminal/features/provisioning/domain/device_provisioning.dart';
import 'package:ponto_terminal/infrastructure/database/app_database.dart';

import '../support/activation_fakes.dart';
import '../support/fixtures.dart';
import '../support/storage_helpers.dart';

/// Sessão do terminal sobre o banco cifrado REAL (provisionamento, fila,
/// referência de relógio, incidentes). Só API, chave e perfil são simulados.
void main() {
  late TempStorage storage;
  late AppDatabase db;
  late Harness h;
  late FakeDeviceApi api;
  late DummyDeviceKey key;
  late InMemoryProfileStore profiles;
  late TerminalSession session;
  late List<TerminalState> seen;
  var jti = 0;

  setUp(() async {
    storage = TempStorage();
    db = await storage.openOrFail();
    h = Harness(db, start: DateTime.utc(2026, 11, 30, 17, 30));
    h.signals
      ..monotonicMs = 1000000
      ..bootCount = 7;
    api = FakeDeviceApi();
    key = DummyDeviceKey();
    profiles = InMemoryProfileStore();
    seen = [];
    session = TerminalSession(
      api: api,
      key: key,
      provisioning: h.provisioning,
      profiles: profiles,
      queue: h.queue,
      clock: EvaluatedClockMonitor(signals: h.signals, references: h.references),
      clockSignals: h.signals,
      clockReferences: h.references,
      incidents: h.incidents,
      newJti: () => 'jti-${(++jti).toString().padLeft(16, '0')}',
      now: () => h.now,
      appVersion: '0.2.0+2',
      os: 'android',
      model: 'Tablet Teste',
      sdkInt: 34,
    )..addListener(seen.add);
  });
  tearDown(() async {
    await db.close();
    storage.dispose();
  });

  Future<List<String>> incidentCodes() async => (await db.select(db.incidentsTable).get()).map((r) => r.code).toList();

  group('ativação', () {
    test('código certo: grava o escopo do servidor, baixa a configuração e fica pronto e conectado', () async {
      expect(await session.restore(), isA<NeedsActivation>());
      h.signals.wallUtc = FakeDeviceApi.serverTime; // relógio do tablet em dia com o servidor
      await session.activate('k7qm-3xpa');

      expect(api.calls.first, 'activate:K7QM3XPA', reason: 'envia o código limpo');
      expect(seen.whereType<Activating>().map((s) => s.step), [ActivationStep.creatingKey, ActivationStep.verifyingCode, ActivationStep.downloadingConfig]);
      final ready = session.state as Ready;
      expect(ready.online, isTrue);
      expect(ready.profile.name, 'Tablet da recepção');
      expect(ready.profile.establishmentName, 'Loja Centro');
      expect(ready.clockQuality, 'TRUSTED', reason: 'a hora do servidor virou referência do relógio');

      final p = (await h.provisioning.load())!;
      expect([p.deviceId, p.tenantId, p.establishmentId, p.status, p.scopeRevision], [FakeDeviceApi.deviceId, FakeDeviceApi.tenantId, FakeDeviceApi.establishmentId, DeviceStatus.active, 2]);
      expect(p.companyIds, {FakeDeviceApi.companyId});
      expect(api.lastHealth!.appVersion, '0.2.0+2');
      expect(await incidentCodes(), contains('DEVICE_ACTIVATED'));

      // Assinatura no formato do contrato, com o deviceId do servidor.
      final [h1, p1, s1] = api.assertions.single.split('.');
      expect(DeviceAssertion.signingInput(deviceId: FakeDeviceApi.deviceId, now: h.now, jti: 'jti-0000000000000001'), '$h1.$p1');
      expect(s1, isNotEmpty);
    });

    test('relógio do tablet 2 min atrás do servidor: sinaliza suspeita de desvio', () async {
      h.signals.wallUtc = FakeDeviceApi.serverTime.subtract(const Duration(minutes: 2));
      await session.activate('K7QM-3XPA');
      expect((session.state as Ready).clockQuality, 'DRIFT_SUSPECTED');
      expect(api.lastHealth!.clockQuality, 'DRIFT_SUSPECTED');
    });

    test('erros da ativação viram estados de tela; nada é gravado', () async {
      for (final (failure, expected) in [
        (const DeviceApiFailure(DeviceApiFailureKind.invalidCode), ActivationError.invalidCode),
        (const DeviceApiFailure(DeviceApiFailureKind.network), ActivationError.network),
        (const DeviceApiFailure(DeviceApiFailureKind.rateLimited, retryAfter: Duration(minutes: 7)), ActivationError.rateLimited),
        (const DeviceApiFailure(DeviceApiFailureKind.scopeInactive), ActivationError.scopeInactive),
        (const DeviceApiFailure(DeviceApiFailureKind.unexpected, code: 'x'), ActivationError.unexpected),
      ]) {
        api.activateResults.add(failure);
        await session.activate('K7QM-3XPA');
        final s = session.state as ActivationFailed;
        expect(s.error, expected);
        if (expected == ActivationError.rateLimited) expect(s.retryAfter, const Duration(minutes: 7));
      }
      expect(await h.provisioning.load(), isNull);
    });

    test('código incompleto nem chama o servidor; chave indisponível vira manutenção', () async {
      await session.activate('K7QM');
      expect(session.state, isA<ActivationFailed>());
      expect(api.calls, isEmpty);
      key.failEnsure = StateError('keystore');
      await session.activate('K7QM-3XPA');
      expect((session.state as Maintenance).code, 'DEVICE_KEY_UNAVAILABLE');
      expect(api.calls, isEmpty);
    });

    test('já ativado: não ativa de novo por cima', () async {
      await session.activate('K7QM-3XPA');
      api.calls.clear();
      await session.activate('ABCD-EFGH');
      expect(api.calls.where((c) => c.startsWith('activate')), isEmpty);
    });

    test('servidor ativou mas a configuração falhou por rede: fica ativado e sem conexão', () async {
      api.configResults.add(const DeviceApiFailure(DeviceApiFailureKind.network));
      await session.activate('K7QM-3XPA');
      expect((await h.provisioning.load())!.status, DeviceStatus.active);
      expect((session.state as Ready).online, isFalse);
    });
  });

  group('sincronização', () {
    setUp(() async {
      await session.activate('K7QM-3XPA');
      api.calls.clear();
    });

    test('reaproveita o token enquanto vale; troca perto de vencer', () async {
      await session.sync();
      expect(api.calls.where((c) => c == 'token'), isEmpty);
      h.now = h.now.add(const Duration(minutes: 9, seconds: 30));
      await session.sync();
      expect(api.calls.where((c) => c == 'token'), hasLength(1));
    });

    test('relógio do tablet 1 h atrasado: assina com a hora estimada do servidor', () async {
      api
        ..serverAhead = const Duration(hours: 1)
        ..deviceNow = () => h.now;
      h.now = h.now.add(const Duration(minutes: 10));
      await session.sync(); // aprende a diferença com a resposta
      h.now = h.now.add(const Duration(minutes: 10)); // força novo token
      await session.sync();
      final payload = api.assertions.last.split('.')[1];
      final iat = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(payload))))['iat'] as int;
      expect(iat, h.now.add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000);
    });

    test('token recusado: pede outro uma vez e segue', () async {
      api.configResults.add(const DeviceApiFailure(DeviceApiFailureKind.tokenInvalid));
      await session.sync();
      expect(api.calls.where((c) => c == 'token'), hasLength(1));
      expect((session.state as Ready).online, isTrue);
    });

    test('assinatura repetida: gera outra assinatura e segue', () async {
      h.now = h.now.add(const Duration(minutes: 10));
      api.tokenResults.add(const DeviceApiFailure(DeviceApiFailureKind.assertionReplayed));
      await session.sync();
      expect(api.calls.where((c) => c == 'token'), hasLength(2));
      expect(api.assertions.toSet(), hasLength(api.assertions.length), reason: 'jti novo a cada tentativa');
      expect((session.state as Ready).online, isTrue);
    });

    test('sem rede: continua ativado, sem conexão, e tenta de novo mais cedo', () async {
      api.configResults.add(const DeviceApiFailure(DeviceApiFailureKind.network));
      final wait = await session.sync();
      expect((session.state as Ready).online, isFalse);
      expect(wait, TerminalSession.retryAfterFailure);
    });

    test('suspenso: bloqueia, grava o estado e volta sozinho quando reativado', () async {
      h.now = h.now.add(const Duration(minutes: 10));
      api.tokenResults.add(const DeviceApiFailure(DeviceApiFailureKind.suspended));
      expect(await session.sync(), isNotNull, reason: 'continua consultando');
      expect((session.state as Blocked).reason, BlockedReason.suspended);
      expect((await h.provisioning.load())!.status, DeviceStatus.suspended);
      expect((await session.restore() as Blocked).reason, BlockedReason.suspended, reason: 'persistido para o próximo boot');

      await session.sync();
      expect(session.state, isA<Ready>());
      expect((await h.provisioning.load())!.status, DeviceStatus.active);
    });

    test('companhia ou estabelecimento desativado: bloqueia e volta sozinho', () async {
      api.configResults.add(const DeviceApiFailure(DeviceApiFailureKind.scopeInactive));
      await session.sync();
      expect((session.state as Blocked).reason, BlockedReason.scopeInactive);
      await session.sync();
      expect(session.state, isA<Ready>());
    });

    test('revogado é final: para de chamar o servidor, inclusive depois de reiniciar', () async {
      api.configResults.add(const DeviceApiFailure(DeviceApiFailureKind.revoked));
      expect(await session.sync(), isNull);
      expect((session.state as Blocked).reason, BlockedReason.revoked);
      api.calls.clear();
      expect(await session.sync(), isNull);
      expect((await session.restore() as Blocked).reason, BlockedReason.revoked);
      expect(api.calls, isEmpty);
      expect(await incidentCodes(), contains('DEVICE_REVOKED'));
    });

    test('servidor não reconhece a chave: manutenção com incidente', () async {
      h.now = h.now.add(const Duration(minutes: 10));
      api.tokenResults.add(const DeviceApiFailure(DeviceApiFailureKind.credentialsInvalid, requestId: 'req-1'));
      await session.sync();
      expect((session.state as Maintenance).code, 'DEVICE_NOT_RECOGNIZED');
      expect(await incidentCodes(), contains('DEVICE_NOT_RECOGNIZED'));
    });

    test('duas sincronizações ao mesmo tempo viram uma só', () async {
      await Future.wait([session.sync(), session.sync(), session.sync()]);
      expect(api.calls.where((c) => c.startsWith('config')), hasLength(1));
    });

    test('heartbeat informa as marcações guardadas no tablet', () async {
      final out = await h.registerPunch().execute(syntheticRequest(tenantId: FakeDeviceApi.tenantId, companyId: FakeDeviceApi.companyId));
      expect(out.runtimeType.toString(), contains('Recorded'));
      await session.sync();
      expect(api.lastHealth!.pendingCount, 1);
      expect((session.state as Ready).pendingCount, 1);
    });
  });

  group('marca da empresa', () {
    DeviceConfig cfg({String name = 'Loja A1', String? logo}) => DeviceConfig(
          deviceId: FakeDeviceApi.deviceId,
          tenantId: FakeDeviceApi.tenantId,
          companyIds: {FakeDeviceApi.companyId},
          establishmentId: FakeDeviceApi.establishmentId,
          establishmentName: 'Loja Centro',
          name: 'Tablet da recepção',
          scopeRevision: 2,
          heartbeatInterval: const Duration(minutes: 5),
          serverTime: FakeDeviceApi.serverTime,
          companyName: name,
          companyLogoVersion: logo,
        );
    final png1 = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1]);
    final png2 = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 2]);

    test('na ativação já traz o nome e a logo; só baixa de novo quando a logo muda', () async {
      api.configResults.add(cfg(logo: 'v1'));
      api.logoResults.add(CompanyLogo(bytes: png1, version: 'v1'));
      await session.activate('K7QM-3XPA');
      final p = (session.state as Ready).profile;
      expect([p.companyName, p.logoVersion, p.logo], ['Loja A1', 'v1', png1]);
      expect(profiles.profile!.logo, png1, reason: 'fica gravada para o próximo início');

      api.calls.clear();
      api.configResults.add(cfg(logo: 'v1'));
      await session.sync();
      expect(api.calls, isNot(contains('logo')), reason: 'mesma versão: não baixa de novo');
      expect((session.state as Ready).profile.logo, png1);

      api.configResults.add(cfg(name: 'Loja A1 Matriz', logo: 'v2'));
      api.logoResults.add(CompanyLogo(bytes: png2, version: 'v2'));
      await session.sync();
      final after = (session.state as Ready).profile;
      expect([after.companyName, after.logoVersion, after.logo], ['Loja A1 Matriz', 'v2', png2]);

      api.configResults.add(cfg(logo: null));
      await session.sync();
      expect((session.state as Ready).profile.logo, isNull, reason: 'logo removida no portal');
    });

    test('falha ao baixar a logo não atrapalha: fica a anterior e tenta no próximo contato', () async {
      api.configResults.add(cfg(logo: 'v1'));
      api.logoResults.add(CompanyLogo(bytes: png1, version: 'v1'));
      await session.activate('K7QM-3XPA');

      api.configResults.add(cfg(logo: 'v2'));
      api.logoResults.add(const DeviceApiFailure(DeviceApiFailureKind.network));
      await session.sync();
      final ready = session.state as Ready;
      expect(ready.online, isTrue);
      expect([ready.profile.logoVersion, ready.profile.logo], ['v1', png1]);

      api.calls.clear();
      api.configResults.add(cfg(logo: 'v2'));
      api.logoResults.add(CompanyLogo(bytes: png2, version: 'v2'));
      await session.sync();
      expect(api.calls, contains('logo'));
      expect((session.state as Ready).profile.logo, png2);
    });

    test('servidor que ainda não manda a empresa: fica a marca padrão, sem pedir logo', () async {
      await session.activate('K7QM-3XPA');
      expect((session.state as Ready).profile.companyName, '');
      expect(api.calls, isNot(contains('logo')));
    });
  });
}
