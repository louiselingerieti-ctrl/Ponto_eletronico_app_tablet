import 'dart:async';

import 'package:face_engine/core.dart';
import 'package:flutter/material.dart';

import '../../features/face/application/ports/face_api.dart';
import '../../features/face/application/use_cases/enroll_face.dart';
import '../../features/face/domain/enrollment_code.dart';
import '../../features/face/domain/face_policy.dart';
import 'activation_screen.dart' show ActivationCodeFormatter;
import 'face_camera.dart';
import 'face_flow.dart';
import 'theme.dart';
import 'widgets.dart';

enum _Step { code, claiming, confirm, capture, sending, done }

/// Mensagem para cada falha do cadastro.
String enrollmentErrorText(EnrollmentFailure f) => switch (f.error) {
      EnrollmentError.invalidCode => 'Código inválido ou expirado. Confira com o RH ou peça um código novo no portal.',
      EnrollmentError.rateLimited => 'Muitas tentativas. Aguarde ${((f.retryAfter?.inSeconds ?? 600) / 60).ceil()} minutos antes de tentar de novo.',
      EnrollmentError.network => 'Sem internet. O cadastro precisa de conexão; tente de novo quando ela voltar.',
      EnrollmentError.expired => 'O cadastro venceu (10 minutos). Peça um código novo ao RH.',
      EnrollmentError.rejected => 'O servidor não aceitou o rosto. Tente de novo; se repetir, chame o suporte.',
      EnrollmentError.blocked => 'Este tablet não pode cadastrar agora. Procure o RH.',
      EnrollmentError.unexpected => 'Não foi possível cadastrar. Tente de novo; se repetir, chame o suporte${f.code == null ? '' : ' (${f.code})'}.',
    };

/// Cadastro presencial: código do RH → claim → mostra o nome → prova de vida +
/// 5 amostras boas → média normalizada → complete → baixa o roster.
/// Nenhuma imagem é gravada: só os vetores, em memória, até o envio.
class EnrollScreen extends StatefulWidget {
  const EnrollScreen({
    super.key,
    required this.camera,
    required this.embed,
    required this.claim,
    required this.complete,
    required this.onClose,
  });

  final Widget Function(FrameHandler onFrame) camera;
  final Embedder embed;
  final Future<EnrollmentClaim> Function(String code) claim;
  final Future<void> Function(EnrollmentClaim claim, List<FaceVector> samples) complete;
  final VoidCallback onClose;

  @override
  State<EnrollScreen> createState() => _EnrollScreenState();
}

class _EnrollScreenState extends State<EnrollScreen> {
  static const _sampleGapMs = 350, _lostMs = 1000;
  final _code = TextEditingController();
  var _step = _Step.code;
  EnrollmentFailure? _error;
  String? _errorForCode;
  EnrollmentClaim? _claim;

  LivenessCheck _live = newLivenessCheck();
  final _samples = <FaceVector>[];
  var _livePassed = false, _busy = false;
  int _lastSampleAt = 0, _lastFaceAt = 0;
  String _message = 'Olhe para o tablet';
  Timer? _closeTimer;

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _code.dispose();
    _closeTimer?.cancel();
    _samples.clear();
    super.dispose();
  }

  Future<void> _submitCode() async {
    if (!EnrollmentCode.isComplete(_code.text) || _step != _Step.code) return;
    setState(() {
      _step = _Step.claiming;
      _error = null;
    });
    try {
      final c = await widget.claim(_code.text);
      if (!mounted) return;
      setState(() {
        _claim = c;
        _step = _Step.confirm;
      });
    } on EnrollmentFailure catch (f) {
      if (!mounted) return;
      setState(() {
        _error = f;
        _errorForCode = _code.text;
        _step = _Step.code;
      });
    }
  }

  void _restartCapture([String? message]) {
    _live = newLivenessCheck();
    _samples.clear();
    _livePassed = false;
    _lastSampleAt = 0;
    _message = message ?? 'Olhe para o tablet';
  }

  void _startCapture() => setState(() {
        _restartCapture();
        _step = _Step.capture;
      });

  Future<void> _onFrame(AnalyzedFrame af) async {
    if (_step != _Step.capture || _busy) return;
    // O prazo do claim (10 min) é conferido pelo servidor: o relógio do tablet pode estar errado.
    final claim = _claim!;
    // A mesma pessoa do começo ao fim: sumiu ou entrou outra, recomeça do zero.
    if (af.faces.length == 1) _lastFaceAt = af.atMs;
    if (_livePassed && (af.faces.length > 1 || af.atMs - _lastFaceAt > _lostMs)) {
      setState(() => _restartCapture(af.faces.length > 1 ? 'Uma pessoa por vez. Vamos recomeçar.' : 'O rosto saiu da câmera. Vamos recomeçar.'));
      return;
    }
    if (!_livePassed) {
      final st = _live.onFrame(af.faces, af.atMs);
      if (st is Failed) {
        setState(() => _restartCapture(livenessMessage(st)));
        return;
      }
      if (st is Passed) {
        _livePassed = true;
        _lastFaceAt = af.atMs;
        setState(() => _message = 'Ótimo. Agora fique de frente…');
      } else {
        final m = livenessMessage(st);
        if (m != _message) setState(() => _message = m);
      }
      return;
    }
    final issue = const QualityRules().check(af.faces);
    if (issue != null) {
      final m = qualityMessage[issue]!;
      if (m != _message) setState(() => _message = m);
      return;
    }
    if (af.atMs - _lastSampleAt < _sampleGapMs) return;
    _busy = true;
    try {
      final v = await widget.embed(af, af.faces.single.landmarks!);
      if (!mounted || _step != _Step.capture || !_livePassed) return;
      _samples.add(v);
      _lastSampleAt = af.atMs;
      if (_samples.length < FacePolicy.enrollmentSamples) {
        setState(() => _message = 'Amostra ${_samples.length} de ${FacePolicy.enrollmentSamples} — mexa um pouco a cabeça');
        return;
      }
      setState(() => _step = _Step.sending);
      try {
        await widget.complete(claim, List.of(_samples));
        if (!mounted) return;
        setState(() => _step = _Step.done);
        _closeTimer = Timer(const Duration(seconds: 6), widget.onClose);
      } on EnrollmentFailure catch (f) {
        if (mounted) setState(() => _fail(f));
      } finally {
        _samples.clear();
      }
    } catch (_) {
      // Quadro que não deu vetor: tenta o próximo.
    } finally {
      _busy = false;
    }
  }

  void _fail(EnrollmentFailure f) {
    _samples.clear();
    _error = f;
    _errorForCode = null;
    _claim = null;
    _code.clear();
    _step = _Step.code;
  }

  @override
  Widget build(BuildContext context) {
    final l = TerminalLayout.of(context);
    return SafeArea(
      child: Padding(
        padding: l.page,
        child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 840;
          final capture = _step == _Step.capture;
          final panel = _panel(context);
          if (!capture) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: panel)),
              ),
            );
          }
          final cam = _cameraView(context);
          if (wide) {
            return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: cam),
              SizedBox(width: l.gap),
              SizedBox(width: box.maxWidth < 1100 ? 380 : 440, child: SingleChildScrollView(child: panel)),
            ]);
          }
          return SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(height: (box.maxHeight * .55).clamp(220.0, 520.0), child: cam),
              SizedBox(height: l.gap),
              panel,
            ]),
          );
        }),
      ),
    );
  }

  Widget _cameraView(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(TerminalSize.radiusSurface),
      child: Stack(fit: StackFit.expand, children: [
        widget.camera(_onFrame),
        Align(
          alignment: Alignment.bottomCenter,
          child: Semantics(
            liveRegion: true,
            child: Container(
              margin: EdgeInsets.all(l.small ? 12 : 20),
              padding: EdgeInsets.symmetric(horizontal: l.small ? 16 : 24, vertical: l.small ? 10 : 14),
              decoration: BoxDecoration(color: c.cameraScrim, borderRadius: BorderRadius.circular(TerminalSize.radiusField)),
              child: Text(_message, textAlign: TextAlign.center, style: tText(l.small ? 18 : 24, weight: 600, color: c.onCamera)),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _panel(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    Widget title(String t) => Text(t, style: tText(l.title, weight: 700, color: c.ink, height: 1.15));
    Widget lead(String t) => Text(t, style: tText(l.lead, color: c.sub, height: 1.5));
    final cancel = TextButton(
      onPressed: _step == _Step.sending || _step == _Step.claiming ? null : widget.onClose,
      style: TextButton.styleFrom(foregroundColor: c.sub, minimumSize: const Size(TerminalSize.minTouch, TerminalSize.minTouch)),
      child: Text(_step == _Step.done ? 'Voltar ao ponto' : 'Cancelar', style: tText(17, weight: 600)),
    );
    final gap = SizedBox(height: l.small ? 14 : 22);

    final List<Widget> body;
    switch (_step) {
      case _Step.code || _Step.claiming:
        final codeError = _error != null && (_error!.error != EnrollmentError.invalidCode || _errorForCode == _code.text) ? _error : null;
        body = [
          title('Cadastrar rosto'),
          gap,
          lead('Digite o código de cadastro que o RH gerou no portal para você. Ele vale 30 minutos e só pode ser usado uma vez.'),
          gap,
          TextField(
            controller: _code,
            textAlign: TextAlign.center,
            maxLength: 9,
            autocorrect: false,
            enableSuggestions: false,
            enabled: _step == _Step.code,
            keyboardType: TextInputType.visiblePassword,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [ActivationCodeFormatter()],
            onSubmitted: (_) => _submitCode(),
            style: tText(l.codeSize, weight: 700, color: c.ink, spacing: l.codeSpacing, features: const [FontFeature.tabularFigures()]),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'XXXX-XXXX',
              hintStyle: tText(l.codeSize, weight: 700, color: c.sub.withValues(alpha: .7), spacing: l.codeSpacing),
              filled: true,
              fillColor: c.paper,
              contentPadding: EdgeInsets.symmetric(vertical: l.small ? 12 : 18),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusField), borderSide: BorderSide(color: codeError != null ? c.error : c.line, width: 2)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusField), borderSide: BorderSide(color: codeError != null ? c.error : c.orange, width: 2)),
            ),
          ),
          if (codeError != null) ...[const SizedBox(height: 10), Semantics(liveRegion: true, child: Text(enrollmentErrorText(codeError), style: tText(l.small ? 15 : 17, weight: 600, color: c.error)))],
          gap,
          PrimaryButton(label: 'Continuar', busy: _step == _Step.claiming, onPressed: EnrollmentCode.isComplete(_code.text) ? _submitCode : null),
        ];
      case _Step.confirm:
        body = [
          title('Cadastro de ${_claim!.displayName}'),
          gap,
          lead('Confira se é você. Depois, olhe para a câmera, vire o rosto para um lado e volte, e fique de frente até o tablet colher ${FacePolicy.enrollmentSamples} amostras. Nenhuma foto é guardada.'),
          gap,
          PrimaryButton(label: 'Começar', onPressed: _startCapture),
        ];
      case _Step.capture:
        body = [
          Text('Cadastrando', style: tText(l.small ? 15 : 17, color: c.sub)),
          const SizedBox(height: 4),
          Text(_claim!.displayName, style: tText(l.small ? 26 : 34, weight: 700, color: c.ink, height: 1.15)),
          gap,
          _progress(context, 'Prova de vida (virar o rosto)', _livePassed),
          const SizedBox(height: 10),
          _progress(context, 'Amostras: ${_samples.length} de ${FacePolicy.enrollmentSamples}', _samples.length >= FacePolicy.enrollmentSamples),
          gap,
          lead('Só um rosto na câmera. Se sair da frente, o cadastro recomeça.'),
        ];
      case _Step.sending:
        body = [
          title('Enviando o cadastro…'),
          gap,
          Row(children: [const Spinner(size: 28), const SizedBox(width: 14), Expanded(child: lead('Só o vetor do rosto vai ao servidor; nenhuma foto.'))]),
        ];
      case _Step.done:
        body = [
          Semantics(
            liveRegion: true,
            child: Notice(tone: Tone.success, icon: Lucide.circleCheck, title: 'Rosto cadastrado — ${_claim!.displayName}.', text: 'Já pode registrar o ponto neste tablet.'),
          ),
        ];
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [const Brand(), const Spacer()]),
      SizedBox(height: l.gap),
      ...body,
      gap,
      Align(alignment: Alignment.centerLeft, child: cancel),
    ]);
  }

  Widget _progress(BuildContext context, String label, bool done) {
    final c = TerminalColors.of(context);
    return Row(children: [
      Icon(done ? Lucide.circleCheck : Lucide.loaderCircle, size: 22, color: done ? c.success : c.sub),
      const SizedBox(width: 10),
      Expanded(child: Text(label, style: tText(17, weight: done ? 600 : 400, color: done ? c.success : c.ink))),
    ]);
  }
}
