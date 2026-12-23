import 'package:flutter/material.dart';

import '../../features/activation/application/terminal_state.dart';
import '../../features/report/application/ports/terminal_report.dart';
import '../../features/update/application/app_updater.dart';
import '../app_updates.dart';
import '../composition_root.dart' show appVersion;
import '../face_terminal.dart';
import '../terminal_controller.dart';
import 'activation_screen.dart';
import 'face_camera.dart';
import 'face_camera_factory.dart';
import 'install_app.dart';
import 'photo_light.dart';
import 'punch_screen.dart';
import 'settings_pin_gate.dart';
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
  const TerminalHome({super.key, required this.controller, required this.face, required this.report, this.updates});
  final TerminalController controller;
  final FaceTerminal face;
  final TerminalReport report;
  final AppUpdates? updates;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final s = controller.state;
          final Widget screen = switch (s) {
            NeedsActivation() || Activating() || ActivationFailed() => ActivationScreen(key: const ValueKey('activation'), state: s, onActivate: controller.activate),
            Ready() => ReadyHome(key: const ValueKey('ready'), state: s, face: face, controller: controller, report: report, updates: updates),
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
  const ReadyHome({super.key, required this.state, required this.face, required this.controller, required this.report, this.updates});
  final Ready state;
  final FaceTerminal face;
  final TerminalController controller;
  final TerminalReport report;
  final AppUpdates? updates;

  @override
  State<ReadyHome> createState() => _ReadyHomeState();
}

class _ReadyHomeState extends State<ReadyHome> {
  final _cameraKey = GlobalKey();
  final _install = createInstallApp();

  @override
  void initState() {
    super.initState();
    // O app instalado e esta aba não rodam juntos (uma janela só por terminal).
    _install?.onInstalled = () {
      if (mounted) _say('App instalado. Daqui em diante, abra pelo ícone e deixe só uma janela do terminal aberta.');
    };
  }

  @override
  void dispose() {
    _install?.onInstalled = null;
    super.dispose();
  }

  Widget _camera(FrameHandler onFrame) => buildFaceCamera(key: _cameraKey, engine: widget.face.engine, onFrame: onFrame, light: photoLight);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([widget.face, if (widget.updates != null) widget.updates!, if (_install != null) _install.available]),
        builder: (context, _) {
          final f = widget.face;
          return PunchScreen(
            updateReady: widget.updates?.readyVersion,
            onUpdate: widget.updates == null ? null : _installUpdate,
            onInstall: (_install?.available.value ?? false) ? _install!.prompt : null,
            state: widget.state,
            rosterCount: f.rosterCount,
            engine: f.status,
            camera: _camera,
            embed: f.embed,
            recognize: f.recognize,
            code: f.codeActions,
            onSettings: _openSettings,
            faceRecognition: f.recognition,
          );
        },
      );

  /// PIN da empresa (definido no portal) antes das Configurações e do "Atualizar".
  Future<bool> _askPin(String purpose) {
    final s = widget.controller.state;
    return askSettingsPin(
      context,
      pin: s is Ready ? s.profile.settingsPin : null,
      purpose: purpose,
      onEvent: (code, detail) => widget.face.logEvent(code, detail: detail),
    );
  }

  var _asking = false;

  Future<void> _openSettings() async {
    if (_asking) return;
    _asking = true;
    try {
      if (!await _askPin('as Configurações') || !mounted) return;
    } finally {
      _asking = false;
    }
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
        photoLight: photoLight,
        updateLabel: widget.updates == null ? null : () => widget.updates!.label,
      ),
    ));
  }

  /// "Atualizar": abre o instalador; sem a permissão do Android, explica e
  /// leva à tela onde ela é ligada (uma vez por tablet).
  var _installing = false;

  Future<void> _installUpdate() async {
    if (_installing) return; // toque duplo não abre duas telas "Instalar?"
    _installing = true;
    try {
      if (!await _askPin('a atualização') || !mounted) return;
      await _runInstall();
    } finally {
      _installing = false;
    }
  }

  void _say(String text) => ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 8)));

  Future<void> _runInstall() async {
    final u = widget.updates!;
    final outcome = await u.install();
    if (!mounted) return;
    if (outcome == InstallOutcome.failed) {
      _say('Não foi possível abrir a instalação. Tente de novo; se continuar, avise o RH.');
      return;
    }
    if (outcome != InstallOutcome.needsPermission) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Permitir a atualização'),
        content: const Text(
          'Para instalar a versão nova, o Android precisa permitir que o "Terminal de ponto" instale atualizações.\n\n'
          'Toque em "Abrir configurações", ligue a opção "Permitir desta fonte", volte e toque em "Atualizar" de novo. '
          'Isso só é pedido uma vez neste tablet.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Agora não')),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              if (!await u.openPermissionSettings() && mounted) {
                _say('Abra as Configurações do Android › Apps › Terminal de ponto › "Instalar apps desconhecidos" e permita.');
              }
            },
            child: const Text('Abrir configurações'),
          ),
        ],
      ),
    );
  }
}

/// Tela de manutenção antes de existir sessão (armazenamento não abriu).
class MaintenanceHome extends StatelessWidget {
  const MaintenanceHome({super.key, required this.code});
  final String code;

  @override
  Widget build(BuildContext context) => BlockedScreen(state: Maintenance(code));
}

/// Primeiro quadro, enquanto o armazenamento cifrado abre. No navegador recebe
/// [message], igual ao aviso do web/index.html; no Android fica vazio.
class BootingHome extends StatelessWidget {
  const BootingHome({super.key, this.message});
  final String? message;

  @override
  Widget build(BuildContext context) {
    final text = message;
    if (text == null) return const Center(child: SizedBox.shrink());
    return Center(child: Text(text, style: tText(20, weight: 600, color: TerminalColors.of(context).sub)));
  }
}
