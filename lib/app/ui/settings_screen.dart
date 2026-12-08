import 'dart:async';

import 'package:flutter/material.dart';

import '../../features/activation/application/terminal_state.dart';
import '../../features/report/application/ports/terminal_report.dart';
import '../../features/sync/application/ports/sync_queue.dart';
import '../../features/sync/domain/sync_state.dart';
import 'photo_light.dart';
import 'status_screen.dart' show hourMinute;
import 'theme.dart';
import 'widgets.dart';

const _clockLabel = {'TRUSTED': 'Confiável', 'DRIFT_SUSPECTED': 'Pode estar adiantado ou atrasado', 'UNCERTAIN': 'Incerto'};

/// Texto amigável para as ocorrências do terminal (o código cru vai embaixo, para o suporte).
const _incidentText = {
  'DEVICE_ACTIVATED': 'Tablet ativado',
  'DEVICE_REVOKED': 'Tablet revogado pelo servidor',
  'DEVICE_NOT_RECOGNIZED': 'Servidor não reconheceu o tablet',
  'DEVICE_SYNC_UNEXPECTED': 'Falha inesperada na sincronização',
  'ACTIVATION_UNEXPECTED': 'Falha inesperada na ativação',
  'DEVICE_KEY_UNAVAILABLE': 'Chave do tablet indisponível',
  'DEVICE_KEY_NOT_HARDWARE_BACKED': 'Chave do tablet sem proteção de hardware',
  'FACE_ENGINE_UNAVAILABLE': 'Motor facial indisponível',
  'SETTINGS_OPENED': 'Aberto com o PIN',
  'SETTINGS_PIN_WRONG': 'PIN errado',
  'SETTINGS_PIN_LOCKED': 'PIN errado: travado por tentativas',
};

enum _Aba { geral, pontos, logs, opcoes, colaboradores, requests }

const _abas = [
  (_Aba.geral, 'Geral', false),
  (_Aba.pontos, 'Pontos', false),
  (_Aba.logs, 'Logs de uso', false),
  (_Aba.opcoes, 'Opções de', true),
  (_Aba.colaboradores, 'Colaboradores', true),
  (_Aba.requests, 'Requests', true),
];

String _dd(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
String _hms(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:${d.second.toString().padLeft(2, '0')}';
String _iniciais(String? nome) {
  final partes = (nome ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (partes.isEmpty) return '?';
  if (partes.length == 1) return partes.first.substring(0, 1).toUpperCase();
  return (partes.first[0] + partes.last[0]).toUpperCase();
}

/// Painel de configurações do terminal: o que está guardado neste tablet, os
/// pontos do dia, as ocorrências e a sincronização na hora.
///
/// Recebe dados e ações por parâmetro (não conhece o controlador), para poder
/// ser testado sem o terminal inteiro. Seções do RH (opções, colaboradores,
/// requests) aparecem bloqueadas: a administração é pelo portal.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.readState,
    required this.rosterCount,
    required this.loadCounts,
    required this.report,
    required this.deviceId,
    required this.deviceModel,
    required this.sync,
    required this.refresh,
    required this.appVersion,
    this.today,
    this.updateLabel,
    this.photoLight,
    this.idleTimeout = const Duration(seconds: 60),
  });

  /// Estado atual do terminal (ao vivo). Fora de Ready, a tela fecha sozinha.
  final TerminalState? Function() readState;
  final int Function() rosterCount;
  final Future<SyncCounts> Function() loadCounts;
  final TerminalReport report;
  final Future<String?> Function() deviceId;
  final String? deviceModel;
  final Future<void> Function() sync;

  /// Avisa quando algo mudou (estado, roster, fila) para a tela se atualizar.
  final Listenable refresh;
  final String appVersion;

  /// Dia mostrado nos pontos (padrão: hoje). Usado nos testes.
  final DateTime? today;

  /// Situação da atualização automática ("Em dia", "Baixando…"). Null = sem a linha.
  final String Function()? updateLabel;

  /// Opção "luz na hora da foto" (guardada no tablet). Null = sem a seção.
  final PhotoLightSetting? photoLight;

  /// Sem toque por este tempo, a tela fecha sozinha (ninguém deixa aberta). Null = não fecha.
  final Duration? idleTimeout;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  _Aba _aba = _Aba.geral;
  SyncCounts? _counts;
  GeneralCounts? _general;
  String? _deviceId;
  late DateTime _dia = _inicioDoDia(widget.today ?? DateTime.now());
  var _soPendentes = false;
  List<PunchRow>? _pontos;
  List<TerminalIncident>? _ocorrencias;
  var _busy = false;
  String? _message;
  Timer? _idle;

  void _touch() {
    final t = widget.idleTimeout;
    if (t == null) return;
    _idle?.cancel();
    _idle = Timer(t, () {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  static DateTime _inicioDoDia(DateTime local) => DateTime(local.year, local.month, local.day);

  @override
  void initState() {
    super.initState();
    widget.refresh.addListener(_onRefresh);
    _carregarTudo(comIdentificacao: true);
    _touch();
  }

  @override
  void dispose() {
    _idle?.cancel();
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
    _carregarTudo();
  }

  Future<void> _carregarTudo({bool comIdentificacao = false}) async {
    final counts = await widget.loadCounts();
    final general = await widget.report.generalCounts();
    final pontos = await _lerPontos();
    final ocorrencias = await widget.report.recentIncidents();
    final id = comIdentificacao ? await widget.deviceId() : _deviceId;
    if (!mounted) return;
    setState(() {
      _counts = counts;
      _general = general;
      _pontos = pontos;
      _ocorrencias = ocorrencias;
      _deviceId = id;
    });
  }

  Future<List<PunchRow>> _lerPontos() {
    final inicio = _dia;
    final fim = DateTime(_dia.year, _dia.month, _dia.day + 1);
    return widget.report.punches(fromUtc: inicio.toUtc(), toUtc: fim.toUtc(), pendingOnly: _soPendentes);
  }

  Future<void> _mudarDia(int dias) async {
    setState(() => _dia = DateTime(_dia.year, _dia.month, _dia.day + dias));
    final pontos = await _lerPontos();
    if (mounted) setState(() => _pontos = pontos);
  }

  Future<void> _mudarSoPendentes(bool v) async {
    setState(() => _soPendentes = v);
    final pontos = await _lerPontos();
    if (mounted) setState(() => _pontos = pontos);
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
    setState(() {
      _busy = false;
      _message = switch (s) {
        Ready(online: true) => 'Sincronizado às ${hourMinute(DateTime.now())}.',
        Ready() => 'Sem conexão com o servidor. Os pontos continuam guardados aqui e serão enviados quando a conexão voltar.',
        Blocked() => 'O servidor bloqueou este terminal. Fale com o RH.',
        _ => 'Não foi possível sincronizar agora. Tente de novo em instantes.',
      };
    });
    await _carregarTudo();
  }

  void _escolher(_Aba aba) => setState(() => _aba = aba);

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

    return Listener(
      onPointerDown: (_) => _touch(),
      child: Scaffold(
      body: TerminalPage(
        trailing: [
          ?connection,
          _IconAcao(icon: Icons.arrow_back, label: 'Voltar', onTap: () => Navigator.of(context).maybePop()),
        ],
        child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 840;
          final menu = _Menu(selecionada: _aba, onEscolher: _escolher, onSair: () => Navigator.of(context).maybePop(), vertical: wide);
          final conteudo = _conteudo(context, ready);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(Icons.settings, size: l.small ? 26 : 32, color: c.sub),
              const SizedBox(width: 10),
              Expanded(child: Text('Configurações', style: tText(l.small ? 24 : 30, weight: 700, color: c.ink))),
              SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _sincronizar,
                  icon: _busy ? const Spinner(size: 18) : Icon(Icons.sync, color: c.ink),
                  label: Text(_busy ? 'Sincronizando…' : 'Sincronizar agora', style: tText(16, weight: 700, color: c.ink)),
                  style: OutlinedButton.styleFrom(side: BorderSide(color: c.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusButton))),
                ),
              ),
            ]),
            SizedBox(height: l.small ? 10 : 16),
            Expanded(
              child: wide
                  ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      SizedBox(width: 240, child: menu),
                      SizedBox(width: l.gap),
                      Expanded(child: conteudo),
                    ])
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      menu,
                      const SizedBox(height: 12),
                      Expanded(child: conteudo),
                    ]),
            ),
            if (_message != null) ...[
              const SizedBox(height: 8),
              Semantics(liveRegion: true, child: Text(_message!, textAlign: TextAlign.center, style: tText(l.small ? 15 : 16, color: c.sub, height: 1.4))),
            ],
          ]);
        }),
      ),
      ),
    );
  }

  Widget _conteudo(BuildContext context, Ready? ready) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    if (_abas.firstWhere((a) => a.$1 == _aba).$3) {
      return _Bloqueada(nome: _abas.firstWhere((a) => a.$1 == _aba).$2);
    }
    final child = switch (_aba) {
      _Aba.geral => _geral(context, ready),
      _Aba.pontos => _pontosTab(context),
      _Aba.logs => _logs(context),
      _ => const SizedBox.shrink(),
    };
    return SingleChildScrollView(
      child: Container(
        padding: EdgeInsets.all(l.small ? 16 : 24),
        decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(TerminalSize.radiusSurface)),
        child: child,
      ),
    );
  }

  Widget _geral(BuildContext context, Ready? ready) {
    final c = TerminalColors.of(context);
    final g = _general;
    final q = _counts;
    final p = ready?.profile;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Titulo('Identificação do tablet'),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: c.paperMuted, borderRadius: BorderRadius.circular(TerminalSize.radiusField), border: Border.all(color: c.line)),
        child: Text(_deviceId ?? '—', style: tText(16, weight: 600, color: c.ink, spacing: 0.5)),
      ),
      const SizedBox(height: 24),
      _Titulo('Informações gerais'),
      Wrap(spacing: 32, runSpacing: 18, children: [
        _Info('Modelo do aparelho', widget.deviceModel ?? '—'),
        _Info('Versão do aplicativo', widget.appVersion),
        _Info('Pontos registrados', g == null ? '…' : '${g.punches}'),
        _Info('Pontos pendentes', g == null ? '…' : '${g.pendingPunches}'),
      ]),
      if (widget.photoLight != null) ...[
        const SizedBox(height: 24),
        _Titulo('Câmera'),
        _LuzNaFoto(setting: widget.photoLight!),
      ],
      const SizedBox(height: 24),
      _Titulo('Conexão, cadastro e envio'),
      _Linha('Empresa', p == null || p.companyName.isEmpty ? '—' : p.companyName),
      _Linha('Unidade', p == null ? '—' : (p.establishmentName.isEmpty ? p.name : p.establishmentName)),
      _Linha('Último contato com o servidor', p?.lastContactAt == null ? 'Nunca' : '${_dd(p!.lastContactAt!.toLocal())} ${hourMinute(p.lastContactAt!.toLocal())}'),
      if (widget.updateLabel != null) _Linha('Atualização do aplicativo', widget.updateLabel!()),
      _Linha('Relógio', ready == null ? '—' : (_clockLabel[ready.clockQuality] ?? ready.clockQuality)),
      _Linha('Rostos cadastrados', '${widget.rosterCount()}'),
      _Linha('Códigos cadastrados', g == null ? '…' : '${g.codes}'),
      _Linha('Aguardando envio', q == null ? '…' : '${q.of(SyncState.pending) + q.of(SyncState.inFlight)}'),
      _Linha('Já enviados', q == null ? '…' : '${q.of(SyncState.acked)}'),
      _Linha('Para revisão no portal', q == null ? '…' : '${q.of(SyncState.rejectedReview)}'),
    ]);
  }

  Widget _pontosTab(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    final pontos = _pontos;
    final hoje = _inicioDoDia(DateTime.now());
    final ehHoje = _dia == hoje;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
        _Seletor(
          rotulo: '${_dd(_dia)}${ehHoje ? ' (hoje)' : ''}',
          onAntes: () => _mudarDia(-1),
          onDepois: ehHoje ? null : () => _mudarDia(1),
        ),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Switch(value: _soPendentes, onChanged: _mudarSoPendentes),
          Text('Só pendentes', style: tText(16, weight: 600, color: c.ink)),
        ]),
      ]),
      const SizedBox(height: 16),
      if (pontos == null)
        const Padding(padding: EdgeInsets.all(24), child: Center(child: Spinner(size: 28)))
      else if (pontos.isEmpty)
        Padding(padding: const EdgeInsets.all(24), child: Text('Nenhum ponto neste dia.', style: tText(l.small ? 16 : 18, color: c.sub)))
      else ...[
        _CabecalhoTabela(small: l.small),
        for (final p in pontos) _LinhaPonto(punch: p, small: l.small),
      ],
    ]);
  }

  Widget _logs(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    final itens = _ocorrencias;
    if (itens == null) return const Padding(padding: EdgeInsets.all(24), child: Center(child: Spinner(size: 28)));
    if (itens.isEmpty) return Padding(padding: const EdgeInsets.all(24), child: Text('Nenhuma ocorrência registrada.', style: tText(l.small ? 16 : 18, color: c.sub)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final o in itens)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: l.small ? 92 : 130,
              child: Text('${_dd(o.occurredAt.toLocal())}\n${_hms(o.occurredAt.toLocal())}', style: tText(14, color: c.sub, height: 1.3)),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_incidentText[o.code] ?? o.code, style: tText(l.small ? 15 : 17, weight: 600, color: c.ink)),
                if (_incidentText.containsKey(o.code)) Text(o.code, style: tText(12, color: c.sub)),
                if (o.detail != null && o.detail!.isNotEmpty) Text(o.detail!, style: tText(13, color: c.sub)),
              ]),
            ),
          ]),
        ),
    ]);
  }
}

class _Menu extends StatelessWidget {
  const _Menu({required this.selecionada, required this.onEscolher, required this.onSair, required this.vertical});
  final _Aba selecionada;
  final ValueChanged<_Aba> onEscolher;
  final VoidCallback onSair;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final itens = [
      for (final (aba, nome, bloqueada) in _abas)
        _ItemMenu(nome: nome, selecionado: aba == selecionada, bloqueado: bloqueada, onTap: () => onEscolher(aba)),
      _ItemMenu(nome: 'Sair', selecionado: false, bloqueado: false, onTap: onSair),
    ];
    if (!vertical) {
      return SizedBox(
        height: 52,
        child: ListView(scrollDirection: Axis.horizontal, children: [for (final i in itens) Padding(padding: const EdgeInsets.only(right: 8), child: i)]),
      );
    }
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(TerminalSize.radiusSurface)),
      child: ListView(children: [for (final i in itens) Padding(padding: const EdgeInsets.only(bottom: 6), child: i)]),
    );
  }
}

class _ItemMenu extends StatelessWidget {
  const _ItemMenu({required this.nome, required this.selecionado, required this.bloqueado, required this.onTap});
  final String nome;
  final bool selecionado, bloqueado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final cor = selecionado ? c.onOrange : (bloqueado ? c.sub : c.ink);
    return Material(
      color: selecionado ? c.orange : Colors.transparent,
      borderRadius: BorderRadius.circular(TerminalSize.radiusField),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(TerminalSize.radiusField),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(child: Text(nome, overflow: TextOverflow.ellipsis, style: tText(17, weight: selecionado ? 700 : 600, color: cor))),
              if (bloqueado) ...[const SizedBox(width: 8), Icon(Icons.lock_outline, size: 16, color: c.sub)],
            ]),
          ),
        ),
      ),
    );
  }
}

class _Bloqueada extends StatelessWidget {
  const _Bloqueada({required this.nome});
  final String nome;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.lock_outline, size: 40, color: c.sub),
          const SizedBox(height: 12),
          Text(nome, style: tText(20, weight: 700, color: c.ink)),
          const SizedBox(height: 6),
          Text('Esta parte é administrada pelo portal, com o acesso do RH.', textAlign: TextAlign.center, style: tText(16, color: c.sub, height: 1.4)),
        ]),
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: SectionLabel(texto),
      );
}

class _Info extends StatelessWidget {
  const _Info(this.rotulo, this.valor);
  final String rotulo, valor;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    return SizedBox(
      width: 200,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(rotulo, style: tText(15, color: c.sub, height: 1.3)),
        const SizedBox(height: 4),
        Text(valor, style: tText(18, weight: 700, color: c.ink)),
      ]),
    );
  }
}

/// Chave "Luz na hora da foto": vale já e fica guardada neste tablet.
class _LuzNaFoto extends StatelessWidget {
  const _LuzNaFoto({required this.setting});
  final PhotoLightSetting setting;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    return ValueListenableBuilder<bool>(
      valueListenable: setting,
      builder: (context, on, _) => MergeSemantics(
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Icon(on ? Icons.flash_on : Icons.flash_off, size: 28, color: on ? c.orange : c.sub),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Luz na hora da foto', style: tText(l.small ? 16 : 18, weight: 700, color: c.ink)),
              const SizedBox(height: 4),
              Text(
                'Acende o flash da câmera (se o tablet tiver) e deixa a tela no brilho máximo, com uma moldura branca, '
                'enquanto a câmera vê um rosto. Bom para lugares escuros. Fica salvo neste tablet.',
                style: tText(l.small ? 14 : 15, color: c.sub, height: 1.4),
              ),
            ]),
          ),
          const SizedBox(width: 12),
          Switch(key: const ValueKey('photo-light'), value: on, onChanged: setting.set),
        ]),
      ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(children: [
        Expanded(child: Text(label, style: tText(l.small ? 15 : 17, color: c.sub))),
        Text(value, textAlign: TextAlign.right, style: tText(l.small ? 16 : 18, weight: 700, color: c.ink)),
      ]),
    );
  }
}

class _Seletor extends StatelessWidget {
  const _Seletor({required this.rotulo, required this.onAntes, required this.onDepois});
  final String rotulo;
  final VoidCallback onAntes;
  final VoidCallback? onDepois;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    return Container(
      decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(TerminalSize.radiusButton)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(onPressed: onAntes, icon: Icon(Icons.chevron_left, color: c.ink), tooltip: 'Dia anterior'),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(rotulo, style: tText(17, weight: 700, color: c.ink))),
        IconButton(onPressed: onDepois, icon: Icon(Icons.chevron_right, color: onDepois == null ? c.line : c.ink), tooltip: 'Dia seguinte'),
      ]),
    );
  }
}

class _CabecalhoTabela extends StatelessWidget {
  const _CabecalhoTabela({required this.small});
  final bool small;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    Widget t(String s) => Text(s, style: tText(12, weight: 700, color: c.sub, spacing: 0.8));
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        Expanded(flex: 5, child: t('FUNCIONÁRIO')),
        if (!small) Expanded(flex: 2, child: t('DATA')),
        Expanded(flex: 2, child: t('HORA')),
        Expanded(flex: 3, child: t('STATUS')),
      ]),
    );
  }
}

class _LinhaPonto extends StatelessWidget {
  const _LinhaPonto({required this.punch, required this.small});
  final PunchRow punch;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final local = punch.occurredAt.toLocal();
    final (rotulo, tom) = switch (punch.state) {
      SyncState.acked => ('Sincronizado', BadgeTone.success),
      SyncState.rejectedReview => ('Revisar no portal', BadgeTone.error),
      _ => ('Pendente', BadgeTone.warn),
    };
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
      child: Row(children: [
        Expanded(
          flex: 5,
          child: Row(children: [
            CircleAvatar(radius: 18, backgroundColor: c.paperMuted, child: Text(_iniciais(punch.displayName), style: tText(13, weight: 700, color: c.ink))),
            const SizedBox(width: 10),
            Flexible(
              child: Text(punch.displayName ?? 'Sem cadastro neste tablet', overflow: TextOverflow.ellipsis, style: tText(small ? 14 : 16, weight: 600, color: punch.displayName == null ? c.sub : c.ink)),
            ),
          ]),
        ),
        if (!small) Expanded(flex: 2, child: Text(_dd(local), style: tText(15, color: c.ink))),
        Expanded(flex: 2, child: Text(_hms(local), style: tText(15, color: c.ink))),
        Expanded(flex: 3, child: Align(alignment: Alignment.centerLeft, child: StatusBadge(tone: tom, label: rotulo))),
      ]),
    );
  }
}

/// Botão pequeno de ícone na faixa do topo (voltar).
class _IconAcao extends StatelessWidget {
  const _IconAcao({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: c.navActive,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(width: 48, height: 48, child: Icon(icon, color: c.navText, size: 22)),
        ),
      ),
    );
  }
}
