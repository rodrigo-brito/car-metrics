import 'package:flutter/material.dart';

import '../../app/vehicle_controller.dart';
import '../../l10n/strings.dart';
import '../../layout/block.dart';
import '../../layout/composition.dart';
import '../../layout/panel_draft.dart';
import '../pages/metric_picker_page.dart';
import '../theme.dart';
import 'metric_block.dart';

/// Tudo o que se pode fazer com um bloco sem arrastar: é também o caminho de quem usa leitor
/// de tela. O que não é permitido fica desabilitado.
class BlockSheet extends StatelessWidget {
  const BlockSheet({super.key, required this.draft, required this.index, required this.controller});
  final PanelDraft draft;
  final int index;
  final VehicleController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([draft, controller]),
      builder: (context, _) {
        final c = draft.composition;
        if (index >= c.blocks.length) return const SizedBox.shrink(); // acabou de ser removido
        final b = c.blocks[index];
        final m = b.metric!;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    // a folha pode cobrir o bloco: a miniatura mostra o que está mudando
                    ExcludeSemantics(
                      child: SizedBox(
                        width: 140,
                        height: 92,
                        child: FittedBox(
                          child: SizedBox(
                            width: 92.0 * b.cols,
                            height: 78.0 * b.rows,
                            child: MetricBlock(metric: m, format: b.format, controller: controller),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.full,
                            style: TextStyle(color: Palette.txt, fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(padding: EdgeInsets.zero),
                            onPressed: () => _changeMetric(context),
                            child: Text(tr.changeMetric),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final f in BlockFormat.values)
                      if (f.accepts(m))
                        ChoiceChip(
                          label: Text(formatName(f)),
                          selected: f == b.format,
                          onSelected: f == b.format || c.withFormat(index, f) != null
                              ? (_) => draft.apply(c.withFormat(index, f))
                              : null,
                        ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 20,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _Stepper(
                      label: tr.blockWidth,
                      value: b.cols,
                      less: _action(c.resize(index, b.cols - 1, b.rows)),
                      more: _action(c.resize(index, b.cols + 1, b.rows)),
                    ),
                    _Stepper(
                      label: tr.blockHeight,
                      value: b.rows,
                      less: _action(c.resize(index, b.cols, b.rows - 1)),
                      more: _action(c.resize(index, b.cols, b.rows + 1)),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final (icon, name, dx, dy) in [
                          (Icons.arrow_back, tr.moveLeft, -1, 0),
                          (Icons.arrow_forward, tr.moveRight, 1, 0),
                          (Icons.arrow_upward, tr.moveUp, 0, -1),
                          (Icons.arrow_downward, tr.moveDown, 0, 1),
                        ])
                          IconButton(icon: Icon(icon), tooltip: name, onPressed: _action(c.nudge(index, dx, dy))),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        draft.apply(c.remove(index));
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: Text(tr.removeBlock),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  VoidCallback? _action(Composition? next) => next == null ? null : () => draft.apply(next);

  Future<void> _changeMetric(BuildContext context) async {
    final id = await MetricPickerPage.open(context, controller, current: draft.composition.blocks[index].metricId);
    if (id == null || !context.mounted) return;
    draft.apply(draft.composition.withMetric(index, id));
  }
}

String formatName(BlockFormat f) => switch (f) {
      BlockFormat.number => tr.formatNumber,
      BlockFormat.bar => tr.formatBar,
      BlockFormat.arc => tr.formatArc,
      BlockFormat.needle => tr.formatNeedle,
      BlockFormat.graph => tr.formatGraph,
      BlockFormat.speedo => tr.formatSpeedo,
    };

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.value, required this.less, required this.more});
  final String label;
  final int value;
  final VoidCallback? less;
  final VoidCallback? more;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text('$label: $value', style: TextStyle(color: Palette.txt, fontSize: 15))),
          IconButton(icon: const Icon(Icons.remove), tooltip: '$label −', onPressed: less),
          IconButton(icon: const Icon(Icons.add), tooltip: '$label +', onPressed: more),
        ],
      );
}
