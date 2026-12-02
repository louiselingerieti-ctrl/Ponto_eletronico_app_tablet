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
    uc = RecognizeAndPunch(roster: cache, registerPunch: h.registerPunch(), provisioning: h.provisioning, ledger: h.events, now: () => h.now);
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

  test('mesma pessoa a menos de 5 min → AlreadyRegistered e nada gravado; outra pessoa logo em seguida → registra', () async {
    final q = nearVector(syntheticVector(1), 7, similarity: .85);
    expect(await uc.afterLiveness(q), isA<PunchRegistered>());
    h.now = h.now.add(const Duration(minutes: 4));
    final again = await uc.afterLiveness(nearVector(syntheticVector(1), 8, similarity: .85));
    expect(again, isA<AlreadyRegistered>());
    expect((again as AlreadyRegistered).at, h.now.subtract(const Duration(minutes: 4)), reason: 'mostra o último');
    expect(await payloads(), hasLength(1));
    expect(await uc.afterLiveness(nearVector(syntheticVector(3), 9, similarity: .85)), isA<PunchRegistered>());
    expect(await payloads(), hasLength(2));
  });

  /// Avança o relógio do caso de uso e o do tablet (que carimba o ponto) juntos.
  void setClock(DateTime t) {
    h.now = t;
    h.signals.wallUtc = t;
  }

  test('livro local: punchNear devolve o ponto da pessoa dentro de ±janela (o mais recente) e null fora', () async {
    final t0 = h.now;
    const w = Duration(minutes: 5);
    final a = syntheticEntry(1).personId, b = syntheticEntry(2).personId;
    expect(await h.events.punchNear(a, around: t0, window: w), isNull);
    setClock(t0);
    expect(await uc.afterLiveness(nearVector(syntheticVector(1), 7, similarity: .85)), isA<PunchRegistered>());
    setClock(t0.add(const Duration(minutes: 10)));
    expect(await uc.afterLiveness(nearVector(syntheticVector(1), 8, similarity: .85)), isA<PunchRegistered>());
    expect(await uc.afterLiveness(nearVector(syntheticVector(2), 9, similarity: .85)), isA<PunchRegistered>());
    final near10 = await h.events.punchNear(a, around: t0.add(const Duration(minutes: 12)), window: w);
    expect(near10, t0.add(const Duration(minutes: 10)));
    expect(near10!.isUtc, isTrue);
    expect(await h.events.punchNear(a, around: t0.add(const Duration(minutes: 3)), window: w), t0);
    expect(await h.events.punchNear(a, around: t0.add(const Duration(minutes: 5)), window: w), isNull, reason: 'os dois a exatamente 5 min: limite exclusivo');
    expect(await h.events.punchNear(a, around: t0.add(const Duration(minutes: 5)), window: const Duration(minutes: 6)), t0.add(const Duration(minutes: 10)), reason: 'dois na janela: o mais recente');
    expect(await h.events.punchNear(a, around: t0.add(const Duration(minutes: 30)), window: w), isNull);
    expect(await h.events.punchNear(syntheticEntry(3).personId, around: t0, window: w), isNull);
    expect(await h.events.punchNear(b, around: t0, window: w), isNull);
  });

  test('relógio adiantou uma vez (ponto no "futuro") e voltou: depois de reiniciar, a trava ainda vale para o ponto real', () async {
    final t0 = h.now;
    setClock(t0.add(const Duration(minutes: 10)));
    expect(await uc.afterLiveness(nearVector(syntheticVector(1), 7, similarity: .85)), isA<PunchRegistered>());
    setClock(t0);
    expect(await uc.afterLiveness(nearVector(syntheticVector(1), 8, similarity: .85)), isA<PunchRegistered>());
    setClock(t0.add(const Duration(minutes: 1)));
    final restarted = RecognizeAndPunch(roster: cache, registerPunch: h.registerPunch(), provisioning: h.provisioning, ledger: h.events, now: () => h.now);
    final out = await restarted.afterLiveness(nearVector(syntheticVector(1), 9, similarity: .85));
    expect(out, isA<AlreadyRegistered>());
    expect((out as AlreadyRegistered).at, t0.toLocal());
    expect(await payloads(), hasLength(2));
  });

  test('mesma pessoa 5 min depois → registra de novo', () async {
    final q = nearVector(syntheticVector(1), 7, similarity: .85);
    expect(await uc.afterLiveness(q), isA<PunchRegistered>());
    h.now = h.now.add(const Duration(minutes: 5));
    final later = RecognizeAndPunch(roster: cache, registerPunch: h.registerPunch(), provisioning: h.provisioning, ledger: h.events, now: () => h.now);
    expect(await later.afterLiveness(q), isA<PunchRegistered>());
    expect(await payloads(), hasLength(2));
  });

  test('depois de reiniciar o app (caso de uso novo, memória vazia), a trava continua pelo livro local', () async {
    final q = nearVector(syntheticVector(1), 7, similarity: .85);
    expect(await uc.afterLiveness(q), isA<PunchRegistered>());
    h.now = h.now.add(const Duration(minutes: 2));
    final restarted = RecognizeAndPunch(roster: cache, registerPunch: h.registerPunch(), provisioning: h.provisioning, ledger: h.events, now: () => h.now);
    final out = await restarted.afterLiveness(nearVector(syntheticVector(1), 8, similarity: .85));
    expect(out, isA<AlreadyRegistered>());
    expect((out as AlreadyRegistered).displayName, 'Pessoa 1');
    expect(await payloads(), hasLength(1));
  });

  test('relógio do tablet voltou 4 min depois de bater → ainda conta como recente', () async {
    final q = nearVector(syntheticVector(1), 7, similarity: .85);
    expect(await uc.afterLiveness(q), isA<PunchRegistered>());
    h.now = h.now.subtract(const Duration(minutes: 4));
    final restarted = RecognizeAndPunch(roster: cache, registerPunch: h.registerPunch(), provisioning: h.provisioning, ledger: h.events, now: () => h.now);
    expect(await restarted.afterLiveness(q), isA<AlreadyRegistered>());
    expect(await payloads(), hasLength(1));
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
