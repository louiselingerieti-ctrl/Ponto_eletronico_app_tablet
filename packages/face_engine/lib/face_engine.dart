/// Motor de reconhecimento facial no aparelho, sem nuvem e sem licença paga:
/// detecção com o YuNet (OpenCV Zoo, MIT) e vetor do rosto com o SFace
/// (OpenCV Zoo, Apache-2.0), os dois no ONNX Runtime para Android (MIT).
/// A comparação 1:N ([Gallery]) e a prova de vida ([LivenessCheck]) são nossas.
library;

import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'src/core/alignment.dart';
import 'src/core/liveness.dart';
import 'src/core/matching.dart';
import 'src/core/yunet.dart';

export 'src/core/alignment.dart';
export 'src/core/liveness.dart';
export 'src/core/matching.dart';
export 'src/core/metrics.dart';
export 'src/core/yunet.dart';

/// Quadro da câmera em NV21, como sai do sensor, e quantos graus girar
/// (horário) para ficar em pé. No navegador a câmera entrega RGBA ([rgba],
/// 4 bytes por pixel) e [nv21] fica vazio.
class CameraFrame {
  const CameraFrame({required this.nv21, required this.width, required this.height, required this.rotation, this.rgba});
  final Uint8List nv21;
  final int width, height, rotation;
  final Uint8List? rgba;

  Map<String, Object?> get _pixels => {'nv21': nv21, if (rgba != null) 'rgba': rgba, 'width': width, 'height': height, 'rotation': rotation};
}

class EmbedResult {
  const EmbedResult(this.vector, this.inferenceMs, this.totalMs);
  final FaceVector vector;
  final int inferenceMs, totalMs;
}

/// Rostos de um quadro, em pixels da imagem em pé ([uprightWidth] × [uprightHeight]).
class Detection {
  const Detection({required this.faces, required this.uprightWidth, required this.uprightHeight, required this.inferenceMs, required this.totalMs});
  final List<DetectedFace> faces;
  final int uprightWidth, uprightHeight;

  /// [inferenceMs]: só o modelo; [totalMs]: preparo do quadro + modelo (no nativo).
  final int inferenceMs, totalMs;

  List<FaceObservation> get observations => [for (final f in faces) observe(f, imageWidth: uprightWidth, imageHeight: uprightHeight)];
}

/// Modelos oficiais do SFace (baixados por tools/fetch_models.sh, conferidos por SHA-256).
enum SfaceModel {
  fp32('assets/models/face_recognition_sface_2021dec.onnx'),
  int8('assets/models/face_recognition_sface_2021dec_int8.onnx');

  const SfaceModel(this.asset);
  final String asset;
}

/// Modelo oficial do YuNet (tools/fetch_models.sh, conferido por SHA-256).
const yunetAsset = 'assets/models/face_detection_yunet_2023mar.onnx';

class FaceEngine {
  FaceEngine([MethodChannel? channel]) : _channel = channel ?? const MethodChannel('br.com.ponto/face_engine');
  final MethodChannel _channel;

  /// Abre o SFace (um por vez). [model] aponta para o asset no app que usa o motor.
  Future<void> load(SfaceModel model) => _channel.invokeMethod<void>('load', {'asset': model.asset});

  /// Abre o detector YuNet.
  Future<void> loadDetector([String asset = yunetAsset]) => _channel.invokeMethod<void>('loadDetector', {'asset': asset});

  /// Acha os rostos do quadro (YuNet no nativo, decodificação em [decodeYunet]).
  Future<Detection> detect(CameraFrame frame, {double scoreThreshold = yunetScoreThreshold}) async {
    final r = await _channel.invokeMapMethod<String, Object?>('detect', {
      ...frame._pixels,
      'scoreThreshold': scoreThreshold,
    });
    final cells = r?['cells'];
    if (r == null || cells is! Float32List) throw const FormatException('O detector não devolveu resultado.');
    return Detection(
      faces: decodeYunet(cells, scale: (r['scale'] as num).toDouble(), scoreThreshold: scoreThreshold),
      uprightWidth: (r['width'] as num).toInt(),
      uprightHeight: (r['height'] as num).toInt(),
      inferenceMs: (r['inferenceMs'] as num).toInt(),
      totalMs: (r['totalMs'] as num).toInt(),
    );
  }

  /// Recorta o rosto alinhado (112×112) direto do quadro e devolve o vetor de 128 números.
  Future<EmbedResult> embed(CameraFrame frame, FiveLandmarks landmarks) async {
    final m = alignToSface(landmarks);
    final r = await _channel.invokeMapMethod<String, Object?>('embed', {
      'nv21': frame.nv21,
      'width': frame.width,
      'height': frame.height,
      'rotation': frame.rotation,
      'matrix': Float64List.fromList(m.toList()),
    });
    final v = r?['vector'];
    if (v is! Float32List) throw const FormatException('O motor não devolveu o vetor do rosto.');
    return EmbedResult(FaceVector.normalized(v), (r!['inferenceMs'] as num).toInt(), (r['totalMs'] as num).toInt());
  }

  /// Foto JPEG do quadro (em pé, lado maior ≤ [maxSide]) para o ponto por código.
  /// O nativo baixa a qualidade até caber em [maxBytes]; se não couber, erro.
  /// Só para a foto que vai ao RH: nada é gravado aqui.
  Future<Uint8List> jpegFromFrame(CameraFrame frame, {int maxSide = 640, int quality = 70, int maxBytes = 200000}) async {
    final r = await _channel.invokeMethod<Uint8List>('jpegFromFrame', {
      ...frame._pixels,
      'maxSide': maxSide,
      'quality': quality,
      'maxBytes': maxBytes,
    });
    if (r == null || r.length < 3 || r[0] != 0xFF || r[1] != 0xD8 || r[2] != 0xFF) throw const FormatException('O motor não devolveu uma foto JPEG.');
    return r;
  }

  Future<void> close() => _channel.invokeMethod<void>('close');
}
