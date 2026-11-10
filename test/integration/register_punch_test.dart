import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/provisioning/domain/device_provisioning.dart';
import 'package:ponto_terminal/features/punch/application/ports/local_event_store.dart';
import 'package:ponto_terminal/features/punch/application/use_cases/register_punch.dart';
import 'package:ponto_terminal/features/sync/domain/sync_state.dart';
import 'package:ponto_terminal/infrastructure/database/app_database.dart';

import '../support/fixtures.dart';
import '../support/storage_helpers.dart';

Future<int> countRows(AppDatabase db, String table) async =>
    (await db.customSelect('SELECT count(*) AS c FROM $table').getSingle()).read<int>('c');

Future<int> nextSeq(AppDatabase db) async =>
    (await db.customSelect('SELECT next_value AS v FROM device_sequence').getSingle()).read<int>('v');

void main() {
  late TempStorage s;
  late AppDatabase db;
  late Harness h;

  setUp(() async {
    s = TempStorage();
    db = await s.openOrFail();
    h = Harness(db);
    await h.provisioning.save(syntheticProvisioning());
  });
  tearDown(() async {
    await db.close();
    s.dispose();
  });

  test('grava evento + pendência + sequência numa transação', () async {
    final out = await h.registerPunch().execute(syntheticRequest());
    expect(out, isA<PunchRecordedLocally>());
    final c = (out as PunchRecordedLocally).committed;
    expect(c.deviceSequence, 1);

    final sync = await (db.select(db.eventSyncTable)).getSingle();
    expect(sync.eventId, c.eventId);
    expect(sync.state, SyncState.pending.wire);
    expect(await nextSeq(db), 2);

    final ev = await (db.select(db.punchEventsTable)).getSingle();
    expect(ev.tenantId, tenantA);
    expect(ev.deviceId, deviceA);
    expect(ev.clockQuality, 'UNCERTAIN');
    expect(ev.canonicalPayload, contains('"scopeRevision":3'));
    expect(ev.canonicalPayload, contains('"rosterRevision":42'));
  });

  test('sequência e cadeia de hash encadeiam eventos', () async {
    final uc = h.registerPunch();
    final a = (await uc.execute(syntheticRequest(person: 1)) as PunchRecordedLocally).committed;
    final b = (await uc.execute(syntheticRequest(person: 2)) as PunchRecordedLocally).committed;
    expect(b.deviceSequence, a.deviceSequence + 1);
    final rows = await (db.select(db.punchEventsTable)
          ..orderBy([(t) => OrderingTerm.asc(t.deviceSequence)]))
        .get();
    expect(rows[0].prevEventSha256, isNull);
    expect(rows[1].prevEventSha256, a.payloadSha256);
    expect((await h.events.inspectLedger()).isIntact, isTrue);
  });

  group('recusas não gravam nada', () {
    Future<void> expectNothingWritten() async {
      expect(await countRows(db, 'punch_events'), 0);
      expect(await countRows(db, 'event_sync'), 0);
      expect(await nextSeq(db), 1);
    }

    test('companhia fora do escopo', () async {
      final out = await h.registerPunch().execute(syntheticRequest(companyId: companyA2));
      expect((out as PunchRefused).reason, PunchRefusal.outOfScope);
      await expectNothingWritten();
    });
    test('tenant diferente', () async {
      final out = await h.registerPunch().execute(syntheticRequest(tenantId: tenantB));
      expect((out as PunchRefused).reason, PunchRefusal.outOfScope);
      await expectNothingWritten();
    });
    test('dispositivo suspenso', () async {
      await h.provisioning.save(syntheticProvisioning(status: DeviceStatus.suspended));
      final out = await h.registerPunch().execute(syntheticRequest());
      expect((out as PunchRefused).reason, PunchRefusal.deviceNotActive);
      await expectNothingWritten();
    });
  });

  test('sem provisionamento recusa', () async {
    final s2 = TempStorage();
    final db2 = await s2.openOrFail();
    final out = await Harness(db2).registerPunch().execute(syntheticRequest());
    expect((out as PunchRefused).reason, PunchRefusal.notProvisioned);
    await db2.close();
    s2.dispose();
  });

  test('falha no commit: não mostra sucesso, nada gravado, sequência intacta', () async {
    await db.customStatement('''CREATE TRIGGER inject_failure BEFORE INSERT ON event_sync
        BEGIN SELECT RAISE(ABORT, 'injected failure'); END''');
    final out = await h.registerPunch().execute(syntheticRequest());
    expect(out, isA<PunchNotSaved>());
    expect(await countRows(db, 'punch_events'), 0, reason: 'evento sem pendência não pode ficar');
    expect(await countRows(db, 'event_sync'), 0);
    expect(await nextSeq(db), 1);
    final inc = await db.select(db.incidentsTable).get();
    expect(inc.single.code, 'PUNCH_NOT_SAVED');

    await db.customStatement('DROP TRIGGER inject_failure');
    final ok = await h.registerPunch().execute(syntheticRequest());
    expect((ok as PunchRecordedLocally).committed.deviceSequence, 1);
  });

  test('disco cheio real (max_page_count): falha classificada e livro íntegro', () async {
    final pages = (await db.customSelect('PRAGMA page_count').getSingle()).data.values.first as int;
    await db.customStatement('PRAGMA max_page_count = ${pages + 2}');
    final uc = h.registerPunch();
    var saved = 0;
    RegisterPunchOutcome? last;
    for (var i = 0; i < 500; i++) {
      last = await uc.execute(syntheticRequest(person: i + 1));
      if (last is! PunchRecordedLocally) break;
      saved++;
    }
    expect(last, isA<PunchNotSaved>());
    expect((last as PunchNotSaved).failure, EventStoreFailureCode.diskFull);
    expect(await countRows(db, 'punch_events'), saved);
    expect(await countRows(db, 'event_sync'), saved);
    expect((await h.events.inspectLedger()).isIntact, isTrue);
  });

  test('marcações são imutáveis e pendências não podem ser apagadas', () async {
    await h.registerPunch().execute(syntheticRequest());
    expect(() => db.customStatement("UPDATE punch_events SET company_id = 'x'"), throwsA(anything));
    expect(() => db.customStatement('DELETE FROM punch_events'), throwsA(anything));
    expect(() => db.customStatement('DELETE FROM event_sync'), throwsA(anything));
    expect(() => db.customStatement('UPDATE device_sequence SET next_value = 1'), throwsA(anything));
    final ev = await (db.select(db.punchEventsTable)).getSingle();
    expect(ev.companyId, companyA1);
  });

  test('50 marcações concorrentes: sequência única e contínua', () async {
    final uc = h.registerPunch();
    final outs = await Future.wait(
        [for (var i = 0; i < 50; i++) uc.execute(syntheticRequest(person: i + 1))]);
    final seqs = outs.map((o) => (o as PunchRecordedLocally).committed.deviceSequence).toList()
      ..sort();
    expect(seqs, List.generate(50, (i) => i + 1));
    final ledger = await h.events.inspectLedger();
    expect(ledger.isIntact, isTrue, reason: ledger.problems.join(', '));
    expect(ledger.nextSequence, 51);
  });

  test('persistência sobrevive a fechar e reabrir o banco', () async {
    final c = (await h.registerPunch().execute(syntheticRequest()) as PunchRecordedLocally).committed;
    await db.close();
    db = await s.openOrFail();
    final rows = await db.select(db.punchEventsTable).get();
    expect(rows.single.eventId, c.eventId);
    expect((await db.select(db.eventSyncTable).getSingle()).state, 'PENDING');
    h = Harness(db);
  });
}
