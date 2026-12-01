import 'package:face_engine/core.dart';

import '../../../activation/application/ports/device_api.dart';
import '../../../activation/application/ports/device_authorization.dart';
import '../../../device_health/application/ports/device_health_ports.dart';
import '../../domain/enrollment_code.dart';
import '../../domain/face_policy.dart';
import '../../domain/face_template.dart';
import '../ports/face_api.dart';
import 'roster_sync.dart';

enum EnrollmentError {
  /// Código inexistente, vencido, usado ou de outro estabelecimento (o servidor não diz qual).
  invalidCode,
  rateLimited,
  network,

  /// O cadastro venceu (10 min depois do claim) ou já foi concluído.
  expired,

  /// O servidor recusou o rosto (formato, modelo ou prova de vida).
  rejected,

  /// Terminal suspenso, revogado ou fora de escopo.
  blocked,
  unexpected,
}

class EnrollmentFailure implements Exception {
  const EnrollmentFailure(this.error, {this.retryAfter, this.code});
  final EnrollmentError error;
  final Duration? retryAfter;
  final String? code;

  @override
  String toString() => 'EnrollmentFailure($error${code == null ? '' : ', $code'})';
}

/// Cadastro presencial: código do RH → claim → amostras + prova de vida (na tela)
/// → média normalizada → complete → baixa o roster de novo.
class EnrollFace {
  EnrollFace({required FaceApi api, required DeviceAuthorization auth, required RosterSync rosterSync, required IncidentLog incidents, required DateTime Function() now})
      : _api = api,
        _auth = auth,
        _rosterSync = rosterSync,
        _incidents = incidents,
        _now = now;

  final FaceApi _api;
  final DeviceAuthorization _auth;
  final RosterSync _rosterSync;
  final IncidentLog _incidents;
  final DateTime Function() _now;

  Future<EnrollmentClaim> claim(String typedCode) async {
    final code = EnrollmentCode.clean(typedCode);
    if (code.length != EnrollmentCode.length) throw const EnrollmentFailure(EnrollmentError.invalidCode);
    try {
      return await _auth.authorized((t) => _api.claimEnrollment(t, EnrollmentCode.format(code)));
    } on DeviceApiFailure catch (f) {
      throw await _failure(f);
    }
  }

  /// [samples] = vetores de quadros bons, todos depois da prova de vida.
  /// Devolve depois do complete; o roster é baixado logo em seguida (falha dele
  /// não desfaz o cadastro: a sincronização periódica tenta de novo).
  Future<EnrollmentCompleted> complete(EnrollmentClaim claim, List<FaceVector> samples) async {
    if (samples.length < FacePolicy.enrollmentSamples) throw ArgumentError('Cadastro precisa de ${FacePolicy.enrollmentSamples} amostras.');
    final template = encodeTemplate(FaceVector.mean(samples));
    final EnrollmentCompleted done;
    try {
      done = await _auth.authorized((t) => _api.completeEnrollment(t, claim.enrollmentId, templateBase64: template, samples: samples.length));
    } on DeviceApiFailure catch (f) {
      throw await _failure(f);
    }
    await _rosterSync.run();
    return done;
  }

  Future<EnrollmentFailure> _failure(DeviceApiFailure f) async {
    final e = switch (f.kind) {
      DeviceApiFailureKind.invalidCode => EnrollmentError.invalidCode,
      DeviceApiFailureKind.rateLimited => EnrollmentError.rateLimited,
      DeviceApiFailureKind.network => EnrollmentError.network,
      DeviceApiFailureKind.suspended || DeviceApiFailureKind.revoked || DeviceApiFailureKind.scopeInactive || DeviceApiFailureKind.credentialsInvalid => EnrollmentError.blocked,
      _ => switch (f.code) {
          'enrollment_not_found' => EnrollmentError.expired,
          'template_invalid' || 'model_unsupported' || 'liveness_required' => EnrollmentError.rejected,
          _ => EnrollmentError.unexpected,
        },
    };
    if (e == EnrollmentError.unexpected || e == EnrollmentError.rejected) {
      try {
        await _incidents.record('ENROLLMENT_${e.name.toUpperCase()}', at: _now(), detail: f.code);
      } catch (_) {}
    }
    return EnrollmentFailure(e, retryAfter: f.retryAfter, code: f.code);
  }
}
