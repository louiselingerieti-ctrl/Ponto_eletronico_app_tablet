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
}
