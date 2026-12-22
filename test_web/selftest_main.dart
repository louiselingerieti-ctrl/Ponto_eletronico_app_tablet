import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'package:ponto_terminal/app/platform/web_prefs_store.dart';
import 'package:ponto_terminal/features/activation/adapters/outbound/browser_fetch.dart';
import 'package:ponto_terminal/features/activation/adapters/outbound/web_crypto_device_key.dart';
import 'package:ponto_terminal/features/activation/adapters/outbound/web_device_http_transport.dart';
import 'package:ponto_terminal/features/activation/adapters/outbound/web_key_store.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_api.dart';
import 'package:ponto_terminal/features/activation/domain/device_assertion.dart';
import 'package:ponto_terminal/features/device_health/adapters/outbound/drift_device_health_stores.dart';
import 'package:ponto_terminal/features/provisioning/application/ports/device_credential_store.dart';
import 'package:ponto_terminal/infrastructure/database/terminal_storage_result.dart';
import 'package:ponto_terminal/infrastructure/database/terminal_storage_web.dart';
import 'package:ponto_terminal/infrastructure/database/web_instance_lock.dart';

import 'camera_checks.dart';
import 'es256_verify.dart';
import 'face_checks.dart';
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
  WidgetsFlutterBinding.ensureInitialized(); // canais de plataforma (motor facial)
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

  await check('banco: marca "inicializado" sumiu e o banco ficou → abre o mesmo, com os dados, e remarca', () async {
    final name = 'selftest-marca-$run';
    final first = await openWebTerminalStorage(credentials: _Creds(), name: name);
    final db = (first as StorageOpened).database;
    await DriftIncidentLog(db).record('FILA', at: DateTime.now());
    await db.close();

    final semMarca = _Creds(); // localStorage limpo à parte
    final again = await openWebTerminalStorage(credentials: semMarca, name: name);
    expectThat(again is StorageOpened, 'abriu: $again');
    final db2 = (again as StorageOpened).database;
    final n = await db2.customSelect("SELECT count(*) AS n FROM incidents WHERE code = 'FILA'").getSingle();
    expectThat(n.read<int>('n') == 1, 'o que estava no banco continua lá (${n.data})');
    expectThat(semMarca.initialized, 'remarcou');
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

  await check('chave do terminal: a mesma depois de recarregar (outro objeto, mesmo IndexedDB)', () async {
    final db = 'selftest-keys-$run';
    final a = await WebCryptoDeviceKey(database: db).ensure();
    final again = await WebCryptoDeviceKey(database: db).ensure();
    final b = await WebCryptoDeviceKey(database: db).ensure();
    expectThat(a.publicKey.x == b.publicKey.x && a.publicKey.y == b.publicKey.y && again.publicKey.x == a.publicKey.x, 'mesma JWK');
    expectThat(base64Url.decode(base64Url.normalize(a.publicKey.x)).length == 32 && base64Url.decode(base64Url.normalize(a.publicKey.y)).length == 32, 'x e y com 32 bytes');
    expectThat(!a.hardwareBacked, 'hardwareBacked = false no navegador');
    final other = await WebCryptoDeviceKey(database: '$db-outro').ensure();
    expectThat(other.publicKey.x != a.publicKey.x, 'outro banco = outra chave');
  });

  await check('chave do terminal: assinatura r‖s de 64 bytes que outra implementação confere', () async {
    final key = WebCryptoDeviceKey(database: 'selftest-keys-$run');
    final info = await key.ensure();
    final input = DeviceAssertion.signingInput(deviceId: 'dev-selftest', now: DateTime.now(), jti: 'jti-selftest-0000001');
    final sig = await key.sign(Uint8List.fromList(utf8.encode(input)));
    expectThat(sig.length == 64, '64 bytes (${sig.length})');
    expectThat(verifyEs256(info.publicKey, utf8.encode(input), sig), 'pointycastle confere a assinatura');
    expectThat(!verifyEs256(info.publicKey, utf8.encode('$input.'), sig), 'texto alterado não confere');
    expectThat(DeviceAssertion.compact(input, sig).split('.').length == 3, 'JWS compacto');
  });

  await check('chave do terminal: a privada não sai do navegador (não exportável)', () async {
    await WebCryptoDeviceKey(database: 'selftest-keys-$run').ensure();
    final pair = (await WebKeyStore('selftest-keys-$run').read(WebCryptoDeviceKey.entry))! as JSObject;
    expectThat(!pair.getProperty<web.CryptoKey>('privateKey'.toJS).extractable, 'privada com extractable = false');
    expectThat(pair.getProperty<web.CryptoKey>('publicKey'.toJS).extractable, 'pública exportável');
  });

  await faceChecks();
  await cameraChecks();

  publish();
}
