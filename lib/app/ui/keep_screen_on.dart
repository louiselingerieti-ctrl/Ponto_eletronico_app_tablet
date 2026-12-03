import 'package:flutter/services.dart';

/// Liga/desliga "manter a tela ligada" (FLAG_KEEP_SCREEN_ON na janela do Android).
/// Com a tela ligada, o tablet não escurece nem bloqueia enquanto o terminal está aberto.
/// Fora do Android (testes, desktop) não faz nada.
const _channel = MethodChannel('br.com.ponto.terminal/screen');

Future<void> setKeepScreenOn(bool on) async {
  try {
    await _channel.invokeMethod<void>('setKeepOn', on);
  } on MissingPluginException {
    // Sem a ponte nativa (testes/desktop): o botão só muda o visual.
  } on PlatformException {
    // Falha pontual do sistema: a tela segue como estava.
  }
}
