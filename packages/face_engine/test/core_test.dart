import 'dart:math' as math;

import 'package:face_engine/face_engine.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rosto de referência do SFace girado [deg] graus, escalado e deslocado,
/// como apareceria na imagem da câmera.
FiveLandmarks faceAt({double deg = 0, double scale = 2.5, double tx = 300, double ty = 200}) {
  final r = deg * math.pi / 180;
  P t(P p) => P(scale * (p.x * math.cos(r) - p.y * math.sin(r)) + tx, scale * (p.x * math.sin(r) + p.y * math.cos(r)) + ty);
  final s = sfaceReference.map(t).toList();
  return FiveLandmarks(rightEye: s[0], leftEye: s[1], nose: s[2], mouthRight: s[3], mouthLeft: s[4]);
}

FaceVector vec(List<double> head) => FaceVector.normalized([...head, ...List.filled(128 - head.length, 0.0)]);

FaceObservation obs({int? id = 1, double x = 200, double y = 120, double w = 240, double yaw = 0, double roll = 0, double? eyes = .95, bool landmarks = true}) => FaceObservation(
      trackingId: id,
      left: x,
      top: y,
      width: w,
      height: w * 1.2,
      imageWidth: 640,
      imageHeight: 480,
      leftEyeOpen: eyes,
      rightEyeOpen: eyes,
      yaw: yaw,
      roll: roll,
      landmarks: landmarks ? faceAt() : null,
    );

void main() {
  group('alinhamento (igual ao alignCrop do OpenCV)', () {
    for (final (deg, scale) in [(0.0, 1.0), (17.0, 2.5), (-35.0, 0.6), (90.0, 3.2)]) {
      test('rosto girado $deg° e escala $scale cai nos 5 pontos de referência', () {
        final m = alignToSface(faceAt(deg: deg, scale: scale));
        final mapped = faceAt(deg: deg, scale: scale).points.map(m.apply).toList();
        for (var i = 0; i < 5; i++) {
          expect(mapped[i].x, closeTo(sfaceReference[i].x, 1e-6));
          expect(mapped[i].y, closeTo(sfaceReference[i].y, 1e-6));
        }
        expect(m.scale, closeTo(1 / scale, 1e-9));
      });
    }

    test('pontos com ruído: mínimos quadrados, erro pequeno', () {
      final f = faceAt(deg: 8, scale: 2);
      final noisy = FiveLandmarks(
        rightEye: P(f.rightEye.x + 1.5, f.rightEye.y - 1),
        leftEye: P(f.leftEye.x - 1, f.leftEye.y + 2),
        nose: P(f.nose.x, f.nose.y + 4), // detector que marca o nariz um pouco fora da ponta
        mouthRight: f.mouthRight,
        mouthLeft: P(f.mouthLeft.x + 1, f.mouthLeft.y),
      );
      final m = alignToSface(noisy);
      for (var i = 0; i < 5; i++) {
        final p = m.apply(noisy.points[i]);
        expect(math.sqrt(math.pow(p.x - sfaceReference[i].x, 2) + math.pow(p.y - sfaceReference[i].y, 2)), lessThan(2.5));
      }
    });

    test('pontos degenerados são recusados', () {
      const p = P(10, 10);
      expect(() => alignToSface(const FiveLandmarks(rightEye: p, leftEye: p, nose: p, mouthRight: p, mouthLeft: p)), throwsArgumentError);
    });
  });

  group('comparação', () {
    test('vetor normalizado; cosseno 1 consigo, 0 com ortogonal; recusa tamanho errado', () {
      final a = vec([3, 4]);
      expect(a.cosine(a), closeTo(1, 1e-6));
      expect(a.cosine(vec([-4, 3])), closeTo(0, 1e-6));
      expect(() => FaceVector.normalized([1, 2]), throwsArgumentError);
      expect(() => FaceVector.normalized(List.filled(128, 0)), throwsArgumentError);
    });

    test('1:N: melhor pessoa, nota pela amostra mais parecida, limiar e margem', () {
      final g = Gallery()
        ..enroll('ana', [vec([1, 0, 0]), vec([.9, .1, 0])])
        ..enroll('bruno', [vec([0, 1, 0])]);
      final r = g.identify(vec([.95, .05, 0]));
      expect(r.best!.personId, 'ana');
      expect(r.decide(threshold: .363), 'ana');
      expect(r.decide(threshold: .9999), isNull, reason: 'abaixo do limiar');
      final tie = (Gallery()
            ..enroll('ana', [vec([1, 0, 0])])
            ..enroll('bruno', [vec([0, 1, 0])]))
          .identify(vec([1, 1, 0]));
      expect(tie.decide(threshold: .3), isNull, reason: 'empate: sem margem, não arrisca');
      expect(Gallery().identify(vec([1])).decide(threshold: .3), isNull, reason: 'ninguém cadastrado');
    });
  });

  group('qualidade do quadro', () {
    const rules = QualityRules();
    test('cada problema tem a sua mensagem', () {
      expect(rules.check([]), QualityIssue.noFace);
      expect(rules.check([obs(), obs(id: 2)]), QualityIssue.manyFaces);
      expect(rules.check([obs(w: 80)]), QualityIssue.tooFar);
      expect(rules.check([obs(x: 10)]), QualityIssue.offCenter);
      expect(rules.check([obs(yaw: 25)]), QualityIssue.turned);
      expect(rules.check([obs(eyes: .1)]), QualityIssue.eyesClosed);
      expect(rules.check([obs(landmarks: false)]), QualityIssue.noLandmarks);
      expect(rules.check([obs()]), isNull);
    });
  });

  group('prova de vida ativa', () {
    LivenessCheck check(Challenge c) => LivenessCheck(challenges: [c]);

    test('piscar: parado → pede → fecha → abre de frente = passou, com a captura', () {
      final l = check(Challenge.blink);
      expect(l.onFrame([obs()], 0), isA<Searching>());
      expect(l.onFrame([obs()], 450), isA<Challenging>());
      expect((l.onFrame([obs(eyes: .05)], 600) as Challenging).progress, .5);
      final done = l.onFrame([obs()], 700);
      expect(done, isA<Passed>());
      expect((done as Passed).capture.leftEyeOpen, .95);
    });

    test('virar o rosto para qualquer lado e voltar', () {
      for (final side in [30.0, -30.0]) {
        final l = check(Challenge.turnHead);
        l.onFrame([obs()], 0);
        l.onFrame([obs()], 450);
        l.onFrame([obs(yaw: side)], 600);
        expect(l.onFrame([obs(yaw: 15)], 700), isA<Challenging>(), reason: 'ainda virado: não captura');
        expect(l.onFrame([obs()], 800), isA<Passed>());
      }
    });

    test('foto parada não passa: nunca pisca nem vira → estoura o tempo', () {
      final l = check(Challenge.blink);
      l.onFrame([obs()], 0);
      l.onFrame([obs()], 450);
      for (var t = 500; t < 6400; t += 100) {
        l.onFrame([obs()], t);
      }
      expect(l.onFrame([obs()], 6500), isA<Failed>().having((f) => f.reason, 'motivo', LivenessFailure.timeout));
    });

    test('trocar de pessoa no meio (outro rosto ou rosto que pula) falha', () {
      final a = check(Challenge.blink)
        ..onFrame([obs()], 0)
        ..onFrame([obs()], 450);
      expect(a.onFrame([obs(id: 9)], 500), isA<Failed>().having((f) => f.reason, 'motivo', LivenessFailure.faceChanged));
      final b = check(Challenge.blink)
        ..onFrame([obs(id: null)], 0)
        ..onFrame([obs(id: null)], 450);
      expect(b.onFrame([obs(id: null, x: 420)], 500), isA<Failed>().having((f) => f.reason, 'motivo', LivenessFailure.faceChanged));
      final c = check(Challenge.blink)
        ..onFrame([obs()], 0)
        ..onFrame([obs()], 450);
      expect(c.onFrame([obs(), obs(id: 2)], 500), isA<Failed>());
    });

    test('rosto some por muito tempo no desafio = falha; piscada curta da detecção não', () {
      final l = check(Challenge.blink)
        ..onFrame([obs()], 0)
        ..onFrame([obs()], 450);
      expect(l.onFrame([], 600), isA<Challenging>());
      expect(l.onFrame([], 1300), isA<Failed>().having((f) => f.reason, 'motivo', LivenessFailure.faceLost));
    });

    test('quadro ruim reinicia a espera do rosto parado', () {
      final l = check(Challenge.blink)..onFrame([obs()], 0);
      expect((l.onFrame([obs(yaw: 30)], 300) as Searching).issue, QualityIssue.turned);
      expect(l.onFrame([obs()], 450), isA<Searching>(), reason: 'recomeçou a contar em 450');
      expect(l.onFrame([obs()], 900), isA<Challenging>());
    });
  });

  group('métricas do laboratório', () {
    Attempt at(Map<String, double> scores, Truth truth, {bool live = true}) {
      final ranking = [for (final e in scores.entries) Candidate(e.key, e.value)]..sort((a, b) => b.score.compareTo(a.score));
      return Attempt(at: DateTime(2026), model: 'fp32', livenessPassed: live, durationMs: 900, ranking: ranking, truth: truth);
    }

    test('acerto, confusão, recusa, falso aceite e fraude, recalculáveis em qualquer limiar', () {
      final attempts = [
        at({'ana': .70, 'bruno': .20}, const Enrolled('ana')), // acerta
        at({'ana': .42, 'bruno': .10}, const Enrolled('ana')), // acerta só com limiar baixo
        at({'ana': .55, 'bruno': .15}, const Enrolled('bruno')), // confunde
        at({'ana': .38, 'bruno': .12}, const NotEnrolled()), // falso aceite com limiar baixo
        at({'ana': .80, 'bruno': .10}, const Spoof('foto'), live: false), // prova de vida barrou
        at({'ana': .80, 'bruno': .10}, const Spoof('video')), // vídeo passou
        Attempt(at: DateTime(2026), model: 'fp32', livenessPassed: true, durationMs: 1, ranking: const []), // não marcada: fora
      ];
      final low = ratesAt(attempts, threshold: .35);
      expect([low.genuine, low.correct, low.misidentified, low.rejected], [3, 2, 1, 0]);
      expect([low.impostors, low.falseAccepts, low.spoofs, low.spoofsPassed], [1, 1, 2, 1]);
      final high = ratesAt(attempts, threshold: .50);
      expect([high.correct, high.misidentified, high.rejected, high.falseAccepts], [1, 1, 1, 0]);
      expect(high.correctPct, closeTo(33.33, .01));
    });
  });
}
