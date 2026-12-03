import '../../../sync/domain/sync_state.dart';

/// Contagens gerais do que está guardado neste tablet.
class GeneralCounts {
  const GeneralCounts({required this.punches, required this.pendingPunches, required this.codes});
  final int punches;

  /// Pontos ainda não aceitos pelo servidor (pendentes, em envio ou para revisão).
  final int pendingPunches;
  final int codes;
}

/// Um ponto registrado neste tablet (sem foto, sem rosto: só o que a tela mostra).
class PunchRow {
  const PunchRow({required this.eventId, required this.personId, required this.displayName, required this.occurredAt, required this.state});
  final String eventId;
  final String personId;

  /// Nome do cadastro neste tablet; null se a pessoa não estiver mais no roster.
  final String? displayName;

  /// Horário do ponto em UTC.
  final DateTime occurredAt;
  final SyncState state;
}

/// Uma ocorrência gravada pelo terminal (ativação, bloqueio, falha, relógio...).
class TerminalIncident {
  const TerminalIncident({required this.code, required this.occurredAt, this.detail});
  final String code;
  final DateTime occurredAt;
  final String? detail;
}

/// Leitura do que está guardado neste tablet, para o painel de configurações.
/// Só consulta: nunca altera o livro de pontos nem a fila de envio.
abstract interface class TerminalReport {
  Future<GeneralCounts> generalCounts();

  /// Pontos com horário entre [fromUtc] (inclusive) e [toUtc] (exclusive), do mais recente ao mais antigo.
  Future<List<PunchRow>> punches({required DateTime fromUtc, required DateTime toUtc, bool pendingOnly = false, int limit = 300});

  /// Ocorrências mais recentes primeiro.
  Future<List<TerminalIncident>> recentIncidents({int limit = 100});
}
