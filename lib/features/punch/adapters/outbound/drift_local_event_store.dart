import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;

import '../../../../infrastructure/database/app_database.dart';
import '../../../sync/domain/sync_state.dart';
import '../../application/ports/local_event_store.dart';
import '../../domain/punch_event.dart';

class DriftLocalEventStore implements LocalEventStore {
  DriftLocalEventStore(this._db);
  final AppDatabase _db;

  @override
  Future<CommittedPunch> appendWithPendingSync(
    PunchDraft draft, {
    required DateTime recordedAt,
    Uint8List? photoJpeg,
  }) async {
    try {
      return await _db.transaction(() async {
        final seqRow = await (_db.select(_db.deviceSequenceTable)
              ..where((t) => t.id.equals(1)))
            .getSingleOrNull();
        if (seqRow == null) {
          throw const EventStoreFailure(EventStoreFailureCode.notInitialized);
        }
        final last = await (_db.select(_db.punchEventsTable)
              ..orderBy([(t) => OrderingTerm.desc(t.deviceSequence)])
              ..limit(1))
            .getSingleOrNull();

        final sealed = draft.seal(
          deviceSequence: seqRow.nextValue,
          prevEventSha256: last?.payloadSha256,
        );
        final nowMs = recordedAt.millisecondsSinceEpoch;

        await _db.into(_db.punchEventsTable).insert(PunchEventsTableCompanion.insert(
              eventId: draft.eventId,
              deviceSequence: sealed.deviceSequence,
              tenantId: draft.tenantId,
              companyId: draft.companyId,
              deviceId: draft.deviceId,
              personId: draft.personId,
              occurredAtUtcMs:
                  draft.clock.signals.wallUtc.millisecondsSinceEpoch,
              clockQuality: draft.clock.quality.wire,
              sourceType: draft.sourceType.wire,
              contractVersion: punchContractVersion,
              canonicalPayload: sealed.canonicalPayload,
              payloadSha256: sealed.payloadSha256,
              prevEventSha256: Value(sealed.prevEventSha256),
              recordedAtMs: nowMs,
            ));
        await _db.into(_db.eventSyncTable).insert(EventSyncTableCompanion.insert(
              eventId: draft.eventId,
              state: SyncState.pending.wire,
              nextAttemptAtMs: nowMs,
              updatedAtMs: nowMs,
            ));
        await (_db.update(_db.deviceSequenceTable)
              ..where((t) => t.id.equals(1)))
            .write(DeviceSequenceTableCompanion(
                nextValue: Value(sealed.deviceSequence + 1)));
        if (photoJpeg != null) {
          await _db.into(_db.pendingPhotosTable).insert(PendingPhotosTableCompanion.insert(
                eventId: draft.eventId,
                jpeg: photoJpeg,
                sha256: sha256.convert(photoJpeg).toString(),
                createdAtMs: nowMs,
              ));
        }

        return CommittedPunch(
          eventId: draft.eventId,
          deviceSequence: sealed.deviceSequence,
          payloadSha256: sealed.payloadSha256,
        );
      });
    } on EventStoreFailure {
      rethrow;
    } catch (e) {
      throw EventStoreFailure(_classify(e), e);
    }
  }

  @override
  Future<DateTime?> punchNear(String personId, {required DateTime around, required Duration window}) async {
    final t = _db.punchEventsTable.occurredAtUtcMs;
    final center = around.millisecondsSinceEpoch, w = window.inMilliseconds;
    final max = t.max();
    final row = await (_db.selectOnly(_db.punchEventsTable)
          ..addColumns([max])
          ..where(_db.punchEventsTable.personId.equals(personId) &
              t.isBiggerThanValue(center - w) &
              t.isSmallerThanValue(center + w)))
        .getSingleOrNull();
    final ms = row?.read(max);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  @override
  Future<LedgerReport> inspectLedger() async {
    final problems = <String>[];
    final seqRow = await (_db.select(_db.deviceSequenceTable)
          ..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    if (seqRow == null) {
      return const LedgerReport(
          eventCount: 0, nextSequence: 0, problems: ['sequence row missing']);
    }

    final rows = await (_db.select(_db.punchEventsTable)
          ..orderBy([(t) => OrderingTerm.asc(t.deviceSequence)]))
        .get();
    final pendingOrphans = await _db.customSelect(
      'SELECT count(*) AS c FROM punch_events p '
      'LEFT JOIN event_sync s ON s.event_id = p.event_id WHERE s.event_id IS NULL',
    ).getSingle();

    if (rows.isEmpty) {
      if (seqRow.nextValue != 1) {
        problems.add('no events but next sequence is ${seqRow.nextValue}');
      }
    } else {
      final first = rows.first.deviceSequence;
      final lastSeq = rows.last.deviceSequence;
      if (lastSeq - first + 1 != rows.length) {
        problems.add('sequence gap between $first and $lastSeq');
      }
      if (seqRow.nextValue != lastSeq + 1) {
        problems.add('next sequence ${seqRow.nextValue} != last+1 ($lastSeq)');
      }
      if (first == 1 && rows.first.prevEventSha256 != null) {
        problems.add('first event has a predecessor hash');
      }
      String? prev = first == 1 ? null : rows.first.prevEventSha256;
      for (final r in rows) {
        if (sha256Hex(r.canonicalPayload) != r.payloadSha256) {
          problems.add('payload hash mismatch at seq ${r.deviceSequence}');
        }
        if (r.prevEventSha256 != prev) {
          problems.add('hash chain broken at seq ${r.deviceSequence}');
        }
        prev = r.payloadSha256;
      }
    }
    final orphans = pendingOrphans.read<int>('c');
    if (orphans > 0) problems.add('$orphans events without sync state');

    return LedgerReport(
      eventCount: rows.length,
      nextSequence: seqRow.nextValue,
      problems: problems,
    );
  }

  static EventStoreFailureCode _classify(Object e) {
    final se = _sqliteCause(e);
    final code = se?.resultCode;
    if (code == 13) return EventStoreFailureCode.diskFull; // SQLITE_FULL
    if (code == 19) return EventStoreFailureCode.constraint; // SQLITE_CONSTRAINT
    final text = e.toString();
    if (text.contains('database or disk is full')) return EventStoreFailureCode.diskFull;
    if (text.contains('constraint failed')) return EventStoreFailureCode.constraint;
    return EventStoreFailureCode.ioError;
  }

  /// Exceções vindas do isolate do Drift chegam embrulhadas; nesse caso a
  /// classificação cai no texto da mensagem (ver [_classify]).
  static SqliteException? _sqliteCause(Object e) =>
      e is SqliteException ? e : null;
}
