import 'dart:async';

import 'package:face_engine/core.dart';
import 'package:flutter/material.dart';

import '../app/ui/activation_screen.dart';
import '../app/ui/enroll_screen.dart';
import '../app/ui/face_camera.dart';
import '../app/ui/face_flow.dart';
import '../app/ui/punch_screen.dart';
import '../app/ui/status_screen.dart';
import '../app/ui/theme.dart';
import '../features/activation/application/ports/device_profile_store.dart';
import '../features/activation/application/terminal_state.dart';
import '../features/activation/domain/activation_code.dart';
import '../features/face/application/ports/face_api.dart';
import '../features/face/application/use_cases/enroll_face.dart';
import '../features/face/application/use_cases/recognize_and_punch.dart';

/// PRÉVIA no navegador das telas REAIS do terminal, com dados fictícios.
/// Não abre banco, não usa Keystore e não fala com a API (nada disso existe na web).
///   flutter run -d chrome --target lib/preview/preview_main.dart --no-web-resources-cdn
/// Na ativação, o código K7QM-3XPA "funciona"; qualquer outro dá código inválido.
void main() => runApp(const PreviewApp());

const _demoCode = 'K7QM3XPA';

enum _Frame {
  phonePortrait('Celular em pé', Size(360, 780)),
  phoneLandscape('Celular deitado', Size(780, 360)),
  tablet('Tablet deitado', Size(1280, 800)),
  window('Janela inteira', null);

  const _Frame(this.label, this.size);
  final String label;
  final Size? size;
}

class PreviewApp extends StatefulWidget {
  const PreviewApp({super.key});

  @override
  State<PreviewApp> createState() => _PreviewAppState();
}

class _PreviewAppState extends State<PreviewApp> {
  var _dark = false;
  var _frame = _Frame.tablet;
  late String _screen = _screens.keys.first;
  TerminalState? _live; // estado do fluxo de ativação interativo
  var _reducedMotion = false;

  static final _at = DateTime.now().subtract(const Duration(minutes: 1));
  static final _profile = DeviceProfile(name: 'Tablet da recepção', establishmentName: 'Loja Centro', lastContactAt: _at);

  late final Map<String, TerminalState Function()> _screens = {
    'Ativar (interativo)': () => _live ?? const NeedsActivation(),
    'Ativando': () => const Activating(ActivationStep.verifyingCode),
    'Erro: código inválido': () => const ActivationFailed(ActivationError.invalidCode),
    'Erro: sem internet': () => const ActivationFailed(ActivationError.network),
    'Erro: muitas tentativas': () => const ActivationFailed(ActivationError.rateLimited, retryAfter: Duration(minutes: 7)),
    'Erro: estabelecimento desativado': () => const ActivationFailed(ActivationError.scopeInactive),
    'Ponto (câmera)': () => Ready(profile: _profile, online: true, pendingCount: 0, clockQuality: 'TRUSTED'),
    'Ponto registrado': () => Ready(profile: _profile, online: true, pendingCount: 1, clockQuality: 'TRUSTED'),
    'Ponto: não reconhecido': () => Ready(profile: _profile, online: true, pendingCount: 0, clockQuality: 'TRUSTED'),
    'Ponto: ninguém cadastrado': () => Ready(profile: _profile, online: true, pendingCount: 0, clockQuality: 'TRUSTED'),
    'Cadastrar rosto (código K7QM-3XPA)': () => Ready(profile: _profile, online: true, pendingCount: 0, clockQuality: 'TRUSTED'),
    'Sem conexão': () => Ready(profile: _profile.copyWith(lastContactAt: DateTime.now().subtract(const Duration(minutes: 30))), online: false, pendingCount: 3, clockQuality: 'UNCERTAIN'),
    'Suspenso': () => Blocked(BlockedReason.suspended, _profile),
    'Estabelecimento desativado': () => Blocked(BlockedReason.scopeInactive, _profile),
    'Revogado': () => Blocked(BlockedReason.revoked, _profile),
    'Manutenção': () => const Maintenance('STORAGE_keyMissing'),
  };

  /// Simula o caminho da ativação com as mesmas etapas e tempos parecidos com os reais.
  Future<void> _activate(String code) async {
    for (final step in ActivationStep.values) {
      setState(() => _live = Activating(step));
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (step == ActivationStep.verifyingCode && ActivationCode.clean(code) != _demoCode) {
        setState(() => _live = const ActivationFailed(ActivationError.invalidCode));
        return;
      }
    }
    setState(() => _live = Ready(profile: _profile.copyWith(lastContactAt: DateTime.now()), online: true, pendingCount: 0, clockQuality: 'TRUSTED'));
  }

  /// Sem câmera na web: um quadro escuro no lugar. O reconhecimento não roda na prévia.
  static Widget _fakeCamera(FrameHandler _) => const ColoredBox(color: Color(0xFF0D0E0E), child: Center(child: Icon(Icons.videocam_off_outlined, size: 64, color: Color(0xFF555555))));

  static Future<FaceVector> _noEmbed(AnalyzedFrame _, FiveLandmarks _) => throw UnsupportedError('prévia');

  Widget _readyScreen(Ready s) {
    if (_screen.startsWith('Cadastrar')) {
      return EnrollScreen(
        key: ValueKey('enroll-$_screen'),
        camera: _fakeCamera,
        embed: _noEmbed,
        claim: (code) async {
          await Future<void>.delayed(const Duration(milliseconds: 700));
          if (ActivationCode.clean(code) != _demoCode) throw const EnrollmentFailure(EnrollmentError.invalidCode);
          return EnrollmentClaim(enrollmentId: 'e', employmentLinkId: 'l', personId: 'p', companyId: 'c', displayName: 'Maria S.', expiresAt: DateTime.now().add(const Duration(minutes: 10)));
        },
        complete: (_, _) async {},
        onClose: () => setState(() => _screen = _screens.keys.firstWhere((k) => k.startsWith('Ponto'))),
      );
    }
    return PunchScreen(
      key: ValueKey('punch-$_screen'),
      state: s,
      rosterCount: _screen.contains('ninguém') ? 0 : 12,
      engine: FaceEngineStatus.ready,
      camera: _fakeCamera,
      embed: _noEmbed,
      recognize: (_) async => const NotRecognized(),
      onEnroll: () => setState(() => _screen = _screens.keys.firstWhere((k) => k.startsWith('Cadastrar'))),
      initialResult: _screen == 'Ponto registrado'
          ? PunchRegistered('Maria S.', DateTime.now())
          : _screen.contains('não reconhecido')
              ? const NotRecognized()
              : null,
    );
  }

  Widget _screenFor(TerminalState s) => switch (s) {
        NeedsActivation() || Activating() || ActivationFailed() => ActivationScreen(key: ValueKey('activation-$_screen'), state: s, onActivate: _activate),
        Ready() => _readyScreen(s),
        Blocked() || Maintenance() => BlockedScreen(key: ValueKey('blocked-$_screen'), state: s),
      };

  @override
  Widget build(BuildContext context) {
    final state = _screens[_screen]!();
    final terminal = Theme(
      data: terminalTheme(_dark ? Brightness.dark : Brightness.light),
      child: Builder(builder: (context) => Material(color: TerminalColors.of(context).bg, child: _screenFor(state))),
    );

    return MaterialApp(
      title: 'Prévia — Terminal de ponto',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xFFF36B39)),
      home: Scaffold(
        backgroundColor: const Color(0xFF2B2D2C),
        body: Column(children: [
          _Toolbar(
            screens: _screens.keys.toList(),
            screen: _screen,
            frame: _frame,
            dark: _dark,
            reducedMotion: _reducedMotion,
            onScreen: (s) => setState(() {
              _screen = s;
              _live = null;
            }),
            onFrame: (f) => setState(() => _frame = f),
            onDark: (d) => setState(() => _dark = d),
            onReducedMotion: (r) => setState(() => _reducedMotion = r),
          ),
          Expanded(
            child: LayoutBuilder(builder: (context, area) {
              final size = _frame.size ?? area.biggest;
              final device = MediaQuery(
                // O layout do terminal decide os tamanhos pelo tamanho desta "tela".
                data: MediaQuery.of(context).copyWith(size: size, disableAnimations: _reducedMotion, padding: EdgeInsets.zero, viewPadding: EdgeInsets.zero),
                child: SizedBox.fromSize(size: size, child: ClipRect(child: terminal)),
              );
              if (_frame.size == null) return device;
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: FittedBox(
                    child: DecoratedBox(
                      decoration: BoxDecoration(border: Border.all(color: const Color(0xFF0D0E0E), width: 12), borderRadius: BorderRadius.circular(28)),
                      child: ClipRRect(borderRadius: BorderRadius.circular(16), child: device),
                    ),
                  ),
                ),
              );
            }),
          ),
        ]),
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.screens,
    required this.screen,
    required this.frame,
    required this.dark,
    required this.reducedMotion,
    required this.onScreen,
    required this.onFrame,
    required this.onDark,
    required this.onReducedMotion,
  });

  final List<String> screens;
  final String screen;
  final _Frame frame;
  final bool dark, reducedMotion;
  final ValueChanged<String> onScreen;
  final ValueChanged<_Frame> onFrame;
  final ValueChanged<bool> onDark, onReducedMotion;

  @override
  Widget build(BuildContext context) {
    const fg = Color(0xFFEEEEEE);
    const label = TextStyle(color: fg, fontSize: 13);
    DropdownButton<T> drop<T>(T value, List<T> items, String Function(T) text, ValueChanged<T> on) => DropdownButton<T>(
          value: value,
          dropdownColor: const Color(0xFF222222),
          style: label,
          underline: const SizedBox.shrink(),
          items: [for (final i in items) DropdownMenuItem(value: i, child: Text(text(i)))],
          onChanged: (v) => v == null ? null : on(v),
        );
    return Container(
      color: const Color(0xFF111111),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Wrap(spacing: 20, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        const Text('PRÉVIA — TERMINAL', style: TextStyle(color: Color(0xFFF36B39), fontWeight: FontWeight.w700, fontSize: 13)),
        Row(mainAxisSize: MainAxisSize.min, children: [const Text('Tela  ', style: label), drop(screen, screens, (s) => s, onScreen)]),
        Row(mainAxisSize: MainAxisSize.min, children: [const Text('Tamanho  ', style: label), drop(frame, _Frame.values, (f) => f.label, onFrame)]),
        Row(mainAxisSize: MainAxisSize.min, children: [const Text('Escuro', style: label), Switch(value: dark, onChanged: onDark)]),
        Row(mainAxisSize: MainAxisSize.min, children: [const Text('Movimento reduzido', style: label), Switch(value: reducedMotion, onChanged: onReducedMotion)]),
        const Text('Telas reais do app, dados fictícios, sem servidor. Código de teste: K7QM-3XPA', style: TextStyle(color: Color(0xFF9A9A9A), fontSize: 12)),
      ]),
    );
  }
}
