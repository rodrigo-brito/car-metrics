import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:painel_tr4/app/vehicle_controller.dart';
import 'package:painel_tr4/data/vehicle_data.dart';
import 'package:painel_tr4/l10n/strings.dart';
import 'package:painel_tr4/metrics/catalog.dart';
import 'package:painel_tr4/metrics/metric.dart';
import 'package:painel_tr4/ui/levels.dart';
import 'package:painel_tr4/ui/pages/drive_page.dart';
import 'package:painel_tr4/ui/widgets/bars.dart';
import 'package:painel_tr4/ui/widgets/tile.dart';

VehicleData _data({double speed = 60}) => VehicleData()
  ..rpm = 2400
  ..speedKmh = speed
  ..coolantC = 92
  ..intakeC = 35
  ..mafGs = 12.34
  ..loadPct = 41
  ..throttlePct = 22
  ..fuelPct = 60
  ..batteryV = 13.94
  ..mapKpa = 45
  ..timingDeg = 12
  ..stftPct = -1.6
  ..ltftPct = 9.4
  ..o2s1V = 0.45
  ..o2s2V = 0.62
  ..fuelSystem = 2
  ..distMilKm = 0
  ..fuelLph = 5.27
  ..kmPerL = 11.4;

TripData _trip() => TripData()
  ..distanceKm = 12.34
  ..fuelL = 1.5
  ..maxSpeed = 97
  ..startMs = 1000
  ..movingMs = 900000;

void main() {
  // os do METRICAS.md: perder ou renomear um quebra painéis já salvos
  const published = {
    'speed', 'rpm', 'map', 'maf', 'coolant', 'battery', 'intake', 'load', 'throttle', 'timing', //
    'trimShort', 'trimLong', 'o2s1', 'o2s2', 'fuelLevel', 'distMil', 'fuelLoop', 'consumption', 'kmPerL',
    'fuelLph', 'avgKmPerL', 'avgSpeed', 'maxSpeed', 'tripDistance', 'tripFuel', 'tripTime',
  };

  Reading read(String id, VehicleData d, TripData t, {int? elapsedMs}) =>
      metricById(id)!.read(d, t, elapsedMs: elapsedMs);

  test('ids únicos, e nenhum dos publicados sumiu', () {
    final ids = metricCatalog.map((m) => m.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(ids.toSet().containsAll(published), isTrue);
    expect(metricById('nao_existe'), isNull);
  });

  test('nomes e grupos preenchidos nos três idiomas, sem sobras', () {
    for (final s in Strings.all) {
      expect(s.metrics.keys.toSet(), metricCatalog.map((m) => m.id).toSet(), reason: s.code);
      for (final e in s.metrics.entries) {
        expect(e.value.short.trim(), isNotEmpty, reason: '${s.code} ${e.key}');
        expect(e.value.full.trim(), isNotEmpty, reason: '${s.code} ${e.key}');
      }
      expect(s.metrics.values.map((n) => n.full).toSet().length, s.metrics.length, reason: 'nome repetido em ${s.code}');
      expect(s.metricGroups.keys.toSet(), MetricGroup.values.map((g) => g.name).toSet(), reason: s.code);
    }
  });

  test('sem leitura: "--", apagada, faixa válida', () {
    // a viagem começa em zero, não vazia
    const zeroAtStart = {'maxSpeed', 'tripDistance', 'tripFuel'};
    for (final m in metricCatalog) {
      final r = m.read(VehicleData(), TripData());
      expect(r.hi, greaterThan(r.lo), reason: m.id);
      if (zeroAtStart.contains(m.id)) continue;
      expect(r.text, '--', reason: m.id);
      expect(r.level, Level.muted, reason: m.id);
      expect(r.part, isNull, reason: m.id);
    }
  });

  test('com leitura: texto preenchido e parte dentro da faixa', () {
    for (final m in metricCatalog) {
      final r = m.read(_data(), _trip(), elapsedMs: 65000);
      expect(r.text, isNot('--'), reason: m.id);
      expect(r.level, isNot(Level.muted), reason: m.id);
      if (m.isText) {
        expect(r.value, isNull, reason: m.id);
      } else {
        expect(r.unit, isNotEmpty, reason: m.id);
        expect(r.part, inInclusiveRange(r.centered ? -1 : 0, 1), reason: m.id);
      }
    }
    expect(read('tripTime', _data(), _trip(), elapsedMs: 65000).text, '00:01:05');
  });

  test('centrada enche a partir do meio, e a parte não passa do fim', () {
    final d = _data()..stftPct = -12.5;
    expect(read('trimShort', d, _trip()).part, -0.5);
    d.stftPct = 90;
    expect(read('trimShort', d, _trip()).part, 1);
    d.coolantC = 20;
    expect(read('coolant', d, _trip()).part, 0);
  });

  test('consumo troca unidade, faixa e nível quando o carro para', () {
    final moving = read('consumption', _data(), _trip());
    expect((moving.text, moving.unit, moving.hi, moving.level), ('11', 'km/l', 20, Level.warn));
    final stopped = read('consumption', _data(speed: 0), _trip());
    expect((stopped.text, stopped.unit, stopped.hi, stopped.level), ('5.3', 'l/h', 10, Level.accent));
  });

  for (final speed in [60.0, 0.0]) {
    testWidgets('mesmo texto e cor da página Dirigir a $speed km/h', (tester) async {
      final c = VehicleController();
      addTearDown(c.dispose);
      final d = _data(speed: speed);
      c.data
        ..speedKmh = d.speedKmh
        ..coolantC = d.coolantC
        ..batteryV = d.batteryV
        ..loadPct = d.loadPct
        ..throttlePct = d.throttlePct
        ..fuelLph = d.fuelLph
        ..kmPerL = d.kmPerL;
      c.trip
        ..distanceKm = 12.34
        ..fuelL = 1.5
        ..maxSpeed = 97;
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: DrivePage(controller: c))));

      Reading of(String id) => read(id, c.data, c.trip);
      for (final id in ['consumption', 'avgKmPerL', 'coolant', 'battery']) {
        final label = metricById(id)!.short;
        final tile = tester.widget<ValueTile>(find.byWidgetPredicate((w) => w is ValueTile && w.label == label));
        final r = of(id);
        expect((tile.value, tile.unit, tile.accent), (r.text, r.unit, r.level.color), reason: id);
        if (tile.barPct != null) expect(tile.barPct! / 100, closeTo(r.part!, 1e-9), reason: id);
      }
      // carga e borboleta: "41%"; rodapé: "12.3 km"
      for (final id in ['load', 'throttle']) {
        expect(find.text(metricById(id)!.short), findsOneWidget, reason: id);
        expect(find.text('${of(id).text}%'), findsOneWidget, reason: id);
      }
      for (final id in ['tripDistance', 'tripFuel', 'maxSpeed']) {
        expect(find.text(metricById(id)!.short), findsOneWidget, reason: id);
        expect(find.text('${of(id).text} ${of(id).unit}'), findsOneWidget, reason: id);
      }
      final bars = tester.widgetList<HBar>(find.descendant(of: find.byType(LoadCard), matching: find.byType(HBar)));
      expect(bars.map((b) => b.color), [of('load').level.color, of('throttle').level.color]);
    });
  }
}
