import 'package:drift/drift.dart';

import '../../../../infrastructure/database/app_database.dart';
import '../../application/ports/sync_queue.dart';
import '../../domain/sync_state.dart';

class DriftSyncQueue implements SyncQueue {
  DriftSyncQueue(this._db);
  final AppDatabase _db;

  @override
  Future<List<OutboundEvent>> claimBatch({
    required DateTime now,
    required int limit,
    required Duration lease,
  }) {
    if (limit < 1) throw ArgumentError.value(limit, 'limit');
    final nowMs = now.millisecondsSinceEpoch;
    return _db.transaction(() async {
      final rows = await _db.customSelect(
        'SELECT s.event_id, s.attempts, p.canonical_payload, p.payload_sha256 '
        'FROM event_sync s JOIN punch_events p ON p.event_id = s.event_id '
        'WHERE s.state = ? AND s.next_attempt_at_ms <= ? '
        'ORDER BY s.next_attempt_at_ms, p.device_sequence LIMIT ?',
        variables: [
          Variable.withString(SyncState.pending.wire),
          Variable.withInt(nowMs),
          Variable.withInt(limit),
        ],
        readsFrom: {_db.eventSyncTable, _db.punchEventsTable},
      ).get();
      if (rows.isEmpty) return const <OutboundEvent>[];

      final ids = rows.map((r) => r.read<String>('event_id')).toList();
      await (_db.update(_db.eventSyncTable)..where((t) => t.eventId.isIn(ids)))
          .write(EventSyncTableCompanion(
        state: Value(SyncState.inFlight.wire),
        leaseUntilMs: Value(nowMs + lease.inMilliseconds),
        updatedAtMs: Value(nowMs),
      ));
      return [
        for (final r in rows)
          OutboundEvent(
            eventId: r.read<String>('event_id'),
            canonicalPayload: r.read<String>('canonical_payload'),
            payloadSha256: r.read<String>('payload_sha256'),
            attempts: r.read<int>('attempts'),
          ),
      ];
    });
  }

  @override
  Future<int> recoverInFlight({required DateTime now, bool all = false}) {
    final nowMs = now.millisecondsSinceEpoch;
    final q = _db.update(_db.eventSyncTable)
      ..where((t) {
        final inFlight = t.state.equals(SyncState.inFlight.wire);
        return all
            ? inFlight
            : inFlight & t.leaseUntilMs.isSmallerOrEqualValue(nowMs);
      });
    return q.write(EventSyncTableCompanion(
      state: Value(SyncState.pending.wire),
      leaseUntilMs: const Value(null),
      updatedAtMs: Value(nowMs),
    ));
  }

  @override
  Future<void> markAcked(String eventId,
      {required DateTime now, required String serverStatus}) async {
    final nowMs = now.millisecondsSinceEpoch;
    await (_db.update(_db.eventSyncTable)..where((t) => t.eventId.equals(eventId)))
        .write(EventSyncTableCompanion(
      state: Value(SyncState.acked.wire),
      leaseUntilMs: const Value(null),
      serverStatus: Value(serverStatus),
      ackedAtMs: Value(nowMs),
      updatedAtMs: Value(nowMs),
    ));
  }

  @override
  Future<void> scheduleRetry(String eventId,
      {required DateTime now,
      required DateTime nextAttemptAt,
      required String errorCode}) async {
    final nowMs = now.millisecondsSinceEpoch;
    // Só um IN_FLIGHT volta a PENDING; um ACK que chegou antes prevalece.
    await _db.customUpdate(
      'UPDATE event_sync SET state = ?, attempts = attempts + 1, '
      'next_attempt_at_ms = ?, lease_until_ms = NULL, last_error_code = ?, '
      'last_error_at_ms = ?, updated_at_ms = ? '
      'WHERE event_id = ? AND state = ?',
      variables: [
        Variable.withString(SyncState.pending.wire),
        Variable.withInt(nextAttemptAt.millisecondsSinceEpoch),
        Variable.withString(errorCode),
        Variable.withInt(nowMs),
        Variable.withInt(nowMs),
        Variable.withString(eventId),
        Variable.withString(SyncState.inFlight.wire),
      ],
      updates: {_db.eventSyncTable},
    );
  }

  @override
  Future<void> markForReview(String eventId,
      {required DateTime now, required String reasonCode}) async {
    final nowMs = now.millisecondsSinceEpoch;
    await (_db.update(_db.eventSyncTable)..where((t) => t.eventId.equals(eventId)))
        .write(EventSyncTableCompanion(
      state: Value(SyncState.rejectedReview.wire),
      leaseUntilMs: const Value(null),
      lastErrorCode: Value(reasonCode),
      lastErrorAtMs: Value(nowMs),
      updatedAtMs: Value(nowMs),
    ));
  }

  @override
  Future<SyncCounts> counts() async {
    final rows = await _db.customSelect(
      'SELECT state, count(*) AS c FROM event_sync GROUP BY state',
      readsFrom: {_db.eventSyncTable},
    ).get();
    return SyncCounts({
      for (final r in rows)
        SyncState.fromWire(r.read<String>('state')): r.read<int>('c'),
    });
  }
}
