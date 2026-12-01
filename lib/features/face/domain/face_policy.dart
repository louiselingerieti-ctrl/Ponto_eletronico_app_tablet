/// Constantes do reconhecimento facial, num lugar só (contrato facial v1).
abstract final class FacePolicy {
  /// Único modelo aceito no roster, no cadastro e no evento de ponto.
  static const modelVersion = 'sface-2021dec-fp32';

  /// 128 float32 little-endian (512 bytes), norma 1, em base64 padrão.
  static const templateFormat = 'f32le-128-l2';

  /// Limiar de cosseno para reconhecer (1:N). SEM MEDIÇÃO com pessoas reais:
  /// valor inicial do piloto, a ajustar depois do teste no tablet.
  static const threshold = 0.50;

  /// O melhor precisa se destacar do segundo por esta margem.
  static const margin = 0.05;

  /// Mesma pessoa reconhecida de novo neste intervalo: não grava outro ponto.
  static const repeatWindow = Duration(seconds: 60);

  /// Amostras boas no cadastro (a média normalizada vira o template).
  static const enrollmentSamples = 5;

  /// Sincronização periódica do roster.
  static const rosterInterval = Duration(minutes: 5);
}
