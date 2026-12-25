import 'package:flutter/material.dart';

import '../../app/layout_prefs.dart';
import '../../app/vehicle_controller.dart';
import '../../l10n/strings.dart';
import '../../layout/block.dart';
import '../../layout/composition.dart';
import '../../layout/panel_draft.dart';
import '../../layout/panel_layout.dart';
import '../../metrics/pages.dart';
import '../../obd/agenda.dart';
import '../theme.dart';
import '../widgets/alert_overlay.dart';
import '../widgets/block_sheet.dart';
import '../widgets/metric_block.dart';
import '../widgets/one_line.dart';
import '../widgets/screen_scale.dart';
import 'metric_picker_page.dart';
import 'panel_page.dart';

/// Onde a pessoa monta a página Dirigir. Os blocos mostram os valores de agora.
class EditorPage extends StatefulWidget {
  const EditorPage({super.key, required this.controller});
  final VehicleController controller;

  static Future<void> open(BuildContext context, VehicleController controller) async {
    if (controller.editingLocked) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(tr.editStopped)));
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EditorPage(controller: controller)));
  }

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final PanelDraft _draft = PanelDraft(painelLayout.value);
  late bool _locked = _c.editingLocked;
  PanelGrid? _grid;
  int? _selected;

  VehicleController get _c => widget.controller;

  /// Acima disto, com o adaptador lendo um dado por vez, o painel fica visivelmente lento.
  static const _manyLiveReads = 10;

  @override
  void initState() {
    super.initState();
    _draft.addListener(_onDraft);
    _c.addListener(_onController);
  }

  @override
  void dispose() {
    _c.removeListener(_onController);
    _c.draft = null;
    _draft.dispose();
    super.dispose();
  }

  void _onDraft() {
    _c.draft = _draft.composition.blocks;
    setState(() {});
  }

  void _onController() {
    if (_c.editingLocked == _locked) return;
    setState(() => _locked = !_locked);
    if (_locked) _closeSheets();
  }

  /// Fecha a folha, a lista ou a pergunta que estiver por cima do editor.
  void _closeSheets() {
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) Navigator.of(context).popUntil((r) => r == route);
  }

  /// Girou a tela: é outra composição, e a folha aberta falava de um bloco da anterior.
  void _useGrid(PanelGrid grid) {
    if (grid == _grid) return;
    final turned = _grid != null;
    _grid = _draft.grid = grid;
    _c.draft = _draft.composition.blocks;
    if (turned) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _closeSheets();
      });
    }
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<bool> _ask(String title, String body, String yes) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Palette.panel,
          scrollable: true,
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr.cancel)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
          ],
        ),
      ) ??
      false;

  Future<void> _edit(int index) async {
    setState(() => _selected = index);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Palette.panel,
      barrierColor: Colors.black26, // o painel continua visível por trás
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => BlockSheet(draft: _draft, index: index, controller: _c),
    );
    if (mounted) setState(() => _selected = null);
  }

  Future<void> _add([(int, int)? at]) async {
    if (_draft.composition.emptyCells.isEmpty) return _say(tr.noRoom);
    final id = await MetricPickerPage.open(context, _c);
    if (id == null || !mounted) return;
    if (_draft.apply(_draft.composition.add(id, BlockFormat.number, at: at))) {
      await _edit(_draft.composition.blocks.length - 1); // já abre para escolher o formato
    }
  }

  Future<void> _done() async {
    if (_draft.composition.isEmpty) return _say(tr.panelEmpty);
    if (_draft.isDirty) {
      final live = pidsFor([for (final b in _draft.composition.blocks) b.metricId], _c.supportedPids)
          .difference(slowReads);
      if (live.length > _manyLiveReads) _say(tr.panelSlow);
      await LayoutPrefs.save(_draft.layout);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _restore() async {
    if (!await _ask(tr.restoreTitle, tr.restoreBody, tr.restore)) return;
    await LayoutPrefs.save(null);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _leave() async {
    if (await _ask(tr.discardTitle, tr.discardBody, tr.discard) && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_draft.isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          // a mesma escala do painel: o que se vê aqui é o que vai ficar
          child: ScreenScale(
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Builder(
                builder: (context) {
                  final size = MediaQuery.sizeOf(context);
                  return Column(
                    children: [
                      _bar(),
                      Expanded(child: _body()),
                      // no lugar das abas do painel, para a grade ter a mesma altura
                      if (size.width <= size.height)
                        Container(
                          height: 40,
                          color: Palette.panel,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          alignment: Alignment.center,
                          child: OneLine(tr.editHint, style: TextStyle(color: Palette.muted, fontSize: 13)),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar() {
    Widget button(IconData icon, String name, VoidCallback? onPressed) => IconButton(
          onPressed: onPressed,
          tooltip: name,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          icon: Icon(icon, size: 22),
        );
    return Container(
      height: 44,
      color: Palette.panel,
      child: Row(
        children: [
          button(Icons.arrow_back, MaterialLocalizations.of(context).backButtonTooltip,
              () => Navigator.of(context).maybePop()),
          Expanded(
            child: OneLine(
              tr.editPanel,
              style: TextStyle(color: Palette.txt, fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          button(Icons.restart_alt, tr.restore,
              _locked || (painelLayout.value == null && !_draft.isDirty) ? null : _restore),
          button(Icons.add, tr.addBlock, _locked ? null : _add),
          TextButton(onPressed: _locked ? null : _done, child: Text(tr.done)),
        ],
      ),
    );
  }

  Widget _body() {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: LayoutBuilder(
            builder: (context, box) {
              final grid = PanelPage.gridFor(box.biggest);
              _useGrid(grid);
              return ListenableBuilder(
                listenable: _c,
                builder: (context, _) => _cells(CellGeometry(box.biggest, grid)),
              );
            },
          ),
        ),
        if (_locked)
          Positioned.fill(
            child: ColoredBox(
              color: Palette.bg.withValues(alpha: 0.85),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    tr.editStopped,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Palette.txt, fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ListenableBuilder(
          listenable: _c,
          builder: (context, _) {
            final alert = _c.alert;
            if (alert == null) return const SizedBox.shrink();
            return Positioned.fill(child: AlertOverlay(alert: alert, onDismiss: _c.dismissAlert));
          },
        ),
      ],
    );
  }

  Widget _cells(CellGeometry cells) {
    final c = _draft.composition;
    final radius = BorderRadius.circular(painelTheme.value.radius);
    return Stack(
      children: [
        for (final (col, row) in c.emptyCells)
          Positioned.fromRect(
            rect: cells.rectAt(col, row, 1, 1),
            child: Semantics(
              button: true,
              label: '${tr.addBlock}: ${col + 1}, ${row + 1}',
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: ValueKey('vazia $col,$row'),
                  borderRadius: radius,
                  onTap: () => _add((col, row)),
                  child: DecoratedBox(
                    decoration: BoxDecoration(border: Border.all(color: Palette.line), borderRadius: radius),
                    child: Icon(Icons.add, color: Palette.muted, size: 18),
                  ),
                ),
              ),
            ),
          ),
        for (final (i, b) in c.blocks.indexed)
          Positioned.fromRect(
            rect: cells.rectOf(b),
            child: MergeSemantics(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MetricBlock(metric: b.metric!, format: b.format, controller: _c),
                  Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      key: ValueKey('bloco $i'),
                      borderRadius: radius,
                      onTap: () => _edit(i),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          border: Border.all(
                            color: i == _selected ? Palette.accent : Palette.muted.withValues(alpha: 0.5),
                            width: i == _selected ? 2.5 : 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
