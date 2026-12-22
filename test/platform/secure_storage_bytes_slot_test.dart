import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/platform/secure_storage_bytes_slot.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('grava e relê os mesmos bytes; null apaga', () async {
    final slot = SecureStorageBytesSlot('company_logo');
    expect(await slot.read(), isNull, reason: 'nunca gravado');
    final png = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0, 255, 7]);
    await slot.write(png);
    expect(await SecureStorageBytesSlot('company_logo').read(), png);
    await slot.write(null);
    expect(await slot.read(), isNull);
  });

  test('valor ilegível = ausente (o próximo contato baixa a logo de novo)', () async {
    FlutterSecureStorage.setMockInitialValues({'ponto.bytes.company_logo': '%%% não é base64'});
    expect(await SecureStorageBytesSlot('company_logo').read(), isNull);
  });
}
