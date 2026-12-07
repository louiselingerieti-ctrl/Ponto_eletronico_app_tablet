import 'dart:convert';
import 'dart:io';

import '../application/app_updater.dart';
import '../domain/update_manifest.dart';

/// Lê a release OFICIAL mais recente do repositório público do tablet
/// (`/releases/latest` ignora pré-releases) e o `update.json` anexado a ela.
/// Release sem `update.json` não oferece atualização.
class GitHubUpdateSource implements UpdateSource {
  GitHubUpdateSource({required this.repo, this.apiBase = 'https://api.github.com', this.requireHttps = false, HttpClient? client})
      : _client = client ?? (HttpClient()..connectionTimeout = const Duration(seconds: 15));

  /// `dono/repositorio`.
  final String repo;
  final String apiBase;

  /// Produção: o APK precisa vir por https.
  final bool requireHttps;
  final HttpClient _client;

  static const _timeout = Duration(seconds: 30);

  @override
  Future<UpdateManifest?> latest() async {
    final release = await _getJson(Uri.parse('$apiBase/repos/$repo/releases/latest'));
    if (release is! Map) return null;
    final assets = <String, Uri>{};
    for (final a in (release['assets'] as List?) ?? const []) {
      if (a is Map && a['name'] is String && a['browser_download_url'] is String) {
        final url = Uri.tryParse(a['browser_download_url'] as String);
        if (url != null) assets[a['name'] as String] = url;
      }
    }
    final manifestUrl = assets['update.json'];
    if (manifestUrl == null) return null;
    final json = await _getJson(manifestUrl);
    return UpdateManifest.fromJson(json, (name) {
      final url = assets[name];
      if (url == null || (requireHttps && url.scheme != 'https')) return null;
      return url;
    });
  }

  /// 404 → null (repositório sem release). Outras falhas lançam.
  Future<Object?> _getJson(Uri url) async {
    final req = await _client.getUrl(url).timeout(_timeout);
    req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
    req.headers.set(HttpHeaders.userAgentHeader, 'ponto-terminal');
    final res = await req.close().timeout(_timeout);
    final body = await utf8.decoder.bind(res).join().timeout(_timeout);
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}', uri: url);
    return jsonDecode(body);
  }
}
