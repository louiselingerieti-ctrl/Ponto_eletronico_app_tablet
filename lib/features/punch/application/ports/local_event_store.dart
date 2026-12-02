import 'dart:typed_data';

import '../../domain/punch_event.dart';

/// Resultado de um commit local durável.
class CommittedPunch {
  const CommittedPunch({
    required this.eventId,
    required this.deviceSequence,
    required this.payloadSha256,
  });

  final String eventId;
  final int deviceSequence;
  final String payloadSha256;
}

enum EventStoreFailureCode {
  /// Banco não inicializado corretamente (ex.: contador de sequência ausente).
  notInitialized,

  /// Disco cheio.
  diskFull,

  /// Violação de restrição (ex.: eventId repetido).
  constraint,

  /// Qualquer outra falha de E/S ou do SQLite.
  ioError,
}

class EventStoreFailure implements Exception {
  const EventStoreFailure(this.code, [this.cause]);
  final EventStoreFailureCode code;
  final Object? cause;

  @override
  String toString() => 'EventStoreFailure(${code.name})';
}

/// Integridade do livro local de eventos.
class LedgerReport {
  const LedgerReport({
    required this.eventCount,
    required this.nextSequence,
    required this.problems,
  });

  final int eventCount;
  final int nextSequence;

  /// Descrições técnicas, sem dado pessoal. Vazio = íntegro.
  final List<String> problems;

  bool get isIntact => problems.isEmpty;
}

abstract interface class LocalEventStore {
  /// Em UMA transação: aloca a sequência, sela o evento (hash encadeado),
  /// grava o evento e sua pendência de envio (e [photoJpeg], se houver, na fila
  /// de fotos). Retorna só após o commit.
  ///
  /// Lança [EventStoreFailure]; nesse caso nada foi gravado.
  Future<CommittedPunch> appendWithPendingSync(
    PunchDraft draft, {
    required DateTime recordedAt,
    Uint8List? photoJpeg,
  });

  /// Verifica sequência contínua, contador coerente e cadeia de hashes.
  Future<LedgerReport> inspectLedger();

  /// Horário (UTC) do ponto mais recente da pessoa gravado neste terminal com
  /// |horário − [around]| < [window]; null se não houver. Mesma regra do servidor
  /// (qualquer ponto dentro da janela, não só o maior horário), então um ponto
  /// carimbado com o relógio errado não desliga a trava. Usado pela trava de
  /// repetição, que assim sobrevive a reinício do app.
  Future<DateTime?> punchNear(String personId, {required DateTime around, required Duration window});
}
