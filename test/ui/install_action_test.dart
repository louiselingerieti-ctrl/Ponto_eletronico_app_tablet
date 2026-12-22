import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/face_flow.dart';
import 'package:ponto_terminal/app/ui/install_app.dart';
import 'package:ponto_terminal/app/ui/punch_screen.dart';
import 'package:ponto_terminal/features/face/application/use_cases/recognize_and_punch.dart';

import '../support/face_fixtures.dart';
import 'face_screens_test.dart' show FakeCamera, at, pump, ready;

void main() {
  Future<void> show(WidgetTester t, {VoidCallback? onInstall, Size size = const Size(1280, 800)}) async {
    await pump(
      t,
      PunchScreen(
        state: ready,
        rosterCount: 1,
        engine: FaceEngineStatus.ready,
        camera: FakeCamera().build,
        embed: (_, _) async => syntheticVector(1),
        recognize: (_) async => const NotRecognized(),
        now: () => at,
        onSettings: () {},
        onInstall: onInstall,
      ),
    );
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    await t.pump();
  }

  testWidgets('dá para instalar → botão "Instalar app" na faixa do topo', (t) async {
    var taps = 0;
    await show(t, onInstall: () => taps++);
    await t.tap(find.text('Instalar app'));
    expect(taps, 1);
  });

  testWidgets('sem espaço para o texto → só o ícone, sem estourar', (t) async {
    var taps = 0;
    for (final width in [840.0, 1000.0]) {
      await show(t, onInstall: () => taps++, size: Size(width, 700));
      expect(find.text('Instalar app'), findsNothing);
      await t.tap(find.byIcon(Icons.download));
    }
    expect(taps, 2);
  });

  testWidgets('janela estreita → sem botão', (t) async {
    await show(t, onInstall: () {}, size: const Size(600, 700));
    expect(find.byIcon(Icons.download), findsNothing);
  });

  testWidgets('sem instalação disponível → sem botão', (t) async {
    await show(t);
    expect(find.byIcon(Icons.download), findsNothing);
  });

  test('no Android (APK) não existe instalação', () => expect(createInstallApp(), isNull));
}
