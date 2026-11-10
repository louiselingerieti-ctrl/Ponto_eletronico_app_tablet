import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/composition_root.dart';
import 'package:ponto_terminal/features/device_health/application/use_cases/terminal_startup.dart';

import '../support/fixtures.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ponto_boot_'));
  tearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('boot completo sem provisionamento: abre, mas não libera captura', () async {
    final r = await bootTerminal(dataDirectory: dir, credentials: InMemoryCredentialStore());
    expect(r, isA<Booted>());
    final booted = r as Booted;
    expect(booted.readiness.blockers, {StartupBlocker.notProvisioned});
    await booted.services.dispose();
  });

  test('segunda instância é recusada enquanto a primeira está ativa', () async {
    final creds = InMemoryCredentialStore();
    final first = await bootTerminal(dataDirectory: dir, credentials: creds) as Booted;
    if (Platform.isWindows) {
      final second = await bootTerminal(dataDirectory: dir, credentials: creds);
      expect((second as BootBlocked).reason, 'ANOTHER_INSTANCE');
    }
    await first.services.dispose();
  });

  test('chave perdida no boot vai para manutenção', () async {
    final creds = InMemoryCredentialStore();
    final first = await bootTerminal(dataDirectory: dir, credentials: creds) as Booted;
    await first.services.dispose();
    creds.key = null;
    final r = await bootTerminal(dataDirectory: dir, credentials: creds);
    expect((r as BootBlocked).reason, 'STORAGE_keyLost');
  });
}
