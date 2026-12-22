/// Impede duas instâncias do terminal sobre os mesmos dados (arquivo no
/// Android, Web Locks no navegador). Solto ao fechar o terminal.
abstract interface class InstanceGuard {
  Future<void> release();
}
