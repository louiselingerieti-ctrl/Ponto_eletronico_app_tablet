import 'dart:async';

import 'package:flutter/material.dart';

import '../../features/activation/application/terminal_state.dart';
import 'theme.dart';
import 'widgets.dart';

const _weekdays = ['segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira', 'sexta-feira', 'sábado', 'domingo'];
const _months = ['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'];
String _two(int n) => n.toString().padLeft(2, '0');
String hourMinute(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';
String longDate(DateTime t) => '${_weekdays[t.weekday - 1]}, ${t.day} de ${_months[t.month - 1]}';

/// "agora", "há 30 min", "há 3 h", "há 2 dias".
String since(DateTime? at, DateTime now) {
  if (at == null) return '—';
  final s = now.difference(at).inSeconds;
  if (s < 60) return 'agora';
  if (s < 3600) return 'há ${s ~/ 60} min';
  if (s < 86400) return 'há ${s ~/ 3600} h';
  final d = s ~/ 86400;
  return 'há $d ${d == 1 ? 'dia' : 'dias'}';
}

const _clockLabel = {'TRUSTED': 'Confiável', 'DRIFT_SUSPECTED': 'Pode estar adiantado ou atrasado', 'UNCERTAIN': 'Incerto'};

/// Tela 8–9 do protótipo: terminal ativado, com ou sem conexão.
class StatusScreen extends StatefulWidget {
  const StatusScreen({super.key, required this.state, this.now = DateTime.now});
  final Ready state;
  final DateTime Function() now;

  @override
  State<StatusScreen> createState() => _StatusScreenState();
}

class _StatusScreenState extends State<StatusScreen> {
  late DateTime _now = widget.now();
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Relógio atualiza a cada segundo (troca de texto, sem animação).
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _now = widget.now()));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    final s = widget.state;
    final p = s.profile;
    final offline = !s.online;
    final lastContact = p.lastContactAt?.toLocal();

    Widget tile(String label, String value) => Container(
          width: double.infinity,
          padding: l.small ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12) : const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
          decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(TerminalSize.radiusSurface)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: tText(l.small ? 13 : 15, color: c.sub)),
            const SizedBox(height: 6),
            Text(value, style: tText(l.small ? 18 : 22, weight: 700, color: c.ink)),
          ]),
        );
    final tiles = [
      tile('Último contato com o servidor', since(lastContact, _now)),
      tile('Marcações guardadas no tablet', '${s.pendingCount}'),
      tile('Relógio', _clockLabel[s.clockQuality] ?? s.clockQuality),
    ];

    final pill = Semantics(
      liveRegion: true,
      child: Container(
        padding: l.small ? const EdgeInsets.symmetric(horizontal: 14, vertical: 8) : const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(color: offline ? c.orangeSoft : c.successBg, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: offline ? c.warn : c.success, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Flexible(
            child: Text(offline ? (lastContact == null ? 'Sem conexão' : 'Sem conexão desde ${hourMinute(lastContact)}') : 'Conectado', style: tText(l.small ? 15 : 18, weight: 600, color: offline ? c.warn : c.success)),
          ),
        ]),
      ),
    );

    final name = l.small ? 18.0 : 22.0;
    final content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Celular em pé: o selo de conexão vai para baixo da marca.
      if (l.narrow) ...[const Brand(), const SizedBox(height: 12), pill] else Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Brand(), const SizedBox(width: 16), Expanded(child: Align(alignment: Alignment.topRight, child: pill))]),
      SizedBox(height: l.gap),
      Text(hourMinute(_now), style: tText(l.clock, weight: 700, color: c.ink, height: 1, spacing: l.small ? -1.5 : -3, features: const [FontFeature.tabularFigures()])),
      const SizedBox(height: 8),
      Text(longDate(_now), style: tText(l.date, color: c.sub)),
      SizedBox(height: l.small ? 12 : 20),
      Text.rich(TextSpan(children: [
        TextSpan(text: p.name, style: tText(name, weight: 700, color: c.ink)),
        if (p.establishmentName.isNotEmpty) TextSpan(text: ' · ${p.establishmentName}', style: tText(name, color: c.ink)),
      ])),
      SizedBox(height: l.gap),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: offline
                ? Notice(
                    tone: Tone.warn,
                    icon: Lucide.wifiOff,
                    title: lastContact == null ? 'Sem internet.' : 'Sem internet ${since(lastContact, _now)}.',
                    text: 'O tablet continua funcionando e tenta reconectar sozinho. Se demorar, confira o Wi-Fi do local.',
                  )
                : const Notice(
                    tone: Tone.info,
                    icon: Lucide.info,
                    title: 'Tablet ativado.',
                    text: 'O registro de ponto ainda não está disponível neste terminal: ele chega na próxima atualização do app. Até lá, continue usando o meio de registro atual.',
                  ),
          ),
      // Tablet: indicadores no rodapé; celular: logo abaixo, para rolar menos.
      if (l.small) SizedBox(height: l.gap) else const Spacer(),
      if (l.narrow)
        Column(children: [for (final (i, t) in tiles.indexed) ...[if (i > 0) const SizedBox(height: 10), t]])
      else
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, t) in tiles.indexed) ...[if (i > 0) SizedBox(width: l.small ? 10 : 16), Expanded(child: t)],
          ]),
        ),
    ]);

    return SafeArea(
      child: Padding(
        padding: l.page,
        // Rola quando não cabe (celular); no tablet ocupa a altura toda e o Spacer
        // empurra os indicadores para o rodapé, como no protótipo.
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: l.small ? content : IntrinsicHeight(child: content),
            ),
          ),
        ),
      ),
    );
  }
}

/// Telas 10–13: o servidor bloqueou o terminal, ou ele não pode seguir com segurança.
class BlockedScreen extends StatelessWidget {
  const BlockedScreen({super.key, required this.state});
  final TerminalState state; // Blocked ou Maintenance

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final (icon, bg, fg, title, text, action, code) = switch (state) {
      Blocked(reason: BlockedReason.suspended) => (Lucide.pause, c.orangeSoft, c.warn, 'Terminal suspenso', 'O RH suspendeu este tablet. Ele volta a funcionar sozinho quando for reativado no portal.', 'Procure o RH ou a administração.', null),
      Blocked(reason: BlockedReason.scopeInactive) => (
          Lucide.pause,
          c.orangeSoft,
          c.warn,
          'Estabelecimento desativado',
          'A companhia ou o estabelecimento deste tablet está desativado no portal. Ele volta a funcionar sozinho quando for reativado.',
          'Procure o RH ou a administração.',
          null
        ),
      Blocked(reason: BlockedReason.revoked) => (
          Lucide.ban,
          c.errorSoft,
          c.error,
          'Este tablet foi desativado',
          'O RH revogou este terminal no portal. Ele não registra mais nada.',
          'Para usar este tablet de novo, o RH precisa cadastrar um terminal novo e o app precisa ser reinstalado.',
          null
        ),
      Maintenance(:final code) => (Lucide.wrench, c.errorSoft, c.error, 'Manutenção necessária', 'O tablet não conseguiu seguir com segurança. Nada foi apagado.', 'Chame o suporte e informe o código abaixo.', code),
      _ => (Lucide.wrench, c.errorSoft, c.error, 'Manutenção necessária', '', '', 'UNKNOWN_STATE'),
    };
    final profile = state is Blocked ? (state as Blocked).profile : null;
    final where = [if (profile != null && profile.name != 'Terminal') profile.name, if (profile != null && profile.establishmentName.isNotEmpty) profile.establishmentName, ?code].join(' · ');

    final l = TerminalLayout.of(context);
    final box = l.small ? 64.0 : 88.0;
    final gap = l.small ? 12.0 : 18.0;
    return SafeArea(
      child: Padding(
        padding: l.page,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Brand(),
          Expanded(
            // Centraliza quando cabe; rola quando não cabe (celular deitado).
            child: LayoutBuilder(
              builder: (context, area) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: area.maxHeight, minWidth: area.maxWidth),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Semantics(
                        liveRegion: true,
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: gap),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Container(width: box, height: box, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(l.small ? 18 : 24)), child: Icon(icon, size: box / 2, color: fg)),
                            SizedBox(height: gap),
                            Text(title, textAlign: TextAlign.center, style: tText(l.title, weight: 700, color: c.ink, height: 1.15)),
                            SizedBox(height: gap),
                            Text(text, textAlign: TextAlign.center, style: tText(l.lead, color: c.sub, height: 1.5)),
                            SizedBox(height: gap),
                            Text(action, textAlign: TextAlign.center, style: tText(l.lead, weight: 600, color: c.ink)),
                            if (where.isNotEmpty) ...[SizedBox(height: gap), Text(where, textAlign: TextAlign.center, style: tText(l.small ? 13 : 15, color: c.sub))],
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
