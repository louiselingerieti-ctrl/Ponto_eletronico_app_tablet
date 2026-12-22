import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../features/activation/domain/settings_pin.dart';
import '../../shared/storage/prefs_store.dart';
import 'theme.dart';

/// Tentativas erradas do PIN das Configurações, guardadas no tablet (reiniciar o
/// app não zera). A cada 5 erros seguidos trava: 1 min, depois 2, 4, 8… até 30 min.
class PinAttempts {
  PinAttempts({this.perRound = 5});

  final int perRound;
  int _failures = 0;
  DateTime? _lockedUntil;
  static const _name = 'settings-pin-attempts.json';
  PrefsStore? _prefs;

  int get failures => _failures;

  Future<void> load(PrefsStore prefs) async {
    _prefs = prefs;
    try {
      final raw = await prefs.read(_name);
      if (raw == null) return;
      final j = jsonDecode(raw);
      if (j is! Map) return;
      if (j['failures'] is int) _failures = j['failures'] as int;
      if (j['lockedUntil'] is String) _lockedUntil = DateTime.tryParse(j['lockedUntil'] as String);
    } catch (_) {
      // Arquivo ilegível: começa do zero (o PIN continua exigido).
    }
  }

  /// Quanto falta para destravar; null = pode tentar.
  Duration? lockRemaining(DateTime now) {
    final until = _lockedUntil;
    if (until == null || !until.isAfter(now)) return null;
    return until.difference(now);
  }

  /// Erros até a próxima trava.
  int leftBeforeLock() => perRound - (_failures % perRound);

  /// Registra um erro. Devolve a trava aplicada agora (null = ainda não travou).
  Future<Duration?> failure(DateTime now) async {
    _failures++;
    Duration? lock;
    if (_failures % perRound == 0) {
      final round = _failures ~/ perRound;
      lock = Duration(minutes: min(30, 1 << (round - 1)));
      _lockedUntil = now.add(lock);
    }
    await _save();
    return lock;
  }

  Future<void> success() async {
    _failures = 0;
    _lockedUntil = null;
    await _save();
  }

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    try {
      await p.write(_name, jsonEncode({'failures': _failures, 'lockedUntil': _lockedUntil?.toUtc().toIso8601String()}));
    } catch (_) {}
  }
}

/// As tentativas deste tablet. Carregadas no boot ([bootTerminal]).
final settingsPinAttempts = PinAttempts();

/// Ocorrências gravadas nos "Logs de uso" (e enviadas no heartbeat).
const pinOpenedCode = 'SETTINGS_OPENED';
const pinWrongCode = 'SETTINGS_PIN_WRONG';
const pinLockedCode = 'SETTINGS_PIN_LOCKED';

/// Pede o PIN da empresa antes de abrir as Configurações ou o "Atualizar".
/// true = PIN certo. Sem PIN definido no portal, explica e devolve false.
Future<bool> askSettingsPin(
  BuildContext context, {
  required SettingsPin? pin,
  required String purpose,
  PinAttempts? attempts,
  void Function(String code, String detail)? onEvent,
  DateTime Function() now = DateTime.now,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (_) => SettingsPinDialog(pin: pin, purpose: purpose, attempts: attempts ?? settingsPinAttempts, onEvent: onEvent, now: now),
  );
  return ok ?? false;
}

class SettingsPinDialog extends StatefulWidget {
  const SettingsPinDialog({super.key, required this.pin, required this.purpose, required this.attempts, this.onEvent, this.now = DateTime.now});
  final SettingsPin? pin;

  /// O que o PIN abre ("as Configurações", "a atualização"): vai no título e no log.
  final String purpose;
  final PinAttempts attempts;
  final void Function(String code, String detail)? onEvent;
  final DateTime Function() now;

  @override
  State<SettingsPinDialog> createState() => _SettingsPinDialogState();
}

class _SettingsPinDialogState extends State<SettingsPinDialog> {
  static const _length = 6;
  static const _errorOnDark = Color(0xFFFF8A80);
  var _typed = '';
  var _checking = false;
  String? _error;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _lockLeft != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Duration? get _lockLeft => widget.attempts.lockRemaining(widget.now());

  void _digit(String d) {
    if (_checking || _lockLeft != null || _typed.length >= _length) return;
    setState(() {
      _typed += d;
      _error = null;
    });
    if (_typed.length == _length) _check();
  }

  void _erase() {
    if (_checking || _typed.isEmpty) return;
    setState(() => _typed = _typed.substring(0, _typed.length - 1));
  }

  Future<void> _check() async {
    final pin = widget.pin!;
    setState(() => _checking = true);
    final ok = await pin.matches(_typed);
    if (!mounted) return;
    if (ok) {
      await widget.attempts.success();
      widget.onEvent?.call(pinOpenedCode, widget.purpose);
      if (mounted) Navigator.of(context).pop(true);
      return;
    }
    final lock = await widget.attempts.failure(widget.now());
    widget.onEvent?.call(lock == null ? pinWrongCode : pinLockedCode, widget.purpose);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _typed = '';
      final left = widget.attempts.leftBeforeLock();
      _error = lock != null ? null : 'PIN errado. ${left == 1 ? 'Resta 1 tentativa' : 'Restam $left tentativas'} antes de travar.';
    });
  }

  static String _mmss(Duration d) {
    final s = d.inSeconds + (d.inMilliseconds % 1000 > 0 ? 1 : 0);
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final c = TerminalColors.of(context);
    final l = TerminalLayout.of(context);
    final lock = _lockLeft;
    final noPin = widget.pin == null;
    final message = noPin
        ? 'O PIN ainda não foi definido. O RH define em Terminais, no portal, e o tablet recebe na próxima sincronização.'
        : lock != null
            ? 'Muitas tentativas erradas. Tente de novo em ${_mmss(lock)}.'
            : _error ?? (_checking ? 'Conferindo…' : 'Peça o PIN ao RH.');
    final isError = noPin || lock != null || _error != null;
    final disabled = noPin || lock != null || _checking;

    Widget key(Widget label, {VoidCallback? onTap, Key? k, Color? bg, String? semantics}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Semantics(
              button: true,
              label: semantics,
              child: SizedBox(
                height: l.small ? 56 : 68,
                child: OutlinedButton(
                  key: k,
                  onPressed: onTap,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: bg ?? c.navActive,
                    foregroundColor: c.navText,
                    disabledBackgroundColor: (bg ?? c.navActive).withValues(alpha: .45),
                    disabledForegroundColor: c.navMuted,
                    side: BorderSide.none,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusButton)),
                  ),
                  child: label,
                ),
              ),
            ),
          ),
        );
    Widget digit(int d) => key(Text('$d', style: tText(l.small ? 24 : 28, weight: 700, color: c.navText)), onTap: disabled ? null : () => _digit('$d'), k: ValueKey('pin-digit-$d'));

    return Dialog(
      backgroundColor: c.nav,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TerminalSize.radiusSurface)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(l.small ? 16 : 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(Icons.lock_outline, color: c.navText, size: 26),
              const SizedBox(width: 10),
              Expanded(child: Text('PIN para abrir ${widget.purpose}', style: tText(l.small ? 20 : 24, weight: 700, color: c.navText))),
              IconButton(
                key: const ValueKey('pin-close'),
                tooltip: 'Fechar',
                onPressed: () => Navigator.of(context).pop(false),
                icon: Icon(Icons.close, color: c.navText),
              ),
            ]),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _length; i++)
                Container(
                  key: ValueKey('pin-dot-$i'),
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.symmetric(horizontal: 7),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _typed.length ? c.navText : Colors.transparent,
                    border: Border.all(color: i < _typed.length ? c.navText : c.navMuted, width: 2),
                  ),
                ),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: Center(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    message,
                    key: const ValueKey('pin-message'),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tText(l.small ? 15 : 17, weight: 600, height: 1.25, color: isError ? _errorOnDark : c.navMuted),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [digit(1), digit(2), digit(3)]),
            Row(children: [digit(4), digit(5), digit(6)]),
            Row(children: [digit(7), digit(8), digit(9)]),
            Row(children: [
              const Expanded(child: SizedBox()),
              digit(0),
              key(Icon(Icons.backspace_outlined, size: 26, color: c.navText), onTap: disabled || _typed.isEmpty ? null : _erase, k: const ValueKey('pin-erase'), semantics: 'Apagar'),
            ]),
          ]),
        ),
      ),
    );
  }
}
