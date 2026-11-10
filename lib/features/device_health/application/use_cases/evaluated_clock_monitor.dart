import '../../domain/clock.dart';
import '../ports/device_health_ports.dart';

/// Combina sinais da plataforma com a última referência confiável.
class EvaluatedClockMonitor implements ClockMonitor {
  EvaluatedClockMonitor({
    required ClockSignalSource signals,
    required ClockReferenceStore references,
    this.tolerance = const Duration(seconds: 30),
  })  : _signals = signals,
        _references = references;

  final ClockSignalSource _signals;
  final ClockReferenceStore _references;

  /// Divergência aceita entre relógio civil e monotônico desde a referência.
  final Duration tolerance;

  @override
  Future<ClockReading> read() async {
    final signals = await _signals.read();
    final reference = await _references.load();
    return ClockReading(
      signals: signals,
      quality: evaluateClockQuality(
          signals: signals, reference: reference, tolerance: tolerance),
      lastTrustedAt: reference?.trustedUtc,
    );
  }
}
