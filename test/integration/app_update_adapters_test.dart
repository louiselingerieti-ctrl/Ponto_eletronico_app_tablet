import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/update/adapters/github_update_source.dart';
import 'package:ponto_terminal/features/update/adapters/file_update_store.dart';
import 'package:ponto_terminal/features/update/application/app_updater.dart';
import 'package:ponto_terminal/features/update/domain/update_manifest.dart';

/// Servidor local que responde como a API do GitHub e o download dos anexos.
void main() {
  late HttpServer server;
  late String base;
  late Map<String, Object Function()> routes;
  final apkBytes = utf8.encode('APK de teste, sem dado pessoal');
  final apkSha = sha256.convert(apkBytes).toString();

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = 'http://127.0.0.1:${server.port}';
    routes = {};
    server.listen((req) async {
      final r = routes[req.uri.path];
      if (r == null) {
        req.response.statusCode = 404;
      } else {
        final body = r();
        if (body is List<int>) {
          req.response.add(body);
        } else {
          req.response.headers.contentType = ContentType.json;
          req.response.write(jsonEncode(body));
        }
      }
      await req.response.close();
    });
  });
  tearDown(() => server.close(force: true));

  Map<String, Object> release() => {
        'tag_name': 'v0.5.4',
        'assets': [
          {'name': 'update.json', 'browser_download_url': '$base/dl/update.json'},
          {'name': 'ponto-terminal-0.5.4.apk', 'browser_download_url': '$base/dl/app.apk'},
        ],
      };
  Map<String, Object> manifest() => {'versionCode': 24, 'versionName': '0.5.4', 'apk': 'ponto-terminal-0.5.4.apk', 'sha256': apkSha, 'sizeBytes': apkBytes.length};

  group('GitHubUpdateSource', () {
    test('lê a release oficial (latest) e o update.json dela', () async {
      routes['/repos/dono/repo/releases/latest'] = release;
      routes['/dl/update.json'] = manifest;
      final m = await GitHubUpdateSource(repo: 'dono/repo', apiBase: base).latest();
      expect(m!.versionCode, 24);
      expect(m.apkUrl.toString(), '$base/dl/app.apk');
    });

    test('release sem update.json → nenhuma atualização', () async {
      routes['/repos/dono/repo/releases/latest'] = () => {'tag_name': 'v0.5.3', 'assets': <Object>[]};
      expect(await GitHubUpdateSource(repo: 'dono/repo', apiBase: base).latest(), isNull);
    });

    test('nenhuma release (404) → nenhuma atualização', () async {
      expect(await GitHubUpdateSource(repo: 'dono/repo', apiBase: base).latest(), isNull);
    });

    test('endereço do APK fora de https → recusado em produção', () async {
      routes['/repos/dono/repo/releases/latest'] = release;
      routes['/dl/update.json'] = manifest;
      final m = await GitHubUpdateSource(repo: 'dono/repo', apiBase: base, requireHttps: true).latest();
      expect(m, isNull);
    });
  });

  group('FileUpdateStore', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('upd'));
    tearDown(() => dir.deleteSync(recursive: true));
    UpdateManifest m({String? sha, int? size}) =>
        UpdateManifest(versionCode: 24, versionName: '0.5.4', apkUrl: Uri.parse('$base/dl/app.apk'), sha256: sha ?? apkSha, sizeBytes: size ?? apkBytes.length);

    test('baixa, confere o SHA-256 e deixa pronto', () async {
      routes['/dl/app.apk'] = () => apkBytes;
      final store = FileUpdateStore(dir);
      expect(await store.fetch(m()), DownloadResult.ok);
      expect(await store.isReady(m()), isTrue);
      expect(File(store.pathOf(m())).readAsBytesSync(), apkBytes);
    });

    test('SHA-256 diferente → apaga o arquivo', () async {
      routes['/dl/app.apk'] = () => apkBytes;
      final store = FileUpdateStore(dir);
      expect(await store.fetch(m(sha: 'b' * 64)), DownloadResult.hashMismatch);
      expect(dir.listSync(), isEmpty);
    });

    test('maior que o anunciado → para e apaga', () async {
      routes['/dl/app.apk'] = () => apkBytes;
      final store = FileUpdateStore(dir);
      expect(await store.fetch(m(size: 5)), DownloadResult.tooLarge);
      expect(dir.listSync(), isEmpty);
    });

    test('download falhou (404) → failed, sem arquivo', () async {
      final store = FileUpdateStore(dir);
      expect(await store.fetch(m()), DownloadResult.failed);
      expect(dir.listSync(), isEmpty);
    });

    test('arquivo adulterado depois de baixado → não está mais pronto', () async {
      routes['/dl/app.apk'] = () => apkBytes;
      final store = FileUpdateStore(dir);
      await store.fetch(m());
      File(store.pathOf(m())).writeAsStringSync('outro conteúdo');
      expect(await store.isReady(m()), isFalse);
    });

    test('corpo menor que o anunciado (conexão caiu) → failed, não é hash errado', () async {
      routes['/dl/app.apk'] = () => apkBytes;
      final store = FileUpdateStore(dir);
      expect(await store.fetch(m(size: apkBytes.length + 10)), DownloadResult.failed);
      expect(dir.listSync(), isEmpty);
    });

    test('servidor que aceita e não responde → failed depois do tempo limite', () async {
      final mute = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final held = <Socket>[];
      mute.listen(held.add); // aceita e fica calado
      final store = FileUpdateStore(dir, responseTimeout: const Duration(milliseconds: 300));
      final r = await store.fetch(UpdateManifest(versionCode: 24, versionName: '0.5.4', apkUrl: Uri.parse('http://127.0.0.1:${mute.port}/app.apk'), sha256: apkSha, sizeBytes: apkBytes.length));
      expect(r, DownloadResult.failed);
      for (final s in held) {
        s.destroy();
      }
      await mute.close();
    });

    test('pouco espaço livre → noSpace, sem baixar', () async {
      routes['/dl/app.apk'] = () => apkBytes;
      final store = FileUpdateStore(dir, freeBytes: () async => 10);
      expect(await store.fetch(m()), DownloadResult.noSpace);
      expect(dir.listSync(), isEmpty);
    });

    test('discardExcept apaga as outras versões', () async {
      File('${dir.path}/ponto-terminal-23.apk').writeAsStringSync('velho');
      File('${dir.path}/ponto-terminal-24.apk').writeAsStringSync('novo');
      await FileUpdateStore(dir).discardExcept(24);
      expect(dir.listSync().map((f) => f.uri.pathSegments.last), ['ponto-terminal-24.apk']);
    });
  });
}
