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
    final s = widget.state;
    final p = s.profile;
    final offline = !s.online;
    final lastContact = p.lastContactAt?.toLocal();

    Widget tile(String label, String value) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(TerminalSize.radiusSurface)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: tText(15, color: c.sub)),
              const SizedBox(height: 6),
              Text(value, style: tText(22, weight: 700, color: c.ink)),
            ]),
          ),
        );

    final pill = Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(color: offline ? c.orangeSoft : c.successBg, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: offline ? c.warn : c.success, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Text(offline ? (lastContact == null ? 'Sem conexão' : 'Sem conexão desde ${hourMinute(lastContact)}') : 'Conectado', style: tText(18, weight: 600, color: offline ? c.warn : c.success)),
        ]),
      ),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(56, 40, 56, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Brand(), const Spacer(), pill]),
          const SizedBox(height: 28),
          Text(hourMinute(_now), style: tText(132, weight: 700, color: c.ink, height: 1, spacing: -3, features: const [FontFeature.tabularFigures()])),
          const SizedBox(height: 8),
          Text(longDate(_now), style: tText(26, color: c.sub)),
          const SizedBox(height: 20),
          Text.rich(TextSpan(children: [
            TextSpan(text: p.name, style: tText(22, weight: 700, color: c.ink)),
            if (p.establishmentName.isNotEmpty) TextSpan(text: ' · ${p.establishmentName}', style: tText(22, color: c.ink)),
          ])),
          const SizedBox(height: 28),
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
          const Spacer(),
          Row(children: [
            tile('Último contato com o servidor', since(lastContact, _now)),
            const SizedBox(width: 16),
            tile('Marcações guardadas no tablet', '${s.pendingCount}'),
            const SizedBox(width: 16),
            tile('Relógio', _clockLabel[s.clockQuality] ?? s.clockQuality),
          ]),
        ]),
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

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(56, 40, 56, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Brand(),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Semantics(
                  liveRegion: true,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 88, height: 88, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(24)), child: Icon(icon, size: 44, color: fg)),
                    const SizedBox(height: 18),
                    Text(title, textAlign: TextAlign.center, style: tText(40, weight: 700, color: c.ink, height: 1.15)),
                    const SizedBox(height: 18),
                    Text(text, textAlign: TextAlign.center, style: tText(20, color: c.sub, height: 1.5)),
                    const SizedBox(height: 18),
                    Text(action, textAlign: TextAlign.center, style: tText(20, weight: 600, color: c.ink)),
                    if (where.isNotEmpty) ...[const SizedBox(height: 18), Text(where, style: TextStyle(fontFamily: 'monospace', fontSize: 15, color: c.sub))],
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
