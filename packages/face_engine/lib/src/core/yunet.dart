import 'dart:math' as math;
import 'dart:typed_data';

import 'alignment.dart';
import 'liveness.dart';

/// Detector de rosto YuNet (OpenCV Zoo, `face_detection_yunet_2023mar.onnx`, MIT).
///
/// O modelo oficial tem entrada FIXA 1×3×640×640 (BGR, 0–255, sem normalização,
/// como o `blobFromImage` do OpenCV). O motor nativo encaixa o quadro em pé
/// nesse quadrado (escala uniforme, sobra preenchida com preto embaixo e à
/// direita, como o `padWithDivisor` do OpenCV) e devolve só as células que
/// passaram do limiar. A decodificação abaixo é a de `FaceDetectorYN`
/// (opencv/modules/objdetect/src/face_detect.cpp, `postProcess` + `NMSBoxes`).
const yunetInputSize = 640;
const yunetStrides = [8, 16, 32];

/// Valores por célula enviados pelo motor nativo:
/// stride, linha, coluna, cls, obj, bbox(4), kps(10).
const yunetCellLength = 19;

/// Padrões do OpenCV (`FaceDetectorYN::create`, demo do OpenCV Zoo).
const yunetScoreThreshold = 0.9;
const yunetNmsThreshold = 0.3;
const yunetTopK = 5000;

/// Um rosto achado, em pixels da imagem EM PÉ (a mesma do alinhamento).
class DetectedFace {
  const DetectedFace({required this.left, required this.top, required this.width, required this.height, required this.score, required this.landmarks});
  final double left, top, width, height, score;

  /// Ordem do OpenCV: olho direito da pessoa (à esquerda na imagem), olho
  /// esquerdo, ponta do nariz, canto direito da boca, canto esquerdo.
  final FiveLandmarks landmarks;
}

double _clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

/// Nota da célula, como no OpenCV: raiz de cls × obj, cada um limitado a 0–1.
double yunetScore(double cls, double obj) => math.sqrt(_clamp01(cls) * _clamp01(obj));

/// Decodifica as células do YuNet. [scale] = quanto a imagem em pé foi
/// multiplicada para caber na entrada (entrada = em pé × scale).
List<DetectedFace> decodeYunet(
  Float32List cells, {
  required double scale,
  double scoreThreshold = yunetScoreThreshold,
  double nmsThreshold = yunetNmsThreshold,
  int topK = yunetTopK,
}) {
  if (cells.length % yunetCellLength != 0) throw ArgumentError('Saída do detector com tamanho inválido (${cells.length}).');
  if (scale <= 0) throw ArgumentError('Escala inválida: $scale');

  final found = <_Raw>[];
  for (var o = 0; o < cells.length; o += yunetCellLength) {
    final stride = cells[o], r = cells[o + 1], c = cells[o + 2];
    final score = yunetScore(cells[o + 3], cells[o + 4]);
    if (score < scoreThreshold) continue;
    final cx = (c + cells[o + 5]) * stride, cy = (r + cells[o + 6]) * stride;
    final w = math.exp(cells[o + 7]) * stride, h = math.exp(cells[o + 8]) * stride;
    final kps = [for (var n = 0; n < 5; n++) P((cells[o + 9 + 2 * n] + c) * stride, (cells[o + 10 + 2 * n] + r) * stride)];
    found.add(_Raw(cx - w / 2, cy - h / 2, w, h, score, kps));
  }

  // NMSBoxes do OpenCV: caixas inteiras (truncadas), maior nota primeiro, topK, IoU > limiar descarta.
  final order = List.generate(found.length, (i) => i)..sort((a, b) => found[b].score.compareTo(found[a].score));
  final kept = <_Raw>[];
  for (final i in order.take(topK)) {
    final f = found[i];
    if (kept.every((k) => _iou(k, f) <= nmsThreshold)) kept.add(f);
  }

  P back(P p) => P(p.x / scale, p.y / scale);
  return [
    for (final f in kept)
      DetectedFace(
        left: f.x / scale,
        top: f.y / scale,
        width: f.w / scale,
        height: f.h / scale,
        score: f.score,
        landmarks: FiveLandmarks(rightEye: back(f.kps[0]), leftEye: back(f.kps[1]), nose: back(f.kps[2]), mouthRight: back(f.kps[3]), mouthLeft: back(f.kps[4])),
      ),
  ];
}

class _Raw {
  _Raw(this.x, this.y, this.w, this.h, this.score, this.kps);
  final double x, y, w, h, score;
  final List<P> kps;
}

double _iou(_Raw a, _Raw b) {
  final ax = a.x.truncate(), ay = a.y.truncate(), aw = a.w.truncate(), ah = a.h.truncate();
  final bx = b.x.truncate(), by = b.y.truncate(), bw = b.w.truncate(), bh = b.h.truncate();
  final iw = math.min(ax + aw, bx + bw) - math.max(ax, bx), ih = math.min(ay + ah, by + bh) - math.max(ay, by);
  if (iw <= 0 || ih <= 0) return 0;
  final inter = iw * ih, union = aw * ah + bw * bh - inter;
  return union <= 0 ? 0 : inter / union;
}

/// Giro da cabeça estimado só com os 5 pontos (o YuNet não dá ângulos).
///  - roll: inclinação da linha dos olhos;
///  - yaw: quanto a ponta do nariz sai do meio dos olhos, ao longo dessa linha,
///    em relação à distância entre os olhos. Modelo simples: o nariz fica
///    [noseDepthRatio] × (distância entre os olhos) à frente do plano dos olhos,
///    então deslocamento/distância ≈ ratio × tan(yaw).
/// SUPOSIÇÃO a calibrar no tablet: a constante e os limites (12° e 22°) vieram
/// do ML Kit, que mede o ângulo de outro jeito.
const noseDepthRatio = 0.5;

({double yaw, double roll}) estimateHeadPose(FiveLandmarks l) {
  final dx = l.leftEye.x - l.rightEye.x, dy = l.leftEye.y - l.rightEye.y;
  final eyes = math.sqrt(dx * dx + dy * dy);
  if (eyes < 1e-6) return (yaw: 0, roll: 0);
  final mx = (l.leftEye.x + l.rightEye.x) / 2, my = (l.leftEye.y + l.rightEye.y) / 2;
  final along = ((l.nose.x - mx) * dx + (l.nose.y - my) * dy) / eyes; // projeção na linha dos olhos
  const deg = 180 / math.pi;
  return (yaw: math.atan(along / eyes / noseDepthRatio) * deg, roll: math.atan2(dy, dx) * deg);
}

/// Converte para o formato que a prova de vida e as regras de qualidade usam.
/// O YuNet não informa olho aberto nem acompanha o rosto entre quadros:
/// `leftEyeOpen`/`rightEyeOpen` e `trackingId` ficam `null` (a prova de vida
/// usa então a continuidade da posição para saber se é o mesmo rosto).
FaceObservation observe(DetectedFace f, {required int imageWidth, required int imageHeight}) {
  final pose = estimateHeadPose(f.landmarks);
  return FaceObservation(
    trackingId: null,
    left: f.left,
    top: f.top,
    width: f.width,
    height: f.height,
    imageWidth: imageWidth,
    imageHeight: imageHeight,
    leftEyeOpen: null,
    rightEyeOpen: null,
    yaw: pose.yaw,
    roll: pose.roll,
    landmarks: f.landmarks,
  );
}
