/// O que fazer com o banco do navegador ao abrir o terminal. Sem chave (o
/// banco do navegador não é cifrado), só contam: o banco existe? já foi
/// inicializado alguma vez neste navegador?
enum WebStorageAction {
  create,

  /// Criação interrompida antes de qualquer batida: apaga e cria de novo.
  recreate,
  open,

  /// Já houve banco e ele sumiu (dados do site apagados): manutenção, nunca recria calado.
  blockMissing,
}

WebStorageAction decideWebStorage({required bool exists, required bool initialized}) => switch ((exists, initialized)) {
      (false, false) => WebStorageAction.create,
      (false, true) => WebStorageAction.blockMissing,
      (true, false) => WebStorageAction.recreate,
      (true, true) => WebStorageAction.open,
    };

/// O drift caiu para memória (janela anônima, navegador sem OPFS/IndexedDB):
/// a batida sumiria ao fechar a aba. [implementation] = `WasmStorageImplementation.name`.
bool isVolatileStorage(String implementation) => implementation == 'inMemory';
