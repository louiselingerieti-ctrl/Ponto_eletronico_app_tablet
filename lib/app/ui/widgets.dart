import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'theme.dart';

/// Logo da Casa do Futuro: o mesmo vetor do portal (public/brand-mark.svg,
/// caixa 240×240), desenhado aqui para não depender de pacote de SVG.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _MarkPainter(TerminalColors.of(context))));
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.c);
  final TerminalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 240);
    canvas.drawCircle(const Offset(120, 120), 116, Paint()..color = c.markDisc);
    Path poly(List<double> xy) {
      final p = Path()..moveTo(xy[0], xy[1]);
      for (var i = 2; i < xy.length; i += 2) {
        p.lineTo(xy[i], xy[i + 1]);
      }
      return p..close();
    }
    canvas.drawPath(poly([88, 50, 153, 50, 153, 73, 90, 73, 90, 120, 153, 120, 153, 143, 69, 143, 69, 62]), Paint()..color = c.markInk);
    canvas.drawPath(poly([71, 140, 92, 140, 71, 185]), Paint()..color = c.markFlag);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => false;
}

/// A empresa do terminal (nome e logo), recebida do servidor depois da ativação.
/// Sem ela (antes de ativar, ou servidor que ainda não manda) fica a marca padrão.
class CompanyBrand extends InheritedWidget {
  const CompanyBrand({super.key, required this.name, required this.logo, required super.child});
  final String name;
  final Uint8List? logo;

  static CompanyBrand? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<CompanyBrand>();

  @override
  bool updateShouldNotify(CompanyBrand old) => old.name != name || !identical(old.logo, logo);
}

/// Logo da empresa num quadro claro (qualquer logo fica visível, até na faixa
/// escura). Imagem que não abre: volta para a marca padrão.
class CompanyLogoMark extends StatelessWidget {
  const CompanyLogoMark({super.key, required this.bytes, this.size = 40});
  final Uint8List bytes;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(size * .08),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(size * .22)),
          child: Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true, errorBuilder: (_, _, _) => BrandMark(size: size * .84)),
        ),
      );
}

/// Marca com nome (como no portal): a da empresa do terminal, quando já
/// recebida; senão a padrão. `onDark`: sobre a faixa escura do topo.
class Brand extends StatelessWidget {
  const Brand({super.key, this.onDark = false});
  final bool onDark;

  static const defaultName = 'Casa do Futuro';

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final small = TerminalLayout.of(context).small;
    final company = CompanyBrand.maybeOf(context);
    final name = company == null || company.name.isEmpty ? defaultName : company.name;
    final logo = company?.logo;
    final size = small ? 34.0 : 40.0;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (logo != null) CompanyLogoMark(bytes: logo, size: size) else BrandMark(size: size),
      const SizedBox(width: 12),
      ConstrainedBox(
        constraints: BoxConstraints(maxWidth: small ? 220 : 360),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: tText(small ? 15 : 17, weight: 800, color: onDark ? c.navText : c.ink, height: 1.2)),
          Text('Terminal de ponto', style: tText(small ? 12 : 13, color: onDark ? c.navMuted : c.sub, height: 1.3)),
        ]),
      ),
    ]);
  }
}

/// Faixa escura do topo, na cor da barra lateral do portal: marca à esquerda e,
/// à direita, o que identifica o tablet (situação, local).
class TopBar extends StatelessWidget {
  const TopBar({super.key, this.trailing = const []});
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    return ColoredBox(
      color: c.nav,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: l.page.left, vertical: l.small ? 10 : 14),
          child: Row(children: [
            const Brand(onDark: true),
            const SizedBox(width: 16),
            Expanded(
              child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                for (final (i, w) in trailing.indexed) ...[if (i > 0) const SizedBox(width: 10), Flexible(child: w)],
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Página do terminal: faixa do topo + conteúdo com as margens da tela.
class TerminalPage extends StatelessWidget {
  const TerminalPage({super.key, required this.child, this.trailing = const []});
  final Widget child;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final l = TerminalLayout.of(context);
    final p = l.page;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopBar(trailing: trailing),
      Expanded(
        child: SafeArea(
          top: false,
          child: Padding(padding: EdgeInsets.fromLTRB(p.left, l.small ? 16 : 28, p.right, p.bottom), child: child),
        ),
      ),
    ]);
  }
}

enum BadgeTone { neutral, success, warn, error, brand }

/// Selo com bolinha (o Badge `dot` do portal): situação viva, como Conectado.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.tone, required this.label, this.onDark = false});
  final BadgeTone tone;
  final String label;

  /// Sobre a faixa escura: fundo neutro escuro, bolinha na cor do tom.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final (bg, fg) = switch (tone) {
      BadgeTone.neutral => (c.paperMuted, c.sub),
      BadgeTone.success => (c.successBg, c.success),
      BadgeTone.warn => (c.warnSoft, c.warn),
      BadgeTone.error => (c.errorSoft, c.error),
      BadgeTone.brand => (c.orangeSoft, c.orangeStrong),
    };
    final dot = onDark
        ? switch (tone) { BadgeTone.success => TerminalColors.dark.success, BadgeTone.warn => TerminalColors.dark.warn, BadgeTone.error => TerminalColors.dark.error, BadgeTone.brand => c.orange, BadgeTone.neutral => c.navMuted }
        : fg;
    final small = TerminalLayout.of(context).small;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: small ? 10 : 12, vertical: small ? 5 : 6),
        decoration: BoxDecoration(color: onDark ? c.navActive : bg, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: tText(small ? 13 : 14, weight: 600, color: onDark ? c.navText : fg))),
        ]),
      ),
    );
  }
}

/// Rótulo pequeno em maiúsculas (os títulos de coluna e de seção do portal).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(), style: tText(TerminalLayout.of(context).small ? 12 : 13, weight: 700, color: TerminalColors.of(context).sub, spacing: 0.8));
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
      Tone.warn => (c.warnSoft, c.warn, Colors.transparent),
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
