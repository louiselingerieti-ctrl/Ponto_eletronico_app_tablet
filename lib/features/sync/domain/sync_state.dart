import 'dart:math';

/// Estado de envio, separado da marcação (que é imutável).
enum SyncState {
  pending('PENDING'),
  inFlight('IN_FLIGHT'),
  acked('ACKED'),
  rejectedReview('REJECTED_REVIEW');

  const SyncState(this.wire);
  final String wire;

  static SyncState fromWire(String value) =>
      values.firstWhere((s) => s.wire == value,
          orElse: () => throw FormatException('SyncState inválido: $value'));
}

/// Backoff exponencial com jitter total: espera aleatória em [0, min(cap, base·2^n)].
///
/// [attempts] é o número de tentativas já falhadas (1 na primeira falha).
Duration retryDelay({
  required int attempts,
  required Random random,
  Duration base = const Duration(seconds: 5),
  Duration cap = const Duration(minutes: 15),
}) {
  if (attempts < 1) throw ArgumentError.value(attempts, 'attempts');
  final exp = min(attempts - 1, 30);
  final ceiling = min(cap.inMilliseconds, base.inMilliseconds * (1 << exp));
  // Piso de 1 s evita martelar o servidor quando o sorteio cai perto de zero.
  final ms = max(1000, (random.nextDouble() * ceiling).round());
  return Duration(milliseconds: min(ms, cap.inMilliseconds));
}
