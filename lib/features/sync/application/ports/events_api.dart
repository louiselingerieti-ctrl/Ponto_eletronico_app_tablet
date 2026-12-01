import 'sync_queue.dart';

/// `POST /v1/device-events/batch` (contrato facial v1, seção 3). Erros do lote
/// inteiro chegam como `DeviceApiFailure` (com `status` HTTP).
abstract interface class EventsApi {
  Future<List<EventResult>> sendEvents(String accessToken, List<OutboundEvent> events);
}

enum EventResultStatus {
  accepted('ACCEPTED'),
  duplicate('DUPLICATE'),
  conflict('CONFLICT'),
  rejected('REJECTED');

  const EventResultStatus(this.wire);
  final String wire;

  static EventResultStatus? fromWire(String v) => values.where((s) => s.wire == v).firstOrNull;
}

class EventResult {
  const EventResult({required this.index, required this.eventId, required this.status, this.code});
  final int index;
  final String? eventId;
  final EventResultStatus status;
  final String? code;
}

/// Corpo do lote: o payload vai como TEXTO, exatamente como gravado, mais o hash.
Map<String, Object?> eventBatchBody(List<OutboundEvent> events) => {
      'events': [
        for (final e in events) {'payload': e.canonicalPayload, 'payloadSha256': e.payloadSha256},
      ],
    };
