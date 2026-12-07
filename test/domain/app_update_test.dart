import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/update/application/app_updater.dart';
import 'package:ponto_terminal/features/update/domain/update_manifest.dart';
import 'package:ponto_terminal/features/device_health/application/ports/device_health_ports.dart';

final _apk = Uri.parse('https://example.test/ponto-terminal-0.5.4.apk');
final _sha = 'a' * 64;
Map<String, Object?> _json({Object? code = 24, Object? sha, Object? size = 1000, Object? apk = 'ponto-terminal-0.5.4.apk'}) =>
    {'versionCode': code, 'versionName': '0.5.4', 'apk': apk, 'sha256': sha ?? _sha, 'sizeBytes': size};
Uri? _resolve(String name) => name == 'ponto-terminal-0.5.4.apk' ? _apk : null;
UpdateManifest _m(int code) => UpdateManifest(versionCode: code, versionName: '0.5.$code', apkUrl: _apk, sha256: _sha, sizeBytes: 1000);

class FakeSource implements UpdateSource {
  UpdateManifest? next;
  Object? fail;
  int calls = 0;
  @override
  Future<UpdateManifest?> latest() async {
    calls++;
    if (fail != null) throw fail!;
    return next;
  }
}

class FakeStore implements UpdateStore {
  final ready = <int>{};
  DownloadResult result = DownloadResult.ok;
  final fetched = <int>[];
  int? keptOnly = -1;
  @override
  Future<bool> isReady(UpdateManifest m) async => ready.contains(m.versionCode);
  @override
  Future<DownloadResult> fetch(UpdateManifest m) async {
    fetched.add(m.versionCode);
    if (result == DownloadResult.ok) ready.add(m.versionCode);
    return result;
  }
  @override
  Future<void> discardExcept(int? versionCode) async {
    keptOnly = versionCode;
    ready.removeWhere((c) => c != versionCode);
  }
  @override
  String pathOf(UpdateManifest m) => '/updates/${m.versionCode}.apk';
}

class FakeInstaller implements UpdateInstaller {
  bool allowed = true;
  final installed = <String>[];
  var settingsOpened = 0;
  @override
  Future<bool> canInstall() async => allowed;
  Object? installFail, settingsFail;
  @override
  Future<void> install(String path) async {
    if (installFail != null) throw installFail!;
    installed.add(path);
  }
  @override
  Future<void> openPermissionSettings() async {
    if (settingsFail != null) throw settingsFail!;
    settingsOpened++;
  }
}

class FakeIncidents implements IncidentLog {
  final codes = <String>[];
  @override
  Future<void> record(String code, {required DateTime at, String? detail}) async => codes.add(code);
}

void main() {
  group('UpdateManifest', () {
    test('lê o update.json da release e resolve o APK pelo nome do anexo', () {
      final m = UpdateManifest.fromJson(_json(), _resolve)!;
      expect([m.versionCode, m.versionName, m.apkUrl, m.sha256, m.sizeBytes], [24, '0.5.4', _apk, _sha, 1000]);
    });

    test('recusa manifesto incompleto ou fora do formato', () {
      expect(UpdateManifest.fromJson(_json(code: '24'), _resolve), isNull);
      expect(UpdateManifest.fromJson(_json(code: 0), _resolve), isNull);
      expect(UpdateManifest.fromJson(_json(sha: 'xyz'), _resolve), isNull);
      expect(UpdateManifest.fromJson(_json(size: 0), _resolve), isNull);
      expect(UpdateManifest.fromJson(_json(size: UpdateManifest.maxBytes + 1), _resolve), isNull);
      expect(UpdateManifest.fromJson(_json(apk: 'outro.apk'), _resolve), isNull, reason: 'APK não anexado à release');
      expect(UpdateManifest.fromJson('texto', _resolve), isNull);
    });

    test('número da versão (build) sai do appVersion', () {
      expect(buildNumberOf('0.5.4+24'), 24);
      expect(buildNumberOf('0.5.4'), isNull);
    });
  });

  group('AppUpdater', () {
    late FakeSource source;
    late FakeStore store;
    late FakeInstaller installer;
    late FakeIncidents incidents;
    late AppUpdater updater;
    setUp(() {
      source = FakeSource();
      store = FakeStore();
      installer = FakeInstaller();
      incidents = FakeIncidents();
      updater = AppUpdater(source: source, store: store, installer: installer, installedCode: 23, incidents: incidents, now: () => DateTime.utc(2026, 12, 7));
    });

    test('versão nova → baixa e fica pronta para instalar', () async {
      source.next = _m(24);
      await updater.check();
      expect(store.fetched, [24]);
      expect(updater.status, isA<UpdateReady>().having((s) => s.manifest.versionCode, 'versão', 24));
    });

    test('mesma versão ou mais antiga → nada a fazer e apaga downloads velhos', () async {
      source.next = _m(23);
      await updater.check();
      expect(store.fetched, isEmpty);
      expect(updater.status, isA<NoUpdate>());
      expect(store.keptOnly, isNull);
    });

    test('já baixada e conferida → não baixa de novo', () async {
      store.ready.add(24);
      source.next = _m(24);
      await updater.check();
      expect(store.fetched, isEmpty);
      expect(updater.status, isA<UpdateReady>());
    });

    test('arquivo diferente do publicado → descarta, incidente UPDATE_HASH_MISMATCH', () async {
      source.next = _m(24);
      store.result = DownloadResult.hashMismatch;
      await updater.check();
      expect(updater.status, isA<UpdateFailed>());
      expect(incidents.codes, ['UPDATE_HASH_MISMATCH']);
    });

    test('arquivo errado → não baixa de novo a mesma versão a cada 6 h', () async {
      source.next = _m(24);
      store.result = DownloadResult.hashMismatch;
      await updater.check();
      await updater.check();
      expect(store.fetched, [24]);
      expect(incidents.codes, ['UPDATE_HASH_MISMATCH']);
      source.next = _m(25); // versão corrigida publicada
      store.result = DownloadResult.ok;
      await updater.check();
      expect(updater.status, isA<UpdateReady>());
    });

    test('sem espaço no tablet → não baixa, incidente UPDATE_NO_SPACE', () async {
      source.next = _m(24);
      store.result = DownloadResult.noSpace;
      await updater.check();
      expect(updater.status, isA<UpdateFailed>().having((s) => s.code, 'código', 'UPDATE_NO_SPACE'));
      expect(incidents.codes, ['UPDATE_NO_SPACE']);
    });

    test('instalador do Android falhou → failed (a tela avisa)', () async {
      source.next = _m(24);
      await updater.check();
      installer.installFail = Exception('ActivityNotFound');
      expect(await updater.install(), InstallOutcome.failed);
    });

    test('tela de permissão não abriu → false', () async {
      installer.settingsFail = Exception('ActivityNotFound');
      expect(await updater.openPermissionSettings(), isFalse);
    });

    test('sem rede → continua como estava e tenta na próxima', () async {
      source.next = _m(24);
      await updater.check();
      source.fail = Exception('offline');
      await updater.check();
      expect(updater.status, isA<UpdateReady>());
      expect(incidents.codes, isEmpty);
    });

    test('instalar sem a permissão do Android → pede a permissão, não instala', () async {
      source.next = _m(24);
      await updater.check();
      installer.allowed = false;
      expect(await updater.install(), InstallOutcome.needsPermission);
      expect(installer.installed, isEmpty);
    });

    test('instalar com tudo pronto → abre o instalador com o arquivo conferido', () async {
      source.next = _m(24);
      await updater.check();
      expect(await updater.install(), InstallOutcome.started);
      expect(installer.installed, ['/updates/24.apk']);
    });

    test('instalar sem atualização pronta → nada', () async {
      expect(await updater.install(), InstallOutcome.notReady);
    });

    test('avisa quem acompanha quando muda o estado', () async {
      var changes = 0;
      updater.onChanged = () => changes++;
      source.next = _m(24);
      await updater.check();
      expect(changes, greaterThan(0));
    });
  });
}
