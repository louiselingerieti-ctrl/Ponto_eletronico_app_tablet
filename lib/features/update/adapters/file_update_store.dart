import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';

import '../application/app_updater.dart';
import '../domain/update_manifest.dart';

/// APKs baixados numa pasta privada do app (`<files>/updates`, a mesma que o
/// FileProvider do Android expõe ao instalador). Só fica o arquivo que bate
/// com o SHA-256 publicado.
class FileUpdateStore implements UpdateStore {
  FileUpdateStore(this.dir, {HttpClient? client, this.freeBytes, this.responseTimeout = const Duration(seconds: 30)})
      : _client = client ?? (HttpClient()..connectionTimeout = const Duration(seconds: 15));

  final Directory dir;
  final HttpClient _client;

  /// Espaço livre no armazenamento do app (null = não sabe; baixa assim mesmo).
  final Future<int?> Function()? freeBytes;

  /// Espera máxima por resposta e entre pedaços do download.
  final Duration responseTimeout;

  /// Folga além do APK: o banco das marcações não pode ficar sem espaço.
  static const reserveBytes = 300 * 1024 * 1024;

  @override
  String pathOf(UpdateManifest m) => '${dir.path}/ponto-terminal-${m.versionCode}.apk';

  @override
  Future<bool> isReady(UpdateManifest m) async {
    final f = File(pathOf(m));
    if (!f.existsSync() || f.lengthSync() != m.sizeBytes) return false;
    return await _sha256Of(f.path) == m.sha256;
  }

  @override
  Future<DownloadResult> fetch(UpdateManifest m) async {
    dir.createSync(recursive: true);
    final part = File('${pathOf(m)}.part');
    try {
      final free = await freeBytes?.call();
      if (free != null && free < m.sizeBytes + reserveBytes) return DownloadResult.noSpace;
      final req = await _client.getUrl(m.apkUrl).timeout(responseTimeout);
      req.headers.set(HttpHeaders.userAgentHeader, 'ponto-terminal');
      final res = await req.close().timeout(responseTimeout);
      if (res.statusCode != 200) {
        await res.drain<void>().timeout(responseTimeout);
        return DownloadResult.failed;
      }
      final sink = part.openWrite();
      var received = 0, tooLarge = false;
      try {
        await for (final chunk in res.timeout(responseTimeout)) {
          received += chunk.length;
          if (received > m.sizeBytes) {
            tooLarge = true;
            break;
          }
          sink.add(chunk);
        }
      } finally {
        await sink.close();
      }
      if (tooLarge) {
        _delete(part);
        return DownloadResult.tooLarge;
      }
      if (received < m.sizeBytes) {
        _delete(part); // conexão caiu no meio: tenta na próxima
        return DownloadResult.failed;
      }
      if (await _sha256Of(part.path) != m.sha256) {
        _delete(part);
        return DownloadResult.hashMismatch;
      }
      part.renameSync(pathOf(m));
      return DownloadResult.ok;
    } catch (_) {
      _delete(part);
      return DownloadResult.failed;
    }
  }

  @override
  Future<void> discardExcept(int? versionCode) async {
    if (!dir.existsSync()) return;
    final keep = versionCode == null ? null : 'ponto-terminal-$versionCode.apk';
    for (final f in dir.listSync().whereType<File>()) {
      if (f.uri.pathSegments.last != keep) _delete(f);
    }
  }

  static void _delete(File f) {
    try {
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }

  /// Fora da thread da tela: o APK tem ~200 MB.
  static Future<String> _sha256Of(String path) => Isolate.run(() async => (await sha256.bind(File(path).openRead()).first).toString());
}
