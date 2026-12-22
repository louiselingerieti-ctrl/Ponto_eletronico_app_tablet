import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';
import 'package:ponto_terminal/features/activation/domain/device_assertion.dart';

BigInt _int(List<int> b) => b.fold(BigInt.zero, (acc, x) => (acc << 8) | BigInt.from(x));
List<int> _b64(String s) => base64Url.decode(base64Url.normalize(s));

/// Confere uma assinatura ES256 (r‖s) com a JWK pública, sem WebCrypto:
/// outra implementação, como o servidor faria.
bool verifyEs256(PublicJwk jwk, List<int> data, Uint8List sig) {
  final curve = ECCurve_secp256r1();
  final q = curve.curve.createPoint(_int(_b64(jwk.x)), _int(_b64(jwk.y)));
  final verifier = ECDSASigner(SHA256Digest())..init(false, PublicKeyParameter<ECPublicKey>(ECPublicKey(q, curve)));
  return verifier.verifySignature(Uint8List.fromList(data), ECSignature(_int(sig.sublist(0, 32)), _int(sig.sublist(32))));
}
