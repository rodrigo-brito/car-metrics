import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:painel_tr4/app/vehicle_controller.dart';
import 'package:painel_tr4/l10n/strings.dart';
import 'package:painel_tr4/ui/pages/dashboard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// As mesmas janelas de `layout_test.dart`. Arquivo à parte para rodar em paralelo com os outros.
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

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  late VehicleController c;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    c = VehicleController(clock: () => 0);
  });
  tearDown(() {
    c.dispose();
    debugStrings = Strings.pt;
  });

  for (final w in _windows) {
    testWidgets('editor, folha e lista em ${w.width.toInt()}x${w.height.toInt()}: sem estouro', (tester) async {
      tester.view.physicalSize = w;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final lang in Strings.all) {
        for (final scale in [1.0, 2.0]) {
          debugStrings = lang;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          final why = '${lang.code} $scale';
          await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: DashboardScreen(controller: c)));
          await _tap(tester, find.byTooltip(tr.editPanel));
          expect(tester.takeException(), isNull, reason: why);
          await _tap(tester, find.byKey(const ValueKey('bloco 0')));
          expect(tester.takeException(), isNull, reason: 'folha $why');
          await _tap(tester, find.text(tr.changeMetric));
          expect(tester.takeException(), isNull, reason: 'lista $why');
        }
      }
    });
  }
}
