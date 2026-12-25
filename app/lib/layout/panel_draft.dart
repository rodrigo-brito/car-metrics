import 'package:flutter/foundation.dart';

import 'composition.dart';
import 'panel_layout.dart';

/// O painel enquanto está sendo editado; nada vale fora do editor até concluir.
class PanelDraft extends ChangeNotifier {
  PanelDraft(PanelLayout? saved)
      : _saved = saved ?? const PanelLayout(),
        _own = {
          if (saved?.portrait case final c?) PanelGrid.portrait: c,
          if (saved?.landscape case final c?) PanelGrid.landscape: c,
        };

  final PanelLayout _saved;

  /// Só as orientações editadas. Aqui uma composição pode ficar vazia; no [PanelLayout], não.
  final Map<PanelGrid, Composition> _own;

  /// Orientação na tela. Mudar não avisa ninguém: quem muda é a própria tela, ao se desenhar.
  PanelGrid grid = PanelGrid.portrait;

  PanelLayout get layout {
    Composition? filled(PanelGrid g) => (_own[g]?.isEmpty ?? true) ? null : _own[g];
    return PanelLayout(portrait: filled(PanelGrid.portrait), landscape: filled(PanelGrid.landscape));
  }

  Composition get composition => _own[grid] ?? layout.forGrid(grid);

  bool get isDirty => composition.isEmpty || layout != _saved;

  /// [next] nulo = operação não permitida: fica como está.
  bool apply(Composition? next) {
    if (next == null || next == composition) return false;
    _own[next.grid] = next;
    notifyListeners();
    return true;
  }
}
