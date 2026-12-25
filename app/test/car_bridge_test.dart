import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:painel_tr4/app/device_prefs.dart';
import 'package:painel_tr4/app/vehicle_controller.dart';
import 'package:painel_tr4/car/car_bridge.dart';
import 'package:painel_tr4/car/car_snapshot.dart';
import 'package:painel_tr4/data/vehicle_data.dart';
import 'package:painel_tr4/layout/block.dart';
import 'package:painel_tr4/layout/composition.dart';
import 'package:painel_tr4/layout/panel_layout.dart';
import 'package:painel_tr4/main.dart';
import 'package:painel_tr4/metrics/pages.dart';
import 'package:painel_tr4/obd/ble_scanner.dart';
import 'package:painel_tr4/obd/mock_source.dart';
import 'package:painel_tr4/obd/obd_source.dart';
import 'package:painel_tr4/ui/pages/dashboard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeSource extends ObdSource {
  FakeSource({this.ok = true, this.gate});
  final bool ok;
  final Completer<void>? gate;
  bool disposed = false;
  ObdState _s = ObdState.idle;

  @override
  ObdState get state => _s;
  @override
  String get name => 'fake';
  @override
  String get lastError => ok ? '' : 'não achou';

  void drop() => _s = ObdState.error;

  @override
  Future<bool> begin() async {
    _s = ObdState.connecting;
    await gate?.future;
    _s = ok ? ObdState.connected : ObdState.error;
    return ok;
  }

  @override
  Future<void> update(VehicleData d) async {
    if (_s == ObdState.connected) d.speedKmh = 60;
  }

  @override
  Future<void> dispose() async => disposed = true;
}

List<String> _titles(Map<String, Object?> s, String k) =>
    [for (final t in s[k]! as List) (t as Map)['title'] as String];

void main() {
  const saved = {'obd_device_id': 'AA:BB', 'obd_device_name': 'OBDII'};
  final sent = <Map<Object?, Object?>>[];

  setUp(() {
    sent.clear();
    SharedPreferences.setMockInitialValues(saved);
  });

  /// Simula o Kotlin: responde [carOn] ao `ready` e guarda os estados.
  void fakeKotlin(WidgetTester t, {bool carOn = false}) {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(CarBridge.channel, (call) async {
      if (call.method == 'state') sent.add(call.arguments as Map);
      return call.method == 'ready' ? carOn : null;
    });
  }

  Future<void> fromCar(WidgetTester t, String method, [Object? args]) async {
    unawaited(t.binding.defaultBinaryMessenger.handlePlatformMessage(
        CarBridge.channel.name, CarBridge.channel.codec.encodeMethodCall(MethodCall(method, args)), (_) {}));
    await t.pump();
    await t.pump();
  }

  test('títulos não mudam entre estados (senão o Android Auto fecha o app)', () async {
    final c = VehicleController(clock: () => 0);
    final off = carSnapshot(c, issue: CarIssue.noAdapter);
    await c.start(MockSource(clock: () => 0, seed: 1), runLoop: false);
    c.data
      ..speedKmh = 72
      ..coolantC = 110
      ..stftPct = 2.5
      ..milOn = true
      ..dtcCount = 5
      ..dtcs = ['P0171', 'P0300', 'P0420', 'P0101', 'P0102']
      ..dtcsRead = true;
    final on = carSnapshot(c);
    for (final k in ['drive', 'engine', 'status']) {
      expect(_titles(on, k), _titles(off, k));
    }
    final drive = on['drive']! as List;
    expect((on['gauge']! as Map)['speed'], '72');
    expect((drive[2] as Map)['level'], 'bad'); // motor a 110 °C
    expect(((on['engine']! as List)[4] as Map)['pct'], closeTo(0.1, 1e-9));
    expect(((on['engine']! as List)[4] as Map)['value'], '+2.5');
    expect(((on['status']! as List)[2] as Map)['text'], 'P0171, P0300, P0420, P0101 e mais 1');
    expect(off['needsSetup'], true);
    c.dispose();
  });

  test('sem personalização o carro recebe os itens de sempre', () async {
    final c = VehicleController(clock: () => 0);
    addTearDown(c.dispose);
    await c.start(MockSource(clock: () => 0, seed: 1), runLoop: false);
    c.data
      ..speedKmh = 72
      ..kmPerL = 11.4
      ..fuelLph = 6.2
      ..coolantC = 110
      ..batteryV = 12.1
      ..loadPct = 140
      ..throttlePct = 33
      ..intakeC = 41
      ..mapKpa = 60
      ..stftPct = 2.5
      ..ltftPct = -30;
    c.trip
      ..distanceKm = 50
      ..fuelL = 6;
    List<String> lines(String k) => [
          for (final i in (carSnapshot(c)[k]! as List).cast<Map<String, Object?>>())
            '${i['title']}|${i['value']}|${i['unit']}|${i['level']}|${(i['pct'] as double?)?.toStringAsFixed(3) ?? '-'}',
        ];
    // tirado da versão anterior ao compositor
    const drive = [
      'Consumo|11|km/l|warn|0.570',
      'Média|8.3|km/l|warn|0.417',
      'Motor|110|°C|bad|0.778',
      'Bateria|12.1|V|warn|0.220',
      'Carga|140|%|accent|1.000',
    ];
    const engine = [
      'Carga|140|%|accent|1.000',
      'Borboleta|33|%|ok|0.330',
      'Admissão|41|°C|accent|0.512',
      'MAP|60|kPa|accent|0.545',
      'Trim curto|+2.5|%|ok|0.100',
      'Trim longo|-30.0|%|bad|-1.000',
    ];
    expect(lines('drive'), [...drive, engine[1], engine[2]]);
    expect(lines('engine'), engine);
    expect(lines('engineExtra'), [drive[2], drive[3]]);
  });

  group('métricas do painel montado', () {
    tearDown(() => painelLayout.value = null);

    PanelLayout panel(List<String> ids) => PanelLayout(
          portrait: Composition(PanelGrid.portrait, [
            for (final (i, id) in ids.indexed) Block(id, BlockFormat.number, i % 4, i ~/ 4, 1, 1),
          ]),
        );

    test('uma só vem na frente, completada com as de fábrica sem repetir', () {
      expect(carDriveSelection(panel(['battery']), null),
          ['battery', 'consumption', 'avgKmPerL', 'coolant', 'load', 'throttle', 'intake']);
      expect(carDriveSelection(null, null), carDriveMetrics);
    });

    test('mais de sete: ficam as primeiras, sem velocidade, texto, repetida nem o que o carro não tem', () {
      final l = panel(['speed', 'rpm', 'rpm', 'fuelLoop', 'oilTemp', 'map', 'timing', 'o2s1', 'o2s2', 'load', 'maf', 'boost']);
      expect(carDriveSelection(l, {0x0B, 0x0C, 0x0D, 0x0E, 0x14, 0x15, 0x04, 0x10}),
          ['rpm', 'map', 'timing', 'o2s1', 'o2s2', 'load', 'maf']);
      expect(carDriveSelection(l, null), contains('oilTemp'));
    });

    test('a ordem é a de leitura, não a de inclusão', () {
      final l = PanelLayout(
        portrait: Composition(PanelGrid.portrait, const [
          Block('map', BlockFormat.number, 0, 5, 1, 1),
          Block('rpm', BlockFormat.number, 2, 0, 1, 1),
        ]),
      );
      expect(carDriveSelection(l, null).take(2), ['rpm', 'map']);
    });

    testWidgets('mudar no meio da sessão só vale na próxima', (t) async {
      fakeKotlin(t, carOn: true);
      painelLayout.value = panel(['map', 'timing']);
      final c = VehicleController();
      final b = CarBridge(c, checkBluetooth: () async => CarIssue.none, sourceFor: (_) => FakeSource());
      await b.attach();
      await t.pump(const Duration(seconds: 1));
      List<String> titles() => _titles(sent.last.cast<String, Object?>(), 'drive');
      final first = titles();
      expect(first.take(3), ['MAP', 'Avanço', 'Consumo']);
      expect(first.length, 7);

      painelLayout.value = panel(['oilTemp']);
      await t.pump(const Duration(seconds: 1));
      expect(titles(), first);

      await fromCar(t, 'carOff', false);
      await fromCar(t, 'carOn');
      await t.pump(const Duration(seconds: 1));
      expect(titles().first, 'Óleo');
      await fromCar(t, 'carOff', false);
      b.dispose();
      c.dispose();
    });
  });

  test('leitura antiga vira "--" quando a conexão cai', () async {
    final c = VehicleController(clock: () => 0);
    final src = FakeSource();
    await c.start(src, runLoop: false);
    c.data.speedKmh = 80;
    expect((carSnapshot(c)['gauge']! as Map)['speed'], '80');
    src.drop();
    expect((carSnapshot(c)['gauge']! as Map)['speed'], '--');
    c.dispose();
  });

  testWidgets('conecta sozinho no padrão, sem tela, e solta ao sair do carro', (t) async {
    fakeKotlin(t, carOn: true);
    final c = VehicleController();
    final src = FakeSource();
    final b = CarBridge(c, checkBluetooth: () async => CarIssue.none, sourceFor: (_) => src);
    await b.attach();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(c.running, true);
    expect((sent.last['gauge']! as Map)['speed'], '60');
    await fromCar(t, 'carOff', false);
    expect(src.disposed, true);
    expect(c.running, false);
    b.dispose();
    c.dispose();
  });

  testWidgets('sair do carro com o app aberto mantém a leitura', (t) async {
    fakeKotlin(t, carOn: true);
    final c = VehicleController();
    final src = FakeSource();
    final b = CarBridge(c, checkBluetooth: () async => CarIssue.none, sourceFor: (_) => src);
    await b.attach();
    await t.pump(const Duration(seconds: 1));
    await fromCar(t, 'carOff', true);
    expect(b.carOn, false);
    expect(c.running, true);
    expect(src.disposed, false);
    b.dispose();
    await c.stop();
    c.dispose();
  });

  testWidgets('insiste após falha e mantém a viagem ao reconectar', (t) async {
    fakeKotlin(t, carOn: true);
    final c = VehicleController();
    final made = <FakeSource>[];
    final b = CarBridge(c, checkBluetooth: () async => CarIssue.none, sourceFor: (_) {
      made.add(FakeSource(ok: made.isNotEmpty));
      return made.last;
    });
    await b.attach();
    await t.pump(const Duration(seconds: 1));
    expect(c.running, false);
    expect(((sent.last['status']! as List)[0] as Map)['text'], 'erro: não achou');
    await t.pump(const Duration(seconds: 10));
    expect(made.length, 2);
    expect(c.running, true);
    c.trip.distanceKm = 12;
    made.last.drop();
    await t.pump(const Duration(seconds: 10));
    expect(made.length, 3);
    expect(c.trip.distanceKm, greaterThanOrEqualTo(12));
    await c.stop(); // desconectou no celular: não volta sozinho
    await t.pump(const Duration(seconds: 20));
    expect(made.length, 3);
    b.dispose();
    c.dispose();
  });

  testWidgets('queda reconecta sozinha, conta e guarda o motivo, sem mexer nas falhas lidas', (t) async {
    final c = VehicleController();
    final made = <FakeSource>[];
    FakeSource make() {
      made.add(FakeSource(ok: made.length != 1)); // a primeira volta falha, a segunda funciona
      return made.last;
    }

    await c.start(make(), remake: make);
    c.data.dtcs = ['P0171'];
    c.data.dtcsRead = true;
    c.trip.distanceKm = 5;
    made.first.drop();
    await t.pump(const Duration(milliseconds: 100));
    expect(c.reconnecting, true);
    expect(c.drops, 1);
    expect(c.data.speedKmh, null);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(milliseconds: 100));
    expect(made.length, 2);
    expect(made.first.disposed, true);
    expect(c.reconnecting, true);
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(milliseconds: 100));
    expect(made.length, 3);
    expect(c.reconnecting, false);
    expect(c.state, ObdState.connected);
    expect(c.drops, 1);
    expect(c.data.dtcs, ['P0171']);
    expect(c.trip.distanceKm, greaterThanOrEqualTo(5));
    // desconectar de propósito durante a espera cancela a volta
    made.last.drop();
    await t.pump(const Duration(milliseconds: 100));
    await c.stop();
    await t.pump(const Duration(seconds: 30));
    expect(made.length, 3);
    c.dispose();
  });

  Future<Map<Object?, Object?>> ask(WidgetTester t, String method, [Object? args]) async {
    Object? r;
    unawaited(t.binding.defaultBinaryMessenger.handlePlatformMessage(
        CarBridge.channel.name,
        CarBridge.channel.codec.encodeMethodCall(MethodCall(method, args)),
        (d) => r = CarBridge.channel.codec.decodeEnvelope(d!)));
    await t.pump();
    await t.pump();
    return r! as Map;
  }

  BleScanDevice dev(String id, String name, int rssi) =>
      BleScanDevice(device: BluetoothDevice.fromId(id), name: name, rssi: rssi, hasFff0: false);

  testWidgets('seletor do carro: padrão no topo, OBD antes do resto, e avisos', (t) async {
    fakeKotlin(t);
    final c = VehicleController();
    var canScan = true;
    var bt = CarIssue.none;
    final b = CarBridge(c,
        checkBluetooth: () async => bt,
        canScan: () async => canScan,
        scan: () async => [dev('01', 'Fone', -40), dev('02', 'KONNWEI', -70)],
        sourceFor: (_) => FakeSource());
    await b.attach();
    final r = await ask(t, 'scan');
    expect([for (final d in r['devices']! as List) (d as Map)['id']], ['AA:BB', '02', '01']);
    canScan = false; // sem permissão de busca ainda dá para voltar ao padrão
    expect((await ask(t, 'scan'))['devices'], hasLength(1));
    SharedPreferences.setMockInitialValues({});
    expect((await ask(t, 'scan'))['error'], isNotEmpty);
    bt = CarIssue.bluetoothOff;
    expect((await ask(t, 'scan'))['error'], CarIssue.bluetoothOff.message);
    b.dispose();
    c.dispose();
  });

  testWidgets('escolher no carro passa na frente da tentativa antiga e só salva se conectar', (t) async {
    fakeKotlin(t, carOn: true);
    final c = VehicleController();
    final gate = Completer<void>();
    final asked = <String>[];
    var ok = false;
    final b = CarBridge(c, checkBluetooth: () async => CarIssue.none, sourceFor: (d) {
      asked.add(d.id);
      return d.id == 'AA:BB' ? FakeSource(gate: gate) : FakeSource(ok: ok);
    });
    await b.attach();
    await t.pump(const Duration(milliseconds: 100));
    expect(asked, ['AA:BB']);
    await fromCar(t, 'choose', {'id': 'NOVO', 'name': 'KONNWEI'});
    gate.complete(); // a tentativa antiga foi cancelada
    await t.pump(const Duration(milliseconds: 100));
    expect(asked, ['AA:BB', 'NOVO']);
    expect((await DevicePrefs.load())!.id, 'AA:BB'); // falhou: o padrão não muda
    ok = true;
    await t.pump(const Duration(seconds: 10));
    await t.pump();
    expect(asked.last, 'NOVO');
    expect(c.running, true);
    expect((await DevicePrefs.load())!.id, 'NOVO');
    b.dispose();
    await c.stop();
    c.dispose();
  });

  testWidgets('sem adaptador salvo orienta a configurar no celular', (t) async {
    SharedPreferences.setMockInitialValues({});
    fakeKotlin(t);
    final c = VehicleController();
    final b = CarBridge(c, sourceFor: (_) => fail('não devia conectar'));
    await b.attach();
    expect(b.carOn, false);
    await fromCar(t, 'carOn');
    await t.pump(const Duration(seconds: 1));
    expect(sent.last['needsSetup'], true);
    b.dispose();
    c.dispose();
  });

  testWidgets('parar durante a conexão não deixa o laço rodando', (t) async {
    final c = VehicleController();
    final gate = Completer<void>();
    final r = c.start(FakeSource(gate: gate));
    await t.pump();
    expect(c.starting, true);
    await c.stop();
    gate.complete();
    expect(await r, false);
    expect(c.starting, false);
    expect(c.running, false);
    c.dispose();
  });

  testWidgets('abrir o app com o carro já conectado cai direto no painel', (t) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final c = VehicleController();
    await t.pumpWidget(PainelApp(controller: c, autoScan: false));
    await c.start(FakeSource());
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(DashboardScreen), findsOneWidget);
    await c.stop();
    await t.pumpWidget(const SizedBox());
    c.dispose();
  });
}
