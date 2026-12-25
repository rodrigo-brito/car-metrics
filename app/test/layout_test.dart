import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:painel_tr4/app/vehicle_controller.dart';
import 'package:painel_tr4/l10n/strings.dart';
import 'package:painel_tr4/layout/block.dart';
import 'package:painel_tr4/layout/composition.dart';
import 'package:painel_tr4/layout/panel_layout.dart';
import 'package:painel_tr4/metrics/catalog.dart';
import 'package:painel_tr4/ui/pages/dashboard_screen.dart';
import 'package:painel_tr4/ui/pages/drive_page.dart';
import 'package:painel_tr4/ui/pages/panel_page.dart';
import 'package:painel_tr4/ui/theme.dart';
import 'package:painel_tr4/ui/widgets/metric_block.dart';

/// Janelas que o painel precisa aguentar sem estourar e sem rolagem: celular nas duas
/// orientações, tablet inteiro e em tela dividida (metade, um terço, faixa baixa).
const _windows = <Size>[
  Size(360, 740),
  Size(740, 360),
  Size(427, 800),
  Size(640, 800),
  Size(800, 640),
  Size(800, 600),
  Size(520, 400),
  Size(1280, 800),
  Size(800, 1280),
  Size(1280, 400),
];

VehicleController _filled() {
  final c = VehicleController(clock: () => 0);
  c.data
    ..rpm = 6500
    ..speedKmh = 188
    ..coolantC = 104
    ..batteryV = 12.1
    ..mapKpa = 101
    ..intakeC = 45
    ..loadPct = 100
    ..throttlePct = 100
    ..timingDeg = -12
    ..stftPct = -24.5
    ..ltftPct = 24.5
    ..o2s1V = 0.52
    ..o2s2V = 0.65
    ..fuelSystem = 2
    ..fuelLph = 25.5
    ..kmPerL = 4.5
    ..milOn = true
    ..dtcCount = 3
    ..dtcs = ['P0171', 'P0300', 'P0420']
    ..dtcsRead = true
    ..vin = '9BRTR4MOCK0000001'
    ..obdStd = 'OBD-II (CARB)';
  c.trip.distanceKm = 1234.5;
  c.trip.fuelL = 111.12;
  c.trip.maxSpeed = 188;
  return c;
}

void main() {
  tearDown(() {
    debugStrings = Strings.pt;
    painelTheme.value = PainelTheme.classic;
    painelLayout.value = null;
  });
  final panels = {
    'inicial': PanelLayout(portrait: initialComposition),
    '32 blocos': PanelLayout(
      portrait: Composition(PanelGrid.portrait, [
        for (var i = 0; i < 32; i++) Block(metricCatalog[i].id, BlockFormat.number, i % 4, i ~/ 4, 1, 1),
      ]),
    ),
  };
  for (final MapEntry(key: name, value: layout) in panels.entries) {
    for (final w in _windows) {
      testWidgets('painel montado ($name) ${w.width.toInt()}x${w.height.toInt()}: sem estouro nem rolagem',
          (tester) async {
        painelLayout.value = layout;
        tester.view.physicalSize = w * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final c = _filled();
        addTearDown(c.dispose);
        for (final lang in Strings.all) {
          for (final scale in [1.0, 1.3, 2.0]) {
            debugStrings = lang;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: DashboardScreen(controller: c)));
            expect(tester.takeException(), isNull, reason: '${lang.code} $scale');
            final page = tester.getRect(find.byType(PanelPage));
            final blocks = find.byType(MetricBlock);
            expect(blocks, findsNWidgets(layout.portrait!.blocks.length));
            for (var i = 0; i < blocks.evaluate().length; i++) {
              final r = tester.getRect(blocks.at(i));
              expect(page.contains(r.topLeft) && page.contains(r.bottomRight), isTrue, reason: 'bloco $i: $r em $page');
            }
            final vertical = tester
                .widgetList<Scrollable>(find.byType(Scrollable))
                .where((s) => s.axisDirection == AxisDirection.down || s.axisDirection == AxisDirection.up);
            expect(vertical, isEmpty);
          }
        }
      });
    }
  }

  testWidgets('sem personalização a página é a de fábrica; com ela, muda na hora e volta', (tester) async {
    final c = _filled();
    addTearDown(c.dispose);
    await tester.pumpWidget(MaterialApp(home: DashboardScreen(controller: c)));
    List<String> tree() => [for (final e in find.descendant(of: find.byType(PageView), matching: find.byWidgetPredicate((_) => true)).evaluate()) '${e.widget.runtimeType}'];
    final factory = tree();
    expect(factory, contains('DrivePage'));
    expect(factory, isNot(contains('PanelPage')));
    expect(factory, isNot(contains('MetricBlock')));

    painelLayout.value = PanelLayout(portrait: initialComposition);
    await tester.pump();
    expect(find.byType(DrivePage), findsNothing);
    expect(find.byType(PanelPage), findsOneWidget);

    painelLayout.value = null;
    await tester.pump();
    expect(tree(), factory);
  });

  testWidgets('girar troca a composição, as métricas lidas e o que tem histórico', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    final c = _filled();
    addTearDown(c.dispose);
    painelLayout.value = PanelLayout(
      portrait: Composition(PanelGrid.portrait, const [
        Block('load', BlockFormat.graph, 0, 0, 2, 1),
        Block('map', BlockFormat.number, 0, 1, 1, 1),
      ]),
      landscape: Composition(PanelGrid.landscape, const [
        Block('load', BlockFormat.graph, 0, 0, 2, 1),
        Block('intake', BlockFormat.graph, 2, 0, 2, 1),
      ]),
    );
    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpWidget(MaterialApp(home: DashboardScreen(controller: c)));
    expect(c.driveMetrics, ['load', 'map']);
    expect(c.historyOf('intake'), isNull);
    final load = c.historyOf('load');
    expect(load, isNotNull);

    tester.view.physicalSize = const Size(800, 400);
    await tester.pump();
    expect(c.driveMetrics, ['load', 'intake']);
    expect(c.historyOf('intake'), isNotNull);
    expect(c.historyOf('load'), same(load), reason: 'girar não apaga o gráfico');
    expect(tester.takeException(), isNull);

    painelLayout.value = null;
    expect(c.historyOf('load'), isNull);
  });
  for (final t in PainelTheme.all.skip(1)) {
    for (final w in _windows) {
      testWidgets('tema ${t.id} ${w.width.toInt()}x${w.height.toInt()}: sem estouro', (tester) async {
        painelTheme.value = t;
        tester.view.physicalSize = w * 2;
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final c = _filled();
        addTearDown(c.dispose);
        await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: DashboardScreen(controller: c)));
        expect(tester.takeException(), isNull);
      });
    }
  }
  for (final (lang, scale) in [
    for (final l in Strings.all)
      for (final s in [1.0, 1.3, 2.0]) (l, s)
  ]) {
    for (final w in _windows) {
      testWidgets('painel ${lang.code} ${w.width.toInt()}x${w.height.toInt()} fonte ${scale}x: sem estouro nem rolagem',
          (tester) async {
        debugStrings = lang;
        tester.view.physicalSize = w * 2;
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final c = _filled();
        addTearDown(c.dispose);
        await tester.pumpWidget(MaterialApp(home: DashboardScreen(controller: c)));
        // dirigir, motor e diagnóstico (a inclinação usa sensores, que não há no teste)
        for (var p = 0; p < 3; p++) {
          if (p > 0) {
            await tester.tap(find.text(DashboardScreen.pageNames[p]).last);
            for (var i = 0; i < 10; i++) {
              await tester.pump(const Duration(milliseconds: 50));
            }
          }
          expect(tester.takeException(), isNull, reason: 'página $p');
          // nenhuma página do painel deve precisar rolar (o PageView é horizontal)
          final vertical = tester
              .widgetList<Scrollable>(find.byType(Scrollable))
              .where((s) => s.axisDirection == AxisDirection.down || s.axisDirection == AxisDirection.up);
          expect(vertical, isEmpty, reason: 'página $p rola');
        }
      });
    }
  }
}
