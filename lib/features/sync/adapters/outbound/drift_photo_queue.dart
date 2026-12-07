import 'package:drift/drift.dart';

import '../../../../infrastructure/database/app_database.dart';
import '../../application/ports/photo_queue.dart';
import '../../domain/sync_state.dart';

class DriftPhotoQueue implements PhotoQueue {
  DriftPhotoQueue(this._db);
  final AppDatabase _db;

  @override
  Future<List<PendingPhoto>> resolved({required int limit, Set<String> skip = const {}}) async {
    final p = _db.pendingPhotosTable, e = _db.eventSyncTable;
    final q = _db.select(p).join([innerJoin(e, e.eventId.equalsExp(p.eventId))])
      ..where(e.state.isIn([SyncState.acked.wire, SyncState.rejectedReview.wire]))
      ..where(skip.isEmpty ? const Constant(true) : p.eventId.isNotIn(skip))
      ..orderBy([OrderingTerm.asc(p.createdAtMs)])
      ..limit(limit);
    return [
      for (final r in await q.get())
        PendingPhoto(eventId: r.readTable(p).eventId, jpeg: r.readTable(p).jpeg, eventAccepted: r.readTable(e).state == SyncState.acked.wire,
          createdAt: DateTime.fromMillisecondsSinceEpoch(r.readTable(p).createdAtMs, isUtc: true),
        ),
    ];
  }

  @override
  Future<void> remove(String eventId) => (_db.delete(_db.pendingPhotosTable)..where((t) => t.eventId.equals(eventId))).go();
}
