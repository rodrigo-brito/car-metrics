import 'package:flutter/material.dart';

import '../../app/vehicle_controller.dart';
import '../../l10n/strings.dart';
import '../../metrics/catalog.dart';
import '../../metrics/metric.dart';
import '../theme.dart';
import '../widgets/alert_overlay.dart';

/// Lista de métricas por grupo, com busca e o valor de agora. Devolve o `id` escolhido.
class MetricPickerPage extends StatefulWidget {
  const MetricPickerPage({super.key, required this.controller, this.current});
  final VehicleController controller;

  /// Métrica já no bloco, para marcar na lista.
  final String? current;

  static Future<String?> open(BuildContext context, VehicleController controller, {String? current}) =>
      Navigator.of(context).push(MaterialPageRoute<String>(
        builder: (_) => MetricPickerPage(controller: controller, current: current),
      ));

  @override
  State<MetricPickerPage> createState() => _MetricPickerPageState();
}

class _MetricPickerPageState extends State<MetricPickerPage> {
  String _query = '';

  @override
  void initState() {
    super.initState();
    widget.controller.browsing = true; // lê todas, para a lista mostrar os valores
  }

  @override
  void dispose() {
    widget.controller.browsing = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    // a lista cobre o painel, e cada alerta só dispara uma vez
    return Stack(
      children: [
        _list(c),
        ListenableBuilder(
          listenable: c,
          builder: (context, _) => switch (c.alert) {
            final alert? => Positioned.fill(
                child: Material(child: AlertOverlay(alert: alert, onDismiss: c.dismissAlert)),
              ),
            null => const SizedBox.shrink(),
          },
        ),
      ],
    );
  }

  Widget _list(VehicleController c) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.panel,
        title: TextField(
          onChanged: (v) => setState(() => _query = plain(v.trim())),
          textInputAction: TextInputAction.search,
          style: TextStyle(color: Palette.txt, fontSize: 18),
          decoration: InputDecoration(
            hintText: tr.searchMetric,
            hintStyle: TextStyle(color: Palette.muted),
            icon: Icon(Icons.search, color: Palette.muted),
            border: InputBorder.none,
          ),
        ),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) {
            final supported = c.supportedPids;
            bool matches(Metric m) => _query.isEmpty || plain('${m.full} ${m.short} ${m.group.label}').contains(_query);
            final found = metricCatalog.where(matches).toList();
            final missing = found.where((m) => !m.availableWith(supported)).toList();
            final rows = <Widget>[
              for (final g in MetricGroup.values)
                if (found.where((m) => m.group == g && m.availableWith(supported)).toList() case final list
                    when list.isNotEmpty) ...[
                  _Header(g.label),
                  for (final m in list) _row(context, m, enabled: true),
                ],
              if (missing.isNotEmpty) ...[
                _Header(tr.notReported),
                for (final m in missing) _row(context, m, enabled: false),
              ],
              if (found.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(tr.nothingFound, style: TextStyle(color: Palette.muted, fontSize: 16)),
                ),
            ];
            return ListView.builder(itemCount: rows.length, itemBuilder: (_, i) => rows[i]);
          },
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Metric m, {required bool enabled}) {
    final c = widget.controller;
    final r = m.read(c.data, c.trip, elapsedMs: c.tripElapsedMs);
    return ListTile(
      key: ValueKey(m.id),
      enabled: enabled,
      selected: m.id == widget.current,
      selectedColor: Palette.accent,
      title: Text(m.full),
      trailing: enabled
          ? ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: Text(
                '${r.text} ${r.unit}'.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Palette.muted, fontSize: 15),
              ),
            )
          : null,
      onTap: () => Navigator.of(context).pop(m.id),
    );
  }
}

/// Minúsculas e sem acento, para "pressao" achar "Pressão".
@visibleForTesting
String plain(String s) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const to = 'aaaaaeeeeiiiiooooouuuucn';
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString();
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
        child: Semantics(
          header: true,
          child: Text(text, style: TextStyle(color: Palette.accent, fontSize: 14, fontWeight: FontWeight.w700)),
        ),
      );
}
