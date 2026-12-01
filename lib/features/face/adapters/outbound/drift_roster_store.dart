import 'package:drift/drift.dart';

import '../../../../infrastructure/database/app_database.dart';
import '../../application/ports/roster_store.dart';
import '../../domain/face_template.dart';
import '../../domain/roster.dart';

/// Roster no banco cifrado (sqlite3mc). Template só como blob de 512 bytes.
class DriftRosterStore implements RosterStore {
  DriftRosterStore(this._db, {DateTime Function()? now}) : _now = now ?? DateTime.now;
  final AppDatabase _db;
  final DateTime Function() _now;

  static const _upsert = 'UPSERT', _revoke = 'REVOKE';

  @override
  Future<RosterState> state() async {
    final r = await (_db.select(_db.faceRosterStateTable)..where((t) => t.id.equals(1))).getSingleOrNull();
    return r == null ? RosterState.empty : RosterState(appliedRevision: r.appliedRevision, scopeRevision: r.scopeRevision, reportedRevision: r.reportedRevision);
  }

  @override
  Future<List<RosterEntry>> entries() async {
    final rows = await (_db.select(_db.faceRosterTable)..orderBy([(t) => OrderingTerm.asc(t.credentialId)])).get();
    return [
      for (final r in rows)
        RosterEntry(
          credentialId: r.credentialId,
          version: r.version,
          personId: r.personId,
          employmentLinkId: r.employmentLinkId,
          companyId: r.companyId,
          displayName: r.displayName,
          template: templateFromBytes(r.template),
          modelVersion: r.modelVersion,
          revision: r.revision,
        ),
    ];
  }

  @override
  Future<void> clearStaging() => _db.delete(_db.faceRosterStagingTable).go();

  @override
  Future<void> stage(List<RosterChange> changes) => _db.batch((b) {
        for (final c in changes) {
          b.insert(
            _db.faceRosterStagingTable,
            switch (c) {
              UpsertCredential(:final entry) => FaceRosterStagingTableCompanion.insert(
                  op: _upsert,
                  revision: c.revision,
                  credentialId: c.credentialId,
                  version: c.version,
                  personId: Value(entry.personId),
                  employmentLinkId: Value(entry.employmentLinkId),
                  companyId: Value(entry.companyId),
                  displayName: Value(entry.displayName),
                  template: Value(templateToBytes(entry.template)),
                  modelVersion: Value(entry.modelVersion),
                ),
              RevokeCredential() => FaceRosterStagingTableCompanion.insert(op: _revoke, revision: c.revision, credentialId: c.credentialId, version: c.version),
            },
          );
        }
      });

  @override
  Future<int> stagedCount() async {
    final c = _db.faceRosterStagingTable.seq.count();
    final r = await (_db.selectOnly(_db.faceRosterStagingTable)..addColumns([c])).getSingle();
    return r.read(c) ?? 0;
  }

  @override
  Future<void> commitStaging({required RosterMode mode, required int expectedApplied, required int rosterRevision, required int scopeRevision}) => _db.transaction(() async {
        if ((await state()).appliedRevision != expectedApplied) throw const RosterConflict();
        if (mode == RosterMode.snapshot) await _db.delete(_db.faceRosterTable).go();
        final staged = await (_db.select(_db.faceRosterStagingTable)..orderBy([(t) => OrderingTerm.asc(t.revision), (t) => OrderingTerm.asc(t.seq)])).get();
        for (final s in staged) {
          if (s.op == _revoke) {
            // Revoga a versão informada e as anteriores; uma versão mais nova da mesma credencial fica.
            await (_db.delete(_db.faceRosterTable)..where((t) => t.credentialId.equals(s.credentialId) & t.version.isSmallerOrEqualValue(s.version))).go();
            continue;
          }
          final current = await (_db.select(_db.faceRosterTable)..where((t) => t.credentialId.equals(s.credentialId))).getSingleOrNull();
          if (current != null && current.version > s.version) continue; // nunca volta para uma versão mais velha
          await _db.into(_db.faceRosterTable).insertOnConflictUpdate(FaceRosterTableCompanion.insert(
                credentialId: s.credentialId,
                version: s.version,
                personId: s.personId!,
                employmentLinkId: s.employmentLinkId!,
                companyId: s.companyId!,
                displayName: s.displayName!,
                template: s.template!,
                modelVersion: s.modelVersion!,
                revision: s.revision,
              ));
        }
        await _db.delete(_db.faceRosterStagingTable).go();
        final prev = await state();
        await _db.into(_db.faceRosterStateTable).insertOnConflictUpdate(FaceRosterStateTableCompanion.insert(
              id: const Value(1),
              appliedRevision: rosterRevision,
              scopeRevision: scopeRevision,
              reportedRevision: prev.reportedRevision > rosterRevision ? rosterRevision : prev.reportedRevision,
              updatedAtMs: _now().millisecondsSinceEpoch,
            ));
      });

  @override
  Future<void> discard() => _db.transaction(() async {
        await _db.delete(_db.faceRosterTable).go();
        await _db.delete(_db.faceRosterStagingTable).go();
        await _db.into(_db.faceRosterStateTable).insertOnConflictUpdate(FaceRosterStateTableCompanion.insert(
              id: const Value(1),
              appliedRevision: 0,
              scopeRevision: 0,
              reportedRevision: 0,
              updatedAtMs: _now().millisecondsSinceEpoch,
            ));
      });

  @override
  Future<void> markReported(int rosterRevision) async {
    await (_db.update(_db.faceRosterStateTable)..where((t) => t.id.equals(1) & t.appliedRevision.isBiggerOrEqualValue(rosterRevision)))
        .write(FaceRosterStateTableCompanion(reportedRevision: Value(rosterRevision), updatedAtMs: Value(_now().millisecondsSinceEpoch)));
  }
}
