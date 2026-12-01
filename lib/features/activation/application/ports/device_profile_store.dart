/// O que o tablet mostra sobre si mesmo (nome, estabelecimento) e o último
/// contato com o servidor. Não é segredo nem autorização: o escopo autorizado
/// fica em DeviceProvisioning, e o servidor decide tudo de novo a cada chamada.
class DeviceProfile {
  const DeviceProfile({required this.name, required this.establishmentName, this.lastContactAt});
  final String name;
  final String establishmentName;
  final DateTime? lastContactAt;

  DeviceProfile copyWith({String? name, String? establishmentName, DateTime? lastContactAt}) =>
      DeviceProfile(name: name ?? this.name, establishmentName: establishmentName ?? this.establishmentName, lastContactAt: lastContactAt ?? this.lastContactAt);
}

abstract interface class DeviceProfileStore {
  Future<DeviceProfile?> load();
  Future<void> save(DeviceProfile profile);
}
