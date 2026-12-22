import 'dart:async';

import 'package:face_engine/core.dart';
import 'package:flutter/material.dart';

import '../../features/activation/application/terminal_state.dart';
import '../../features/face/application/use_cases/recognize_and_punch.dart';
import 'code_flow.dart';
import 'face_camera.dart';
import 'face_flow.dart';
import 'keep_screen_on.dart';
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

/// Forma de registro escolhida na tela. O terminal abre sempre pelo código
/// (quando há); o rosto é a segunda opção.
enum _Mode { code, face }

/// Tela principal do terminal ativado. Abre no teclado do código + foto (quando
/// o terminal tem essa forma); o rosto é a segunda opção: câmera, prova de vida
/// (virar o rosto), 1:N contra o roster local e registro do ponto.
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
    this.onSettings,
    this.onKeepScreenOn = setKeepScreenOn,
    this.updateReady,
    this.onUpdate,
    this.onInstall,
    this.faceRecognition = true,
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

  /// false = terminal só com código + foto (o do navegador): a opção de rosto
  /// não aparece e a câmera nunca compara rostos.
  final bool faceRecognition;

  /// Ponto por código + foto (quem não tem rosto aqui). Null = sem o botão.
  final CodeActions? code;

  /// Abre o painel de configurações (botão ao lado de "Conectado"). Null = sem o botão.
  final VoidCallback? onSettings;

  /// Versão nova já baixada e conferida (ex.: "0.5.4"). Null = sem o botão "Atualizar".
  final String? updateReady;

  /// Toque em "Atualizar": abre o instalador do Android.
  final VoidCallback? onUpdate;

  /// "Instalar app" no navegador do computador. Null = sem o botão (sempre no APK).
  final VoidCallback? onInstall;

  /// Liga/desliga "manter a tela ligada" (botão na faixa do topo). Null = sem o botão.
  final Future<void> Function(bool on)? onKeepScreenOn;

  @override
  State<PunchScreen> createState() => _PunchScreenState();
}

class _PunchScreenState extends State<PunchScreen> {
  late DateTime _now = widget.now();
  Timer? _tick, _hold;
  var _keepAwake = false;
  LivenessCheck _live = newLivenessCheck();
  String _message = 'Olhe para o tablet';
  late RecognitionOutcome? _result = widget.initialResult;
  var _busy = false;
  late _Mode _mode = widget.code != null ? _Mode.code : _Mode.face;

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

  bool get _canScan => widget.faceRecognition && widget.engine == FaceEngineStatus.ready && widget.rosterCount > 0;

  void _toggleKeepAwake() {
    final next = !_keepAwake;
    setState(() => _keepAwake = next);
    widget.onKeepScreenOn?.call(next);
  }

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

  void _selectMode(_Mode m) {
    if (m == _mode) return;
    setState(() {
      _mode = m;
      _live = newLivenessCheck();
      _message = 'Olhe para o tablet';
    });
  }

  /// Uma batida por código terminou: mostra o resultado no painel e o teclado volta limpo.
  void _codeDone(RecognitionOutcome out) {
    if (!mounted) return;
    _hold?.cancel();
    setState(() {
      _result = out;
      _busy = true;
    });
    _holdThenReset(widget.resultHold);
  }

  Future<void> _onFrame(AnalyzedFrame af) async {
    if (!_canScan || _busy || _mode != _Mode.face) return;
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
    return TerminalPage(
        trailing: [
          connection,
          if (widget.updateReady != null && widget.onUpdate != null) _UpdateAction(version: widget.updateReady!, onTap: widget.onUpdate!),
          // Janela estreita: não cabe sem apertar a situação da conexão.
          if (widget.onInstall != null && MediaQuery.sizeOf(context).width >= 840) _InstallAction(onTap: widget.onInstall!),
          if (widget.onKeepScreenOn != null) _KeepAwakeAction(on: _keepAwake, onTap: _toggleKeepAwake),
          if (widget.onSettings != null) _SettingsAction(onTap: widget.onSettings!),
        ],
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
    final code = widget.code;
    if (_mode == _Mode.code && code != null) {
      return CodeFlow(actions: code, camera: widget.camera, onDone: _codeDone, canCapture: widget.engine == FaceEngineStatus.ready);
    }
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
    if (!widget.faceRecognition) {
      return card(Icons.dialpad, 'Registro por código indisponível', 'Este terminal registra o ponto pelo código. Chame o suporte.');
    }
    switch (widget.engine) {
      case FaceEngineStatus.loading:
        return card(Lucide.loaderCircle, 'Preparando o reconhecimento…', 'Isso leva alguns segundos depois de ligar o tablet.');
      case FaceEngineStatus.failed:
        return card(Lucide.wrench, 'Reconhecimento indisponível', 'O tablet não conseguiu abrir o reconhecimento facial.${code != null ? ' Use o código para registrar o ponto.' : ''} Chame o suporte.');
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
    // Com o teclado aberto, a dica some: o próprio teclado já diz o que fazer (e cabe a lista de formas sem rolar).
    final Widget message = result == null
        ? (_mode == _Mode.code && widget.code != null
            ? const SizedBox.shrink()
            : Notice(tone: Tone.info, icon: Lucide.scanFace, title: 'Para registrar o ponto,', text: 'olhe para a câmera e siga as instruções na tela.'))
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

    // Formas de registro: o código vem primeiro (o terminal abre por ele); o rosto é a segunda opção.
    final faceReady = widget.engine == FaceEngineStatus.ready;
    final Widget? forms = widget.code == null
        ? null
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionLabel('Formas disponíveis para registro de ponto'),
            SizedBox(height: l.small ? 10 : 12),
            _Forma(
              icon: Icons.dialpad,
              title: 'Código',
              text: 'Digite seu código e tire uma foto',
              selected: _mode == _Mode.code,
              onTap: () => _selectMode(_Mode.code),
            ),
            if (widget.faceRecognition) ...[
              SizedBox(height: l.small ? 8 : 10),
              _Forma(
                icon: Lucide.scanFace,
                title: 'Reconhecimento facial',
                text: faceReady ? 'Olhe para a câmera' : 'Indisponível neste tablet',
                selected: _mode == _Mode.face,
                onTap: faceReady ? () => _selectMode(_Mode.face) : null,
              ),
              ],
          ]);

    final children = <Widget>[
      SectionLabel([p.name, if (p.establishmentName.isNotEmpty) p.establishmentName].join(' · ')),
      SizedBox(height: l.small ? 10 : 14),
      // As formas ficam logo abaixo do nome, como no modelo: a segunda opção aparece sem rolar.
      if (forms != null) ...[forms, SizedBox(height: l.small ? 14 : 20)],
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
            const SizedBox(height: 16),
            ...footer,
          ])
        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [...children, SizedBox(height: l.gap), ...footer]);
    // Cartão como os do portal: superfície branca, borda fina.
    return Container(
      padding: EdgeInsets.all(l.small ? 20 : 28),
      decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(TerminalSize.radiusSurface)),
      child: body,
    );
  }
}

/// Botão "Manter tela ligada" na faixa do topo: liga/desliga o FLAG_KEEP_SCREEN_ON.
class _KeepAwakeAction extends StatelessWidget {
  const _KeepAwakeAction({required this.on, required this.onTap});
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final label = on ? 'Tela ligada: toque para permitir que apague' : 'Manter tela ligada';
    return Semantics(
      button: true,
      toggled: on,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          color: on ? c.success : c.navActive,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(width: 48, height: 48, child: Icon(on ? Icons.visibility : Icons.visibility_off, color: c.navText, size: 24)),
          ),
        ),
      ),
    );
  }
}

/// "Atualizar" na faixa do topo: a versão nova já está baixada e conferida.
/// Não interrompe quem está batendo o ponto; só instala com toque e confirmação.
class _UpdateAction extends StatelessWidget {
  const _UpdateAction({required this.version, required this.onTap});
  final String version;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    return Semantics(
      button: true,
      label: 'Instalar a versão $version',
      excludeSemantics: true,
      child: Material(
        color: c.success,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.system_update, color: c.navText, size: 22),
                const SizedBox(width: 8),
                Text('Atualizar', style: tText(16, weight: 700, color: c.navText)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Instalar app" na faixa do topo (só no navegador do computador). Quando o
/// texto não cabe ao lado do nome da empresa, fica só o ícone.
class _InstallAction extends StatelessWidget {
  const _InstallAction({required this.onTap});
  final VoidCallback onTap;

  static const _label = 'Instalar app';
  static const _widthWithText = 170.0;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final icon = Icon(Icons.download, color: c.onOrange, size: 22);
    return LayoutBuilder(
      builder: (context, box) => Semantics(
        button: true,
        label: _label,
        excludeSemantics: true,
        onTap: onTap,
        child: Tooltip(
          message: 'Instalar o terminal neste computador',
          child: Material(
            color: c.orange,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(24),
              child: box.maxWidth < _widthWithText
                  ? SizedBox(width: 48, height: 48, child: icon)
                  : ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          icon,
                          const SizedBox(width: 8),
                          Flexible(child: Text(_label, maxLines: 1, overflow: TextOverflow.ellipsis, style: tText(16, weight: 700, color: c.onOrange))),
                        ]),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão de engrenagem na faixa do topo (abre o painel de configurações).
class _SettingsAction extends StatelessWidget {
  const _SettingsAction({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    return Semantics(
      button: true,
      label: 'Configurações',
      child: Material(
        color: c.navActive,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(width: 48, height: 48, child: Icon(Icons.settings, color: c.navText, size: 24)),
        ),
      ),
    );
  }
}

/// Cartão de uma forma de registro (como os do modelo: ícone, nome e uma linha).
/// Escolhido = borda laranja; sem [onTap] = indisponível.
class _Forma extends StatelessWidget {
  const _Forma({required this.icon, required this.title, required this.text, required this.selected, required this.onTap});
  final IconData icon;
  final String title, text;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    final enabled = onTap != null;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        color: selected ? c.orangeSoft : c.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TerminalSize.radiusField),
          side: BorderSide(color: selected ? c.orange : c.line, width: selected ? 2 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(TerminalSize.radiusField),
          child: Padding(
            padding: EdgeInsets.all(l.small ? 12 : 16),
            child: Row(children: [
              Icon(icon, size: l.small ? 30 : 36, color: enabled ? c.ink : c.sub),
              SizedBox(width: l.small ? 12 : 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: tText(l.small ? 18 : 20, weight: 700, color: enabled ? c.ink : c.sub)),
                  const SizedBox(height: 2),
                  Text(text, style: tText(l.small ? 14 : 15, color: c.sub, height: 1.3)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
