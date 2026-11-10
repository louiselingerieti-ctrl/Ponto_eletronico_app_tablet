import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../shared/kernel/canonical_json.dart';
import '../../device_health/domain/clock.dart';

/// Versão do contrato do evento (ver docs/contrato-terminal-v1.md).
const int punchContractVersion = 1;

enum PunchSourceType {
  biometric1N('BIOMETRIC_1N'),
  biometric11('BIOMETRIC_1_1'),
  supervisedContingency('SUPERVISED_CONTINGENCY');

  const PunchSourceType(this.wire);
  final String wire;
}

enum LivenessResult {
  passed('PASSED'),
  notEvaluated('NOT_EVALUATED');

  const LivenessResult(this.wire);
  final String wire;
}

/// Resultado da identificação que levou à marcação. Nunca contém template ou imagem.
class IdentificationEvidence {
  const IdentificationEvidence({
    required this.score,
    required this.threshold,
    required this.modelVersion,
    required this.liveness,
  });

  final double score;
  final double threshold;
  final String modelVersion;
  final LivenessResult liveness;

  Map<String, Object?> toJson() => {
        'score': score,
        'threshold': threshold,
        'modelVersion': modelVersion,
        'liveness': liveness.wire,
      };
}

/// Versões de autorização/cadastro usadas na decisão offline.
class AuthorizationSnapshot {
  const AuthorizationSnapshot({
    required this.scopeRevision,
    required this.rosterRevision,
    required this.credentialVersion,
  });

  final int scopeRevision;
  final int rosterRevision;
  final int credentialVersion;

  Map<String, Object?> toJson() => {
        'scopeRevision': scopeRevision,
        'rosterRevision': rosterRevision,
        'credentialVersion': credentialVersion,
      };
}

/// Marcação ainda sem sequência: a sequência só existe dentro da transação local.
class PunchDraft {
  const PunchDraft({
    required this.eventId,
    required this.tenantId,
    required this.companyId,
    required this.establishmentId,
    required this.personId,
    required this.employmentLinkId,
    required this.deviceId,
    required this.clock,
    required this.sourceType,
    required this.identification,
    required this.authorization,
  });

  final String eventId;
  final String tenantId;
  final String companyId;
  final String establishmentId;
  final String personId;
  final String employmentLinkId;
  final String deviceId;
  final ClockReading clock;
  final PunchSourceType sourceType;
  final IdentificationEvidence identification;
  final AuthorizationSnapshot authorization;

  /// Fixa sequência e encadeamento e calcula o hash do payload canônico.
  SealedPunch seal({required int deviceSequence, String? prevEventSha256}) {
    if (deviceSequence < 1) {
      throw ArgumentError.value(deviceSequence, 'deviceSequence');
    }
    final s = clock.signals;
    final payload = <String, Object?>{
      'eventId': eventId,
      'contractVersion': punchContractVersion,
      'tenantId': tenantId,
      'companyId': companyId,
      'establishmentId': establishmentId,
      'personId': personId,
      'employmentLinkId': employmentLinkId,
      'deviceId': deviceId,
      'deviceSequence': deviceSequence,
      'occurredAt': formatWithOffset(s.wallUtc, s.utcOffset),
      'utcOffsetMinutes': s.utcOffset.inMinutes,
      'timeZoneName': s.timeZoneName,
      'clock': {
        'quality': clock.quality.wire,
        'monotonicMs': s.monotonicMs,
        'bootCount': s.bootCount,
        'lastTrustedSyncAt': clock.lastTrustedAt?.toUtc().toIso8601String(),
      },
      'sourceType': sourceType.wire,
      'identification': identification.toJson(),
      'authorizationSnapshot': authorization.toJson(),
      'prevEventSha256': prevEventSha256,
    };
    final canonical = canonicalJson(payload);
    return SealedPunch(
      draft: this,
      deviceSequence: deviceSequence,
      prevEventSha256: prevEventSha256,
      canonicalPayload: canonical,
      payloadSha256: sha256Hex(canonical),
    );
  }
}

/// Marcação pronta para persistir. `canonicalPayload` é o fato bruto: nunca é alterado.
class SealedPunch {
  const SealedPunch({
    required this.draft,
    required this.deviceSequence,
    required this.prevEventSha256,
    required this.canonicalPayload,
    required this.payloadSha256,
  });

  final PunchDraft draft;
  final int deviceSequence;
  final String? prevEventSha256;
  final String canonicalPayload;
  final String payloadSha256;
}

String sha256Hex(String text) => sha256.convert(utf8.encode(text)).toString();

/// ISO-8601 com o offset local observado (ex.: 2026-11-09T11:02:33.120-03:00).
String formatWithOffset(DateTime utc, Duration offset) {
  final local = utc.toUtc().add(offset);
  String two(int v) => v.toString().padLeft(2, '0');
  String three(int v) => v.toString().padLeft(3, '0');
  final sign = offset.isNegative ? '-' : '+';
  final abs = offset.abs();
  return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-${two(local.day)}'
      'T${two(local.hour)}:${two(local.minute)}:${two(local.second)}.${three(local.millisecond)}'
      '$sign${two(abs.inHours)}:${two(abs.inMinutes % 60)}';
}
