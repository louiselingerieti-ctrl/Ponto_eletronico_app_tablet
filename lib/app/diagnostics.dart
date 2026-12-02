import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Último fechamento anormal do app, como o Android registrou (Android 11+).
/// Existe porque o terminal não tem acesso ao logcat: depois de fechar, o app
/// mostra o motivo na tela para alguém fotografar e repassar.
/// Nada de imagem, rosto ou dado de pessoa: só o motivo e a pilha do erro.
class LastExit {
  const LastExit({required this.at, required this.reason, this.description, this.status, this.pssKb, this.javaStack, this.engineStep, this.nativeTrace});

  final DateTime at;

  /// CRASH (erro Java/Kotlin), CRASH_NATIVE (motor nativo), ANR, LOW_MEMORY...
  final String reason;
  final String? description;
  final int? status;
  final int? pssKb;
  final String? javaStack;

  /// Etapa do motor facial em andamento quando o app morreu (ex.: "embed em andamento").
  final String? engineStep;

  /// Trechos legíveis do relatório de aborto nativo (bibliotecas e funções), Android 12+.
  final String? nativeTrace;

  /// Texto do aviso, curto o bastante para uma foto da tela.
  String get summary {
    final lines = <String>[
      'Motivo: $reason${status != null && status != 0 ? ' (status $status)' : ''}',
      if (description != null && description!.isNotEmpty) 'Detalhe: $description',
      if (pssKb != null && pssKb! > 0) 'Memória em uso: ${(pssKb! / 1024).round()} MB',
      if (engineStep != null && engineStep!.isNotEmpty) 'Etapa do motor facial: ${engineStep!.replaceFirst(RegExp(r'^\d+ '), '')}',
      if (nativeTrace != null && nativeTrace!.isNotEmpty) ...nativeTrace!.split('\n').take(15),
      if (javaStack != null) ...javaStack!.split('\n').skip(2).where((l) => l.trim().isNotEmpty).take(12),
    ];
    return lines.join('\n');
  }
}

class Diagnostics {
  Diagnostics([MethodChannel? channel]) : _channel = channel ?? const MethodChannel('br.com.ponto.terminal/diagnostics');
  final MethodChannel _channel;

  /// O fechamento anormal mais recente ainda não mostrado; null = nada a mostrar.
  Future<LastExit?> unseenAbnormalExit() async {
    try {
      final m = await _channel.invokeMapMethod<String, Object?>('lastExit');
      final atMs = m?['atMs'];
      if (m == null || atMs is! int) return null;
      final seen = await _seenFile();
      if (await seen.exists() && (await seen.readAsString()).trim() == '$atMs') return null;
      return LastExit(
        at: DateTime.fromMillisecondsSinceEpoch(atMs),
        reason: m['reason'] as String? ?? 'DESCONHECIDO',
        description: m['description'] as String?,
        status: m['status'] as int?,
        pssKb: m['pssKb'] as int?,
        javaStack: m['javaStack'] as String?,
        engineStep: m['engineStep'] as String?,
        nativeTrace: m['nativeTrace'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> markSeen(LastExit e) async {
    try {
      await (await _seenFile()).writeAsString('${e.at.millisecondsSinceEpoch}');
    } catch (_) {}
  }

  Future<File> _seenFile() async => File('${(await getApplicationSupportDirectory()).path}/last_exit_seen.txt');
}

/// Aviso por cima da tela: "o app fechou da última vez", com o motivo, até tocar em Entendi.
class LastExitNotice extends StatefulWidget {
  const LastExitNotice({super.key, required this.exit, required this.onDismiss, required this.child});
  final LastExit exit;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  State<LastExitNotice> createState() => _LastExitNoticeState();
}

class _LastExitNoticeState extends State<LastExitNotice> {
  var _open = true;

  @override
  Widget build(BuildContext context) {
    final e = widget.exit;
    final when = '${e.at.day.toString().padLeft(2, '0')}/${e.at.month.toString().padLeft(2, '0')} ${e.at.hour.toString().padLeft(2, '0')}:${e.at.minute.toString().padLeft(2, '0')}';
    // expand: o aviso cobre a tela toda, qualquer que seja o tamanho da tela de baixo
    // (senão o botão pode ficar fora da área de toque).
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_open)
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black54,
              child: SafeArea(
                child: Center(
                  child: Card(
                    margin: const EdgeInsets.all(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('O app fechou sozinho em $when', style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 8),
                            const Text('Tire uma foto desta tela e envie para o suporte.'),
                            const SizedBox(height: 12),
                            Flexible(child: SingleChildScrollView(child: SelectableText(e.summary, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)))),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton(
                                onPressed: () {
                                  setState(() => _open = false);
                                  widget.onDismiss();
                                },
                                child: const Text('Entendi'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
