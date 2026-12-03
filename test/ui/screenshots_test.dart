import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/activation_screen.dart';
import 'package:ponto_terminal/app/ui/code_flow.dart';
import 'package:ponto_terminal/app/ui/face_camera.dart';
import 'package:ponto_terminal/app/ui/face_flow.dart';
import 'package:ponto_terminal/app/ui/punch_screen.dart';
import 'package:ponto_terminal/app/ui/settings_screen.dart';
import 'package:ponto_terminal/features/report/application/ports/terminal_report.dart';
import 'package:ponto_terminal/features/sync/application/ports/sync_queue.dart';
import 'package:ponto_terminal/features/sync/domain/sync_state.dart';
import 'package:ponto_terminal/app/ui/status_screen.dart';
import 'package:ponto_terminal/app/ui/theme.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_profile_store.dart';
import 'package:ponto_terminal/features/activation/application/terminal_state.dart';
import 'package:ponto_terminal/features/face/application/use_cases/code_punch.dart';
import 'package:ponto_terminal/features/face/application/use_cases/recognize_and_punch.dart';

import '../support/face_fixtures.dart';
import 'fake_terminal_report.dart';

/// Capturas das telas em tamanhos de celular e tablet, com as fontes reais.
/// Só grava PNG com SCREENSHOTS_DIR definido; sempre falha se houver estouro
/// de layout (overflow), em qualquer tamanho.
///   SCREENSHOTS_DIR=build/screenshots flutter test test/ui/screenshots_test.dart
final _dir = Platform.environment['SCREENSHOTS_DIR'];

const sizes = {
  'celular-em-pe': Size(360, 780),
  'celular-deitado': Size(780, 360),
  'tablet-deitado': Size(1280, 800),
  'tablet-16-9': Size(1280, 720),
};

final at = DateTime(2026, 11, 30, 14, 32);
final profile = DeviceProfile(name: 'Tablet da recepção', establishmentName: 'Loja Centro', lastContactAt: at);

final screens = <String, Widget Function()>{
  'ativar': () => ActivationScreen(state: const NeedsActivation(), onActivate: (_) async {}),
  'erro-limite': () => ActivationScreen(state: const ActivationFailed(ActivationError.rateLimited, retryAfter: Duration(minutes: 7)), onActivate: (_) async {}),
  'ativando': () => ActivationScreen(state: const Activating(ActivationStep.verifyingCode), onActivate: (_) async {}),
  'configuracoes': () => SettingsScreen(
        readState: () => Ready(profile: profile, online: true, pendingCount: 2, clockQuality: 'TRUSTED'),
        rosterCount: () => 12,
        loadCounts: () async => const SyncCounts({SyncState.pending: 2, SyncState.acked: 118, SyncState.rejectedReview: 1}),
        report: FakeTerminalReport(
          general: const GeneralCounts(punches: 131, pendingPunches: 3, codes: 9),
          punchRows: [
            PunchRow(eventId: 'a', personId: 'p1', displayName: 'Maria Silva', occurredAt: DateTime(2026, 11, 30, 8, 2).toUtc(), state: SyncState.acked),
            PunchRow(eventId: 'b', personId: 'p2', displayName: 'João Souza', occurredAt: DateTime(2026, 11, 30, 8, 14).toUtc(), state: SyncState.pending),
            PunchRow(eventId: 'c', personId: 'p3', displayName: 'Ana Lima', occurredAt: DateTime(2026, 11, 30, 9, 47).toUtc(), state: SyncState.rejectedReview),
          ],
        ),
        deviceId: () async => 'dev-7f3a',
        deviceModel: 'Samsung Tab A9',
        sync: () async {},
        refresh: ChangeNotifier(),
        appVersion: '0.5.2+14',
        today: at,
      ),
  'ponto': () => punch(Ready(profile: profile, online: true, pendingCount: 0, clockQuality: 'TRUSTED')),
  'ponto-registrado': () => punch(Ready(profile: profile, online: true, pendingCount: 1, clockQuality: 'TRUSTED'), result: PunchRegistered('Maria S.', at)),
  'ponto-nao-reconhecido': () => punch(Ready(profile: profile, online: false, pendingCount: 3, clockQuality: 'UNCERTAIN'), result: const NotRecognized()),
  'ponto-codigo': () => punch(Ready(profile: profile, online: true, pendingCount: 0, clockQuality: 'TRUSTED'), code: _codes),
  'ponto-sem-rosto': () => punch(Ready(profile: profile, online: true, pendingCount: 0, clockQuality: 'TRUSTED'), roster: 0),
  'revogado': () => BlockedScreen(state: Blocked(BlockedReason.revoked, profile)),
};

Future<void> _loadFonts() async {
  for (final (family, path) in [('Manrope', 'assets/fonts/Manrope-wght.ttf'), ('Lucide', 'assets/icons/lucide.ttf')]) {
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

Widget _camera(FrameHandler _) => const ColoredBox(color: Color(0xFF0D0E0E));

Widget punch(Ready state, {RecognitionOutcome? result, int roster = 12, CodeActions? code}) => PunchScreen(
      state: state,
      rosterCount: roster,
      engine: FaceEngineStatus.ready,
      camera: _camera,
      embed: (_, _) async => syntheticVector(1),
      recognize: (_) async => const NotRecognized(),
      now: () => at,
      initialResult: result,
      onSettings: () {},
      code: code,
    );

/// Ponto por código: a tela abre no teclado (sem busca de cadastro, só para a captura).
CodeActions get _codes => CodeActions(
      lookup: (_) => const CodeNotFound(),
      alreadyRegistered: (_) async => null,
      punch: (_, _) async => const NotRecognized(),
      jpeg: (_) async => Uint8List(0),
    );
