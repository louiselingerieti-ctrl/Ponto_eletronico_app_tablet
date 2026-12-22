import 'package:face_engine/face_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('br.com.ponto/face_engine');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'jpegFromFrame') return Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2]);
      return null;
    });
  });
  tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

  test('jpegFromFrame envia o quadro, a rotação, o lado maior e a qualidade e devolve os bytes', () async {
    final frame = CameraFrame(nv21: Uint8List(6 * 4 * 3 ~/ 2), width: 6, height: 4, rotation: 270);
    final jpeg = await FaceEngine().jpegFromFrame(frame);
    expect(jpeg, [0xFF, 0xD8, 0xFF, 0xE0, 1, 2]);
    final c = calls.single;
    expect(c.method, 'jpegFromFrame');
    final args = c.arguments as Map;
    expect(args['width'], 6);
    expect(args['height'], 4);
    expect(args['rotation'], 270);
    expect(args['maxSide'], 640);
    expect(args['quality'], 70);
    expect(args['maxBytes'], 200000);
    expect((args['nv21'] as Uint8List).length, 36);
    expect(args.containsKey('rgba'), isFalse, reason: 'o Android recebe o mesmo de sempre');
  });

  test('quadro do navegador: RGBA vai junto para a foto e para a detecção', () async {
    final rgba = Uint8List(6 * 4 * 4);
    final frame = CameraFrame(nv21: Uint8List(0), width: 6, height: 4, rotation: 0, rgba: rgba);
    await FaceEngine().jpegFromFrame(frame);
    await FaceEngine().detect(frame).catchError((_) => const Detection(faces: [], uprightWidth: 0, uprightHeight: 0, inferenceMs: 0, totalMs: 0));
    for (final c in calls) {
      expect((c.arguments as Map)['rgba'], rgba, reason: c.method);
    }
    expect(calls.map((c) => c.method), ['jpegFromFrame', 'detect']);
  });

  test('jpegFromFrame recusa resposta que não é JPEG', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => Uint8List.fromList([1, 2, 3]));
    final frame = CameraFrame(nv21: Uint8List(36), width: 6, height: 4, rotation: 0);
    expect(() => FaceEngine().jpegFromFrame(frame), throwsA(isA<FormatException>()));
  });
}
