import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'package:face_engine/core.dart';

import '../../../activation/application/ports/device_api.dart';
import '../../../activation/application/ports/device_authorization.dart';
import '../../../device_health/application/ports/device_health_ports.dart';
import '../../../provisioning/application/ports/provisioning_store.dart';
import '../../../provisioning/domain/device_provisioning.dart';
import '../../domain/face_policy.dart';
import '../../domain/face_template.dart';
import '../../domain/roster.dart';
import '../ports/face_api.dart';
import '../ports/roster_store.dart';

/// Base ativa em memória (o que o reconhecimento usa). Recarregada do banco
/// depois de cada troca.
class RosterCache {
  RosterCache(this._store);
  final RosterStore _store;
  final _listeners = <void Function()>[];

  List<RosterEntry> _entries = const [];
  List<CodeEntry> _codes = const [];
  Map<String, RosterEntry> _byCredential = const {};
  Gallery _gallery = Gallery();
  int _revision = 0;

  List<RosterEntry> get entries => _entries;
  Gallery get gallery => _gallery;
  int get revision => _revision;
  bool get isEmpty => _entries.isEmpty;
  RosterEntry? byCredential(String credentialId) => _byCredential[credentialId];

  static final _fourDigits = RegExp(r'^[0-9]{4}$');

  /// Código digitado → quem é, conferindo `sha256(salt + código)` de cada
  /// código ativo. O que foi digitado não é guardado.
  CodeEntry? codeFor(String typed) {
    if (!_fourDigits.hasMatch(typed)) return null;
    for (final c in _codes) {
      if (_equalHex(sha256.convert(utf8.encode(c.salt + typed)).toString(), c.codeSha256)) return c;
    }
    return null;
  }

  static bool _equalHex(String a, String b) {
    if (a.length != b.length) return false;
    var d = 0;
    for (var i = 0; i < a.length; i++) {
      d |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return d == 0;
  }

  void addListener(void Function() l) => _listeners.add(l);
  void removeListener(void Function() l) => _listeners.remove(l);

  Future<void> reload() async {
    final st = await _store.state();
    final entries = await _store.entries();
    _codes = List.unmodifiable(await _store.codes());
    _entries = List.unmodifiable(entries);
    _byCredential = {for (final e in entries) e.credentialId: e};
    _gallery = galleryOf(entries);
    _revision = st.appliedRevision;
    for (final l in List.of(_listeners)) {
      l();
    }
  }
}

enum RosterSyncOutcome {
  /// Base trocada pela revisão nova (e informada ao servidor, se deu).
  applied,

  /// Nada novo.
  upToDate,

  /// Pacote recusado (modelo, formato, escopo, contagem): base anterior mantida.
  invalid,

  /// Sem servidor / recusado pelo servidor: tenta de novo depois.
  failed,

  /// Terminal não ativo: nem tenta.
  skipped,
}

class _InvalidPackage implements Exception {
  const _InvalidPackage(this.reason);
  final String reason;
}

/// Sincronização do roster (contrato facial v1, seção 2):
/// manifest → páginas de items no staging → troca atômica → POST applied.
class RosterSync {
  RosterSync({
    required FaceApi api,
    required DeviceAuthorization auth,
    required RosterStore store,
    required RosterCache cache,
    required ProvisioningStore provisioning,
    required IncidentLog incidents,
    required DateTime Function() now,
    this.pageSize = 100,
    this.maxPages = 1000,
    this.keepFaces = true,
  })  : _api = api,
        _auth = auth,
        _store = store,
        _cache = cache,
        _provisioning = provisioning,
        _incidents = incidents,
        _now = now;

  final FaceApi _api;
  final DeviceAuthorization _auth;
  final RosterStore _store;
  final RosterCache _cache;
  final ProvisioningStore _provisioning;
  final IncidentLog _incidents;
  final DateTime Function() _now;
  final int pageSize, maxPages;

  /// false = terminal sem reconhecimento facial (o do navegador): cada rosto
  /// recebido vira revogação daquela credencial, então nenhum vetor é gravado
  /// e um modelo diferente não derruba o pacote. Códigos e revisões seguem iguais.
  final bool keepFaces;

  Future<RosterSyncOutcome>? _running;

  /// Uma por vez: chamada concorrente espera a que já está rodando.
  Future<RosterSyncOutcome> run() => _running ??= _run().whenComplete(() => _running = null);

  Future<RosterSyncOutcome> _run() async {
    final device = await _provisioning.load();
    if (device == null || device.status != DeviceStatus.active) return RosterSyncOutcome.skipped;
    try {
      var st = await _store.state();
      var manifest = await _auth.authorized((t) => _api.rosterManifest(t, sinceRevision: st.appliedRevision));
      if (st.appliedRevision > 0 && manifest.scopeRevision != st.scopeRevision) {
        // Terminal trocado de escopo: a base antiga não vale mais aqui. Descarta já
        // (ninguém de lá reconhece aqui) e pede SNAPSHOT.
        await _store.discard();
        await _cache.reload();
        await _incident('ROSTER_SCOPE_CHANGED');
        st = await _store.state();
        manifest = await _auth.authorized((t) => _api.rosterManifest(t, sinceRevision: 0));
      }
      final since = st.appliedRevision;
      _checkManifest(manifest, since);

      if (manifest.rosterRevision == since) {
        if (st.reportedRevision < since) await _report(since);
        return RosterSyncOutcome.upToDate;
      }

      await _store.clearStaging();
      await _download(device, manifest, since);
      if (await _store.stagedCount() != manifest.itemCount) throw const _InvalidPackage('item_count');
      try {
        await _store.commitStaging(mode: manifest.mode, expectedApplied: since, rosterRevision: manifest.rosterRevision, scopeRevision: manifest.scopeRevision);
      } on RosterConflict {
        await _store.clearStaging();
        return RosterSyncOutcome.failed;
      }
      await _cache.reload();
      await _report(manifest.rosterRevision);
      return RosterSyncOutcome.applied;
    } on _InvalidPackage catch (e) {
      await _store.clearStaging();
      await _incident('ROSTER_PACKAGE_INVALID', detail: e.reason);
      return RosterSyncOutcome.invalid;
    } on DeviceApiFailure catch (f) {
      await _store.clearStaging();
      if (f.kind == DeviceApiFailureKind.unexpected) await _incident('ROSTER_SYNC_UNEXPECTED', detail: f.code);
      return RosterSyncOutcome.failed;
    }
  }

  void _checkManifest(RosterManifest m, int since) {
    if (m.modelVersion != FacePolicy.modelVersion) throw const _InvalidPackage('manifest_model');
    if (m.templateFormat != FacePolicy.templateFormat) throw const _InvalidPackage('manifest_format');
    if (m.itemCount < 0 || m.rosterRevision < since) throw const _InvalidPackage('manifest_revision');
    final expectedMode = since == 0 ? RosterMode.snapshot : RosterMode.delta;
    if (m.mode != expectedMode) throw const _InvalidPackage('manifest_mode');
    if (m.baseRevision != since) throw const _InvalidPackage('manifest_base');
  }

  Future<void> _download(DeviceProvisioning device, RosterManifest m, int since) async {
    String? cursor;
    var lastRevision = since;
    for (var page = 0;; page++) {
      if (page >= maxPages) throw const _InvalidPackage('too_many_pages');
      final c = cursor;
      final p = await _auth.authorized((t) => _api.rosterItems(t, sinceRevision: since, rosterRevision: m.rosterRevision, cursor: c, limit: pageSize));
      final changes = <RosterChange>[];
      for (final item in p.items) {
        if (item.revision <= since || item.revision > m.rosterRevision) throw const _InvalidPackage('item_revision');
        if (item.revision < lastRevision) throw const _InvalidPackage('item_order');
        lastRevision = item.revision;
        changes.add(_validated(device, m, item));
      }
      await _store.stage(changes);
      cursor = p.nextCursor;
      if (cursor == null) return;
    }
  }

  RosterChange _validated(DeviceProvisioning device, RosterManifest m, RosterItemDto item) {
    switch (item) {
      case RosterRevokeCodeDto():
        return RevokeCode(revision: item.revision, codeId: item.codeId, version: item.version);
      case RosterUpsertCodeDto():
        if (!device.companyIds.contains(item.companyId)) throw const _InvalidPackage('item_company');
        return UpsertCode(CodeEntry(
          codeId: item.codeId,
          version: item.version,
          personId: item.personId,
          employmentLinkId: item.employmentLinkId,
          companyId: item.companyId,
          displayName: item.displayName,
          salt: item.salt,
          codeSha256: item.codeSha256,
          revision: item.revision,
        ));
      case RosterRevokeDto():
        return RevokeCredential(revision: item.revision, credentialId: item.credentialId, version: item.version);
      case RosterUpsertDto() when !keepFaces:
        return RevokeCredential(revision: item.revision, credentialId: item.credentialId, version: item.version);
      case RosterUpsertDto():
        // Modelo diferente invalida o PACOTE inteiro (vetores de modelos diferentes não se comparam).
        if (item.modelVersion != FacePolicy.modelVersion) throw const _InvalidPackage('item_model');
        if (!device.companyIds.contains(item.companyId)) throw const _InvalidPackage('item_company');
        final FaceVector template;
        try {
          template = decodeTemplate(item.template);
        } on TemplateFormatException catch (e) {
          throw _InvalidPackage('item_template_${e.reason}');
        }
        return UpsertCredential(RosterEntry(
          credentialId: item.credentialId,
          version: item.version,
          personId: item.personId,
          employmentLinkId: item.employmentLinkId,
          companyId: item.companyId,
          displayName: item.displayName,
          template: template,
          modelVersion: item.modelVersion,
          revision: item.revision,
        ));
    }
  }

  /// POST applied. Se falhar, a próxima rodada tenta de novo (reportedRevision < applied).
  Future<void> _report(int revision) async {
    try {
      await _auth.authorized((t) => _api.rosterApplied(t, revision));
      await _store.markReported(revision);
    } on DeviceApiFailure {
      // fica para a próxima
    }
  }

  Future<void> _incident(String code, {String? detail}) async {
    try {
      await _incidents.record(code, at: _now(), detail: detail);
    } catch (_) {}
  }
}
