import '../metrics/catalog.dart';
import '../metrics/metric.dart';

/// Como um bloco desenha a métrica. O nome é gravado nas preferências: nunca muda.
enum BlockFormat {
  number(1, 1),
  bar(2, 1),
  arc(2, 2),
  needle(2, 2),
  graph(2, 1),
  speedo(3, 3);

  const BlockFormat(this.minCols, this.minRows);

  /// Tamanho mínimo legível, em células.
  final int minCols;
  final int minRows;

  bool accepts(Metric m) => switch (this) {
        number => true,
        speedo => m.id == 'speed',
        _ => !m.isText,
      };

  static BlockFormat? byName(String name) => values.asNameMap()[name];
}

/// Uma métrica na grade: o que mostrar, como, onde e em que tamanho (em células).
class Block {
  const Block(this.metricId, this.format, this.col, this.row, this.cols, this.rows);

  /// O maior bloco cabe nas duas orientações.
  static const maxSpan = 4;

  final String metricId;
  final BlockFormat format;
  final int col;
  final int row;
  final int cols;
  final int rows;

  Metric? get metric => metricById(metricId);

  int get right => col + cols;
  int get bottom => row + rows;

  bool overlaps(Block o) => col < o.right && o.col < right && row < o.bottom && o.row < bottom;

  bool covers(int c, int r) => c >= col && c < right && r >= row && r < bottom;

  /// Métrica conhecida, formato aceito e tamanho permitido. A posição quem julga é a grade.
  bool get wellFormed {
    final m = metric;
    return m != null &&
        format.accepts(m) &&
        cols >= format.minCols &&
        rows >= format.minRows &&
        cols <= maxSpan &&
        rows <= maxSpan;
  }

  Block copyWith({String? metricId, BlockFormat? format, int? col, int? row, int? cols, int? rows}) => Block(
        metricId ?? this.metricId,
        format ?? this.format,
        col ?? this.col,
        row ?? this.row,
        cols ?? this.cols,
        rows ?? this.rows,
      );

  Map<String, Object> toJson() =>
      {'m': metricId, 'f': format.name, 'c': col, 'r': row, 'w': cols, 'h': rows};

  /// `null` = algo que esta versão do app não conhece ou não aceita.
  static Block? fromJson(Object? json) {
    if (json case {'m': final String m, 'f': final String f, 'c': final int c, 'r': final int r, 'w': final int w, 'h': final int h}) {
      final format = BlockFormat.byName(f);
      if (format == null) return null;
      final b = Block(m, format, c, r, w, h);
      return b.wellFormed ? b : null;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is Block &&
      other.metricId == metricId &&
      other.format == format &&
      other.col == col &&
      other.row == row &&
      other.cols == cols &&
      other.rows == rows;

  @override
  int get hashCode => Object.hash(metricId, format, col, row, cols, rows);

  @override
  String toString() => '$metricId/${format.name}@$col,$row ${cols}x$rows';
}
