import 'package:face_engine/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/enroll_screen.dart';
import 'package:ponto_terminal/app/ui/face_camera.dart';
import 'package:ponto_terminal/app/ui/face_flow.dart';
import 'package:ponto_terminal/app/ui/punch_screen.dart';
import 'package:ponto_terminal/app/ui/theme.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_profile_store.dart';
import 'package:ponto_terminal/features/activation/application/terminal_state.dart';
import 'package:ponto_terminal/features/face/application/ports/face_api.dart';
import 'package:ponto_terminal/features/face/application/use_cases/enroll_face.dart';
import 'package:ponto_terminal/features/face/application/use_cases/recognize_and_punch.dart';

import '../support/face_fixtures.dart';

Future<void> pump(WidgetTester t, Widget child) async {
  t.view.physicalSize = const Size(1280, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(theme: terminalTheme(Brightness.light), home: Scaffold(body: child)));
}

final at = DateTime(2026, 12, 1, 8, 2);
final ready = Ready(profile: DeviceProfile(name: 'Tablet da recepção', establishmentName: 'Loja Centro', lastContactAt: at), online: true, pendingCount: 0, clockQuality: 'TRUSTED');

/// "Câmera" do teste: guarda o handler para o teste entregar quadros sintéticos.
class FakeCamera {
  FrameHandler? onFrame;
  Widget build(FrameHandler h) {
    onFrame = h;
    return const SizedBox.expand();
  }

  Future<void> feed(WidgetTester t, List<AnalyzedFrame> frames) async {
    for (final f in frames) {
      await onFrame!(f);
      await t.pump();
    }
  }
}

void main() {
  testWidgets('sem roster: explica que ninguém foi cadastrado e oferece o cadastro', (t) async {
    var enroll = 0;
    await pump(
      t,
      PunchScreen(
        state: ready,
        rosterCount: 0,
        engine: FaceEngineStatus.ready,
        camera: (_) => throw StateError('sem roster não abre a câmera'),
        embed: (_, _) async => syntheticVector(1),
        recognize: (_) async => const NotRecognized(),
        onEnroll: () => enroll++,
        now: () => at,
      ),
    );
    expect(find.text('Ninguém foi cadastrado ainda'), findsOneWidget);
    await t.tap(find.text('Cadastrar rosto'));
    expect(enroll, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('virar o rosto → vetor → reconhece → "Ponto registrado — nome — HH:mm"', (t) async {
    final cam = FakeCamera();
    FaceVector? sent;
    await pump(
      t,
      PunchScreen(
        state: ready,
        rosterCount: 3,
        engine: FaceEngineStatus.ready,
        camera: cam.build,
        embed: (_, _) async => syntheticVector(9),
        recognize: (v) async {
          sent = v;
          return PunchRegistered('Maria S.', at);
        },
        onEnroll: () {},
        now: () => at,
      ),
    );
    await cam.feed(t, turnHeadFrames().take(6).toList());
    expect(find.text('Vire o rosto para um lado e volte'), findsOneWidget);
    expect(sent, isNull, reason: 'sem prova de vida não compara');
    await cam.feed(t, turnHeadFrames().skip(6).toList());
    expect(sent, isNotNull);
    expect(find.text('Ponto registrado — Maria S. — 08:02'), findsOneWidget);
    // Depois de alguns segundos a tela volta para a próxima pessoa.
    await t.pump(const Duration(seconds: 5));
    expect(find.text('Ponto registrado — Maria S. — 08:02'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('não reconhecido: mensagem do contrato', (t) async {
    await pump(
      t,
      PunchScreen(
        state: ready,
        rosterCount: 3,
        engine: FaceEngineStatus.ready,
        camera: (_) => const SizedBox.expand(),
        embed: (_, _) async => syntheticVector(1),
        recognize: (_) async => const NotRecognized(),
        onEnroll: () {},
        now: () => at,
        initialResult: const NotRecognized(),
      ),
    );
    expect(find.text('Não reconhecido. Tente de novo ou procure o RH.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('cadastro: código → nome → prova de vida + 5 amostras → envia a média', (t) async {
    final cam = FakeCamera();
    String? claimed;
    List<FaceVector>? samples;
    var closed = 0, n = 0;
    await pump(
      t,
      EnrollScreen(
        camera: cam.build,
        embed: (_, _) async => syntheticVector(100 + n++),
        claim: (code) async {
          claimed = code;
          return EnrollmentClaim(enrollmentId: 'e1', employmentLinkId: 'l1', personId: 'p1', companyId: 'c1', displayName: 'Maria S.', expiresAt: at.add(const Duration(minutes: 10)));
        },
        complete: (_, s) async => samples = s,
        onClose: () => closed++,
      ),
    );
    await t.enterText(find.byType(TextField), 'k7qm3xpa');
    await t.pump();
    expect(find.text('K7QM-3XPA'), findsOneWidget);
    await t.tap(find.text('Continuar'));
    await t.pump();
    expect(claimed, 'K7QM-3XPA');
    expect(find.text('Cadastro de Maria S.'), findsOneWidget);
    await t.tap(find.text('Começar'));
    await t.pump();

    await cam.feed(t, turnHeadFrames());
    expect(samples, isNull);
    await cam.feed(t, [for (var i = 1; i <= 5; i++) analyzed([frontalFace()], 900 + i * 400)]);
    await t.pump();
    expect(samples, hasLength(5));
    expect(find.textContaining('Rosto cadastrado — Maria S.', findRichText: true), findsOneWidget);
    await t.pump(const Duration(seconds: 7));
    expect(closed, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('cadastro: código inválido mostra a mensagem e não sai da tela', (t) async {
    await pump(
      t,
      EnrollScreen(
        camera: (_) => const SizedBox.expand(),
        embed: (_, _) async => syntheticVector(1),
        claim: (_) async => throw const EnrollmentFailure(EnrollmentError.invalidCode),
        complete: (_, _) async {},
        onClose: () {},
      ),
    );
    await t.enterText(find.byType(TextField), 'K7QM3XPA');
    await t.pump();
    await t.tap(find.text('Continuar'));
    await t.pump();
    expect(find.textContaining('Código inválido ou expirado'), findsOneWidget);
  });
}
