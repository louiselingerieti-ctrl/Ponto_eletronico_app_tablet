import 'dart:io';

import 'package:drift/drift.dart' show Variable;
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
    expect(v.data.values.first, 3);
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

  group('migração v1 → v2 (roster facial)', () {
    /// Deixa o banco como um v1 real: sem as tabelas do roster e user_version 1.
    /// [partial] simula migração interrompida (só uma tabela chegou a ser criada).
    Future<void> downgradeToV1({bool partial = false}) async {
      final db = await s.openOrFail();
      final h = Harness(db);
      await h.provisioning.save(syntheticProvisioning());
      await h.registerPunch().execute(syntheticRequest());
      for (final t in ['face_roster_state', 'face_roster_staging', if (!partial) 'face_roster']) {
        await db.customStatement('DROP TABLE $t');
      }
      await db.customStatement('PRAGMA user_version = 1');
      await db.close();
    }

    for (final partial in [false, true]) {
      test(partial ? 'migração interrompida roda de novo sem erro' : 'cria as tabelas e preserva o livro', () async {
        await downgradeToV1(partial: partial);
        final db = await s.openOrFail();
        final v = await db.customSelect('PRAGMA user_version').getSingle();
        expect(v.data.values.first, 3);
        for (final t in ['face_roster', 'face_roster_staging', 'face_roster_state']) {
          final r = await db.customSelect("SELECT count(*) AS c FROM sqlite_master WHERE type = 'table' AND name = ?", variables: [Variable.withString(t)]).getSingle();
          expect(r.read<int>('c'), 1, reason: t);
        }
        final h = Harness(db);
        final ledger = await h.events.inspectLedger();
        expect(ledger.eventCount, 1);
        expect(ledger.isIntact, isTrue);
        await db.close();
      });
    }
  });

  group('migração v2 → v3 (códigos e fotos pendentes)', () {
    for (final partial in [false, true]) {
      test(partial ? 'migração 2→3 interrompida roda de novo sem erro' : 'migração 2→3 mantém eventos e rostos', () async {
        final db0 = await s.openOrFail();
        final h0 = Harness(db0);
        await h0.provisioning.save(syntheticProvisioning());
        await h0.registerPunch().execute(syntheticRequest());
        await db0.customStatement("INSERT INTO face_roster (credential_id, version, person_id, employment_link_id, company_id, display_name, template, model_version, revision) VALUES ('c1', 1, 'p', 'l', 'co', 'Pessoa 1', x'00', 'm', 1)");
        // Tablet 0.4 já sincronizado (só rostos) até a revisão 501.
        await db0.customStatement('INSERT OR REPLACE INTO face_roster_state (id, applied_revision, scope_revision, reported_revision, updated_at_ms) VALUES (1, 501, 7, 501, 0)');
        for (final t in ['pending_photos', 'code_roster_staging', if (!partial) 'code_roster']) {
          await db0.customStatement('DROP TABLE $t');
        }
        await db0.customStatement('PRAGMA user_version = 2');
        await db0.close();

        final db = await s.openOrFail();
        final v = await db.customSelect('PRAGMA user_version').getSingle();
        expect(v.data.values.first, 3);
        for (final t in ['code_roster', 'code_roster_staging', 'pending_photos']) {
          final r = await db.customSelect("SELECT count(*) AS c FROM sqlite_master WHERE type = 'table' AND name = ?", variables: [Variable.withString(t)]).getSingle();
          expect(r.read<int>('c'), 1, reason: t);
        }
        final faces = await db.customSelect('SELECT count(*) AS c FROM face_roster').getSingle();
        expect(faces.read<int>('c'), 1);
        // Códigos criados antes da atualização têm revisão menor que a do tablet:
        // a primeira sincronização depois da 0.5 precisa ser SNAPSHOT (revisão 0).
        final st = await db.customSelect('SELECT applied_revision, reported_revision FROM face_roster_state WHERE id = 1').getSingle();
        expect([st.read<int>('applied_revision'), st.read<int>('reported_revision')], [0, 0]);
        final ledger = await Harness(db).events.inspectLedger();
        expect(ledger.eventCount, 1);
        expect(ledger.isIntact, isTrue);
        await db.close();
      });
    }
  });
}
