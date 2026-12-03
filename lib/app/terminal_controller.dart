import 'dart:async';

import 'package:flutter/widgets.dart';

import '../features/activation/application/terminal_state.dart';
import '../features/activation/application/use_cases/terminal_session.dart';
import '../features/sync/application/ports/sync_queue.dart';

/// Ponte entre o caso de uso e a UI: expõe o estado e agenda a próxima
/// sincronização no prazo que o servidor (ou a falha) indicou. Ao voltar para
/// a frente, sincroniza na hora.
class TerminalController extends ChangeNotifier with WidgetsBindingObserver {
  TerminalController(this._session) {
    _session.addListener(_onState);
    WidgetsBinding.instance.addObserver(this);
  }

  final TerminalSession _session;
  Timer? _next;
  var _disposed = false;

  TerminalState get state => _session.state;

  void _onState(TerminalState _) {
    if (!_disposed) notifyListeners();
  }

  Future<void> start() async {
    final s = await _session.restore();
    if (s is! NeedsActivation && !(s is Blocked && s.reason == BlockedReason.revoked)) await _syncNow();
  }

  Future<void> activate(String code) async {
    await _session.activate(code);
    final s = _session.state;
    if (s is Ready || s is Blocked) _schedule(TerminalSession.defaultInterval);
  }

  /// Contagem da fila de envio (painel de configurações).
  Future<SyncCounts> queueCounts() => _session.queueCounts();

  /// Identificador do terminal no servidor e modelo do aparelho (painel de configurações).
  Future<String?> deviceId() => _session.deviceId();
  String? get deviceModel => _session.model;

  /// Sincronização pedida pela pessoa (botão do painel): mesma rotina do relógio interno.
  Future<void> syncNow() => _syncNow();

  Future<void> _syncNow() async {
    _next?.cancel();
    final wait = await _session.sync();
    if (wait != null) _schedule(wait);
  }

  void _schedule(Duration wait) {
    _next?.cancel();
    if (_disposed) return;
    _next = Timer(wait, _syncNow);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _session.state is! NeedsActivation && _session.state is! Activating) _syncNow();
  }

  @override
  void dispose() {
    _disposed = true;
    _next?.cancel();
    _session.removeListener(_onState);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
