import 'dart:typed_data';

/// Foto do ponto por código esperando envio, já com o destino do evento resolvido.
class PendingPhoto {
  const PendingPhoto({required this.eventId, required this.jpeg, required this.eventAccepted});
  final String eventId;
  final Uint8List jpeg;

  /// true: evento aceito pelo servidor (ACKED), a foto pode subir.
  /// false: evento recusado (REJECTED_REVIEW), a foto não tem para onde ir.
  final bool eventAccepted;

  @override
  String toString() => 'PendingPhoto(eventId: $eventId)';
}

/// Fila local de fotos (tabela `pending_photos`). Sobrevive a reinício.
abstract interface class PhotoQueue {
  /// Fotos cujo evento já tem resposta final do servidor (aceito ou recusado).
  Future<List<PendingPhoto>> resolved({required int limit});

  Future<void> remove(String eventId);
}
