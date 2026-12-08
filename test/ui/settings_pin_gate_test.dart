import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/settings_pin_gate.dart';
import 'package:ponto_terminal/app/ui/theme.dart';
import 'package:ponto_terminal/features/activation/domain/settings_pin.dart';

/// PIN 480215 com poucas iterações (o teste não precisa do custo de verdade).
SettingsPin pin480215() {
  final salt = Uint8List.fromList(List.generate(16, (i) => i));
  return SettingsPin(iterations: 1000, salt: salt, hash: pbkdf2Sha256(utf8.encode('480215'), salt, 1000, 32), updatedAt: '');
}

void main() {
  late List<String> events;
  late PinAttempts attempts;
  bool? result;

  Future<void> open(WidgetTester t, SettingsPin? pin, {DateTime Function()? now}) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    events = [];
    result = null;
    await t.pumpWidget(MaterialApp(
      theme: terminalTheme(Brightness.light),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async => result = await askSettingsPin(
                context,
                pin: pin,
                purpose: 'as Configurações',
                attempts: attempts,
                onEvent: (code, detail) => events.add('$code:$detail'),
                now: now ?? DateTime.now,
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
  }

  /// Digita e espera a conferência (feita em outro isolate: tempo real).
  Future<void> type(WidgetTester t, String digits) async {
    for (final d in digits.split('')) {
      await t.tap(find.byKey(ValueKey('pin-digit-$d')));
      await t.pump();
    }
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    // Sem pumpAndSettle: travado, o relógio da trava redesenha a cada segundo.
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
  }

  String message(WidgetTester t) => t.widget<Text>(find.byKey(const ValueKey('pin-message'))).data!;

  setUp(() => attempts = PinAttempts());

  testWidgets('PIN certo abre e registra no log', (t) async {
    await open(t, pin480215());
    expect(find.text('PIN para abrir as Configurações'), findsOneWidget);
    await type(t, '480215');
    expect(result, isTrue);
    expect(events, ['SETTINGS_OPENED:as Configurações']);
    expect(find.byType(SettingsPinDialog), findsNothing);
  });

  testWidgets('PIN errado avisa quantas tentativas restam; 5 erros travam o teclado', (t) async {
    final t0 = DateTime(2026, 12, 8, 10);
    await open(t, pin480215(), now: () => t0);
    await type(t, '111111');
    expect(message(t), 'PIN errado. Restam 4 tentativas antes de travar.');
    expect(find.byType(SettingsPinDialog), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await type(t, '222222');
    }
    expect(message(t), 'Muitas tentativas erradas. Tente de novo em 1:00.');
    expect(events.last, 'SETTINGS_PIN_LOCKED:as Configurações');
    expect(events.where((e) => e.startsWith('SETTINGS_PIN_WRONG')), hasLength(4));
    // travado: os dígitos não respondem
    expect(t.widget<OutlinedButton>(find.byKey(const ValueKey('pin-digit-4'))).onPressed, isNull);
    await t.tap(find.byKey(const ValueKey('pin-close')));
    await t.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('sem PIN definido no portal: explica e não abre', (t) async {
    await open(t, null);
    expect(message(t), contains('O PIN ainda não foi definido'));
    expect(t.widget<OutlinedButton>(find.byKey(const ValueKey('pin-digit-1'))).onPressed, isNull);
    await t.tap(find.byKey(const ValueKey('pin-close')));
    await t.pumpAndSettle();
    expect(result, isFalse);
    expect(events, isEmpty);
  });
}
