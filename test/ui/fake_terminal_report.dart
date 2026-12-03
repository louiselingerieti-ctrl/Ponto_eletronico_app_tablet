import 'package:ponto_terminal/features/report/application/ports/terminal_report.dart';
import 'package:ponto_terminal/features/sync/domain/sync_state.dart';

/// Leitura falsa do terminal para os testes de tela (sem banco).
class FakeTerminalReport implements TerminalReport {
  FakeTerminalReport({
    this.general = const GeneralCounts(punches: 7, pendingPunches: 5, codes: 3),
    this.punchRows = const [],
    this.incidents = const [],
  });

  final GeneralCounts general;
  final List<PunchRow> punchRows;
  final List<TerminalIncident> incidents;

  @override
  Future<GeneralCounts> generalCounts() async => general;

  @override
  Future<List<PunchRow>> punches({required DateTime fromUtc, required DateTime toUtc, bool pendingOnly = false, int limit = 300}) async => punchRows
      .where((p) => !p.occurredAt.isBefore(fromUtc) && p.occurredAt.isBefore(toUtc))
      .where((p) => !pendingOnly || p.state != SyncState.acked)
      .toList();

  @override
  Future<List<TerminalIncident>> recentIncidents({int limit = 100}) async => incidents;
}
