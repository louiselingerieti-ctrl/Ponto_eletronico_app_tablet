import 'package:drift/drift.dart';

import '../../../../infrastructure/database/app_database.dart';
import '../../../sync/domain/sync_state.dart';
import '../../application/ports/terminal_report.dart';

/// Leitura SQL só-consulta sobre o banco do terminal.
class DriftTerminalReport implements TerminalReport {
  DriftTerminalReport(this._db);
  final AppDatabase _db;

  /// Nome do cadastro: primeiro no roster facial, depois no de códigos.
  static const _nameSql = '''
    COALESCE(
      (SELECT f.display_name FROM face_roster f WHERE f.person_id = p.person_id LIMIT 1),
      (SELECT c.display_name FROM code_roster c WHERE c.person_id = p.person_id LIMIT 1)
    )''';

  @override
  Future<GeneralCounts> generalCounts() async {
    final row = await _db.customSelect(
      '''SELECT
           (SELECT count(*) FROM punch_events) AS punches,
           (SELECT count(*) FROM event_sync WHERE state <> ?) AS pending,
           (SELECT count(*) FROM code_roster) AS codes''',
      variables: [Variable.withString(SyncState.acked.wire)],
      readsFrom: {_db.punchEventsTable, _db.eventSyncTable, _db.codeRosterTable},
    ).getSingle();
    return GeneralCounts(punches: row.read<int>('punches'), pendingPunches: row.read<int>('pending'), codes: row.read<int>('codes'));
  }

  @override
  Future<List<PunchRow>> punches({required DateTime fromUtc, required DateTime toUtc, bool pendingOnly = false, int limit = 300}) async {
    final rows = await _db.customSelect(
      '''SELECT p.event_id, p.person_id, p.occurred_at_utc_ms, s.state, $_nameSql AS display_name
         FROM punch_events p JOIN event_sync s ON s.event_id = p.event_id
         WHERE p.occurred_at_utc_ms >= ? AND p.occurred_at_utc_ms < ?
           ${pendingOnly ? 'AND s.state <> ?' : ''}
         ORDER BY p.occurred_at_utc_ms DESC
         LIMIT ?''',
      variables: [
        Variable.withInt(fromUtc.millisecondsSinceEpoch),
        Variable.withInt(toUtc.millisecondsSinceEpoch),
        if (pendingOnly) Variable.withString(SyncState.acked.wire),
        Variable.withInt(limit),
      ],
      readsFrom: {_db.punchEventsTable, _db.eventSyncTable, _db.faceRosterTable, _db.codeRosterTable},
    ).get();
    return [
      for (final r in rows)
        PunchRow(
          eventId: r.read<String>('event_id'),
          personId: r.read<String>('person_id'),
          displayName: r.readNullable<String>('display_name'),
          occurredAt: DateTime.fromMillisecondsSinceEpoch(r.read<int>('occurred_at_utc_ms'), isUtc: true),
          state: SyncState.fromWire(r.read<String>('state')),
        ),
    ];
  }

  @override
  Future<List<TerminalIncident>> recentIncidents({int limit = 100}) async {
    final rows = await (_db.select(_db.incidentsTable)
          ..orderBy([(t) => OrderingTerm.desc(t.occurredAtMs)])
          ..limit(limit))
        .get();
    return [
      for (final r in rows)
        TerminalIncident(code: r.code, occurredAt: DateTime.fromMillisecondsSinceEpoch(r.occurredAtMs, isUtc: true), detail: r.detail),
    ];
  }
}
