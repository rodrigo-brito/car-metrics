import 'package:flutter/material.dart';

import '../../app/vehicle_controller.dart';
import '../../data/vehicle_data.dart';
import '../../l10n/strings.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/bars.dart';
import '../widgets/o2_sparkline.dart';
import '../widgets/two_column.dart';

/// Página 2, motor: carga e borboleta, MAP, admissão, avanço, malha, trims e sondas lambda.
class EnginePage extends StatelessWidget {
  const EnginePage({super.key, required this.controller});
  final VehicleController controller;

  @override
  Widget build(BuildContext context) {
    final d = controller.data;
    final o2s2 = d.o2s2V;
    return TwoColumnList(
      left: [
        BarRow(label: tr.load, pct: d.loadPct, color: Palette.accent, text: '${fmt(d.loadPct, 0)}%'),
        BarRow(label: tr.throttle, pct: d.throttlePct, color: Palette.ok, text: '${fmt(d.throttlePct, 0)}%'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: KeyValue('MAP', '${fmt(d.mapKpa, 0)} kPa')),
            Expanded(child: KeyValue(tr.intake, '${fmt(d.intakeC, 0)} °C')),
          ],
        ),
        Row(
          children: [
            Expanded(child: KeyValue(tr.timing, '${fmt(d.timingDeg, 0)}°')),
            Expanded(
              child: KeyValue(
                tr.loop,
                fuelSystemName(d.fuelSystem),
                color: d.fuelSystem == 2
                    ? Palette.ok
                    : d.fuelSystem >= 8
                        ? Palette.bad
                        : Palette.warn,
              ),
            ),
          ],
        ),
      ],
      right: [
        const Divider(color: Palette.line),
        Row(
          children: [
            Expanded(child: KeyValue(tr.o2s1, '${fmt(d.o2s1V, 2)} V')),
            Expanded(
              child: KeyValue(
                tr.o2s2,
                '${fmt(o2s2, 2)} V',
                color: o2s2 == null
                    ? Palette.muted
                    : (o2s2 > 0.3 && o2s2 < 0.8)
                        ? Palette.ok
                        : Palette.warn,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        O2Sparkline(history: controller.o2History, index: controller.o2Index),
        const Divider(color: Palette.line),
        TrimRow(label: tr.trimShort, pct: d.stftPct),
        TrimRow(label: tr.trimLong, pct: d.ltftPct),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            tr.flexHint,
            style: const TextStyle(color: Palette.muted, fontSize: 12),
          ),
        ),
      ],
    );
  }
}
