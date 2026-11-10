// check() do Drift referencia a própria coluna: padrão documentado, não recursão.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

part 'app_database.g.dart';

@DataClassName('ProvisioningRow')
class DeviceProvisioningTable extends Table {
  @override
  String get tableName => 'device_provisioning';

  IntColumn get id => integer().check(id.equals(1))();
  TextColumn get tenantId => text()();
  TextColumn get deviceId => text()();
  TextColumn get establishmentId => text()();

  /// JSON array ordenado de companyIds autorizados.
  TextColumn get companyIdsJson => text()();
  IntColumn get scopeRevision => integer()();
  TextColumn get status => text()();
  IntColumn get contractVersion => integer()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SequenceRow')
class DeviceSequenceTable extends Table {
  @override
  String get tableName => 'device_sequence';

  IntColumn get id => integer().check(id.equals(1))();
  IntColumn get nextValue => integer().check(nextValue.isBiggerOrEqualValue(1))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Livro imutável de marcações. `canonical_payload` é o fato bruto; as demais
/// colunas são cópias para consulta.
@DataClassName('PunchEventRow')
class PunchEventsTable extends Table {
  @override
  String get tableName => 'punch_events';

  TextColumn get eventId => text()();
  IntColumn get deviceSequence => integer().unique()();
  TextColumn get tenantId => text()();
  TextColumn get companyId => text()();
  TextColumn get deviceId => text()();
  TextColumn get personId => text()();
  IntColumn get occurredAtUtcMs => integer()();
  TextColumn get clockQuality => text()();
  TextColumn get sourceType => text()();
  IntColumn get contractVersion => integer()();
  TextColumn get canonicalPayload => text()();
  TextColumn get payloadSha256 => text()();
  TextColumn get prevEventSha256 => text().nullable()();
  IntColumn get recordedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {eventId};
}

@DataClassName('EventSyncRow')
@TableIndex(name: 'event_sync_due', columns: {#state, #nextAttemptAtMs})
class EventSyncTable extends Table {
  @override
  String get tableName => 'event_sync';

  TextColumn get eventId =>
      text().references(PunchEventsTable, #eventId)();
  TextColumn get state => text()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  IntColumn get nextAttemptAtMs => integer()();
  IntColumn get leaseUntilMs => integer().nullable()();
  TextColumn get lastErrorCode => text().nullable()();
  IntColumn get lastErrorAtMs => integer().nullable()();
  TextColumn get serverStatus => text().nullable()();
  IntColumn get ackedAtMs => integer().nullable()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {eventId};
}

@DataClassName('IncidentRow')
class IncidentsTable extends Table {
  @override
  String get tableName => 'incidents';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text()();
  IntColumn get occurredAtMs => integer()();
  TextColumn get detail => text().nullable()();
}

@DataClassName('ClockReferenceRow')
class ClockReferenceTable extends Table {
  @override
  String get tableName => 'clock_reference';

  IntColumn get id => integer().check(id.equals(1))();
  IntColumn get trustedUtcMs => integer()();
  IntColumn get monotonicMs => integer()();
  IntColumn get bootCount => integer()();
  IntColumn get recordedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Gatilhos criados junto com o schema. São a última barreira: mesmo um bug no
/// app não consegue editar ou apagar uma marcação ou sua pendência.
const List<String> ledgerGuards = [
  '''CREATE TRIGGER punch_events_no_update BEFORE UPDATE ON punch_events
     BEGIN SELECT RAISE(ABORT, 'punch_events is append-only'); END''',
  '''CREATE TRIGGER punch_events_no_delete BEFORE DELETE ON punch_events
     BEGIN SELECT RAISE(ABORT, 'punch_events is append-only'); END''',
  '''CREATE TRIGGER event_sync_no_delete BEFORE DELETE ON event_sync
     BEGIN SELECT RAISE(ABORT, 'event_sync rows are never deleted'); END''',
  '''CREATE TRIGGER event_sync_acked_is_final BEFORE UPDATE OF state ON event_sync
     WHEN OLD.state = 'ACKED' AND NEW.state <> 'ACKED'
     BEGIN SELECT RAISE(ABORT, 'ACKED is final'); END''',
  '''CREATE TRIGGER device_sequence_monotonic BEFORE UPDATE ON device_sequence
     WHEN NEW.next_value < OLD.next_value
     BEGIN SELECT RAISE(ABORT, 'sequence cannot go back'); END''',
  '''CREATE TRIGGER device_sequence_no_delete BEFORE DELETE ON device_sequence
     BEGIN SELECT RAISE(ABORT, 'sequence row is permanent'); END''',
];

@DriftDatabase(tables: [
  DeviceProvisioningTable,
  DeviceSequenceTable,
  PunchEventsTable,
  EventSyncTable,
  IncidentsTable,
  ClockReferenceTable,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          for (final sql in ledgerGuards) {
            await customStatement(sql);
          }
          await into(deviceSequenceTable)
              .insert(DeviceSequenceTableCompanion.insert(id: const Value(1), nextValue: 1));
        },
        onUpgrade: (m, from, to) async {
          // Nenhuma migração ainda. Cada nova versão: passo explícito + teste
          // de migração interrompida antes de liberar a release.
          throw UnsupportedError('Migração $from -> $to não implementada');
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
