import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../application/ports/device_profile_store.dart';
import '../../domain/settings_pin.dart';

/// Nome, estabelecimento e empresa do terminal para a tela (não é segredo; fica
/// junto dos demais dados do app, fora do backup do Android). A logo da empresa
/// vai num arquivo à parte ([logoFile]), na pasta de dados do app.
class SecureStorageProfileStore implements DeviceProfileStore {
  SecureStorageProfileStore({FlutterSecureStorage? storage, this.logoFile})
      : _storage = storage ?? const FlutterSecureStorage(aOptions: AndroidOptions(resetOnError: false));
  final FlutterSecureStorage _storage;
  final File? logoFile;
  static const _key = 'ponto.device_profile.v1';

  @override
  Future<DeviceProfile?> load() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final at = j['lastContactAt'] is String ? DateTime.tryParse(j['lastContactAt'] as String) : null;
      var version = j['logoVersion'] is String ? j['logoVersion'] as String : null;
      final logo = version == null ? null : await _readLogo();
      if (logo == null) version = null; // arquivo sumiu: o próximo contato baixa de novo
      return DeviceProfile(
        name: j['name'] as String,
        establishmentName: j['establishmentName'] as String,
        lastContactAt: at,
        companyName: j['companyName'] is String ? j['companyName'] as String : '',
        logoVersion: version,
        logo: logo,
        settingsPin: SettingsPin.fromJson(j['settingsPin']),
      );
    } catch (_) {
      return null; // perfil corrompido não bloqueia: o próximo contato o refaz
    }
  }

  @override
  Future<void> save(DeviceProfile p) async {
    final f = logoFile;
    if (f != null) {
      try {
        if (p.logo == null) {
          if (await f.exists()) await f.delete();
        } else {
          await f.writeAsBytes(p.logo!, flush: true);
        }
      } on FileSystemException {
        // sem a logo o terminal segue com a marca padrão
      }
    }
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

  Future<Uint8List?> _readLogo() async {
    final f = logoFile;
    if (f == null) return null;
    try {
      return await f.exists() ? await f.readAsBytes() : null;
    } on FileSystemException {
      return null;
    }
  }
}
