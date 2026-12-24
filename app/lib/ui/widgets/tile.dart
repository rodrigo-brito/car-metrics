import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../format.dart';
import '../theme.dart';
import 'bars.dart';
import 'one_line.dart';

/// Card de valor da página "dirigir": filete colorido à esquerda, rótulo, valor + unidade
/// e barra opcional embaixo.
class ValueTile extends StatelessWidget {
  const ValueTile({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.accent,
    this.barPct,
    this.height = 88,
  });

  /// null = ocupa a altura que o pai der (layout em paisagem).

  final String label;
  final String value;
  final String unit;
  final Color accent;
  final double? barPct;

  /// Cópia com outra altura (null = a do pai).
  ValueTile withHeight(double? h) => ValueTile(
        label: label,
        value: value,
        unit: unit,
        accent: accent,
        barPct: barPct,
        height: h,
      );
  final double? height;

  @override
  Widget build(BuildContext context) {
    // com altura livre (paisagem) o número cresce com o card, para aproveitar a tela
    if (height == null) {
      return LayoutBuilder(
        builder: (context, box) => _card(box.hasBoundedHeight ? box.maxHeight : 88),
      );
    }
    return _card(height!);
  }

  Widget _card(double h) {
    final big = (h * 0.4).clamp(26.0, 72.0);
    final small = (h * 0.15).clamp(13.0, 20.0);
    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Palette.panel,
        borderRadius: BorderRadius.circular(painelTheme.value.radius),
      ),
      // filete ao lado no clássico, em cima nos esportivos
      child: Flex(
        direction: painelTheme.value.isClassic ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(width: 4, height: 3, color: accent),
          Expanded(
            // card muito baixo (janela pequena, fonte grande): reduz o conteúdo em vez de estourar
            child: MinHeightFit(
              minHeight: 72,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OneLine(label, style: TextStyle(color: Palette.muted, fontSize: small)),
                    // o número ocupa o meio do card e encolhe se faltar largura ou altura
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              value,
                              style: TextStyle(
                                color: Palette.txt,
                                fontSize: big,
                                fontStyle: painelTheme.value.numberStyle,
                                fontWeight: FontWeight.w700,
                                height: 1,
                              ),
                            ),
                            SizedBox(width: small * 0.3),
                            Text(
                              unit,
                              style: TextStyle(
                                color: Palette.muted,
                                fontSize: small,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (barPct != null) ...[
                      const SizedBox(height: 6),
                      HBar(
                        pct: barPct,
                        color: accent,
                        height: (h * 0.05).clamp(5.0, 8.0),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card largo com carga e borboleta, cada um com rótulo, valor e barra na largura toda.
class LoadCard extends StatelessWidget {
  const LoadCard({super.key, required this.loadPct, required this.throttlePct});
  final double? loadPct;
  final double? throttlePct;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Palette.panel,
        borderRadius: BorderRadius.circular(painelTheme.value.radius),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (painelTheme.value.isClassic) Container(width: 4, color: Palette.line),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  children: [
                    _row(tr.load, loadPct, Palette.accent),
                    const SizedBox(height: 8),
                    _row(tr.throttle, throttlePct, Palette.ok),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, double? p, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: OneLine(label, style: TextStyle(color: Palette.muted, fontSize: 13))),
            const SizedBox(width: 8),
            Text('${fmt(p, 0)}%', maxLines: 1, style: TextStyle(color: Palette.txt, fontSize: 14)),
          ],
        ),
        const SizedBox(height: 4),
        HBar(pct: p, color: color),
      ],
    );
  }
}
