import '../../domain/device_provisioning.dart';

abstract interface class ProvisioningStore {
  /// `null` quando o terminal ainda não foi provisionado.
  Future<DeviceProvisioning?> load();

  /// Grava o escopo recebido do servidor (Fase 2: após ativação verificada).
  Future<void> save(DeviceProvisioning provisioning);
}
