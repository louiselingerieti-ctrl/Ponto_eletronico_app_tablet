import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../shared/storage/prefs_store.dart';

/// "Luz na hora da foto": opção do tablet, guardada nele (sobrevive a reinício e
/// atualização). Ligada, a câmera acende a luz quando abre para a foto e enquanto
/// houver um rosto na frente: o flash (lanterna) se a câmera tiver, e sempre a
/// tela no brilho máximo com uma moldura branca em volta da imagem — a câmera
/// frontal da maioria dos tablets não tem flash, e a tela clara é o que ilumina o rosto.
class PhotoLightSetting extends ValueNotifier<bool> {
  PhotoLightSetting() : super(false);

  static const _name = 'terminal-prefs.json';
  PrefsStore? _prefs;

  /// Lê a opção guardada. Ausente ou ilegível = desligada (o ponto não depende disso).
  Future<void> load(PrefsStore prefs) async {
    _prefs = prefs;
    try {
      final raw = await prefs.read(_name);
      if (raw == null) return;
      final data = jsonDecode(raw);
      if (data is Map && data['photoLight'] is bool) value = data['photoLight'] as bool;
    } catch (_) {
      // Preferência corrompida: fica desligada e é regravada na próxima mudança.
    }
  }

  /// Muda e grava. Falha ao gravar não desfaz a mudança na tela (vale até reiniciar).
  Future<void> set(bool on) async {
    value = on;
    final p = _prefs;
    if (p == null) return;
    try {
      await p.write(_name, jsonEncode({'photoLight': on}));
    } catch (_) {}
  }
}

/// A opção do terminal (uma por aparelho). Carregada no boot ([bootTerminal]).
final photoLight = PhotoLightSetting();

const _channel = MethodChannel('br.com.ponto.terminal/screen');

/// Brilho da tela no máximo (true) ou de volta ao do sistema (false). Fora do Android não faz nada.
Future<void> setScreenBoost(bool on) async {
  try {
    await _channel.invokeMethod<void>('setBoost', on);
  } on MissingPluginException {
    // Testes/desktop: só a moldura branca aparece.
  } on PlatformException {
    // Falha pontual: a moldura branca continua iluminando.
  }
}
