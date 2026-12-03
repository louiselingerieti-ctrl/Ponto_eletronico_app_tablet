import 'dart:typed_data';

import 'package:face_engine/face_engine.dart' show CameraFrame;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/code_flow.dart';
import 'package:ponto_terminal/app/ui/face_camera.dart';
import 'package:ponto_terminal/app/ui/face_flow.dart';
import 'package:ponto_terminal/app/ui/punch_screen.dart';
import 'package:ponto_terminal/features/face/application/use_cases/code_punch.dart';
import 'package:ponto_terminal/features/face/application/use_cases/recognize_and_punch.dart';
import 'package:ponto_terminal/features/face/domain/roster.dart';

import '../support/face_fixtures.dart';
import 'face_screens_test.dart' show FakeCamera, at, pump, ready;

const maria = CodeEntry(
  codeId: 'k1',
  version: 1,
  personId: 'p1',
  employmentLinkId: 'l1',
  companyId: 'c1',
  displayName: 'Maria S.',
  salt: '00000000000000000000000000000001',
  codeSha256: '0000000000000000000000000000000000000000000000000000000000000000',
  revision: 1,
);

/// Ações falsas: '123456' é a Maria; 5 errados seguidos travam (como o CodePunch).
class FakeCodes {
  var misses = 0;
  final punched = <(CodeEntry, Uint8List)>[];
  final jpegFrames = <CameraFrame>[];
  AlreadyRegistered? recent;

  CodeActions get actions => CodeActions(
        isLocked: () => misses >= 5,
        lookup: (typed) {
          if (misses >= 5) return CodeLocked(at.add(const Duration(minutes: 2)));
          if (typed == '123456') {
            misses = 0;
            return const CodeFound(maria);
          }
          return ++misses >= 5 ? CodeLocked(at.add(const Duration(minutes: 2))) : const CodeNotFound();
        },
        alreadyRegistered: (_) async => recent,
        punch: (e, jpeg) async {
          punched.add((e, jpeg));
          return PunchRegistered(e.displayName, at);
        },
        jpeg: (f) async {
          jpegFrames.add(f);
          return Uint8List.fromList([0xFF, 0xD8, 0xFF, 1]);
        },
      );
}

CameraFrame frame() => CameraFrame(nv21: Uint8List(6), width: 2, height: 2, rotation: 0);
AnalyzedFrame withFace(int ms) => AnalyzedFrame([frontalFace()], frame(), ms);
AnalyzedFrame noFace(int ms) => AnalyzedFrame(const [], frame(), ms);

Future<void> type(WidgetTester t, String code) async {
  for (final d in code.split('')) {
    await t.tap(find.byKey(ValueKey('digit-$d')));
    await t.pump();
  }
  await t.pump();
}

void main() {
  late FakeCamera cam;
  late FakeCodes codes;

  Future<void> open(WidgetTester t, {int rosterCount = 3}) async {
    cam = FakeCamera();
    codes = FakeCodes();
    await pump(
      t,
      PunchScreen(
        state: ready,
        rosterCount: rosterCount,
        engine: FaceEngineStatus.ready,
        camera: cam.build,
        embed: (_, _) async => syntheticVector(1),
        recognize: (_) async => const NotRecognized(),
        now: () => at,
        code: codes.actions,
      ),
    );
    await t.tap(find.text('Bater com código'));
    await t.pump();
  }

  testWidgets('teclado com 6 dígitos; errado → "Código não encontrado"', (t) async {
    await open(t);
    for (var d = 0; d <= 9; d++) {
      expect(find.byKey(ValueKey('digit-$d')), findsOneWidget);
    }
    await type(t, '999999');
    expect(find.text('Código não encontrado'), findsOneWidget);
    expect(codes.punched, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('5 errados → "Muitas tentativas. Tente de novo em 2 minutos."', (t) async {
    await open(t);
    for (var i = 0; i < 5; i++) {
      await type(t, '99999$i');
    }
    expect(find.text('Muitas tentativas. Tente de novo em 2 minutos.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('certo → "Você é Maria S.?"; Não volta sem gravar', (t) async {
    await open(t);
    await type(t, '123456');
    expect(find.text('Você é Maria S.?'), findsOneWidget);
    await t.tap(find.text('Não'));
    await t.pump();
    expect(find.text('Você é Maria S.?'), findsNothing);
    expect(find.byKey(const ValueKey('digit-1')), findsOneWidget);
    expect(codes.punched, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Sim abre a captura; sem rosto → "Não deu para ver seu rosto, tente de novo"; com rosto → registra', (t) async {
    await open(t);
    await type(t, '123456');
    await t.tap(find.text('Sim'));
    await t.pump();
    expect(cam.onFrame, isNotNull, reason: 'câmera aberta para a foto');
    expect(find.textContaining('3'), findsWidgets);
    await cam.feed(t, [noFace(0), noFace(100)]);
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    expect(find.text('Não deu para ver seu rosto, tente de novo'), findsOneWidget);
    expect(codes.punched, isEmpty);

    await t.tap(find.text('Tentar de novo'));
    await t.pump();
    await cam.feed(t, [withFace(200), noFace(300)]);
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    await t.pump();
    expect(codes.jpegFrames, hasLength(1), reason: 'foto do último quadro com rosto');
    expect(codes.punched.single.$1.displayName, 'Maria S.');
    expect(find.text('Ponto registrado — Maria S. — 08:02'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('pessoa já registrada há menos de 5 min → mostra o último, sem câmera', (t) async {
    await open(t);
    codes.recent = AlreadyRegistered('Maria S.', at);
    await type(t, '123456');
    await t.pump();
    expect(find.text('Ponto já registrado — Maria S. — 08:02'), findsOneWidget);
    expect(codes.punched, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('parado no teclado ou no "Você é?" por 30 s → volta ao rosto sem gravar', (t) async {
    await open(t);
    await type(t, '12');
    await t.pump(const Duration(seconds: 29));
    expect(find.byKey(const ValueKey('digit-1')), findsOneWidget, reason: 'ainda dentro do prazo');
    await type(t, '3456');
    expect(find.text('Você é Maria S.?'), findsOneWidget);
    await t.pump(const Duration(seconds: 31));
    await t.pump();
    expect(find.text('Você é Maria S.?'), findsNothing);
    expect(find.byKey(const ValueKey('digit-1')), findsNothing);
    expect(find.text('Bater com código'), findsOneWidget);
    expect(codes.punched, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('travado: ao reabrir o teclado já mostra a trava e as teclas não respondem', (t) async {
    await open(t);
    for (var i = 0; i < 5; i++) {
      await type(t, '99999$i');
    }
    await t.tap(find.text('Cancelar'));
    await t.pump();
    await t.tap(find.text('Bater com código'));
    await t.pump();
    expect(find.text('Muitas tentativas. Tente de novo em 2 minutos.'), findsOneWidget);
    final key = t.widget<OutlinedButton>(find.byKey(const ValueKey('digit-1')));
    expect(key.onPressed, isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('o código ocupa a página toda: sem painel ao lado, teclado e Cancelar visíveis sem rolar', (t) async {
    await open(t);
    expect(t.getRect(find.byType(CodeFlow)).width, greaterThan(1100), reason: 'página toda, não só a área da câmera');
    expect(find.text('Bater com código'), findsNothing, reason: 'o painel ao lado some');
    for (final f in [find.text('Cancelar'), find.byKey(const ValueKey('digit-0')), find.byKey(const ValueKey('digit-1'))]) {
      final r = t.getRect(f);
      expect(r.top, greaterThanOrEqualTo(0));
      expect(r.bottom, lessThanOrEqualTo(800), reason: 'cabe na tela de 1280×800 sem rolar');
    }
    expect(find.byType(Scrollable), findsNothing, reason: 'nada para rolar no teclado');
    await t.tap(find.text('Cancelar'));
    await t.pump();
    expect(find.text('Bater com código'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('sem rosto cadastrado no tablet: o botão do código continua lá', (t) async {
    await open(t, rosterCount: 0);
    expect(find.byKey(const ValueKey('digit-1')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
