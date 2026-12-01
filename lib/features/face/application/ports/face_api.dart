import '../../domain/roster.dart';

/// Rotas faciais do terminal (contrato facial v1). Erros chegam como
/// `DeviceApiFailure` (mesmo transporte do T1). O template só trafega em
/// [completeEnrollment] (ida) e [rosterItems] (volta).
abstract interface class FaceApi {
  Future<EnrollmentClaim> claimEnrollment(String accessToken, String code);

  Future<EnrollmentCompleted> completeEnrollment(String accessToken, String enrollmentId, {required String templateBase64, required int samples});

  /// [sinceRevision] 0 = pedir SNAPSHOT (o parâmetro não vai na URL).
  Future<RosterManifest> rosterManifest(String accessToken, {required int sinceRevision});

  Future<RosterPage> rosterItems(String accessToken, {required int sinceRevision, required int rosterRevision, String? cursor, int limit = 100});

  Future<void> rosterApplied(String accessToken, int rosterRevision);
}

class EnrollmentClaim {
  const EnrollmentClaim({
    required this.enrollmentId,
    required this.employmentLinkId,
    required this.personId,
    required this.companyId,
    required this.displayName,
    required this.expiresAt,
  });
  final String enrollmentId, employmentLinkId, personId, companyId, displayName;
  final DateTime expiresAt;
}

class EnrollmentCompleted {
  const EnrollmentCompleted({required this.credentialId, required this.version, required this.rosterRevision});
  final String credentialId;
  final int version;
  final int rosterRevision;
}

/// Item do roster como veio do servidor (template ainda em base64, sem validar).
sealed class RosterItemDto {
  const RosterItemDto({required this.revision, required this.credentialId, required this.version});
  final int revision;
  final String credentialId;
  final int version;
}

final class RosterUpsertDto extends RosterItemDto {
  const RosterUpsertDto({
    required super.revision,
    required super.credentialId,
    required super.version,
    required this.personId,
    required this.employmentLinkId,
    required this.companyId,
    required this.displayName,
    required this.modelVersion,
    required this.template,
  });
  final String personId, employmentLinkId, companyId, displayName, modelVersion;

  /// Base64. Nunca vai para log, incidente ou `toString`.
  final String template;

  @override
  String toString() => 'RosterUpsertDto(revision: $revision, credentialId: $credentialId)';
}

final class RosterRevokeDto extends RosterItemDto {
  const RosterRevokeDto({required super.revision, required super.credentialId, required super.version});
}

class RosterPage {
  const RosterPage({required this.items, required this.nextCursor});
  final List<RosterItemDto> items;
  final String? nextCursor;
}
