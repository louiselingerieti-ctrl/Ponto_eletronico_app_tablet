import 'dart:io';

import 'package:face_engine/face_engine.dart';
import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/composition_root.dart';
import 'package:ponto_terminal/app/platform/platform_io.dart';
import 'package:ponto_terminal/app/ui/face_flow.dart' show FaceEngineStatus;
import 'package:ponto_terminal/features/device_health/application/use_cases/terminal_startup.dart';

import '../support/fixtures.dart';

/// Pasta de dados como no Android, mas sem reconhecimento facial (como no navegador).
class _NoFacePlatform extends IoTerminalPlatform {
  _NoFacePlatform(Directory dir) : super(dataDirectory: dir);
  @override
  bool get faceRecognition => false;
}

/// Motor facial de mentira: registra o que o terminal pediu ao canal.
(FaceEngine, List<String>) _recordingEngine() {
  const channel = MethodChannel('test/face_engine');
  final calls = <String>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) async {
    calls.add(c.method);
    return null;
  });
  return (FaceEngine(channel), calls);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ponto_boot_'));
  tearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('boot completo sem provisionamento: abre, mas não libera captura', () async {
    final r = await bootTerminal(platform: IoTerminalPlatform(dataDirectory: dir), credentials: InMemoryCredentialStore());
    expect(r, isA<Booted>());
    final booted = r as Booted;
    expect(booted.readiness.blockers, {StartupBlocker.notProvisioned});
    await booted.services.dispose();
  });

  test('segunda instância é recusada enquanto a primeira está ativa', () async {
    final creds = InMemoryCredentialStore();
    final first = await bootTerminal(platform: IoTerminalPlatform(dataDirectory: dir), credentials: creds) as Booted;
    if (Platform.isWindows) {
      final second = await bootTerminal(platform: IoTerminalPlatform(dataDirectory: dir), credentials: creds);
      expect((second as BootBlocked).reason, 'ANOTHER_INSTANCE');
    }
    await first.services.dispose();
  });

  test('chave perdida no boot vai para manutenção', () async {
    final creds = InMemoryCredentialStore();
    final first = await bootTerminal(platform: IoTerminalPlatform(dataDirectory: dir), credentials: creds) as Booted;
    await first.services.dispose();
    creds.key = null;
    final r = await bootTerminal(platform: IoTerminalPlatform(dataDirectory: dir), credentials: creds);
    expect((r as BootBlocked).reason, 'STORAGE_keyLost');
  });

  test('Android: mesmos arquivos de sempre na pasta de dados, rosto ligado', () async {
    final r = await bootTerminal(platform: IoTerminalPlatform(dataDirectory: dir), credentials: InMemoryCredentialStore()) as Booted;
    expect(r.services.faceRecognition, isTrue);
    for (final name in ['terminal.db', 'terminal.lock']) {
      expect(File('${dir.path}/$name').existsSync(), isTrue, reason: name);
    }
    await r.services.dispose();
  });

  Future<List<String>> engineCallsAfterStart(IoTerminalPlatform platform) async {
    final (engine, calls) = _recordingEngine();
    final r = await bootTerminal(platform: platform, credentials: InMemoryCredentialStore(), faceEngine: engine) as Booted;
    await r.services.face.start();
    await pumpEventQueue();
    final status = r.services.face.status;
    await r.services.dispose();
    expect(status, FaceEngineStatus.ready);
    return calls;
  }

  test('Android: abre o detector e o modelo de reconhecimento', () async {
    expect(await engineCallsAfterStart(IoTerminalPlatform(dataDirectory: dir)), ['loadDetector', 'load']);
  });

  test('sem reconhecimento facial: abre só o detector (a foto do código precisa dele), nunca o modelo', () async {
    final r = await bootTerminal(platform: _NoFacePlatform(dir), credentials: InMemoryCredentialStore()) as Booted;
    expect(r.services.faceRecognition, isFalse);
    expect(r.services.face.recognition, isFalse);
    await r.services.dispose();
    final other = Directory.systemTemp.createTempSync('ponto_boot_noface_');
    addTearDown(() => other.deleteSync(recursive: true));
    expect(await engineCallsAfterStart(_NoFacePlatform(other)), ['loadDetector']);
  });
}
