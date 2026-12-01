import 'package:face_engine/core.dart';

import 'face_camera.dart';

/// Gera o vetor do rosto a partir do quadro (SFace no nativo).
typedef Embedder = Future<FaceVector> Function(AnalyzedFrame frame, FiveLandmarks landmarks);

/// Estado do motor facial (modelos carregados no aparelho).
enum FaceEngineStatus { loading, ready, failed }

/// Prova de vida do terminal: só "virar o rosto" (o YuNet não informa olho aberto).
LivenessCheck newLivenessCheck() => LivenessCheck(challenges: const [Challenge.turnHead]);

/// Texto curto por cima da câmera.
String livenessMessage(LivenessState s) => switch (s) {
      Searching(:final issue) => issue == null ? 'Fique parado…' : qualityMessage[issue]!,
      Challenging(:final challenge) => challengeMessage[challenge]!,
      Passed() => 'Conferindo…',
      Failed(:final reason) => switch (reason) {
          LivenessFailure.timeout => 'Não deu tempo. Olhe para o tablet e tente de novo.',
          LivenessFailure.faceChanged => 'Uma pessoa por vez. Tente de novo.',
          LivenessFailure.faceLost => 'O rosto saiu da câmera. Tente de novo.',
        },
    };
