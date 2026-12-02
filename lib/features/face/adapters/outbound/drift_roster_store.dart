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
  Future<List<CodeEntry>> codes() async {
    final rows = await (_db.select(_db.codeRosterTable)..orderBy([(t) => OrderingTerm.asc(t.codeId)])).get();
    return [
      for (final r in rows)
        CodeEntry(
          codeId: r.codeId,
          version: r.version,
          personId: r.personId,
          employmentLinkId: r.employmentLinkId,
          companyId: r.companyId,
          displayName: r.displayName,
          salt: r.salt,
          codeSha256: r.codeSha256,
          revision: r.revision,
        ),
    ];
  }

  @override
  Future<void> clearStaging() => _db.transaction(() async {
        await _db.delete(_db.faceRosterStagingTable).go();
        await _db.delete(_db.codeRosterStagingTable).go();
      });

  @override
  Future<void> stage(List<RosterChange> changes) => _db.batch((b) {
        for (final c in changes) {
          switch (c) {
            case UpsertCode(:final entry):
              b.insert(
                _db.codeRosterStagingTable,
                CodeRosterStagingTableCompanion.insert(
                  op: _upsert,
                  revision: c.revision,
                  codeId: entry.codeId,
                  version: c.version,
                  personId: Value(entry.personId),
                  employmentLinkId: Value(entry.employmentLinkId),
                  companyId: Value(entry.companyId),
                  displayName: Value(entry.displayName),
                  salt: Value(entry.salt),
                  codeSha256: Value(entry.codeSha256),
                ),
              );
              continue;
            case RevokeCode():
              b.insert(_db.codeRosterStagingTable, CodeRosterStagingTableCompanion.insert(op: _revoke, revision: c.revision, codeId: c.codeId, version: c.version));
              continue;
            case UpsertCredential() || RevokeCredential():
              break;
          }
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
              UpsertCode() || RevokeCode() => throw StateError('unreachable'),
            },
          );
        }
      });

  @override
  Future<int> stagedCount() async {
    final c = _db.faceRosterStagingTable.seq.count();
    final r = await (_db.selectOnly(_db.faceRosterStagingTable)..addColumns([c])).getSingle();
    final k = _db.codeRosterStagingTable.seq.count();
    final rk = await (_db.selectOnly(_db.codeRosterStagingTable)..addColumns([k])).getSingle();
    return (r.read(c) ?? 0) + (rk.read(k) ?? 0);
  }

  @override
  Future<void> commitStaging({required RosterMode mode, required int expectedApplied, required int rosterRevision, required int scopeRevision}) => _db.transaction(() async {
        if ((await state()).appliedRevision != expectedApplied) throw const RosterConflict();
        if (mode == RosterMode.snapshot) {
          await _db.delete(_db.faceRosterTable).go();
          await _db.delete(_db.codeRosterTable).go();
        }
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
        await _applyStagedCodes();
        await _db.delete(_db.faceRosterStagingTable).go();
        await _db.delete(_db.codeRosterStagingTable).go();
        final prev = await state();
        await _db.into(_db.faceRosterStateTable).insertOnConflictUpdate(FaceRosterStateTableCompanion.insert(
              id: const Value(1),
              appliedRevision: rosterRevision,
              scopeRevision: scopeRevision,
              reportedRevision: prev.reportedRevision > rosterRevision ? rosterRevision : prev.reportedRevision,
              updatedAtMs: _now().millisecondsSinceEpoch,
            ));
      });

  /// Mesma regra dos rostos: REVOKE apaga a versão informada e as anteriores;
  /// UPSERT nunca volta para uma versão mais velha.
  Future<void> _applyStagedCodes() async {
    final staged = await (_db.select(_db.codeRosterStagingTable)..orderBy([(t) => OrderingTerm.asc(t.revision), (t) => OrderingTerm.asc(t.seq)])).get();
    for (final s in staged) {
      if (s.op == _revoke) {
        await (_db.delete(_db.codeRosterTable)..where((t) => t.codeId.equals(s.codeId) & t.version.isSmallerOrEqualValue(s.version))).go();
        continue;
      }
      final current = await (_db.select(_db.codeRosterTable)..where((t) => t.codeId.equals(s.codeId))).getSingleOrNull();
      if (current != null && current.version > s.version) continue;
      // Um vínculo tem um código ativo: a versão nova de outro codeId substitui a antiga.
      await (_db.delete(_db.codeRosterTable)..where((t) => t.employmentLinkId.equals(s.employmentLinkId!) & t.codeId.equals(s.codeId).not())).go();
      await _db.into(_db.codeRosterTable).insertOnConflictUpdate(CodeRosterTableCompanion.insert(
            codeId: s.codeId,
            version: s.version,
            personId: s.personId!,
            employmentLinkId: s.employmentLinkId!,
            companyId: s.companyId!,
            displayName: s.displayName!,
            salt: s.salt!,
            codeSha256: s.codeSha256!,
            revision: s.revision,
          ));
    }
  }

  @override
  Future<void> discard() => _db.transaction(() async {
        await _db.delete(_db.faceRosterTable).go();
        await _db.delete(_db.faceRosterStagingTable).go();
        await _db.delete(_db.codeRosterTable).go();
        await _db.delete(_db.codeRosterStagingTable).go();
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
