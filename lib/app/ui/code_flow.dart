import 'dart:async';
import 'dart:typed_data';

import 'package:face_engine/face_engine.dart' show CameraFrame;
import 'package:flutter/material.dart';

import '../../features/face/application/use_cases/code_punch.dart';
import '../../features/face/application/use_cases/recognize_and_punch.dart';
import '../../features/face/domain/roster.dart';
import '../../features/punch/application/use_cases/register_punch.dart';
import 'face_camera.dart';
import 'theme.dart';
import 'widgets.dart';

/// O que a tela do código precisa (o [CodePunch] e o JPEG do motor facial).
class CodeActions {
  const CodeActions({required this.lookup, required this.alreadyRegistered, required this.punch, required this.jpeg, this.isLocked});
  final CodeLookup Function(String typed) lookup;

  /// Trava de tentativas em vigor (a tela abre já mostrando e sem teclas).
  final bool Function()? isLocked;
  final Future<AlreadyRegistered?> Function(CodeEntry entry) alreadyRegistered;
  final Future<RecognitionOutcome> Function(CodeEntry entry, Uint8List jpeg) punch;
  final Future<Uint8List> Function(CameraFrame frame) jpeg;
}

const codeNotFoundText = 'Código não encontrado';
const codeLockedText = 'Muitas tentativas. Tente de novo em 2 minutos.';
const noFaceText = 'Não deu para ver seu rosto, tente de novo';

enum _Step { keypad, confirm, capture, working }

/// Ponto por código: teclado de 6 dígitos → "Você é (nome)?" → contagem de 3 s
/// com a câmera → foto do último quadro em que havia um rosto. O código digitado
/// só vive neste widget até a conferência; nada dele é guardado. Parado por
/// [idleTimeout] no teclado, no "Você é?" ou no "tente de novo", volta ao rosto:
/// o tablet não fica preso nem com o nome de alguém na tela.
class CodeFlow extends StatefulWidget {
  const CodeFlow({
    super.key,
    required this.actions,
    required this.camera,
    required this.onDone,
    this.countdown = const Duration(seconds: 3),
    this.idleTimeout = const Duration(seconds: 30),
  });
  final CodeActions actions;
  final Widget Function(FrameHandler onFrame) camera;

  /// null = cancelado (nada gravado).
  final void Function(RecognitionOutcome? outcome) onDone;
  final Duration countdown;
  final Duration idleTimeout;

  @override
  State<CodeFlow> createState() => _CodeFlowState();
}

class _CodeFlowState extends State<CodeFlow> {
  var _step = _Step.keypad;
  var _typed = '';
  String? _error;
  CodeEntry? _entry;
  Timer? _timer;
  var _left = 0;
  AnalyzedFrame? _lastFace;
  var _noFace = false;
  var _closed = false;
  Timer? _idle;

  bool get _locked => widget.actions.isLocked?.call() ?? false;

  @override
  void initState() {
    super.initState();
    if (_locked) _error = codeLockedText;
    _touch();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _idle?.cancel();
    super.dispose();
  }

  /// Recomeça a contagem de inatividade (só onde a tela espera alguém).
  void _touch() {
    _idle?.cancel();
    _idle = Timer(widget.idleTimeout, () {
      if (mounted) _done(null);
    });
  }

  void _done(RecognitionOutcome? out) {
    if (_closed) return;
    _closed = true;
    _timer?.cancel();
    _idle?.cancel();
    widget.onDone(out);
  }

  void _digit(String d) {
    if (_typed.length >= 6 || _locked) return;
    _touch();
    setState(() {
      _typed += d;
      _error = null;
    });
    if (_typed.length == 6) _submit();
  }

  void _erase() {
    _touch();
    if (_typed.isEmpty) return;
    setState(() => _typed = _typed.substring(0, _typed.length - 1));
  }

  Future<void> _submit() async {
    final r = widget.actions.lookup(_typed);
    setState(() => _typed = '');
    switch (r) {
      case CodeNotFound():
        setState(() => _error = codeNotFoundText);
      case CodeLocked():
        setState(() => _error = codeLockedText);
      case CodeFound(:final entry):
        final recent = await widget.actions.alreadyRegistered(entry);
        if (!mounted) return;
        if (recent != null) return _done(recent);
        _touch();
        setState(() {
          _entry = entry;
          _step = _Step.confirm;
        });
    }
  }

  void _startCapture() {
    _timer?.cancel();
    _idle?.cancel();
    setState(() {
      _step = _Step.capture;
      _noFace = false;
      _lastFace = null;
      _left = widget.countdown.inSeconds;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _left--);
      if (_left <= 0) {
        t.cancel();
        _shoot();
      }
    });
  }

  Future<void> _onFrame(AnalyzedFrame af) async {
    if (_step == _Step.capture && !_noFace && af.faces.length == 1) _lastFace = af;
  }

  Future<void> _shoot() async {
    final f = _lastFace, e = _entry;
    if (f == null || e == null) {
      _touch();
      setState(() => _noFace = true);
      return;
    }
    setState(() => _step = _Step.working);
    RecognitionOutcome out;
    try {
      final jpeg = await widget.actions.jpeg(f.frame);
      out = await widget.actions.punch(e, jpeg);
    } catch (err) {
      reportFaceEngineError(err);
      out = const PunchNotRecorded(PunchRefused(PunchRefusal.invalidEvidence));
    }
    if (mounted) _done(out);
  }

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    if (_step == _Step.capture || _step == _Step.working) return _capture(context);
    return Container(
      decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(TerminalSize.radiusSurface)),
      padding: EdgeInsets.all(l.cardPadding),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Sempre à vista, no alto: sair do código e voltar ao rosto.
        Align(alignment: Alignment.centerRight, child: _cancel(context)),
        Expanded(
          child: LayoutBuilder(builder: (context, box) {
            _available = box.maxHeight;
            final content = ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: switch (_step) {
              _Step.keypad => _keypad(context),
              _ => _confirm(context),
            });
            // Só num celular muito baixo o teclado não cabe: aí rola.
            return Center(child: box.maxHeight < _keypadMinHeight ? SingleChildScrollView(child: content) : content);
          }),
        ),
      ]),
    );
  }

  /// Altura disponível para o conteúdo (define o tamanho das teclas).
  double _available = 0;
  static const _keypadFixed = 200.0; // título, dígitos e linha da mensagem
  static const _keypadMinHeight = _keypadFixed + 4 * 60.0;

  Widget _cancel(BuildContext context) {
    final c = TerminalColors.of(context);
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        onPressed: () => _done(null),
        icon: Icon(Icons.close, color: c.ink),
        label: Text('Cancelar', style: tText(20, weight: 700, color: c.ink)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: c.line),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusButton)),
        ),
      ),
    );
  }

  Widget _keypad(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    // Quatro fileiras de teclas dividem o que sobra da altura (entre 56 e 96).
    final keyHeight = ((_available - _keypadFixed) / 4 - 12).clamp(l.small ? 48.0 : 56.0, 96.0);
    Widget key(String label, {VoidCallback? onTap, Key? k}) => Padding(
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            height: keyHeight,
            child: OutlinedButton(
              key: k,
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: c.ink,
                side: BorderSide(color: c.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusButton)),
              ),
              child: Text(label, style: tText(label.length == 1 ? 28 : 18, weight: 700, color: c.ink)),
            ),
          ),
        );
    final locked = _locked;
    Widget digit(int d) => Expanded(child: key('$d', onTap: locked ? null : () => _digit('$d'), k: ValueKey('digit-$d')));
    final slots = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 6; i++)
          Container(
            width: 40,
            height: 52,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: i < _typed.length ? c.ink : c.line, width: 3))),
            child: Text(i < _typed.length ? '•' : '', style: tText(30, weight: 800, color: c.ink)),
          ),
      ],
    );
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Digite seu código', textAlign: TextAlign.center, style: tText(l.small ? 22 : 28, weight: 700, color: c.ink)),
      const SizedBox(height: 16),
      slots,
      SizedBox(
        height: 40,
        child: Center(
          child: Semantics(liveRegion: true, child: Text(_error ?? '', textAlign: TextAlign.center, style: tText(18, weight: 600, color: c.error))),
        ),
      ),
      for (final row in const [
        [1, 2, 3],
        [4, 5, 6],
        [7, 8, 9],
      ])
        Row(children: [for (final d in row) digit(d)]),
      Row(children: [
        Expanded(child: key('Apagar', onTap: _erase)),
        digit(0),
        const Expanded(child: SizedBox()),
      ]),
    ]);
  }

  Widget _confirm(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Você é ${_entry!.displayName}?', textAlign: TextAlign.center, style: tText(l.small ? 26 : 34, weight: 800, color: c.ink, height: 1.2)),
      const SizedBox(height: 12),
      Text('Depois do Sim, olhe para a câmera: o tablet tira uma foto para o RH conferir.', textAlign: TextAlign.center, style: tText(l.lead, color: c.sub, height: 1.4)),
      const SizedBox(height: 24),
      PrimaryButton(label: 'Sim', onPressed: _startCapture),
      const SizedBox(height: 12),
      SizedBox(
        height: l.button,
        child: OutlinedButton(
          onPressed: () {
            _touch();
            setState(() {
              _entry = null;
              _step = _Step.keypad;
            });
          },
          style: OutlinedButton.styleFrom(side: BorderSide(color: c.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusButton))),
          child: Text('Não', style: tText(20, weight: 700, color: c.ink)),
        ),
      ),
    ]);
  }

  Widget _capture(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    final String text = _step == _Step.working
        ? 'Registrando…'
        : _noFace
            ? noFaceText
            : 'Olhe para a câmera — $_left';
    return ClipRRect(
      borderRadius: BorderRadius.circular(TerminalSize.radiusSurface),
      child: Stack(fit: StackFit.expand, children: [
        widget.camera(_onFrame),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            margin: EdgeInsets.all(l.small ? 12 : 20),
            padding: EdgeInsets.symmetric(horizontal: l.small ? 16 : 24, vertical: l.small ? 10 : 14),
            decoration: BoxDecoration(color: c.cameraScrim, borderRadius: BorderRadius.circular(TerminalSize.radiusField)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Semantics(liveRegion: true, child: Text(text, textAlign: TextAlign.center, style: tText(l.small ? 18 : 24, weight: 600, color: c.onCamera))),
              if (_noFace) ...[
                const SizedBox(height: 12),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  FilledButton(onPressed: _startCapture, child: Text('Tentar de novo', style: tText(18, weight: 700))),
                  const SizedBox(width: 12),
                  TextButton(onPressed: () => _done(null), child: Text('Cancelar', style: tText(18, weight: 600, color: c.onCamera))),
                ]),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}
