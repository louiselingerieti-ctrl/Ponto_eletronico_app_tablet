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

/// Telas 10–13: o servidor bloqueou o terminal, ou ele não pode seguir com segurança.
class BlockedScreen extends StatelessWidget {
  const BlockedScreen({super.key, required this.state});
  final TerminalState state; // Blocked ou Maintenance

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final (icon, bg, fg, title, text, action, code) = switch (state) {
      Blocked(reason: BlockedReason.suspended) => (Lucide.pause, c.warnSoft, c.warn, 'Terminal suspenso', 'O RH suspendeu este tablet. Ele volta a funcionar sozinho quando for reativado no portal.', 'Procure o RH ou a administração.', null),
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
      Maintenance(code: 'ANOTHER_INSTANCE') => (
          Lucide.wrench,
          c.errorSoft,
          c.error,
          'Terminal já aberto',
          'O terminal já está aberto em outra janela ou aba deste aparelho. Só uma pode registrar ponto.',
          'Feche esta e use a que já está aberta.',
          'ANOTHER_INSTANCE'
        ),
      Maintenance(code: 'STORAGE_volatileOnly') => (
          Lucide.wrench,
          c.errorSoft,
          c.error,
          'Este navegador não guarda os pontos',
          'Parece uma janela anônima ou privada: as batidas sumiriam ao fechar. Nada foi registrado.',
          'Abra o terminal numa janela normal do navegador.',
          'STORAGE_volatileOnly'
        ),
      Maintenance(:final code) => (Lucide.wrench, c.errorSoft, c.error, 'Manutenção necessária', 'O tablet não conseguiu seguir com segurança. Nada foi apagado.', 'Chame o suporte e informe o código abaixo.', code),
      _ => (Lucide.wrench, c.errorSoft, c.error, 'Manutenção necessária', '', '', 'UNKNOWN_STATE'),
    };
    final profile = state is Blocked ? (state as Blocked).profile : null;
    final where = [if (profile != null && profile.name != 'Terminal') profile.name, if (profile != null && profile.establishmentName.isNotEmpty) profile.establishmentName, ?code].join(' · ');

    final l = TerminalLayout.of(context);
    final box = l.small ? 64.0 : 88.0;
    final gap = l.small ? 12.0 : 18.0;
    final badge = switch (state) {
      Blocked(reason: BlockedReason.revoked) => const StatusBadge(tone: BadgeTone.error, label: 'Desativado', onDark: true),
      Blocked() => const StatusBadge(tone: BadgeTone.warn, label: 'Suspenso', onDark: true),
      _ => const StatusBadge(tone: BadgeTone.error, label: 'Manutenção', onDark: true),
    };
    return TerminalPage(
      trailing: [badge],
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
    );
  }
}
