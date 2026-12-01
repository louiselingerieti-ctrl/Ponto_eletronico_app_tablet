import '../../activation/domain/activation_code.dart';

/// Código de cadastro facial gerado no portal pelo RH: 8 caracteres do MESMO
/// alfabeto do código de ativação do terminal (contrato facial v1, seção 1),
/// exibido como XXXX-XXXX. Quem decide se vale é sempre o servidor.
abstract final class EnrollmentCode {
  static const alphabet = ActivationCode.alphabet;
  static const length = ActivationCode.length;

  static String clean(String input) => ActivationCode.clean(input);
  static String format(String input) => ActivationCode.format(input);
  static bool isComplete(String input) => ActivationCode.isComplete(input);
}
