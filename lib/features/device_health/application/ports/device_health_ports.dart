import '../../domain/clock.dart';

/// Lê os sinais brutos de relógio da plataforma. Relógio civil e monotônico
/// devem ser lidos no mesmo instante (lado nativo), não em chamadas separadas.
abstract interface class ClockSignalSource {
  Future<ClockSignals> read();
}

abstract interface class ClockReferenceStore {
  Future<ClockReference?> load();
  Future<void> save(ClockReference reference);
}

/// Porta do guia: leitura de relógio já com qualidade avaliada.
abstract interface class ClockMonitor {
  Future<ClockReading> read();
}

/// Registro de incidentes técnicos. [detail] nunca contém dado pessoal,
/// template, imagem, token ou chave.
abstract interface class IncidentLog {
  Future<void> record(String code, {required DateTime at, String? detail});
}
