import 'dart:convert';
import 'dart:typed_data';

import 'package:face_engine/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/face/domain/enrollment_code.dart';
import 'package:ponto_terminal/features/face/domain/face_template.dart';
import 'package:ponto_terminal/features/face/domain/repeat_guard.dart';

import '../support/face_fixtures.dart';

void main() {
  group('template f32le-128-l2', () {
    test('vetor → base64 de 512 bytes → mesmo vetor', () {
      final v = syntheticVector(1);
      final b64 = encodeTemplate(v);
      expect(base64.decode(b64), hasLength(512));
      expect(b64.length, 684, reason: 'base64 padrão de 512 bytes, com "="');
      expect(b64, endsWith('='));
      final back = decodeTemplate(b64);
      for (var i = 0; i < 128; i++) {
        expect(back.values[i], closeTo(v.values[i], 1e-7));
      }
      expect(back.cosine(v), closeTo(1, 1e-6));
    });

    test('little-endian: o 1º número ocupa os 4 primeiros bytes, byte menos significativo primeiro', () {
      final v = FaceVector.normalized([1, ...List.filled(127, 0)]);
      final bytes = templateToBytes(v);
      // 1.0f = 0x3F800000 → em little-endian: 00 00 80 3F.
      expect(bytes.sublist(0, 4), [0x00, 0x00, 0x80, 0x3F]);
      expect(bytes.sublist(4).every((b) => b == 0), isTrue);
    });

    test('recusa tamanho errado, NaN, norma fora de 1±0,01 e base64 inválido', () {
      expect(() => decodeTemplate(base64.encode(Uint8List(511))), throwsA(isA<TemplateFormatException>()));
      final nan = ByteData(512)..setFloat32(0, double.nan, Endian.little);
      expect(() => templateFromBytes(nan.buffer.asUint8List()), throwsA(isA<TemplateFormatException>()));
      final half = ByteData(512)..setFloat32(0, .5, Endian.little);
      expect(() => templateFromBytes(half.buffer.asUint8List()), throwsA(isA<TemplateFormatException>()));
      expect(() => decodeTemplate('não é base64!'), throwsA(isA<TemplateFormatException>()));
    });

    test('média normalizada das amostras continua com norma 1', () {
      final m = FaceVector.mean([for (var i = 0; i < 5; i++) nearVector(syntheticVector(3), 10 + i)]);
      expect(templateFromBytes(templateToBytes(m)).cosine(m), closeTo(1, 1e-6));
    });
  });

  test('código de cadastro: mesmo alfabeto do código de ativação (sem U e V)', () {
    expect(EnrollmentCode.format('k7qm-xp3d'), 'K7QM-XP3D');
    expect(EnrollmentCode.clean('UVK7QM3XPA'), 'K7QM3XPA');
    expect(EnrollmentCode.isComplete('K7QM-XP3'), isFalse);
  });

  group('antirrepetição de 60 s', () {
    final t0 = DateTime.utc(2026, 12, 1, 11, 2);
    RecentPunch p(String id) => RecentPunch(personId: id, displayName: 'Pessoa', at: t0);

    test('mesma pessoa antes de 60 s: devolve o último; depois de 60 s: libera', () {
      final g = RepeatGuard()..remember(p('a'));
      expect(g.recent('a', t0.add(const Duration(seconds: 59))), isNotNull);
      expect(g.recent('a', t0.add(const Duration(seconds: 60))), isNull);
      expect(g.recent('a', t0.add(const Duration(seconds: 10))), isNull, reason: 'esquecido depois de vencer');
    });

    test('outra pessoa não é afetada', () {
      final g = RepeatGuard()..remember(p('a'));
      expect(g.recent('b', t0), isNull);
    });

    test('relógio que voltou muito não prende a pessoa', () {
      final g = RepeatGuard()..remember(p('a'));
      expect(g.recent('a', t0.subtract(const Duration(hours: 2))), isNull);
    });
  });
}
