import 'dart:typed_data';

/// Foto do ponto por código esperando envio, já com o destino do evento resolvido.
class PendingPhoto {
  const PendingPhoto({required this.eventId, required this.jpeg, required this.eventAccepted, required this.createdAt});
  final String eventId;
  final Uint8List jpeg;

  /// Quando a foto foi tirada (relógio do tablet).
  final DateTime createdAt;

  /// true: evento aceito pelo servidor (ACKED), a foto pode subir.
  /// false: evento recusado (REJECTED_REVIEW), a foto não tem para onde ir.
  final bool eventAccepted;

  @override
  String toString() => 'PendingPhoto(eventId: $eventId)';
}

/// Fila local de fotos (tabela `pending_photos`). Sobrevive a reinício.
abstract interface class PhotoQueue {
  /// Fotos cujo evento já tem resposta final do servidor (aceito ou recusado),
  /// da mais antiga para a mais nova, sem as de [skip] (em espera).
  Future<List<PendingPhoto>> resolved({required int limit, Set<String> skip = const {}});

  Future<void> remove(String eventId);
}
