import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'block.dart';
import 'composition.dart';

/// A página Dirigir montada pela pessoa; `null` = a de fábrica.
final painelLayout = ValueNotifier<PanelLayout?>(null);

/// O que foi montado em cada orientação. A que nunca foi editada é derivada da outra.
class PanelLayout {
  const PanelLayout({this.portrait, this.landscape});

  final Composition? portrait;
  final Composition? landscape;

  bool get isEmpty => portrait == null && landscape == null;

  Composition forGrid(PanelGrid grid) {
    final (own, other) = switch (grid) {
      PanelGrid.portrait => (portrait, landscape),
      PanelGrid.landscape => (landscape, portrait),
    };
    if (own != null) return own;
    final source = other ?? initialComposition;
    return source.grid == grid ? source : source.packedInto(grid);
  }

  /// Guarda a edição de uma orientação sem mexer na outra. Sem blocos, volta a ser derivada.
  PanelLayout withComposition(Composition c) {
    final value = c.isEmpty ? null : c;
    return switch (c.grid) {
      PanelGrid.portrait => PanelLayout(portrait: value, landscape: landscape),
      PanelGrid.landscape => PanelLayout(portrait: portrait, landscape: value),
    };
  }

  static const version = 1;

  String encode() => jsonEncode({
        'v': version,
        for (final c in [portrait, landscape])
          if (c != null) c.grid.name: [for (final b in c.blocks) b.toJson()],
      });

  /// `null` = nada aproveitável: vale o painel de fábrica. Um bloco que esta versão não conhece,
  /// ou que invade outro, cai sozinho, sem levar o resto.
  static PanelLayout? decode(String? text) {
    if (text == null) return null;
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (json is! Map || json['v'] != version) return null;
    final layout = PanelLayout(
      portrait: _composition(PanelGrid.portrait, json[PanelGrid.portrait.name]),
      landscape: _composition(PanelGrid.landscape, json[PanelGrid.landscape.name]),
    );
    return layout.isEmpty ? null : layout;
  }

  static Composition? _composition(PanelGrid grid, Object? json) {
    if (json is! List) return null;
    final blocks = <Block>[];
    for (final item in json) {
      final b = Block.fromJson(item);
      if (b != null && grid.contains(b) && !blocks.any(b.overlaps)) blocks.add(b);
    }
    return blocks.isEmpty ? null : Composition(grid, blocks);
  }

  @override
  bool operator ==(Object other) =>
      other is PanelLayout && other.portrait == portrait && other.landscape == landscape;

  @override
  int get hashCode => Object.hash(portrait, landscape);
}
