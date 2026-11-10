import 'package:flutter/services.dart';

import '../../application/ports/device_health_ports.dart';
import '../../domain/clock.dart';

/// Nome do canal implementado em `MainActivity.kt`.
const clockChannelName = 'br.com.ponto.terminal/clock';

/// Sinais de relógio do Android: `System.currentTimeMillis()`,
/// `SystemClock.elapsedRealtime()` e `Settings.Global.BOOT_COUNT`, lidos juntos
/// no lado nativo.
///
/// Se o canal falhar, devolve só o relógio civil do Dart: a leitura sai
/// UNCERTAIN, mas a marcação não é impedida por falta de sinal de relógio.
class AndroidClockSignalSource implements ClockSignalSource {
  AndroidClockSignalSource({
    MethodChannel channel = const MethodChannel(clockChannelName),
    void Function(String code)? onFallback,
  })  : _channel = channel,
        _onFallback = onFallback;

  final MethodChannel _channel;
  final void Function(String code)? _onFallback;

  @override
  Future<ClockSignals> read() async {
    Map<Object?, Object?>? raw;
    try {
      raw = await _channel.invokeMapMethod<Object?, Object?>('read');
    } on PlatformException {
      _onFallback?.call('CLOCK_CHANNEL_ERROR');
    } on MissingPluginException {
      _onFallback?.call('CLOCK_CHANNEL_MISSING');
    }

    final wallMs = _asInt(raw?['wallMs']);
    final local = wallMs == null
        ? DateTime.now()
        : DateTime.fromMillisecondsSinceEpoch(wallMs);
    if (raw != null && wallMs == null) _onFallback?.call('CLOCK_CHANNEL_INVALID');

    final mono = _asInt(raw?['elapsedRealtimeMs']);
    final boot = _asInt(raw?['bootCount']);
    return ClockSignals(
      wallUtc: local.toUtc(),
      utcOffset: local.timeZoneOffset,
      timeZoneName: local.timeZoneName,
      // Valores negativos não são sinais válidos; tratados como ausentes.
      monotonicMs: (mono != null && mono >= 0) ? mono : null,
      bootCount: (boot != null && boot >= 0) ? boot : null,
    );
  }

  static int? _asInt(Object? v) => v is int ? v : null;
}
