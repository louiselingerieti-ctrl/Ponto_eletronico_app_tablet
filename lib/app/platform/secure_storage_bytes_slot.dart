import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../shared/storage/prefs_store.dart';

/// Bytes em base64 no armazenamento do flutter_secure_storage: no navegador é
/// onde a logo da empresa fica (não há pasta de dados).
class SecureStorageBytesSlot implements BytesSlot {
  SecureStorageBytesSlot(String name, {FlutterSecureStorage? storage})
      : _key = 'ponto.bytes.$name',
        _storage = storage ?? const FlutterSecureStorage();
  final String _key;
  final FlutterSecureStorage _storage;

  @override
  Future<Uint8List?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    try {
      return base64.decode(raw);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> write(Uint8List? bytes) => bytes == null ? _storage.delete(key: _key) : _storage.write(key: _key, value: base64.encode(bytes));
}
