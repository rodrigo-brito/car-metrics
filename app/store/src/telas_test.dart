// ignore_for_file: invalid_use_of_visible_for_testing_member
// Gera as telas usadas nas capturas da loja, com o app real e dados simulados.
// Ver capturas.py, que chama este arquivo e monta as artes.
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:painel_tr4/app/vehicle_controller.dart';
import 'package:painel_tr4/config.dart';
import 'package:painel_tr4/data/vehicle_data.dart';
import 'package:painel_tr4/incline/incline_controller.dart';
import 'package:painel_tr4/incline/incline_math.dart';
import 'package:painel_tr4/l10n/strings.dart';
import 'package:painel_tr4/layout/block.dart';
import 'package:painel_tr4/layout/composition.dart';
import 'package:painel_tr4/layout/panel_layout.dart';
import 'package:painel_tr4/obd/mock_source.dart';
import 'package:painel_tr4/ui/pages/dashboard_screen.dart';
import 'package:painel_tr4/ui/pages/incline_page.dart';
import 'package:painel_tr4/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _out = String.fromEnvironment('OUT');
const _size = Size(412, 846);
const _dpr = 3.0;
const _langs = {'pt': Strings.pt, 'en': Strings.en, 'es': Strings.es};

/// Simulação do app numa condução contínua, que termina em valores fixos.
class _Drive extends MockSource {
  _Drive(this.now, {this.fault = false, this.editing = false}) : super(clock: now, seed: 4);
  final int Function() now;
  final bool fault;

  /// Conectado, o editor fica bloqueado em movimento; na simulação, não.
  final bool editing;

  // fora do editor aparece como adaptador conectado, com dados de exemplo
  @override
  ObdState get state => super.state == ObdState.mock && !editing ? ObdState.connected : super.state;
  @override
  String get name => 'OBDII';
  @override
  String get protocol => 'ISO 15765-4 CAN';

  @override
  Future<void> update(VehicleData d) async {
    await super.update(d);
    final t = now() / 1000.0;
    final wave = 0.5 - 0.5 * cos(t * 0.8) * cos(t * 0.31);
    final end = t > 25;
    d.milOn = fault;
    d.dtcCount = fault ? 1 : 0;
    d.distMilKm = fault ? 12 : 0;
    d.speedKmh = end ? 87 : 55 + 45 * wave;
    d.rpm = end ? 4200 : 1900 + 2900 * wave;
    d.coolantC = 91;
    d.vin = '9BD00000000000001';
    d.mafGs = d.speedKmh! / 12.4 * fuelAfr * fuelDensity / 3600; // 12,4 km/l
    d.extra[0x5C] = 96;
    d.extra[0x62] = end ? 64 : 15 + 60 * wave;
    d.extra[0x49] = end ? 58 : 20 + 55 * wave;
  }
}

class _Touch extends CustomPainter {
  _Touch(this.p);
  final Offset p;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(p, 22, Paint()..color = Colors.white.withValues(alpha: .3));
    canvas.drawCircle(
      p,
      22,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_Touch old) => old.p != p;
}

Future<void> _fonts() async {
  final dir = '${Platform.environment['FLUTTER_ROOT']!}/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File('$dir/$f').readAsBytesSync())));
    }
    await l.load();
  }

  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
  await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']);
  await load('monospace', ['Roboto-Regular.ttf', 'Roboto-Bold.ttf']);
  await load('sans-serif-condensed', ['RobotoCondensed-Regular.ttf', 'RobotoCondensed-Bold.ttf']);
}

const _speedo = Block('speed', BlockFormat.speedo, 0, 0, 4, 4);
const _painel = [
  _speedo,
  Block('oilTemp', BlockFormat.arc, 0, 4, 2, 2),
  Block('rpm', BlockFormat.needle, 2, 4, 2, 2),
  Block('power', BlockFormat.graph, 0, 6, 4, 1),
  Block('pedal', BlockFormat.bar, 0, 7, 2, 1),
  Block('consumption', BlockFormat.number, 2, 7, 2, 1),
];

void main() {
  final key = GlobalKey();
  final touch = ValueNotifier<Offset?>(null);

  for (final MapEntry(key: lang, value: strings) in _langs.entries) {
    void scene(
      String name,
      Future<void> Function(WidgetTester t, VehicleController c, Future<void> Function(double s) wait) act, {
      List<Block> blocks = _painel,
      PainelTheme? theme,
      bool fault = false,
      bool editing = false,
      Widget? home,
    }) {
      testWidgets('$lang $name', (t) async {
        SharedPreferences.setMockInitialValues({});
        await t.runAsync(_fonts);
        debugStrings = strings;
        t.view
          ..devicePixelRatio = _dpr
          ..physicalSize = _size * _dpr
          ..padding = const FakeViewPadding(top: 34 * _dpr);
        addTearDown(t.view.reset);
        touch.value = null;
        painelTheme.value = theme ?? PainelTheme.classic;
        painelLayout.value = PanelLayout(portrait: Composition(PanelGrid.portrait, blocks));
        var clock = 1000;
        final c = VehicleController(clock: () => clock);
        await c.start(_Drive(() => clock, fault: fault, editing: editing), runLoop: false);
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Stack(
                children: [
                  ValueListenableBuilder(
                    valueListenable: painelTheme,
                    builder: (_, __, ___) => MaterialApp(
                      debugShowCheckedModeBanner: false,
                      theme: buildTheme(),
                      home: home ?? DashboardScreen(controller: c),
                    ),
                  ),
                  IgnorePointer(
                    child: ValueListenableBuilder(
                      valueListenable: touch,
                      builder: (_, p, __) =>
                          p == null ? const SizedBox() : CustomPaint(size: _size, painter: _Touch(p)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        Future<void> wait(double s) async {
          for (var i = 0; i < s * 20; i++) {
            clock += 50;
            await c.tick();
            await t.pump(const Duration(milliseconds: 50));
          }
        }

        await wait(26);
        c.trip
          ..startMs = clock - 1458000
          ..movingMs = 1260000
          ..distanceKm = 18.6
          ..fuelL = 1.55
          ..maxSpeed = 104;
        await wait(.2);
        await act(t, c, wait);
        await t.runAsync(() async {
          final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final img = await b.toImage(pixelRatio: _dpr);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$_out/$lang-$name.png').writeAsBytesSync(png!.buffer.asUint8List());
        });
        await t.pumpWidget(const SizedBox());
        c.dispose();
        painelTheme.value = PainelTheme.classic;
        painelLayout.value = null;
      });
    }

    Finder bloco(int i) => find.byKey(ValueKey('bloco $i'));

    scene('painel', (t, c, wait) async {});

    TestGesture? finger;
    scene('arrastar', editing: true, (t, c, wait) async {
      await t.tap(find.byTooltip(tr.editPanel));
      await wait(1);
      final from = t.getCenter(bloco(1));
      final to = from + const Offset(182, 22);
      finger = await t.startGesture(from);
      await wait(.8);
      for (var i = 1; i <= 10; i++) {
        await finger!.moveTo(Offset.lerp(from, to, i / 10)!);
        await wait(.05);
      }
      touch.value = to;
      await wait(.3);
      addTearDown(() => finger = null);
    }, blocks: const [
      _speedo,
      Block('oilTemp', BlockFormat.arc, 0, 4, 2, 2),
      Block('power', BlockFormat.graph, 0, 6, 4, 1),
      Block('pedal', BlockFormat.bar, 0, 7, 2, 1),
      Block('consumption', BlockFormat.number, 2, 7, 2, 1),
    ]);

    scene('formatos', editing: true, (t, c, wait) async {
      await t.tap(find.byTooltip(tr.editPanel));
      await wait(1);
      await t.tap(bloco(0));
      await wait(1);
    }, blocks: const [Block('power', BlockFormat.needle, 0, 0, 4, 4)]);

    scene('metricas', editing: true, (t, c, wait) async {
      await t.tap(find.byTooltip(tr.editPanel));
      await wait(1);
      await t.tap(find.byKey(const ValueKey('vazia 0,4')));
      await wait(1);
      await t.drag(find.byType(ListView), const Offset(0, -760));
      await wait(1.5);
    }, blocks: const [_speedo]);

    scene('temas', (t, c, wait) async {
      await t.tap(find.byTooltip(tr.themeTitle));
      await wait(1);
    });

    scene('neon', (t, c, wait) async {}, theme: PainelTheme.all.firstWhere((x) => x.id == 'neon'));

    scene('diagnostico', (t, c, wait) async {
      await t.tap(find.text(tr.pageDiag).last);
      await wait(1);
      await c.requestDtcs();
      await wait(1);
    }, fault: true);

    const g = 9.81;
    final samples = StreamController<Vec3>.broadcast();
    final incline = InclineController(source: samples.stream);
    scene('inclinacao', (t, c, wait) async {
      Future<void> tilt(double roll, double pitch) async {
        final r = roll * pi / 180, p = pitch * pi / 180;
        for (var i = 0; i < 250; i++) {
          samples.add(Vec3(-g * sin(r), g * cos(r) * cos(p), -g * sin(p) * cos(r)));
        }
        await wait(.3);
      }

      await tilt(0, 0);
      await incline.calibrate();
      await tilt(-9, -6);
      await tilt(16, 21);
      await tilt(12, 14);
    }, home: InclinePage(controller: incline, standalone: true));
  }
}
