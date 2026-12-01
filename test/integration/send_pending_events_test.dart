import 'dart:math';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_api.dart';
import 'package:ponto_terminal/features/punch/domain/punch_event.dart';
import 'package:ponto_terminal/features/sync/application/ports/events_api.dart';
import 'package:ponto_terminal/features/sync/application/ports/sync_queue.dart';
import 'package:ponto_terminal/features/sync/application/use_cases/send_pending_events.dart';
import 'package:ponto_terminal/infrastructure/database/app_database.dart';

import '../support/fixtures.dart';
import '../support/storage_helpers.dart';
import '../support/face_fakes.dart';

class FakeEventsApi implements EventsApi {
  final batches = <List<OutboundEvent>>[];
  List<EventResult> Function(List<OutboundEvent>)? respond;
  Object? fail;

  @override
  Future<List<EventResult>> sendEvents(String accessToken, List<OutboundEvent> events) async {
    batches.add(events);
    if (fail != null) throw fail!;
    return respond!(events);
  }
}

List<EventResult> allAs(List<OutboundEvent> b, EventResultStatus s, {String? code}) => [for (final (i, e) in b.indexed) EventResult(index: i, eventId: e.eventId, status: s, code: code)];

void main() {
  late TempStorage s;
  late AppDatabase db;
  late Harness h;
  late FakeEventsApi api;
  late SendPendingEvents send;

  setUp(() async {
    s = TempStorage();
    db = await s.openOrFail();
    h = Harness(db);
    await h.provisioning.save(syntheticProvisioning());
    api = FakeEventsApi();
    send = SendPendingEvents(api: api, auth: FakeAuth(), queue: h.queue, incidents: h.incidents, now: () => h.now, random: Random(1));
  });
  tearDown(() async {
    await db.close();
    s.dispose();
  });

  Future<void> punches(int n) async {
    final uc = h.registerPunch();
    for (var i = 1; i <= n; i++) {
      await uc.execute(syntheticRequest(person: i));
    }
  }

  Future<Map<String, String>> states() async => {for (final r in await db.select(db.eventSyncTable).get()) r.eventId: r.state};

  test('lote: payload canônico como TEXTO + sha256, na ordem da sequência; no máximo 50', () async {
    await punches(52);
    api.respond = (b) => allAs(b, EventResultStatus.accepted);
    final r = await send.run();
    expect(r.sent, 50);
    final b = api.batches.single;
    final rows = await (db.select(db.punchEventsTable)..orderBy([(t) => OrderingTerm.asc(t.deviceSequence)])).get();
    expect(b.map((e) => e.eventId), rows.take(50).map((r) => r.eventId));
    final body = eventBatchBody(b);
    final first = (body['events']! as List).first as Map;
    expect(first.keys, ['payload', 'payloadSha256']);
    expect(first['payload'], rows.first.canonicalPayload, reason: 'texto exatamente como gravado');
    expect(first['payloadSha256'], sha256Hex(rows.first.canonicalPayload));
    expect(first['payloadSha256'], matches(RegExp(r'^[0-9a-f]{64}$')));
    // A segunda rodada leva o resto.
    await send.run();
    expect(api.batches.last, hasLength(2));
  });

  test('ACCEPTED e DUPLICATE → ACKED; CONFLICT e REJECTED → REJECTED_REVIEW com incidente', () async {
    await punches(4);
    api.respond = (b) => [
          EventResult(index: 0, eventId: b[0].eventId, status: EventResultStatus.accepted),
          EventResult(index: 1, eventId: b[1].eventId, status: EventResultStatus.duplicate),
          EventResult(index: 2, eventId: b[2].eventId, status: EventResultStatus.conflict, code: 'event_conflict'),
          EventResult(index: 3, eventId: null, status: EventResultStatus.rejected, code: 'punch_too_soon'),
        ];
    final r = await send.run();
    expect([r.acked, r.review], [2, 2]);
    final b = api.batches.single;
    final st = await states();
    expect([for (final e in b) st[e.eventId]], ['ACKED', 'ACKED', 'REJECTED_REVIEW', 'REJECTED_REVIEW']);
    final rows = {for (final r in await db.select(db.eventSyncTable).get()) r.eventId: r};
    expect(rows[b[0].eventId]!.serverStatus, 'ACCEPTED');
    expect(rows[b[1].eventId]!.serverStatus, 'DUPLICATE');
    expect(rows[b[3].eventId]!.lastErrorCode, 'punch_too_soon');
    final codes = [for (final i in await db.select(db.incidentsTable).get()) '${i.code}:${i.detail}'];
    expect(codes, containsAll(['EVENT_CONFLICT:event_conflict', 'EVENT_REJECTED:punch_too_soon']));
    // Payload intocado.
    expect((await h.events.inspectLedger()).isIntact, isTrue);
  });

  test('rede/5xx/429 → volta a PENDING com backoff (não reenvia antes da hora)', () async {
    await punches(2);
    api.fail = const DeviceApiFailure(DeviceApiFailureKind.network, code: 'timeout');
    final r = await send.run();
    expect(r.retry, 2);
    expect((await states()).values.toSet(), {'PENDING'});
    final rows = await db.select(db.eventSyncTable).get();
    expect(rows.every((r) => r.attempts == 1 && r.nextAttemptAtMs > h.now.millisecondsSinceEpoch), isTrue);
    api.fail = null;
    api.respond = (b) => allAs(b, EventResultStatus.accepted);
    await send.run();
    expect(api.batches, hasLength(1), reason: 'ainda no backoff');
    h.now = h.now.add(const Duration(minutes: 16));
    await send.run();
    expect((await states()).values.toSet(), {'ACKED'});
  });

  test('429 respeita o Retry-After', () async {
    await punches(1);
    api.fail = const DeviceApiFailure(DeviceApiFailureKind.rateLimited, status: 429, retryAfter: Duration(minutes: 10));
    await send.run();
    final row = await db.select(db.eventSyncTable).getSingle();
    expect(row.nextAttemptAtMs - h.now.millisecondsSinceEpoch, greaterThanOrEqualTo(const Duration(minutes: 10).inMilliseconds));
  });

  test('401/403 → pausa, PENDING, incidente; nada apagado', () async {
    await punches(2);
    api.fail = const DeviceApiFailure(DeviceApiFailureKind.suspended, code: 'device_suspended', status: 401);
    final r = await send.run();
    expect(r.paused, isTrue);
    expect((await states()).values.toSet(), {'PENDING'});
    expect([for (final i in await db.select(db.incidentsTable).get()) i.code], contains('EVENT_UPLOAD_UNAUTHORIZED'));
    expect(await db.select(db.punchEventsTable).get(), hasLength(2));
  });

  test('400 no lote inteiro → REJECTED_REVIEW para o lote + incidente', () async {
    await punches(2);
    api.fail = const DeviceApiFailure(DeviceApiFailureKind.unexpected, code: 'payload_invalid', status: 400);
    await send.run();
    expect((await states()).values.toSet(), {'REJECTED_REVIEW'});
    expect([for (final i in await db.select(db.incidentsTable).get()) i.code], contains('EVENT_BATCH_REJECTED'));
  });

  test('resposta fora de ordem ou faltando item → nada é confirmado, tenta de novo', () async {
    await punches(2);
    api.respond = (b) => [EventResult(index: 0, eventId: b[1].eventId, status: EventResultStatus.accepted)];
    await send.run();
    expect((await states()).values.toSet(), {'PENDING'});
    expect([for (final i in await db.select(db.incidentsTable).get()) i.code], contains('EVENT_RESULTS_MISMATCH'));
  });

  test('sem pendência: não chama o servidor', () async {
    final r = await send.run();
    expect(r.sent, 0);
    expect(api.batches, isEmpty);
  });
}
