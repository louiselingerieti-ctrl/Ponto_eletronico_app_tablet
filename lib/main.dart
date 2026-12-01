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
  // Tablet (menor lado ≥ 600): terminal fixo, deitado. Celular: orientação
  // livre — travar deitado deixaria a tela sem altura.
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final shortestSide = view.physicalSize.shortestSide / view.devicePixelRatio;
  if (shortestSide >= 600) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  }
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
      runApp(TerminalApp(home: TerminalHome(controller: controller, face: services.face)));
      await services.face.start();
      await controller.start();
  }
}
