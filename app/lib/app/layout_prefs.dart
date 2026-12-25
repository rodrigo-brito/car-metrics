import 'package:shared_preferences/shared_preferences.dart';

import '../layout/panel_layout.dart';

/// Guarda e lê o painel montado pela pessoa.
class LayoutPrefs {
  LayoutPrefs._();

  static const _kLayout = 'painel_layout';

  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      painelLayout.value = PanelLayout.decode(p.getString(_kLayout));
    } catch (_) {
      // sem preferências: fica o painel de fábrica
    }
  }

  /// Troca na hora e guarda; `null` ou vazio volta ao de fábrica.
  static Future<void> save(PanelLayout? layout) async {
    final value = layout == null || layout.isEmpty ? null : layout;
    painelLayout.value = value;
    final p = await SharedPreferences.getInstance();
    value == null ? await p.remove(_kLayout) : await p.setString(_kLayout, value.encode());
  }
}
