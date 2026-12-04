import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/theme.dart';
import 'package:ponto_terminal/app/ui/widgets.dart';

/// Topo do terminal com a marca da empresa (recebida depois da ativação) ou a padrão.
void main() {
  Future<void> pump(WidgetTester t, Widget child) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: terminalTheme(Brightness.light), home: Scaffold(body: child)));
  }

  testWidgets('sem empresa recebida: marca padrão', (t) async {
    await pump(t, const TopBar());
    expect(find.text(Brand.defaultName), findsOneWidget);
    expect(find.byType(CompanyLogoMark), findsNothing);
  });

  testWidgets('com empresa: nome dela e a logo no lugar da marca padrão', (t) async {
    // PNG 1×1 válido
    final png = Uint8List.fromList(const [
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0xDA, 0x63, 0x64, 0xF8, 0xCF, 0x50,
      0x0F, 0x00, 0x03, 0x86, 0x01, 0x80, 0x5A, 0x34, 0x7D, 0x6B, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
    ]);
    await pump(t, CompanyBrand(name: 'Loja A1', logo: png, child: const TopBar()));
    expect(find.text('Loja A1'), findsOneWidget);
    expect(find.text(Brand.defaultName), findsNothing);
    expect(find.byType(CompanyLogoMark), findsOneWidget);
    expect(find.byType(BrandMark), findsNothing);
  });

  testWidgets('nome longo não estoura o topo; logo inválida volta para a marca padrão', (t) async {
    await pump(t, CompanyBrand(name: 'Empresa com um nome fantasia muito, muito comprido mesmo Ltda', logo: Uint8List.fromList([1, 2, 3]), child: const TopBar()));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.byType(BrandMark), findsOneWidget, reason: 'imagem que não abre mostra a marca padrão');
  });
}
