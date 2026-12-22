import 'dart:async';

import 'package:face_engine/face_engine.dart';
import 'package:flutter/foundation.dart';

import '../features/activation/application/terminal_state.dart';
import '../features/activation/application/use_cases/terminal_session.dart';
import '../features/device_health/application/ports/device_health_ports.dart';
import '../features/face/application/use_cases/code_punch.dart';
import '../features/face/application/use_cases/recognize_and_punch.dart';
import '../features/face/application/use_cases/roster_sync.dart';
import '../features/face/domain/face_policy.dart';
import '../features/sync/application/use_cases/send_pending_events.dart';
import 'ui/code_flow.dart';
import 'ui/face_camera.dart';
import 'ui/face_flow.dart';

/// Ponte entre o reconhecimento facial e a UI: carrega o motor, mantém o
/// roster em memória e roda os laços de sincronização (roster a cada 5 min,
/// eventos a cada 30 s) enquanto o terminal está ativo.
class FaceTerminal extends ChangeNotifier {
  FaceTerminal({
    required this.engine,
    required RosterCache roster,
    required RosterSync rosterSync,
    required SendPendingEvents events,
    required RecognizeAndPunch recognizer,
    required TerminalSession session,
    required IncidentLog incidents,
    CodePunch? codes,
    this.recognition = true,
  })  : _codes = codes,
        _roster = roster,
        _rosterSync = rosterSync,
        _events = events,
        _recognizer = recognizer,
        _session = session,
        _incidents = incidents;

  final FaceEngine engine;

  /// false = terminal só com código + foto (o do navegador): abre o detector,
  /// que a foto usa, e nunca o modelo de reconhecimento.
  final bool recognition;
  final CodePunch? _codes;
  final RosterCache _roster;
  final RosterSync _rosterSync;
  final SendPendingEvents _events;
  final RecognizeAndPunch _recognizer;
  final TerminalSession _session;
  final IncidentLog _incidents;

  FaceEngineStatus _status = FaceEngineStatus.loading;
  FaceEngineStatus get status => _status;
  int get rosterCount => _roster.entries.length;

  Timer? _rosterTimer, _eventsTimer;
  var _disposed = false, _wasReady = false;

  Future<void> start() async {
    _roster.addListener(_changed);
    _session.addListener(_onSession);
    await _roster.reload();
    unawaited(_loadEngine());
    _rosterTimer = Timer.periodic(FacePolicy.rosterInterval, (_) => _syncRoster());
    _eventsTimer = Timer.periodic(SendPendingEvents.interval, (_) => _sendEvents());
    _onSession(_session.state);
  }

  Future<void> _loadEngine() async {
    try {
      await engine.loadDetector();
      if (recognition) await engine.load(SfaceModel.fp32);
      _status = FaceEngineStatus.ready;
    } catch (e) {
      _status = FaceEngineStatus.failed;
      try {
        await _incidents.record('FACE_ENGINE_UNAVAILABLE', at: DateTime.now(), detail: e.runtimeType.toString());
      } catch (_) {}
    }
    _changed();
  }

  /// Grava uma ocorrência nos "Logs de uso" (ex.: PIN das Configurações). Falha não para o terminal.
  Future<void> logEvent(String code, {String? detail}) async {
    try {
      await _incidents.record(code, at: DateTime.now(), detail: detail);
    } catch (_) {}
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// Logo que o terminal fica ativo (inclusive depois da ativação): baixa o roster e envia o que estiver pendente.
  void _onSession(TerminalState s) {
    final ready = s is Ready;
    if (ready && !_wasReady) {
      _syncRoster();
      _sendEvents();
    }
    _wasReady = ready;
  }

  bool get _active => !_disposed && _session.state is Ready;

  void _syncRoster() {
    if (_active) _rosterSync.run().ignore();
  }

  /// Lotes de até 50; se o lote saiu inteiro, manda o próximo na hora (até 10 por rodada).
  Future<void> _sendEvents() async {
    for (var i = 0; i < 10 && _active; i++) {
      try {
        final r = await _events.run();
        if (!r.drained) return;
      } catch (_) {
        return;
      }
    }
  }

  /// Sincronização pedida pela pessoa: baixa o roster de rostos e envia os pontos pendentes.
  Future<void> syncNow() async {
    if (!_active) return;
    try {
      await _rosterSync.run();
    } catch (_) {
      // Sem roster novo, segue com o que já está no tablet; o envio de pontos continua.
    }
    await _sendEvents();
  }

  Future<FaceVector> embed(AnalyzedFrame af, FiveLandmarks landmarks) async => (await engine.embed(af.frame, landmarks)).vector;

  Future<RecognitionOutcome> recognize(FaceVector query) async {
    final out = await _recognizer.afterLiveness(query);
    if (out is PunchRegistered) unawaited(_sendEvents());
    return out;
  }

  /// Ponto por código + foto. O JPEG sai do mesmo quadro da câmera (nativo).
  late final CodeActions? codeActions = _codes == null
      ? null
      : CodeActions(
          isLocked: () => _codes.locked,
          // Código que não está no tablet: busca o roster no servidor antes de dizer "não encontrado".
          lookup: (typed) => _codes.lookupFresh(typed, refresh: () async {
            if (_active) await _rosterSync.run();
          }),
          alreadyRegistered: _codes.alreadyRegistered,
          punch: (e, jpeg) async {
            final out = await _codes.punch(e, jpeg);
            if (out is PunchRegistered) unawaited(_sendEvents());
            return out;
          },
          jpeg: (f) => engine.jpegFromFrame(f),
        );

  @override
  void dispose() {
    _disposed = true;
    _rosterTimer?.cancel();
    _eventsTimer?.cancel();
    _roster.removeListener(_changed);
    _session.removeListener(_onSession);
    super.dispose();
  }
}
