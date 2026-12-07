import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/face_flow.dart';
import 'package:ponto_terminal/app/ui/punch_screen.dart';
import 'package:ponto_terminal/features/face/application/use_cases/recognize_and_punch.dart';

import '../support/face_fixtures.dart';
import 'face_screens_test.dart' show FakeCamera, at, pump, ready;

void main() {
  Future<void> show(WidgetTester t, {String? update, void Function()? onUpdate}) async {
    final cam = FakeCamera();
    await pump(
      t,
      PunchScreen(
        state: ready,
        rosterCount: 1,
        engine: FaceEngineStatus.ready,
        camera: cam.build,
        embed: (_, _) async => syntheticVector(1),
        recognize: (_) async => const NotRecognized(),
        now: () => at,
        updateReady: update,
        onUpdate: onUpdate,
      ),
    );
    await t.pump();
  }

  testWidgets('atualização pronta → botão "Atualizar" na faixa do topo', (t) async {
    var taps = 0;
    await show(t, update: '0.5.4', onUpdate: () => taps++);
    expect(find.text('Atualizar'), findsOneWidget);
    expect(find.bySemanticsLabel('Instalar a versão 0.5.4'), findsOneWidget);
    await t.tap(find.text('Atualizar'));
    expect(taps, 1);
  });

  testWidgets('sem atualização → sem botão', (t) async {
    await show(t);
    expect(find.text('Atualizar'), findsNothing);
  });
}
