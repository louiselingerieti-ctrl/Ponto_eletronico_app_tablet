import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../shared/storage/prefs_store.dart';
import '../../application/ports/device_profile_store.dart';
import '../../domain/settings_pin.dart';

/// Nome, estabelecimento e empresa do terminal para a tela (não é segredo; fica
/// junto dos demais dados do app, fora do backup do Android). A logo da empresa
/// vai à parte ([logo]): arquivo na pasta de dados no Android, base64 no navegador.
class SecureStorageProfileStore implements DeviceProfileStore {
  SecureStorageProfileStore({FlutterSecureStorage? storage, this.logo})
      : _storage = storage ?? const FlutterSecureStorage(aOptions: AndroidOptions(resetOnError: false));
  final FlutterSecureStorage _storage;
  final BytesSlot? logo;
  static const _key = 'ponto.device_profile.v1';

  @override
  Future<DeviceProfile?> load() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final at = j['lastContactAt'] is String ? DateTime.tryParse(j['lastContactAt'] as String) : null;
      var version = j['logoVersion'] is String ? j['logoVersion'] as String : null;
      final bytes = version == null ? null : await logo?.read();
      if (bytes == null) version = null; // logo sumiu: o próximo contato baixa de novo
      return DeviceProfile(
        name: j['name'] as String,
        establishmentName: j['establishmentName'] as String,
        lastContactAt: at,
        companyName: j['companyName'] is String ? j['companyName'] as String : '',
        logoVersion: version,
        logo: bytes,
        settingsPin: SettingsPin.fromJson(j['settingsPin']),
      );
    } catch (_) {
      return null; // perfil corrompido não bloqueia: o próximo contato o refaz
    }
  }

  @override
  Future<void> save(DeviceProfile p) async {
    await logo?.write(p.logo);
    await _storage.write(
      key: _key,
      value: jsonEncode({
        'name': p.name,
        'establishmentName': p.establishmentName,
        'lastContactAt': p.lastContactAt?.toUtc().toIso8601String(),
        'companyName': p.companyName,
        'logoVersion': p.logo == null ? null : p.logoVersion,
        'settingsPin': p.settingsPin?.toJson(),
      }),
    );
  }
}
