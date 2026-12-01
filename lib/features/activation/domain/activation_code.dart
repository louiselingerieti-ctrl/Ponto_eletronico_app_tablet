/// Código de ativação gerado no portal: 8 caracteres de um alfabeto sem
/// ambíguos (sem 0/O, 1/I/L, U/V), exibido como XXXX-XXXX. Espelha
/// `device.ts` do backend; quem decide se vale é sempre o servidor.
abstract final class ActivationCode {
  static const alphabet = 'ABCDEFGHJKMNPQRSTWXYZ23456789';
  static const length = 8;

  /// O que a pessoa digitou → só caracteres do alfabeto, maiúsculos, até 8.
  static String clean(String input) {
    final out = StringBuffer();
    for (final ch in input.toUpperCase().split('')) {
      if (alphabet.contains(ch)) out.write(ch);
      if (out.length == length) break;
    }
    return out.toString();
  }

  /// Exibição: hífen depois do 4º caractere.
  static String format(String input) {
    final c = clean(input);
    return c.length > 4 ? '${c.substring(0, 4)}-${c.substring(4)}' : c;
  }

  static bool isComplete(String input) => clean(input).length == length;
}
