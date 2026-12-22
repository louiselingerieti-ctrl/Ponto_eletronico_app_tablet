import 'dart:async';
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
import 'package:ponto_terminal/features/punch/application/use_cases/register_punch.dart';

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

/// Ações falsas: '1234' é a Maria; 5 errados seguidos travam (como o CodePunch).
class FakeCodes {
  var misses = 0;
  final punched = <(CodeEntry, Uint8List)>[];
  final jpegFrames = <CameraFrame>[];
  AlreadyRegistered? recent;

  /// Conferência demorada (buscando o roster no servidor): responde quando completar.
  Completer<CodeLookup>? pending;

  /// Conferência que quebra (banco, por exemplo).
  var fail = false;

  /// Resultado da gravação depois da foto (padrão: registrado).
  RecognitionOutcome? punchResult;

  CodeActions get actions => CodeActions(
        isLocked: () => misses >= 5,
        lookup: (typed) {
          if (fail) throw StateError('banco indisponível');
          final p = pending;
          if (p != null) return p.future;
          if (misses >= 5) return CodeLocked(at.add(const Duration(minutes: 2)));
          if (typed == '1234') {
            misses = 0;
            return const CodeFound(maria);
          }
          return ++misses >= 5 ? CodeLocked(at.add(const Duration(minutes: 2))) : const CodeNotFound();
        },
        alreadyRegistered: (_) async => recent,
        punch: (e, jpeg) async {
          punched.add((e, jpeg));
          return punchResult ?? PunchRegistered(e.displayName, at);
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

/// Digita os dígitos e confirma com ✓ (o código só é conferido ao confirmar).
Future<void> type(WidgetTester t, String code) async {
  for (final d in code.split('')) {
    await t.tap(find.byKey(ValueKey('digit-$d')));
    await t.pump();
  }
  await t.tap(find.byKey(const ValueKey('confirm')));
  await t.pump();
}

void main() {
  late FakeCamera cam;
  late FakeCodes codes;

  /// Abre a tela: como o terminal com código, ela já abre pelo teclado.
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
    await t.pump();
  }

  testWidgets('abre pelo teclado do código; o rosto é a segunda opção e não abre a câmera sozinho', (t) async {
    await open(t);
    expect(find.text('Insira seu código'), findsOneWidget);
    expect(find.byKey(const ValueKey('digit-1')), findsOneWidget);
    expect(find.text('FORMAS DISPONÍVEIS PARA REGISTRO DE PONTO'), findsOneWidget, reason: 'rótulo em maiúsculas (SectionLabel)');
    expect(cam.onFrame, isNull, reason: 'a câmera só abre quando o rosto é escolhido');
    expect(find.text('Reconhecimento facial').hitTestable(), findsOneWidget, reason: 'a segunda opção aparece na tela de 1280×800, sem rolar');

    await t.tap(find.text('Reconhecimento facial'));
    await t.pump();
    expect(cam.onFrame, isNotNull, reason: 'escolheu o rosto: câmera aberta');
    expect(find.byKey(const ValueKey('digit-1')), findsNothing);

    await t.tap(find.text('Código'));
    await t.pump();
    expect(find.byKey(const ValueKey('digit-1')), findsOneWidget, reason: 'voltou ao teclado');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('teclado com 4 dígitos; errado → "Código não encontrado"', (t) async {
    await open(t);
    for (var d = 0; d <= 9; d++) {
      expect(find.byKey(ValueKey('digit-$d')), findsOneWidget);
    }
    await type(t, '9999');
    expect(find.text('Código não encontrado'), findsOneWidget);
    expect(codes.punched, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('sem ✓ não confere: o código só vai ao servidor ao confirmar com 4 dígitos', (t) async {
    await open(t);
    for (final d in '999'.split('')) {
      await t.tap(find.byKey(ValueKey('digit-$d')));
      await t.pump();
    }
    await t.tap(find.byKey(const ValueKey('confirm')));
    await t.pump();
    expect(find.text('Código não encontrado'), findsNothing, reason: 'com 3 dígitos o ✓ não confere');
    await t.tap(find.byKey(const ValueKey('digit-9')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('confirm')));
    await t.pump();
    expect(find.text('Código não encontrado'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('5 errados → "Muitas tentativas. Tente de novo em 2 minutos."', (t) async {
    await open(t);
    for (var i = 0; i < 5; i++) {
      await type(t, '999$i');
    }
    expect(find.text('Muitas tentativas. Tente de novo em 2 minutos.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('certo → "Você é Maria S.?"; Não volta ao teclado sem gravar', (t) async {
    await open(t);
    await type(t, '1234');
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
    await type(t, '1234');
    await t.tap(find.text('Sim'));
    await t.pump();
    expect(cam.onFrame, isNotNull, reason: 'câmera aberta para a foto');
    expect(find.text(cameraOpeningText), findsOneWidget, reason: 'a contagem só começa quando a câmera entrega o primeiro quadro');
    await cam.feed(t, [noFace(0), noFace(100)]);
    expect(find.text('Olhe para a câmera — 3'), findsOneWidget);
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

  /// Do teclado até a gravação depois da foto, com rosto no quadro.
  Future<void> punchWithPhoto(WidgetTester t) async {
    await type(t, '1234');
    await t.tap(find.text('Sim'));
    await t.pump();
    await cam.feed(t, [withFace(0), withFace(100)]);
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    await t.pump();
  }

  testWidgets('depois da foto: tela grande de "Ponto registrado!" com nome, hora e a foto para o RH; volta sozinha ao teclado', (t) async {
    await open(t);
    await punchWithPhoto(t);
    expect(find.byKey(const ValueKey('code-result-ok')), findsOneWidget);
    expect(find.text(codeRegisteredTitle), findsOneWidget);
    expect(find.text('Maria S. — 08:02'), findsOneWidget);
    expect(find.text(codePhotoSavedText), findsOneWidget);
    expect(find.byKey(const ValueKey('digit-1')), findsNothing, reason: 'o resultado ocupa o lugar do teclado');
    await t.pump(const Duration(seconds: 4));
    expect(find.text(codeRegisteredTitle), findsOneWidget, reason: 'fica na tela tempo suficiente para ler');
    await t.pump(const Duration(seconds: 2));
    expect(find.text(codeRegisteredTitle), findsNothing);
    expect(find.byKey(const ValueKey('digit-1')), findsOneWidget, reason: 'pronto para a próxima pessoa');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('câmera demora a abrir: espera o primeiro quadro e a primeira foto dá certo (sem "tente de novo")', (t) async {
    await open(t);
    await type(t, '1234');
    await t.tap(find.text('Sim'));
    await t.pump();
    // Câmera abrindo por 4 s: antes, a contagem de 3 s já tinha acabado e a foto falhava.
    await t.pump(const Duration(seconds: 4));
    expect(find.text(cameraOpeningText), findsOneWidget);
    expect(find.text(noFaceText), findsNothing);
    await cam.feed(t, [withFace(0), withFace(100)]);
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    await t.pump();
    expect(find.text(noFaceText), findsNothing);
    expect(find.text(codeRegisteredTitle), findsOneWidget);
    expect(codes.punched, hasLength(1));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('câmera não abre em 10 s → "Tentar de novo" (não fica preso em "Abrindo a câmera…")', (t) async {
    await open(t);
    await type(t, '1234');
    await t.tap(find.text('Sim'));
    await t.pump();
    await t.pump(const Duration(seconds: 10));
    await t.pump();
    expect(find.text(noFaceText), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
    expect(codes.punched, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('"Concluir" volta ao teclado na hora', (t) async {
    await open(t);
    await punchWithPhoto(t);
    await t.tap(find.text('Concluir'));
    await t.pump();
    expect(find.text(codeRegisteredTitle), findsNothing);
    expect(find.byKey(const ValueKey('digit-1')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('ponto não gravado depois da foto → tela vermelha "O ponto NÃO foi registrado"', (t) async {
    await open(t);
    codes.punchResult = const PunchNotRecorded(PunchRefused(PunchRefusal.invalidEvidence));
    await punchWithPhoto(t);
    expect(find.byKey(const ValueKey('code-result-fail')), findsOneWidget);
    expect(find.text(codeNotRecordedTitle), findsOneWidget);
    expect(find.text('Se continuar, procure o RH.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('tela de resultado cabe em 16:9 de 1280×720, sem rolar', (t) async {
    await open(t);
    t.view.physicalSize = const Size(1280, 720);
    await t.pump();
    await punchWithPhoto(t);
    expect(find.text('Concluir').hitTestable(), findsOneWidget);
    expect(t.getRect(find.text('Concluir')).bottom, lessThanOrEqualTo(720));
    expect(t.takeException(), isNull, reason: 'sem estouro de layout');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('sem reconhecimento facial disponível: confirma o nome, mas não tira a foto', (t) async {
    cam = FakeCamera();
    codes = FakeCodes();
    await pump(
      t,
      PunchScreen(
        state: ready,
        rosterCount: 3,
        engine: FaceEngineStatus.failed,
        camera: cam.build,
        embed: (_, _) async => syntheticVector(1),
        recognize: (_) async => const NotRecognized(),
        now: () => at,
        code: codes.actions,
      ),
    );
    await type(t, '1234');
    expect(find.text('Você é Maria S.?'), findsOneWidget);
    expect(find.text('Sim'), findsNothing);
    expect(find.textContaining(captureUnavailableText, findRichText: true), findsOneWidget);
    expect(cam.onFrame, isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('pessoa já registrada há menos de 5 min → mostra o último, sem câmera', (t) async {
    await open(t);
    codes.recent = AlreadyRegistered('Maria S.', at);
    await type(t, '1234');
    await t.pump();
    expect(find.text('Ponto já registrado — Maria S. — 08:02'), findsOneWidget);
    expect(find.text(alreadyRegisteredText(at)), findsOneWidget, reason: 'o aviso aparece também no teclado, onde a pessoa está olhando');
    expect(find.byKey(const ValueKey('digit-1')), findsOneWidget);
    expect(codes.punched, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('conferindo (buscando o roster): mostra "Conferindo o código…" e o ✓ espera; depois segue', (t) async {
    await open(t);
    codes.pending = Completer<CodeLookup>();
    await type(t, '1234');
    expect(find.text(codeCheckingText), findsOneWidget);
    for (final d in '1234'.split('')) {
      await t.tap(find.byKey(ValueKey('digit-$d')));
    }
    await t.pump();
    expect(t.widget<OutlinedButton>(find.byKey(const ValueKey('confirm'))).onPressed, isNull, reason: 'não confere duas vezes ao mesmo tempo');
    codes.pending!.complete(const CodeFound(maria));
    await t.pump();
    await t.pump();
    expect(find.text('Você é Maria S.?'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a conferência quebra → aviso no teclado, nunca limpa calado', (t) async {
    await open(t);
    codes.fail = true;
    await type(t, '1234');
    await t.pump();
    expect(find.text(codeCheckFailedText), findsOneWidget);
    expect(find.byKey(const ValueKey('digit-1')), findsOneWidget);
    codes.fail = false;
    await type(t, '1234');
    await t.pump();
    expect(find.text('Você é Maria S.?'), findsOneWidget, reason: 'o teclado continua funcionando');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('parado no teclado ou no "Você é?" por 30 s → volta ao teclado limpo, sem gravar e sem abrir o rosto', (t) async {
    await open(t);
    await type(t, '12');
    await t.pump(const Duration(seconds: 29));
    expect(find.byKey(const ValueKey('digit-1')), findsOneWidget, reason: 'ainda dentro do prazo');
    await type(t, '3456');
    expect(find.text('Você é Maria S.?'), findsOneWidget);
    await t.pump(const Duration(seconds: 31));
    await t.pump();
    expect(find.text('Você é Maria S.?'), findsNothing);
    expect(find.byKey(const ValueKey('digit-1')), findsOneWidget, reason: 'teclado limpo, não o rosto');
    expect(find.text('Insira seu código'), findsOneWidget);
    expect(cam.onFrame, isNull);
    expect(codes.punched, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('travado: o teclado abre já mostrando a trava e as teclas não respondem', (t) async {
    await open(t);
    for (var i = 0; i < 5; i++) {
      await type(t, '999$i');
    }
    expect(find.text('Muitas tentativas. Tente de novo em 2 minutos.'), findsOneWidget);
    final key = t.widget<OutlinedButton>(find.byKey(const ValueKey('digit-1')));
    expect(key.onPressed, isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('o teclado cabe na tela de 1280×800 sem rolar, com ✓ e ✕ à vista', (t) async {
    await open(t);
    for (final f in [find.byKey(const ValueKey('digit-0')), find.byKey(const ValueKey('digit-1')), find.byKey(const ValueKey('confirm')), find.byKey(const ValueKey('erase'))]) {
      final r = t.getRect(f);
      expect(r.top, greaterThanOrEqualTo(0));
      expect(r.bottom, lessThanOrEqualTo(800), reason: 'cabe na tela de 1280×800');
    }
    expect(find.text('Bater com código'), findsNothing, reason: 'o botão antigo saiu: o código é a forma principal');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('teclado inteiro, sem rolagem, em tela 16:9 de 1280×720', (t) async {
    await open(t);
    t.view.physicalSize = const Size(1280, 720);
    await t.pump();
    expect(find.descendant(of: find.byType(CodeFlow), matching: find.byType(Scrollable)), findsNothing, reason: 'o teclado não rola');
    for (final f in [find.byKey(const ValueKey('digit-1')), find.byKey(const ValueKey('digit-0')), find.byKey(const ValueKey('confirm')), find.byKey(const ValueKey('erase'))]) {
      expect(f.hitTestable(), findsOneWidget);
      expect(t.getRect(f).bottom, lessThanOrEqualTo(720));
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('sem rosto cadastrado no tablet: o teclado do código continua lá', (t) async {
    await open(t, rosterCount: 0);
    expect(find.byKey(const ValueKey('digit-1')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('terminal sem reconhecimento facial (navegador): só o código, sem a opção de rosto', (t) async {
    cam = FakeCamera();
    codes = FakeCodes();
    await pump(
      t,
      PunchScreen(
        state: ready,
        rosterCount: 3,
        engine: FaceEngineStatus.ready,
        camera: cam.build,
        embed: (_, _) async => throw StateError('sem reconhecimento não compara rosto'),
        recognize: (_) async => throw StateError('sem reconhecimento não compara rosto'),
        now: () => at,
        code: codes.actions,
        faceRecognition: false,
      ),
    );
    await t.pump();
    expect(find.text('Insira seu código'), findsOneWidget);
    expect(find.byKey(const ValueKey('digit-1')), findsOneWidget);
    expect(find.text('Código'), findsOneWidget, reason: 'o código continua listado');
    expect(find.text('Reconhecimento facial'), findsNothing);
    expect(find.text('Olhe para a câmera'), findsNothing);
    expect(find.text('Indisponível neste tablet'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
