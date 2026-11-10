import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/device_health/application/use_cases/terminal_startup.dart';
import 'package:ponto_terminal/features/provisioning/domain/device_provisioning.dart';
import 'package:ponto_terminal/features/sync/domain/sync_state.dart';
import 'package:ponto_terminal/infrastructure/database/app_database.dart';

import '../support/fixtures.dart';
import '../support/storage_helpers.dart';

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

  TerminalStartup startup() => TerminalStartup(
      queue: h.queue, events: h.events, provisioning: h.provisioning,
      incidents: h.incidents, now: () => h.now);

  Future<void> punch(int n) async {
    final uc = h.registerPunch();
    for (var i = 0; i < n; i++) {
      await uc.execute(syntheticRequest(person: i + 1));
    }
  }

  group('fila de envio', () {
    test('claim marca IN_FLIGHT, respeita limite e ordem de sequência', () async {
      await punch(5);
      final batch = await h.queue.claimBatch(now: h.now, limit: 3, lease: const Duration(minutes: 1));
      expect(batch, hasLength(3));
      expect(batch.first.canonicalPayload, contains('"deviceSequence":1'));
      final counts = await h.queue.counts();
      expect(counts.of(SyncState.inFlight), 3);
      expect(counts.of(SyncState.pending), 2);
      final again = await h.queue.claimBatch(now: h.now, limit: 10, lease: const Duration(minutes: 1));
      expect(again, hasLength(2), reason: 'IN_FLIGHT não é reenviado em paralelo');
    });

    test('lease vencida volta a PENDING; lease válida não', () async {
      await punch(1);
      await h.queue.claimBatch(now: h.now, limit: 1, lease: const Duration(minutes: 1));
      expect(await h.queue.recoverInFlight(now: h.now.add(const Duration(seconds: 30))), 0);
      expect(await h.queue.recoverInFlight(now: h.now.add(const Duration(minutes: 2))), 1);
      expect((await h.queue.counts()).of(SyncState.pending), 1);
    });

    test('retry incrementa tentativas e adia; não volta antes da hora', () async {
      await punch(1);
      final e = (await h.queue.claimBatch(now: h.now, limit: 1, lease: const Duration(minutes: 1))).single;
      final next = h.now.add(const Duration(seconds: 20));
      await h.queue.scheduleRetry(e.eventId, now: h.now, nextAttemptAt: next, errorCode: 'TIMEOUT');
      expect(await h.queue.claimBatch(now: h.now, limit: 1, lease: const Duration(minutes: 1)), isEmpty);
      final again = await h.queue.claimBatch(now: next, limit: 1, lease: const Duration(minutes: 1));
      expect(again.single.attempts, 1);
      expect(again.single.payloadSha256, e.payloadSha256, reason: 'payload intocado');
    });

    test('ACK é final; retry atrasado não desfaz ACK', () async {
      await punch(1);
      final e = (await h.queue.claimBatch(now: h.now, limit: 1, lease: const Duration(minutes: 1))).single;
      await h.queue.markAcked(e.eventId, now: h.now, serverStatus: 'ACCEPTED');
      await h.queue.scheduleRetry(e.eventId, now: h.now, nextAttemptAt: h.now, errorCode: 'LATE');
      expect((await h.queue.counts()).of(SyncState.acked), 1);
      expect(() => db.customStatement("UPDATE event_sync SET state = 'PENDING'"), throwsA(anything));
    });

    test('rejeição permanente vai para revisão sem alterar o evento', () async {
      await punch(1);
      final before = await (db.select(db.punchEventsTable)).getSingle();
      final e = (await h.queue.claimBatch(now: h.now, limit: 1, lease: const Duration(minutes: 1))).single;
      await h.queue.markForReview(e.eventId, now: h.now, reasonCode: 'LINK_INVALID');
      expect((await h.queue.counts()).of(SyncState.rejectedReview), 1);
      final after = await (db.select(db.punchEventsTable)).getSingle();
      expect(after.canonicalPayload, before.canonicalPayload);
    });
  });

  group('inicialização', () {
    test('pronto: recupera IN_FLIGHT órfão e libera captura', () async {
      await punch(3);
      await h.queue.claimBatch(now: h.now, limit: 2, lease: const Duration(hours: 1));
      final r = await startup().run();
      expect(r.canCapture, isTrue);
      expect(r.recoveredInFlight, 2);
      expect(r.pendingCount, 3);
      final inc = await db.select(db.incidentsTable).get();
      expect(inc.map((i) => i.code), contains('IN_FLIGHT_RECOVERED'));
    });

    test('sem provisionamento bloqueia captura', () async {
      final s2 = TempStorage();
      final db2 = await s2.openOrFail();
      final h2 = Harness(db2);
      final r = await TerminalStartup(
              queue: h2.queue, events: h2.events, provisioning: h2.provisioning,
              incidents: h2.incidents, now: () => h2.now)
          .run();
      expect(r.blockers, {StartupBlocker.notProvisioned});
      await db2.close();
      s2.dispose();
    });

    test('dispositivo suspenso bloqueia captura', () async {
      await h.provisioning.save(syntheticProvisioning(status: DeviceStatus.suspended));
      expect((await startup().run()).blockers, {StartupBlocker.deviceNotActive});
    });

    test('descontinuidade da sequência bloqueia e registra incidente', () async {
      await punch(2);
      await db.customStatement('UPDATE device_sequence SET next_value = 10');
      final r = await startup().run();
      expect(r.blockers, contains(StartupBlocker.ledgerBroken));
      final inc = await db.select(db.incidentsTable).get();
      expect(inc.map((i) => i.code), contains('LEDGER_BROKEN'));
    });

    test('payload adulterado (gatilho removido por invasor) é detectado', () async {
      await punch(2);
      await db.customStatement('DROP TRIGGER punch_events_no_update');
      await db.customStatement(
          "UPDATE punch_events SET canonical_payload = replace(canonical_payload, '$companyA1', '$companyA2') "
          'WHERE device_sequence = 1');
      final ledger = await h.events.inspectLedger();
      expect(ledger.isIntact, isFalse);
      expect(ledger.problems.join(), contains('payload hash mismatch at seq 1'));
    });
  });
}
