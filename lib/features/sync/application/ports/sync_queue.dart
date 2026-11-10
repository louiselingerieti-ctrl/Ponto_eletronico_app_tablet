import '../../domain/sync_state.dart';

/// Evento selecionado para envio: só o payload bruto, como foi gravado.
class OutboundEvent {
  const OutboundEvent({
    required this.eventId,
    required this.canonicalPayload,
    required this.payloadSha256,
    required this.attempts,
  });

  final String eventId;
  final String canonicalPayload;
  final String payloadSha256;
  final int attempts;
}

class SyncCounts {
  const SyncCounts(this.byState);
  final Map<SyncState, int> byState;

  int of(SyncState s) => byState[s] ?? 0;
}

abstract interface class SyncQueue {
  /// Seleciona até [limit] eventos PENDING vencidos e os marca IN_FLIGHT com
  /// posse recuperável até `now + lease`.
  Future<List<OutboundEvent>> claimBatch({
    required DateTime now,
    required int limit,
    required Duration lease,
  });

  /// Devolve IN_FLIGHT a PENDING. Com [all] (uso na inicialização) recupera
  /// todos; senão só os de posse vencida. Retorna quantos voltaram.
  Future<int> recoverInFlight({required DateTime now, bool all = false});

  Future<void> markAcked(String eventId,
      {required DateTime now, required String serverStatus});

  Future<void> scheduleRetry(String eventId,
      {required DateTime now,
      required DateTime nextAttemptAt,
      required String errorCode});

  /// Rejeição permanente: fica para revisão, payload intocado.
  Future<void> markForReview(String eventId,
      {required DateTime now, required String reasonCode});

  Future<SyncCounts> counts();
}
