import 'package:flutter/material.dart';

import '../../features/activation/application/terminal_state.dart';
import '../../features/report/application/ports/terminal_report.dart';
import '../composition_root.dart' show appVersion;
import '../face_terminal.dart';
import '../terminal_controller.dart';
import 'activation_screen.dart';
import 'face_camera.dart';
import 'punch_screen.dart';
import 'settings_screen.dart';
import 'status_screen.dart';
import 'theme.dart';
import 'widgets.dart';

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
  const TerminalHome({super.key, required this.controller, required this.face, required this.report});
  final TerminalController controller;
  final FaceTerminal face;
  final TerminalReport report;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final s = controller.state;
          final Widget screen = switch (s) {
            NeedsActivation() || Activating() || ActivationFailed() => ActivationScreen(key: const ValueKey('activation'), state: s, onActivate: controller.activate),
            Ready() => ReadyHome(key: const ValueKey('ready'), state: s, face: face, controller: controller, report: report),
            Blocked() || Maintenance() => BlockedScreen(key: ValueKey(s is Blocked ? 'blocked-${s.reason.name}' : 'maintenance'), state: s),
          };
          // Depois da ativação, as telas mostram a empresa do terminal (nome e logo).
          final profile = switch (s) {
            Ready(:final profile) => profile,
            Blocked(:final profile) => profile,
            _ => null,
          };
          return CompanyBrand(
            name: profile?.companyName ?? '',
            logo: profile?.logo,
            child: AnimatedSwitcher(duration: TerminalMotion.of(context, TerminalMotion.base), child: screen),
          );
        },
      );
}

/// Terminal ativo: tela de ponto. O rosto não é cadastrado no tablet: o RH
/// envia a foto no portal, o servidor gera o template e ele chega pelo roster.
/// A câmera fica numa GlobalKey: reconstruir a tela não abre uma segunda câmera.
class ReadyHome extends StatefulWidget {
  const ReadyHome({super.key, required this.state, required this.face, required this.controller, required this.report});
  final Ready state;
  final FaceTerminal face;
  final TerminalController controller;
  final TerminalReport report;

  @override
  State<ReadyHome> createState() => _ReadyHomeState();
}

class _ReadyHomeState extends State<ReadyHome> {
  final _cameraKey = GlobalKey();

  Widget _camera(FrameHandler onFrame) => FaceCamera(key: _cameraKey, engine: widget.face.engine, onFrame: onFrame);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.face,
        builder: (context, _) {
          final f = widget.face;
          return PunchScreen(
            state: widget.state,
            rosterCount: f.rosterCount,
            engine: f.status,
            camera: _camera,
            embed: f.embed,
            recognize: f.recognize,
            code: f.codeActions,
            onSettings: _openSettings,
          );
        },
      );

  void _openSettings() {
    final c = widget.controller;
    final f = widget.face;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SettingsScreen(
        readState: () => c.state,
        rosterCount: () => f.rosterCount,
        loadCounts: c.queueCounts,
        report: widget.report,
        deviceId: c.deviceId,
        deviceModel: c.deviceModel,
        sync: () async {
          await c.syncNow();
          await f.syncNow();
        },
        refresh: Listenable.merge([c, f]),
        appVersion: appVersion,
      ),
    ));
  }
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
