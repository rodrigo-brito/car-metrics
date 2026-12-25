import 'package:flutter/material.dart';

import '../../app/vehicle_controller.dart';
import '../../data/vehicle_data.dart';
import '../../l10n/strings.dart';
import '../format.dart';
import '../pages/theme_page.dart';
import '../theme.dart';

/// Barra de status do topo, comum às três páginas: ponto de estado, nome da página,
/// fonte/estado, selo INJEÇÃO quando a luz está acesa e tempo de viagem.
class StatusBar extends StatelessWidget {
  const StatusBar({super.key, required this.controller, required this.pageName, this.onDisconnect, this.onEdit});
  final VehicleController controller;

  /// Vazio em paisagem, onde a aba ativa já mostra o nome da página.
  final String pageName;
  final VoidCallback? onDisconnect;

  /// Só na página que se pode montar.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final st = controller.state;
    final src = controller.source;
    final blink = controller.blink;
    var dot = st == ObdState.connected
        ? Palette.ok
        : st == ObdState.mock
            ? Palette.accent
            : st == ObdState.error
                ? Palette.bad
                : Palette.warn;
    if (controller.reconnecting) dot = Palette.warn;
    final transient = controller.reconnecting ||
        st == ObdState.connecting ||
        st == ObdState.initializing ||
        st == ObdState.waitingEcu;
    if (transient && blink) dot = Palette.panel;
    final stateText = controller.reconnecting
        ? tr.stReconnecting
        : st == ObdState.connected && src != null
            ? src.name
            : obdStateName(st);

    return Container(
      height: 44,
      color: Palette.panel,
      padding: const EdgeInsets.only(left: 12, right: 6),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          // nome da página e fonte num texto só: em telas estreitas as reticências
          // cortam primeiro o estado, nunca o nome da página
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: pageName,
                    style: TextStyle(color: Palette.txt, fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  TextSpan(
                    text: pageName.isEmpty ? stateText : '   $stateText',
                    style: TextStyle(color: Palette.muted, fontSize: 14),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // selo e tempo encolhem juntos se a barra ficar estreita (paisagem, com as abas ao lado)
          // sem o nome da página (paisagem), selo e tempo têm prioridade sobre o estado
          Flexible(
            flex: pageName.isEmpty ? 4 : 1,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  if (controller.data.milOn)
                    Container(
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: blink ? Palette.warn : Palette.bad,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        tr.milBadge,
                        style: const TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  Text(
                    fmtDuration(controller.tripElapsedMs),
                    style: TextStyle(color: Palette.muted, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
          if (onEdit != null)
            IconButton(
              onPressed: onEdit,
              tooltip: tr.editPanel,
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 36, height: 36),
              icon: Icon(Icons.edit_outlined, color: Palette.muted, size: 20),
            ),
          IconButton(
            onPressed: () => ThemePage.open(context),
            tooltip: tr.themeTitle,
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            icon: Icon(Icons.palette_outlined, color: Palette.muted, size: 20),
          ),
          if (onDisconnect != null)
            IconButton(
              onPressed: onDisconnect,
              tooltip: tr.disconnect,
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 36, height: 36),
              icon: Icon(Icons.power_settings_new, color: Palette.muted, size: 20),
            ),
        ],
      ),
    );
  }
}
