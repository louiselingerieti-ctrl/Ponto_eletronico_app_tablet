import 'package:flutter/material.dart';

/// Tokens da identidade Casa do Futuro, os MESMOS valores do app do
/// colaborador (ponto_eletronico_app/mobile/lib/shared/theme/tokens.dart).
/// Nenhuma cor literal fora deste arquivo.
@immutable
class TerminalColors extends ThemeExtension<TerminalColors> {
  const TerminalColors({
    required this.bg,
    required this.paper,
    required this.ink,
    required this.sub,
    required this.line,
    required this.successBg,
    required this.success,
    required this.orangeSoft,
    required this.warn,
    required this.error,
    required this.errorSoft,
  });

  final Color bg, paper, ink, sub, line, successBg, success, orangeSoft, warn, error, errorSoft;

  Color get orange => const Color(0xFFF36B39);
  Color get onOrange => const Color(0xFF251B15);

  /// Fundo da câmera e texto/faixa por cima dela (iguais nos dois temas).
  Color get camera => const Color(0xFF0D0E0E);
  Color get onCamera => const Color(0xFFFFFFFF);
  Color get cameraScrim => const Color(0xA6000000);

  static const light = TerminalColors(
    bg: Color(0xFFF4F5F6),
    paper: Color(0xFFFFFFFF),
    ink: Color(0xFF252624),
    sub: Color(0xFF646B68),
    line: Color(0xFFE6E9E7),
    successBg: Color(0xFFEAF4EE),
    success: Color(0xFF28633C),
    orangeSoft: Color(0xFFFFF0E9),
    warn: Color(0xFF875017),
    error: Color(0xFFB3261E),
    errorSoft: Color(0xFFFCEDEA),
  );

  static const dark = TerminalColors(
    bg: Color(0xFF171918),
    paper: Color(0xFF232624),
    ink: Color(0xFFF4F5F2),
    sub: Color(0xFFB2BCB6),
    line: Color(0xFF3B423D),
    successBg: Color(0xFF243C2D),
    success: Color(0xFF9FDBAC),
    orangeSoft: Color(0xFF412C22),
    warn: Color(0xFFF4C58C),
    error: Color(0xFFFF9C86),
    errorSoft: Color(0xFF3E2420),
  );

  static TerminalColors of(BuildContext context) => Theme.of(context).extension<TerminalColors>()!;

  @override
  TerminalColors copyWith() => this;

  @override
  TerminalColors lerp(ThemeExtension<TerminalColors>? other, double t) => other is TerminalColors && t >= .5 ? other : this;
}

const terminalFont = 'PublicSans';

TextStyle tText(double size, {double weight = 400, Color? color, double? height, double? spacing, List<FontFeature>? features}) => TextStyle(
      fontFamily: terminalFont,
      fontSize: size,
      fontWeight: weight >= 700 ? FontWeight.w700 : weight >= 600 ? FontWeight.w600 : FontWeight.w400,
      fontVariations: [FontVariation('wght', weight)],
      color: color,
      height: height,
      letterSpacing: spacing,
      fontFeatures: features,
    );

/// Medidas do protótipo aprovado (tablet deitado, toque com o dedo).
abstract final class TerminalSize {
  static const radiusSurface = 20.0;
  static const radiusButton = 14.0;
  static const radiusField = 12.0;
  static const button = 64.0;
  static const minTouch = 48.0;
}

/// Tamanhos que dependem da tela. O desenho aprovado é o do tablet deitado; em
/// celular (em pé ou deitado) a mesma tela encolhe e passa a rolar, sem mudar
/// cores, textos nem a ordem das informações.
@immutable
class TerminalLayout {
  const TerminalLayout._({required this.narrow, required this.short});

  /// Largura de celular em pé (< 600).
  final bool narrow;

  /// Altura de celular deitado (< 520).
  final bool short;

  /// Qualquer celular.
  bool get small => narrow || short;

  static TerminalLayout of(BuildContext context) {
    final s = MediaQuery.sizeOf(context);
    return TerminalLayout._(narrow: s.width < 600, short: s.height < 520);
  }

  EdgeInsets get page => narrow
      ? const EdgeInsets.fromLTRB(20, 20, 20, 24)
      : short
          ? const EdgeInsets.fromLTRB(28, 16, 28, 16)
          : const EdgeInsets.fromLTRB(56, 40, 56, 32);

  double get title => small ? 28 : 40;
  double get lead => small ? 17 : 20;
  double get body => small ? 16 : 19;
  double get clock => narrow ? 88 : short ? 64 : 132;
  double get date => small ? 18 : 26;
  double get gap => small ? 16 : 28;
  double get cardPadding => small ? 20 : 32;
  double get codeSize => small ? 30 : 44;
  double get codeSpacing => small ? 3 : 8;
  double get button => small ? 56 : TerminalSize.button;
}

/// Durações (motion-ll): curtas, só opacidade/transform; movimento reduzido zera.
abstract final class TerminalMotion {
  static const fast = Duration(milliseconds: 120);
  static const base = Duration(milliseconds: 180);
  static Duration of(BuildContext context, Duration d) => MediaQuery.of(context).disableAnimations ? Duration.zero : d;
}

ThemeData terminalTheme(Brightness b) {
  final c = b == Brightness.dark ? TerminalColors.dark : TerminalColors.light;
  return ThemeData(
    brightness: b,
    useMaterial3: true,
    fontFamily: terminalFont,
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: c.orange, brightness: b, surface: c.paper).copyWith(
      primary: c.orange,
      onPrimary: c.onOrange,
      onSurface: c.ink,
      outline: c.line,
      error: c.error,
    ),
    textSelectionTheme: TextSelectionThemeData(cursorColor: c.orange, selectionColor: c.orangeSoft),
    extensions: [c],
  );
}

/// Ícones Lucide (lucide-static 0.460.0, ISC), empacotados como fonte.
/// Códigos de font/info.json da mesma versão.
abstract final class Lucide {
  static const _f = 'Lucide';
  static const check = IconData(0xe070, fontFamily: _f);
  static const circleCheck = IconData(0xe226, fontFamily: _f);
  static const loaderCircle = IconData(0xe10e, fontFamily: _f);
  static const info = IconData(0xe0fe, fontFamily: _f);
  static const triangleAlert = IconData(0xe193, fontFamily: _f);
  static const wifi = IconData(0xe1ae, fontFamily: _f);
  static const wifiOff = IconData(0xe1af, fontFamily: _f);
  static const pause = IconData(0xe132, fontFamily: _f);
  static const ban = IconData(0xe055, fontFamily: _f);
  static const wrench = IconData(0xe1b1, fontFamily: _f);
  static const scanFace = IconData(0xe375, fontFamily: _f);
  static const users = IconData(0xe1a4, fontFamily: _f);
  static const userPlus = IconData(0xe1a2, fontFamily: _f);
  static const x = IconData(0xe1b2, fontFamily: _f);
}
