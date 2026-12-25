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

  /// O que havia antes de cada mudança, por orientação: desfazer nunca mexe na que não está na
  /// tela. `null` = ainda derivada da outra.
  final Map<PanelGrid, List<Composition?>> _past = {for (final g in PanelGrid.values) g: []};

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
    _past[next.grid]!.add(_own[next.grid]);
    _own[next.grid] = next;
    notifyListeners();
    return true;
  }

  bool get canUndo => _past[grid]!.isNotEmpty;

  void undo() {
    if (!canUndo) return;
    final before = _past[grid]!.removeLast();
    before == null ? _own.remove(grid) : _own[grid] = before;
    notifyListeners();
  }
}
