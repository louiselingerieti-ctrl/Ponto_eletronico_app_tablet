import 'package:flutter/material.dart';

import 'app/composition_root.dart';

/// Fase 1: sem telas de atendimento. Esta tela técnica só mostra o resultado da
/// inicialização; a interface pública depende de protótipo aprovado (Fase 3).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _BootStatusApp());
}

class _BootStatusApp extends StatelessWidget {
  const _BootStatusApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: FutureBuilder<BootResult>(
            future: bootTerminal(),
            builder: (context, snap) {
              if (snap.hasError) return const Text('Manutenção necessária');
              final r = snap.data;
              return switch (r) {
                null => const Text('Inicializando…'),
                BootBlocked() => const Text('Manutenção necessária'),
                Booted(:final readiness) => Text(readiness.canCapture
                    ? 'Pronto (${readiness.pendingCount} pendentes de envio)'
                    : 'Terminal não provisionado ou bloqueado'),
              };
            },
          ),
        ),
      ),
    );
  }
}
