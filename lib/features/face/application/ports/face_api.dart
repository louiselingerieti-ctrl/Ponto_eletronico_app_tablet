import '../../domain/roster.dart';

/// Rotas faciais do terminal (contrato facial v1). Erros chegam como
/// `DeviceApiFailure` (mesmo transporte do T1). O rosto (template) é gerado
/// no servidor a partir da foto que o RH envia no portal; o tablet só o recebe
/// em [rosterItems] e nunca envia template.
abstract interface class FaceApi {
  /// [sinceRevision] 0 = pedir SNAPSHOT (o parâmetro não vai na URL). Manifest e
  /// items vão com `features=codes`: o servidor só manda itens de código a quem pede.
  Future<RosterManifest> rosterManifest(String accessToken, {required int sinceRevision});

  Future<RosterPage> rosterItems(String accessToken, {required int sinceRevision, required int rosterRevision, String? cursor, int limit = 100});

  Future<void> rosterApplied(String accessToken, int rosterRevision);
}

/// Item do roster como veio do servidor (template ainda em base64, sem validar).
sealed class RosterItemDto {
  const RosterItemDto({required this.revision, required this.version});
  final int revision;
  final int version;
}

final class RosterUpsertDto extends RosterItemDto {
  const RosterUpsertDto({
    required super.revision,
    required this.credentialId,
    required super.version,
    required this.personId,
    required this.employmentLinkId,
    required this.companyId,
    required this.displayName,
    required this.modelVersion,
    required this.template,
  });
  final String credentialId, personId, employmentLinkId, companyId, displayName, modelVersion;

  /// Base64. Nunca vai para log, incidente ou `toString`.
  final String template;

  @override
  String toString() => 'RosterUpsertDto(revision: $revision, credentialId: $credentialId)';
}

final class RosterRevokeDto extends RosterItemDto {
  const RosterRevokeDto({required super.revision, required this.credentialId, required super.version});
  final String credentialId;
}

/// Código de quem não tem rosto ativo aqui (só com `features=codes`).
final class RosterUpsertCodeDto extends RosterItemDto {
  const RosterUpsertCodeDto({
    required super.revision,
    required this.codeId,
    required super.version,
    required this.personId,
    required this.employmentLinkId,
    required this.companyId,
    required this.displayName,
    required this.salt,
    required this.codeSha256,
  });
  final String codeId, personId, employmentLinkId, companyId, displayName;

  /// 32 hex / 64 hex. Nunca vão para log, incidente ou `toString`.
  final String salt, codeSha256;

  @override
  String toString() => 'RosterUpsertCodeDto(revision: $revision, codeId: $codeId)';
}

final class RosterRevokeCodeDto extends RosterItemDto {
  const RosterRevokeCodeDto({required super.revision, required this.codeId, required super.version});
  final String codeId;
}

class RosterPage {
  const RosterPage({required this.items, required this.nextCursor});
  final List<RosterItemDto> items;
  final String? nextCursor;
}
