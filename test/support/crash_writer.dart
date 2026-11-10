// Processo filho do teste de queda. Grava marcações sem parar e imprime
// "COMMITTED <seq> <eventId>" logo após cada commit. O teste o mata à força.
// Uso: dart run test/support/crash_writer.dart <diretório>
import 'dart:io';

import 'package:ponto_terminal/features/punch/application/use_cases/register_punch.dart';
import 'package:ponto_terminal/infrastructure/database/terminal_storage.dart';

import 'fixtures.dart';

Future<void> main(List<String> args) async {
  final dir = args.single;
  final result = await openTerminalStorage(
    databaseFile: File('$dir/terminal.db'),
    credentials: FileCredentialStore(File('$dir/credentials.json')),
  );
  if (result is! StorageOpened) {
    stdout.writeln('BLOCKED ${(result as StorageBlocked).reason}');
    exit(2);
  }
  final h = Harness(result.database, start: DateTime.now().toUtc());
  if (await h.provisioning.load() == null) {
    await h.provisioning.save(syntheticProvisioning());
  }
  final uc = h.registerPunch();
  stdout.writeln('READY');
  for (var i = 1;; i++) {
    final out = await uc.execute(syntheticRequest(person: i));
    if (out is PunchRecordedLocally) {
      stdout.writeln('COMMITTED ${out.committed.deviceSequence} ${out.committed.eventId}');
    } else {
      stdout.writeln('FAILED $out');
      exit(3);
    }
  }
}
