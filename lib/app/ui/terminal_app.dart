import 'package:flutter/material.dart';

import '../../features/activation/application/terminal_state.dart';
import '../face_terminal.dart';
import '../terminal_controller.dart';
import 'activation_screen.dart';
import 'enroll_screen.dart';
import 'face_camera.dart';
import 'punch_screen.dart';
import 'status_screen.dart';
import 'theme.dart';

/// Interface pública do terminal. Não há menu nem rota administrativa: tudo se
/// administra pelo portal. Tema segue o do sistema (claro/escuro).
class TerminalApp extends StatelessWidget {
  const TerminalApp({super.key, required this.home});
  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Terminal de ponto',
        debugShowCheckedModeBanner: false,
        theme: terminalTheme(Brightness.light),
        darkTheme: terminalTheme(Brightness.dark),
        home: Scaffold(body: home),
      );
}

class TerminalHome extends StatelessWidget {
  const TerminalHome({super.key, required this.controller, required this.face});
  final TerminalController controller;
  final FaceTerminal face;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final s = controller.state;
          final Widget screen = switch (s) {
            NeedsActivation() || Activating() || ActivationFailed() => ActivationScreen(key: const ValueKey('activation'), state: s, onActivate: controller.activate),
            Ready() => ReadyHome(key: const ValueKey('ready'), state: s, face: face),
            Blocked() || Maintenance() => BlockedScreen(key: ValueKey(s is Blocked ? 'blocked-${s.reason.name}' : 'maintenance'), state: s),
          };
          return AnimatedSwitcher(duration: TerminalMotion.of(context, TerminalMotion.base), child: screen);
        },
      );
}

/// Terminal ativo: tela de ponto ou cadastro de rosto. As duas usam a MESMA
/// câmera (GlobalKey): trocar de tela não abre uma segunda câmera.
class ReadyHome extends StatefulWidget {
  const ReadyHome({super.key, required this.state, required this.face});
  final Ready state;
  final FaceTerminal face;

  @override
  State<ReadyHome> createState() => _ReadyHomeState();
}

class _ReadyHomeState extends State<ReadyHome> {
  final _cameraKey = GlobalKey();
  var _enrolling = false;

  Widget _camera(FrameHandler onFrame) => FaceCamera(key: _cameraKey, engine: widget.face.engine, onFrame: onFrame);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.face,
        builder: (context, _) {
          final f = widget.face;
          if (_enrolling) {
            return EnrollScreen(
              camera: _camera,
              embed: f.embed,
              claim: f.claim,
              complete: f.complete,
              onClose: () => setState(() => _enrolling = false),
            );
          }
          return PunchScreen(
            state: widget.state,
            rosterCount: f.rosterCount,
            engine: f.status,
            camera: _camera,
            embed: f.embed,
            recognize: f.recognize,
            onEnroll: () => setState(() => _enrolling = true),
          );
        },
      );
}

/// Tela de manutenção antes de existir sessão (armazenamento não abriu).
class MaintenanceHome extends StatelessWidget {
  const MaintenanceHome({super.key, required this.code});
  final String code;

  @override
  Widget build(BuildContext context) => BlockedScreen(state: Maintenance(code));
}

/// Primeiro quadro, enquanto o armazenamento cifrado abre.
class BootingHome extends StatelessWidget {
  const BootingHome({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: SizedBox.shrink());
}
