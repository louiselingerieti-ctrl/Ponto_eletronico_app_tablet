import 'dart:math';

import '../../../activation/application/ports/device_api.dart';
import '../../../activation/application/ports/device_authorization.dart';
import '../../../device_health/application/ports/device_health_ports.dart';
import '../../domain/sync_state.dart';
import '../ports/events_api.dart';
import '../ports/sync_queue.dart';

/// Resumo de uma rodada de envio (sem dado pessoal).
class UploadRound {
  const UploadRound({this.sent = 0, this.acked = 0, this.review = 0, this.retry = 0, this.paused = false});
  final int sent, acked, review, retry;

  /// 401/403: o envio para até o terminal voltar a ser aceito.
  final bool paused;

  /// Lote cheio e tudo resolvido: vale mandar o próximo logo.
  bool get drained => sent > 0 && retry == 0 && !paused;
}

/// Envia os eventos pendentes em lotes e aplica o resultado na fila conforme a
/// tabela do contrato (docs/contrato-terminal-v1.md, seção 4):
///
/// | Resultado | Estado local |
/// |---|---|
/// | ACCEPTED, DUPLICATE | ACKED |
/// | CONFLICT | REJECTED_REVIEW + incidente |
/// | REJECTED | REJECTED_REVIEW (payload intocado) + incidente |
/// | rede, timeout, 429, 5xx, resposta fora do contrato | PENDING com backoff e jitter |
/// | 401/403 | PENDING, envio pausado, incidente |
/// | 400 no lote inteiro | REJECTED_REVIEW para o lote + incidente |
class SendPendingEvents {
  SendPendingEvents({
    required EventsApi api,
    required DeviceAuthorization auth,
    required SyncQueue queue,
    required IncidentLog incidents,
    required DateTime Function() now,
    Random? random,
    this.batchSize = 50,
    this.lease = const Duration(minutes: 2),
    this.authPause = const Duration(minutes: 5),
  })  : _api = api,
        _auth = auth,
        _queue = queue,
        _incidents = incidents,
        _now = now,
        _random = random ?? Random.secure();

  /// Intervalo do laço de envio.
  static const interval = Duration(seconds: 30);

  final EventsApi _api;
  final DeviceAuthorization _auth;
  final SyncQueue _queue;
  final IncidentLog _incidents;
  final DateTime Function() _now;
  final Random _random;
  final int batchSize;
  final Duration lease, authPause;

  Future<UploadRound>? _running;

  Future<UploadRound> run() => _running ??= _run().whenComplete(() => _running = null);

  Future<UploadRound> _run() async {
    await _queue.recoverInFlight(now: _now());
    final batch = await _queue.claimBatch(now: _now(), limit: batchSize, lease: lease);
    if (batch.isEmpty) return const UploadRound();

    final List<EventResult> results;
    try {
      results = await _auth.authorized((t) => _api.sendEvents(t, batch));
    } on DeviceApiFailure catch (f) {
      return _onBatchFailure(batch, f);
    }

    if (!_resultsMatch(batch, results)) {
      await _incident('EVENT_RESULTS_MISMATCH');
      await _retryAll(batch, 'results_mismatch');
      return UploadRound(sent: batch.length, retry: batch.length);
    }

    var acked = 0, review = 0;
    final now = _now();
    for (var i = 0; i < batch.length; i++) {
      final ev = batch[i], r = results[i];
      switch (r.status) {
        case EventResultStatus.accepted || EventResultStatus.duplicate:
          await _queue.markAcked(ev.eventId, now: now, serverStatus: r.status.wire);
          acked++;
        case EventResultStatus.conflict:
          await _queue.markForReview(ev.eventId, now: now, reasonCode: r.code ?? 'conflict');
          await _incident('EVENT_CONFLICT', detail: r.code);
          review++;
        case EventResultStatus.rejected:
          await _queue.markForReview(ev.eventId, now: now, reasonCode: r.code ?? 'rejected');
          await _incident('EVENT_REJECTED', detail: r.code);
          review++;
      }
    }
    return UploadRound(sent: batch.length, acked: acked, review: review);
  }

  /// Mesma ordem do pedido, um resultado por evento, eventId igual quando vier.
  static bool _resultsMatch(List<OutboundEvent> batch, List<EventResult> results) {
    if (results.length != batch.length) return false;
    for (var i = 0; i < batch.length; i++) {
      final r = results[i];
      if (r.index != i) return false;
      if (r.eventId != null && r.eventId != batch[i].eventId) return false;
    }
    return true;
  }

  Future<UploadRound> _onBatchFailure(List<OutboundEvent> batch, DeviceApiFailure f) async {
    final now = _now();
    final auth = f.status == 401 ||
        f.status == 403 ||
        const {
          DeviceApiFailureKind.tokenInvalid,
          DeviceApiFailureKind.credentialsInvalid,
          DeviceApiFailureKind.suspended,
          DeviceApiFailureKind.revoked,
          DeviceApiFailureKind.scopeInactive,
        }.contains(f.kind);
    if (auth) {
      for (final e in batch) {
        await _queue.scheduleRetry(e.eventId, now: now, nextAttemptAt: now.add(authPause), errorCode: 'auth:${f.code ?? f.status}');
      }
      await _incident('EVENT_UPLOAD_UNAUTHORIZED', detail: f.code ?? '${f.status}');
      return UploadRound(sent: batch.length, retry: batch.length, paused: true);
    }
    if (f.status == 400) {
      // Bug de contrato: nada é apagado, o lote fica para revisão.
      for (final e in batch) {
        await _queue.markForReview(e.eventId, now: now, reasonCode: 'batch_rejected:${f.code ?? 400}');
      }
      await _incident('EVENT_BATCH_REJECTED', detail: f.code);
      return UploadRound(sent: batch.length, review: batch.length);
    }
    if (f.kind == DeviceApiFailureKind.unexpected) await _incident('EVENT_UPLOAD_UNEXPECTED', detail: f.code ?? '${f.status}');
    await _retryAll(batch, f.code ?? f.kind.name, atLeast: f.retryAfter);
    return UploadRound(sent: batch.length, retry: batch.length);
  }

  Future<void> _retryAll(List<OutboundEvent> batch, String code, {Duration? atLeast}) async {
    final now = _now();
    for (final e in batch) {
      var wait = retryDelay(attempts: e.attempts + 1, random: _random);
      if (atLeast != null && wait < atLeast) wait = atLeast;
      await _queue.scheduleRetry(e.eventId, now: now, nextAttemptAt: now.add(wait), errorCode: code);
    }
  }

  Future<void> _incident(String code, {String? detail}) async {
    try {
      await _incidents.record(code, at: _now(), detail: detail);
    } catch (_) {}
  }
}
