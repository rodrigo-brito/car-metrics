import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:painel_tr4/app/theme_prefs.dart';
import 'package:painel_tr4/app/vehicle_controller.dart';
import 'package:painel_tr4/car/car_snapshot.dart';
import 'package:painel_tr4/main.dart';
import 'package:painel_tr4/ui/format.dart';
import 'package:painel_tr4/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => painelTheme.value = PainelTheme.classic);

  test('lê o tema guardado; desconhecido ou ausente vira o clássico', () async {
    SharedPreferences.setMockInitialValues({'painel_theme': 'neon'});
    await ThemePrefs.load();
    expect(painelTheme.value.dial, DialStyle.neon);
    SharedPreferences.setMockInitialValues({'painel_theme': 'nao_existe'});
    await ThemePrefs.load();
    expect(painelTheme.value.dial, DialStyle.classic);
  });

  test('velocidade quase zero não vira "-0"', () {
    expect(fmt(-0.3, 0), '0');
    expect(fmt(-0.6, 0), '-1');
    expect(fmt(null, 0), '--');
  });

  test('há um tema para cada mostrador', () {
    expect(PainelTheme.all.map((t) => t.dial).toSet(), DialStyle.values.toSet());
  });

  testWidgets('escolher um tema aplica na hora, guarda e recolore a tela de baixo', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const PainelApp(autoScan: false));
    await tester.pump();
    await tester.tap(find.text('Tema do painel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retrô'));
    await tester.pumpAndSettle();
    expect(painelTheme.value.dial, DialStyle.retro);
    expect((await SharedPreferences.getInstance()).getString('painel_theme'), 'retro');
    expect(Theme.of(tester.element(find.text('Retrô'))).scaffoldBackgroundColor, Palette.bg);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.text('Painel\nOBD2')).style!.color, painelTheme.value.accent);
    expect(tester.takeException(), isNull);
  });

  test('o Android Auto recebe o tema em uso', () {
    final c = VehicleController(clock: () => 0);
    addTearDown(c.dispose);
    painelTheme.value = PainelTheme.byId('formula');
    final theme = carSnapshot(c)['theme']! as Map;
    expect(theme['id'], 'formula');
    expect(theme['accent'], 0xFF5AA0FF);
    expect(theme['italic'], true);
  });
}
