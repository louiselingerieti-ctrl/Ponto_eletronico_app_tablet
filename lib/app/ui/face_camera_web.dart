import 'dart:async';

import 'package:face_engine/face_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import 'face_camera.dart';
import 'theme.dart';
import 'web_camera_source.dart';

/// Câmera do terminal no navegador: o mesmo papel da [FaceCamera] do Android
/// (um quadro por vez para o detector; quadro novo é descartado se o anterior
/// ainda está em análise), com a câmera frontal do getUserMedia num `<video>`
/// espelhado. Um quadro a cada [interval]. Sem brilho de tela no navegador:
/// a "luz na hora da foto" é só a moldura branca.
class WebFaceCamera extends StatefulWidget {
  const WebFaceCamera({
    super.key,
    required this.engine,
    required this.onFrame,
    this.light,
    this.lightHold = const Duration(seconds: 8),
    this.interval = const Duration(milliseconds: 200),
    this.source,
  });
  final FaceEngine engine;
  final FrameHandler onFrame;
  final ValueListenable<bool>? light;
  final Duration lightHold, interval;

  /// Para testes; null = câmera do navegador.
  final WebCameraSource Function()? source;

  @override
  State<WebFaceCamera> createState() => _WebFaceCameraState();
}

class _WebFaceCameraState extends State<WebFaceCamera> with WidgetsBindingObserver {
  late final WebCameraSource _source = widget.source?.call() ?? WebCameraSource();
  String? _error;
  var _ready = false, _busy = false, _opening = false, _lit = false;
  Timer? _tick, _lightOff;
  final _clock = Stopwatch()..start();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.light?.addListener(_onLightOption);
    final v = _source.video.style;
    v.width = '100%';
    v.height = '100%';
    v.objectFit = 'cover';
    v.transform = 'scaleX(-1)'; // como um espelho, igual à prévia da câmera frontal no Android
    v.pointerEvents = 'none';
    _open();
  }

  @override
  void didUpdateWidget(WebFaceCamera old) {
    super.didUpdateWidget(old);
    if (old.light != widget.light) {
      old.light?.removeListener(_onLightOption);
      widget.light?.addListener(_onLightOption);
      _onLightOption();
    }
  }

  bool get _lightWanted => widget.light?.value ?? false;
  void _onLightOption() => _lightWanted ? _kickLight() : _setLit(false);

  void _kickLight() {
    if (!_lightWanted || !mounted || !_ready) return;
    _lightOff?.cancel();
    _lightOff = Timer(widget.lightHold, () => _setLit(false));
    _setLit(true);
  }

  void _setLit(bool on) {
    if (!on) _lightOff?.cancel();
    if (_lit == on || !mounted) return;
    setState(() => _lit = on);
  }

  Future<void> _open() async {
    if (_opening || _source.isOpen) return;
    _opening = true;
    try {
      await _source.open();
      if (!mounted) {
        _source.close();
        return;
      }
      _tick?.cancel();
      _tick = Timer.periodic(widget.interval, (_) => _onTick());
      setState(() {
        _ready = true;
        _error = null;
      });
      _kickLight();
    } on CameraOpenFailure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      _opening = false;
    }
  }

  void _stop() {
    _tick?.cancel();
    _tick = null;
    _setLit(false);
    _source.close();
    if (mounted) setState(() => _ready = false);
  }

  Future<void> _onTick() async {
    if (_busy || !_ready) return;
    final frame = _source.grab();
    if (frame == null) return;
    _busy = true;
    try {
      final at = _clock.elapsedMilliseconds;
      final d = await widget.engine.detect(frame);
      if (d.observations.isNotEmpty) _kickLight();
      if (mounted) await widget.onFrame(AnalyzedFrame(d.observations, frame, at));
    } catch (e) {
      reportFaceEngineError(e);
    } finally {
      _busy = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Aba escondida ou minimizada: solta a câmera; ao voltar, abre de novo.
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      _stop();
    } else if (state == AppLifecycleState.resumed) {
      _open();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.light?.removeListener(_onLightOption);
    _lightOff?.cancel();
    _tick?.cancel();
    _source.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    if (_error != null) {
      return ColoredBox(color: c.camera, child: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center, style: tText(20, color: c.onCamera)))));
    }
    return LayoutBuilder(builder: (context, box) {
      final frame = _lit ? (box.biggest.shortestSide * .12).clamp(24.0, 80.0) : 0.0;
      return AnimatedContainer(
        key: const ValueKey('camera-light'),
        duration: TerminalMotion.of(context, TerminalMotion.base),
        color: _lit ? Colors.white : c.camera,
        padding: EdgeInsets.all(frame),
        child: ColoredBox(
          color: c.camera,
          child: HtmlElementView.fromTagName(
            tagName: 'div',
            isVisible: true,
            onElementCreated: (el) {
              final div = el as web.HTMLDivElement;
              div.style
                ..width = '100%'
                ..height = '100%'
                ..overflow = 'hidden';
              div.append(_source.video);
            },
          ),
        ),
      );
    });
  }
}
