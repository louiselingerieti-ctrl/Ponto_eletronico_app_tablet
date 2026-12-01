import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../features/activation/application/terminal_state.dart';
import '../../features/activation/domain/activation_code.dart';
import 'theme.dart';
import 'widgets.dart';

/// Formata enquanto digita: maiúsculas, só o alfabeto do código, hífen no meio.
class ActivationCodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final f = ActivationCode.format(newValue.text);
    return TextEditingValue(text: f, selection: TextSelection.collapsed(offset: f.length));
  }
}

/// Tela 1–7 do protótipo: pedir o código, ativando e erros de ativação.
class ActivationScreen extends StatefulWidget {
  const ActivationScreen({super.key, required this.state, required this.onActivate});
  final TerminalState state; // NeedsActivation, Activating ou ActivationFailed
  final Future<void> Function(String code) onActivate;

  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends State<ActivationScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();

  /// Texto no momento do último erro: corrigir o código apaga a mensagem.
  String? _failedText;

  @override
  void didUpdateWidget(ActivationScreen old) {
    super.didUpdateWidget(old);
    if (widget.state is ActivationFailed && old.state is! ActivationFailed) _failedText = _code.text;
  }

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    if (!ActivationCode.isComplete(_code.text)) return;
    _focus.unfocus();
    widget.onActivate(_code.text);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    if (s is Activating) return _ActivatingView(step: s.step);
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    final failed = s is ActivationFailed && (s.error != ActivationError.invalidCode || _failedText == _code.text) ? s : null;
    final keyboard = MediaQuery.of(context).viewInsets.bottom > 0;
    final blockedByLimit = failed?.error == ActivationError.rateLimited;

    final card = Container(
      padding: EdgeInsets.all(l.cardPadding),
      decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(TerminalSize.radiusSurface)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        if (failed != null && failed.error != ActivationError.invalidCode) ...[_banner(failed), const SizedBox(height: 20)],
        Text('Código de ativação', style: tText(l.small ? 16 : 17, weight: 600, color: c.ink)),
        const SizedBox(height: 10),
        TextField(
          controller: _code,
          focusNode: _focus,
          autofocus: false,
          textAlign: TextAlign.center,
          maxLength: 9,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.visiblePassword,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [ActivationCodeFormatter()],
          onSubmitted: (_) => _submit(),
          // Mesma fonte da marca, com algarismos de largura fixa: igual em qualquer aparelho.
          style: tText(l.codeSize, weight: 700, color: c.ink, spacing: l.codeSpacing, features: const [FontFeature.tabularFigures()]),
          decoration: InputDecoration(
            counterText: '',
            hintText: 'XXXX-XXXX',
            hintStyle: tText(l.codeSize, weight: 700, color: c.sub.withValues(alpha: .7), spacing: l.codeSpacing, features: const [FontFeature.tabularFigures()]),
            filled: true,
            fillColor: c.paper,
            contentPadding: EdgeInsets.symmetric(vertical: l.small ? 12 : 18),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusField), borderSide: BorderSide(color: failed?.error == ActivationError.invalidCode ? c.error : c.line, width: 2)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusField), borderSide: BorderSide(color: failed?.error == ActivationError.invalidCode ? c.error : c.orange, width: 2)),
          ),
        ),
        const SizedBox(height: 10),
        if (failed?.error == ActivationError.invalidCode)
          Semantics(liveRegion: true, child: Text('Código inválido ou expirado. Confira com o RH ou peça um código novo no portal.', style: tText(l.small ? 15 : 17, weight: 600, color: c.error)))
        else
          Text('O código vale 24 horas e só pode ser usado uma vez. Maiúsculas ou minúsculas, tanto faz.', style: tText(l.small ? 14 : 16, color: c.sub)),
        SizedBox(height: l.small ? 16 : 24),
        PrimaryButton(label: 'Ativar tablet', onPressed: ActivationCode.isComplete(_code.text) && !blockedByLimit ? _submit : null),
      ]),
    );

    final heading = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text('Ativar este tablet', style: tText(l.title, weight: 700, color: c.ink, height: 1.15)),
      SizedBox(height: l.small ? 8 : 12),
      Text('Este tablet ainda não está ligado a nenhum estabelecimento.', style: tText(l.lead, color: c.sub, height: 1.5)),
    ]);
    final steps = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      for (final (i, t) in const [
        'No portal, abra Terminais e toque em Novo terminal.',
        'Digite aqui o código de 8 letras e números que aparece.',
        'Pronto: o tablet aparece como Online no portal.',
      ].indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('${i + 1}.  $t', style: tText(l.body, color: c.ink, height: 1.5)),
        ),
    ]);
    final intro = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      heading,
      if (!keyboard) ...[SizedBox(height: l.small ? 16 : 24), steps],
    ]);

    return _Frame(
      child: LayoutBuilder(builder: (context, box) {
        // Lado a lado no tablet e no celular deitado; empilhado no celular em pé,
        // com o campo do código antes dos passos (a ação aparece sem rolar).
        final wide = box.maxWidth >= 700;
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Align(
              alignment: keyboard ? Alignment.topCenter : Alignment.center,
              child: wide
                  ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Expanded(child: intro), SizedBox(width: l.small ? 24 : 56), Expanded(child: card)])
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      heading,
                      SizedBox(height: l.gap),
                      card,
                      if (!keyboard) ...[SizedBox(height: l.gap), steps],
                    ]),
            ),
          ),
        );
      }),
    );
  }

  Widget _banner(ActivationFailed f) => switch (f.error) {
        ActivationError.network => const Notice(tone: Tone.warn, icon: Lucide.wifiOff, live: true, title: 'Sem internet.', text: 'O tablet precisa de conexão para ser ativado. Confira o Wi-Fi e tente de novo.'),
        ActivationError.rateLimited => Notice(
            tone: Tone.warn,
            icon: Lucide.triangleAlert,
            live: true,
            title: 'Muitas tentativas.',
            text: 'Aguarde ${_minutes(f.retryAfter)} antes de tentar de novo.',
          ),
        ActivationError.scopeInactive => const Notice(
            tone: Tone.error,
            icon: Lucide.triangleAlert,
            live: true,
            title: 'Estabelecimento desativado.',
            text: 'O código é válido, mas o estabelecimento ou a companhia deste terminal está desativado no portal. Peça ao RH para reativar.',
          ),
        ActivationError.unexpected => Notice(
            tone: Tone.error,
            icon: Lucide.triangleAlert,
            live: true,
            title: 'Não foi possível ativar agora.',
            text: 'Tente de novo em instantes. Se continuar, informe ao suporte o código ${f.requestId ?? 'ACTIVATION_UNEXPECTED'}.',
          ),
        ActivationError.invalidCode => const SizedBox.shrink(),
      };

  static String _minutes(Duration? d) {
    final m = ((d ?? const Duration(minutes: 1)).inSeconds / 60).ceil();
    return m <= 1 ? '1 minuto' : '$m minutos';
  }
}

class _ActivatingView extends StatelessWidget {
  const _ActivatingView({required this.step});
  final ActivationStep step;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    const labels = {
      ActivationStep.creatingKey: 'Chave de segurança criada neste tablet',
      ActivationStep.verifyingCode: 'Conferindo o código com o servidor',
      ActivationStep.downloadingConfig: 'Baixando a configuração do estabelecimento',
    };
    Widget row(ActivationStep s) {
      final done = s.index < step.index, now = s == step;
      final icon = done
          ? Container(width: 28, height: 28, decoration: BoxDecoration(color: c.successBg, shape: BoxShape.circle), child: Icon(Lucide.check, size: 18, color: c.success))
          : now
              ? SizedBox(width: 28, height: 28, child: Center(child: Spinner(size: 22, color: c.orange)))
              : Container(width: 28, height: 28, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.line, width: 2)));
      return Padding(
        padding: EdgeInsets.symmetric(vertical: l.small ? 8 : 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          icon,
          const SizedBox(width: 14),
          // Quebra linha em tela estreita em vez de estourar para o lado.
          Flexible(child: Padding(padding: const EdgeInsets.only(top: 2), child: Text(labels[s]!, style: tText(l.lead, weight: now ? 600 : 400, color: done || now ? c.ink : c.sub)))),
        ]),
      );
    }

    return _Frame(
      child: _ScrollCenter(
        child: Semantics(
          liveRegion: true,
          label: 'Ativando o tablet. ${labels[step]}',
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Ativando o tablet', textAlign: TextAlign.center, style: tText(l.small ? 24 : 28, weight: 700, color: c.ink)),
              const SizedBox(height: 8),
              Text('Leva alguns segundos. Não feche o app.', textAlign: TextAlign.center, style: tText(l.lead, color: c.sub)),
              SizedBox(height: l.gap),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: ActivationStep.values.map(row).toList()),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Margens e marca comuns às telas de ativação.
class _Frame extends StatelessWidget {
  const _Frame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = TerminalLayout.of(context);
    return SafeArea(
      child: Padding(
        padding: l.page,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Brand(), SizedBox(height: l.small ? 12 : 16), Expanded(child: child)]),
      ),
    );
  }
}

/// Centraliza quando cabe; rola quando não cabe (celular deitado).
class _ScrollCenter extends StatelessWidget {
  const _ScrollCenter({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(constraints: BoxConstraints(minHeight: box.maxHeight, minWidth: box.maxWidth), child: Center(child: child)),
        ),
      );
}
