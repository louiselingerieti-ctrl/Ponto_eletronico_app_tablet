import 'package:flutter/foundation.dart';

/// Instalação do terminal web como app do computador (ícone e janela próprios).
abstract interface class InstallApp {
  /// true = o navegador aceita instalar agora. Já instalado ou sem suporte: false.
  ValueListenable<bool> get available;

  /// Chamado quando a instalação termina.
  set onInstalled(VoidCallback? callback);

  /// Abre a confirmação do próprio navegador. Precisa vir de um toque/clique.
  Future<void> prompt();
}
