import 'package:flutter/material.dart';

import 'theme.dart';

/// Marca no canto superior (protótipo aprovado).
class Brand extends StatelessWidget {
  const Brand({super.key});

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 40, height: 40, decoration: BoxDecoration(color: c.orange, borderRadius: BorderRadius.circular(12))),
      const SizedBox(width: 12),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Casa do Futuro', style: tText(20, weight: 700, color: c.ink)),
        Text('Terminal de ponto', style: tText(14, color: c.sub)),
      ]),
    ]);
  }
}

enum Tone { info, warn, error, success }

class Notice extends StatelessWidget {
  const Notice({super.key, required this.tone, required this.icon, required this.title, required this.text, this.live = false});
  final Tone tone;
  final IconData icon;
  final String title;
  final String text;

  /// Anuncia ao leitor de tela quando aparece (erros e mudanças de estado).
  final bool live;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    final size = l.small ? 15.0 : 17.0;
    final (bg, fg, border) = switch (tone) {
      Tone.info => (c.paper, c.ink, c.line),
      Tone.warn => (c.orangeSoft, c.warn, Colors.transparent),
      Tone.error => (c.errorSoft, c.error, Colors.transparent),
      Tone.success => (c.successBg, c.success, Colors.transparent),
    };
    return Semantics(
      liveRegion: live,
      child: Container(
        padding: l.small ? const EdgeInsets.symmetric(horizontal: 16, vertical: 14) : const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(color: bg, border: Border.all(color: border), borderRadius: BorderRadius.circular(TerminalSize.radiusField)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: l.small ? 20 : 24, color: fg)),
          SizedBox(width: l.small ? 10 : 14),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: '$title ', style: tText(size, weight: 700, color: fg, height: 1.45)),
                TextSpan(text: text, style: tText(size, color: fg, height: 1.45)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Botão laranja de 64 px (toque com o dedo). Aperta levemente; sem animação
/// com movimento reduzido.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.busy = false});
  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  var _down = false;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final enabled = widget.onPressed != null && !widget.busy;
    return Listener(
      onPointerDown: (_) => enabled ? setState(() => _down = true) : null,
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: AnimatedScale(
      scale: _down ? .98 : 1,
      duration: TerminalMotion.of(context, const Duration(milliseconds: 80)),
      child: SizedBox(
        height: TerminalLayout.of(context).button,
        width: double.infinity,
        child: FilledButton(
          onPressed: enabled ? widget.onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: c.orange,
            foregroundColor: c.onOrange,
            disabledBackgroundColor: c.orange.withValues(alpha: .5),
            disabledForegroundColor: c.onOrange.withValues(alpha: .6),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusButton)),
            textStyle: tText(20, weight: 700),
          ).copyWith(overlayColor: WidgetStatePropertyAll(c.onOrange.withValues(alpha: .06))),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (widget.busy) ...[const Spinner(size: 22), const SizedBox(width: 10)],
            Text(widget.label),
          ]),
        ),
      ),
    ));
  }
}

/// Indicador de progresso circular. Com movimento reduzido, fica parado.
class Spinner extends StatefulWidget {
  const Spinner({super.key, this.size = 24, this.color});
  final double size;
  final Color? color;

  @override
  State<Spinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<Spinner> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 1));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.of(context).disableAnimations ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
        turns: _c,
        child: Icon(Lucide.loaderCircle, size: widget.size, color: widget.color ?? DefaultTextStyle.of(context).style.color),
      );
}
