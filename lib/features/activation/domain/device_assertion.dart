import 'dart:convert';
import 'dart:typed_data';

/// Prova de posse da chave do terminal (contrato com o backend,
/// `device-assertion.ts`): JWS compacto ES256 com
/// `{iss: deviceId, aud, iat, exp, jti}`. A assinatura é r‖s (64 bytes).
abstract final class DeviceAssertion {
  static const audience = 'ponto-api:device-token:v1';

  /// Validade da assinatura. O servidor aceita até 5 min.
  static const lifetime = Duration(minutes: 2);

  static String _b64(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

  /// Texto que a chave assina: `base64url(header).base64url(payload)`.
  static String signingInput({
    required String deviceId,
    required DateTime now,
    required String jti,
  }) {
    final iat = now.toUtc().millisecondsSinceEpoch ~/ 1000;
    final header = _b64(utf8.encode(jsonEncode({'alg': 'ES256', 'typ': 'JWT'})));
    final payload = _b64(utf8.encode(jsonEncode({
      'iss': deviceId,
      'aud': audience,
      'iat': iat,
      'exp': iat + lifetime.inSeconds,
      'jti': jti,
    })));
    return '$header.$payload';
  }

  static String compact(String signingInput, Uint8List p1363Signature) {
    if (p1363Signature.length != 64) {
      throw ArgumentError('Assinatura ES256 precisa de 64 bytes (r‖s).');
    }
    return '$signingInput.${_b64(p1363Signature)}';
  }

  /// O Android Keystore devolve a assinatura em DER (SEQUENCE{INTEGER r, INTEGER s});
  /// o JWS exige r‖s com 32 bytes cada.
  static Uint8List derToP1363(Uint8List der) {
    var i = 0;
    int readLen() {
      final b = der[i++];
      if (b < 0x80) return b;
      final n = b & 0x7f;
      if (n == 0 || n > 2) throw const FormatException('DER: tamanho inválido');
      var len = 0;
      for (var k = 0; k < n; k++) {
        len = (len << 8) | der[i++];
      }
      return len;
    }

    Uint8List readInt() {
      if (der[i++] != 0x02) throw const FormatException('DER: esperado INTEGER');
      final len = readLen();
      var bytes = der.sublist(i, i + len);
      i += len;
      while (bytes.length > 32 && bytes.first == 0) {
        bytes = bytes.sublist(1);
      }
      if (bytes.length > 32) throw const FormatException('DER: inteiro grande demais para P-256');
      return Uint8List(32)..setRange(32 - bytes.length, 32, bytes);
    }

    if (der.isEmpty || der[i++] != 0x30) throw const FormatException('DER: esperado SEQUENCE');
    final seqLen = readLen();
    if (seqLen != der.length - i) throw const FormatException('DER: tamanho da SEQUENCE não confere');
    final r = readInt();
    final s = readInt();
    if (i != der.length) throw const FormatException('DER: bytes sobrando');
    return Uint8List(64)
      ..setRange(0, 32, r)
      ..setRange(32, 64, s);
  }
}

/// Chave pública EC P-256 em JWK (só a parte pública).
class PublicJwk {
  const PublicJwk({required this.x, required this.y});

  /// Coordenadas em base64url sem preenchimento, 32 bytes cada.
  final String x;
  final String y;

  Map<String, String> toJson() => {'kty': 'EC', 'crv': 'P-256', 'x': x, 'y': y};
}
