import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/settings_pin_gate.dart';
import 'package:ponto_terminal/features/activation/domain/settings_pin.dart';
import 'package:ponto_terminal/app/platform/file_prefs_store.dart';

/// O mesmo vetor do teste do backend (settings-pin.spec.ts): os dois lados calculam igual.
final vector = {
  'algorithm': 'pbkdf2-sha256',
  'iterations': 60000,
  'saltBase64': 'AAECAwQFBgcICQoLDA0ODw==',
  'hashBase64': 'lbmAcntBHY0KoNXTgvxyixbEr1MQN6Aj1Q8FllRWcbE=',
  'updatedAt': '2026-12-08T13:00:00.000Z',
};

void main() {
  test('PBKDF2-SHA256 igual ao do servidor (vetor fixo)', () {
    final got = pbkdf2Sha256(utf8.encode('480215'), base64Decode(vector['saltBase64'] as String), 60000, 32);
    expect(base64Encode(got), vector['hashBase64']);
  });

  test('PBKDF2 confere com o vetor da RFC 6070 adaptado a SHA-256', () {
    // P="password", S="salt", c=1, dkLen=32 (vetor conhecido do PBKDF2-HMAC-SHA256).
    final got = pbkdf2Sha256(utf8.encode('password'), utf8.encode('salt'), 1, 32);
    expect(got.map((b) => b.toRadixString(16).padLeft(2, '0')).join(), '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b');
  });

  test('confere o PIN certo e recusa o errado', () async {
    final pin = SettingsPin.fromJson(vector)!;
    expect(await pin.matches('480215'), isTrue);
    expect(await pin.matches('480216'), isFalse);
    expect(await pin.matches('48021'), isFalse);
  });

  test('formato inesperado do servidor: sem PIN (Configurações fechadas)', () {
    expect(SettingsPin.fromJson(null), isNull);
    expect(SettingsPin.fromJson({...vector, 'algorithm': 'md5'}), isNull);
    expect(SettingsPin.fromJson({...vector, 'hashBase64': 'AAAA'}), isNull);
    expect(SettingsPin.fromJson({...vector, 'iterations': 'muitas'}), isNull);
    final back = SettingsPin.fromJson(SettingsPin.fromJson(vector)!.toJson())!;
    expect(base64Encode(back.hash), vector['hashBase64']);
  });

  group('tentativas erradas', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('pin'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('5 erros travam 1 min; os próximos 5, 2 min; acertar zera; reiniciar não zera', () async {
      final a = PinAttempts();
      await a.load(FilePrefsStore(dir));
      final t0 = DateTime.utc(2026, 12, 8, 10);
      for (var i = 0; i < 4; i++) {
        expect(await a.failure(t0), isNull);
      }
      expect(a.leftBeforeLock(), 1);
      expect(await a.failure(t0), const Duration(minutes: 1));
      expect(a.lockRemaining(t0.add(const Duration(seconds: 30))), const Duration(seconds: 30));

      final b = PinAttempts(); // app reiniciado
      await b.load(FilePrefsStore(dir));
      expect(b.lockRemaining(t0.add(const Duration(seconds: 30))), isNotNull);
      final t1 = t0.add(const Duration(minutes: 2));
      expect(b.lockRemaining(t1), isNull);
      for (var i = 0; i < 4; i++) {
        await b.failure(t1);
      }
      expect(await b.failure(t1), const Duration(minutes: 2));

      await b.success();
      expect(b.lockRemaining(t1), isNull);
      expect(b.failures, 0);
    });
  });
}
