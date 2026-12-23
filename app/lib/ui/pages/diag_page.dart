import 'package:flutter/material.dart';

import '../../app/vehicle_controller.dart';
import '../../data/vehicle_data.dart';
import '../../l10n/strings.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/bars.dart';
import '../widgets/one_line.dart';
import '../widgets/two_column.dart';

/// Página 3, diagnóstico: luz de injeção, falhas, códigos (modo 03), apagar com
/// confirmação (modo 04), VIN, norma, protocolo, sinal e erro.
class DiagPage extends StatelessWidget {
  const DiagPage({super.key, required this.controller});
  final VehicleController controller;

  @override
  Widget build(BuildContext context) {
    final d = controller.data;
    final src = controller.source;
    final rssi = src?.signalDbm ?? 0;
    final err = src?.lastError ?? '';
    final dist = d.distMilKm ?? 0;

    return TwoColumnList(
      left: [
        InfoLine(tr.milLabel, d.milOn ? tr.milOn : tr.milOff, color: d.milOn ? Palette.bad : Palette.ok),
        InfoLine(
          tr.faults,
          '${d.dtcCount}${dist > 0 ? '   ${fmt(dist, 0)} ${tr.kmWithMil}' : ''}',
          color: d.dtcCount > 0 ? Palette.warn : Palette.txt,
        ),
        if (!d.dtcsRead)
          InfoLine(tr.codes, tr.reading, color: Palette.muted)
        else if (d.dtcs.isEmpty)
          InfoLine(tr.codes, tr.none, color: Palette.ok)
        else
          _DtcChips(codes: d.dtcs),
      ],
      right: [
        const Divider(color: Palette.line),
        InfoLine(tr.vehicle, d.vin.isEmpty ? '--' : d.vin),
        InfoLine(tr.standard, d.obdStd.isEmpty ? '--' : d.obdStd),
        InfoLine(tr.protocol, src == null || src.protocol.isEmpty ? '--' : src.protocol),
        InfoLine(tr.source, src == null ? obdStateName(ObdState.idle) : '${src.name}  ${obdStateName(src.state)}'),
        InfoLine(
          tr.signal,
          rssi == 0 ? '--' : '$rssi dBm',
          color: rssi == 0
              ? Palette.muted
              : rssi > -75
                  ? Palette.ok
                  : rssi > -85
                      ? Palette.warn
                      : Palette.bad,
        ),
        if (controller.drops > 0)
          InfoLine(
            tr.drops,
            '${controller.drops}${controller.lastDrop.isEmpty ? '' : '   ${controller.lastDrop}'}',
            color: Palette.warn,
            wrap: true,
          ),
        InfoLine(tr.stError, err.isEmpty ? '-' : err, color: err.isEmpty ? Palette.txt : Palette.bad, wrap: true),
      ],
      tail: [
        const SizedBox(height: 16),
        // lado a lado se houver largura; senão um embaixo do outro, com o texto inteiro
        LayoutBuilder(
          builder: (context, box) {
            final reread = OutlinedButton.icon(
              onPressed: src == null ? null : controller.requestDtcs,
              icon: const Icon(Icons.refresh),
              label: OneLine(tr.rereadCodes),
            );
            final clear = FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Palette.bad, foregroundColor: Colors.black),
              onPressed: src == null ? null : () => _confirmClear(context),
              icon: const Icon(Icons.delete_forever),
              label: OneLine(tr.clearFaults),
            );
            if (box.maxWidth < 300) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [reread, const SizedBox(height: 8), clear],
              );
            }
            return Row(
              children: [Expanded(child: reread), const SizedBox(width: 8), Expanded(child: clear)],
            );
          },
        ),
        const SizedBox(height: 8),
        Text(
          tr.clearHint,
          style: const TextStyle(color: Palette.muted, fontSize: 12),
        ),
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Palette.panel,
        title: Text(tr.clearTitle),
        content: Text(tr.clearBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Palette.bad, foregroundColor: Colors.black),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr.clear),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final done = await controller.clearDtcs();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(done ? tr.cleared : tr.clearFailed)),
    );
  }
}

class _DtcChips extends StatelessWidget {
  const _DtcChips({required this.codes});
  final List<String> codes;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 108, child: OneLine(tr.codes, style: const TextStyle(color: Palette.muted, fontSize: 14))),
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in codes)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      border: Border.all(color: Palette.bad),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      c,
                      style: const TextStyle(color: Palette.bad, fontWeight: FontWeight.w700, fontFamily: 'monospace'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
