import 'dart:async';

import 'package:face_engine/core.dart';
import 'package:flutter/material.dart';

import '../../features/activation/application/terminal_state.dart';
import '../../features/face/application/use_cases/recognize_and_punch.dart';
import 'code_flow.dart';
import 'face_camera.dart';
import 'face_flow.dart';
import 'status_screen.dart';
import 'theme.dart';
import 'widgets.dart';

const _clockLabel = {'TRUSTED': 'Confiável', 'DRIFT_SUSPECTED': 'Pode estar adiantado ou atrasado', 'UNCERTAIN': 'Incerto'};

/// Texto do resultado na tela (contrato facial v1, seção 4).
String outcomeText(RecognitionOutcome o) => switch (o) {
      PunchRegistered(:final displayName, :final at) => 'Ponto registrado — $displayName — ${hourMinute(at)}',
      AlreadyRegistered(:final displayName, :final at) => 'Ponto já registrado — $displayName — ${hourMinute(at)}',
      NotRecognized() => 'Não reconhecido. Tente de novo ou procure o RH.',
      PunchNotRecorded() => 'O ponto NÃO foi registrado. Procure o RH.',
    };

/// Tela principal do terminal ativado: câmera frontal sempre ligada, prova de
/// vida (virar o rosto), 1:N contra o roster local e registro do ponto.
class PunchScreen extends StatefulWidget {
  const PunchScreen({
    super.key,
    required this.state,
    required this.rosterCount,
    required this.engine,
    required this.camera,
    required this.embed,
    required this.recognize,
    this.now = DateTime.now,
    this.resultHold = const Duration(seconds: 4),
    this.initialResult,
    this.code,
  });

  final Ready state;
  final int rosterCount;
  final FaceEngineStatus engine;
  final Widget Function(FrameHandler onFrame) camera;
  final Embedder embed;
  final Future<RecognitionOutcome> Function(FaceVector query) recognize;
  final DateTime Function() now;

  /// Quanto tempo o resultado fica na tela antes da próxima pessoa.
  final Duration resultHold;

  /// Resultado já na tela ao abrir (prévia e capturas de tela).
  final RecognitionOutcome? initialResult;

  /// Ponto por código + foto (quem não tem rosto aqui). Null = sem o botão.
  final CodeActions? code;

  @override
  State<PunchScreen> createState() => _PunchScreenState();
}

class _PunchScreenState extends State<PunchScreen> {
  late DateTime _now = widget.now();
  Timer? _tick, _hold;
  LivenessCheck _live = newLivenessCheck();
  String _message = 'Olhe para o tablet';
  late RecognitionOutcome? _result = widget.initialResult;
  var _busy = false;
  var _coding = false;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _now = widget.now()));
  }

  @override
  void dispose() {
    _tick?.cancel();
    _hold?.cancel();
    super.dispose();
  }

  bool get _canScan => widget.engine == FaceEngineStatus.ready && widget.rosterCount > 0;

  void _holdThenReset(Duration d) {
    _hold?.cancel();
    _hold = Timer(d, () {
      if (!mounted) return;
      setState(() {
        _live = newLivenessCheck();
        _result = null;
        _busy = false;
        _message = 'Olhe para o tablet';
      });
    });
  }

  void _startCode() {
    _hold?.cancel();
    setState(() {
      _coding = true;
      _result = null;
      _busy = false;
      _live = newLivenessCheck();
    });
  }

  void _codeDone(RecognitionOutcome? out) {
    if (!mounted) return;
    setState(() {
      _coding = false;
      _live = newLivenessCheck();
      _message = 'Olhe para o tablet';
      if (out != null) {
        _result = out;
        _busy = true;
      }
    });
    if (out != null) _holdThenReset(widget.resultHold);
  }

  Future<void> _onFrame(AnalyzedFrame af) async {
    if (!_canScan || _busy || _coding) return;
    final st = _live.onFrame(af.faces, af.atMs);
    if (st is Passed) {
      _busy = true;
      setState(() => _message = livenessMessage(st));
      RecognitionOutcome out;
      try {
        final v = await widget.embed(af, st.capture.landmarks!);
        out = await widget.recognize(v);
      } catch (e) {
        reportFaceEngineError(e);
        out = const NotRecognized();
      }
      if (!mounted) return;
      setState(() {
        _result = out;
        _message = out is PunchRegistered || out is AlreadyRegistered ? 'Pronto' : 'Tente de novo';
      });
      _holdThenReset(widget.resultHold);
      return;
    }
    if (st is Failed) {
      _busy = true;
      setState(() => _message = livenessMessage(st));
      _holdThenReset(const Duration(milliseconds: 2500));
      return;
    }
    final m = livenessMessage(st);
    if (m != _message) setState(() => _message = m);
  }

  @override
  Widget build(BuildContext context) {
    final l = TerminalLayout.of(context);
    final s = widget.state;
    final lastContact = s.profile.lastContactAt?.toLocal();
    final connection = s.online
        ? const StatusBadge(tone: BadgeTone.success, label: 'Conectado', onDark: true)
        : StatusBadge(tone: BadgeTone.warn, label: lastContact == null ? 'Sem conexão' : 'Sem conexão desde ${hourMinute(lastContact)}', onDark: true);
    final code = widget.code;
    // Código: a página toda (sem o painel ao lado), para o teclado e o Cancelar
    // ficarem à vista sem rolar.
    if (_coding && code != null) {
      return TerminalPage(trailing: [connection], child: CodeFlow(actions: code, camera: widget.camera, onDone: _codeDone));
    }
    return TerminalPage(
        trailing: [connection],
        child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 840;
          final left = _left(context);
          if (wide) {
            return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: left),
              SizedBox(width: l.gap),
              SizedBox(width: box.maxWidth < 1100 ? 380 : 440, child: _panel(context, scroll: true)),
            ]);
          }
          // Celular: câmera em cima, informações embaixo (rolando).
          return SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(height: (box.maxHeight * .55).clamp(220.0, 520.0), child: left),
              SizedBox(height: l.gap),
              _panel(context, scroll: false),
            ]),
          );
        }),
    );
  }

  Widget _left(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    Widget card(IconData icon, String title, String text, {Widget? action}) => Container(
          decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(TerminalSize.radiusSurface)),
          padding: EdgeInsets.all(l.cardPadding),
          child: Center(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, size: l.small ? 40 : 56, color: c.sub),
                  SizedBox(height: l.small ? 12 : 20),
                  Text(title, textAlign: TextAlign.center, style: tText(l.small ? 22 : 30, weight: 700, color: c.ink, height: 1.2)),
                  SizedBox(height: l.small ? 8 : 14),
                  Text(text, textAlign: TextAlign.center, style: tText(l.lead, color: c.sub, height: 1.5)),
                  if (action != null) ...[SizedBox(height: l.small ? 16 : 24), action],
                ]),
              ),
            ),
          ),
        );
    switch (widget.engine) {
      case FaceEngineStatus.loading:
        return card(Lucide.loaderCircle, 'Preparando o reconhecimento…', 'Isso leva alguns segundos depois de ligar o tablet.');
      case FaceEngineStatus.failed:
        return card(Lucide.wrench, 'Reconhecimento indisponível', 'O tablet não conseguiu abrir o reconhecimento facial. Use o meio de registro de contingência e chame o suporte.');
      case FaceEngineStatus.ready:
        break;
    }
    if (widget.rosterCount == 0) {
      return card(
        Lucide.users,
        'Ninguém tem rosto cadastrado ainda',
        'O RH cadastra o rosto de cada funcionário pela foto dele, no portal. Assim que houver rostos cadastrados, eles chegam a este tablet sozinhos e o ponto pode ser registrado aqui.',
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(TerminalSize.radiusSurface),
      child: Stack(fit: StackFit.expand, children: [
        widget.camera(_onFrame),
        // Erro do motor facial, se houver: visível para quem testa, em vez de sumir em silêncio.
        ValueListenableBuilder<String?>(
          valueListenable: lastFaceEngineError,
          builder: (context, err, _) => err == null
              ? const SizedBox.shrink()
              : Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    margin: const EdgeInsets.all(8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .7), borderRadius: BorderRadius.circular(8)),
                    child: Text('Motor facial: $err', maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ),
        ),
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

  Widget _panel(BuildContext context, {required bool scroll}) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    final s = widget.state;
    final p = s.profile;
    final offline = !s.online;

    final result = _result;
    final Widget message = result == null
        ? Notice(tone: Tone.info, icon: Lucide.scanFace, title: 'Para registrar o ponto,', text: 'olhe para a câmera e siga as instruções na tela.')
        : Semantics(
            liveRegion: true,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(l.small ? 16 : 22),
              decoration: BoxDecoration(
                color: switch (result) { PunchRegistered() => c.successBg, AlreadyRegistered() => c.paperMuted, _ => c.errorSoft },
                border: Border.all(color: result is AlreadyRegistered ? c.line : Colors.transparent),
                borderRadius: BorderRadius.circular(TerminalSize.radiusSurface),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(result is PunchRegistered || result is AlreadyRegistered ? Lucide.circleCheck : Lucide.triangleAlert, size: 32, color: switch (result) { PunchRegistered() => c.success, AlreadyRegistered() => c.ink, _ => c.error }),
                const SizedBox(height: 10),
                Text(outcomeText(result), style: tText(l.small ? 20 : 24, weight: 700, height: 1.3, color: switch (result) { PunchRegistered() => c.success, AlreadyRegistered() => c.ink, _ => c.error })),
                if (result is AlreadyRegistered) ...[const SizedBox(height: 6), Text('Aguarde alguns minutos para registrar de novo.', style: tText(16, color: c.sub))],
              ]),
            ),
          );

    final children = <Widget>[
      SectionLabel([p.name, if (p.establishmentName.isNotEmpty) p.establishmentName].join(' · ')),
      SizedBox(height: l.small ? 10 : 14),
      Text(hourMinute(_now), style: tText(l.small ? 64 : 88, weight: 800, color: c.ink, height: 1, spacing: -2, features: const [FontFeature.tabularFigures()])),
      const SizedBox(height: 8),
      Text(longDate(_now), style: tText(l.small ? 17 : 20, weight: 500, color: c.sub)),
      SizedBox(height: l.small ? 16 : 24),
      message,
      if (offline) ...[
        const SizedBox(height: 12),
        Notice(tone: Tone.warn, icon: Lucide.wifiOff, title: 'Sem internet.', text: 'Os pontos ficam guardados no tablet e são enviados quando a conexão voltar.'),
      ],
    ];
    // Sempre à vista (fora da rolagem): quem não tem rosto aqui bate pelo código.
    final codeButton = widget.code == null
        ? null
        : SizedBox(
          height: l.button,
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _coding || widget.engine != FaceEngineStatus.ready ? null : _startCode,
            style: OutlinedButton.styleFrom(
              foregroundColor: c.ink,
              side: BorderSide(color: c.line),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusButton)),
            ),
            child: Text('Bater com código', style: tText(20, weight: 700)),
          ),
        );
    Widget fact(String label, String value) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionLabel(label),
            const SizedBox(height: 4),
            Text(value, style: tText(l.small ? 15 : 16, weight: 600, color: c.ink)),
          ]),
        );
    final footer = <Widget>[
      Divider(height: 1, thickness: 1, color: c.line),
      SizedBox(height: l.small ? 12 : 16),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        fact('Pontos no tablet', '${s.pendingCount}'),
        const SizedBox(width: 16),
        fact('Relógio', _clockLabel[s.clockQuality] ?? s.clockQuality),
      ]),
    ];
    final body = scroll
        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children))),
            if (codeButton != null) ...[const SizedBox(height: 16), codeButton],
            const SizedBox(height: 16),
            ...footer,
          ])
        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [...children, if (codeButton != null) ...[const SizedBox(height: 16), codeButton], SizedBox(height: l.gap), ...footer]);
    // Cartão como os do portal: superfície branca, borda fina.
    return Container(
      padding: EdgeInsets.all(l.small ? 20 : 28),
      decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(TerminalSize.radiusSurface)),
      child: body,
    );
  }
}
