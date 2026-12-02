import 'package:camera/camera.dart';
import 'package:face_engine/face_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// Um quadro analisado: o que o YuNet viu e os bytes do MESMO quadro (para o
/// recorte do rosto). Só existe em memória: nenhum quadro é gravado nem enviado.
class AnalyzedFrame {
  const AnalyzedFrame(this.faces, this.frame, this.atMs);
  final List<FaceObservation> faces;
  final CameraFrame frame;

  /// Relógio monotônico da câmera (ms), para a prova de vida.
  final int atMs;
}

typedef FrameHandler = Future<void> Function(AnalyzedFrame frame);

/// Último erro do motor facial (detecção ou vetor), para aparecer na tela de ponto
/// em vez de sumir em silêncio. Só o tipo e a mensagem do erro, nunca dados do quadro.
final lastFaceEngineError = ValueNotifier<String?>(null);

void reportFaceEngineError(Object e) {
  lastFaceEngineError.value = e is PlatformException ? (e.message ?? e.code) : e.runtimeType.toString();
}

/// Câmera frontal + YuNet (no [FaceEngine]). Entrega um quadro por vez: se o
/// anterior ainda está sendo analisado, o novo é descartado (sem fila crescendo).
/// Usa sempre o [onFrame] atual do widget (a mesma câmera serve o ponto e o
/// cadastro quando o widget muda de lugar com a mesma GlobalKey).
class FaceCamera extends StatefulWidget {
  const FaceCamera({super.key, required this.engine, required this.onFrame});
  final FaceEngine engine;
  final FrameHandler onFrame;

  @override
  State<FaceCamera> createState() => _FaceCameraState();
}

class _FaceCameraState extends State<FaceCamera> with WidgetsBindingObserver {
  CameraController? _controller;
  CameraDescription? _camera;
  String? _error;
  var _busy = false, _opening = false;
  final _clock = Stopwatch()..start();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  Future<void> _open() async {
    if (_opening || _controller != null) return;
    _opening = true;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('NoCamera', null);
      _camera = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cameras.first);
      final c = CameraController(_camera!, ResolutionPreset.medium, enableAudio: false, imageFormatGroup: ImageFormatGroup.nv21);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      await c.startImageStream(_onImage);
      setState(() {
        _controller = c;
        _error = null;
      });
    } on CameraException catch (e) {
      if (mounted) setState(() => _error = e.code == 'CameraAccessDenied' || e.code == 'CameraAccessDeniedWithoutPrompt' ? 'Permita o uso da câmera nas configurações do Android.' : 'Câmera indisponível (${e.code}).');
    } finally {
      _opening = false;
    }
  }

  static const _deviceRotation = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  /// Graus (horário) para o quadro do sensor ficar em pé.
  int _rotation() {
    final c = _controller!, cam = _camera!;
    final device = _deviceRotation[c.value.deviceOrientation] ?? 0;
    return cam.lensDirection == CameraLensDirection.front ? (cam.sensorOrientation + device) % 360 : (cam.sensorOrientation - device + 360) % 360;
  }

  Future<void> _onImage(CameraImage image) async {
    if (_busy || _controller == null || image.planes.length != 1) return;
    _busy = true;
    try {
      final frame = CameraFrame(nv21: _tightNv21(image), width: image.width, height: image.height, rotation: _rotation());
      final at = _clock.elapsedMilliseconds;
      final d = await widget.engine.detect(frame);
      if (mounted) await widget.onFrame(AnalyzedFrame(d.observations, frame, at));
    } catch (e) {
      // Quadro perdido não para o terminal (e nada do quadro vai para log); o erro do
      // motor aparece na tela de ponto para quem estiver testando.
      reportFaceEngineError(e);
    } finally {
      _busy = false;
    }
  }

  /// NV21 sem preenchimento no fim das linhas (o motor assume largura = passo).
  static Uint8List _tightNv21(CameraImage image) {
    final p = image.planes.first, w = image.width, h = image.height;
    final stride = p.bytesPerRow;
    if (stride == w) return Uint8List.fromList(p.bytes);
    final out = Uint8List(w * h * 3 ~/ 2);
    for (var y = 0; y < h; y++) {
      out.setRange(y * w, y * w + w, p.bytes, y * stride);
    }
    final uvStart = stride * h;
    for (var y = 0; y < h ~/ 2; y++) {
      out.setRange(w * h + y * w, w * h + y * w + w, p.bytes, uvStart + y * stride);
    }
    return out;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      if (c == null) return;
      _controller = null;
      c.dispose();
      if (mounted) setState(() {});
    } else if (state == AppLifecycleState.resumed) {
      _open();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    if (_error != null) {
      return ColoredBox(color: c.camera, child: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center, style: tText(20, color: c.onCamera)))));
    }
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return ColoredBox(color: c.camera, child: const SizedBox.expand());
    // CameraPreview já ajusta proporção e orientação; cobre o painel sem distorcer.
    return ColoredBox(
      color: c.camera,
      child: ClipRect(child: Center(child: CameraPreview(controller))),
    );
  }
}
