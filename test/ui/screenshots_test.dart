import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/activation_screen.dart';
import 'package:ponto_terminal/app/ui/status_screen.dart';
import 'package:ponto_terminal/app/ui/theme.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_profile_store.dart';
import 'package:ponto_terminal/features/activation/application/terminal_state.dart';

/// Capturas das telas em tamanhos de celular e tablet, com as fontes reais.
/// Só grava PNG com SCREENSHOTS_DIR definido; sempre falha se houver estouro
/// de layout (overflow), em qualquer tamanho.
///   SCREENSHOTS_DIR=build/screenshots flutter test test/ui/screenshots_test.dart
final _dir = Platform.environment['SCREENSHOTS_DIR'];

const sizes = {
  'celular-em-pe': Size(360, 780),
  'celular-deitado': Size(780, 360),
  'tablet-deitado': Size(1280, 800),
};

final at = DateTime(2026, 11, 30, 14, 32);
final profile = DeviceProfile(name: 'Tablet da recepção', establishmentName: 'Loja Centro', lastContactAt: at);

final screens = <String, Widget Function()>{
  'ativar': () => ActivationScreen(state: const NeedsActivation(), onActivate: (_) async {}),
  'erro-limite': () => ActivationScreen(state: const ActivationFailed(ActivationError.rateLimited, retryAfter: Duration(minutes: 7)), onActivate: (_) async {}),
  'ativando': () => ActivationScreen(state: const Activating(ActivationStep.verifyingCode), onActivate: (_) async {}),
  'pronto': () => StatusScreen(state: Ready(profile: profile, online: true, pendingCount: 0, clockQuality: 'TRUSTED'), now: () => at),
  'sem-conexao': () => StatusScreen(state: Ready(profile: profile, online: false, pendingCount: 3, clockQuality: 'UNCERTAIN'), now: () => at.add(const Duration(minutes: 30))),
  'revogado': () => BlockedScreen(state: Blocked(BlockedReason.revoked, profile)),
};

Future<void> _loadFonts() async {
  for (final (family, path) in [('PublicSans', 'assets/fonts/PublicSans-wght.ttf'), ('Lucide', 'assets/icons/lucide.ttf')]) {
    final bytes = File(path).readAsBytesSync();
    await (FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
  }
}

void main() {
  setUpAll(_loadFonts);

  for (final MapEntry(key: sizeName, value: size) in sizes.entries) {
    for (final MapEntry(key: screenName, value: build) in screens.entries) {
      testWidgets('$screenName · $sizeName sem estouro de layout', (t) async {
        t.view.physicalSize = size * 2;
        t.view.devicePixelRatio = 2;
        addTearDown(t.view.reset);
        final key = GlobalKey();
        await t.pumpWidget(RepaintBoundary(
          key: key,
          child: MaterialApp(debugShowCheckedModeBanner: false, theme: terminalTheme(Brightness.light), home: Scaffold(body: build())),
        ));
        await t.pump(const Duration(milliseconds: 300));
        if (_dir != null) {
          await t.runAsync(() async {
            final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
            final image = await boundary.toImage(pixelRatio: 1);
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            File('$_dir/$sizeName--$screenName.png')
              ..createSync(recursive: true)
              ..writeAsBytesSync(png!.buffer.asUint8List());
          });
        }
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
