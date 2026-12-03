import 'dart:async';
import 'dart:typed_data';

import 'package:face_engine/face_engine.dart' show CameraFrame;
import 'package:flutter/material.dart';

import '../../features/face/application/use_cases/code_punch.dart';
import '../../features/face/application/use_cases/recognize_and_punch.dart';
import '../../features/face/domain/roster.dart';
import '../../features/punch/application/use_cases/register_punch.dart';
import 'face_camera.dart';
import 'status_screen.dart' show hourMinute;
import 'theme.dart';
import 'widgets.dart';

/// O que a tela do código precisa (o [CodePunch] e o JPEG do motor facial).
class CodeActions {
  const CodeActions({required this.lookup, required this.alreadyRegistered, required this.punch, required this.jpeg, this.isLocked});

  /// Pode demorar: quando o código não está no tablet, o [CodePunch] busca o roster no servidor antes de responder.
  final FutureOr<CodeLookup> Function(String typed) lookup;

  /// Trava de tentativas em vigor (a tela abre já mostrando e sem teclas).
  final bool Function()? isLocked;
  final Future<AlreadyRegistered?> Function(CodeEntry entry) alreadyRegistered;
  final Future<RecognitionOutcome> Function(CodeEntry entry, Uint8List jpeg) punch;
  final Future<Uint8List> Function(CameraFrame frame) jpeg;
}

const codeNotFoundText = 'Código não encontrado';
const codeLockedText = 'Muitas tentativas. Tente de novo em 2 minutos.';
const codeCheckingText = 'Conferindo o código…';
const codeCheckFailedText = 'Não deu para conferir o código. Tente de novo.';

/// Aviso no próprio teclado (o painel lateral também mostra): a pessoa olha para cá.
String alreadyRegisteredText(DateTime at) => 'Ponto já registrado às ${hourMinute(at)}. Aguarde alguns minutos.';
const noFaceText = 'Não deu para ver seu rosto, tente de novo';
const captureUnavailableText = 'O reconhecimento facial está indisponível neste tablet. Chame o suporte.';

/// Tamanho do código do terminal (4 dígitos; o servidor e o portal usam o mesmo).
const _codeLength = 4;

enum _Step { keypad, confirm, capture, working }

/// Ponto por código + foto, na forma de painel escuro (como o teclado do PIN):
/// teclado de 4 dígitos → confirmar com ✓ → "Você é (nome)?" → contagem de 3 s
/// com a câmera → foto do último quadro em que havia um rosto.
///
/// O teclado nunca rola: as fileiras de teclas dividem a altura que sobra
/// abaixo do cabeçalho, então ele cabe inteiro em qualquer tela de tablet.
///
/// O código digitado só vive neste widget até a conferência; nada dele é
/// guardado. Parado por [idleTimeout] no teclado ou no "Você é?", volta ao
/// teclado limpo (nunca ao rosto, e sem gravar nada).
class CodeFlow extends StatefulWidget {
  const CodeFlow({
    super.key,
    required this.actions,
    required this.camera,
    required this.onDone,
    this.canCapture = true,
    this.countdown = const Duration(seconds: 3),
    this.idleTimeout = const Duration(seconds: 30),
  });
  final CodeActions actions;
  final Widget Function(FrameHandler onFrame) camera;

  /// Falso quando o motor facial não está pronto: a foto não pode ser tirada.
  final bool canCapture;

  /// Chamado com o resultado de cada batida concluída. Depois disso o teclado volta limpo.
  final void Function(RecognitionOutcome outcome) onDone;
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
  Timer? _idle, _unlock;

  /// Aviso neutro no teclado (conferindo, ponto já registrado); [_error] é o vermelho.
  String? _info;

  /// Conferindo o código (pode estar buscando o roster no servidor): ✓ e teclas esperam.
  var _checking = false;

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
    _unlock?.cancel();
    super.dispose();
  }

  /// Recomeça a contagem de inatividade (só onde a tela espera alguém).
  void _touch() {
    _idle?.cancel();
    _idle = Timer(widget.idleTimeout, () {
      if (mounted) _reset();
    });
  }

  /// Volta ao teclado limpo, sem gravar nada.
  void _reset() {
    _timer?.cancel();
    _idle?.cancel();
    if (!mounted) return;
    setState(() {
      _step = _Step.keypad;
      _typed = '';
      _entry = null;
      _noFace = false;
      _lastFace = null;
      _checking = false;
      _info = null;
      _error = _locked ? codeLockedText : null;
    });
    _touch();
  }

  /// Mostra o resultado da conferência no teclado e libera as teclas.
  void _show({String? error, String? info}) {
    _touch();
    setState(() {
      _checking = false;
      _error = error;
      _info = info;
    });
  }

  /// Quando a trava acaba, o teclado volta a responder sozinho (sem esperar um toque).
  void _wakeAt(DateTime until) {
    _unlock?.cancel();
    final left = until.difference(DateTime.now());
    final wait = left < const Duration(seconds: 1) ? const Duration(seconds: 1) : (left > const Duration(minutes: 2) ? const Duration(minutes: 2) : left);
    _unlock = Timer(wait, () {
      if (mounted && _step == _Step.keypad) _reset();
    });
  }

  /// Entrega o resultado da batida à tela e volta ao teclado limpo.
  void _finish(RecognitionOutcome out) {
    widget.onDone(out);
    _reset();
  }

  void _digit(String d) {
    if (_typed.length >= _codeLength || _locked || _checking) return;
    _touch();
    setState(() {
      _typed += d;
      _error = null;
      _info = null;
    });
  }

  void _erase() {
    _touch();
    if (_typed.isEmpty) return;
    setState(() => _typed = _typed.substring(0, _typed.length - 1));
  }

  /// Confere o código. Toda saída deixa um aviso no teclado: nunca limpa calado.
  Future<void> _submit() async {
    if (_typed.length != _codeLength || _locked || _checking) return;
    final typed = _typed;
    setState(() {
      _typed = '';
      _checking = true;
      _error = null;
      _info = codeCheckingText;
    });
    try {
      final r = await widget.actions.lookup(typed);
      if (!mounted) return;
      switch (r) {
        case CodeNotFound():
          _show(error: codeNotFoundText);
        case CodeLocked(:final until):
          _show(error: codeLockedText);
          _wakeAt(until);
        case CodeFound(:final entry):
          final recent = await widget.actions.alreadyRegistered(entry);
          if (!mounted) return;
          if (recent != null) {
            _finish(recent);
            setState(() => _info = alreadyRegisteredText(recent.at));
            return;
          }
          _touch();
          setState(() {
            _checking = false;
            _info = null;
            _entry = entry;
            _step = _Step.confirm;
          });
      }
    } catch (_) {
      if (mounted) _show(error: codeCheckFailedText);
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
    if (mounted) _finish(out);
  }

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    if (_step == _Step.capture || _step == _Step.working) return _capture(context);
    return Container(
      decoration: BoxDecoration(color: c.nav, borderRadius: BorderRadius.circular(TerminalSize.radiusSurface)),
      padding: EdgeInsets.all(l.small ? 12 : 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          // Ocupa a altura do painel: o teclado reparte o espaço, sem rolagem.
          child: SizedBox.expand(
            child: switch (_step) {
              _Step.keypad => _keypad(context),
              _ => Center(child: _confirm(context)),
            },
          ),
        ),
      ),
    );
  }

  /// Vermelho legível sobre o painel escuro.
  static const _errorOnDark = Color(0xFFFF8A80);

  Widget _keypad(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    final locked = _locked;
    final canConfirm = !locked && !_checking && _typed.length == _codeLength;
    // Travado sem aviso na tela (a trava veio de outra tentativa): o aviso aparece mesmo assim.
    final error = _error ?? (locked ? codeLockedText : null);
    final message = error ?? _info ?? '';

    // Cada tecla ocupa o espaço da sua célula (sem altura fixa, para não estourar).
    Widget key(Widget label, {VoidCallback? onTap, Key? k, Color? bg, String? semantics}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Semantics(
              button: true,
              label: semantics,
              child: SizedBox.expand(child: OutlinedButton(
                key: k,
                onPressed: onTap,
                style: OutlinedButton.styleFrom(
                  backgroundColor: bg ?? c.navActive,
                  foregroundColor: c.navText,
                  disabledBackgroundColor: c.navActive.withValues(alpha: .45),
                  disabledForegroundColor: c.navMuted,
                  side: BorderSide.none,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusButton)),
                ),
                child: label,
              )),
            ),
          ),
        );
    Widget digit(int d) => key(Text('$d', style: tText(l.small ? 24 : 28, weight: 700, color: c.navText)), onTap: locked ? null : () => _digit('$d'), k: ValueKey('digit-$d'));

    final field = Container(
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.navActive,
        border: Border.all(color: c.navMuted.withValues(alpha: .5), width: 1.5),
        borderRadius: BorderRadius.circular(TerminalSize.radiusField),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < _codeLength; i++)
            Container(
              width: 34,
              height: 40,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: i < _typed.length ? c.navText : c.navMuted, width: 2))),
              child: Text(i < _typed.length ? '•' : '', style: tText(28, weight: 800, color: c.navText)),
            ),
        ],
      ),
    );

    Widget rowOf(List<Widget> keys) => Expanded(child: Row(children: keys));

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Insira seu código', textAlign: TextAlign.center, style: tText(l.small ? 22 : 28, weight: 700, color: c.navText)),
      const SizedBox(height: 4),
      Text('Depois, o tablet tira uma foto do seu rosto.', textAlign: TextAlign.center, style: tText(l.small ? 14 : 16, color: c.navMuted, height: 1.3)),
      const SizedBox(height: 10),
      field,
      // Aviso em letra grande e com espaço para duas linhas: quem está no teclado precisa ver.
      SizedBox(
        height: 52,
        child: Center(
          child: Semantics(
            liveRegion: true,
            child: Text(
              message,
              key: const ValueKey('code-message'),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: tText(l.small ? 16 : 19, weight: 700, height: 1.25, color: error != null ? _errorOnDark : c.navText),
            ),
          ),
        ),
      ),
      // As quatro fileiras de teclas dividem o que sobra da altura.
      rowOf([digit(1), digit(2), digit(3)]),
      rowOf([digit(4), digit(5), digit(6)]),
      rowOf([digit(7), digit(8), digit(9)]),
      rowOf([
        key(const Icon(Icons.close, size: 28, color: Colors.white), onTap: locked ? null : _erase, k: const ValueKey('erase'), bg: c.error, semantics: 'Apagar'),
        digit(0),
        key(const Icon(Icons.check, size: 30, color: Colors.white), onTap: canConfirm ? _submit : null, k: const ValueKey('confirm'), bg: c.success, semantics: 'Confirmar código'),
      ]),
    ]);
  }

  Widget _confirm(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Você é ${_entry!.displayName}?', textAlign: TextAlign.center, style: tText(l.small ? 26 : 34, weight: 800, color: c.navText, height: 1.2)),
      const SizedBox(height: 12),
      if (widget.canCapture)
        Text('Depois do Sim, olhe para a câmera: o tablet tira uma foto para o RH conferir.', textAlign: TextAlign.center, style: tText(l.lead, color: c.navMuted, height: 1.4))
      else
        Notice(tone: Tone.error, icon: Icons.warning_amber_rounded, title: 'Sem foto.', text: captureUnavailableText),
      const SizedBox(height: 24),
      if (widget.canCapture) ...[
        PrimaryButton(label: 'Sim', onPressed: _startCapture),
        const SizedBox(height: 12),
      ],
      SizedBox(
        height: l.button,
        child: OutlinedButton(
          onPressed: _reset,
          style: OutlinedButton.styleFrom(
            foregroundColor: c.navText,
            side: BorderSide(color: c.navMuted),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusButton)),
          ),
          child: Text('Não', style: tText(20, weight: 700, color: c.navText)),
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
                  TextButton(onPressed: _reset, child: Text('Cancelar', style: tText(18, weight: 600, color: c.onCamera))),
                ]),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}
