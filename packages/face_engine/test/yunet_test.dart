import 'dart:math' as math;
import 'dart:typed_data';

import 'package:face_engine/face_engine.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uma célula como o motor nativo devolve: stride, linha, coluna, cls, obj, bbox(4), kps(10).
List<double> cell({int stride = 8, int r = 10, int c = 20, double cls = 1, double obj = 1, List<double> bbox = const [0, 0, 0, 0], List<double>? kps}) =>
    [stride.toDouble(), r.toDouble(), c.toDouble(), cls, obj, ...bbox, ...(kps ?? List.filled(10, 0.0))];

Float32List cells(List<List<double>> list) => Float32List.fromList([for (final c in list) ...c]);

/// Rosto frontal (os 5 pontos de referência do SFace), escalado e deslocado,
/// com o nariz deslocado ao longo da linha dos olhos para simular o giro.
FiveLandmarks face({double yawDeg = 0, double rollDeg = 0, double scale = 3, double tx = 150, double ty = 200}) {
  final ref = sfaceReference;
  final eyeMid = P((ref[0].x + ref[1].x) / 2, (ref[0].y + ref[1].y) / 2);
  final eyeDist = ref[1].x - ref[0].x;
  final pts = [...ref];
  // nariz exatamente no meio dos olhos (horizontal) + deslocamento do giro
  pts[2] = P(eyeMid.x + noseDepthRatio * eyeDist * math.tan(yawDeg * math.pi / 180), ref[2].y);
  final r = rollDeg * math.pi / 180;
  P t(P p) => P(scale * (p.x * math.cos(r) - p.y * math.sin(r)) + tx, scale * (p.x * math.sin(r) + p.y * math.cos(r)) + ty);
  final s = pts.map(t).toList();
  return FiveLandmarks(rightEye: s[0], leftEye: s[1], nose: s[2], mouthRight: s[3], mouthLeft: s[4]);
}

DetectedFace detected(FiveLandmarks l, {double left = 150, double top = 200, double size = 340}) =>
    DetectedFace(left: left, top: top, width: size, height: size * 1.2, score: .95, landmarks: l);

void main() {
  group('YuNet: decodificação igual à do OpenCV (FaceDetectorYN::postProcess)', () {
    test('nota = raiz de cls × obj, cada um limitado a 0–1', () {
      expect(yunetScore(.81, 1), closeTo(.9, 1e-9));
      expect(yunetScore(1.4, 1.2), 1);
      expect(yunetScore(-.2, .9), 0);
    });

    test('caixa e pontos: (coluna + desvio) × stride, tamanho = exp(desvio) × stride', () {
      final f = decodeYunet(
        cells([
          cell(stride: 16, r: 5, c: 7, bbox: [.5, .25, math.log(4), math.log(2)], kps: [.1, .2, .3, .4, .5, .6, .7, .8, .9, 1.0]),
        ]),
        scale: 1,
      ).single;
      // centro (7.5×16, 5.25×16) = (120, 84); tamanho (64, 32)
      expect(f.left, closeTo(120 - 32, 1e-4));
      expect(f.top, closeTo(84 - 16, 1e-4));
      expect(f.width, closeTo(64, 1e-4));
      expect(f.height, closeTo(32, 1e-4));
      expect(f.landmarks.rightEye.x, closeTo((7 + .1) * 16, 1e-4));
      expect(f.landmarks.rightEye.y, closeTo((5 + .2) * 16, 1e-4));
      expect(f.landmarks.mouthLeft.x, closeTo((7 + .9) * 16, 1e-4));
      expect(f.landmarks.mouthLeft.y, closeTo((5 + 1.0) * 16, 1e-4));
    });

    test('volta para a imagem em pé dividindo pela escala do encaixe', () {
      final f = decodeYunet(cells([cell(stride: 8, r: 10, c: 20)]), scale: .5).single;
      expect(f.left, closeTo((160 - 4) / .5, 1e-4));
      expect(f.width, closeTo(8 / .5, 1e-4));
      expect(f.landmarks.nose.x, closeTo(160 / .5, 1e-4));
    });

    test('abaixo do limiar fica de fora', () {
      expect(decodeYunet(cells([cell(cls: .8, obj: .8)]), scale: 1), isEmpty); // nota .8 < .9
      expect(decodeYunet(cells([cell(cls: .8, obj: .8)]), scale: 1, scoreThreshold: .7), hasLength(1));
    });

    test('NMS: caixas sobrepostas ficam só com a de maior nota; separadas ficam as duas', () {
      final big = [0.0, 0.0, math.log(10), math.log(10)]; // 80×80 px no stride 8
      final out = decodeYunet(
        cells([
          cell(r: 10, c: 10, cls: .92, bbox: big), // mesma região, nota menor
          cell(r: 10, c: 11, cls: .99, bbox: big), // 8 px ao lado: IoU alto
          cell(r: 60, c: 60, cls: .95, bbox: big), // longe
        ]),
        scale: 1,
      );
      expect(out, hasLength(2));
      expect(out.first.score, closeTo(math.sqrt(.99), 1e-6), reason: 'maior nota primeiro');
      expect(out.last.left, closeTo(60 * 8 - 40, 1e-4));
    });

    test('saída com tamanho errado é recusada', () {
      expect(() => decodeYunet(Float32List(18), scale: 1), throwsArgumentError);
    });
  });

  group('giro da cabeça pelos 5 pontos (estimativa a calibrar)', () {
    test('de frente: yaw e roll perto de zero', () {
      final p = estimateHeadPose(face());
      expect(p.yaw.abs(), lessThan(.5));
      expect(p.roll.abs(), lessThan(.5));
    });

    test('nariz deslocado = yaw do modelo, para os dois lados', () {
      expect(estimateHeadPose(face(yawDeg: 30)).yaw, closeTo(30, .5));
      expect(estimateHeadPose(face(yawDeg: -30)).yaw, closeTo(-30, .5));
    });

    test('inclinar a cabeça muda o roll e não o yaw', () {
      final p = estimateHeadPose(face(rollDeg: 15));
      expect(p.roll, closeTo(15, .5));
      expect(p.yaw.abs(), lessThan(.5));
    });
  });

  group('prova de vida com o YuNet (sem olhos e sem trackingId)', () {
    FaceObservation o(FiveLandmarks l, {double left = 150}) => observe(detected(l, left: left), imageWidth: 640, imageHeight: 900);

    test('observação: olhos e tracking ficam nulos, a qualidade passa de frente', () {
      final f = o(face());
      expect(f.leftEyeOpen, isNull);
      expect(f.trackingId, isNull);
      expect(const QualityRules().check([f]), isNull);
    });

    test('virar o rosto e voltar passa; foto parada estoura o tempo', () {
      final l = LivenessCheck(challenges: const [Challenge.turnHead]);
      expect(l.onFrame([o(face())], 0), isA<Searching>());
      expect(l.onFrame([o(face())], 450), isA<Challenging>());
      expect((l.onFrame([o(face(yawDeg: 30))], 600) as Challenging).progress, .5);
      expect(l.onFrame([o(face())], 700), isA<Passed>());

      final foto = LivenessCheck(challenges: const [Challenge.turnHead]);
      foto.onFrame([o(face())], 0);
      foto.onFrame([o(face())], 450);
      expect(foto.onFrame([o(face())], 7000), isA<Failed>());
    });

    test('sem trackingId, um rosto que "pula" de lugar conta como troca', () {
      final l = LivenessCheck(challenges: const [Challenge.turnHead]);
      l.onFrame([o(face())], 0);
      l.onFrame([o(face())], 450);
      expect(l.onFrame([o(face(), left: 400)], 600), isA<Failed>());
    });
  });
}
