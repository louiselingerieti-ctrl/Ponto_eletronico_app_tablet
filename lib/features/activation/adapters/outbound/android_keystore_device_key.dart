import 'package:flutter/services.dart';

import '../../application/ports/device_key.dart';
import '../../domain/device_assertion.dart';

/// Chave do terminal no Android Keystore (lado nativo em MainActivity.kt).
/// PENDENTE DE HOMOLOGAÇÃO no tablet real: `hardwareBacked` diz se a chave está
/// no TEE/StrongBox daquele aparelho; o valor vai para os incidentes.
class AndroidKeystoreDeviceKey implements DeviceKey {
  AndroidKeystoreDeviceKey([MethodChannel? channel]) : _channel = channel ?? const MethodChannel('br.com.ponto.terminal/device_key');
  final MethodChannel _channel;

  @override
  Future<DeviceKeyInfo> ensure() async {
    final r = await _channel.invokeMapMethod<String, Object?>('ensure');
    final x = r?['x'], y = r?['y'], hw = r?['hardwareBacked'];
    if (x is! String || y is! String || hw is! bool) throw const FormatException('Resposta inválida do Keystore');
    return DeviceKeyInfo(publicKey: PublicJwk(x: x, y: y), hardwareBacked: hw);
  }

  @override
  Future<Uint8List> sign(Uint8List data) async {
    final der = await _channel.invokeMethod<Uint8List>('sign', {'data': data});
    if (der == null) throw const FormatException('Keystore não devolveu assinatura');
    return DeviceAssertion.derToP1363(der);
  }
}
