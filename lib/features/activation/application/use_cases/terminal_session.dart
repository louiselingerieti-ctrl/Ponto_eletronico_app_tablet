import 'dart:async';
import 'dart:convert';

import '../../../device_health/application/ports/device_health_ports.dart';
import '../../../device_health/domain/clock.dart';
import '../../../provisioning/application/ports/provisioning_store.dart';
import '../../../provisioning/domain/device_provisioning.dart';
import '../../../sync/application/ports/sync_queue.dart';
import '../../../sync/domain/sync_state.dart';
import '../../domain/activation_code.dart';
import '../../domain/device_assertion.dart';
import '../ports/device_api.dart';
import '../ports/device_authorization.dart';
import '../ports/device_key.dart';
import '../ports/device_profile_store.dart';
import '../terminal_state.dart';

/// Ciclo de vida do terminal junto ao servidor: ativação e sincronização
/// periódica (token curto → configuração → heartbeat). O escopo vem SÓ do
/// servidor; o app só registra o que ouviu. Revogado é final: nada mais é chamado.
/// Também empresta o token do terminal às outras rotas ([authorized]).
class TerminalSession implements DeviceAuthorization {
  TerminalSession({
    required DeviceApi api,
    required DeviceKey key,
    required ProvisioningStore provisioning,
    required DeviceProfileStore profiles,
    required SyncQueue queue,
    required ClockMonitor clock,
    required ClockSignalSource clockSignals,
    required ClockReferenceStore clockReferences,
    required IncidentLog incidents,
    required String Function() newJti,
    required DateTime Function() now,
    required this.appVersion,
    required this.os,
    this.model,
    this.sdkInt,
  })  : _api = api,
        _key = key,
        _provisioning = provisioning,
        _profiles = profiles,
        _queue = queue,
        _clock = clock,
        _clockSignals = clockSignals,
        _clockReferences = clockReferences,
        _incidents = incidents,
        _newJti = newJti,
        _now = now;

  final DeviceApi _api;
  final DeviceKey _key;
  final ProvisioningStore _provisioning;
  final DeviceProfileStore _profiles;
  final SyncQueue _queue;
  final ClockMonitor _clock;
  final ClockSignalSource _clockSignals;
  final ClockReferenceStore _clockReferences;
  final IncidentLog _incidents;
  final String Function() _newJti;
  final DateTime Function() _now;
  final String appVersion, os;
  final String? model;
  final int? sdkInt;

  /// Sem resposta do servidor, o heartbeat volta mais cedo (até o intervalo normal).
  static const defaultInterval = Duration(minutes: 5);
  static const retryAfterFailure = Duration(seconds: 30);
  static const _tokenMargin = Duration(seconds: 60);

  final _listeners = <void Function(TerminalState)>[];
  TerminalState _state = const NeedsActivation();
  TerminalState get state => _state;

  ({String token, DateTime expiresAt})? _token;

  /// Diferença (servidor − este relógio), medida logo após cada resposta.
  Duration _serverOffset = Duration.zero;
  DateTime? _seenServerDate;

  void _learnServerOffset() {
    final d = _api.lastServerDate;
    if (d == null || d == _seenServerDate) return;
    _seenServerDate = d;
    _serverOffset = d.difference(_now().toUtc());
  }

  /// Toda chamada à API passa por aqui: depois da resposta (ou do erro), atualiza a diferença de relógio.
  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } finally {
      _learnServerOffset();
    }
  }
  Future<Duration?>? _syncing;
  Duration _interval = defaultInterval;

  void addListener(void Function(TerminalState) listener) => _listeners.add(listener);
  void removeListener(void Function(TerminalState) listener) => _listeners.remove(listener);

  void _emit(TerminalState s) {
    _state = s;
    for (final l in List.of(_listeners)) {
      l(s);
    }
  }

  /// Estado inicial a partir do que está gravado (sem rede).
  Future<TerminalState> restore() async {
    final device = await _provisioning.load();
    final profile = await _profiles.load();
    final s = switch (device?.status) {
      null => const NeedsActivation(),
      DeviceStatus.revoked => Blocked(BlockedReason.revoked, profile),
      DeviceStatus.suspended => Blocked(BlockedReason.suspended, profile),
      DeviceStatus.scopeInactive => Blocked(BlockedReason.scopeInactive, profile),
      _ => await _ready(profile ?? _placeholder, online: false),
    };
    _emit(s);
    return s;
  }

  static const _placeholder = DeviceProfile(name: 'Terminal', establishmentName: '');

  Future<Ready> _ready(DeviceProfile profile, {required bool online}) async {
    final counts = await _queue.counts();
    final clock = await _clock.read();
    return Ready(profile: profile, online: online, pendingCount: counts.of(SyncState.pending), clockQuality: clock.quality.wire);
  }

  // --------------------------------------------------------------- ativação
  Future<void> activate(String typedCode) async {
    if (_state is Activating) return;
    if (await _provisioning.load() != null) return; // já ativado: nunca reativa por cima
    final code = ActivationCode.clean(typedCode);
    if (code.length != ActivationCode.length) {
      _emit(const ActivationFailed(ActivationError.invalidCode));
      return;
    }

    _emit(const Activating(ActivationStep.creatingKey));
    final DeviceKeyInfo key;
    try {
      key = await _key.ensure();
    } catch (e) {
      await _incidents.record('DEVICE_KEY_UNAVAILABLE', at: _now(), detail: e.runtimeType.toString());
      _emit(const Maintenance('DEVICE_KEY_UNAVAILABLE'));
      return;
    }
    if (!key.hardwareBacked) await _incidents.record('DEVICE_KEY_NOT_HARDWARE_BACKED', at: _now());

    _emit(const Activating(ActivationStep.verifyingCode));
    final ActivationResult result;
    try {
      result = await _call(() => _api.activate(activationCode: code, publicKey: key.publicKey, appVersion: appVersion, os: os, model: model, sdkInt: sdkInt));
    } on DeviceApiFailure catch (f) {
      if (f.kind == DeviceApiFailureKind.unexpected) await _incidents.record('ACTIVATION_UNEXPECTED', at: _now(), detail: f.code);
      _emit(ActivationFailed(activationErrorOf(f), retryAfter: f.retryAfter, requestId: f.requestId));
      return;
    }

    // A partir daqui o servidor já considera o terminal ativo: gravar antes de qualquer outra coisa.
    await _provisioning.save(DeviceProvisioning(
      tenantId: result.tenantId,
      deviceId: result.deviceId,
      establishmentId: result.establishmentId,
      companyIds: {result.companyId},
      scopeRevision: result.scopeRevision,
      status: DeviceStatus.active,
      contractVersion: 1,
    ));
    await _profiles.save(_placeholder);
    await _incidents.record('DEVICE_ACTIVATED', at: _now());

    _emit(const Activating(ActivationStep.downloadingConfig));
    await sync();
  }

  /// Contagem da fila de envio por estado (para o painel de configurações).
  Future<SyncCounts> queueCounts() => _queue.counts();

  /// Identificador do terminal no servidor (painel de configurações); null antes da ativação.
  Future<String?> deviceId() async => (await _provisioning.load())?.deviceId;

  // ------------------------------------------------------------ sincronização
  /// Fala com o servidor uma vez. Devolve quando tentar de novo (`null` = parar: revogado).
  Future<Duration?> sync() => _syncing ??= _sync().whenComplete(() => _syncing = null);

  Future<Duration?> _sync() async {
    final device = await _provisioning.load();
    if (device == null) {
      _emit(const NeedsActivation());
      return null;
    }
    if (device.status == DeviceStatus.revoked) {
      _emit(Blocked(BlockedReason.revoked, await _profiles.load()));
      return null;
    }
    try {
      return await _talk(device, retryToken: true);
    } on DeviceApiFailure catch (f) {
      return _onFailure(device, f);
    }
  }

  /// Logo da empresa: só baixa quando a versão do servidor muda. Falha ao baixar
  /// não atrapalha o contato: fica a logo anterior e tenta no próximo.
  Future<CompanyLogo?> _companyLogo(String token, DeviceConfig cfg) async {
    final version = cfg.companyLogoVersion;
    if (version == null) return null;
    final saved = await _profiles.load();
    if (saved?.logoVersion == version && saved?.logo != null) return CompanyLogo(bytes: saved!.logo!, version: version);
    try {
      return await _call(() => _api.companyLogo(token));
    } on DeviceApiFailure {
      return saved?.logo == null ? null : CompanyLogo(bytes: saved!.logo!, version: saved.logoVersion!);
    }
  }

  Future<Duration> _talk(DeviceProvisioning device, {required bool retryToken}) async {
    final token = await _ensureToken(device);
    final DeviceConfig cfg;
    try {
      cfg = await _call(() => _api.config(token));
    } on DeviceApiFailure catch (f) {
      if (f.kind == DeviceApiFailureKind.tokenInvalid && retryToken) {
        _token = null;
        return _talk(device, retryToken: false);
      }
      rethrow;
    }
    await _trustServerTime(cfg.serverTime);
    await _provisioning.save(DeviceProvisioning(
      tenantId: cfg.tenantId,
      deviceId: cfg.deviceId,
      establishmentId: cfg.establishmentId,
      companyIds: cfg.companyIds,
      scopeRevision: cfg.scopeRevision,
      status: DeviceStatus.active,
      contractVersion: device.contractVersion,
    ));

    final counts = await _queue.counts();
    final clock = await _clock.read();
    final ack = await _call(() => _api.health(token, HealthReport(appVersion: appVersion, pendingCount: counts.of(SyncState.pending), clockQuality: clock.quality.wire)));
    await _trustServerTime(ack.serverTime);

    final logo = await _companyLogo(token, cfg);
    final profile = DeviceProfile(
      name: cfg.name,
      establishmentName: cfg.establishmentName,
      lastContactAt: _now(),
      companyName: cfg.companyName,
      logoVersion: logo?.version,
      logo: logo?.bytes,
      settingsPin: cfg.settingsPin,
    );
    await _profiles.save(profile);
    _interval = ack.nextHeartbeat > Duration.zero ? ack.nextHeartbeat : cfg.heartbeatInterval;
    _emit(await _ready(profile, online: true));
    return _interval;
  }

  @override
  Future<T> authorized<T>(Future<T> Function(String accessToken) call) async {
    final device = await _provisioning.load();
    if (device == null) throw const DeviceApiFailure(DeviceApiFailureKind.unexpected, code: 'not_activated');
    if (device.status == DeviceStatus.revoked) throw const DeviceApiFailure(DeviceApiFailureKind.revoked, code: 'device_revoked');
    try {
      final token = await _ensureToken(device);
      try {
        return await _call(() => call(token));
      } on DeviceApiFailure catch (f) {
        if (f.kind != DeviceApiFailureKind.tokenInvalid) rethrow;
        _token = null;
        final fresh = await _ensureToken(device);
        return await _call(() => call(fresh));
      }
    } on DeviceApiFailure catch (f) {
      // Recusa do terminal em qualquer rota muda o estado na hora (mesma regra do sync).
      if (const {DeviceApiFailureKind.revoked, DeviceApiFailureKind.suspended, DeviceApiFailureKind.scopeInactive, DeviceApiFailureKind.credentialsInvalid}.contains(f.kind)) {
        await _onFailure(device, f);
      }
      rethrow;
    }
  }

  Future<String> _ensureToken(DeviceProvisioning device) async {
    final cached = _token;
    if (cached != null && _now().isBefore(cached.expiresAt.subtract(_tokenMargin))) return cached.token;
    for (var attempt = 0; attempt < 2; attempt++) {
      // Assina com a hora do SERVIDOR (estimada): tablet com relógio errado ainda consegue token.
      final signedAt = _now().add(_serverOffset);
      final input = DeviceAssertion.signingInput(deviceId: device.deviceId, now: signedAt, jti: _newJti());
      final signature = await _key.sign(utf8.encode(input));
      try {
        final t = await _call(() => _api.token(deviceId: device.deviceId, tenantId: device.tenantId, signedAssertion: DeviceAssertion.compact(input, signature)));
        await _trustServerTime(t.serverTime);
        _token = (token: t.accessToken, expiresAt: _now().add(t.expiresIn));
        return t.accessToken;
      } on DeviceApiFailure catch (f) {
        if (f.kind != DeviceApiFailureKind.assertionReplayed || attempt == 1) rethrow;
      }
    }
    throw const DeviceApiFailure(DeviceApiFailureKind.unexpected, code: 'token_retry_exhausted');
  }

  Future<Duration?> _onFailure(DeviceProvisioning device, DeviceApiFailure f) async {
    _token = null;
    final profile = await _profiles.load();
    Future<void> setStatus(DeviceStatus s) => _provisioning.save(DeviceProvisioning(
          tenantId: device.tenantId,
          deviceId: device.deviceId,
          establishmentId: device.establishmentId,
          companyIds: device.companyIds,
          scopeRevision: device.scopeRevision,
          status: s,
          contractVersion: device.contractVersion,
        ));
    switch (f.kind) {
      case DeviceApiFailureKind.revoked:
        await setStatus(DeviceStatus.revoked);
        await _incidents.record('DEVICE_REVOKED', at: _now());
        _emit(Blocked(BlockedReason.revoked, profile));
        return null;
      case DeviceApiFailureKind.suspended:
        await setStatus(DeviceStatus.suspended);
        _emit(Blocked(BlockedReason.suspended, profile));
        return _interval;
      case DeviceApiFailureKind.scopeInactive:
        await setStatus(DeviceStatus.scopeInactive);
        _emit(Blocked(BlockedReason.scopeInactive, profile));
        return _interval;
      case DeviceApiFailureKind.credentialsInvalid:
        await _incidents.record('DEVICE_NOT_RECOGNIZED', at: _now(), detail: f.requestId);
        _emit(const Maintenance('DEVICE_NOT_RECOGNIZED'));
        return _interval;
      case DeviceApiFailureKind.network || DeviceApiFailureKind.rateLimited:
        // Sem servidor: mantém o último estado conhecido e tenta de novo mais cedo.
        if (device.status == DeviceStatus.active) _emit(await _ready(profile ?? _placeholder, online: false));
        final wait = f.retryAfter ?? retryAfterFailure;
        return wait < _interval ? wait : _interval;
      case _:
        await _incidents.record('DEVICE_SYNC_UNEXPECTED', at: _now(), detail: f.code);
        if (device.status == DeviceStatus.active) _emit(await _ready(profile ?? _placeholder, online: false));
        return _interval;
    }
  }

  /// Hora do servidor vira a referência do relógio (marcações saem TRUSTED).
  Future<void> _trustServerTime(DateTime serverTime) async {
    final s = await _clockSignals.read();
    final mono = s.monotonicMs, boot = s.bootCount;
    if (mono == null || boot == null) return;
    await _clockReferences.save(ClockReference(trustedUtc: serverTime.toUtc(), monotonicMs: mono, bootCount: boot));
  }
}
