import 'dart:math' as math;

import 'alignment.dart';

/// O que o detector viu num quadro, já na imagem em pé.
class FaceObservation {
  const FaceObservation({
    required this.trackingId,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.imageWidth,
    required this.imageHeight,
    required this.leftEyeOpen,
    required this.rightEyeOpen,
    required this.yaw,
    required this.roll,
    required this.landmarks,
  });

  final int? trackingId;
  final double left, top, width, height;
  final int imageWidth, imageHeight;

  /// Probabilidade (0–1) de cada olho aberto; `null` = o detector não informa
  /// (é o caso do YuNet: a regra de olhos fechados não se aplica).
  final double? leftEyeOpen, rightEyeOpen;

  /// Giro da cabeça (graus): yaw para os lados, roll inclinando.
  final double yaw, roll;
  final FiveLandmarks? landmarks;

  double get centerX => left + width / 2;
  double get centerY => top + height / 2;
}

enum QualityIssue { noFace, manyFaces, tooFar, offCenter, turned, eyesClosed, noLandmarks }

const qualityMessage = {
  QualityIssue.noFace: 'Olhe para o tablet',
  QualityIssue.manyFaces: 'Uma pessoa por vez',
  QualityIssue.tooFar: 'Chegue mais perto',
  QualityIssue.offCenter: 'Centralize o rosto',
  QualityIssue.turned: 'Olhe de frente para o tablet',
  QualityIssue.eyesClosed: 'Abra os olhos',
  QualityIssue.noLandmarks: 'Olhe de frente para o tablet',
};

/// Regras para um quadro servir de amostra (cadastro ou reconhecimento).
class QualityRules {
  const QualityRules({this.minFaceRatio = 0.28, this.maxYaw = 12, this.maxRoll = 12, this.minEyeOpen = 0.6, this.maxCenterOffset = 0.18});
  final double minFaceRatio, maxYaw, maxRoll, minEyeOpen, maxCenterOffset;

  QualityIssue? check(List<FaceObservation> faces) {
    if (faces.isEmpty) return QualityIssue.noFace;
    if (faces.length > 1) return QualityIssue.manyFaces;
    final f = faces.single;
    if (f.width / math.min(f.imageWidth, f.imageHeight) < minFaceRatio) return QualityIssue.tooFar;
    if ((f.centerX / f.imageWidth - .5).abs() > maxCenterOffset || (f.centerY / f.imageHeight - .5).abs() > maxCenterOffset + .07) return QualityIssue.offCenter;
    if (f.yaw.abs() > maxYaw || f.roll.abs() > maxRoll) return QualityIssue.turned;
    if ((f.leftEyeOpen ?? 1) < minEyeOpen || (f.rightEyeOpen ?? 1) < minEyeOpen) return QualityIssue.eyesClosed;
    if (f.landmarks == null) return QualityIssue.noLandmarks;
    return null;
  }
}

enum Challenge { blink, turnHead }

const challengeMessage = {
  Challenge.blink: 'Pisque os olhos',
  Challenge.turnHead: 'Vire o rosto para um lado e volte',
};

sealed class LivenessState {
  const LivenessState();
}

/// Esperando um rosto bom e parado. [issue] = o que falta (para a mensagem na tela).
final class Searching extends LivenessState {
  const Searching(this.issue);
  final QualityIssue? issue;
}

/// Desafio pedido; [progress] 0–1 (metade = fez o movimento, falta voltar).
final class Challenging extends LivenessState {
  const Challenging(this.challenge, this.progress);
  final Challenge challenge;
  final double progress;
}

/// Desafio cumprido pela MESMA pessoa: [capture] é o quadro bom para comparar.
final class Passed extends LivenessState {
  const Passed(this.challenge, this.capture);
  final Challenge challenge;
  final FaceObservation capture;
}

enum LivenessFailure { timeout, faceChanged, faceLost }

final class Failed extends LivenessState {
  const Failed(this.reason);
  final LivenessFailure reason;
}

/// Prova de vida ATIVA, quadro a quadro (pura: o tempo vem de fora).
///  1. rosto bom e parado por [steadyMs];
///  2. desafio sorteado: piscar (fecha os dois olhos e abre) ou virar o rosto
///     (passa de [turnYaw] graus para qualquer lado e volta de frente);
///  3. tudo com o mesmo rosto (trackingId e posição contínua): troca ou sumiço = falha;
///  4. depois do desafio, o primeiro quadro bom de frente é a captura.
/// Barra bem foto impressa; contra vídeo é mais fraca (limite conhecido).
class LivenessCheck {
  LivenessCheck({
    math.Random? random,
    this.rules = const QualityRules(),
    this.steadyMs = 400,
    this.timeoutMs = 6000,
    this.lostMs = 700,
    this.closedEye = 0.25,
    this.turnYaw = 22,
    List<Challenge> challenges = Challenge.values,
  })  : _random = random ?? math.Random.secure(),
        _challenges = challenges;

  final math.Random _random;
  final QualityRules rules;
  final int steadyMs, timeoutMs, lostMs;
  final double closedEye, turnYaw;
  final List<Challenge> _challenges;

  LivenessState _state = const Searching(QualityIssue.noFace);
  LivenessState get state => _state;

  int? _steadySince, _challengeAt, _lastSeen;
  int? _trackingId;
  Challenge? _challenge;
  var _didMove = false, _backFrontal = false;
  FaceObservation? _lastFace;

  void reset() {
    _state = const Searching(QualityIssue.noFace);
    _steadySince = _challengeAt = _lastSeen = _trackingId = null;
    _challenge = null;
    _didMove = _backFrontal = false;
    _lastFace = null;
  }

  LivenessState onFrame(List<FaceObservation> faces, int nowMs) {
    final s = _state;
    if (s is Passed || s is Failed) return s;
    return _state = s is Searching ? _search(faces, nowMs) : _challengeFrame(faces, nowMs);
  }

  LivenessState _search(List<FaceObservation> faces, int now) {
    final issue = rules.check(faces);
    if (issue != null) {
      _steadySince = null;
      return Searching(issue);
    }
    final f = faces.single;
    if (_steadySince == null || f.trackingId != _trackingId) {
      _steadySince = now;
      _trackingId = f.trackingId;
    }
    _lastFace = f;
    _lastSeen = now;
    if (now - _steadySince! < steadyMs) return const Searching(null);
    _challenge = _challenges[_random.nextInt(_challenges.length)];
    _challengeAt = now;
    return Challenging(_challenge!, 0);
  }

  bool _sameFace(FaceObservation f) {
    if (_trackingId != null && f.trackingId != null && f.trackingId != _trackingId) return false;
    final prev = _lastFace;
    if (prev == null) return true;
    // Sem tracking confiável: o centro não pode "pular" mais que meio rosto entre quadros.
    final jump = math.sqrt(math.pow(f.centerX - prev.centerX, 2) + math.pow(f.centerY - prev.centerY, 2));
    return jump < prev.width * .5;
  }

  LivenessState _challengeFrame(List<FaceObservation> faces, int now) {
    if (now - _challengeAt! > timeoutMs) return const Failed(LivenessFailure.timeout);
    if (faces.length > 1) return const Failed(LivenessFailure.faceChanged);
    if (faces.isEmpty) {
      return now - _lastSeen! > lostMs ? const Failed(LivenessFailure.faceLost) : Challenging(_challenge!, _didMove ? .5 : 0);
    }
    final f = faces.single;
    if (!_sameFace(f)) return const Failed(LivenessFailure.faceChanged);
    _lastFace = f;
    _lastSeen = now;

    if (!_didMove) {
      _didMove = switch (_challenge!) {
        Challenge.blink => (f.leftEyeOpen ?? 1) < closedEye && (f.rightEyeOpen ?? 1) < closedEye,
        Challenge.turnHead => f.yaw.abs() > turnYaw,
      };
      return Challenging(_challenge!, _didMove ? .5 : 0);
    }
    // Fez o movimento: espera voltar de frente, com boa qualidade, para capturar.
    if (rules.check([f]) == null) {
      _backFrontal = true;
      return Passed(_challenge!, f);
    }
    return Challenging(_challenge!, _backFrontal ? 1 : .75);
  }
}
