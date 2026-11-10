import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/device_health/application/use_cases/terminal_startup.dart';
import 'package:ponto_terminal/infrastructure/database/terminal_storage.dart';

import '../support/fixtures.dart';

String _dartExecutable() {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final exe = '$root${Platform.pathSeparator}bin${Platform.pathSeparator}'
        '${Platform.isWindows ? 'dart.bat' : 'dart'}';
    if (File(exe).existsSync()) return exe;
  }
  return 'dart';
}

/// Inicia o gravador, espera [commitsBeforeKill] commits e o mata à força
/// (TerminateProcess/SIGKILL), sem fechar o banco. Retorna os commits vistos.
Future<Map<int, String>> runAndKill(Directory dir, int commitsBeforeKill) async {
  final p = await Process.start(
    _dartExecutable(),
    ['run', 'test/support/crash_writer.dart', dir.path],
    runInShell: Platform.isWindows,
  );
  final seen = <int, String>{};
  final done = Completer<void>();
  final err = StringBuffer();
  p.stderr.transform(utf8.decoder).listen(err.write);
  p.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
    final parts = line.split(' ');
    if (parts.first == 'COMMITTED') {
      seen[int.parse(parts[1])] = parts[2];
      if (seen.length >= commitsBeforeKill && !done.isCompleted) done.complete();
    } else if (parts.first == 'BLOCKED' || parts.first == 'FAILED') {
      if (!done.isCompleted) done.completeError(StateError(line));
    }
  });
  await done.future.timeout(const Duration(minutes: 4), onTimeout: () {
    p.kill(ProcessSignal.sigkill);
    throw TimeoutException('gravador não respondeu: $err');
  });
  // Mata a árvore (no Windows o dart.bat abre um filho).
  if (Platform.isWindows) {
    await Process.run('taskkill', ['/F', '/T', '/PID', '${p.pid}']);
  } else {
    p.kill(ProcessSignal.sigkill);
  }
  await p.exitCode;
  return seen;
}

void main() {
  test('matar o processo durante gravações não perde nem corrompe eventos', () async {
    final dir = Directory.systemTemp.createTempSync('ponto_crash_');
    addTearDown(() {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });

    final confirmed = <int, String>{};
    for (var round = 0; round < 3; round++) {
      final seen = await runAndKill(dir, 25);
      expect(seen.keys.toSet().intersection(confirmed.keys.toSet()), isEmpty,
          reason: 'sequência nunca é reutilizada após a queda');
      confirmed.addAll(seen);
    }

    final r = await openTerminalStorage(
      databaseFile: File('${dir.path}/terminal.db'),
      credentials: FileCredentialStore(File('${dir.path}/credentials.json')),
    );
    expect(r, isA<StorageOpened>());
    final db = (r as StorageOpened).database;
    addTearDown(db.close);
    final h = Harness(db);

    final rows = await db.select(db.punchEventsTable).get();
    final stored = {for (final e in rows) e.deviceSequence: e.eventId};
    // Todo commit anunciado pelo filho está no disco, com o mesmo eventId.
    for (final entry in confirmed.entries) {
      expect(stored[entry.key], entry.value, reason: 'seq ${entry.key} confirmada e perdida');
    }

    final ledger = await h.events.inspectLedger();
    expect(ledger.isIntact, isTrue, reason: ledger.problems.join('; '));
    final readiness = await TerminalStartup(
            queue: h.queue, events: h.events, provisioning: h.provisioning,
            incidents: h.incidents, now: () => h.now)
        .run();
    expect(readiness.canCapture, isTrue);
    expect(readiness.pendingCount, rows.length);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
