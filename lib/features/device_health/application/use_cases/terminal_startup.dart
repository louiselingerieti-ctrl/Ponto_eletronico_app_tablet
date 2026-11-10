import '../../../provisioning/application/ports/provisioning_store.dart';
import '../../../provisioning/domain/device_provisioning.dart';
import '../../../punch/application/ports/local_event_store.dart';
import '../../../sync/application/ports/sync_queue.dart';
import '../../../sync/domain/sync_state.dart';
import '../ports/device_health_ports.dart';

enum StartupBlocker { ledgerBroken, notProvisioned, deviceNotActive }

class TerminalReadiness {
  const TerminalReadiness({
    required this.blockers,
    required this.recoveredInFlight,
    required this.pendingCount,
    required this.reviewCount,
  });

  final Set<StartupBlocker> blockers;
  final int recoveredInFlight;
  final int pendingCount;
  final int reviewCount;

  /// Captura só é liberada sem bloqueios.
  bool get canCapture => blockers.isEmpty;
}

/// Executado após abrir e migrar o banco, antes de liberar a captura.
class TerminalStartup {
  TerminalStartup({
    required SyncQueue queue,
    required LocalEventStore events,
    required ProvisioningStore provisioning,
    required IncidentLog incidents,
    required DateTime Function() now,
  })  : _queue = queue,
        _events = events,
        _provisioning = provisioning,
        _incidents = incidents,
        _now = now;

  final SyncQueue _queue;
  final LocalEventStore _events;
  final ProvisioningStore _provisioning;
  final IncidentLog _incidents;
  final DateTime Function() _now;

  Future<TerminalReadiness> run() async {
    final now = _now();
    // Processo único (garantido pelo lock de instância): todo IN_FLIGHT é órfão.
    final recovered = await _queue.recoverInFlight(now: now, all: true);
    if (recovered > 0) {
      await _incidents.record('IN_FLIGHT_RECOVERED',
          at: now, detail: 'count=$recovered');
    }

    final blockers = <StartupBlocker>{};
    final ledger = await _events.inspectLedger();
    if (!ledger.isIntact) {
      blockers.add(StartupBlocker.ledgerBroken);
      await _incidents.record('LEDGER_BROKEN',
          at: now, detail: ledger.problems.join('; '));
    }

    final device = await _provisioning.load();
    if (device == null) {
      blockers.add(StartupBlocker.notProvisioned);
    } else if (device.status != DeviceStatus.active) {
      blockers.add(StartupBlocker.deviceNotActive);
    }

    final counts = await _queue.counts();
    return TerminalReadiness(
      blockers: blockers,
      recoveredInFlight: recovered,
      pendingCount: counts.of(SyncState.pending),
      reviewCount: counts.of(SyncState.rejectedReview),
    );
  }
}
