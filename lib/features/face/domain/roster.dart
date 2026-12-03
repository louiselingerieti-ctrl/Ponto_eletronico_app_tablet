import 'package:face_engine/core.dart';

/// Um rosto cadastrado e ativo neste estabelecimento (roster local).
class RosterEntry {
  const RosterEntry({
    required this.credentialId,
    required this.version,
    required this.personId,
    required this.employmentLinkId,
    required this.companyId,
    required this.displayName,
    required this.template,
    required this.modelVersion,
    required this.revision,
  });

  final String credentialId;
  final int version;
  final String personId;
  final String employmentLinkId;
  final String companyId;

  /// Nome curto para a tela ("Maria S."). Vem do servidor.
  final String displayName;
  final FaceVector template;
  final String modelVersion;

  /// Revisão do roster em que este item entrou.
  final int revision;
}

/// Código de 4 dígitos de quem não tem rosto ativo neste estabelecimento. O
/// tablet guarda só `salt` e `sha256(salt + código)`; o código em si nunca.
class CodeEntry {
  const CodeEntry({
    required this.codeId,
    required this.version,
    required this.personId,
    required this.employmentLinkId,
    required this.companyId,
    required this.displayName,
    required this.salt,
    required this.codeSha256,
    required this.revision,
  });

  final String codeId;
  final int version;
  final String personId;
  final String employmentLinkId;
  final String companyId;
  final String displayName;

  /// 32 hex.
  final String salt;

  /// 64 hex. Nunca vai para log, incidente ou `toString`.
  final String codeSha256;
  final int revision;

  @override
  String toString() => 'CodeEntry(codeId: $codeId, version: $version)';
}

/// Mudança já validada, pronta para o staging.
sealed class RosterChange {
  const RosterChange(this.revision, this.version);
  final int revision;
  final int version;
}

final class UpsertCredential extends RosterChange {
  UpsertCredential(this.entry) : super(entry.revision, entry.version);
  final RosterEntry entry;
  String get credentialId => entry.credentialId;
}

final class RevokeCredential extends RosterChange {
  const RevokeCredential({required int revision, required this.credentialId, required int version}) : super(revision, version);
  final String credentialId;
}

final class UpsertCode extends RosterChange {
  UpsertCode(this.entry) : super(entry.revision, entry.version);
  final CodeEntry entry;
  String get codeId => entry.codeId;
}

final class RevokeCode extends RosterChange {
  const RevokeCode({required int revision, required this.codeId, required int version}) : super(revision, version);
  final String codeId;
}

enum RosterMode {
  delta('DELTA'),
  snapshot('SNAPSHOT');

  const RosterMode(this.wire);
  final String wire;

  static RosterMode? fromWire(String v) => values.where((m) => m.wire == v).firstOrNull;
}

/// Revisão aplicada (base local inteira trocada), o `scopeRevision` do
/// terminal com que a base foi montada e a última revisão informada ao servidor.
class RosterState {
  const RosterState({required this.appliedRevision, required this.scopeRevision, required this.reportedRevision});
  final int appliedRevision;
  final int scopeRevision;
  final int reportedRevision;

  static const empty = RosterState(appliedRevision: 0, scopeRevision: 0, reportedRevision: 0);
}

/// Manifesto do roster (contrato facial v1, seção 2).
class RosterManifest {
  const RosterManifest({
    required this.rosterRevision,
    required this.baseRevision,
    required this.mode,
    required this.itemCount,
    required this.scopeRevision,
    required this.modelVersion,
    required this.templateFormat,
  });

  final int rosterRevision;
  final int baseRevision;
  final RosterMode mode;
  final int itemCount;
  final int scopeRevision;
  final String modelVersion;
  final String templateFormat;
}

/// Galeria 1:N do roster: a chave de cada amostra é o `credentialId`.
Gallery galleryOf(Iterable<RosterEntry> entries) {
  final g = Gallery();
  for (final e in entries) {
    g.enroll(e.credentialId, [e.template]);
  }
  return g;
}
