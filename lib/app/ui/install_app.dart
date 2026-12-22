// "Instalar app": só no navegador do computador. No Android (APK) não existe.
export 'install_app_io.dart' if (dart.library.js_interop) 'install_app_web.dart';
