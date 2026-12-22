// Transporte padrão do terminal: dart:io no Android, fetch no navegador.
export 'default_device_http_transport_io.dart' if (dart.library.js_interop) 'default_device_http_transport_web.dart';
