/// Câmera do terminal: a do Android (CameraX, NV21) ou a do navegador
/// (getUserMedia, RGBA), escolhida na compilação.
library;

export 'face_camera_factory_io.dart' if (dart.library.js_interop) 'face_camera_factory_web.dart';
