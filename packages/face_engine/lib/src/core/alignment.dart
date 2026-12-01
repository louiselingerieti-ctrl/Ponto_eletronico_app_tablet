import 'dart:math' as math;

/// Ponto 2D em pixels da imagem já em pé (a mesma em que o detector devolve os pontos).
class P {
  const P(this.x, this.y);
  final double x, y;

  @override
  String toString() => '(${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)})';
}

/// Os 5 pontos que o SFace usa, na ordem do OpenCV (`FaceRecognizerSF.alignCrop`):
/// olho direito da PESSOA (fica à esquerda na imagem), olho esquerdo, nariz,
/// canto direito da boca, canto esquerdo da boca.
class FiveLandmarks {
  const FiveLandmarks({required this.rightEye, required this.leftEye, required this.nose, required this.mouthRight, required this.mouthLeft});
  final P rightEye, leftEye, nose, mouthRight, mouthLeft;

  List<P> get points => [rightEye, leftEye, nose, mouthRight, mouthLeft];
}

/// Matriz afim 2×3 `[a b c; d e f]`: (x, y) → (a·x + b·y + c, d·x + e·y + f).
class Affine {
  const Affine(this.a, this.b, this.c, this.d, this.e, this.f);
  final double a, b, c, d, e, f;

  P apply(P p) => P(a * p.x + b * p.y + c, d * p.x + e * p.y + f);
  List<double> toList() => [a, b, c, d, e, f];

  /// Escala da transformação (uniforme numa semelhança).
  double get scale => math.sqrt(a * a + d * d);
}

/// Destino do alinhamento do SFace (imagem 112×112), copiado de
/// opencv/modules/objdetect/src/face_recognize.cpp (getSimilarityTransformMatrix).
const sfaceReference = [P(38.2946, 51.6963), P(73.5318, 51.5014), P(56.0252, 71.7366), P(41.5493, 92.3655), P(70.7299, 92.2041)];
const sfaceSize = 112;

/// Semelhança (rotação + escala uniforme + translação) por mínimos quadrados
/// que leva os 5 pontos do rosto aos 5 pontos de referência do SFace. É a
/// mesma solução do OpenCV (Umeyama) quando não há reflexão, que é o caso de
/// um rosto real.
Affine alignToSface(FiveLandmarks face) {
  final src = face.points, dst = sfaceReference;
  double mx(List<P> l) => l.fold(0.0, (s, p) => s + p.x) / l.length;
  double my(List<P> l) => l.fold(0.0, (s, p) => s + p.y) / l.length;
  final sx = mx(src), sy = my(src), dx = mx(dst), dy = my(dst);

  var num1 = 0.0, num2 = 0.0, den = 0.0;
  for (var i = 0; i < 5; i++) {
    final ux = src[i].x - sx, uy = src[i].y - sy;
    final vx = dst[i].x - dx, vy = dst[i].y - dy;
    num1 += ux * vx + uy * vy;
    num2 += ux * vy - uy * vx;
    den += ux * ux + uy * uy;
  }
  if (den < 1e-6) throw ArgumentError('Pontos do rosto degenerados (todos no mesmo lugar).');
  final a = num1 / den, b = num2 / den;
  // M = [a -b; b a], t = dst_mean − M·src_mean
  return Affine(a, -b, dx - (a * sx - b * sy), b, a, dy - (b * sx + a * sy));
}
