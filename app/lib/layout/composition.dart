import 'dart:math';

import 'package:flutter/foundation.dart';

import '../metrics/catalog.dart';
import 'block.dart';

/// As duas grades têm 32 células: o que cabe numa quase sempre cabe na outra.
enum PanelGrid {
  portrait(4, 8),
  landscape(8, 4);

  const PanelGrid(this.cols, this.rows);
  final int cols;
  final int rows;

  bool contains(Block b) => b.col >= 0 && b.row >= 0 && b.right <= cols && b.bottom <= rows;
}

/// Os blocos de uma orientação. Imutável: cada operação devolve outra composição, sempre válida,
/// ou `null` quando não é permitida.
class Composition {
  Composition(this.grid, List<Block> blocks) : blocks = List.unmodifiable(blocks);

  final PanelGrid grid;
  final List<Block> blocks;

  bool get isEmpty => blocks.isEmpty;

  bool get isValid {
    for (var i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      if (!b.wellFormed || !grid.contains(b)) return false;
      for (var j = 0; j < i; j++) {
        if (b.overlaps(blocks[j])) return false;
      }
    }
    return true;
  }

  /// De cima para baixo e da esquerda para a direita.
  List<Block> get inReadingOrder =>
      [...blocks]..sort((a, b) => a.row != b.row ? a.row.compareTo(b.row) : a.col.compareTo(b.col));

  int? indexAt(int col, int row) {
    final i = blocks.indexWhere((b) => b.covers(col, row));
    return i < 0 ? null : i;
  }

  List<(int col, int row)> get emptyCells => [
        for (var r = 0; r < grid.rows; r++)
          for (var c = 0; c < grid.cols; c++)
            if (indexAt(c, r) == null) (c, r),
      ];

  bool _fits(Block b, {int? except}) {
    if (!grid.contains(b)) return false;
    for (var i = 0; i < blocks.length; i++) {
      if (i != except && blocks[i].overlaps(b)) return false;
    }
    return true;
  }

  Composition _with(int i, Block b) => Composition(grid, [...blocks]..[i] = b);
  Composition? _ifFits(int i, Block b) => b.wellFormed && _fits(b, except: i) ? _with(i, b) : null;

  /// Solta o bloco [i] em outra célula. Área livre: move. Ocupada por um só bloco que cabe na
  /// origem: os dois trocam. Qualquer outro caso: `null`, e o bloco volta para onde estava.
  Composition? move(int i, int col, int row) {
    final from = blocks[i];
    final to = from.copyWith(col: col, row: row);
    if (!grid.contains(to)) return null;
    final hit = [
      for (var j = 0; j < blocks.length; j++)
        if (j != i && blocks[j].overlaps(to)) j,
    ];
    if (hit.isEmpty) return _with(i, to);
    if (hit.length > 1) return null;
    final other = blocks[hit.single].copyWith(col: from.col, row: from.row);
    final swapped = _with(i, to)._with(hit.single, other);
    return swapped.isValid ? swapped : null;
  }

  /// Anda na direção dada até o primeiro lugar permitido. Numa grade cheia, um passo só quase
  /// nunca serve: um bloco de duas colunas precisa andar duas para trocar com o vizinho.
  Composition? nudge(int i, int dx, int dy) {
    final b = blocks[i];
    for (var k = 1; k <= max(grid.cols, grid.rows); k++) {
      final next = move(i, b.col + dx * k, b.row + dy * k);
      if (next != null) return next;
    }
    return null;
  }

  /// O canto de cima à esquerda fica parado.
  Composition? resize(int i, int cols, int rows) => _ifFits(i, blocks[i].copyWith(cols: cols, rows: rows));

  Composition remove(int i) => Composition(grid, [...blocks]..removeAt(i));

  /// Põe um bloco do tamanho mínimo do formato cobrindo a célula pedida ou, sem ela, no primeiro
  /// lugar livre.
  Composition? add(String metricId, BlockFormat format, {(int col, int row)? at}) {
    final b = Block(metricId, format, 0, 0, format.minCols, format.minRows);
    if (!b.wellFormed) return null;
    final spot = at == null ? firstFit(b) : _around(b, at.$1, at.$2, 1, 1);
    return spot == null ? null : Composition(grid, [...blocks, spot]);
  }

  /// Mantém o formato se a nova métrica o aceitar; senão passa a número.
  Composition? withMetric(int i, String metricId) {
    final m = metricById(metricId);
    if (m == null) return null;
    final b = blocks[i];
    return _with(i, b.copyWith(metricId: metricId, format: b.format.accepts(m) ? b.format : BlockFormat.number));
  }

  /// Se o bloco for pequeno para o formato, cresce para onde houver espaço; sem espaço, `null`.
  Composition? withFormat(int i, BlockFormat format) {
    final b = blocks[i];
    final grown = b.copyWith(format: format, cols: max(b.cols, format.minCols), rows: max(b.rows, format.minRows));
    if (!grown.wellFormed) return null;
    final spot = _around(grown, b.col, b.row, b.cols, b.rows, except: i);
    return spot == null ? null : _with(i, spot);
  }

  /// Um lugar para [b] que cubra a área dada, preferindo manter o canto dela.
  Block? _around(Block b, int col, int row, int cols, int rows, {int? except}) {
    for (var r = row; r >= row + rows - b.rows; r--) {
      for (var c = col; c >= col + cols - b.cols; c--) {
        final spot = b.copyWith(col: c, row: r);
        if (_fits(spot, except: except)) return spot;
      }
    }
    return null;
  }

  /// Primeiro lugar livre em ordem de leitura.
  Block? firstFit(Block b) {
    for (var r = 0; r <= grid.rows - b.rows; r++) {
      for (var c = 0; c <= grid.cols - b.cols; c++) {
        final spot = b.copyWith(col: c, row: r);
        if (_fits(spot)) return spot;
      }
    }
    return null;
  }

  /// A mesma composição na outra orientação: em ordem de leitura, cada bloco no primeiro lugar
  /// livre. Se não couber, encolhe até o mínimo do formato, do último para o primeiro; se ainda
  /// assim não couber, o bloco que sobrar fica de fora.
  Composition packedInto(PanelGrid target) {
    final order = inReadingOrder;
    var (packed, left) = _pack(target, order);
    for (var i = order.length - 1; i >= 0 && left > 0; i--) {
      final f = order[i].format;
      order[i] = order[i].copyWith(cols: f.minCols, rows: f.minRows);
      (packed, left) = _pack(target, order);
    }
    return packed;
  }

  static (Composition, int left) _pack(PanelGrid target, List<Block> order) {
    var out = Composition(target, const []);
    var left = 0;
    for (final b in order) {
      final spot = out.firstFit(b);
      if (spot == null) {
        left++;
      } else {
        out = Composition(target, [...out.blocks, spot]);
      }
    }
    return (out, left);
  }

  @override
  bool operator ==(Object other) =>
      other is Composition && other.grid == grid && listEquals(other.blocks, blocks);

  @override
  int get hashCode => Object.hash(grid, Object.hashAll(blocks));

  @override
  String toString() => '${grid.name}$blocks';
}

/// O que o editor abre para quem nunca personalizou: o mesmo conteúdo da página Dirigir de fábrica.
final initialComposition = Composition(PanelGrid.portrait, const [
  Block('speed', BlockFormat.speedo, 0, 0, 4, 4),
  Block('consumption', BlockFormat.number, 0, 4, 2, 1),
  Block('avgKmPerL', BlockFormat.number, 2, 4, 2, 1),
  Block('coolant', BlockFormat.bar, 0, 5, 2, 1),
  Block('battery', BlockFormat.number, 2, 5, 2, 1),
  Block('load', BlockFormat.bar, 0, 6, 2, 1),
  Block('throttle', BlockFormat.bar, 2, 6, 2, 1),
  Block('tripDistance', BlockFormat.number, 0, 7, 1, 1),
  Block('tripFuel', BlockFormat.number, 1, 7, 1, 1),
  Block('fuelLph', BlockFormat.number, 2, 7, 1, 1),
  Block('maxSpeed', BlockFormat.number, 3, 7, 1, 1),
]);
