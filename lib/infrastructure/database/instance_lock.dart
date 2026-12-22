import 'dart:io';

import 'instance_guard.dart';

/// Impede duas instâncias de atendimento sobre o mesmo banco.
///
/// Usa lock exclusivo de arquivo do SO. Em Windows o lock vale por handle; em
/// Android/Linux (fcntl) vale por processo, o que é o caso que importa ali.
class InstanceLock implements InstanceGuard {
  InstanceLock._(this._file);
  final RandomAccessFile _file;

  /// `null` se outra instância já detém o lock.
  static Future<InstanceLock?> tryAcquire(File lockFile) async {
    final raf = await lockFile.open(mode: FileMode.append);
    try {
      await raf.lock(FileLock.exclusive);
      return InstanceLock._(raf);
    } on FileSystemException {
      await raf.close();
      return null;
    }
  }

  @override
  Future<void> release() async {
    await _file.unlock();
    await _file.close();
  }
}
