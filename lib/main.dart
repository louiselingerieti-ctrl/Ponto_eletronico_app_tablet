import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/composition_root.dart';
import 'app/terminal_controller.dart';
import 'app/ui/terminal_app.dart';

/// Ordem: abrir o armazenamento cifrado (bootTerminal) → restaurar o estado do
/// terminal → sincronizar com o servidor. Falha ao abrir o armazenamento vira
/// tela de manutenção; nada é apagado nem recriado em silêncio.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Terminal fixo: tablet deitado, sem barras do sistema sobre o conteúdo.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  runApp(const TerminalApp(home: BootingHome()));

  final BootResult boot;
  try {
    boot = await bootTerminal();
  } catch (e) {
    runApp(TerminalApp(home: MaintenanceHome(code: 'BOOT_${e.runtimeType}')));
    return;
  }
  switch (boot) {
    case BootBlocked(:final reason):
      runApp(TerminalApp(home: MaintenanceHome(code: reason)));
    case Booted(:final services):
      final controller = TerminalController(services.session);
      runApp(TerminalApp(home: TerminalHome(controller: controller)));
      await controller.start();
  }
}
