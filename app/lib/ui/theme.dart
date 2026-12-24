import 'package:flutter/material.dart';

import '../l10n/strings.dart';

/// Desenho do velocímetro de cada tema.
enum DialStyle { classic, track, formula, neon, retro, clubsport }

/// Um tema do painel: o mostrador, as cores de fundo e texto e o jeito dos cards.
/// Verde, laranja e vermelho de alerta são os mesmos em todos ([Palette]).
class PainelTheme {
  const PainelTheme({
    required this.dial,
    required this.bg,
    required this.panel,
    required this.line,
    required this.txt,
    required this.muted,
    required this.accent,
    required this.radius,
    this.italic = false,
  });
  final DialStyle dial;
  final Color bg;
  final Color panel;
  final Color line;
  final Color txt;
  final Color muted;
  final Color accent;

  /// Canto dos cards.
  final double radius;

  /// Números inclinados.
  final bool italic;

  bool get isClassic => dial == DialStyle.classic;

  /// Gravado nas preferências e enviado ao Android Auto: não renomear os valores do enum.
  String get id => dial.name;

  String get name => switch (dial) {
        DialStyle.classic => tr.themeClassic,
        DialStyle.track => tr.themeTrack,
        DialStyle.formula => tr.themeFormula,
        DialStyle.neon => 'Neon',
        DialStyle.retro => tr.themeRetro,
        DialStyle.clubsport => 'Clubsport',
      };

  /// Fonte condensada do próprio Android; o clássico usa a padrão.
  String? get fontFamily => isClassic ? null : 'sans-serif-condensed';
  FontStyle get numberStyle => italic ? FontStyle.italic : FontStyle.normal;

  /// Paleta original, convertida do RGB565 de `ui.h`.
  static const classic = PainelTheme(
    dial: DialStyle.classic,
    bg: Color(0xFF000000),
    panel: Color(0xFF101410),
    line: Color(0xFF212421),
    txt: Color(0xFFF7F3F7),
    muted: Color(0xFF8A888A),
    accent: Color(0xFF00FFFF),
    radius: 10,
  );

  static const all = [
    classic,
    PainelTheme(
      dial: DialStyle.track,
      bg: Color(0xFF0B0B0D),
      panel: Color(0xFF17171B),
      line: Color(0xFF2E2E35),
      txt: Color(0xFFF5F5F7),
      muted: Color(0xFFA2A2AC),
      accent: Color(0xFFD5DAE2),
      radius: 4,
      italic: true,
    ),
    PainelTheme(
      dial: DialStyle.formula,
      bg: Color(0xFF050A14),
      panel: Color(0xFF0F192B),
      line: Color(0xFF21314F),
      txt: Color(0xFFFFFFFF),
      muted: Color(0xFF9DB0D0),
      accent: Color(0xFF5AA0FF),
      radius: 3,
      italic: true,
    ),
    PainelTheme(
      dial: DialStyle.neon,
      bg: Color(0xFF080314),
      panel: Color(0xFF170B2C),
      line: Color(0xFF33205A),
      txt: Color(0xFFFBF5FF),
      muted: Color(0xFFB7A4E0),
      accent: Color(0xFF22E6FF),
      radius: 16,
    ),
    PainelTheme(
      dial: DialStyle.retro,
      bg: Color(0xFF030807),
      panel: Color(0xFF0B1A17),
      line: Color(0xFF1D3A35),
      txt: Color(0xFFD8FFF5),
      muted: Color(0xFF8FB8AF),
      accent: Color(0xFF3CFFD0),
      radius: 2,
    ),
    PainelTheme(
      dial: DialStyle.clubsport,
      bg: Color(0xFF101114),
      panel: Color(0xFF1D1F24),
      line: Color(0xFF383B43),
      txt: Color(0xFFF7F6F2),
      muted: Color(0xFFB4B6BC),
      accent: Color(0xFFFFFFFF),
      radius: 10,
    ),
  ];

  static PainelTheme byId(String? id) => all.firstWhere((t) => t.id == id, orElse: () => classic);
}

/// Tema em uso. Fica fora da árvore de widgets porque o Android Auto o lê sem tela aberta.
final painelTheme = ValueNotifier<PainelTheme>(PainelTheme.classic);

/// Cores do tema em uso.
class Palette {
  Palette._();
  static Color get bg => painelTheme.value.bg;
  static Color get panel => painelTheme.value.panel;
  static Color get line => painelTheme.value.line;
  static Color get txt => painelTheme.value.txt;
  static Color get muted => painelTheme.value.muted;
  static Color get accent => painelTheme.value.accent;
  static const ok = Color(0xFF00FF42); // verde
  static const warn = Color(0xFFFFA500); // laranja
  static const bad = Color(0xFFFF0000); // vermelho
}

ThemeData buildTheme() {
  final scheme = ColorScheme.dark(
    primary: Palette.accent,
    onPrimary: Colors.black,
    secondary: Palette.ok,
    onSecondary: Colors.black,
    surface: Palette.panel,
    onSurface: Palette.txt,
    error: Palette.bad,
    onError: Colors.black,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.bg,
    fontFamily: painelTheme.value.fontFamily,
  );
  return base.copyWith(
    dividerColor: Palette.line,
    textTheme: base.textTheme.apply(bodyColor: Palette.txt, displayColor: Palette.txt),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Palette.panel,
      contentTextStyle: TextStyle(color: Palette.txt),
    ),
  );
}
