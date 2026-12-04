import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_api.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_key.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_profile_store.dart';
import 'package:ponto_terminal/features/activation/domain/device_assertion.dart';

/// Chave P-256 em SOFTWARE, só para testes (no app é o Android Keystore).
/// Assina de verdade: o backend confere estas assinaturas no ensaio de ponta a ponta.
class SoftwareDeviceKey implements DeviceKey {
  SoftwareDeviceKey() {
    final rnd = FortunaRandom()..seed(KeyParameter(Uint8List.fromList(List.generate(32, (_) => Random.secure().nextInt(256)))));
    _random = rnd;
    final gen = ECKeyGenerator()..init(ParametersWithRandom(ECKeyGeneratorParameters(ECCurve_secp256r1()), rnd));
    final pair = gen.generateKeyPair();
    _private = pair.privateKey;
    _public = pair.publicKey;
  }

  late final SecureRandom _random;
  late final ECPrivateKey _private;
  late final ECPublicKey _public;
  var ensureCalls = 0;
  var signCalls = 0;

  static Uint8List _fixed32(BigInt v) {
    final hex = v.toRadixString(16).padLeft(64, '0');
    return Uint8List.fromList(List.generate(32, (i) => int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16)));
  }

  static String _b64(Uint8List b) => base64Url.encode(b).replaceAll('=', '');

  @override
  Future<DeviceKeyInfo> ensure() async {
    ensureCalls++;
    return DeviceKeyInfo(publicKey: PublicJwk(x: _b64(_fixed32(_public.Q!.x!.toBigInteger()!)), y: _b64(_fixed32(_public.Q!.y!.toBigInteger()!))), hardwareBacked: false);
  }

  @override
  Future<Uint8List> sign(Uint8List data) async {
    signCalls++;
    final signer = ECDSASigner(SHA256Digest())..init(true, ParametersWithRandom(PrivateKeyParameter<ECPrivateKey>(_private), _random));
    final sig = signer.generateSignature(data) as ECSignature;
    // Mesmo caminho do app: DER → r‖s não é necessário aqui (já temos r e s).
    return Uint8List(64)
      ..setRange(0, 32, _fixed32(sig.r))
      ..setRange(32, 64, _fixed32(sig.s));
  }
}

/// Assinatura qualquer de 64 bytes (testes que não passam pelo servidor).
class DummyDeviceKey implements DeviceKey {
  var ensureCalls = 0;
  Object? failEnsure;

  @override
  Future<DeviceKeyInfo> ensure() async {
    ensureCalls++;
    if (failEnsure != null) throw failEnsure!;
    return const DeviceKeyInfo(publicKey: PublicJwk(x: 'x', y: 'y'), hardwareBacked: true);
  }

  @override
  Future<Uint8List> sign(Uint8List data) async => Uint8List(64);
}

class InMemoryProfileStore implements DeviceProfileStore {
  DeviceProfile? profile;
  @override
  Future<DeviceProfile?> load() async => profile;
  @override
  Future<void> save(DeviceProfile p) async => profile = p;
}

/// API programável: cada rota devolve o próximo resultado da fila (ou o padrão).
class FakeDeviceApi implements DeviceApi {
  final calls = <String>[];
  final activateResults = <Object>[];
  final tokenResults = <Object>[];
  final configResults = <Object>[];
  final healthResults = <Object>[];
  final assertions = <String>[];
  HealthReport? lastHealth;

  /// Relógio do servidor adiantado em relação ao do tablet (simula tablet com hora errada).
  Duration? serverAhead;
  DateTime Function() deviceNow = () => DateTime.now().toUtc();

  @override
  DateTime? get lastServerDate => serverAhead == null ? null : deviceNow().add(serverAhead!);

  static const deviceId = '8c2f4a1e-6b3d-4e9f-a1c2-3d4e5f6a7b8c';
  static const tenantId = '0c1d2e3f-4a5b-4c6d-8e7f-9a0b1c2d3e4f';
  static const companyId = '1d2e3f4a-5b6c-4d7e-8f9a-0b1c2d3e4f5a';
  static const establishmentId = '2e3f4a5b-6c7d-4e8f-9a0b-1c2d3e4f5a6b';
  static final serverTime = DateTime.utc(2026, 11, 30, 17, 32);

  T _next<T>(List<Object> queue, T fallback) {
    final r = queue.isEmpty ? fallback : queue.removeAt(0);
    if (r is DeviceApiFailure) throw r;
    return r as T;
  }

  @override
  Future<ActivationResult> activate({required String activationCode, required PublicJwk publicKey, required String appVersion, required String os, String? model, int? sdkInt}) async {
    calls.add('activate:$activationCode');
    return _next(activateResults, const ActivationResult(deviceId: deviceId, tenantId: tenantId, companyId: companyId, establishmentId: establishmentId, scopeRevision: 1));
  }

  @override
  Future<DeviceToken> token({required String deviceId, required String tenantId, required String signedAssertion}) async {
    calls.add('token');
    assertions.add(signedAssertion);
    return _next(tokenResults, DeviceToken(accessToken: 'tok-${calls.length}', expiresIn: const Duration(minutes: 10), serverTime: serverTime));
  }

  @override
  Future<DeviceConfig> config(String accessToken) async {
    calls.add('config:$accessToken');
    return _next(
      configResults,
      DeviceConfig(
        deviceId: deviceId,
        tenantId: tenantId,
        companyIds: {companyId},
        establishmentId: establishmentId,
        establishmentName: 'Loja Centro',
        name: 'Tablet da recepção',
        scopeRevision: 2,
        heartbeatInterval: const Duration(minutes: 5),
        serverTime: serverTime,
      ),
    );
  }

  @override
  Future<HeartbeatAck> health(String accessToken, HealthReport report) async {
    calls.add('health:$accessToken');
    lastHealth = report;
    return _next(healthResults, HeartbeatAck(nextHeartbeat: const Duration(minutes: 5), serverTime: serverTime));
  }

  /// Logo da empresa: cada chamada leva o próximo (null = sem logo; DeviceApiFailure = falha).
  final logoResults = <Object?>[];

  @override
  Future<CompanyLogo?> companyLogo(String accessToken) async {
    calls.add('logo');
    final r = logoResults.isEmpty ? null : logoResults.removeAt(0);
    if (r is DeviceApiFailure) throw r;
    return r as CompanyLogo?;
  }
}
