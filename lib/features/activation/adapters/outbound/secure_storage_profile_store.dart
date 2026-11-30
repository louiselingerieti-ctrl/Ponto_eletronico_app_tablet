import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../application/ports/device_profile_store.dart';

/// Nome e estabelecimento do terminal para a tela (não é segredo; fica junto
/// dos demais dados do app, fora do backup do Android).
class SecureStorageProfileStore implements DeviceProfileStore {
  SecureStorageProfileStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage(aOptions: AndroidOptions(resetOnError: false));
  final FlutterSecureStorage _storage;
  static const _key = 'ponto.device_profile.v1';

  @override
  Future<DeviceProfile?> load() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final at = j['lastContactAt'] is String ? DateTime.tryParse(j['lastContactAt'] as String) : null;
      return DeviceProfile(name: j['name'] as String, establishmentName: j['establishmentName'] as String, lastContactAt: at);
    } catch (_) {
      return null; // perfil corrompido não bloqueia: o próximo contato o refaz
    }
  }

  @override
  Future<void> save(DeviceProfile p) => _storage.write(
        key: _key,
        value: jsonEncode({'name': p.name, 'establishmentName': p.establishmentName, 'lastContactAt': p.lastContactAt?.toUtc().toIso8601String()}),
      );
}
