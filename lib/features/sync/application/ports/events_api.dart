import 'dart:typed_data';

import 'sync_queue.dart';

/// `POST /v1/device-events/batch` (contrato facial v1, seção 3). Erros do lote
/// inteiro chegam como `DeviceApiFailure` (com `status` HTTP).
abstract interface class EventsApi {
  Future<List<EventResult>> sendEvents(String accessToken, List<OutboundEvent> events);

  /// `PUT /v1/device-events/:eventId/photo` (ponto por código). Rede, 401, 429 e
  /// 5xx chegam como `DeviceApiFailure` (tentar de novo depois).
  Future<PhotoUploadResult> putEventPhoto(String accessToken, String eventId, Uint8List jpeg);
}

enum PhotoUploadResult {
  /// Gravada (ou já estava).
  ok,

  /// O servidor ainda não conhece o evento: fica e tenta depois.
  notFound,

  /// Recusada para sempre (hash, tamanho, formato): apagar.
  rejected,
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
