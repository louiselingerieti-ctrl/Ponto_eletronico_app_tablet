import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/platform/file_prefs_store.dart';
import 'package:ponto_terminal/app/ui/photo_light.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('prefs'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('sem arquivo: luz desligada', () async {
    final s = PhotoLightSetting();
    await s.load(FilePrefsStore(dir));
    expect(s.value, isFalse);
  });

  test('ligar grava; outra instância (reinício) lê ligada', () async {
    final a = PhotoLightSetting();
    await a.load(FilePrefsStore(dir));
    await a.set(true);
    expect(a.value, isTrue);
    expect(File('${dir.path}/terminal-prefs.json').existsSync(), isTrue, reason: 'mesmo arquivo de sempre no Android');

    final b = PhotoLightSetting();
    await b.load(FilePrefsStore(dir));
    expect(b.value, isTrue);

    await b.set(false);
    final c = PhotoLightSetting();
    await c.load(FilePrefsStore(dir));
    expect(c.value, isFalse);
  });

  test('arquivo corrompido: desligada, sem erro', () async {
    File('${dir.path}/terminal-prefs.json').writeAsStringSync('{não é json');
    final s = PhotoLightSetting();
    await s.load(FilePrefsStore(dir));
    expect(s.value, isFalse);
  });
}
