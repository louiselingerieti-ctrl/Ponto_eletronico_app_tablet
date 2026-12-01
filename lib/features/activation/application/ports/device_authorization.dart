/// Executa chamadas à API com o token do terminal (T1). Renova o token uma vez
/// se vencido; recusas do servidor (suspenso, revogado, escopo desativado)
/// atualizam o estado do terminal e são relançadas como `DeviceApiFailure`.
abstract interface class DeviceAuthorization {
  Future<T> authorized<T>(Future<T> Function(String accessToken) call);
}
