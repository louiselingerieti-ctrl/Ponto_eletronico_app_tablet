import 'dart:async';

import 'package:flutter/foundation.dart';

import '../features/update/application/app_updater.dart';

/// Ponte entre o [AppUpdater] e a UI: confere ao iniciar e a cada 6 h.
class AppUpdates extends ChangeNotifier {
  AppUpdates(this.updater) {
    updater.onChanged = notifyListeners;
  }

  final AppUpdater updater;
  Timer? _timer;

  UpdateStatus get status => updater.status;

  /// Versão pronta para instalar, ou null.
  String? get readyVersion => switch (updater.status) {
        UpdateReady(:final manifest) => manifest.versionName,
        _ => null,
      };

  /// Texto para o painel de configurações.
  String get label => switch (updater.status) {
        NoUpdate() => 'Em dia',
        UpdateDownloading(:final manifest) => 'Baixando a versão ${manifest.versionName}…',
        UpdateReady(:final manifest) => 'Versão ${manifest.versionName} pronta para instalar',
        UpdateFailed(code: 'UPDATE_NO_SPACE') => 'Sem espaço no tablet para baixar a versão nova',
        UpdateFailed() => 'Não foi possível baixar; tenta de novo mais tarde',
      };

  void start() {
    unawaited(updater.check());
    _timer = Timer.periodic(AppUpdater.interval, (_) => unawaited(updater.check()));
  }

  Future<InstallOutcome> install() => updater.install();
  Future<bool> openPermissionSettings() => updater.openPermissionSettings();

  @override
  void dispose() {
    _timer?.cancel();
    updater.onChanged = null;
    super.dispose();
  }
}
