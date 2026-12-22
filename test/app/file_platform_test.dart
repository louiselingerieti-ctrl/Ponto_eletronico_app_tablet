import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/platform/file_prefs_store.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('plat'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('FilePrefsStore: ausente = null; grava sem deixar .tmp; relê', () async {
    final p = FilePrefsStore(dir);
    expect(await p.read('a.json'), isNull);
    await p.write('a.json', '{"x":1}');
    expect(await FilePrefsStore(dir).read('a.json'), '{"x":1}');
    expect(File('${dir.path}/a.json.tmp').existsSync(), isFalse);
  });

  test('FileBytesSlot: grava, lê e apaga com null', () async {
    final f = File('${dir.path}/company-logo.img');
    final s = FileBytesSlot(f);
    expect(await s.read(), isNull);
    await s.write(Uint8List.fromList([1, 2, 3]));
    expect(await FileBytesSlot(f).read(), [1, 2, 3]);
    await s.write(null);
    expect(f.existsSync(), isFalse);
    expect(await s.read(), isNull);
  });
}
