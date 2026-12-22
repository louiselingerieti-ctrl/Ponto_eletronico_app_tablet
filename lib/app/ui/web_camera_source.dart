import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:face_engine/face_engine.dart';
import 'package:web/web.dart' as web;

import 'camera_error_message.dart';

/// O navegador não entregou a câmera. [name] é o DOMException.name do getUserMedia.
class CameraOpenFailure implements Exception {
  const CameraOpenFailure(this.name);
  final String name;
  String get message => browserCameraError(name);
  @override
  String toString() => 'CameraOpenFailure($name)';
}

typedef GetUserMedia = Future<web.MediaStream> Function(web.MediaStreamConstraints constraints);

/// Câmera frontal do navegador (getUserMedia) num `<video>`, e o quadro atual
/// em RGBA (lado maior ≤ 640, em pé: rotação 0). Só em memória: nenhum quadro
/// é gravado nem enviado daqui.
class WebCameraSource {
  WebCameraSource({GetUserMedia? getUserMedia}) : _getUserMedia = getUserMedia ?? _browserGetUserMedia;
  final GetUserMedia _getUserMedia;
  static const maxSide = 640;

  final web.HTMLVideoElement video = web.HTMLVideoElement()
    ..autoplay = true
    ..muted = true
    ..playsInline = true;
  web.MediaStream? _stream;
  web.HTMLCanvasElement? _canvas;
  web.CanvasRenderingContext2D? _ctx;

  bool get isOpen => _stream != null;

  static Future<web.MediaStream> _browserGetUserMedia(web.MediaStreamConstraints c) {
    // Fora de https (ou localhost) o navegador nem expõe mediaDevices.
    if (!(web.window.navigator as JSObject).has('mediaDevices')) return Future.error(const CameraOpenFailure('SecurityError'));
    return web.window.navigator.mediaDevices.getUserMedia(c).toDart;
  }

  Future<void> open() async {
    if (isOpen) return;
    final web.MediaStream stream;
    try {
      stream = await _getUserMedia(web.MediaStreamConstraints(
        video: {'facingMode': 'user', 'width': {'ideal': 640}, 'height': {'ideal': 480}}.jsify()!,
        audio: false.toJS,
      ));
    } on CameraOpenFailure {
      rethrow;
    } catch (e) {
      throw CameraOpenFailure(_nameOf(e));
    }
    _stream = stream;
    video.srcObject = stream;
    try {
      await video.play().toDart;
    } catch (_) {
      // autoplay recusado: o vídeo começa quando a pessoa tocar na tela; grab() espera.
    }
  }

  static String _nameOf(Object e) {
    try {
      final name = (e as JSObject).getProperty<JSAny?>('name'.toJS);
      if (name.isA<JSString>()) return (name as JSString).toDart;
    } catch (_) {}
    return RegExp(r'\b(\w+Error)\b').firstMatch('$e')?.group(1) ?? 'Error';
  }

  /// Quadro atual, ou null se o vídeo ainda não tem imagem.
  CameraFrame? grab() {
    if (!isOpen || video.readyState < 2) return null; // HAVE_CURRENT_DATA
    final vw = video.videoWidth, vh = video.videoHeight;
    if (vw == 0 || vh == 0) return null;
    final scale = math.min(1.0, maxSide / math.max(vw, vh));
    final w = math.max(1, (vw * scale).round()), h = math.max(1, (vh * scale).round());
    final canvas = _canvas ??= web.HTMLCanvasElement();
    if (canvas.width != w || canvas.height != h) {
      canvas
        ..width = w
        ..height = h;
      _ctx = null;
    }
    final ctx = _ctx ??= canvas.getContext('2d', {'willReadFrequently': true}.jsify()) as web.CanvasRenderingContext2D;
    ctx.drawImage(video, 0, 0, w, h);
    final data = ctx.getImageData(0, 0, w, h).data.toDart;
    return CameraFrame(nv21: Uint8List(0), width: w, height: h, rotation: 0, rgba: Uint8List.view(data.buffer, data.offsetInBytes, data.lengthInBytes));
  }

  /// Solta a câmera (a luz dela apaga).
  void close() {
    final s = _stream;
    _stream = null;
    if (s != null) {
      for (final t in s.getTracks().toDart) {
        t.stop();
      }
    }
    video.srcObject = null;
  }
}
