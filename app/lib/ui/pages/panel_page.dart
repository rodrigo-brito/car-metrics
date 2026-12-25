import 'package:flutter/material.dart';

import '../../app/vehicle_controller.dart';
import '../../layout/block.dart';
import '../../layout/composition.dart';
import '../../layout/panel_layout.dart';
import '../widgets/metric_block.dart';

/// A página Dirigir montada pela pessoa: a grade ocupa a tela toda, sem rolagem.
class PanelPage extends StatelessWidget {
  const PanelPage({super.key, required this.controller, required this.layout});
  final VehicleController controller;
  final PanelLayout layout;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: LayoutBuilder(
        builder: (context, box) {
          final grid = gridFor(box.biggest);
          controller.driveGrid = grid;
          final cells = CellGeometry(box.biggest, grid);
          return Stack(
            children: [
              for (final b in layout.forGrid(grid).blocks)
                Positioned.fromRect(
                  rect: cells.rectOf(b),
                  child: MetricBlock(metric: b.metric!, format: b.format, controller: controller),
                ),
            ],
          );
        },
      ),
    );
  }

  /// O mesmo corte da página de fábrica: quase quadrado ainda conta como em pé.
  static PanelGrid gridFor(Size size) =>
      size.width > size.height * 1.05 ? PanelGrid.landscape : PanelGrid.portrait;
}

/// Onde cada célula cai numa área de tamanho [size].
class CellGeometry {
  CellGeometry(Size size, PanelGrid grid)
      : _stepX = (size.width + gap) / grid.cols,
        _stepY = (size.height + gap) / grid.rows;

  static const double gap = 6;
  final double _stepX;
  final double _stepY;

  /// Quantas células inteiras cabem num arrasto de [d], arredondando para a mais próxima.
  (int, int) cellsIn(Offset d) => ((d.dx / _stepX).round(), (d.dy / _stepY).round());

  Rect rectOf(Block b) => rectAt(b.col, b.row, b.cols, b.rows);

  Rect rectAt(int col, int row, int cols, int rows) =>
      Rect.fromLTWH(col * _stepX, row * _stepY, cols * _stepX - gap, rows * _stepY - gap);
}
