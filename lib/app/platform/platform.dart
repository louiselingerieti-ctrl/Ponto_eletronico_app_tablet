// Plataforma do terminal: Android (dart:io) ou navegador (dart:js_interop).
export 'platform_io.dart' if (dart.library.js_interop) 'platform_web.dart';
