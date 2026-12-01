import 'matching.dart';

/// Quem estava de verdade na frente do tablet (o operador marca depois).
sealed class Truth {
  const Truth();
}

final class Enrolled extends Truth {
  const Enrolled(this.personId);
  final String personId;
}

/// Pessoa real que não está cadastrada (testa se o sistema "inventa" alguém).
final class NotEnrolled extends Truth {
  const NotEnrolled();
}

/// Foto, vídeo ou tela na frente da câmera (testa a prova de vida).
final class Spoof extends Truth {
  const Spoof(this.kind);
  final String kind; // 'foto', 'video', 'tela'
}

/// Uma tentativa no laboratório: as notas de TODAS as pessoas ficam guardadas,
/// para recalcular as taxas em qualquer limiar depois.
class Attempt {
  Attempt({required this.at, required this.model, required this.livenessPassed, required this.durationMs, required this.ranking, this.truth});
  final DateTime at;
  final String model;
  final bool livenessPassed;
  final int durationMs;
  final List<Candidate> ranking;
  Truth? truth;

  Identification get identification => Identification(ranking: ranking);
}

class Rates {
  const Rates({
    required this.threshold,
    required this.genuine,
    required this.correct,
    required this.misidentified,
    required this.rejected,
    required this.impostors,
    required this.falseAccepts,
    required this.spoofs,
    required this.spoofsPassed,
  });

  final double threshold;
  final int genuine, correct, misidentified, rejected;
  final int impostors, falseAccepts;
  final int spoofs, spoofsPassed;

  static double _pct(int n, int of) => of == 0 ? 0 : n * 100 / of;
  double get correctPct => _pct(correct, genuine);
  double get misidentifiedPct => _pct(misidentified, genuine);
  double get rejectedPct => _pct(rejected, genuine);
  double get falseAcceptPct => _pct(falseAccepts, impostors);
  double get spoofPassedPct => _pct(spoofsPassed, spoofs);
}

/// Taxas num limiar. Só entram tentativas já marcadas pelo operador.
///  - genuína (pessoa cadastrada): acertou, confundiu com outra, ou recusou;
///  - não cadastrada: aceitou alguém = falso aceite (o pior erro);
///  - foto/vídeo: passou na prova de vida E foi aceito = fraude que passou.
Rates ratesAt(List<Attempt> attempts, {required double threshold, double margin = 0.05}) {
  var genuine = 0, correct = 0, mis = 0, rej = 0, imp = 0, fa = 0, sp = 0, spPass = 0;
  for (final a in attempts) {
    final decided = a.livenessPassed ? a.identification.decide(threshold: threshold, margin: margin) : null;
    switch (a.truth) {
      case Enrolled(:final personId):
        genuine++;
        if (decided == null) {
          rej++;
        } else if (decided == personId) {
          correct++;
        } else {
          mis++;
        }
      case NotEnrolled():
        imp++;
        if (decided != null) fa++;
      case Spoof():
        sp++;
        if (decided != null) spPass++;
      case null:
        break;
    }
  }
  return Rates(threshold: threshold, genuine: genuine, correct: correct, misidentified: mis, rejected: rej, impostors: imp, falseAccepts: fa, spoofs: sp, spoofsPassed: spPass);
}

const defaultThresholds = [0.30, 0.35, 0.40, 0.45, 0.50, 0.55, 0.60];
