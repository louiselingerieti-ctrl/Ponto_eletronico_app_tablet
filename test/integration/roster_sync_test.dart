import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:face_engine/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_api.dart';
import 'package:ponto_terminal/features/face/adapters/outbound/drift_roster_store.dart';
import 'package:ponto_terminal/features/face/application/ports/face_api.dart';
import 'package:ponto_terminal/features/face/application/use_cases/roster_sync.dart';
import 'package:ponto_terminal/features/face/domain/face_policy.dart';
import 'package:ponto_terminal/features/face/domain/face_template.dart';
import 'package:ponto_terminal/features/face/domain/roster.dart';
import 'package:ponto_terminal/infrastructure/database/app_database.dart';

import '../support/face_fakes.dart';
import '../support/face_fixtures.dart';
import '../support/fixtures.dart';
import '../support/storage_helpers.dart';

/// Servidor de roster em memória: devolve o manifesto e as páginas programados.
class FakeRosterApi implements FaceApi {
  final manifests = <int, RosterManifest>{}; // por sinceRevision
  final pages = <int, List<RosterPage>>{}; // por sinceRevision
  final calls = <String>[];
  final applied = <int>[];
  Object? failItemsAtPage;
  Object? failApplied;

  @override
  Future<RosterManifest> rosterManifest(String accessToken, {required int sinceRevision}) async {
    calls.add('manifest:$sinceRevision');
    return manifests[sinceRevision]!;
  }

  @override
  Future<RosterPage> rosterItems(String accessToken, {required int sinceRevision, required int rosterRevision, String? cursor, int limit = 100}) async {
    calls.add('items:$sinceRevision:$rosterRevision:${cursor ?? '-'}');
    final i = cursor == null ? 0 : int.parse(cursor);
    if (failItemsAtPage == i) throw const DeviceApiFailure(DeviceApiFailureKind.network, code: 'socket');
    return pages[sinceRevision]![i];
  }

  @override
  Future<void> rosterApplied(String accessToken, int rosterRevision) async {
    calls.add('applied:$rosterRevision');
    if (failApplied != null) throw failApplied!;
    applied.add(rosterRevision);
  }
}

RosterManifest manifest({required int revision, int base = 0, int count = 0, int scope = 3, String model = FacePolicy.modelVersion}) => RosterManifest(
      rosterRevision: revision,
      baseRevision: base,
      mode: base == 0 ? RosterMode.snapshot : RosterMode.delta,
      itemCount: count,
      scopeRevision: scope,
      modelVersion: model,
      templateFormat: FacePolicy.templateFormat,
    );

RosterUpsertDto upsert(int n, {required int revision, int version = 1, String model = FacePolicy.modelVersion, String companyId = companyA1, FaceVector? template}) {
  final e = syntheticEntry(n, companyId: companyId, template: template);
  return RosterUpsertDto(
    revision: revision,
    credentialId: e.credentialId,
    version: version,
    personId: e.personId,
    employmentLinkId: e.employmentLinkId,
    companyId: companyId,
    displayName: e.displayName,
    modelVersion: model,
    template: encodeTemplate(e.template),
  );
}

RosterRevokeDto revoke(int n, {required int revision, int version = 1}) => RosterRevokeDto(revision: revision, credentialId: uuid(7000, n), version: version);

/// Código sintético (nunca de pessoa real). salt fixo por n.
RosterUpsertCodeDto upsertCode(int n, {required int revision, int version = 1, String code = '1234', String companyId = companyA1}) {
  final salt = n.toRadixString(16).padLeft(32, '0');
  return RosterUpsertCodeDto(
    revision: revision,
    codeId: uuid(8000, n),
    version: version,
    personId: '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}',
    employmentLinkId: '00000000-0000-4000-9000-${n.toString().padLeft(12, '0')}',
    companyId: companyId,
    displayName: 'Pessoa $n',
    salt: salt,
    codeSha256: sha256.convert(utf8.encode(salt + code)).toString(),
  );
}

RosterRevokeCodeDto revokeCode(int n, {required int revision, int version = 1}) => RosterRevokeCodeDto(revision: revision, codeId: uuid(8000, n), version: version);

void main() {
  late TempStorage s;
  late AppDatabase db;
  late FakeRosterApi api;
  late DriftRosterStore store;
  late RosterCache cache;
  late RosterSync sync;
  late Harness h;

  setUp(() async {
    s = TempStorage();
    db = await s.openOrFail();
    h = Harness(db);
    await h.provisioning.save(syntheticProvisioning());
    api = FakeRosterApi();
    store = DriftRosterStore(db);
    cache = RosterCache(store);
    sync = RosterSync(api: api, auth: FakeAuth(), store: store, cache: cache, provisioning: h.provisioning, incidents: h.incidents, now: () => h.now);
  });
  tearDown(() async {
    await db.close();
    s.dispose();
  });

  Future<int> staged() => store.stagedCount();
  Future<List<String>> incidentCodes() async => [for (final r in await db.select(db.incidentsTable).get()) r.code];

  /// Base inicial: pessoas 1, 2 e 3 na revisão 10.
  Future<void> seedSnapshot() async {
    api.manifests[0] = manifest(revision: 10, count: 3);
    api.pages[0] = [
      RosterPage(items: [upsert(1, revision: 5), upsert(2, revision: 7)], nextCursor: '1'),
      RosterPage(items: [upsert(3, revision: 10)], nextCursor: null),
    ];
    expect(await sync.run(), RosterSyncOutcome.applied);
  }

  test('SNAPSHOT em duas páginas: staging → troca atômica → POST applied', () async {
    await seedSnapshot();
    expect(api.calls, ['manifest:0', 'items:0:10:-', 'items:0:10:1', 'applied:10']);
    expect((await store.entries()).map((e) => e.displayName), ['Pessoa 1', 'Pessoa 2', 'Pessoa 3']);
    expect(await staged(), 0, reason: 'staging esvaziado depois da troca');
    final st = await store.state();
    expect([st.appliedRevision, st.reportedRevision, st.scopeRevision], [10, 10, 3]);
    expect(cache.entries, hasLength(3));
    expect(cache.revision, 10);
    // Template guardado como 512 bytes e lido de volta igual.
    final row = await (db.select(db.faceRosterTable)..limit(1)).getSingle();
    expect(row.template, hasLength(512));
    expect(cache.entries.first.template.cosine(syntheticVector(1)), closeTo(1, 1e-6));
  });

  test('DELTA: UPSERT novo, versão nova e REVOKE aplicados em ordem', () async {
    await seedSnapshot();
    api.manifests[10] = manifest(revision: 13, base: 10, count: 3);
    api.pages[10] = [
      RosterPage(items: [upsert(4, revision: 11), upsert(2, revision: 12, version: 2, template: syntheticVector(22)), revoke(1, revision: 13)], nextCursor: null),
    ];
    expect(await sync.run(), RosterSyncOutcome.applied);
    final entries = await store.entries();
    expect(entries.map((e) => e.displayName), ['Pessoa 2', 'Pessoa 3', 'Pessoa 4']);
    expect(entries.first.version, 2);
    expect(entries.first.template.cosine(syntheticVector(22)), closeTo(1, 1e-6));
    expect(api.applied, [10, 13]);
  });

  test('REVOKE de versão antiga não apaga a versão mais nova da mesma credencial', () async {
    await seedSnapshot();
    api.manifests[10] = manifest(revision: 12, base: 10, count: 2);
    api.pages[10] = [
      RosterPage(items: [upsert(1, revision: 11, version: 2), revoke(1, revision: 12, version: 1)], nextCursor: null),
    ];
    expect(await sync.run(), RosterSyncOutcome.applied);
    final p1 = (await store.entries()).firstWhere((e) => e.displayName == 'Pessoa 1');
    expect(p1.version, 2);
  });

  test('nada novo: não baixa itens', () async {
    await seedSnapshot();
    api.calls.clear();
    api.manifests[10] = manifest(revision: 10, base: 10);
    expect(await sync.run(), RosterSyncOutcome.upToDate);
    expect(api.calls, ['manifest:10']);
  });

  group('pacote inválido: base anterior intacta, staging vazio, nada informado', () {
    Future<void> expectBaseUntouched() async {
      expect((await store.entries()).map((e) => e.displayName), ['Pessoa 1', 'Pessoa 2', 'Pessoa 3']);
      expect((await store.state()).appliedRevision, 10);
      expect(await staged(), 0);
      expect(api.applied, [10]);
      expect(cache.entries, hasLength(3));
    }

    test('item com modelVersion diferente invalida o pacote inteiro', () async {
      await seedSnapshot();
      api.manifests[10] = manifest(revision: 12, base: 10, count: 2);
      api.pages[10] = [
        RosterPage(items: [upsert(4, revision: 11), upsert(5, revision: 12, model: 'sface-2021dec-int8')], nextCursor: null),
      ];
      expect(await sync.run(), RosterSyncOutcome.invalid);
      await expectBaseUntouched();
      expect(await incidentCodes(), contains('ROSTER_PACKAGE_INVALID'));
    });

    test('manifesto com outro modelo', () async {
      await seedSnapshot();
      api.manifests[10] = manifest(revision: 12, base: 10, count: 0, model: 'outro');
      expect(await sync.run(), RosterSyncOutcome.invalid);
      expect(api.calls.where((c) => c.startsWith('items:10')), isEmpty);
      await expectBaseUntouched();
    });

    test('contagem diferente do manifesto', () async {
      await seedSnapshot();
      api.manifests[10] = manifest(revision: 11, base: 10, count: 2);
      api.pages[10] = [RosterPage(items: [upsert(4, revision: 11)], nextCursor: null)];
      expect(await sync.run(), RosterSyncOutcome.invalid);
      await expectBaseUntouched();
    });

    test('template corrompido', () async {
      await seedSnapshot();
      api.manifests[10] = manifest(revision: 11, base: 10, count: 1);
      final bad = upsert(4, revision: 11);
      api.pages[10] = [
        RosterPage(items: [RosterUpsertDto(revision: 11, credentialId: bad.credentialId, version: 1, personId: bad.personId, employmentLinkId: bad.employmentLinkId, companyId: bad.companyId, displayName: bad.displayName, modelVersion: bad.modelVersion, template: 'AAAA')], nextCursor: null),
      ];
      expect(await sync.run(), RosterSyncOutcome.invalid);
      await expectBaseUntouched();
    });

    test('companhia fora do escopo do terminal', () async {
      await seedSnapshot();
      api.manifests[10] = manifest(revision: 11, base: 10, count: 1);
      api.pages[10] = [RosterPage(items: [upsert(4, revision: 11, companyId: companyA2)], nextCursor: null)];
      expect(await sync.run(), RosterSyncOutcome.invalid);
      await expectBaseUntouched();
    });

    test('item fora do intervalo de revisões', () async {
      await seedSnapshot();
      api.manifests[10] = manifest(revision: 11, base: 10, count: 1);
      api.pages[10] = [RosterPage(items: [upsert(4, revision: 12)], nextCursor: null)];
      expect(await sync.run(), RosterSyncOutcome.invalid);
      await expectBaseUntouched();
    });

    test('rede cai no meio das páginas', () async {
      await seedSnapshot();
      api.manifests[10] = manifest(revision: 12, base: 10, count: 2);
      api.pages[10] = [
        RosterPage(items: [upsert(4, revision: 11)], nextCursor: '1'),
        RosterPage(items: [upsert(5, revision: 12)], nextCursor: null),
      ];
      api.failItemsAtPage = 1;
      expect(await sync.run(), RosterSyncOutcome.failed);
      await expectBaseUntouched();
    });
  });

  test('POST applied que falhou é repetido na próxima rodada', () async {
    api.failApplied = const DeviceApiFailure(DeviceApiFailureKind.network);
    await seedSnapshot();
    expect((await store.state()).reportedRevision, 0);
    api.failApplied = null;
    api.manifests[10] = manifest(revision: 10, base: 10);
    expect(await sync.run(), RosterSyncOutcome.upToDate);
    expect(api.applied, [10]);
    expect((await store.state()).reportedRevision, 10);
  });

  test('scopeRevision mudou: descarta a base e pede SNAPSHOT', () async {
    await seedSnapshot();
    api.calls.clear();
    api.manifests[10] = manifest(revision: 20, base: 10, count: 0, scope: 4);
    api.manifests[0] = manifest(revision: 20, count: 1, scope: 4);
    api.pages[0] = [RosterPage(items: [upsert(9, revision: 18)], nextCursor: null)];
    expect(await sync.run(), RosterSyncOutcome.applied);
    expect(api.calls, ['manifest:10', 'manifest:0', 'items:0:20:-', 'applied:20']);
    expect((await store.entries()).map((e) => e.displayName), ['Pessoa 9']);
    final st = await store.state();
    expect([st.appliedRevision, st.scopeRevision], [20, 4]);
    expect(await incidentCodes(), contains('ROSTER_SCOPE_CHANGED'));
  });

  test('troca atômica: falha no commit não deixa base pela metade', () async {
    await seedSnapshot();
    await store.stage([UpsertCredential(syntheticEntry(7, revision: 11))]);
    // Outra troca "aconteceu" no meio: a revisão esperada não bate mais.
    await expectLater(store.commitStaging(mode: RosterMode.snapshot, expectedApplied: 9, rosterRevision: 11, scopeRevision: 3), throwsA(isA<Object>()));
    expect((await store.entries()), hasLength(3));
    expect((await store.state()).appliedRevision, 10);
  });

  group('códigos', () {
    test('snapshot com UPSERT_CODE → codeFor("1234") acha a pessoa; outro código → null', () async {
      api.manifests[0] = manifest(revision: 6, count: 2);
      api.pages[0] = [RosterPage(items: [upsert(1, revision: 5), upsertCode(2, revision: 6)], nextCursor: null)];
      expect(await sync.run(), RosterSyncOutcome.applied);
      expect(cache.entries.map((e) => e.displayName), ['Pessoa 1'], reason: 'código não entra na galeria de rostos');
      final hit = cache.codeFor('1234');
      expect(hit?.displayName, 'Pessoa 2');
      expect(hit?.codeId, uuid(8000, 2));
      expect(hit?.version, 1);
      expect(cache.codeFor('1235'), isNull, reason: 'código de 4 dígitos que não é de ninguém');
      expect(cache.codeFor('123'), isNull);
      expect(cache.codeFor('12345'), isNull);
      expect(cache.codeFor('123456'), isNull, reason: 'o código do terminal tem 4 dígitos');
      expect(cache.codeFor('abcd'), isNull);
    });

    test('REVOKE_CODE no delta → codeFor null', () async {
      api.manifests[0] = manifest(revision: 6, count: 1);
      api.pages[0] = [RosterPage(items: [upsertCode(2, revision: 6)], nextCursor: null)];
      expect(await sync.run(), RosterSyncOutcome.applied);
      expect(cache.codeFor('1234'), isNotNull);
      api.manifests[6] = manifest(revision: 8, base: 6, count: 2);
      api.pages[6] = [RosterPage(items: [upsert(2, revision: 7), revokeCode(2, revision: 8)], nextCursor: null)];
      expect(await sync.run(), RosterSyncOutcome.applied);
      expect(cache.codeFor('1234'), isNull);
      expect(await store.codes(), isEmpty);
      expect(await staged(), 0);
    });

    test('código trocado (versão 2) substitui o anterior; REVOKE da versão 1 não apaga a 2', () async {
      api.manifests[0] = manifest(revision: 6, count: 1);
      api.pages[0] = [RosterPage(items: [upsertCode(2, revision: 6)], nextCursor: null)];
      await sync.run();
      api.manifests[6] = manifest(revision: 8, base: 6, count: 2);
      api.pages[6] = [RosterPage(items: [upsertCode(2, revision: 7, version: 2, code: '6543'), revokeCode(2, revision: 8, version: 1)], nextCursor: null)];
      expect(await sync.run(), RosterSyncOutcome.applied);
      expect(cache.codeFor('1234'), isNull);
      expect(cache.codeFor('6543')?.version, 2);
    });

    test('código de companhia fora do escopo invalida o pacote', () async {
      api.manifests[0] = manifest(revision: 6, count: 1);
      api.pages[0] = [RosterPage(items: [upsertCode(2, revision: 6, companyId: companyA2)], nextCursor: null)];
      expect(await sync.run(), RosterSyncOutcome.invalid);
      expect(await store.codes(), isEmpty);
    });

    test('discard apaga os códigos também', () async {
      api.manifests[0] = manifest(revision: 6, count: 1);
      api.pages[0] = [RosterPage(items: [upsertCode(2, revision: 6)], nextCursor: null)];
      await sync.run();
      await store.discard();
      await cache.reload();
      expect(cache.codeFor('1234'), isNull);
    });
  });

  group('terminal sem reconhecimento facial (navegador): keepFaces false', () {
    late RosterSync noFaces;
    setUp(() => noFaces = RosterSync(api: api, auth: FakeAuth(), store: store, cache: cache, provisioning: h.provisioning, incidents: h.incidents, now: () => h.now, keepFaces: false));

    test('rosto vira revogação: nenhum vetor gravado, o código entra e o applied vai com a mesma revisão', () async {
      api.manifests[0] = manifest(revision: 6, count: 2);
      api.pages[0] = [RosterPage(items: [upsert(1, revision: 5), upsertCode(2, revision: 6)], nextCursor: null)];
      expect(await noFaces.run(), RosterSyncOutcome.applied);
      expect(await store.entries(), isEmpty);
      expect(await db.select(db.faceRosterTable).get(), isEmpty, reason: 'nenhum vetor no banco');
      expect(await store.codes(), hasLength(1));
      expect(api.applied, [6]);
      await cache.reload();
      expect(cache.codeFor('1234')?.displayName, 'Pessoa 2');
    });

    test('rosto de outro modelo não derruba o pacote: os códigos continuam valendo', () async {
      api.manifests[0] = manifest(revision: 6, count: 2);
      api.pages[0] = [RosterPage(items: [upsert(1, revision: 5, model: 'outro-modelo'), upsertCode(2, revision: 6)], nextCursor: null)];
      expect(await noFaces.run(), RosterSyncOutcome.applied);
      expect(await store.codes(), hasLength(1));
      expect(await store.entries(), isEmpty);
    });
  });
}
