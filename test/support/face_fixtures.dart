import 'dart:math';
import 'dart:typed_data';

import 'package:face_engine/core.dart';
import 'package:face_engine/face_engine.dart' show CameraFrame;
import 'package:ponto_terminal/app/ui/face_camera.dart';
import 'package:ponto_terminal/features/face/domain/face_policy.dart';
import 'package:ponto_terminal/features/face/domain/roster.dart';

// Vetores SINTÉTICOS (sorteados com semente fixa). Nenhum rosto real.

/// Vetor unitário aleatório e reprodutível.
FaceVector syntheticVector(int seed) {
  final r = Random(seed);
  return FaceVector.normalized([for (var i = 0; i < 128; i++) r.nextDouble() * 2 - 1]);
}

/// Mistura [base] com ruído: cosseno com a base fica perto de [similarity].
FaceVector nearVector(FaceVector base, int seed, {double similarity = .9}) {
  final noise = syntheticVector(seed);
  // Componente ortogonal à base.
  final dot = base.cosine(noise);
  final ortho = [for (var i = 0; i < 128; i++) noise.values[i] - dot * base.values[i]];
  final o = FaceVector.normalized(ortho);
  final s = sqrt(1 - similarity * similarity);
  return FaceVector.normalized([for (var i = 0; i < 128; i++) similarity * base.values[i] + s * o.values[i]]);
}

String uuid(int prefix, int n) => '00000000-0000-4000-${prefix.toString().padLeft(4, '0')}-${n.toString().padLeft(12, '0')}';

RosterEntry syntheticEntry(int n, {String companyId = '00000000-0000-4000-8000-0000000000a1', int version = 1, int revision = 1, FaceVector? template}) => RosterEntry(
      credentialId: uuid(7000, n),
      version: version,
      personId: '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}',
      employmentLinkId: '00000000-0000-4000-9000-${n.toString().padLeft(12, '0')}',
      companyId: companyId,
      displayName: 'Pessoa $n',
      template: template ?? syntheticVector(n),
      modelVersion: FacePolicy.modelVersion,
      revision: revision,
    );

/// Rosto de frente, centralizado e grande o bastante (passa nas QualityRules).
FaceObservation frontalFace({double yaw = 0}) => FaceObservation(
      trackingId: null,
      left: 220,
      top: 120,
      width: 200,
      height: 240,
      imageWidth: 640,
      imageHeight: 480,
      leftEyeOpen: null,
      rightEyeOpen: null,
      yaw: yaw,
      roll: 0,
      landmarks: const FiveLandmarks(rightEye: P(280, 200), leftEye: P(360, 200), nose: P(320, 250), mouthRight: P(290, 300), mouthLeft: P(350, 300)),
    );

final _frame = CameraFrame(nv21: Uint8List(0), width: 640, height: 480, rotation: 0);

AnalyzedFrame analyzed(List<FaceObservation> faces, int atMs) => AnalyzedFrame(faces, _frame, atMs);

/// Sequência que passa na prova de vida "virar o rosto": parado de frente,
/// vira (>22°) e volta de frente.
List<AnalyzedFrame> turnHeadFrames({int startMs = 0}) => [
      for (var t = 0; t <= 500; t += 100) analyzed([frontalFace()], startMs + t),
      analyzed([frontalFace(yaw: 30)], startMs + 700),
      analyzed([frontalFace()], startMs + 900),
    ];
