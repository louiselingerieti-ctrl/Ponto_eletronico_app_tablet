import 'dart:convert';

import 'package:face_engine/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/face/adapters/outbound/drift_roster_store.dart';
import 'package:ponto_terminal/features/face/application/use_cases/recognize_and_punch.dart';
import 'package:ponto_terminal/features/face/application/use_cases/roster_sync.dart';
import 'package:ponto_terminal/features/face/domain/face_policy.dart';
import 'package:ponto_terminal/features/face/domain/roster.dart';
import 'package:ponto_terminal/infrastructure/database/app_database.dart';

import '../support/face_fixtures.dart';
import '../support/fixtures.dart';
import '../support/storage_helpers.dart';

void main() {
  late TempStorage s;
  late AppDatabase db;
  late Harness h;
  late RosterCache cache;
  late RecognizeAndPunch uc;

  setUp(() async {
    s = TempStorage();
    db = await s.openOrFail();
    h = Harness(db);
    await h.provisioning.save(syntheticProvisioning());
    final store = DriftRosterStore(db);
    await store.stage([for (var n = 1; n <= 3; n++) UpsertCredential(syntheticEntry(n, version: n, revision: 40 + n))]);
    await store.commitStaging(mode: RosterMode.snapshot, expectedApplied: 0, rosterRevision: 43, scopeRevision: 3);
    cache = RosterCache(store);
    await cache.reload();
    uc = RecognizeAndPunch(roster: cache, registerPunch: h.registerPunch(), provisioning: h.provisioning, now: () => h.now);
  });
  tearDown(() async {
    await db.close();
    s.dispose();
  });

  Future<List<Map<String, dynamic>>> payloads() async => [for (final r in await db.select(db.punchEventsTable).get()) jsonDecode(r.canonicalPayload) as Map<String, dynamic>];

  test('reconhecido: grava BIOMETRIC_1N com identificação e snapshot do contrato', () async {
    final out = await uc.afterLiveness(nearVector(syntheticVector(2), 99, similarity: .8));
    expect(out, isA<PunchRegistered>());
    expect((out as PunchRegistered).displayName, 'Pessoa 2');
    final p = (await payloads()).single;
    expect(p['sourceType'], 'BIOMETRIC_1N');
    expect(p['personId'], syntheticEntry(2).personId);
    expect(p['employmentLinkId'], syntheticEntry(2).employmentLinkId);
    expect(p['identification'], {'liveness': 'PASSED', 'modelVersion': FacePolicy.modelVersion, 'score': closeTo(.8, .001), 'threshold': .5});
    expect(p['authorizationSnapshot'], {'credentialVersion': 2, 'rosterRevision': 43, 'scopeRevision': 3});
    // Nada de template no evento.
    expect(jsonEncode(p), isNot(contains('template')));
  });

  test('mesma pessoa em menos de 60 s não grava de novo; depois de 60 s grava', () async {
    final q = nearVector(syntheticVector(1), 7, similarity: .85);
    expect(await uc.afterLiveness(q), isA<PunchRegistered>());
    h.now = h.now.add(const Duration(seconds: 30));
    final again = await uc.afterLiveness(nearVector(syntheticVector(1), 8, similarity: .85));
    expect(again, isA<AlreadyRegistered>());
    expect((again as AlreadyRegistered).at, h.now.subtract(const Duration(seconds: 30)), reason: 'mostra o último');
    expect(await payloads(), hasLength(1));
    // Outra pessoa no meio não é afetada.
    expect(await uc.afterLiveness(nearVector(syntheticVector(3), 9, similarity: .85)), isA<PunchRegistered>());
    h.now = h.now.add(const Duration(seconds: 31));
    expect(await uc.afterLiveness(q), isA<PunchRegistered>());
    expect(await payloads(), hasLength(3));
  });

  test('abaixo do limiar: não reconhecido, nada gravado', () async {
    expect(await uc.afterLiveness(syntheticVector(500)), isA<NotRecognized>());
    expect(await uc.afterLiveness(nearVector(syntheticVector(1), 5, similarity: .45)), isA<NotRecognized>());
    expect(await payloads(), isEmpty);
  });

  test('dois candidatos parecidos (margem < 0,05): não reconhecido', () async {
    // Consulta a meio caminho entre 1 e 2: notas acima do limiar e quase iguais.
    final a = syntheticVector(1).values, b = syntheticVector(2).values;
    final q = FaceVector.normalized([for (var i = 0; i < 128; i++) a[i] + b[i]]);
    final ranking = cache.gallery.identify(q).ranking;
    expect(ranking[0].score, greaterThan(FacePolicy.threshold));
    expect(ranking[0].score - ranking[1].score, lessThan(FacePolicy.margin));
    expect(await uc.afterLiveness(q), isA<NotRecognized>());
    expect(await payloads(), isEmpty);
  });
}
