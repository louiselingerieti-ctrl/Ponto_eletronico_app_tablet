import 'dart:io';
import 'dart:typed_data';

import '../../shared/storage/prefs_store.dart';

/// Preferências em arquivos na pasta de dados do app (Android). Grava num
/// `.tmp` e troca pelo nome final, para nunca deixar arquivo pela metade.
class FilePrefsStore implements PrefsStore {
  FilePrefsStore(this.dir);
  final Directory dir;

  File _file(String name) => File('${dir.path}/$name');

  @override
  Future<String?> read(String name) async {
    final f = _file(name);
    return f.existsSync() ? f.readAsString() : null;
  }

  @override
  Future<void> write(String name, String value) async {
    final f = _file(name);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(value, flush: true);
    await tmp.rename(f.path);
  }
}

/// Bytes num arquivo (a logo da empresa em `company-logo.img`).
class FileBytesSlot implements BytesSlot {
  FileBytesSlot(this.file);
  final File file;

  @override
  Future<Uint8List?> read() async {
    try {
      return await file.exists() ? await file.readAsBytes() : null;
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<void> write(Uint8List? bytes) async {
    try {
      if (bytes == null) {
        if (await file.exists()) await file.delete();
      } else {
        await file.writeAsBytes(bytes, flush: true);
      }
    } on FileSystemException {
      // sem a logo o terminal segue com a marca padrão
    }
  }
}
