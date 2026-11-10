import 'dart:io';

import 'package:ponto_terminal/infrastructure/database/app_database.dart';
import 'package:ponto_terminal/infrastructure/database/terminal_storage.dart';

import 'fixtures.dart';

class TempStorage {
  TempStorage() : dir = Directory.systemTemp.createTempSync('ponto_terminal_');
  final Directory dir;
  final credentials = InMemoryCredentialStore();

  File get dbFile => File('${dir.path}${Platform.pathSeparator}terminal.db');

  Future<StorageOpenResult> open() =>
      openTerminalStorage(databaseFile: dbFile, credentials: credentials);

  Future<AppDatabase> openOrFail() async {
    final r = await open();
    if (r is StorageOpened) return r.database;
    throw StateError('Storage blocked: ${(r as StorageBlocked).reason}');
  }

  void dispose() {
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  }
}
