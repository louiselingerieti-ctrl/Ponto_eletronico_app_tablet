import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/infrastructure/database/instance_lock.dart';
import 'package:ponto_terminal/infrastructure/database/terminal_storage.dart';

import '../support/fixtures.dart';
import '../support/storage_helpers.dart';

void main() {
  late TempStorage s;
  setUp(() => s = TempStorage());
  tearDown(() => s.dispose());

  test('primeira abertura cria chave, banco e marca inicialização', () async {
    final r = await s.open();
    expect(r, isA<StorageOpened>());
    expect((r as StorageOpened).createdNow, isTrue);
    expect(s.credentials.key, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(s.credentials.initialized, isTrue);
    await r.database.close();
  });

  test('arquivo é cifrado: sem cabeçalho SQLite nem texto do payload', () async {
    final db = await s.openOrFail();
    final h = Harness(db);
    await h.provisioning.save(syntheticProvisioning());
    await h.registerPunch().execute(syntheticRequest());
    await db.close();

    final bytes = s.dbFile.readAsBytesSync();
    expect(String.fromCharCodes(bytes.sublist(0, 15)), isNot('SQLite format 3'));
    final latin = String.fromCharCodes(bytes);
    expect(latin.contains(companyA1), isFalse);
    expect(latin.contains('punch_events'), isFalse);
  });

  test('chave errada é recusada e não altera o arquivo', () async {
    final db = await s.openOrFail();
    await db.close();
    final before = s.dbFile.readAsBytesSync();
    s.credentials.key = 'f' * 64;
    final r = await s.open();
    expect(r, isA<StorageBlocked>());
    expect((r as StorageBlocked).reason, StorageBlockReason.keyRejected);
    expect(s.dbFile.readAsBytesSync(), before);
  });

  test('chave perdida com banco existente BLOQUEIA e preserva o arquivo', () async {
    final db = await s.openOrFail();
    final h = Harness(db);
    await h.provisioning.save(syntheticProvisioning());
    await h.registerPunch().execute(syntheticRequest());
    await db.close();
    final size = s.dbFile.lengthSync();

    s.credentials.key = null; // ex.: reinstalação apagou o Keystore
    final r = await s.open();
    expect((r as StorageBlocked).reason, StorageBlockReason.keyLost);
    expect(s.dbFile.existsSync(), isTrue);
    expect(s.dbFile.lengthSync(), size);
    expect(s.credentials.key, isNull, reason: 'não pode gerar chave nova');
  });

  test('banco sumiu depois de inicializado BLOQUEIA (não recria em silêncio)', () async {
    final db = await s.openOrFail();
    await db.close();
    for (final f in s.dir.listSync()) {
      f.deleteSync();
    }
    final r = await s.open();
    expect((r as StorageBlocked).reason, StorageBlockReason.databaseMissing);
    expect(s.dbFile.existsSync(), isFalse);
  });

  test('primeira instalação interrompida (chave sem marca) recupera', () async {
    s.credentials.key = generateDatabaseKey();
    final r = await s.open();
    expect(r, isA<StorageOpened>());
    await (r as StorageOpened).database.close();
  });

  test('armazenamento seguro indisponível BLOQUEIA', () async {
    s.credentials.unavailable = true;
    final r = await s.open();
    expect((r as StorageBlocked).reason, StorageBlockReason.keyStoreUnavailable);
    expect(s.dbFile.existsSync(), isFalse);
  });

  test('reabrir não recria schema e preserva dados', () async {
    var db = await s.openOrFail();
    await Harness(db).provisioning.save(syntheticProvisioning());
    await db.close();
    final r = await s.open();
    expect((r as StorageOpened).createdNow, isFalse);
    expect(await Harness(r.database).provisioning.load(), isNotNull);
    db = r.database;
    final v = await db.customSelect('PRAGMA user_version').getSingle();
    expect(v.data.values.first, 1);
    await db.close();
  });

  test('lock de instância única impede segunda instância', () async {
    final lockFile = File('${s.dir.path}/terminal.lock');
    final first = await InstanceLock.tryAcquire(lockFile);
    expect(first, isNotNull);
    // Windows (host destes testes): lock vale por handle, então dá para testar no
    // mesmo processo. No Android o lock vale por processo.
    if (Platform.isWindows) {
      expect(await InstanceLock.tryAcquire(lockFile), isNull);
    }
    await first!.release();
    final again = await InstanceLock.tryAcquire(lockFile);
    expect(again, isNotNull);
    await again!.release();
  });
}
