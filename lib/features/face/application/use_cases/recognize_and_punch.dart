import 'package:face_engine/core.dart';

import '../../../provisioning/application/ports/provisioning_store.dart';
import '../../../punch/application/ports/local_event_store.dart';
import '../../../punch/application/use_cases/register_punch.dart';
import '../../../punch/domain/punch_event.dart';
import '../../domain/face_policy.dart';
import '../../domain/repeat_guard.dart';
import 'roster_sync.dart';

sealed class RecognitionOutcome {
  const RecognitionOutcome();
}

/// Ponto gravado no livro local (commit feito).
final class PunchRegistered extends RecognitionOutcome {
  const PunchRegistered(this.displayName, this.at);
  final String displayName;
  final DateTime at;
}

/// Mesma pessoa há menos de 5 min: nada gravado, mostra o último.
final class AlreadyRegistered extends RecognitionOutcome {
  const AlreadyRegistered(this.displayName, this.at);
  final String displayName;
  final DateTime at;
}

/// Ninguém do roster passou do limiar com a margem.
final class NotRecognized extends RecognitionOutcome {
  const NotRecognized();
}

/// Reconheceu, mas o ponto NÃO foi gravado (recusa de escopo ou falha do disco).
final class PunchNotRecorded extends RecognitionOutcome {
  const PunchNotRecorded(this.outcome);
  final RegisterPunchOutcome outcome;
}

/// Depois da prova de vida: 1:N contra o roster local e, se reconheceu, grava o
/// evento (BIOMETRIC_1N) pelo [RegisterPunch]. Nada de imagem ou vetor sai daqui.
class RecognizeAndPunch {
  RecognizeAndPunch({
    required RosterCache roster,
    required RegisterPunch registerPunch,
    required ProvisioningStore provisioning,
    required LocalEventStore ledger,
    required DateTime Function() now,
    RepeatGuard? repeatGuard,
  })  : _roster = roster,
        _register = registerPunch,
        _provisioning = provisioning,
        _ledger = ledger,
        _now = now,
        _guard = repeatGuard ?? RepeatGuard();

  final RosterCache _roster;
  final RegisterPunch _register;
  final ProvisioningStore _provisioning;
  /// Livro local: a trava de repetição consulta o último ponto da pessoa aqui quando
  /// a memória não tem (app reiniciado), para não gravar um ponto sem querer.
  final LocalEventStore _ledger;
  final DateTime Function() _now;
  final RepeatGuard _guard;

  /// [query] só pode vir de um quadro que passou na prova de vida.
  Future<RecognitionOutcome> afterLiveness(FaceVector query) async {
    final identification = _roster.gallery.identify(query);
    final credentialId = identification.decide(threshold: FacePolicy.threshold, margin: FacePolicy.margin);
    final entry = credentialId == null ? null : _roster.byCredential(credentialId);
    if (entry == null) return const NotRecognized();

    final now = _now();
    final recent = _guard.recent(entry.personId, now);
    if (recent != null) return AlreadyRegistered(recent.displayName, recent.at);
    final last = await _ledger.lastPunchAtOf(entry.personId);
    if (last != null && now.difference(last).abs() < FacePolicy.repeatWindow) return AlreadyRegistered(entry.displayName, last.toLocal());

    final device = await _provisioning.load();
    if (device == null) return const PunchNotRecorded(PunchRefused(PunchRefusal.notProvisioned));

    final out = await _register.execute(PunchRequest(
      candidate: IdentifiedCandidate(
        tenantId: device.tenantId,
        companyId: entry.companyId,
        personId: entry.personId,
        employmentLinkId: entry.employmentLinkId,
        credentialVersion: entry.version,
        rosterRevision: _roster.revision,
      ),
      sourceType: PunchSourceType.biometric1N,
      identification: IdentificationEvidence(
        score: _round(identification.best!.score),
        threshold: FacePolicy.threshold,
        modelVersion: FacePolicy.modelVersion,
        liveness: LivenessResult.passed,
      ),
    ));
    if (out is! PunchRecordedLocally) return PunchNotRecorded(out);
    _guard.remember(RecentPunch(personId: entry.personId, displayName: entry.displayName, at: now));
    return PunchRegistered(entry.displayName, now);
  }

  /// 4 casas bastam para auditoria e deixam o payload estável.
  static double _round(double v) => (v * 10000).roundToDouble() / 10000;
}
