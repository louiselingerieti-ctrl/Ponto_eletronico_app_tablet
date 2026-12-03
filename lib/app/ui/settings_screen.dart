import 'package:flutter/material.dart';

import '../../features/activation/application/terminal_state.dart';
import '../../features/sync/application/ports/sync_queue.dart';
import '../../features/sync/domain/sync_state.dart';
import 'status_screen.dart' show hourMinute;
import 'theme.dart';
import 'widgets.dart';

const _clockLabel = {'TRUSTED': 'Confiável', 'DRIFT_SUSPECTED': 'Pode estar adiantado ou atrasado', 'UNCERTAIN': 'Incerto'};

/// Painel de configurações do terminal (gerencial, ao lado de "Conectado").
/// Mostra o que está guardado neste tablet e deixa sincronizar na hora.
///
/// Recebe os dados e as ações por parâmetro (não conhece o controlador), para
/// poder ser testado sem o terminal inteiro.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.readState,
    required this.rosterCount,
    required this.loadCounts,
    required this.sync,
    required this.refresh,
    required this.appVersion,
  });

  /// Estado atual do terminal (ao vivo). Fora de Ready, a tela fecha sozinha.
  final TerminalState? Function() readState;
  final int Function() rosterCount;
  final Future<SyncCounts> Function() loadCounts;
  final Future<void> Function() sync;

  /// Avisa quando algo mudou (estado, roster, fila) para a tela se atualizar.
  final Listenable refresh;
  final String appVersion;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  SyncCounts? _counts;
  var _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    widget.refresh.addListener(_onRefresh);
    _reload();
  }

  @override
  void dispose() {
    widget.refresh.removeListener(_onRefresh);
    super.dispose();
  }

  void _onRefresh() {
    if (!mounted) return;
    // Bloqueado, em manutenção ou sem ativação: a tela de ponto volta sozinha; esta fecha.
    if (widget.readState() is! Ready) {
      Navigator.of(context).maybePop();
      return;
    }
    _reload();
  }

  Future<void> _reload() async {
    final counts = await widget.loadCounts();
    if (mounted) setState(() => _counts = counts);
  }

  Future<void> _sincronizar() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await widget.sync();
    } catch (_) {
      // Cada rota já trata o próprio erro; aqui só mostramos o resultado.
    }
    if (!mounted) return;
    final s = widget.readState();
    final counts = await widget.loadCounts();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _counts = counts;
      _message = switch (s) {
        Ready(online: true) => 'Sincronizado às ${hourMinute(DateTime.now())}.',
        Ready() => 'Sem conexão com o servidor. Os pontos continuam guardados aqui e serão enviados quando a conexão voltar.',
        Blocked() => 'O servidor bloqueou este terminal. Fale com o RH.',
        _ => 'Não foi possível sincronizar agora. Tente de novo em instantes.',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.readState();
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    final ready = s is Ready ? s : null;
    final connection = ready == null
        ? null
        : ready.online
            ? const StatusBadge(tone: BadgeTone.success, label: 'Conectado', onDark: true)
            : StatusBadge(tone: BadgeTone.warn, label: ready.profile.lastContactAt == null ? 'Sem conexão' : 'Sem conexão desde ${hourMinute(ready.profile.lastContactAt!.toLocal())}', onDark: true);

    return Scaffold(
      body: TerminalPage(
        trailing: [
          ?connection,
          _BackAction(onTap: () => Navigator.of(context).maybePop()),
        ],
        child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 840;
          final counts = _counts;
          final tablet = _Card(title: 'Este tablet', children: [
            if (ready != null) ...[
              _Linha('Nome', ready.profile.name),
              _Linha('Unidade', ready.profile.establishmentName.isEmpty ? '—' : ready.profile.establishmentName),
              _Linha('Último contato', ready.profile.lastContactAt == null ? 'Nunca' : hourMinute(ready.profile.lastContactAt!.toLocal())),
              _Linha('Relógio', _clockLabel[ready.clockQuality] ?? ready.clockQuality),
            ],
            _Linha('Versão do app', widget.appVersion),
          ]);
          final dados = _Card(title: 'Dados neste tablet', children: [
            _Linha('Aguardando envio', counts == null ? '…' : '${counts.of(SyncState.pending) + counts.of(SyncState.inFlight)}'),
            _Linha('Já enviados', counts == null ? '…' : '${counts.of(SyncState.acked)}'),
            _Linha('Para revisão no portal', counts == null ? '…' : '${counts.of(SyncState.rejectedReview)}'),
            _Linha('Rostos cadastrados', '${widget.rosterCount()}'),
          ]);
          final acao = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PrimaryButton(label: _busy ? 'Sincronizando…' : 'Sincronizar agora', busy: _busy, onPressed: _busy ? null : _sincronizar),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Semantics(liveRegion: true, child: Text(_message!, textAlign: TextAlign.center, style: tText(l.small ? 15 : 17, color: c.sub, height: 1.4))),
            ],
          ]);

          return SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Configurações', style: tText(l.small ? 24 : 30, weight: 700, color: c.ink)),
              SizedBox(height: l.small ? 12 : 20),
              if (wide)
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: tablet),
                  SizedBox(width: l.gap),
                  Expanded(child: dados),
                ])
              else ...[
                tablet,
                SizedBox(height: l.gap),
                dados,
              ],
              SizedBox(height: l.gap),
              SizedBox(width: wide ? 420 : double.infinity, child: acao),
            ]),
          );
        }),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    return Container(
      padding: EdgeInsets.all(l.small ? 16 : 24),
      decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(TerminalSize.radiusSurface)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionLabel(title),
        const SizedBox(height: 12),
        for (final w in children) Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: w),
      ]),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    return Row(children: [
      Expanded(child: Text(label, style: tText(l.small ? 15 : 17, color: c.sub))),
      Text(value, textAlign: TextAlign.right, style: tText(l.small ? 16 : 18, weight: 700, color: c.ink)),
    ]);
  }
}

/// Voltar à tela de ponto (faixa do topo, mesmo estilo do botão de configurações).
class _BackAction extends StatelessWidget {
  const _BackAction({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    return Semantics(
      button: true,
      label: 'Voltar',
      child: Material(
        color: c.navActive,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              // No celular a faixa do topo é estreita: só a seta.
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.arrow_back, color: c.navText, size: 20),
                if (!TerminalLayout.of(context).small) ...[
                  const SizedBox(width: 8),
                  Text('Voltar', style: tText(16, weight: 700, color: c.navText)),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
