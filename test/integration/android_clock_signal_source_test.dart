import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/device_health/adapters/outbound/android_clock_signal_source.dart';
import 'package:ponto_terminal/features/device_health/domain/clock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(clockChannelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void answer(Future<Object?>? Function(MethodCall) handler) =>
      messenger.setMockMethodCallHandler(channel, handler);

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('lê civil, monotônico e boot do mesmo instante nativo', () async {
    final wall = DateTime.utc(2026, 11, 9, 14, 0, 0, 123);
    answer((call) async {
      expect(call.method, 'read');
      return {
        'wallMs': wall.millisecondsSinceEpoch,
        'elapsedRealtimeMs': 987654,
        'bootCount': 42,
      };
    });
    final s = await AndroidClockSignalSource().read();
    expect(s.wallUtc, wall);
    expect(s.monotonicMs, 987654);
    expect(s.bootCount, 42);
    expect(s.utcOffset, DateTime.fromMillisecondsSinceEpoch(wall.millisecondsSinceEpoch).timeZoneOffset);
  });

  test('sinais válidos permitem qualidade TRUSTED', () async {
    final ref = ClockReference(
        trustedUtc: DateTime.utc(2026, 11, 9, 13), monotonicMs: 1000, bootCount: 7);
    answer((_) async => {
          'wallMs': DateTime.utc(2026, 11, 9, 14).millisecondsSinceEpoch,
          'elapsedRealtimeMs': 1000 + 3600 * 1000,
          'bootCount': 7,
        });
    final s = await AndroidClockSignalSource().read();
    expect(
        evaluateClockQuality(
            signals: s, reference: ref, tolerance: const Duration(seconds: 30)),
        ClockQuality.trusted);
  });

  test('BOOT_COUNT indisponível (-1) vira ausente e a leitura sai UNCERTAIN', () async {
    answer((_) async => {
          'wallMs': DateTime.utc(2026, 11, 9, 14).millisecondsSinceEpoch,
          'elapsedRealtimeMs': 5000,
          'bootCount': -1,
        });
    final s = await AndroidClockSignalSource().read();
    expect(s.bootCount, isNull);
    final ref = ClockReference(
        trustedUtc: DateTime.utc(2026, 11, 9, 13), monotonicMs: 0, bootCount: 1);
    expect(
        evaluateClockQuality(
            signals: s, reference: ref, tolerance: const Duration(seconds: 30)),
        ClockQuality.uncertain);
  });

  test('canal com erro não impede leitura: só relógio civil e incidente', () async {
    answer((_) async => throw PlatformException(code: 'boom'));
    final codes = <String>[];
    final s = await AndroidClockSignalSource(onFallback: codes.add).read();
    expect(s.monotonicMs, isNull);
    expect(s.bootCount, isNull);
    expect(codes, ['CLOCK_CHANNEL_ERROR']);
  });

  test('canal ausente (host/teste sem nativo) cai no fallback', () async {
    final codes = <String>[];
    final s = await AndroidClockSignalSource(onFallback: codes.add).read();
    expect(s.monotonicMs, isNull);
    expect(codes, ['CLOCK_CHANNEL_MISSING']);
  });

  test('resposta malformada é tratada como sinal ausente', () async {
    answer((_) async => {'wallMs': 'x', 'elapsedRealtimeMs': 'y'});
    final codes = <String>[];
    final s = await AndroidClockSignalSource(onFallback: codes.add).read();
    expect(s.monotonicMs, isNull);
    expect(codes, ['CLOCK_CHANNEL_INVALID']);
  });
}
