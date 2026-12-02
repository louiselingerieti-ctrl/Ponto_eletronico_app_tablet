import 'dart:typed_data';

import '../../../device_health/application/ports/device_health_ports.dart';
import '../../../provisioning/application/ports/provisioning_store.dart';
import '../../../provisioning/domain/device_provisioning.dart';
import '../../domain/punch_event.dart';
import '../ports/local_event_store.dart';

/// Pessoa/vínculo resolvidos pela identificação (Fase 3) contra o cadastro local.
class IdentifiedCandidate {
  const IdentifiedCandidate({
    required this.tenantId,
    required this.companyId,
    required this.personId,
    required this.employmentLinkId,
    required this.credentialVersion,
    required this.rosterRevision,
    this.codeId,
  });

  /// Ponto por código: o snapshot vai com codeId/codeVersion (= [credentialVersion]).
  final String? codeId;
  final String tenantId;
  final String companyId;
  final String personId;
  final String employmentLinkId;
  final int credentialVersion;
  final int rosterRevision;
}

class PunchRequest {
  const PunchRequest({
    required this.candidate,
    required this.sourceType,
    required this.identification,
    this.photoJpeg,
  });

  final IdentifiedCandidate candidate;
  final PunchSourceType sourceType;
  final PunchIdentification identification;

  /// Foto do ponto por código: gravada na MESMA transação do evento, para envio depois.
  final Uint8List? photoJpeg;
}

sealed class RegisterPunchOutcome {
  const RegisterPunchOutcome();
}

/// Commit local concluído. Única condição para a UI mostrar
/// "Marcação registrada neste terminal". Não significa envio ao servidor.
final class PunchRecordedLocally extends RegisterPunchOutcome {
  const PunchRecordedLocally(this.committed);
  final CommittedPunch committed;
}

enum PunchRefusal { notProvisioned, deviceNotActive, outOfScope, invalidEvidence }

/// Recusa por regra: nada foi gravado e a pessoa deve usar a contingência.
final class PunchRefused extends RegisterPunchOutcome {
  const PunchRefused(this.reason);
  final PunchRefusal reason;
}

/// Falha técnica ao gravar: nada foi gravado. UI vai para manutenção/contingência.
final class PunchNotSaved extends RegisterPunchOutcome {
  const PunchNotSaved(this.failure);
  final EventStoreFailureCode failure;
}

class RegisterPunch {
  RegisterPunch({
    required ProvisioningStore provisioning,
    required LocalEventStore events,
    required ClockMonitor clock,
    required IncidentLog incidents,
    required String Function() newEventId,
    required DateTime Function() now,
  })  : _provisioning = provisioning,
        _events = events,
        _clock = clock,
        _incidents = incidents,
        _newEventId = newEventId,
        _now = now;

  final ProvisioningStore _provisioning;
  final LocalEventStore _events;
  final ClockMonitor _clock;
  final IncidentLog _incidents;
  final String Function() _newEventId;
  final DateTime Function() _now;

  Future<RegisterPunchOutcome> execute(PunchRequest request) async {
    final DeviceProvisioning? device;
    try {
      device = await _provisioning.load();
    } catch (e) {
      await _safeIncident('PROVISIONING_READ_FAILED');
      return const PunchNotSaved(EventStoreFailureCode.ioError);
    }
    if (device == null) return const PunchRefused(PunchRefusal.notProvisioned);
    if (device.status != DeviceStatus.active) {
      return const PunchRefused(PunchRefusal.deviceNotActive);
    }
    final c = request.candidate;
    if (!device.authorizes(tenantId: c.tenantId, companyId: c.companyId)) {
      await _safeIncident('PUNCH_OUT_OF_SCOPE');
      return const PunchRefused(PunchRefusal.outOfScope);
    }

    final draft = PunchDraft(
      eventId: _newEventId(),
      tenantId: device.tenantId,
      companyId: c.companyId,
      establishmentId: device.establishmentId,
      personId: c.personId,
      employmentLinkId: c.employmentLinkId,
      deviceId: device.deviceId,
      clock: await _clock.read(),
      sourceType: request.sourceType,
      identification: request.identification,
      authorization: c.codeId != null
          ? CodeAuthorization(codeId: c.codeId!, codeVersion: c.credentialVersion, rosterRevision: c.rosterRevision, scopeRevision: device.scopeRevision)
          : AuthorizationSnapshot(
              scopeRevision: device.scopeRevision,
              rosterRevision: c.rosterRevision,
              credentialVersion: c.credentialVersion,
            ),
    );

    try {
      final committed =
          await _events.appendWithPendingSync(draft, recordedAt: _now(), photoJpeg: request.photoJpeg);
      return PunchRecordedLocally(committed);
    } on EventStoreFailure catch (f) {
      await _safeIncident('PUNCH_NOT_SAVED', detail: f.code.name);
      return PunchNotSaved(f.code);
    }
  }

  /// Incidente é best-effort: se o disco falhou, este registro também pode falhar.
  Future<void> _safeIncident(String code, {String? detail}) async {
    try {
      await _incidents.record(code, at: _now(), detail: detail);
    } catch (_) {}
  }
}
