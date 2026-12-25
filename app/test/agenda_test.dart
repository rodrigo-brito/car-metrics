import 'package:flutter_test/flutter_test.dart';
import 'package:painel_tr4/app/vehicle_controller.dart';
import 'package:painel_tr4/data/vehicle_data.dart';
import 'package:painel_tr4/layout/block.dart';
import 'package:painel_tr4/layout/composition.dart';
import 'package:painel_tr4/layout/panel_layout.dart';
import 'package:painel_tr4/metrics/pages.dart';
import 'package:painel_tr4/obd/agenda.dart';
import 'package:painel_tr4/obd/elm_source.dart';
import 'package:painel_tr4/obd/obd_source.dart';
import 'package:painel_tr4/obd/pids.dart';

import 'fake_link.dart';

/// Cada comando gasta [cost] ms no relógio falso, como o adaptador.
class _TimedLink extends FakeLink {
  _TimedLink(super.responses);
  static const cost = 200;
  int now = 0;
  final Map<String, List<int>> at = {};

  @override
  Future<void> write(List<int> bytes) {
    now += cost;
    at.putIfAbsent(String.fromCharCodes(bytes).trim(), () => []).add(now);
    return super.write(bytes);
  }
}

/// Respostas 0100, 0120... que declaram exatamente [pids].
Map<String, String> _masks(Set<int> pids) {
  final last = pids.reduce((a, b) => a > b ? a : b);
  final all = {...pids, for (var p = 0x20; p < last; p += 0x20) p};
  return {
    for (var base = 0; base < last; base += 0x20)
      '01${ElmSource.hex2(base)}': '41${ElmSource.hex2(base)}${[
        for (var byte = 0; byte < 4; byte++)
          ElmSource.hex2([
            for (var bit = 0; bit < 8; bit++) all.contains(base + byte * 8 + bit + 1) ? 0x80 >> bit : 0,
          ].reduce((a, b) => a | b)),
      ].join()}',
  };
}

class _SpySource extends ObdSource {
  _SpySource(this.supportedPids);
  @override
  final Set<int>? supportedPids;
  @override
  ObdState get state => ObdState.connected;
  @override
  String get name => 'spy';
  @override
  Future<bool> begin() async => true;
  @override
  Future<void> update(VehicleData d) async {}
}

void main() {
  /// Roda [ms] depois da conexão e devolve o maior intervalo entre leituras de cada comando,
  /// contando do começo à primeira e da última ao fim.
  Future<(Map<String, int>, _TimedLink)> run(Set<int> supported, Set<int> wanted, {int ms = 60000}) async {
    final link = _TimedLink({...tr4Responses, '0120': 'NO DATA', ..._masks(supported)});
    final src = ElmSource(link, clock: () => link.now);
    expect(await src.begin(), isTrue);
    expect(src.supportedPids, supported);
    src.wanted = wanted;
    final d = VehicleData();
    await src.update(d); // norma e VIN
    link.at.clear();
    final start = link.now;
    while (link.now < start + ms) {
      final before = link.now;
      await src.update(d);
      if (link.now == before) link.now += 20; // o passo do controlador
    }
    return (
      {
        for (final e in link.at.entries)
          e.key: [
            for (var i = 0; i <= e.value.length; i++)
              (i == e.value.length ? link.now : e.value[i]) - (i == 0 ? start : e.value[i - 1]),
          ].reduce((a, b) => a > b ? a : b),
      },
      link,
    );
  }

  const base = {0x01, 0x03, 0x04, 0x05, 0x06, 0x07, 0x0B, 0x0C, 0x0D, 0x0F, 0x11, 0x1C, 0x21, 0x2F, 0x46, 0x5C};

  test('60 s com quatro vivas e seis lentas: ninguém passa fome', () async {
    const live = {0x04, 0x11, 0x06, 0x07};
    const slow = {0x05, 0x03, 0x21, 0x2F, 0x46, 0x5C};
    final (gap, link) = await run(base, {...live, ...slow, 0x52, 0x0E});
    for (final c in ['010C', '010D', '010B']) {
      expect(gap[c], lessThanOrEqualTo(1200), reason: c);
    }
    for (final c in ['0105', 'ATRV', '0101', '010F']) {
      expect(gap[c], lessThanOrEqualTo(14000), reason: c);
    }
    for (final p in slow) {
      expect(gap['01${ElmSource.hex2(p)}'], lessThanOrEqualTo(14000), reason: '$p');
    }
    for (final p in live) {
      expect(gap['01${ElmSource.hex2(p)}'], lessThanOrEqualTo(4000), reason: '$p');
    }
    // o carro não tem 52 nem 0E: nunca são pedidos
    expect(link.at.keys, isNot(contains('0152')));
    expect(link.at.keys, isNot(contains('010E')));
  });

  test('painel lotado de vivas não atrasa o que os alertas usam', () async {
    final live = {0x04, 0x11, 0x06, 0x07, ...extraPids.keys.where((p) => !slowReads.contains(p))};
    expect(live.length, greaterThan(15));
    final (gap, _) = await run({...base, ...live}, live);
    for (final c in ['0105', 'ATRV', '0101', '010F']) {
      expect(gap[c], lessThanOrEqualTo(14000), reason: c);
    }
    expect(gap['010C'], lessThanOrEqualTo(1200));
    for (final p in live) {
      expect(gap['01${ElmSource.hex2(p)}'], lessThanOrEqualTo(live.length * 1000 + 2000), reason: '$p');
    }
  });

  test('fora da tela só se leem os rápidos e o que alertas e consumo exigem', () async {
    final (gap, link) = await run(base, const {});
    expect(link.at.keys.toSet(), {'010C', '010D', '010B', '0105', 'ATRV', '0101', '010F'});
    expect(gap['010C'], lessThanOrEqualTo(1200));
    expect(gap['0105'], lessThanOrEqualTo(14000));
  });

  test('com MAF, o MAP só é lido se alguém quiser', () async {
    final withMaf = {...base, 0x10};
    final (_, idle) = await run(withMaf, const {}, ms: 5000);
    expect(idle.at.keys, isNot(contains('010B')));
    final (gap, _) = await run(withMaf, {0x0B}, ms: 20000);
    expect(gap['010B'], lessThanOrEqualTo(4000));
  });

  test('métrica escolhida na lista é lida logo, mesmo tendo entrado no fim da fila', () async {
    final all = {0x04, 0x11, 0x06, 0x07, ...extraPids.keys};
    final link = _TimedLink({...tr4Responses, ..._masks({...base, ...all})});
    final src = ElmSource(link, clock: () => link.now);
    await src.begin();
    final d = VehicleData();
    await src.update(d);
    Future<void> runFor(int ms) async {
      final end = link.now + ms;
      while (link.now < end) {
        final before = link.now;
        await src.update(d);
        if (link.now == before) link.now += 20;
      }
    }

    src.wanted = {0x04, 0x11, 0x06, 0x07};
    await runFor(8000);
    src.wanted = all; // a lista aberta
    await runFor(1000);
    expect(link.at['0163'], isNull);
    src.wanted = {0x04, 0x11, 0x06, 0x07, 0x63};
    final picked = link.now;
    await runFor(15000);
    expect(link.at['0163']!.first - picked, lessThan(4000));
  });

  test('ordem: nunca lido na ordem do pedido; depois o que vence primeiro', () {
    final a = ReadAgenda(slowEveryMs: 12000);
    bool can(int r) => r != 0x2F;
    for (final r in mandatoryReads) {
      a.done(r, 0);
    }
    expect(a.next(0, [0x2F, 0x04, 0x5C], can), 0x04);
    a.done(0x04, 0);
    expect(a.next(100, [0x2F, 0x04, 0x5C], can), 0x5C);
    a.done(0x5C, 100);
    expect(a.next(200, [0x04, 0x11, 0x5C], can), 0x11);
    a.done(0x11, 200);
    expect(a.next(300, [0x04, 0x11, 0x5C], can), 0x04);
    a
      ..done(0x04, 11900)
      ..done(0x11, 11950);
    expect(a.next(12000, [0x04, 0x11, 0x5C], can), 0x05);
    expect(a.next(300, const [], can), isNull);
  });

  test('leitura que falha no envio é refeita', () async {
    final link = FakeLink(tr4Responses);
    var now = 0;
    final src = ElmSource(link, clock: () => now);
    await src.begin();
    src.wanted = {0x04};
    final d = VehicleData();
    for (var i = 0; i < 4; i++) {
      now += 200;
      await src.update(d); // estáticos e os três rápidos
    }
    link.failWrites = 1;
    now += 200;
    await src.update(d);
    expect(d.loadPct, isNull);
    for (var i = 0; i < 5; i++) {
      now += 200;
      await src.update(d);
    }
    expect(d.loadPct, isNotNull);
  });

  test('pidsFor escolhe a alternativa que o carro tem', () {
    expect(pidsFor(['pedal'], {0x5A}), {0x5A});
    expect(pidsFor(['pedal'], {0x49, 0x5A}), {0x49});
    expect(pidsFor(['pedal'], null), {0x49});
    expect(pidsFor(['boost'], {0x0B}), {0x0B});
    expect(pidsFor(['boost'], {0x0B, 0x33}), {0x0B, 0x33});
    expect(pidsFor(['torque', 'nao_existe'], {0x62}), isEmpty);
  });

  test('a página aberta e o carro ligado definem o que é desejado', () async {
    final c = VehicleController(clock: () => 0);
    final src = _SpySource(null);
    await c.start(src, runLoop: false);
    Future<Set<int>> wanted() async {
      await c.tick();
      return src.wanted;
    }

    expect(await wanted(), containsAll([0x04, 0x11]));
    expect(await wanted(), isNot(contains(0x14)));
    c.goToPage(1);
    expect(await wanted(), containsAll([0x14, 0x15, 0x06, 0x07, 0x0E, 0x03]));
    c.goToPage(2);
    expect(await wanted(), {0x21});
    c.goToPage(3);
    expect(await wanted(), isEmpty);
    c.carActive = true;
    expect(await wanted(), containsAll([0x04, 0x11, 0x14, 0x06]));

    // painel montado só com a admissão: o celular lê só ela, e o carro continua com as dele
    addTearDown(() => painelLayout.value = null);
    painelLayout.value = PanelLayout(
      portrait: Composition(PanelGrid.portrait, const [Block('intake', BlockFormat.number, 0, 0, 1, 1)]),
    );
    c.goToPage(0);
    expect(await wanted(), containsAll([0x04, 0x11, 0x14, 0x0F]));
    c.carActive = false;
    expect(await wanted(), {0x0F});
    c.dispose();
  });
}
