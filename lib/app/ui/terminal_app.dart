import 'package:flutter/material.dart';

import '../../features/activation/application/terminal_state.dart';
import '../terminal_controller.dart';
import 'activation_screen.dart';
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
  const TerminalHome({super.key, required this.controller});
  final TerminalController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final s = controller.state;
          final Widget screen = switch (s) {
            NeedsActivation() || Activating() || ActivationFailed() => ActivationScreen(key: const ValueKey('activation'), state: s, onActivate: controller.activate),
            Ready() => StatusScreen(key: const ValueKey('status'), state: s),
            Blocked() || Maintenance() => BlockedScreen(key: ValueKey(s is Blocked ? 'blocked-${s.reason.name}' : 'maintenance'), state: s),
          };
          return AnimatedSwitcher(duration: TerminalMotion.of(context, TerminalMotion.base), child: screen);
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
