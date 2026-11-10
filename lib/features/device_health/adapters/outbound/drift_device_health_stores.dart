import 'package:drift/drift.dart';

import '../../../../infrastructure/database/app_database.dart';
import '../../application/ports/device_health_ports.dart';
import '../../domain/clock.dart';

class DriftIncidentLog implements IncidentLog {
  DriftIncidentLog(this._db);
  final AppDatabase _db;

  @override
  Future<void> record(String code, {required DateTime at, String? detail}) async {
    await _db.into(_db.incidentsTable).insert(IncidentsTableCompanion.insert(
          code: code,
          occurredAtMs: at.millisecondsSinceEpoch,
          detail: Value(detail),
        ));
  }
}

class DriftClockReferenceStore implements ClockReferenceStore {
  DriftClockReferenceStore(this._db, {DateTime Function()? now})
      : _now = now ?? DateTime.now;
  final AppDatabase _db;
  final DateTime Function() _now;

  @override
  Future<ClockReference?> load() async {
    final row = await (_db.select(_db.clockReferenceTable)
          ..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    if (row == null) return null;
    return ClockReference(
      trustedUtc: DateTime.fromMillisecondsSinceEpoch(row.trustedUtcMs, isUtc: true),
      monotonicMs: row.monotonicMs,
      bootCount: row.bootCount,
    );
  }

  @override
  Future<void> save(ClockReference r) async {
    await _db.into(_db.clockReferenceTable).insertOnConflictUpdate(
          ClockReferenceTableCompanion.insert(
            id: const Value(1),
            trustedUtcMs: r.trustedUtc.millisecondsSinceEpoch,
            monotonicMs: r.monotonicMs,
            bootCount: r.bootCount,
            recordedAtMs: _now().millisecondsSinceEpoch,
          ),
        );
  }
}

/// Fonte de sinais em Dart puro (testes no host). Não tem `elapsedRealtime` nem
/// contador de boot, então toda leitura sai UNCERTAIN. No Android usar
/// [AndroidClockSignalSource].
class DartClockSignalSource implements ClockSignalSource {
  @override
  Future<ClockSignals> read() async {
    final local = DateTime.now();
    return ClockSignals(
      wallUtc: local.toUtc(),
      utcOffset: local.timeZoneOffset,
      timeZoneName: local.timeZoneName,
    );
  }
}
