import '../../device_health/application/ports/device_health_ports.dart';
import '../domain/update_manifest.dart';

/// De onde vem a versão oficial mais recente. Lança em falha de rede.
abstract interface class UpdateSource {
  Future<UpdateManifest?> latest();
}

enum DownloadResult { ok, hashMismatch, tooLarge, noSpace, failed }

/// Onde o APK baixado fica até ser instalado (pasta privada do app).
abstract interface class UpdateStore {
  /// O APK desta versão já está baixado e conferido.
  Future<bool> isReady(UpdateManifest m);

  /// Baixa e confere tamanho e SHA-256; só fica o arquivo que bate.
  Future<DownloadResult> fetch(UpdateManifest m);

  /// Apaga os downloads de outras versões (null = todos).
  Future<void> discardExcept(int? versionCode);

  String pathOf(UpdateManifest m);
}

/// Instalador do Android: a pessoa confirma "Instalar" na tela do sistema.
abstract interface class UpdateInstaller {
  /// O Android deixa este app pedir instalação ("instalar apps desconhecidos").
  Future<bool> canInstall();
  Future<void> openPermissionSettings();
  Future<void> install(String path);
}

sealed class UpdateStatus {
  const UpdateStatus();
}

final class NoUpdate extends UpdateStatus {
  const NoUpdate();
}

final class UpdateDownloading extends UpdateStatus {
  const UpdateDownloading(this.manifest);
  final UpdateManifest manifest;
}

final class UpdateReady extends UpdateStatus {
  const UpdateReady(this.manifest);
  final UpdateManifest manifest;
}

final class UpdateFailed extends UpdateStatus {
  const UpdateFailed(this.code);
  final String code;
}

enum InstallOutcome { started, needsPermission, notReady, failed }

/// Confere a versão oficial, baixa a nova em segundo plano e deixa pronta para
/// a pessoa instalar com um toque. Nada é instalado sem confirmação.
class AppUpdater {
  AppUpdater({required UpdateSource source, required UpdateStore store, required UpdateInstaller installer, required this.installedCode, required IncidentLog incidents, required DateTime Function() now})
      : _source = source,
        _store = store,
        _installer = installer,
        _incidents = incidents,
        _now = now;

  /// De quanto em quanto tempo conferir.
  static const interval = Duration(hours: 6);

  final UpdateSource _source;
  final UpdateStore _store;
  final UpdateInstaller _installer;
  final IncidentLog _incidents;
  final DateTime Function() _now;

  /// Build instalado (o `+N` do appVersion).
  final int installedCode;

  /// Chamado quando [status] muda.
  void Function()? onChanged;

  UpdateStatus _status = const NoUpdate();
  UpdateStatus get status => _status;

  Future<void>? _running;

  /// Versão cujo arquivo publicado não bateu (hash/tamanho): não baixa de novo
  /// a cada 6 h; só tenta outra versão.
  int? _rejectedCode;

  Future<void> check() => _running ??= _check().whenComplete(() => _running = null);

  Future<void> _check() async {
    final UpdateManifest? m;
    try {
      m = await _source.latest();
    } catch (_) {
      return; // sem rede: fica como está e tenta na próxima
    }
    if (m == null || m.versionCode <= installedCode) {
      await _store.discardExcept(null);
      _set(const NoUpdate());
      return;
    }
    if (await _store.isReady(m)) {
      _set(UpdateReady(m));
      return;
    }
    if (m.versionCode == _rejectedCode) return;
    await _store.discardExcept(m.versionCode);
    _set(UpdateDownloading(m));
    final r = await _store.fetch(m);
    switch (r) {
      case DownloadResult.ok:
        _set(UpdateReady(m));
      case DownloadResult.hashMismatch:
        _rejectedCode = m.versionCode;
        await _incident('UPDATE_HASH_MISMATCH', m);
        _set(const UpdateFailed('UPDATE_HASH_MISMATCH'));
      case DownloadResult.tooLarge:
        _rejectedCode = m.versionCode;
        await _incident('UPDATE_TOO_LARGE', m);
        _set(const UpdateFailed('UPDATE_TOO_LARGE'));
      case DownloadResult.noSpace:
        await _incident('UPDATE_NO_SPACE', m);
        _set(const UpdateFailed('UPDATE_NO_SPACE'));
      case DownloadResult.failed:
        _set(const UpdateFailed('UPDATE_DOWNLOAD_FAILED')); // rede caiu no meio: tenta na próxima
    }
  }

  Future<InstallOutcome> install() async {
    final s = _status;
    if (s is! UpdateReady) return InstallOutcome.notReady;
    try {
      if (!await _installer.canInstall()) return InstallOutcome.needsPermission;
      await _installer.install(_store.pathOf(s.manifest));
      return InstallOutcome.started;
    } catch (_) {
      return InstallOutcome.failed;
    }
  }

  /// false = a tela do Android não abriu (a UI explica o caminho manual).
  Future<bool> openPermissionSettings() async {
    try {
      await _installer.openPermissionSettings();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _set(UpdateStatus s) {
    _status = s;
    onChanged?.call();
  }

  Future<void> _incident(String code, UpdateManifest m) async {
    try {
      await _incidents.record(code, at: _now(), detail: m.versionName);
    } catch (_) {}
  }
}
