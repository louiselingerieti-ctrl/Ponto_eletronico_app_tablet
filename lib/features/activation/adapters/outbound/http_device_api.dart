import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../application/ports/device_api.dart';
import '../../../face/application/ports/face_api.dart';
import '../../../face/domain/roster.dart';
import '../../../sync/application/ports/events_api.dart';
import '../../../sync/application/ports/sync_queue.dart';
import '../../domain/device_assertion.dart';
import '../../domain/settings_pin.dart';

/// Cliente HTTP do contrato do terminal (backend `device.contracts.ts`).
/// Só HTTPS, salvo o próprio computador ou o emulador (10.0.2.2) em desenvolvimento.
/// Cookie e sessão humana nunca são usados: só `Authorization: Bearer <token do terminal>`.
class HttpDeviceApi implements DeviceApi, FaceApi, EventsApi {
  HttpDeviceApi(String baseUrl, {HttpClient? client, this.timeout = const Duration(seconds: 15)})
      : _base = _validated(baseUrl),
        _client = client ?? (HttpClient()..connectionTimeout = const Duration(seconds: 10));

  final Uri _base;
  final HttpClient _client;
  final Duration timeout;

  static Uri _validated(String raw) {
    final u = Uri.parse(raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw);
    const local = {'localhost', '127.0.0.1', '10.0.2.2'};
    if (u.scheme != 'https' && !(u.scheme == 'http' && local.contains(u.host))) {
      throw ArgumentError('A API do terminal exige HTTPS (recebido: ${u.scheme}://${u.host}).');
    }
    if (u.path.isNotEmpty && u.path != '/') throw ArgumentError('Informe só a origem da API, sem caminho.');
    return u;
  }

  void close() => _client.close(force: true);

  DateTime? _serverDate;
  @override
  DateTime? get lastServerDate => _serverDate;

  /// Header `Date` tem resolução de 1 s: suficiente perto da tolerância de 5 min do servidor.
  void _learnServerClock(String? dateHeader) {
    if (dateHeader == null) return;
    try {
      _serverDate = HttpDate.parse(dateHeader);
    } on HttpException {
      // header ilegível: mantém a estimativa anterior
    } on FormatException {
      // idem
    }
  }

  // ---------------------------------------------------------------- rotas
  @override
  Future<ActivationResult> activate({required String activationCode, required PublicJwk publicKey, required String appVersion, required String os, String? model, int? sdkInt}) async {
    final j = await _call('POST', '/v1/devices/activate', body: {
      'activationCode': activationCode,
      'devicePublicKey': publicKey.toJson(),
      'appVersion': appVersion,
      'platform': {'os': os, 'model': model, 'sdkInt': sdkInt},
    });
    return ActivationResult(deviceId: _s(j, 'deviceId'), tenantId: _s(j, 'tenantId'), companyId: _s(j, 'companyId'), establishmentId: _s(j, 'establishmentId'), scopeRevision: _i(j, 'scopeRevision'));
  }

  @override
  Future<DeviceToken> token({required String deviceId, required String tenantId, required String signedAssertion}) async {
    final j = await _call('POST', '/v1/devices/token', body: {'deviceId': deviceId, 'tenantId': tenantId, 'signedAssertion': signedAssertion});
    return DeviceToken(accessToken: _s(j, 'accessToken'), expiresIn: Duration(seconds: _i(j, 'expiresIn')), serverTime: _t(j, 'serverTime'));
  }

  @override
  Future<DeviceConfig> config(String accessToken) async {
    final j = await _call('GET', '/v1/device/config', bearer: accessToken);
    final ids = j['companyIds'];
    if (ids is! List || ids.isEmpty || ids.any((e) => e is! String)) throw _contract('companyIds');
    return DeviceConfig(
      deviceId: _s(j, 'deviceId'),
      tenantId: _s(j, 'tenantId'),
      companyIds: ids.cast<String>().toSet(),
      establishmentId: _s(j, 'establishmentId'),
      establishmentName: _s(j, 'establishmentName'),
      name: _s(j, 'name'),
      scopeRevision: _i(j, 'scopeRevision'),
      heartbeatInterval: Duration(seconds: _i(j, 'heartbeatIntervalSeconds')),
      serverTime: _t(j, 'serverTime'),
      // Servidor antigo não manda: fica a marca padrão.
      companyName: j['companyName'] is String ? (j['companyName'] as String).trim() : '',
      companyLogoVersion: j['companyPhotoUpdatedAt'] is String ? j['companyPhotoUpdatedAt'] as String : null,
      // Ausente (servidor antigo), null ou fora do formato: Configurações fechadas.
      settingsPin: SettingsPin.fromJson(j['settingsPin']),
    );
  }

  @override
  Future<CompanyLogo?> companyLogo(String accessToken) async {
    final Map<String, dynamic> j;
    try {
      j = await _call('GET', '/v1/device/company-photo', bearer: accessToken);
    } on DeviceApiFailure catch (f) {
      if (f.status == 404) return null;
      rethrow;
    }
    try {
      return CompanyLogo(bytes: base64Decode(_s(j, 'dataBase64')), version: _s(j, 'updatedAt'));
    } on FormatException {
      throw _contract('dataBase64');
    }
  }

  @override
  Future<HeartbeatAck> health(String accessToken, HealthReport r) async {
    final j = await _call('POST', '/v1/device/health', bearer: accessToken, body: {
      'appVersion': r.appVersion,
      'pendingCount': r.pendingCount,
      'clockQuality': r.clockQuality,
      if (r.oldestPendingAt != null) 'oldestPendingAt': r.oldestPendingAt!.toUtc().toIso8601String(),
      'lastIncidentCodes': r.lastIncidentCodes,
    });
    return HeartbeatAck(nextHeartbeat: Duration(seconds: _i(j, 'nextHeartbeatInSeconds')), serverTime: _t(j, 'serverTime'));
  }

  // ------------------------------------------------------- facial (contrato facial v1)
  @override
  Future<RosterManifest> rosterManifest(String accessToken, {required int sinceRevision}) async {
    final j = await _call('GET', '/v1/device/roster/manifest', bearer: accessToken, query: {if (sinceRevision > 0) 'sinceRevision': '$sinceRevision', 'features': _features});
    final model = j['model'];
    if (model is! Map<String, dynamic>) throw _contract('model');
    return RosterManifest(
      rosterRevision: _i(j, 'rosterRevision'),
      baseRevision: _i(j, 'baseRevision'),
      mode: RosterMode.fromWire(_s(j, 'mode')) ?? (throw _contract('mode')),
      itemCount: _i(j, 'itemCount'),
      scopeRevision: _i(j, 'scopeRevision'),
      modelVersion: _s(model, 'version'),
      templateFormat: _s(model, 'templateFormat'),
    );
  }

  @override
  Future<RosterPage> rosterItems(String accessToken, {required int sinceRevision, required int rosterRevision, String? cursor, int limit = 100}) async {
    final j = await _call('GET', '/v1/device/roster/items', bearer: accessToken, query: {
      'sinceRevision': '$sinceRevision',
      'rosterRevision': '$rosterRevision',
      'features': _features,
      'cursor': ?cursor,
      'limit': '$limit',
    });
    final items = j['items'], page = j['page'];
    if (items is! List || page is! Map) throw _contract('items');
    final next = page['nextCursor'];
    if (next != null && (next is! String || next.isEmpty)) throw _contract('nextCursor');
    return RosterPage(items: [for (final i in items) _rosterItem(i)], nextCursor: next as String?);
  }

  static RosterItemDto _rosterItem(Object? raw) {
    if (raw is! Map<String, dynamic>) throw _contract('item');
    return switch (raw['op']) {
      'UPSERT' => RosterUpsertDto(
          revision: _i(raw, 'revision'),
          credentialId: _s(raw, 'credentialId'),
          version: _i(raw, 'version'),
          personId: _s(raw, 'personId'),
          employmentLinkId: _s(raw, 'employmentLinkId'),
          companyId: _s(raw, 'companyId'),
          displayName: _s(raw, 'displayName'),
          modelVersion: _s(raw, 'modelVersion'),
          template: _s(raw, 'template'),
        ),
      'REVOKE' => RosterRevokeDto(revision: _i(raw, 'revision'), credentialId: _s(raw, 'credentialId'), version: _i(raw, 'version')),
      'UPSERT_CODE' => RosterUpsertCodeDto(
          revision: _i(raw, 'revision'),
          codeId: _s(raw, 'codeId'),
          version: _i(raw, 'version'),
          personId: _s(raw, 'personId'),
          employmentLinkId: _s(raw, 'employmentLinkId'),
          companyId: _s(raw, 'companyId'),
          displayName: _s(raw, 'displayName'),
          salt: _hex(raw, 'salt', 32),
          codeSha256: _hex(raw, 'codeSha256', 64),
        ),
      'REVOKE_CODE' => RosterRevokeCodeDto(revision: _i(raw, 'revision'), codeId: _s(raw, 'codeId'), version: _i(raw, 'version')),
      _ => throw _contract('op'),
    };
  }

  @override
  Future<void> rosterApplied(String accessToken, int rosterRevision) async {
    await _call('POST', '/v1/device/roster/applied', bearer: accessToken, body: {'rosterRevision': rosterRevision});
  }

  // ------------------------------------------------------------------ eventos
  @override
  Future<PhotoUploadResult> putEventPhoto(String accessToken, String eventId, Uint8List jpeg) async {
    try {
      await _call('PUT', '/v1/device-events/${Uri.encodeComponent(eventId)}/photo', bearer: accessToken, body: {'dataBase64': base64Encode(jpeg)});
      return PhotoUploadResult.ok;
    } on DeviceApiFailure catch (f) {
      return switch (f.status) {
        404 => PhotoUploadResult.notFound,
        409 || 413 || 415 || 422 => PhotoUploadResult.rejected,
        _ => throw f,
      };
    }
  }

  @override
  Future<List<EventResult>> sendEvents(String accessToken, List<OutboundEvent> events) async {
    final j = await _call('POST', '/v1/device-events/batch', bearer: accessToken, body: eventBatchBody(events));
    final results = j['results'];
    if (results is! List) throw _contract('results');
    return [
      for (final r in results)
        if (r is Map<String, dynamic>)
          EventResult(
            index: _i(r, 'index'),
            eventId: r['eventId'] is String ? r['eventId'] as String : null,
            status: EventResultStatus.fromWire(_s(r, 'status')) ?? (throw _contract('status')),
            code: r['code'] is String ? r['code'] as String : null,
          )
        else
          throw _contract('result'),
    ];
  }

  // ------------------------------------------------------------- transporte
  Future<Map<String, dynamic>> _call(String method, String path, {Map<String, Object?>? body, String? bearer, Map<String, String>? query}) async {
    final int status;
    final String text;
    final String? requestId, retryAfter;
    try {
      final req = await _client.openUrl(method, _base.replace(path: path, queryParameters: query == null || query.isEmpty ? null : query)).timeout(timeout);
      req.headers
        ..set(HttpHeaders.acceptHeader, 'application/json')
        ..set('x-contract-version', '1');
      if (bearer != null) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $bearer');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode(body)));
      }
      final res = await req.close().timeout(timeout);
      status = res.statusCode;
      _learnServerClock(res.headers.value(HttpHeaders.dateHeader));
      requestId = res.headers.value('x-request-id');
      retryAfter = res.headers.value('retry-after');
      text = await res.transform(utf8.decoder).join().timeout(timeout);
    } on SocketException {
      throw const DeviceApiFailure(DeviceApiFailureKind.network, code: 'socket');
    } on HandshakeException {
      throw const DeviceApiFailure(DeviceApiFailureKind.network, code: 'tls');
    } on TimeoutException {
      throw const DeviceApiFailure(DeviceApiFailureKind.network, code: 'timeout');
    } on HttpException {
      throw const DeviceApiFailure(DeviceApiFailureKind.network, code: 'http');
    }

    Object? decoded;
    try {
      decoded = text.isEmpty ? null : jsonDecode(text);
    } on FormatException {
      decoded = null;
    }
    if (status >= 200 && status < 300) {
      if (decoded is Map<String, dynamic>) return decoded;
      // Sem corpo (204, ou 2xx vazio): sucesso; quem precisa de campos falha na leitura deles.
      if (text.isEmpty) return const {};
      throw DeviceApiFailure(DeviceApiFailureKind.unexpected, code: 'invalid_response', requestId: requestId, status: status);
    }
    final err = decoded is Map && decoded['error'] is Map ? decoded['error'] as Map : const {};
    final code = err['code'] is String ? err['code'] as String : null;
    throw DeviceApiFailure(
      _kindOf(status, code),
      code: code,
      requestId: requestId,
      status: status,
      retryAfter: status == 429 ? Duration(seconds: int.tryParse(retryAfter ?? '') ?? 60) : null,
    );
  }

  static DeviceApiFailureKind _kindOf(int status, String? code) {
    if (status == 429) return DeviceApiFailureKind.rateLimited;
    if (status >= 500) return DeviceApiFailureKind.network;
    return switch (code) {
      'activation_code_invalid' => DeviceApiFailureKind.invalidCode,
      'device_suspended' => DeviceApiFailureKind.suspended,
      'device_revoked' => DeviceApiFailureKind.revoked,
      'device_scope_inactive' => DeviceApiFailureKind.scopeInactive,
      'device_token_invalid' => DeviceApiFailureKind.tokenInvalid,
      'device_credentials_invalid' => DeviceApiFailureKind.credentialsInvalid,
      'device_assertion_replayed' => DeviceApiFailureKind.assertionReplayed,
      _ => DeviceApiFailureKind.unexpected,
    };
  }

  /// O que este app entende no roster (o servidor só manda códigos a quem pede).
  static const _features = 'codes';

  static String _hex(Map<String, dynamic> j, String k, int len) {
    final v = _s(j, k);
    return RegExp('^[0-9a-f]{$len}\$').hasMatch(v) ? v : throw _contract(k);
  }

  static DeviceApiFailure _contract(String field) => DeviceApiFailure(DeviceApiFailureKind.unexpected, code: 'invalid_response:$field');
  static String _s(Map<String, dynamic> j, String k) => j[k] is String && (j[k] as String).isNotEmpty ? j[k] as String : throw _contract(k);
  static int _i(Map<String, dynamic> j, String k) => j[k] is int ? j[k] as int : throw _contract(k);
  static DateTime _t(Map<String, dynamic> j, String k) => DateTime.tryParse(_s(j, k)) ?? (throw _contract(k));
}
