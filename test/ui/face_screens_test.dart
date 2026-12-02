import 'package:face_engine/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/face_camera.dart';
import 'package:ponto_terminal/app/ui/face_flow.dart';
import 'package:ponto_terminal/app/ui/punch_screen.dart';
import 'package:ponto_terminal/app/ui/status_screen.dart' show hourMinute;
import 'package:ponto_terminal/app/ui/theme.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_profile_store.dart';
import 'package:ponto_terminal/features/activation/application/terminal_state.dart';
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
  testWidgets('sem roster: explica que ninguém tem rosto e que o RH cadastra pela foto no portal', (t) async {
    await pump(
      t,
      PunchScreen(
        state: ready,
        rosterCount: 0,
        engine: FaceEngineStatus.ready,
        camera: (_) => throw StateError('sem roster não abre a câmera'),
        embed: (_, _) async => syntheticVector(1),
        recognize: (_) async => const NotRecognized(),
        now: () => at,
      ),
    );
    expect(find.text('Ninguém tem rosto cadastrado ainda'), findsOneWidget);
    expect(find.textContaining('pela foto dele, no portal'), findsOneWidget);
    expect(find.text('Cadastrar rosto'), findsNothing, reason: 'o cadastro não é mais feito no tablet');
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
        now: () => at,
        initialResult: const NotRecognized(),
      ),
    );
    expect(find.text('Não reconhecido. Tente de novo ou procure o RH.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('mesma pessoa dentro de 5 min: "Ponto já registrado" e pede para aguardar', (t) async {
    await pump(
      t,
      PunchScreen(
        state: ready,
        rosterCount: 3,
        engine: FaceEngineStatus.ready,
        camera: (_) => const SizedBox.expand(),
        embed: (_, _) async => syntheticVector(1),
        recognize: (_) async => AlreadyRegistered('Maria S.', at),
        now: () => at,
        initialResult: AlreadyRegistered('Maria S.', at),
      ),
    );
    expect(find.text('Ponto já registrado — Maria S. — ${hourMinute(at)}'), findsOneWidget);
    expect(find.text('Aguarde alguns minutos para registrar de novo.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
