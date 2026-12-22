/// O que fazer com o banco do navegador ao abrir o terminal. Sem chave (o
/// banco do navegador não é cifrado), só contam: o banco existe? já foi
/// inicializado alguma vez neste navegador?
enum WebStorageAction {
  create,

  /// Abre o banco que existe. Se a marca "inicializado" sumiu (localStorage
  /// limpo à parte, troca de formato do armazenamento seguro), remarca: no
  /// navegador o banco não tem chave, então nunca se apaga uma fila por isso.
  open,

  /// Já houve banco e ele sumiu (dados do site apagados): manutenção, nunca recria calado.
  blockMissing,
}

WebStorageAction decideWebStorage({required bool exists, required bool initialized}) => switch ((exists, initialized)) {
      (false, false) => WebStorageAction.create,
      (false, true) => WebStorageAction.blockMissing,
      (true, _) => WebStorageAction.open,
    };

/// O drift caiu para memória (janela anônima, navegador sem OPFS/IndexedDB):
/// a batida sumiria ao fechar a aba. [implementation] = `WasmStorageImplementation.name`.
bool isVolatileStorage(String implementation) => implementation == 'inMemory';

/// O banco existe só num armazenamento que o navegador não oferece mais
/// (ex.: estava no OPFS e o site perdeu o COOP/COEP): o drift abriria um banco
/// novo e vazio, e a fila antiga ficaria órfã. [existingApis] e [chosenApi] são
/// `WebStorageApi.name`.
bool isStrandedStorage({required List<String> existingApis, required String? chosenApi}) =>
    existingApis.isNotEmpty && !existingApis.contains(chosenApi);
