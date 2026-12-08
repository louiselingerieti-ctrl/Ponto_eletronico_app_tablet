import 'dart:typed_data';

import '../../domain/device_assertion.dart';
import '../../domain/settings_pin.dart';

/// API do terminal no backend (`/v1/devices/*` e `/v1/device/*`).
/// Erros chegam sempre como [DeviceApiFailure]; nunca como exceção de transporte.
abstract interface class DeviceApi {
  Future<ActivationResult> activate({
    required String activationCode,
    required PublicJwk publicKey,
    required String appVersion,
    required String os,
    String? model,
    int? sdkInt,
  });

  Future<DeviceToken> token({required String deviceId, required String tenantId, required String signedAssertion});

  Future<DeviceConfig> config(String accessToken);

  Future<HeartbeatAck> health(String accessToken, HealthReport report);

  /// Logo da empresa do terminal. null = a empresa não tem logo (404).
  Future<CompanyLogo?> companyLogo(String accessToken);

  /// Hora do servidor na última resposta recebida (header `Date`, inclusive em
  /// erro). `null` = ainda sem resposta. Quem chama compara com o PRÓPRIO
  /// relógio logo após a resposta, para assinar com a hora do servidor quando
  /// o relógio do tablet está errado.
  DateTime? get lastServerDate;
}

class ActivationResult {
  const ActivationResult({required this.deviceId, required this.tenantId, required this.companyId, required this.establishmentId, required this.scopeRevision});
  final String deviceId, tenantId, companyId, establishmentId;
  final int scopeRevision;
}

class DeviceToken {
  const DeviceToken({required this.accessToken, required this.expiresIn, required this.serverTime});
  final String accessToken;
  final Duration expiresIn;
  final DateTime serverTime;
}

class DeviceConfig {
  const DeviceConfig({
    required this.deviceId,
    required this.tenantId,
    required this.companyIds,
    required this.establishmentId,
    required this.establishmentName,
    required this.name,
    required this.scopeRevision,
    required this.heartbeatInterval,
    required this.serverTime,
    this.companyName = '',
    this.companyLogoVersion,
    this.settingsPin,
  });

  /// PIN das Configurações (só o resumo). null = a empresa ainda não definiu.
  final SettingsPin? settingsPin;
  final String deviceId, tenantId, establishmentId, establishmentName, name;
  /// Nome da empresa ('' = servidor antigo, que ainda não manda).
  final String companyName;

  /// Versão da logo da empresa; null = sem logo.
  final String? companyLogoVersion;
  final Set<String> companyIds;
  final int scopeRevision;
  final Duration heartbeatInterval;
  final DateTime serverTime;
}

class HealthReport {
  const HealthReport({required this.appVersion, required this.pendingCount, required this.clockQuality, this.oldestPendingAt, this.lastIncidentCodes = const []});
  final String appVersion;
  final int pendingCount;
  final String clockQuality;
  final DateTime? oldestPendingAt;
  final List<String> lastIncidentCodes;
}

class HeartbeatAck {
  const HeartbeatAck({required this.nextHeartbeat, required this.serverTime});
  final Duration nextHeartbeat;
  final DateTime serverTime;
}

enum DeviceApiFailureKind {
  /// Sem rede, DNS, TLS, timeout ou 5xx: tentar de novo depois.
  network,
  rateLimited,

  /// Código inexistente, expirado, usado ou substituído (o servidor não diz qual).
  invalidCode,
  suspended,
  revoked,

  /// Companhia ou estabelecimento do terminal desativado.
  scopeInactive,

  /// Token vencido/ilegível: pedir outro.
  tokenInvalid,

  /// Servidor não reconhece este terminal com esta chave.
  credentialsInvalid,

  /// Assinatura repetida (jti): gerar outra.
  assertionReplayed,

  /// Resposta fora do contrato ou erro inesperado (bug): incidente.
  unexpected,
}

class DeviceApiFailure implements Exception {
  const DeviceApiFailure(this.kind, {this.code, this.retryAfter, this.requestId, this.status});
  final DeviceApiFailureKind kind;

  /// Código estável do erro da API, quando houver.
  final String? code;
  final Duration? retryAfter;
  final String? requestId;

  /// Status HTTP, quando houve resposta (`null` = sem resposta: rede, TLS, timeout).
  final int? status;

  @override
  String toString() => 'DeviceApiFailure($kind${code != null ? ', $code' : ''})';
}

class CompanyLogo {
  const CompanyLogo({required this.bytes, required this.version});
  final Uint8List bytes;
  final String version;
}
