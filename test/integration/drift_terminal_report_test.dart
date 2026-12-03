import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/report/adapters/outbound/drift_terminal_report.dart';
import 'package:ponto_terminal/features/sync/domain/sync_state.dart';
import 'package:ponto_terminal/infrastructure/database/app_database.dart';

import '../support/storage_helpers.dart';

/// Leitura do painel de configurações sobre o banco real (sem alterar nada).
void main() {
  late TempStorage storage;
  late AppDatabase db;
  late DriftTerminalReport report;

  setUp(() async {
    storage = TempStorage();
    db = await storage.openOrFail();
    report = DriftTerminalReport(db);
  });

  tearDown(() async {
    await db.close();
    storage.dispose();
  });

  var seq = 0;
  Future<void> punch(String id, DateTime at, String person, SyncState state) async {
    seq++;
    await db.customStatement(
      'INSERT INTO punch_events (event_id, device_sequence, tenant_id, company_id, device_id, person_id, occurred_at_utc_ms, recorded_at_ms, clock_quality, source_type, contract_version, canonical_payload, payload_sha256) '
      'VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)',
      [id, seq, "t1", "c1", "d1", person, at.toUtc().millisecondsSinceEpoch, at.toUtc().millisecondsSinceEpoch, 'TRUSTED', 'FACE', 1, '{}', 'sha$seq'],
    );
    await db.customStatement(
      'INSERT INTO event_sync (event_id, state, next_attempt_at_ms, updated_at_ms) VALUES (?,?,?,?)',
      [id, state.wire, 0, 0],
    );
  }

  Future<void> faceName(String person, String name) => db.customStatement(
        'INSERT INTO face_roster (credential_id, version, person_id, employment_link_id, company_id, display_name, template, model_version, revision) VALUES (?,?,?,?,?,?,?,?,?)',
        ['cred-$person', 1, person, 'vinc-$person', 'c1', name, Uint8List(512), 'sface', 1],
      );

  final dia = DateTime(2026, 12, 3);
  final proximoDia = DateTime(2026, 12, 4);

  test('contagens gerais: pontos, pendentes (ainda não aceitos) e cadastros de código', () async {
    await punch('e1', DateTime(2026, 12, 3, 8), 'p1', SyncState.acked);
    await punch('e2', DateTime(2026, 12, 3, 9), 'p1', SyncState.pending);
    await punch('e3', DateTime(2026, 12, 3, 10), 'p2', SyncState.rejectedReview);
    final g = await report.generalCounts();
    expect(g.punches, 3);
    expect(g.pendingPunches, 2);
    expect(g.codes, 0);
  });

  test('pontos do dia, do mais recente ao mais antigo, com nome do cadastro', () async {
    await faceName('p1', 'Maria Silva');
    await punch('e1', DateTime(2026, 12, 3, 8), 'p1', SyncState.acked);
    await punch('e2', DateTime(2026, 12, 3, 9), 'p2', SyncState.pending);
    await punch('ontem', DateTime(2026, 12, 2, 23), 'p1', SyncState.acked);
    final rows = await report.punches(fromUtc: dia.toUtc(), toUtc: proximoDia.toUtc());
    expect(rows.map((r) => r.eventId), ['e2', 'e1'], reason: 'ontem fica de fora; mais recente primeiro');
    expect(rows[1].displayName, 'Maria Silva');
    expect(rows[0].displayName, isNull, reason: 'sem cadastro neste tablet');
    expect(rows[1].state, SyncState.acked);
  });

  test('só pendentes deixa de fora os já aceitos pelo servidor', () async {
    await punch('e1', DateTime(2026, 12, 3, 8), 'p1', SyncState.acked);
    await punch('e2', DateTime(2026, 12, 3, 9), 'p1', SyncState.inFlight);
    final rows = await report.punches(fromUtc: dia.toUtc(), toUtc: proximoDia.toUtc(), pendingOnly: true);
    expect(rows.map((r) => r.eventId), ['e2']);
  });

  test('ocorrências: mais recentes primeiro, com o detalhe quando houver', () async {
    await db.customStatement('INSERT INTO incidents (code, occurred_at_ms, detail) VALUES (?,?,?)', ['DEVICE_ACTIVATED', DateTime.utc(2026, 12, 1).millisecondsSinceEpoch, null]);
    await db.customStatement('INSERT INTO incidents (code, occurred_at_ms, detail) VALUES (?,?,?)', ['DEVICE_REVOKED', DateTime.utc(2026, 12, 2).millisecondsSinceEpoch, 'revogado no portal']);
    final itens = await report.recentIncidents();
    expect(itens.map((i) => i.code), ['DEVICE_REVOKED', 'DEVICE_ACTIVATED']);
    expect(itens.first.detail, 'revogado no portal');
    expect(itens.last.detail, isNull);
  });
}
