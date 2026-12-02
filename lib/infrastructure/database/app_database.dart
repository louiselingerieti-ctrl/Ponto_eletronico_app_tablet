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

/// Roster facial ATIVO (o que o reconhecimento usa). Só muda na troca atômica
/// depois de baixar o pacote inteiro (schema v2).
@DataClassName('FaceCredentialRow')
class FaceRosterTable extends Table {
  @override
  String get tableName => 'face_roster';

  TextColumn get credentialId => text()();
  IntColumn get version => integer()();
  TextColumn get personId => text()();
  TextColumn get employmentLinkId => text()();
  TextColumn get companyId => text()();
  TextColumn get displayName => text()();

  /// 128 float32 little-endian (512 bytes), norma 1.
  BlobColumn get template => blob()();
  TextColumn get modelVersion => text()();
  IntColumn get revision => integer()();

  @override
  Set<Column> get primaryKey => {credentialId};
}

/// Páginas do roster ainda em download. Esvaziado depois da troca ou de falha.
@DataClassName('FaceRosterStagingRow')
class FaceRosterStagingTable extends Table {
  @override
  String get tableName => 'face_roster_staging';

  IntColumn get seq => integer().autoIncrement()();

  /// UPSERT ou REVOKE.
  TextColumn get op => text()();
  IntColumn get revision => integer()();
  TextColumn get credentialId => text()();
  IntColumn get version => integer()();
  TextColumn get personId => text().nullable()();
  TextColumn get employmentLinkId => text().nullable()();
  TextColumn get companyId => text().nullable()();
  TextColumn get displayName => text().nullable()();
  BlobColumn get template => blob().nullable()();
  TextColumn get modelVersion => text().nullable()();
}

/// Revisão aplicada, `scopeRevision` com que a base foi montada e última revisão
/// informada ao servidor (POST applied).
@DataClassName('FaceRosterStateRow')
class FaceRosterStateTable extends Table {
  @override
  String get tableName => 'face_roster_state';

  IntColumn get id => integer().check(id.equals(1))();
  IntColumn get appliedRevision => integer()();
  IntColumn get scopeRevision => integer()();
  IntColumn get reportedRevision => integer()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Códigos ATIVOS de quem não tem rosto aqui (schema v3). Só salt e hash.
@DataClassName('CodeRosterRow')
class CodeRosterTable extends Table {
  @override
  String get tableName => 'code_roster';

  TextColumn get codeId => text()();
  IntColumn get version => integer()();
  TextColumn get personId => text()();
  TextColumn get employmentLinkId => text()();
  TextColumn get companyId => text()();
  TextColumn get displayName => text()();
  TextColumn get salt => text()();
  TextColumn get codeSha256 => text()();
  IntColumn get revision => integer()();

  @override
  Set<Column> get primaryKey => {codeId};
}

/// Códigos ainda em download (mesma troca atômica do roster de rostos).
@DataClassName('CodeRosterStagingRow')
class CodeRosterStagingTable extends Table {
  @override
  String get tableName => 'code_roster_staging';

  IntColumn get seq => integer().autoIncrement()();

  /// UPSERT ou REVOKE.
  TextColumn get op => text()();
  IntColumn get revision => integer()();
  TextColumn get codeId => text()();
  IntColumn get version => integer()();
  TextColumn get personId => text().nullable()();
  TextColumn get employmentLinkId => text().nullable()();
  TextColumn get companyId => text().nullable()();
  TextColumn get displayName => text().nullable()();
  TextColumn get salt => text().nullable()();
  TextColumn get codeSha256 => text().nullable()();
}

/// Foto do ponto por código esperando envio (schema v3). Gravada na mesma
/// transação do evento; apagada quando o servidor recebe ou recusa.
@DataClassName('PendingPhotoRow')
class PendingPhotosTable extends Table {
  @override
  String get tableName => 'pending_photos';

  TextColumn get eventId => text().references(PunchEventsTable, #eventId)();
  BlobColumn get jpeg => blob()();
  TextColumn get sha256 => text()();
  IntColumn get createdAtMs => integer()();

  @override
  Set<Column> get primaryKey => {eventId};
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
  FaceRosterTable,
  FaceRosterStagingTable,
  FaceRosterStateTable,
  CodeRosterTable,
  CodeRosterStagingTable,
  PendingPhotosTable,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// v1: livro de pontos, fila, escopo, relógio (T1). v2: roster facial.
  /// v3: códigos e fotos pendentes do ponto por código.
  @override
  int get schemaVersion => 3;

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
          // Cada versão: passo explícito e idempotente (CREATE TABLE IF NOT
          // EXISTS): se o app morrer no meio, a versão do schema não avança e o
          // passo roda de novo na próxima abertura. Nada do livro é tocado.
          if (from > to) throw UnsupportedError('Banco mais novo que o app ($from > $to)');
          if (from < 2) {
            await m.createTable(faceRosterTable);
            await m.createTable(faceRosterStagingTable);
            await m.createTable(faceRosterStateTable);
          }
          if (from < 3) {
            await m.createTable(codeRosterTable);
            await m.createTable(codeRosterStagingTable);
            await m.createTable(pendingPhotosTable);
            // A 0.4 sincronizou só rostos: os códigos já criados no servidor têm
            // revisão menor que a aplicada aqui e nunca viriam num DELTA. Zerar
            // força um SNAPSHOT na próxima sincronização; os rostos ficam até lá.
            await customStatement('UPDATE face_roster_state SET applied_revision = 0, reported_revision = 0');
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
