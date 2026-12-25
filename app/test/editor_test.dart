import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:painel_tr4/app/layout_prefs.dart';
import 'package:painel_tr4/app/vehicle_controller.dart';
import 'package:painel_tr4/data/vehicle_data.dart';
import 'package:painel_tr4/l10n/strings.dart';
import 'package:painel_tr4/layout/block.dart';
import 'package:painel_tr4/layout/composition.dart';
import 'package:painel_tr4/layout/panel_layout.dart';
import 'package:painel_tr4/obd/mock_source.dart';
import 'package:painel_tr4/obd/obd_source.dart';
import 'package:painel_tr4/ui/pages/dashboard_screen.dart';
import 'package:painel_tr4/ui/pages/drive_page.dart';
import 'package:painel_tr4/ui/pages/editor_page.dart';
import 'package:painel_tr4/ui/pages/metric_picker_page.dart';
import 'package:painel_tr4/ui/pages/panel_page.dart';
import 'package:painel_tr4/ui/widgets/block_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Carro conectado que só informa os PIDs dados.
class _Car extends ObdSource {
  _Car(this.pids);
  final Set<int> pids;
  @override
  Set<int>? get supportedPids => pids;
  @override
  ObdState get state => ObdState.connected;
  @override
  String get name => 'carro';
  @override
  Future<bool> begin() async => true;
  @override
  Future<void> update(VehicleData data) async {}
  @override
  Future<bool> requestDtcs(VehicleData data) async => true;
  @override
  Future<bool> clearDtcs(VehicleData data) async => true;
  @override
  Future<void> dispose() async {}
}

Future<void> _window(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _pumpDashboard(WidgetTester tester, VehicleController c) =>
    tester.pumpWidget(MaterialApp(key: UniqueKey(), home: DashboardScreen(controller: c)));

Future<void> _openEditor(WidgetTester tester) async {
  await tester.tap(find.byTooltip(tr.editPanel));
  await tester.pumpAndSettle();
  expect(find.byType(EditorPage), findsOneWidget);
}

Finder _block(int i) => find.byKey(ValueKey('bloco $i'));
Finder _empty(int col, int row) => find.byKey(ValueKey('vazia $col,$row'));

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Escolhe na lista pela busca.
Future<void> _pick(WidgetTester tester, String query, String id) async {
  expect(find.byType(MetricPickerPage), findsOneWidget);
  await tester.enterText(find.byType(TextField), query);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey(id)));
  await tester.pumpAndSettle();
}

Future<void> _closeSheet(WidgetTester tester) async {
  await tester.tapAt(const Offset(200, 70));
  await tester.pumpAndSettle();
  expect(find.byType(BlockSheet), findsNothing);
}

void main() {
  late VehicleController c;
  var now = 0;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    now = 0;
    c = VehicleController(clock: () => now);
  });
  tearDown(() {
    c.dispose();
    painelLayout.value = null;
    debugStrings = Strings.pt;
  });

  testWidgets('caminho inteiro: incluir, formato, seta, remover, concluir, reabrir', (tester) async {
    await _window(tester, const Size(400, 800));
    await _pumpDashboard(tester, c);
    await _openEditor(tester);
    expect(_block(10), findsOneWidget, reason: 'abre com a composição inicial');

    // cheia: não há onde incluir
    await _tap(tester, find.byTooltip('Incluir bloco'));
    expect(find.text(Strings.pt.noRoom), findsOneWidget);

    // remove o velocímetro e põe a pressão do coletor na célula 1,1
    await _tap(tester, _block(0));
    await _tap(tester, find.text('Remover'));
    expect(_block(10), findsNothing);
    await _tap(tester, _empty(1, 1));
    await _pick(tester, 'pressao do coletor', 'map');
    // a folha abre sozinha para o bloco novo
    expect(find.byType(BlockSheet), findsOneWidget);
    await _tap(tester, find.text('Arco'));
    await _tap(tester, find.byTooltip('Mover para a direita'));
    await _tap(tester, find.byTooltip('Largura −')); // já no mínimo do arco: não muda
    await _tap(tester, find.byTooltip('Altura +'));
    await _closeSheet(tester);
    await _tap(tester, find.text('Concluir'));

    expect(find.byType(EditorPage), findsNothing);
    expect(find.byType(PanelPage), findsOneWidget);
    final saved = painelLayout.value!.portrait!;
    expect(saved.blocks.last, const Block('map', BlockFormat.arc, 2, 1, 2, 3));
    expect(saved.blocks.length, initialComposition.blocks.length);
    expect(painelLayout.value!.landscape, isNull);

    // app reaberto
    final before = painelLayout.value;
    painelLayout.value = null;
    await LayoutPrefs.load();
    expect(painelLayout.value, before);
    await _pumpDashboard(tester, c);
    expect(find.byType(PanelPage), findsOneWidget);
    expect(find.byType(DrivePage), findsNothing);
  });

  testWidgets('trocar a métrica mantém o formato aceito; texto vira número', (tester) async {
    await _window(tester, const Size(400, 800));
    await _pumpDashboard(tester, c);
    await _openEditor(tester);
    await _tap(tester, _block(3)); // motor, em barra
    await _tap(tester, find.text('Trocar métrica'));
    await _pick(tester, 'admissão', 'intake');
    ChoiceChip chip(String name) => tester.widget(find.widgetWithText(ChoiceChip, name));
    expect(chip('Barra').selected, isTrue);
    expect(chip('Arco').onSelected, isNull, reason: 'sem espaço na grade cheia');
    await _tap(tester, find.text('Trocar métrica'));
    await _pick(tester, 'malha', 'fuelLoop');
    expect(chip('Número').selected, isTrue);
    expect(find.widgetWithText(ChoiceChip, 'Barra'), findsNothing);
  });

  testWidgets('voltar: sem mudança sai direto; com mudança pergunta', (tester) async {
    await _window(tester, const Size(400, 800));
    await _pumpDashboard(tester, c);
    await _openEditor(tester);
    await _tap(tester, find.byIcon(Icons.arrow_back));
    expect(find.byType(EditorPage), findsNothing);

    await _openEditor(tester);
    await _tap(tester, _block(10));
    await _tap(tester, find.text('Remover'));
    await _tap(tester, find.byIcon(Icons.arrow_back));
    expect(find.text('Descartar mudanças?'), findsOneWidget);
    await _tap(tester, find.text('Cancelar'));
    expect(find.byType(EditorPage), findsOneWidget);
    expect(_block(10), findsNothing, reason: 'a mudança continua lá');
    await _tap(tester, find.byIcon(Icons.arrow_back));
    await _tap(tester, find.text('Descartar'));
    expect(find.byType(EditorPage), findsNothing);
    expect(painelLayout.value, isNull);
    expect(find.byType(DrivePage), findsOneWidget);
    expect(c.driveMetrics, contains('maxSpeed'), reason: 'o rascunho deixa de valer');
  });

  testWidgets('restaurar pede confirmação, apaga o salvo e volta à página de fábrica', (tester) async {
    await _window(tester, const Size(400, 800));
    await LayoutPrefs.save(PanelLayout(portrait: initialComposition.remove(0)));
    await _pumpDashboard(tester, c);
    await _openEditor(tester);
    await _tap(tester, find.byTooltip('Restaurar padrão'));
    await _tap(tester, find.text('Cancelar'));
    expect(painelLayout.value, isNotNull);
    await _tap(tester, find.byTooltip('Restaurar padrão'));
    await _tap(tester, find.text('Restaurar padrão'));
    expect(find.byType(DrivePage), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('painel_layout'), isNull);
  });

  testWidgets('não conclui vazio', (tester) async {
    await _window(tester, const Size(400, 800));
    await LayoutPrefs.save(PanelLayout(
      portrait: Composition(PanelGrid.portrait, const [Block('rpm', BlockFormat.number, 0, 0, 1, 1)]),
    ));
    await _pumpDashboard(tester, c);
    await _openEditor(tester);
    await _tap(tester, _block(0));
    await _tap(tester, find.text('Remover'));
    expect(_empty(0, 0), findsOneWidget, reason: 'vazio fica vazio, não volta ao inicial');
    await _tap(tester, find.text('Concluir'));
    expect(find.byType(EditorPage), findsOneWidget);
    expect(find.text(Strings.pt.panelEmpty), findsOneWidget);
  });

  testWidgets('andando não abre; se sair andando, fecha a folha e bloqueia sem perder o rascunho', (tester) async {
    await _window(tester, const Size(400, 800));
    await c.start(_Car({0x0D}), runLoop: false);
    c.data.speedKmh = 30;
    await _pumpDashboard(tester, c);
    await tester.tap(find.byTooltip('Montar painel'));
    await tester.pump();
    expect(find.byType(EditorPage), findsNothing);
    expect(find.text(Strings.pt.editStopped), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    c.data.speedKmh = 5;
    await _openEditor(tester);
    await _tap(tester, _block(10));
    await _tap(tester, find.text('Remover'));
    await _tap(tester, _block(1));
    await _tap(tester, find.text('Trocar métrica'));
    c.data.speedKmh = 6;
    now += 1000;
    await c.tick();
    await tester.pumpAndSettle();
    expect(find.byType(MetricPickerPage), findsNothing);
    expect(find.byType(BlockSheet), findsNothing);
    expect(find.text(Strings.pt.editStopped), findsOneWidget);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'Concluir')).onPressed, isNull);
    await tester.tap(_block(1), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(BlockSheet), findsNothing);

    c.data.speedKmh = 0;
    c.dismissAlert();
    c.goToPage(1);
    c.goToPage(0);
    await tester.pumpAndSettle();
    expect(find.text(Strings.pt.editStopped), findsNothing);
    expect(_block(9), findsOneWidget);
    expect(_block(10), findsNothing);
  });

  testWidgets('na simulação edita andando, e a lista lê todas as métricas', (tester) async {
    await _window(tester, const Size(400, 800));
    await c.start(MockSource(clock: () => 0, seed: 1), runLoop: false);
    c.data.speedKmh = 80;
    await _pumpDashboard(tester, c);
    await _openEditor(tester);
    await _tap(tester, _block(1));
    await _tap(tester, find.text('Trocar métrica'));
    expect(c.browsing, isTrue);
    await _tap(tester, find.byType(BackButton));
    expect(c.browsing, isFalse);
  });

  testWidgets('o que o carro não informa fica no fim, desabilitado', (tester) async {
    await _window(tester, const Size(400, 3000)); // a lista inteira na tela
    await c.start(_Car({0x04, 0x05, 0x0C, 0x0D}), runLoop: false);
    c.data.coolantC = 91;
    await _pumpDashboard(tester, c);
    await _openEditor(tester);
    await _tap(tester, _block(1));
    await _tap(tester, find.text('Trocar métrica'));
    double y(Finder f) => tester.getTopLeft(f).dy;
    final header = find.text('Seu carro não informa');
    expect(tester.widget<ListTile>(find.byKey(const ValueKey('oilTemp'))).enabled, isFalse);
    expect(y(find.byKey(const ValueKey('oilTemp'))), greaterThan(y(header)));
    expect(tester.widget<ListTile>(find.byKey(const ValueKey('coolant'))).enabled, isTrue);
    expect(y(find.byKey(const ValueKey('coolant'))), lessThan(y(header)));
    expect(find.text('91 °C'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('oilTemp')));
    await tester.pumpAndSettle();
    expect(find.byType(MetricPickerPage), findsOneWidget);
  });

  testWidgets('girar edita a outra orientação e fecha a folha', (tester) async {
    await _window(tester, const Size(400, 800));
    await _pumpDashboard(tester, c);
    await _openEditor(tester);
    await _tap(tester, _block(10));
    tester.view.physicalSize = const Size(800, 400);
    await tester.pumpAndSettle();
    expect(find.byType(BlockSheet), findsNothing);
    await _tap(tester, _block(0));
    await _tap(tester, find.text('Remover'));
    await _tap(tester, find.text('Concluir'));
    expect(painelLayout.value!.landscape!.blocks.length, 10);
    expect(painelLayout.value!.portrait, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('toque longo abre o editor, e o leitor de tela acha blocos e células', (tester) async {
    final semantics = tester.ensureSemantics();
    await _window(tester, const Size(400, 800));
    painelLayout.value = PanelLayout(
      portrait: Composition(PanelGrid.portrait, const [Block('coolant', BlockFormat.arc, 0, 0, 2, 2)]),
    );
    c.data.coolantC = 90;
    await _pumpDashboard(tester, c);
    // entre os blocos: quem recebe o toque é a página, não o que está nela
    await tester.longPress(find.byType(PanelPage), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(EditorPage), findsOneWidget);
    expect(
      tester.getSemantics(_block(0)),
      isSemantics(label: 'Temperatura do motor: 90 °C', hasTapAction: true),
    );
    expect(find.bySemanticsLabel('Incluir bloco: 4, 8'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('o teclado da busca não faz o editor achar que girou', (tester) async {
    await _window(tester, const Size(411, 731));
    await _pumpDashboard(tester, c);
    await _openEditor(tester);
    await _tap(tester, _block(3));
    await _tap(tester, find.text('Trocar métrica'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    await _pick(tester, 'admissao', 'intake'); // fecha a lista com o teclado ainda aberto
    expect(find.byType(BlockSheet), findsOneWidget);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    await _closeSheet(tester);
    await _tap(tester, find.text('Concluir'));
    expect(painelLayout.value!.portrait!.blocks[3].metricId, 'intake');
    expect(painelLayout.value!.landscape, isNull);
  });

  testWidgets('toque duplo em Concluir não sai do painel', (tester) async {
    await _window(tester, const Size(400, 800));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Text('conexão'))));
    tester.state<NavigatorState>(find.byType(Navigator)).push(
        MaterialPageRoute<void>(builder: (_) => DashboardScreen(controller: c)));
    await tester.pumpAndSettle();
    await _openEditor(tester);
    await _tap(tester, _block(10));
    await _tap(tester, find.text('Remover'));
    final done = tester.widget<TextButton>(find.widgetWithText(TextButton, 'Concluir')).onPressed!;
    done();
    done();
    await tester.pumpAndSettle();
    expect(find.byType(EditorPage), findsNothing);
    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('alerta aparece sobre a lista de métricas', (tester) async {
    await _window(tester, const Size(400, 800));
    await c.start(_Car({0x05}), runLoop: false);
    await _pumpDashboard(tester, c);
    await _openEditor(tester);
    await _tap(tester, _block(3));
    await _tap(tester, find.text('Trocar métrica'));
    c.data.coolantC = 110;
    now = 1000;
    await c.tick();
    await tester.pump();
    expect(find.descendant(of: find.byType(MetricPickerPage), matching: find.text(tr.alertHot)), findsOneWidget);
    await tester.tap(find.text(tr.tapToDismiss));
    await tester.pumpAndSettle();
    expect(find.byType(MetricPickerPage), findsOneWidget);
    expect(find.text(tr.alertHot), findsNothing);
  });
}
