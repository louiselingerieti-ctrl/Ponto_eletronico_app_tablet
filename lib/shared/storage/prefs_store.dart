import 'dart:typed_data';

/// Preferências pequenas do terminal (texto por nome): arquivos na pasta de
/// dados no Android, localStorage no navegador.
abstract interface class PrefsStore {
  /// null = nunca gravado.
  Future<String?> read(String name);
  Future<void> write(String name, String value);
}

/// Um conjunto de bytes guardado à parte (a logo da empresa).
abstract interface class BytesSlot {
  /// null = ausente ou ilegível.
  Future<Uint8List?> read();

  /// null apaga.
  Future<void> write(Uint8List? bytes);
}
