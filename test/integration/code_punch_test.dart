import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/face/adapters/outbound/drift_roster_store.dart';
import 'package:ponto_terminal/features/face/application/use_cases/code_punch.dart';
import 'package:ponto_terminal/features/face/application/use_cases/recognize_and_punch.dart';
import 'package:ponto_terminal/features/face/application/use_cases/roster_sync.dart';
import 'package:ponto_terminal/features/face/domain/roster.dart';
import 'package:ponto_terminal/infrastructure/database/app_database.dart';

import '../support/face_fixtures.dart';
import '../support/fixtures.dart';
import '../support/storage_helpers.dart';

/// Código e foto sintéticos: nunca de pessoa real.
CodeEntry syntheticCode(int n, {String code = '1234', int version = 1, int revision = 40}) {
  final salt = n.toRadixString(16).padLeft(32, '0');
  return CodeEntry(
    codeId: uuid(8000, n),
    version: version,
    personId: '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}',
    employmentLinkId: '00000000-0000-4000-9000-${n.toString().padLeft(12, '0')}',
    companyId: companyA1,
    displayName: 'Pessoa $n',
    salt: salt,
    codeSha256: sha256.convert(utf8.encode(salt + code)).toString(),
    revision: revision,
  );
}

Uint8List syntheticJpeg(int n) => Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, ...List.generate(32, (i) => (i * 7 + n) & 0xFF)]);

void main() {
  late TempStorage s;
  late AppDatabase db;
  late Harness h;
  late RosterCache cache;
  late CodePunch uc;
  late DriftRosterStore store;

  setUp(() async {
    s = TempStorage();
    db = await s.openOrFail();
    h = Harness(db);
    await h.provisioning.save(syntheticProvisioning());
    store = DriftRosterStore(db);
    await store.stage([UpsertCode(syntheticCode(1, version: 2)), UpsertCode(syntheticCode(2, code: '2222', revision: 41))]);
    await store.commitStaging(mode: RosterMode.snapshot, expectedApplied: 0, rosterRevision: 43, scopeRevision: 3);
    cache = RosterCache(store);
    await cache.reload();
    uc = CodePunch(roster: cache, registerPunch: h.registerPunch(), provisioning: h.provisioning, ledger: h.events, now: () => h.now);
  });
  tearDown(() async {
    await db.close();
    s.dispose();
  });

  Future<List<Map<String, dynamic>>> payloads() async => [for (final r in await db.select(db.punchEventsTable).get()) jsonDecode(r.canonicalPayload) as Map<String, dynamic>];

  test('código certo → evento CODE_WITH_PHOTO com photoSha256 da foto e foto pendente gravada', () async {
    final found = uc.lookup('1234');
    expect(found, isA<CodeFound>());
    final entry = (found as CodeFound).entry;
    expect(entry.displayName, 'Pessoa 1');
    final jpeg = syntheticJpeg(1);
    final out = await uc.punch(entry, jpeg);
    expect(out, isA<PunchRegistered>().having((p) => p.displayName, 'displayName', 'Pessoa 1'));

    final p = (await payloads()).single;
    expect(p['sourceType'], 'CODE_WITH_PHOTO');
    expect(p['personId'], entry.personId);
    expect(p['employmentLinkId'], entry.employmentLinkId);
    expect(p['identification'], {'method': 'CODE', 'photoSha256': sha256.convert(jpeg).toString()});
    expect(p['authorizationSnapshot'], {'codeId': uuid(8000, 1), 'codeVersion': 2, 'rosterRevision': 43, 'scopeRevision': 3});

    final photo = await db.select(db.pendingPhotosTable).getSingle();
    expect(photo.eventId, p['eventId']);
    expect(photo.jpeg, jpeg);
    expect(photo.sha256, sha256.convert(jpeg).toString());
  });

  test('5 errados → Locked; 2 min depois libera; um acerto zera a contagem', () async {
    for (var i = 0; i < 4; i++) {
      expect(uc.lookup('00000$i'), isA<CodeNotFound>());
    }
    expect(uc.lookup('1234'), isA<CodeFound>(), reason: 'acerto antes do 5º zera');
    for (var i = 0; i < 4; i++) {
      expect(uc.lookup('00000$i'), isA<CodeNotFound>());
    }
    expect(uc.locked, isFalse);
    final locked = uc.lookup('0009');
    expect(locked, isA<CodeLocked>().having((l) => l.until, 'until', h.now.add(const Duration(minutes: 2))));
    expect(uc.locked, isTrue, reason: 'a tela já abre mostrando a trava');
    expect(uc.lookup('1234'), isA<CodeLocked>(), reason: 'nem o código certo passa durante a trava');
    h.now = h.now.add(const Duration(minutes: 2));
    expect(uc.locked, isFalse);
    expect(uc.lookup('1234'), isA<CodeFound>());
  });

  test('mesma pessoa a menos de 5 min → AlreadyRegistered e nada gravado', () async {
    final entry = (uc.lookup('1234') as CodeFound).entry;
    expect(await uc.punch(entry, syntheticJpeg(1)), isA<PunchRegistered>());
    h.now = h.now.add(const Duration(minutes: 4));
    expect(await uc.alreadyRegistered(entry), isA<AlreadyRegistered>());
    expect(await uc.punch(entry, syntheticJpeg(2)), isA<AlreadyRegistered>());
    expect(await payloads(), hasLength(1));
    expect(await db.select(db.pendingPhotosTable).get(), hasLength(1));
    // Outra pessoa logo em seguida registra.
    final other = (uc.lookup('2222') as CodeFound).entry;
    expect(await uc.alreadyRegistered(other), isNull);
    expect(await uc.punch(other, syntheticJpeg(3)), isA<PunchRegistered>());
  });

  group('código que não está no tablet', () {
    /// O portal liberou o código da Pessoa 3 depois da última sincronização: a busca do roster o traz.
    Future<void> serverHasPerson3() async {
      await store.stage([UpsertCode(syntheticCode(3, code: '3333', revision: 44))]);
      await store.commitStaging(mode: RosterMode.delta, expectedApplied: 43, rosterRevision: 44, scopeRevision: 3);
      await cache.reload();
    }

    test('busca o roster no servidor e já vale, sem contar erro', () async {
      var refreshes = 0;
      final r = await uc.lookupFresh('3333', refresh: () async {
        refreshes++;
        await serverHasPerson3();
      });
      expect(refreshes, 1);
      expect((r as CodeFound).entry.displayName, 'Pessoa 3');
      expect(await uc.punch(r.entry, syntheticJpeg(4)), isA<PunchRegistered>());
    });

    test('código que está no tablet não busca o roster', () async {
      var refreshes = 0;
      expect(await uc.lookupFresh('1234', refresh: () async => refreshes++), isA<CodeFound>());
      expect(refreshes, 0);
    });

    test('busca no máximo a cada 20 s; cada tentativa errada conta uma vez só', () async {
      var refreshes = 0;
      Future<void> refresh() async => refreshes++;
      for (var i = 0; i < 4; i++) {
        expect(await uc.lookupFresh('999$i', refresh: refresh), isA<CodeNotFound>());
      }
      expect(refreshes, 1, reason: 'as 4 tentativas vieram em menos de 20 s');
      expect(await uc.lookupFresh('9994', refresh: refresh), isA<CodeLocked>(), reason: 'a 5ª errada trava, como antes');
      h.now = h.now.add(const Duration(minutes: 3));
      expect(await uc.lookupFresh('9995', refresh: refresh), isA<CodeNotFound>());
      expect(refreshes, 2, reason: 'passados os 20 s, busca de novo');
    });

    test('sem servidor: segue com o roster do tablet e responde "não encontrado"', () async {
      final r = await uc.lookupFresh('3333', refresh: () async => throw StateError('offline'));
      expect(r, isA<CodeNotFound>());
    });
  });

  test('nada de código ou foto no payload além do hash', () async {
    final jpeg = syntheticJpeg(5);
    final entry = (uc.lookup('1234') as CodeFound).entry;
    await uc.punch(entry, jpeg);
    final raw = (await db.select(db.punchEventsTable).getSingle()).canonicalPayload;
    expect(raw, isNot(contains('1234')));
    expect(raw, isNot(contains(entry.salt)));
    expect(raw, isNot(contains(entry.codeSha256)));
    expect(raw, isNot(contains(base64Encode(jpeg))));
    expect(entry.toString(), isNot(contains(entry.codeSha256)));
  });

  test('foto vazia ou que não é JPEG → nada gravado', () async {
    final entry = (uc.lookup('1234') as CodeFound).entry;
    expect(await uc.punch(entry, Uint8List(0)), isA<PunchNotRecorded>());
    expect(await uc.punch(entry, Uint8List.fromList([1, 2, 3, 4])), isA<PunchNotRecorded>());
    expect(await payloads(), isEmpty);
  });
}
