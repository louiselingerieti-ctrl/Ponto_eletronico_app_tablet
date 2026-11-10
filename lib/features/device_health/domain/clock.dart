/// Qualidade do relógio no momento da marcação. O terminal não corrige o horário:
/// apenas declara o quanto confia nele para o servidor analisar depois.
enum ClockQuality {
  /// Há referência confiável neste boot e o relógio civil andou junto com o monotônico.
  trusted('TRUSTED'),

  /// Relógio civil e monotônico divergiram além da tolerância desde a referência.
  driftSuspected('DRIFT_SUSPECTED'),

  /// Sem referência, reinício desde a referência, ou sem sinal monotônico/boot.
  uncertain('UNCERTAIN');

  const ClockQuality(this.wire);
  final String wire;
}

/// Sinais brutos lidos da plataforma.
class ClockSignals {
  const ClockSignals({
    required this.wallUtc,
    required this.utcOffset,
    required this.timeZoneName,
    this.monotonicMs,
    this.bootCount,
  });

  final DateTime wallUtc;
  final Duration utcOffset;

  /// Nome informado pela plataforma (não necessariamente IANA).
  final String timeZoneName;

  /// Tempo monotônico desde o boot (Android `elapsedRealtime`). `null` se indisponível.
  final int? monotonicMs;

  /// Contador de boots do Android. `null` se indisponível.
  final int? bootCount;
}

/// Última referência de horário confiável (ex.: hora do servidor), com os sinais
/// monotônicos do mesmo instante.
class ClockReference {
  const ClockReference({
    required this.trustedUtc,
    required this.monotonicMs,
    required this.bootCount,
  });

  final DateTime trustedUtc;
  final int monotonicMs;
  final int bootCount;
}

/// Leitura completa usada na marcação.
class ClockReading {
  const ClockReading({
    required this.signals,
    required this.quality,
    this.lastTrustedAt,
  });

  final ClockSignals signals;
  final ClockQuality quality;
  final DateTime? lastTrustedAt;
}

/// Regra pura de qualidade do relógio.
ClockQuality evaluateClockQuality({
  required ClockSignals signals,
  required ClockReference? reference,
  required Duration tolerance,
}) {
  final mono = signals.monotonicMs;
  final boot = signals.bootCount;
  if (reference == null || mono == null || boot == null) {
    return ClockQuality.uncertain;
  }
  if (boot != reference.bootCount || mono < reference.monotonicMs) {
    return ClockQuality.uncertain;
  }
  final wallElapsed =
      signals.wallUtc.difference(reference.trustedUtc).inMilliseconds;
  final monoElapsed = mono - reference.monotonicMs;
  final drift = (wallElapsed - monoElapsed).abs();
  return drift > tolerance.inMilliseconds
      ? ClockQuality.driftSuspected
      : ClockQuality.trusted;
}
