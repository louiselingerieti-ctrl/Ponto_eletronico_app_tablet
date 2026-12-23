import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/terminal_app.dart';

void main() {
  testWidgets('navegador: avisa que o terminal está abrindo', (t) async {
    await t.pumpWidget(const TerminalApp(home: BootingHome(message: 'Abrindo o terminal…')));
    expect(find.text('Abrindo o terminal…'), findsOneWidget);
  });

  testWidgets('Android: primeiro quadro continua vazio', (t) async {
    await t.pumpWidget(const TerminalApp(home: BootingHome()));
    expect(find.byType(Text), findsNothing);
  });
}
