/// Último estado que o SERVIDOR informou. O app nunca muda o estado por conta
/// própria: só registra a resposta (401 device_suspended, device_revoked…).
enum DeviceStatus {
  active('ACTIVE'),
  suspended('SUSPENDED'),
  reprovisioning('REPROVISIONING'),

  /// Revogado no portal: final. O terminal para de chamar a API.
  revoked('REVOKED'),

  /// Companhia ou estabelecimento desativado: volta sozinho quando reativado.
  scopeInactive('SCOPE_INACTIVE');

  const DeviceStatus(this.wire);
  final String wire;

  static DeviceStatus fromWire(String value) =>
      values.firstWhere((s) => s.wire == value,
          orElse: () => throw FormatException('DeviceStatus inválido: $value'));
}

/// Escopo autorizado pelo servidor para este terminal. O app nunca amplia este
/// escopo: só o lê para recusar marcações fora dele.
class DeviceProvisioning {
  DeviceProvisioning({
    required this.tenantId,
    required this.deviceId,
    required this.establishmentId,
    required Set<String> companyIds,
    required this.scopeRevision,
    required this.status,
    required this.contractVersion,
  }) : companyIds = Set.unmodifiable(companyIds) {
    if (this.companyIds.isEmpty) {
      throw ArgumentError('Terminal sem companhia autorizada.');
    }
  }

  final String tenantId;
  final String deviceId;
  final String establishmentId;
  final Set<String> companyIds;
  final int scopeRevision;
  final DeviceStatus status;
  final int contractVersion;

  bool authorizes({required String tenantId, required String companyId}) =>
      tenantId == this.tenantId && companyIds.contains(companyId);
}
