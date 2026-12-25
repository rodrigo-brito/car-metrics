import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:painel_tr4/app/vehicle_controller.dart';
import 'package:painel_tr4/layout/block.dart';
import 'package:painel_tr4/layout/composition.dart';
import 'package:painel_tr4/layout/panel_layout.dart';
import 'package:painel_tr4/metrics/catalog.dart';
import 'package:painel_tr4/metrics/history.dart';
import 'package:painel_tr4/obd/mock_source.dart';
import 'package:painel_tr4/obd/pids.dart';
import 'package:painel_tr4/ui/pages/dashboard_screen.dart';
import 'package:painel_tr4/ui/pages/editor_page.dart';
import 'package:painel_tr4/ui/theme.dart';
import 'package:painel_tr4/ui/widgets/metric_block.dart';

/// Uma célula num celular estreito e numa tela dividida baixa.
const _cells = [Size(80, 72), Size(90, 50)];

enum _Fill { max, negative, empty }

VehicleController _controller(_Fill fill) {
  final c = VehicleController(clock: () => 0);
  if (fill == _Fill.empty) return c;
  final low = fill == _Fill.negative;
  c.data
    ..speedKmh = low ? 0 : 240
    ..rpm = low ? 0 : 7000
    ..coolantC = low ? -40 : 215
    ..intakeC = low ? -40 : 215
    ..mafGs = low ? 0 : 655.3
    ..mapKpa = low ? 0 : 255
    ..loadPct = low ? 0 : 100
    ..throttlePct = low ? 0 : 100
    ..fuelPct = low ? 0 : 100
    ..batteryV = low ? 8.1 : 16.2
    ..timingDeg = low ? -64 : 63
    ..stftPct = low ? -100 : 99.2
    ..ltftPct = low ? -100 : 99.2
    ..o2s1V = low ? 0 : 1.27
    ..o2s2V = low ? 0 : 1.27
    ..fuelSystem = low ? 16 : 8
    ..distMilKm = low ? 0 : 65535
    ..fuelLph = low ? 0 : 99.9
    ..kmPerL = low ? null : 99.9
    // o menor e o maior valor que cada PID consegue dar
    ..extra.addAll({
      for (final e in extraPids.entries) e.key: e.value.decode(List.filled(4, low ? 0 : 255))!,
    });
  c.trip
    ..distanceKm = low ? 0 : 12345.6
    ..fuelL = low ? 0 : 1234.56
    ..maxSpeed = low ? 0 : 240;
  return c;
}

Widget _app(Widget child) => MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(), home: Scaffold(body: child));

void main() {
  tearDown(() => painelTheme.value = PainelTheme.classic);

  for (final theme in PainelTheme.all) {
    testWidgets('tema ${theme.id}: toda métrica em todo formato, do mínimo a 4×4, sem estouro', (tester) async {
      painelTheme.value = theme;
      tester.view.physicalSize = const Size(2000, 4000);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final fill in _Fill.values) {
        final c = _controller(fill);
        addTearDown(c.dispose);
        for (final cell in _cells) {
          for (final f in BlockFormat.values) {
            for (final (cols, rows) in {(f.minCols, f.minRows), (4, f.minRows), (f.minCols, 4), (4, 4)}) {
              await tester.pumpWidget(_app(Wrap(
                children: [
                  for (final m in metricCatalog.where(f.accepts))
                    SizedBox(
                      width: cell.width * cols,
                      height: cell.height * rows,
                      child: MetricBlock(metric: m, format: f, controller: c),
                    ),
                ],
              )));
              expect(tester.takeException(), isNull, reason: '${fill.name} ${f.name} $cols×$rows em $cell');
            }
          }
        }
      }
    });
  }

  testWidgets('o leitor de tela recebe nome completo, valor e unidade', (tester) async {
    final c = VehicleController(clock: () => 0)..data.coolantC = 92;
    addTearDown(c.dispose);
    for (final f in [BlockFormat.number, BlockFormat.arc]) {
      await tester.pumpWidget(_app(Center(
        child: SizedBox(width: 200, height: 200, child: MetricBlock(metric: metricById('coolant')!, format: f, controller: c)),
      )));
      expect(find.bySemanticsLabel('Temperatura do motor: 92 °C'), findsOneWidget);
    }
  });

  test('histórico: só do que está em gráfico, um minuto', () async {
    var now = 0;
    final c = VehicleController(clock: () => now);
    addTearDown(c.dispose);
    c.keepHistoryOf({'rpm'});
    await c.start(MockSource(clock: () => now, seed: 2), runLoop: false);
    Future<void> run(int ms) async {
      for (final end = now + ms; now < end;) {
        now += 100;
        await c.tick();
      }
    }

    await run(90000);
    expect(c.historyOf('load'), isNull);
    final h = c.historyOf('rpm')!.samples;
    expect(h.length, inInclusiveRange(119, 121));
    expect(h.last.at - h.first.at, inInclusiveRange(59000, 60000));

    c.keepHistoryOf({'rpm', 'load'});
    expect(c.historyOf('rpm')!.samples, isNotEmpty);
    await run(2000);
    expect(c.historyOf('load')!.samples.length, inInclusiveRange(3, 5));
    c.keepHistoryOf({'load'});
    expect(c.historyOf('rpm'), isNull);
    final before = c.historyOf('load')!.samples.length;
    c.goToPage(1);
    await run(3000);
    expect(c.historyOf('load')!.samples.length, before, reason: 'em outra página não se guarda valor velho');
    c.goToPage(0);

    // outra conexão começa do zero
    await c.start(MockSource(clock: () => now, seed: 2), runLoop: false);
    expect(c.historyOf('load')!.samples, isEmpty);
  });

  test('histórico: leitura que falta entra como falha, sem repetir o último valor', () {
    final c = VehicleController(clock: () => 0)..data.rpm = 900;
    addTearDown(c.dispose);
    final rpm = metricById('rpm')!;
    final h = MetricHistory()..add(0, rpm.read(c.data, c.trip));
    h.add(100, rpm.read(c.data, c.trip)); // cedo demais: não entra
    c.data.rpm = null;
    h.add(500, rpm.read(c.data, c.trip));
    expect(h.samples.map((s) => (s.at, s.value)), [(0, 900), (500, null)]);
  });

  // Prévia para olhar: flutter test test/metric_block_test.dart --dart-define=PREVIA=/pasta
  const previewDir = String.fromEnvironment('PREVIA');
  testWidgets('prévia do painel montado, em pé e deitado', skip: previewDir.isEmpty, (tester) async {
    await tester.runAsync(_loadFonts);
    addTearDown(tester.view.reset);
    addTearDown(() => painelLayout.value = null);
    final c = _controller(_Fill.max);
    addTearDown(c.dispose);
    c.data
      ..speedKmh = 88
      ..rpm = 2900
      ..coolantC = 92
      ..batteryV = 14.1
      ..loadPct = 46
      ..throttlePct = 22
      ..kmPerL = 9.4
      ..fuelLph = 8.2;
    c.trip
      ..distanceKm = 48.3
      ..fuelL = 5.12
      ..maxSpeed = 112;
    painelLayout.value = PanelLayout(portrait: initialComposition);
    tester.view.devicePixelRatio = 1.5;
    for (final (name, size) in [('pe', const Size(390, 800)), ('deitado', const Size(800, 390))]) {
      tester.view.physicalSize = size * 1.5;
      final app = MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(), home: DashboardScreen(controller: c));
      await _shoot(tester, app, '$previewDir/painel_$name.png');
    }
    painelLayout.value = PanelLayout(portrait: initialComposition.remove(10).remove(6));
    c.data.speedKmh = 0; // andando, o editor bloqueia
    tester.view.physicalSize = const Size(390, 800) * 1.5;
    final editor = MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(), home: EditorPage(controller: c));
    await _shoot(tester, editor, '$previewDir/editor.png');
    final g = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('bloco 3'))));
    await tester.pump(const Duration(milliseconds: 600));
    await g.moveBy(const Offset(175, 95));
    await tester.pump();
    await _shoot(tester, editor, '$previewDir/editor_arrasto.png');
    await g.cancel();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('bloco 3')));
    await tester.pumpAndSettle();
    await _shoot(tester, editor, '$previewDir/editor_folha.png');
  });

  testWidgets('prévia dos formatos em todos os temas', skip: previewDir.isEmpty, (tester) async {
    await tester.runAsync(_loadFonts);
    var now = 0;
    final c = VehicleController(clock: () => now);
    addTearDown(c.dispose);
    c.keepHistoryOf({'load', 'trimShort', 'consumption'});
    await tester.runAsync(() async {
      await c.start(MockSource(clock: () => now, seed: 11), runLoop: false);
      while (now < 70000) {
        now += 100;
        await c.tick();
      }
    });
    c.data
      ..coolantC = 108
      ..stftPct = -12.5;
    c.trip.distanceKm = 1234.5;
    const cell = Size(84, 76);
    const samples = <Block>[
      Block('speed', BlockFormat.speedo, 0, 0, 4, 4),
      Block('rpm', BlockFormat.needle, 4, 0, 2, 2),
      Block('coolant', BlockFormat.arc, 6, 0, 2, 2),
      Block('trimShort', BlockFormat.arc, 8, 0, 2, 2),
      Block('trimShort', BlockFormat.needle, 10, 0, 2, 2),
      Block('load', BlockFormat.graph, 4, 2, 2, 1),
      Block('trimShort', BlockFormat.bar, 4, 3, 2, 1),
      Block('load', BlockFormat.bar, 6, 2, 2, 1),
      Block('fuelLoop', BlockFormat.number, 6, 3, 2, 1),
      Block('load', BlockFormat.graph, 8, 2, 2, 2),
      Block('tripDistance', BlockFormat.number, 10, 2, 1, 1),
      Block('battery', BlockFormat.number, 11, 2, 1, 1),
      Block('tripTime', BlockFormat.number, 10, 3, 1, 1),
      Block('odometer', BlockFormat.number, 11, 3, 1, 1),
      Block('coolant', BlockFormat.number, 12, 0, 4, 2),
      Block('load', BlockFormat.arc, 12, 2, 4, 2),
    ];
    tester.view.physicalSize = Size(cell.width * 16, cell.height * 4) * 1.5;
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);
    for (final t in PainelTheme.all) {
      painelTheme.value = t;
      final app = _app(Stack(
          children: [
            for (final b in samples)
              Positioned(
                left: b.col * cell.width + 3,
                top: b.row * cell.height + 3,
                width: b.cols * cell.width - 6,
                height: b.rows * cell.height - 6,
                child: MetricBlock(metric: b.metric!, format: b.format, controller: c),
              ),
          ],
        ));
      await _shoot(tester, app, '$previewDir/${t.id}.png');
    }
  });
}

/// Desenha [app] e grava o PNG.
Future<void> _shoot(WidgetTester tester, Widget app, String path) async {
  const key = GlobalObjectKey('foto');
  await tester.pumpWidget(RepaintBoundary(key: key, child: app));
  await tester.runAsync(() async {
    final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 1.5);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// As fontes do Android, da pasta do Flutter; sem elas os textos saem como quadradinhos.
Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT']!;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File('$dir/$f').readAsBytesSync())));
    }
    await l.load();
  }

  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
  await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Bold.ttf']);
  await load('sans-serif-condensed', ['RobotoCondensed-Regular.ttf', 'RobotoCondensed-Bold.ttf']);
}
