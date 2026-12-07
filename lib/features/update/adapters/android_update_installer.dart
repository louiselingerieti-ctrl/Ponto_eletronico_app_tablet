import 'package:flutter/services.dart';

import '../application/app_updater.dart';

/// Instalador do Android pelo canal nativo (MainActivity, canal `update`):
/// o APK sai da pasta privada do app por um FileProvider e o sistema mostra a
/// tela "Instalar?". A assinatura precisa ser a mesma da versão instalada.
class AndroidUpdateInstaller implements UpdateInstaller {
  const AndroidUpdateInstaller();

  static const _channel = MethodChannel('br.com.ponto.terminal/update');

  /// Pasta privada dos APKs (a que o FileProvider entrega ao instalador).
  static Future<String> updatesDir() async => (await _channel.invokeMethod<String>('dir'))!;

  /// Espaço livre no armazenamento do app; null se o Android não informar.
  static Future<int?> freeBytes() async {
    try {
      return await _channel.invokeMethod<int>('freeBytes');
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> canInstall() async => await _channel.invokeMethod<bool>('canInstall') ?? false;

  @override
  Future<void> openPermissionSettings() => _channel.invokeMethod<void>('openSettings');

  @override
  Future<void> install(String path) => _channel.invokeMethod<void>('install', {'path': path});
}
