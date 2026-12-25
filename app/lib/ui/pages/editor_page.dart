import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

/// Um bloco na mão da pessoa: [by] é quanto o dedo andou, já na escala da grade.
class _Drag {
  _Drag(this.index, {required this.resizing});
  final int index;
  final bool resizing;
  Offset by = Offset.zero;

  /// O bloco como ficaria se soltasse agora, e se isso é permitido.
  Block? target;
  Composition? result;
  bool get stays => result == null;
}

class _EditorPageState extends State<EditorPage> {
  late final PanelDraft _draft = PanelDraft(painelLayout.value);
  late bool _locked = _c.editingLocked;
  PanelGrid? _grid;
  int? _selected;
  _Drag? _drag;
  Offset _handleFrom = Offset.zero;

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
    setState(() => _drag = null); // o bloco na mão pode nem existir mais
  }

  void _onController() {
    if (_c.editingLocked == _locked) return;
    setState(() {
      _locked = !_locked;
      _drag = null;
    });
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
    _drag = null;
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

  void _pickUp(int index, {bool resizing = false}) {
    if (_drag != null) return; // um bloco por vez, mesmo com dois dedos
    HapticFeedback.mediumImpact();
    setState(() => _drag = _Drag(index, resizing: resizing));
  }

  void _dragTo(int index, Offset by, CellGeometry cells) {
    final d = _drag;
    if (d == null || d.index != index) return; // bloqueou ou girou no meio do gesto, ou é outro dedo
    final c = _draft.composition;
    final b = c.blocks[d.index];
    final (dx, dy) = cells.cellsIn(by);
    final Block target;
    final Composition? result;
    if (d.resizing) {
      final f = b.format;
      target = b.copyWith(
        cols: (b.cols + dx).clamp(f.minCols, min(Block.maxSpan, c.grid.cols - b.col)),
        rows: (b.rows + dy).clamp(f.minRows, min(Block.maxSpan, c.grid.rows - b.row)),
      );
      result = c.resize(d.index, target.cols, target.rows);
    } else {
      target = b.copyWith(
        col: (b.col + dx).clamp(0, c.grid.cols - b.cols),
        row: (b.row + dy).clamp(0, c.grid.rows - b.rows),
      );
      result = c.move(d.index, target.col, target.row);
    }
    if (d.target != null && target != d.target) HapticFeedback.selectionClick();
    setState(() {
      d
        ..by = by
        ..target = target
        ..result = result;
    });
  }

  void _drop(int index) {
    final d = _drag;
    if (d == null || d.index != index) return;
    setState(() => _drag = null);
    if (_draft.apply(d.result)) HapticFeedback.lightImpact();
  }

  void _dropBack(int index) {
    if (_drag?.index == index) setState(() => _drag = null);
  }

  Future<void> _add([(int, int)? at]) async {
    if (_draft.composition.emptyCells.isEmpty) return _say(tr.noRoom);
    final id = await MetricPickerPage.open(context, _c);
    if (id == null || !mounted) return;
    if (_draft.apply(_draft.composition.add(id, BlockFormat.number, at: at))) {
      await _edit(_draft.composition.blocks.length - 1); // já abre para escolher o formato
    }
  }

  /// Um segundo toque durante a gravação não pode fechar também o painel, que desconecta o carro.
  void _close() {
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop();
  }

  Future<void> _done() async {
    if (_draft.composition.isEmpty) return _say(tr.panelEmpty);
    if (_draft.isDirty) {
      final live = pidsFor([for (final b in _draft.composition.blocks) b.metricId], _c.supportedPids)
          .difference(slowReads);
      if (live.length > _manyLiveReads) _say(tr.panelSlow);
      await LayoutPrefs.save(_draft.layout);
    }
    _close();
  }

  Future<void> _restore() async {
    if (!await _ask(tr.restoreTitle, tr.restoreBody, tr.restore)) return;
    await LayoutPrefs.save(null);
    _close();
  }

  Future<void> _leave() async {
    if (await _ask(tr.discardTitle, tr.discardBody, tr.discard)) _close();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_draft.isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        // o teclado da busca ainda está saindo quando a lista fecha: encolher pareceria girar
        resizeToAvoidBottomInset: false,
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
          button(Icons.undo, tr.undo, _locked || !_draft.canUndo ? null : _draft.undo),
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
    final held = _drag?.index;
    // o bloco na mão é desenhado por cima dos outros
    final order = [for (var i = 0; i < c.blocks.length; i++) if (i != held) i, if (held != null) held];
    return Stack(
      clipBehavior: Clip.none,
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
        if (_drag?.target case final target?) _dropMark(cells, target),
        for (final i in order) _blockAt(i, cells, radius),
      ],
    );
  }

  /// Onde o bloco vai ficar: verde se pode, vermelho se vai voltar.
  Widget _dropMark(CellGeometry cells, Block target) {
    final allowed = !_drag!.stays;
    final color = allowed ? Palette.ok : Palette.bad;
    return Positioned.fromRect(
      key: ValueKey(allowed ? 'destino livre' : 'destino ocupado'),
      rect: cells.rectOf(target),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.25),
          border: Border.all(color: color, width: 2),
          borderRadius: BorderRadius.circular(painelTheme.value.radius),
        ),
      ),
    );
  }

  Widget _blockAt(int i, CellGeometry cells, BorderRadius radius) {
    final b = _draft.composition.blocks[i];
    final drag = _drag?.index == i ? _drag : null;
    var rect = cells.rectOf(b);
    if (drag != null) {
      final cell = cells.rectAt(0, 0, 1, 1);
      rect = drag.resizing
          ? Rect.fromLTWH(rect.left, rect.top, max(cell.width, rect.width + drag.by.dx),
              max(cell.height, rect.height + drag.by.dy))
          : rect.shift(drag.by);
    }
    final marked = drag != null || i == _selected;
    return AnimatedPositioned.fromRect(
      // com a orientação na chave, girar não faz os blocos voarem de uma grade para a outra
      key: ValueKey(('lugar', _grid, i)),
      duration: drag != null || MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      rect: rect,
      child: Opacity(
        opacity: drag != null ? 0.8 : 1,
        child: Stack(
          fit: StackFit.expand,
          children: [
            MergeSemantics(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MetricBlock(metric: b.metric!, format: b.format, controller: _c),
                  GestureDetector(
                    excludeFromSemantics: true, // o leitor de tela move pelas setas da folha
                    onLongPressStart: (_) => _pickUp(i),
                    // localOffset já vem na escala da grade, mesmo no tablet ampliado
                    onLongPressMoveUpdate: (e) => _dragTo(i, e.localOffsetFromOrigin, cells),
                    onLongPressEnd: (_) => _drop(i),
                    onLongPressCancel: () => _dropBack(i),
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        key: ValueKey('bloco $i'),
                        borderRadius: radius,
                        onTap: () => _edit(i),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: radius,
                            border: Border.all(
                              color: marked ? Palette.accent : Palette.muted.withValues(alpha: 0.5),
                              width: marked ? 2.5 : 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Align(alignment: Alignment.bottomRight, child: _handle(i, cells)),
          ],
        ),
      ),
    );
  }

  /// A alça do canto: puxar muda o tamanho na hora, sem precisar segurar antes.
  Widget _handle(int i, CellGeometry cells) {
    return GestureDetector(
      key: ValueKey('alça $i'),
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      dragStartBehavior: DragStartBehavior.down,
      onTap: () => _edit(i),
      onPanStart: (e) {
        if (_drag != null) return;
        _handleFrom = e.localPosition;
        _pickUp(i, resizing: true);
      },
      onPanUpdate: (e) => _dragTo(i, e.localPosition - _handleFrom, cells),
      onPanEnd: (_) => _drop(i),
      onPanCancel: () => _dropBack(i),
      child: SizedBox.square(
        dimension: 34,
        child: CustomPaint(painter: _HandlePainter(Palette.accent)),
      ),
    );
  }
}

/// Dois riscos no canto, como a alça de uma janela.
class _HandlePainter extends CustomPainter {
  _HandlePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final d in [8.0, 14.0]) {
      canvas.drawLine(Offset(size.width - d - 5, size.height - 5), Offset(size.width - 5, size.height - d - 5), p);
    }
  }

  @override
  bool shouldRepaint(_HandlePainter old) => old.color != color;
}
