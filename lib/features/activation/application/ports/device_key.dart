import 'dart:typed_data';

import '../../domain/device_assertion.dart';

/// Par de chaves P-256 do terminal. Em produção fica no Android Keystore e a
/// chave privada nunca sai do aparelho; só a pública é enviada na ativação.
abstract interface class DeviceKey {
  /// Cria o par se ainda não existir (idempotente) e devolve a parte pública.
  Future<DeviceKeyInfo> ensure();

  /// Assina com SHA-256/ECDSA e devolve r‖s (64 bytes).
  Future<Uint8List> sign(Uint8List data);
}

class DeviceKeyInfo {
  const DeviceKeyInfo({required this.publicKey, required this.hardwareBacked});
  final PublicJwk publicKey;

  /// A plataforma confirma que a chave está em hardware seguro (TEE/StrongBox).
  /// `false` vira incidente: funciona, mas a proteção é menor.
  final bool hardwareBacked;
}
