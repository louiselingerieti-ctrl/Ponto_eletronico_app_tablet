import 'dart:math';

import '../../application/ports/device_health_ports.dart';
import '../../domain/clock.dart';

/// Sinais de relógio do navegador: o relógio monotônico da página
/// (`performance.now()`, que não muda quando alguém mexe na hora do aparelho)
/// faz o papel do `elapsedRealtime`, e um número sorteado a cada carga da
/// página faz o papel do contador de boot. Recarregar a página = reiniciar:
/// o relógio fica UNCERTAIN até o próximo contato com o servidor, como no
/// Android depois de ligar o tablet.
class SessionClockSignalSource implements ClockSignalSource {
  SessionClockSignalSource({required int Function() monotonicMs, int? session})
      : _monotonicMs = monotonicMs,
        _session = session ?? _pageSession;
  final int Function() _monotonicMs;
  final int _session;

  static final int _pageSession = Random.secure().nextInt(1 << 31);

  @override
  Future<ClockSignals> read() async {
    final local = DateTime.now();
    return ClockSignals(
      wallUtc: local.toUtc(),
      utcOffset: local.timeZoneOffset,
      timeZoneName: local.timeZoneName,
      monotonicMs: _monotonicMs(),
      bootCount: _session,
    );
  }
}
