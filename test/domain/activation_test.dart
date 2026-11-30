import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/composition_root.dart' show appVersion;
import 'package:ponto_terminal/features/activation/domain/activation_code.dart';
import 'package:ponto_terminal/features/activation/domain/device_assertion.dart';

Map<String, dynamic> _decode(String part) => jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(part)))) as Map<String, dynamic>;

void main() {
  group('código de ativação', () {
    test('limpa, põe maiúsculas e o hífen; descarta o que não é do alfabeto', () {
      expect(ActivationCode.format('k7qm3xpa'), 'K7QM-3XPA');
      expect(ActivationCode.format('K7QM-3XPA'), 'K7QM-3XPA');
      expect(ActivationCode.format(' k7 qm '), 'K7QM');
      expect(ActivationCode.format('K7QM3'), 'K7QM-3');
      expect(ActivationCode.clean('O0I1LUV'), '', reason: 'sem caracteres ambíguos');
      expect(ActivationCode.clean('K7QM3XPAZZZ'), 'K7QM3XPA', reason: 'no máximo 8');
    });

    test('completo só com 8 caracteres válidos', () {
      expect(ActivationCode.isComplete('K7QM-3XPA'), isTrue);
      expect(ActivationCode.isComplete('K7QM-3XP'), isFalse);
      expect(ActivationCode.isComplete('K7QM-3XP0'), isFalse);
    });
  });

  group('assinatura do terminal (JWS ES256)', () {
    test('texto assinado no formato do contrato', () {
      final input = DeviceAssertion.signingInput(deviceId: 'dev-1', now: DateTime.utc(2026, 11, 30, 12), jti: 'abcdefghijklmnop-1');
      final [h, p] = input.split('.');
      expect(_decode(h), {'alg': 'ES256', 'typ': 'JWT'});
      final claims = _decode(p);
      expect(claims, {'iss': 'dev-1', 'aud': 'ponto-api:device-token:v1', 'iat': 1796040000, 'exp': 1796040120, 'jti': 'abcdefghijklmnop-1'});
      expect(input.contains('='), isFalse, reason: 'base64url sem preenchimento');
    });

    test('compacto exige r‖s de 64 bytes', () {
      expect(DeviceAssertion.compact('a.b', Uint8List(64)), startsWith('a.b.'));
      expect(() => DeviceAssertion.compact('a.b', Uint8List(70)), throwsArgumentError);
    });

    test('DER do Keystore → r‖s, inclusive com zero à esquerda e inteiro curto', () {
      final r = List<int>.generate(32, (i) => 0x80 + i); // bit alto ligado: DER acrescenta 0x00
      final s = [0x01, 0x02]; // inteiro curto: precisa de zeros à esquerda
      final der = Uint8List.fromList([0x30, 2 + 33 + 2 + 2, 0x02, 33, 0x00, ...r, 0x02, 2, ...s]);
      final out = DeviceAssertion.derToP1363(der);
      expect(out.sublist(0, 32), r);
      expect(out.sublist(32), [...List.filled(30, 0), 1, 2]);
    });

    test('DER malformado é recusado', () {
      for (final bad in [
        <int>[],
        [0x31, 0x00],
        [0x30, 0x05, 0x02, 0x01, 0x01],
        [0x30, 0x06, 0x02, 0x01, 0x01, 0x02, 0x01, 0x01, 0x00],
      ]) {
        expect(() => DeviceAssertion.derToP1363(Uint8List.fromList(bad)), throwsA(anything), reason: '$bad');
      }
    });
  });

  test('a versão informada ao servidor é a do pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(RegExp(r'^version: (\S+)$', multiLine: true).firstMatch(pubspec)!.group(1), appVersion);
  });
}
