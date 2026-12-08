import 'dart:typed_data';

import '../../domain/settings_pin.dart';

/// O que o tablet mostra sobre si mesmo (nome, estabelecimento, a empresa e a
/// logo dela) e o último contato com o servidor. Não é segredo nem autorização:
/// o escopo autorizado fica em DeviceProvisioning, e o servidor decide tudo de
/// novo a cada chamada.
class DeviceProfile {
  const DeviceProfile({
    required this.name,
    required this.establishmentName,
    this.lastContactAt,
    this.companyName = '',
    this.logoVersion,
    this.logo,
    this.settingsPin,
  });
  final String name;
  final String establishmentName;
  final DateTime? lastContactAt;

  /// Nome da empresa do terminal ('' = ainda não recebido: mostra a marca padrão).
  final String companyName;

  /// Versão da logo guardada (a `companyPhotoUpdatedAt` do servidor); null = sem logo.
  final String? logoVersion;

  /// A imagem da logo (JPEG, PNG ou WebP), quando há.
  final Uint8List? logo;

  /// PIN das Configurações e do "Atualizar" (resumo vindo do servidor). null = fechado.
  final SettingsPin? settingsPin;

  DeviceProfile copyWith({String? name, String? establishmentName, DateTime? lastContactAt}) => DeviceProfile(
        name: name ?? this.name,
        establishmentName: establishmentName ?? this.establishmentName,
        lastContactAt: lastContactAt ?? this.lastContactAt,
        companyName: companyName,
        logoVersion: logoVersion,
        logo: logo,
        settingsPin: settingsPin,
      );
}

abstract interface class DeviceProfileStore {
  Future<DeviceProfile?> load();
  Future<void> save(DeviceProfile profile);
}
