import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/photo_light.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('prefs'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('sem arquivo: luz desligada', () async {
    final s = PhotoLightSetting();
    await s.load(File('${dir.path}/terminal-prefs.json'));
    expect(s.value, isFalse);
  });

  test('ligar grava; outra instância (reinício) lê ligada', () async {
    final f = File('${dir.path}/terminal-prefs.json');
    final a = PhotoLightSetting();
    await a.load(f);
    await a.set(true);
    expect(a.value, isTrue);

    final b = PhotoLightSetting();
    await b.load(f);
    expect(b.value, isTrue);

    await b.set(false);
    final c = PhotoLightSetting();
    await c.load(f);
    expect(c.value, isFalse);
  });

  test('arquivo corrompido: desligada, sem erro', () async {
    final f = File('${dir.path}/terminal-prefs.json')..writeAsStringSync('{não é json');
    final s = PhotoLightSetting();
    await s.load(f);
    expect(s.value, isFalse);
  });
}
