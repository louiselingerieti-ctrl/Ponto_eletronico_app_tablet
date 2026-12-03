import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../../../provisioning/application/ports/provisioning_store.dart';
import '../../../punch/application/ports/local_event_store.dart';
import '../../../punch/application/use_cases/register_punch.dart';
import '../../../punch/domain/punch_event.dart';
import '../../domain/face_policy.dart';
import '../../domain/roster.dart';
import 'recognize_and_punch.dart';
import 'roster_sync.dart';

sealed class CodeLookup {
  const CodeLookup();
}

final class CodeFound extends CodeLookup {
  const CodeFound(this.entry);
  final CodeEntry entry;
}

final class CodeNotFound extends CodeLookup {
  const CodeNotFound();
}

/// Muitas tentativas erradas seguidas: nenhum código vale até [until].
final class CodeLocked extends CodeLookup {
  const CodeLocked(this.until);
  final DateTime until;
}

/// Ponto por código + foto, para quem não tem rosto ativo neste estabelecimento.
/// O código digitado não é guardado em lugar nenhum; o evento leva só o sha256
/// da foto, e a foto vai para a fila de envio na mesma transação do evento.
class CodePunch {
  CodePunch({
    required RosterCache roster,
    required RegisterPunch registerPunch,
    required ProvisioningStore provisioning,
    required LocalEventStore ledger,
    required DateTime Function() now,
  })  : _roster = roster,
        _register = registerPunch,
        _provisioning = provisioning,
        _ledger = ledger,
        _now = now;

  static const maxMisses = 5;
  static const lockout = Duration(minutes: 2);

  /// Código que não está no tablet: no máximo uma busca do roster a cada [refreshEvery]…
  static const refreshEvery = Duration(seconds: 20);

  /// …e a pessoa espera no máximo [refreshTimeout] por ela.
  static const refreshTimeout = Duration(seconds: 8);

  DateTime? _lastRefresh;

  final RosterCache _roster;
  final RegisterPunch _register;
  final ProvisioningStore _provisioning;
  final LocalEventStore _ledger;
  final DateTime Function() _now;

  int _misses = 0;
  DateTime? _lockedUntil;

  /// Trava em vigor agora (a tela abre já mostrando). Só na memória e vale
  /// para o tablet inteiro, como a contagem de erros.
  bool get locked {
    final until = _lockedUntil;
    return until != null && _now().isBefore(until);
  }

  /// 5 códigos errados seguidos → [CodeLocked] por 2 min. Um acerto zera.
  /// [countMiss] falso: não encontrado não conta como erro (a conferência ainda não acabou).
  CodeLookup lookup(String typed, {bool countMiss = true}) {
    final now = _now();
    final until = _lockedUntil;
    if (until != null) {
      if (now.isBefore(until)) return CodeLocked(until);
      _lockedUntil = null;
    }
    final entry = _roster.codeFor(typed);
    if (entry == null) {
      if (!countMiss) return const CodeNotFound();
      _misses++;
      if (_misses >= maxMisses) {
        _misses = 0;
        return CodeLocked(_lockedUntil = now.add(lockout));
      }
      return const CodeNotFound();
    }
    _misses = 0;
    return CodeFound(entry);
  }

  /// Igual a [lookup], mas um código que não está no tablet faz buscar o roster no
  /// servidor ([refresh]) e conferir de novo: um código liberado agora no portal
  /// vale na hora, sem esperar a sincronização de 5 em 5 minutos. A busca acontece
  /// no máximo a cada [refreshEvery] e espera no máximo [refreshTimeout]; sem
  /// servidor, segue com o roster que o tablet já tem. Só a conferência final conta erro.
  Future<CodeLookup> lookupFresh(String typed, {required Future<void> Function() refresh}) async {
    final first = lookup(typed, countMiss: false);
    if (first is! CodeNotFound) return first;
    final now = _now();
    final last = _lastRefresh;
    if (last == null || now.difference(last).abs() >= refreshEvery) {
      _lastRefresh = now;
      try {
        await refresh().timeout(refreshTimeout);
      } catch (_) {
        // Sem servidor ou demorou: confere com o que já está no tablet.
      }
    }
    return lookup(typed);
  }

  /// Trava de 5 min, igual à do rosto: a UI pergunta antes de abrir a câmera.
  Future<AlreadyRegistered?> alreadyRegistered(CodeEntry e) async {
    final last = await _ledger.punchNear(e.personId, around: _now(), window: FacePolicy.repeatWindow);
    return last == null ? null : AlreadyRegistered(e.displayName, last.toLocal());
  }

  Future<RecognitionOutcome> punch(CodeEntry e, Uint8List jpeg) async {
    if (jpeg.length < 4 || jpeg[0] != 0xFF || jpeg[1] != 0xD8 || jpeg[2] != 0xFF) {
      return const PunchNotRecorded(PunchRefused(PunchRefusal.invalidEvidence));
    }
    final recent = await alreadyRegistered(e);
    if (recent != null) return recent;

    final device = await _provisioning.load();
    if (device == null) return const PunchNotRecorded(PunchRefused(PunchRefusal.notProvisioned));

    final now = _now();
    final out = await _register.execute(PunchRequest(
      candidate: IdentifiedCandidate(
        tenantId: device.tenantId,
        companyId: e.companyId,
        personId: e.personId,
        employmentLinkId: e.employmentLinkId,
        credentialVersion: e.version,
        rosterRevision: _roster.revision,
        codeId: e.codeId,
      ),
      sourceType: PunchSourceType.codeWithPhoto,
      identification: CodeIdentification(photoSha256: sha256.convert(jpeg).toString()),
      photoJpeg: jpeg,
    ));
    if (out is! PunchRecordedLocally) return PunchNotRecorded(out);
    return PunchRegistered(e.displayName, now);
  }
}
