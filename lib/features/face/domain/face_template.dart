import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:face_engine/core.dart';

/// Tamanho do template no formato `f32le-128-l2`.
const templateByteLength = 512;
const _dimensions = 128;

class TemplateFormatException implements Exception {
  const TemplateFormatException(this.reason);

  /// Motivo técnico (nunca contém o vetor).
  final String reason;

  @override
  String toString() => 'TemplateFormatException($reason)';
}

/// 128 float32 little-endian.
Uint8List templateToBytes(FaceVector v) {
  final data = ByteData(templateByteLength);
  for (var i = 0; i < _dimensions; i++) {
    data.setFloat32(i * 4, v.values[i], Endian.little);
  }
  return data.buffer.asUint8List();
}

/// Lê 512 bytes e confere: sem NaN/infinito e norma 1 ± 0,01 (mesma regra do servidor).
FaceVector templateFromBytes(Uint8List bytes) {
  if (bytes.length != templateByteLength) throw TemplateFormatException('length_${bytes.length}');
  final data = ByteData.sublistView(bytes);
  final values = List<double>.filled(_dimensions, 0);
  var norm = 0.0;
  for (var i = 0; i < _dimensions; i++) {
    final x = data.getFloat32(i * 4, Endian.little);
    if (x.isNaN || x.isInfinite) throw const TemplateFormatException('not_finite');
    values[i] = x;
    norm += x * x;
  }
  norm = math.sqrt(norm);
  if ((norm - 1).abs() > 0.01) throw const TemplateFormatException('norm');
  return FaceVector.normalized(values);
}

/// Base64 padrão (com `=`) do template, como trafega no `complete` e no roster.
String encodeTemplate(FaceVector v) => base64.encode(templateToBytes(v));

FaceVector decodeTemplate(String text) {
  final Uint8List bytes;
  try {
    bytes = base64.decode(text);
  } on FormatException {
    throw const TemplateFormatException('base64');
  }
  return templateFromBytes(bytes);
}
