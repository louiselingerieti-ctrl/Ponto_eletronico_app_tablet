import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/features/device_health/domain/clock.dart';
import 'package:ponto_terminal/features/provisioning/domain/device_provisioning.dart';
import 'package:ponto_terminal/features/punch/domain/punch_event.dart';
import 'package:ponto_terminal/features/sync/domain/sync_state.dart';
import 'package:ponto_terminal/shared/kernel/canonical_json.dart';

import '../support/fixtures.dart';

PunchDraft draft({String eventId = 'e1', double score = 0.91}) => PunchDraft(
      eventId: eventId,
      tenantId: tenantA,
      companyId: companyA1,
      establishmentId: establishmentA,
      personId: 'p1',
      employmentLinkId: 'l1',
      deviceId: deviceA,
      clock: ClockReading(
        signals: ClockSignals(
          wallUtc: DateTime.utc(2026, 11, 9, 14, 2, 33, 120),
          utcOffset: const Duration(hours: -3),
          timeZoneName: '-03',
        ),
        quality: ClockQuality.uncertain,
      ),
      sourceType: PunchSourceType.biometric1N,
      identification: IdentificationEvidence(
          score: score, threshold: 0.8, modelVersion: 'm', liveness: LivenessResult.passed),
      authorization: const AuthorizationSnapshot(
          scopeRevision: 1, rosterRevision: 2, credentialVersion: 3),
    );

void main() {
  group('canonicalJson', () {
    test('ordena chaves recursivamente e não tem espaços', () {
      expect(canonicalJson({'b': 1, 'a': {'d': 2, 'c': [3, {'f': 4, 'e': 5}]}}),
          '{"a":{"c":[3,{"e":5,"f":4}],"d":2},"b":1}');
    });
    test('recusa NaN', () {
      expect(() => canonicalJson({'x': double.nan}), throwsArgumentError);
    });
  });

  group('selagem do evento', () {
    test('é determinística', () {
      final a = draft().seal(deviceSequence: 1);
      final b = draft().seal(deviceSequence: 1);
      expect(a.canonicalPayload, b.canonicalPayload);
      expect(a.payloadSha256, b.payloadSha256);
      expect(a.payloadSha256, sha256Hex(a.canonicalPayload));
    });
    test('qualquer mudança altera o hash (sequência, encadeamento, campo)', () {
      final base = draft().seal(deviceSequence: 1).payloadSha256;
      expect(draft().seal(deviceSequence: 2).payloadSha256, isNot(base));
      expect(draft().seal(deviceSequence: 1, prevEventSha256: 'x').payloadSha256, isNot(base));
      expect(draft(score: 0.92).seal(deviceSequence: 1).payloadSha256, isNot(base));
    });
    test('payload não contém template nem imagem', () {
      final p = draft().seal(deviceSequence: 1).canonicalPayload;
      expect(p, isNot(contains('template')));
      expect(p, isNot(contains('image')));
    });
    test('horário com offset observado', () {
      final p = draft().seal(deviceSequence: 1).canonicalPayload;
      expect(p, contains('"occurredAt":"2026-11-09T11:02:33.120-03:00"'));
      expect(p, contains('"utcOffsetMinutes":-180'));
    });
    test('sequência deve ser >= 1', () {
      expect(() => draft().seal(deviceSequence: 0), throwsArgumentError);
    });
    test('formatWithOffset com offset positivo e meia hora', () {
      expect(formatWithOffset(DateTime.utc(2026, 1, 1, 0, 0), const Duration(hours: 5, minutes: 30)),
          '2026-01-01T05:30:00.000+05:30');
    });
  });

  group('qualidade do relógio', () {
    final ref = ClockReference(
        trustedUtc: DateTime.utc(2026, 11, 9, 12), monotonicMs: 1000000, bootCount: 7);
    ClockSignals at(DateTime wall, {int? mono, int? boot}) => ClockSignals(
        wallUtc: wall, utcOffset: Duration.zero, timeZoneName: 'UTC',
        monotonicMs: mono, bootCount: boot);
    const tol = Duration(seconds: 30);

    test('sem referência ou sem sinais -> UNCERTAIN', () {
      expect(evaluateClockQuality(signals: at(DateTime.utc(2026), mono: 1, boot: 7), reference: null, tolerance: tol),
          ClockQuality.uncertain);
      expect(evaluateClockQuality(signals: at(DateTime.utc(2026)), reference: ref, tolerance: tol),
          ClockQuality.uncertain);
    });
    test('reinício desde a referência -> UNCERTAIN', () {
      expect(evaluateClockQuality(
              signals: at(DateTime.utc(2026, 11, 9, 13), mono: 50, boot: 8), reference: ref, tolerance: tol),
          ClockQuality.uncertain);
    });
    test('relógios andando juntos -> TRUSTED', () {
      expect(evaluateClockQuality(
              signals: at(DateTime.utc(2026, 11, 9, 13), mono: 1000000 + 3600000, boot: 7),
              reference: ref, tolerance: tol),
          ClockQuality.trusted);
    });
    test('relógio civil saltou -> DRIFT_SUSPECTED', () {
      expect(evaluateClockQuality(
              signals: at(DateTime.utc(2026, 11, 9, 15), mono: 1000000 + 3600000, boot: 7),
              reference: ref, tolerance: tol),
          ClockQuality.driftSuspected);
    });
  });

  group('backoff', () {
    test('fica entre 1 s e o teto, e o teto cresce até o cap', () {
      final r = Random(1);
      for (var n = 1; n <= 40; n++) {
        final d = retryDelay(attempts: n, random: r);
        expect(d, greaterThanOrEqualTo(const Duration(seconds: 1)));
        expect(d, lessThanOrEqualTo(const Duration(minutes: 15)));
      }
      final first = List.generate(200, (_) => retryDelay(attempts: 1, random: r));
      expect(first.every((d) => d <= const Duration(seconds: 5)), isTrue);
    });
    test('tem jitter', () {
      final r = Random(2);
      final set = {for (var i = 0; i < 20; i++) retryDelay(attempts: 6, random: r)};
      expect(set.length, greaterThan(10));
    });
  });

  group('provisionamento', () {
    test('autoriza só tenant e companhia do escopo', () {
      final p = syntheticProvisioning();
      expect(p.authorizes(tenantId: tenantA, companyId: companyA1), isTrue);
      expect(p.authorizes(tenantId: tenantA, companyId: companyA2), isFalse);
      expect(p.authorizes(tenantId: tenantB, companyId: companyA1), isFalse);
    });
    test('exige ao menos uma companhia', () {
      expect(
          () => DeviceProvisioning(
              tenantId: tenantA, deviceId: deviceA, establishmentId: establishmentA,
              companyIds: {}, scopeRevision: 1, status: DeviceStatus.active, contractVersion: 1),
          throwsArgumentError);
    });
  });
}
