import 'dart:async';
import 'dart:convert';

import 'package:ponto_terminal/app/platform/web_prefs_store.dart';
import 'package:ponto_terminal/features/activation/adapters/outbound/browser_fetch.dart';
import 'package:ponto_terminal/features/activation/adapters/outbound/web_device_http_transport.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_api.dart';
import 'package:ponto_terminal/features/device_health/adapters/outbound/drift_device_health_stores.dart';
import 'package:ponto_terminal/features/provisioning/application/ports/device_credential_store.dart';
import 'package:ponto_terminal/infrastructure/database/terminal_storage_result.dart';
import 'package:ponto_terminal/infrastructure/database/terminal_storage_web.dart';
import 'package:ponto_terminal/infrastructure/database/web_instance_lock.dart';

import 'selftest.dart';

/// Marca "inicializado" em memória (o teste não mexe no armazenamento seguro de verdade).
class _Creds implements DeviceCredentialStore {
  bool initialized = false;
  @override
  Future<String?> readDatabaseKey() async => null;
  @override
  Future<void> writeDatabaseKey(String hexKey) async {}
  @override
  Future<bool> isStorageInitialized() async => initialized;
  @override
  Future<void> markStorageInitialized() async => initialized = true;
}

Future<void> main() async {
  final run = DateTime.now().microsecondsSinceEpoch;

  await check('banco: cria, grava, fecha e reabre com os dados', () async {
    final creds = _Creds();
    final name = 'selftest-$run';
    final first = await openWebTerminalStorage(credentials: creds, name: name);
    expectThat(first is StorageOpened, 'abriu: $first ${first is StorageBlocked ? '${first.reason} ${first.cause}' : ''}');
    final db = (first as StorageOpened).database;
    expectThat(first.createdNow, 'criado agora');
    await DriftIncidentLog(db).record('SELFTEST', at: DateTime.now());
    await db.close();
    expectThat(creds.initialized, 'marca de inicializado gravada');

    final again = await openWebTerminalStorage(credentials: creds, name: name);
    expectThat(again is StorageOpened && !again.createdNow, 'reabriu o mesmo banco: $again');
    final db2 = (again as StorageOpened).database;
    final n = await db2.customSelect("SELECT count(*) AS n FROM incidents WHERE code = 'SELFTEST'").getSingle();
    expectThat(n.read<int>('n') == 1, 'a ocorrência continua lá (${n.data})');
    await db2.close();
  });

  await check('banco: inicializado e sumiu → databaseMissing (nunca recria calado)', () async {
    final creds = _Creds()..initialized = true;
    final r = await openWebTerminalStorage(credentials: creds, name: 'selftest-nunca-criado-$run');
    expectThat(r is StorageBlocked && r.reason == StorageBlockReason.databaseMissing, 'bloqueou: $r');
  });

  await check('uma aba só: segunda trava recusada; solta e pega de novo', () async {
    final name = 'selftest-lock-$run';
    final a = await WebInstanceLock.tryAcquire(name);
    expectThat(a != null, 'primeira trava');
    // A trava precisa continuar com a primeira aba depois de um tempo, não só no instante.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final b = await WebInstanceLock.tryAcquire(name);
    expectThat(b == null, 'segunda trava recusada');
    await a!.release();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final c = await WebInstanceLock.tryAcquire(name);
    expectThat(c != null, 'depois de soltar, pega de novo');
    await c!.release();
  });

  await check('preferências no localStorage', () async {
    const p = WebPrefsStore();
    expectThat(await p.read('selftest-$run') == null, 'ausente = null');
    await p.write('selftest-$run', '{"a":1}');
    expectThat(await p.read('selftest-$run') == '{"a":1}', 'relê');
  });

  await check('fetch real: status, corpo e Date/x-request-id da resposta', () async {
    final t = WebDeviceHttpTransport(fetch: browserFetch);
    final r = await t.send('POST', Uri.base.resolve('/selftest/echo'), headers: const {'content-type': 'application/json', 'authorization': 'Bearer abc'}, body: utf8.encode('{"x":1}'), timeout: const Duration(seconds: 10));
    expectThat(r.status == 201, 'status ${r.status}');
    final echoed = jsonDecode(r.body) as Map<String, dynamic>;
    expectThat(echoed['method'] == 'POST' && echoed['auth'] == 'Bearer abc' && echoed['body'] == '{"x":1}', 'eco $echoed');
    expectThat(echoed['cookie'] == null, 'sem cookie');
    expectThat(r.requestId == 'req-selftest', 'x-request-id ${r.requestId}');
    expectThat(r.date != null && r.date!.difference(DateTime.now().toUtc()).inMinutes.abs() < 5, 'Date ${r.date}');
  });

  await check('fetch real: servidor que não responde no prazo = rede (timeout)', () async {
    final t = WebDeviceHttpTransport(fetch: browserFetch);
    try {
      await t.send('GET', Uri.base.resolve('/selftest/slow'), headers: const {}, timeout: const Duration(milliseconds: 300));
      throw StateError('não deu timeout');
    } on DeviceApiFailure catch (f) {
      expectThat(f.kind == DeviceApiFailureKind.network && f.code == 'timeout', 'falha ${f.kind} ${f.code}');
    }
  });

  await check('fetch real: endereço que recusa conexão = rede (fetch)', () async {
    final t = WebDeviceHttpTransport(fetch: browserFetch);
    try {
      await t.send('GET', Uri.parse('http://127.0.0.1:9/nada'), headers: const {}, timeout: const Duration(seconds: 5));
      throw StateError('não falhou');
    } on DeviceApiFailure catch (f) {
      expectThat(f.kind == DeviceApiFailureKind.network && f.code == 'fetch', 'falha ${f.kind} ${f.code}');
    }
  });

  publish();
}
