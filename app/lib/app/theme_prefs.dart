import 'package:shared_preferences/shared_preferences.dart';

import '../ui/theme.dart';

/// Guarda e lê o tema escolhido entre aberturas do app.
class ThemePrefs {
  ThemePrefs._();

  static const _kTheme = 'painel_theme';

  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      painelTheme.value = PainelTheme.byId(p.getString(_kTheme));
    } catch (_) {
      // sem preferências: fica o clássico
    }
  }

  /// Troca na hora e guarda.
  static Future<void> choose(PainelTheme t) async {
    painelTheme.value = t;
    final p = await SharedPreferences.getInstance();
    await p.setString(_kTheme, t.id);
  }
}
