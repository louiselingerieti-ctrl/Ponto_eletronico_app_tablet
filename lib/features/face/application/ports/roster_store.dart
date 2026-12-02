import '../../domain/roster.dart';

/// Roster local (banco cifrado). As páginas baixadas vão para o staging; a base
/// ativa só muda em [commitStaging], numa transação.
abstract interface class RosterStore {
  Future<RosterState> state();

  /// Base ativa (o que o reconhecimento usa).
  Future<List<RosterEntry>> entries();

  /// Códigos ativos (quem não tem rosto aqui).
  Future<List<CodeEntry>> codes();

  Future<void> clearStaging();

  /// Acrescenta ao staging, na ordem recebida.
  Future<void> stage(List<RosterChange> changes);

  Future<int> stagedCount();

  /// Em UMA transação: confere que a revisão aplicada ainda é [expectedApplied];
  /// SNAPSHOT troca a base inteira, DELTA aplica as mudanças em ordem; grava
  /// [rosterRevision] e [scopeRevision] como aplicados e esvazia o staging.
  /// Lança [RosterConflict] se a base mudou no meio (nada é alterado).
  Future<void> commitStaging({required RosterMode mode, required int expectedApplied, required int rosterRevision, required int scopeRevision});

  /// Apaga a base ativa (rostos e códigos) e o staging (revisão aplicada volta a 0). Usado quando
  /// o escopo do terminal mudou: os rostos antigos não valem mais aqui.
  Future<void> discard();

  Future<void> markReported(int rosterRevision);
}

class RosterConflict implements Exception {
  const RosterConflict();
}
