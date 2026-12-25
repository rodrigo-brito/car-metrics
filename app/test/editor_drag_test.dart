import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:painel_tr4/app/vehicle_controller.dart';
import 'package:painel_tr4/layout/block.dart';
import 'package:painel_tr4/layout/composition.dart';
import 'package:painel_tr4/layout/panel_layout.dart';
import 'package:painel_tr4/ui/pages/editor_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Celular em pé e deitado, e tablet nas duas posições, onde o `ScreenScale` amplia tudo.
const _windows = {
  'em pé': Size(400, 800),
  'deitado': Size(800, 400),
  'tablet em pé': Size(800, 1280),
  'tablet deitado': Size(1280, 800),
};

const _number = BlockFormat.number;

/// A mesma montagem serve às duas grades (cabe em 4×4).
///     a a b b
///     a a b b
///     c . . .
///     . . . .
const _blocks = [
  Block('speed', _number, 0, 0, 2, 2),
  Block('rpm', _number, 2, 0, 2, 2),
  Block('load', _number, 0, 2, 1, 1),
];

Finder _block(int i) => find.byKey(ValueKey('bloco $i'));
Finder _handle(int i) => find.byKey(ValueKey('alça $i'));
final _free = find.byKey(const ValueKey('destino livre'));
final _busy = find.byKey(const ValueKey('destino ocupado'));

void main() {
  late VehicleController c;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    c = VehicleController(clock: () => 0);
  });
  tearDown(() {
    c.dispose();
    painelLayout.value = null;
  });

  for (final MapEntry(key: name, value: size) in _windows.entries) {
    group(name, () {
      final grid = size.width > size.height ? PanelGrid.landscape : PanelGrid.portrait;

      Future<void> open(WidgetTester tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final comp = Composition(grid, _blocks);
        painelLayout.value = grid == PanelGrid.portrait ? PanelLayout(portrait: comp) : PanelLayout(landscape: comp);
        await tester.pumpWidget(MaterialApp(home: EditorPage(controller: c)));
      }

      /// Passo de uma célula na tela, já com a ampliação do tablet.
      Offset step(WidgetTester tester) {
        final origin = tester.getTopLeft(_block(0));
        return Offset(
          (tester.getTopLeft(_block(1)).dx - origin.dx) / 2,
          (tester.getTopLeft(_block(2)).dy - origin.dy) / 2,
        );
      }

      Future<TestGesture> grab(WidgetTester tester, int i) async {
        final g = await tester.startGesture(tester.getCenter(_block(i)));
        await tester.pump(const Duration(milliseconds: 600));
        return g;
      }

      /// O que está montado, visto por quem conclui.
      Future<List<Block>> finish(WidgetTester tester) async {
        await tester.pumpAndSettle();
        await tester.tap(find.text('Concluir'));
        await tester.pump();
        final l = painelLayout.value!;
        return (grid == PanelGrid.portrait ? l.portrait! : l.landscape!).blocks;
      }

      testWidgets('mover para área livre, com o bloco seguindo o dedo', (tester) async {
        await open(tester);
        final s = step(tester);
        final start = tester.getTopLeft(_block(2));
        final g = await grab(tester, 2);
        await g.moveBy(Offset(s.dx * 2.2, s.dy * 0.9));
        await tester.pump();
        final now = tester.getTopLeft(_block(2)) - start;
        expect(now.dx, moreOrLessEquals(s.dx * 2.2, epsilon: 0.5));
        expect(now.dy, moreOrLessEquals(s.dy * 0.9, epsilon: 0.5));
        expect(_free, findsOneWidget);
        await g.up();
        final r = await finish(tester);
        expect(r[2], const Block('load', _number, 2, 3, 1, 1));
        expect(r.take(2), _blocks.take(2));
      });

      testWidgets('soltar sobre um que cabe na origem troca os dois', (tester) async {
        await open(tester);
        final g = await grab(tester, 0);
        await g.moveBy(Offset(step(tester).dx * 1.8, 0));
        await tester.pump();
        expect(_free, findsOneWidget);
        await g.up();
        final r = await finish(tester);
        expect(r[0], const Block('speed', _number, 2, 0, 2, 2));
        expect(r[1], const Block('rpm', _number, 0, 0, 2, 2));
      });

      testWidgets('lugar inválido fica vermelho e o bloco volta', (tester) async {
        await open(tester);
        final start = tester.getRect(_block(1));
        final g = await grab(tester, 1);
        await g.moveBy(Offset(-step(tester).dx, 0)); // na troca, os dois se cruzariam
        await tester.pump();
        expect(_busy, findsOneWidget);
        await g.up();
        await tester.pumpAndSettle();
        expect(tester.getRect(_block(1)), start);
        expect(_busy, findsNothing);
        expect(await finish(tester), _blocks);
      });

      testWidgets('além da borda, encosta nela', (tester) async {
        await open(tester);
        final g = await grab(tester, 2);
        await g.moveBy(const Offset(5000, 5000));
        await g.up();
        final r = await finish(tester);
        expect((r[2].col, r[2].row), (grid.cols - 1, grid.rows - 1));
      });

      testWidgets('a alça muda o tamanho e respeita vizinho, mínimo e máximo', (tester) async {
        await open(tester);
        final s = step(tester);
        Future<void> pull(int i, Offset by) async {
          final g = await tester.startGesture(tester.getCenter(_handle(i)));
          await g.moveBy(by / 2);
          await g.moveBy(by / 2);
          await tester.pump();
          await g.up();
          await tester.pumpAndSettle();
        }

        Size cells(int i) => Size(
              (tester.getSize(_block(i)).width / tester.getSize(_block(0)).width * 2).roundToDouble(),
              (tester.getSize(_block(i)).height / tester.getSize(_block(0)).height * 2).roundToDouble(),
            );
        await pull(2, Offset(s.dx * 2, s.dy));
        expect(cells(2), const Size(3, 2));
        await pull(0, Offset(s.dx, 0)); // esbarra no vizinho
        expect(cells(2), const Size(3, 2));
        await pull(2, const Offset(-3000, -3000)); // mínimo
        expect(cells(2), const Size(1, 1));
        await pull(2, Offset(s.dx * 9, 0)); // máximo 4
        final r = await finish(tester);
        expect(r[2], const Block('load', _number, 0, 2, 4, 1));
        expect(r[0], _blocks[0]);
      });

      testWidgets('desfazer volta uma ação por vez até o começo', (tester) async {
        await open(tester);
        final undo = find.widgetWithIcon(IconButton, Icons.undo);
        expect(tester.widget<IconButton>(undo).onPressed, isNull);
        final s = step(tester);
        final start = tester.getRect(_block(2));
        for (var k = 0; k < 2; k++) {
          final g = await grab(tester, 2);
          await g.moveBy(Offset(s.dx, 0));
          await g.up();
          await tester.pumpAndSettle();
        }
        expect(tester.getRect(_block(2)).left, moreOrLessEquals(start.left + 2 * s.dx, epsilon: 0.5));
        await tester.tap(undo);
        await tester.pumpAndSettle();
        expect(tester.getRect(_block(2)).left, moreOrLessEquals(start.left + s.dx, epsilon: 0.5));
        await tester.tap(undo);
        await tester.pumpAndSettle();
        expect(tester.getRect(_block(2)), start);
        expect(tester.widget<IconButton>(undo).onPressed, isNull);
      });
    });
  }

  group('dois dedos', () {
    Future<void> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      painelLayout.value = PanelLayout(portrait: Composition(PanelGrid.portrait, _blocks));
      await tester.pumpWidget(MaterialApp(home: EditorPage(controller: c)));
    }

    testWidgets('desfazer com um bloco na mão larga o bloco', (tester) async {
      await open(tester);
      final undo = find.widgetWithIcon(IconButton, Icons.undo);
      final start = tester.getRect(_block(2));
      var g = await tester.startGesture(tester.getCenter(_block(2)));
      await tester.pump(const Duration(milliseconds: 600));
      await g.moveBy(const Offset(100, 0));
      await g.up();
      await tester.pumpAndSettle();
      g = await tester.startGesture(tester.getCenter(_block(2)));
      await tester.pump(const Duration(milliseconds: 600));
      await g.moveBy(const Offset(100, 100));
      await tester.pump();
      await tester.tap(undo, pointer: 9);
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(_block(2)), start);
      expect(tester.widget<IconButton>(undo).onPressed, isNull);
    });

    testWidgets('o segundo bloco segurado não toma o lugar do primeiro', (tester) async {
      await open(tester);
      final other = tester.getRect(_block(1));
      final start = tester.getTopLeft(_block(2));
      final a = await tester.startGesture(tester.getCenter(_block(2)), pointer: 7);
      await tester.pump(const Duration(milliseconds: 600));
      final b = await tester.startGesture(tester.getCenter(_block(1)), pointer: 8);
      await tester.pump(const Duration(milliseconds: 600));
      await a.moveBy(const Offset(100, 100));
      await b.moveBy(const Offset(0, 200));
      await tester.pump();
      expect(tester.getTopLeft(_block(2)) - start, const Offset(100, 100));
      expect(tester.getRect(_block(1)), other);
      await b.up();
      await a.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(_block(1)), other);
      expect(tester.getTopLeft(_block(2)), isNot(start));
    });
  });

  testWidgets('girar no meio do arrasto larga o bloco sem mudar nada', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    painelLayout.value = PanelLayout(portrait: Composition(PanelGrid.portrait, _blocks));
    await tester.pumpWidget(MaterialApp(home: EditorPage(controller: c)));
    final g = await tester.startGesture(tester.getCenter(_block(2)));
    await tester.pump(const Duration(milliseconds: 600));
    await g.moveBy(const Offset(100, 100));
    tester.view.physicalSize = const Size(800, 400);
    await tester.pump();
    await g.moveBy(const Offset(50, 0));
    await g.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_free, findsNothing);
    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.undo)).onPressed, isNull);
  });

  testWidgets('se o carro sair no meio do arrasto, o bloco volta', (tester) async {
    var now = 0;
    final car = VehicleController(clock: () => now);
    addTearDown(car.dispose);
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    painelLayout.value = PanelLayout(portrait: Composition(PanelGrid.portrait, _blocks));
    await tester.pumpWidget(MaterialApp(home: EditorPage(controller: car)));
    final start = tester.getRect(_block(2));
    final g = await tester.startGesture(tester.getCenter(_block(2)));
    await tester.pump(const Duration(milliseconds: 600));
    await g.moveBy(const Offset(100, 100));
    car.data.speedKmh = 20;
    now = 1000;
    car.goToPage(1); // avisa a tela
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(_block(2)), start);
  });
}
