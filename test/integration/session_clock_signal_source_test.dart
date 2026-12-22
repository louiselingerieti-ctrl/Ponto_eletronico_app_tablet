import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/device_health/adapters/outbound/session_clock_signal_source.dart';
import 'package:ponto_terminal/features/device_health/domain/clock.dart';

void main() {
  test('navegador: relógio monotônico da página + sessão da página; mesma regra do Android', () async {
    var mono = 1000;
    final page = SessionClockSignalSource(monotonicMs: () => mono, session: 7);
    final atContact = await page.read();
    expect(atContact.monotonicMs, 1000);
    expect(atContact.bootCount, 7);
    final ref = ClockReference(trustedUtc: atContact.wallUtc, monotonicMs: atContact.monotonicMs!, bootCount: atContact.bootCount!);

    mono = 1000 + 60000; // um minuto depois, pelo relógio da página
    final later = await page.read();
    // relógio civil andou ~0 ms no teste e o monotônico 60 s: diferença > tolerância = suspeita
    expect(evaluateClockQuality(signals: later, reference: ref, tolerance: const Duration(seconds: 5)), ClockQuality.driftSuspected);

    mono = 1000 + 1;
    expect(evaluateClockQuality(signals: await page.read(), reference: ref, tolerance: const Duration(seconds: 5)), ClockQuality.trusted);

    // Recarregar a página = outra sessão: incerto até o próximo contato com o servidor.
    final reloaded = SessionClockSignalSource(monotonicMs: () => 5, session: 8);
    expect(evaluateClockQuality(signals: await reloaded.read(), reference: ref, tolerance: const Duration(seconds: 5)), ClockQuality.uncertain);
  });

  test('sessão padrão: um número por carga da página, igual em todas as leituras', () async {
    final a = SessionClockSignalSource(monotonicMs: () => 0);
    final b = SessionClockSignalSource(monotonicMs: () => 0);
    expect((await a.read()).bootCount, (await b.read()).bootCount, reason: 'mesma página = mesma sessão');
    expect((await a.read()).bootCount, isNonNegative);
  });
}
