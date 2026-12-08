import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// PIN das Configurações do tablet: um por empresa, definido pelo RH no portal.
/// O servidor manda só o resumo PBKDF2-SHA256 (sal + iterações); o tablet
/// confere aqui, sem internet. O PIN digitado não é guardado em lugar nenhum.
class SettingsPin {
  const SettingsPin({required this.iterations, required this.salt, required this.hash, required this.updatedAt});

  final int iterations;
  final Uint8List salt;
  final Uint8List hash;

  /// Versão (data da troca no servidor), só para referência.
  final String updatedAt;

  static const algorithm = 'pbkdf2-sha256';

  /// Lê o `settingsPin` do servidor (ou o guardado). Formato inesperado = null (fica fechado).
  static SettingsPin? fromJson(Object? j) {
    if (j is! Map) return null;
    try {
      if (j['algorithm'] != algorithm) return null;
      final it = j['iterations'];
      final salt = base64Decode(j['saltBase64'] as String);
      final hash = base64Decode(j['hashBase64'] as String);
      if (it is! int || it < 1000 || it > 1000000 || salt.isEmpty || hash.length != 32) return null;
      return SettingsPin(iterations: it, salt: salt, hash: hash, updatedAt: j['updatedAt'] is String ? j['updatedAt'] as String : '');
    } catch (_) {
      return null;
    }
  }

  Map<String, Object> toJson() => {
        'algorithm': algorithm,
        'iterations': iterations,
        'saltBase64': base64Encode(salt),
        'hashBase64': base64Encode(hash),
        'updatedAt': updatedAt,
      };

  /// Confere o PIN digitado (em segundo plano: o cálculo leva alguns décimos de segundo).
  Future<bool> matches(String pin) async {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) return false;
    final s = salt, it = iterations, expected = hash;
    final got = await Isolate.run(() => pbkdf2Sha256(utf8.encode(pin), s, it, 32));
    // Comparação em tempo constante.
    var diff = got.length ^ expected.length;
    for (var i = 0; i < got.length && i < expected.length; i++) {
      diff |= got[i] ^ expected[i];
    }
    return diff == 0;
  }
}

/// PBKDF2 com HMAC-SHA256 (RFC 8018), igual ao `pbkdf2Sync(..., 'sha256')` do Node.
Uint8List pbkdf2Sha256(List<int> password, List<int> salt, int iterations, int length) {
  final hmac = Hmac(sha256, password);
  final out = BytesBuilder(copy: false);
  for (var block = 1; out.length < length; block++) {
    final first = Uint8List(salt.length + 4)
      ..setAll(0, salt)
      ..buffer.asByteData().setUint32(salt.length, block);
    var u = Uint8List.fromList(hmac.convert(first).bytes);
    final t = Uint8List.fromList(u);
    for (var i = 1; i < iterations; i++) {
      u = Uint8List.fromList(hmac.convert(u).bytes);
      for (var k = 0; k < t.length; k++) {
        t[k] ^= u[k];
      }
    }
    out.add(t);
  }
  return Uint8List.sublistView(out.toBytes(), 0, length);
}
