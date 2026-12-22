import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';

/// `window.pontoFace`, de `web/face/ponto_face.js` do app (carregado no index.html).
@JS('pontoFace')
external _PontoFace? get _pontoFace;

extension type _PontoFace._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> loadDetector(String url);
  external JSPromise<_Detected> detect(JSUint8Array rgba, int width, int height, int rotation, double threshold);
  external JSPromise<JSUint8Array> jpeg(JSUint8Array rgba, int width, int height, int rotation, int maxSide, int quality, int maxBytes);
  external JSPromise<JSAny?> close();
}

extension type _Detected._(JSObject _) implements JSObject {
  external JSFloat32Array get cells;
  external double get scale;
  external int get width;
  external int get height;
  external int get inferenceMs;
  external int get totalMs;
}

/// Motor facial no navegador, no MESMO canal do Android: detector YuNet e foto
/// JPEG pelo onnxruntime-web e pelo canvas. O reconhecimento (`load`/`embed`)
/// não existe na web: responde `unsupported_on_web`.
class FaceEngineWeb {
  static void registerWith(Registrar registrar) {
    MethodChannel('br.com.ponto/face_engine', const StandardMethodCodec(), registrar).setMethodCallHandler(FaceEngineWeb()._handle);
  }

  _PontoFace get _js => _pontoFace ?? (throw PlatformException(code: 'face_engine_web', message: 'ponto_face.js não carregou'));

  Future<Object?> _handle(MethodCall call) async {
    final a = (call.arguments as Map?)?.cast<String, Object?>() ?? const <String, Object?>{};
    try {
      switch (call.method) {
        case 'load':
        case 'embed':
          throw PlatformException(code: 'unsupported_on_web', message: 'O reconhecimento facial não roda no navegador.');
        case 'loadDetector':
          await _js.loadDetector(ui_web.assetManager.getAssetUrl(a['asset']! as String)).toDart;
          return null;
        case 'detect':
          final d = await _js.detect(_rgba(a), a['width']! as int, a['height']! as int, a['rotation']! as int, (a['scoreThreshold']! as num).toDouble()).toDart;
          return {'cells': d.cells.toDart, 'scale': d.scale, 'width': d.width, 'height': d.height, 'inferenceMs': d.inferenceMs, 'totalMs': d.totalMs};
        case 'jpegFromFrame':
          final j = await _js.jpeg(_rgba(a), a['width']! as int, a['height']! as int, a['rotation']! as int, a['maxSide']! as int, a['quality']! as int, a['maxBytes']! as int).toDart;
          return j.toDart;
        case 'close':
          await _js.close().toDart;
          return null;
        default:
          throw PlatformException(code: 'unimplemented', message: call.method);
      }
    } on PlatformException {
      rethrow;
    } catch (e) {
      throw PlatformException(code: 'face_engine_web', message: '$e');
    }
  }

  static JSUint8Array _rgba(Map<String, Object?> a) {
    final rgba = a['rgba'];
    if (rgba is! Uint8List) throw PlatformException(code: 'face_engine_web', message: 'quadro sem RGBA (a câmera do navegador entrega RGBA)');
    return rgba.toJS;
  }
}
