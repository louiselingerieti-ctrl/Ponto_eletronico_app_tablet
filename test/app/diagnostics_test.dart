import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/diagnostics.dart';

void main() {
  final exit = LastExit(
    at: DateTime(2026, 12, 2, 9, 5),
    reason: 'CRASH',
    description: 'crash',
    pssKb: 512000,
    javaStack: '1764666300000\npool-3-thread-1\njava.lang.OutOfMemoryError: Failed to allocate\n\tat br.com.ponto.face_engine.FaceEnginePlugin.embed(FaceEnginePlugin.kt:190)\n',
  );

  test('crash nativo: mostra a etapa do motor (sem a hora) e as linhas do relatório', () {
    final native = LastExit(
      at: DateTime(2026, 12, 2, 9, 5),
      reason: 'CRASH_NATIVE',
      status: 6,
      engineStep: '1764666300000 embed em andamento',
      nativeTrace: 'Abort message: something\nlibonnxruntime.so',
    );
    expect(native.summary, contains('Motivo: CRASH_NATIVE (status 6)'));
    expect(native.summary, contains('Etapa do motor facial: embed em andamento'));
    expect(native.summary, isNot(contains('1764666300000')));
    expect(native.summary, contains('libonnxruntime.so'));
  });

  test('resumo traz motivo, detalhe, memória e o começo da pilha', () {
    expect(exit.summary, contains('Motivo: CRASH'));
    expect(exit.summary, contains('Memória em uso: 500 MB'));
    expect(exit.summary, contains('java.lang.OutOfMemoryError'));
    expect(exit.summary, contains('FaceEnginePlugin.embed'));
    // As duas primeiras linhas do arquivo (hora e thread) não poluem o aviso.
    expect(exit.summary, isNot(contains('1764666300000')));
  });

  testWidgets('aviso cobre a tela até tocar em Entendi', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var dismissed = false;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: LastExitNotice(exit: exit, onDismiss: () => dismissed = true, child: const Text('tela do ponto')))));
    expect(find.textContaining('O app fechou sozinho em 02/12 09:05'), findsOneWidget);
    await tester.ensureVisible(find.text('Entendi'));
    await tester.tap(find.text('Entendi'));
    await tester.pump();
    expect(dismissed, isTrue);
    expect(find.textContaining('O app fechou sozinho'), findsNothing);
    expect(find.text('tela do ponto'), findsOneWidget);
  });
}
