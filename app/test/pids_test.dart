import 'package:flutter_test/flutter_test.dart';
import 'package:painel_tr4/app/vehicle_controller.dart';
import 'package:painel_tr4/data/vehicle_data.dart';
import 'package:painel_tr4/obd/elm_source.dart';
import 'package:painel_tr4/obd/mock_source.dart';
import 'package:painel_tr4/obd/pids.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_link.dart';

void main() {
  // pid: (bytes de dados, valor da fórmula de METRICAS.md feito à mão)
  const samples = <int, (List<int>, double)>{
    0x08: ([0x8A], 7.8125), // (138-128)*100/128
    0x09: ([0x40], -50), // (64-128)*100/128
    0x0A: ([0x64], 300), // 3*100
    0x1F: ([0x0E, 0x8D], 3725), // 14*256+141
    0x22: ([0x10, 0x00], 323.584), // 0,079*4096
    0x23: ([0x07, 0xD0], 20000), // 10*2000
    0x24: ([0x80, 0x00, 0x40, 0x00], 1), // 2*32768/65536
    0x2C: ([0xFF], 100),
    0x2E: ([0x33], 20), // 5100/255
    0x31: ([0x04, 0xE2], 1250),
    0x33: ([0x5C], 92),
    0x34: ([0x70, 0x00, 0x80, 0x00], 0.875), // 2*28672/65536
    0x3C: ([0x11, 0x94], 410), // 4500/10-40
    0x42: ([0x37, 0x78], 14.2), // 14200/1000
    0x43: ([0x00, 0xFF], 100), // 100*255/255
    0x44: ([0x80, 0x00], 1),
    0x45: ([0x33], 20),
    0x46: ([0x41], 25), // 65-40
    0x49: ([0x66], 40), // 10200/255
    0x4C: ([0x00], 0),
    0x52: ([0x33], 20),
    0x5A: ([0xCC], 80), // 20400/255
    0x5B: ([0x99], 60), // 15300/255
    0x5C: ([0x82], 90), // 130-40
    0x5E: ([0x00, 0x64], 5), // 100/20
    0x62: ([0xAF], 50), // 175-125
    0x63: ([0x00, 0xC8], 200),
    0xA6: ([0x00, 0x12, 0xD6, 0x87], 123456.7), // 1234567/10
  };

  test('cada PID novo converte pela fórmula', () {
    expect(samples.keys.toSet(), extraPids.keys.toSet());
    samples.forEach((pid, s) {
      expect(extraPids[pid]!.decode(s.$1), closeTo(s.$2, 1e-6), reason: '0x${ElmSource.hex2(pid)}');
    });
  });

  test('resposta curta dá null, sem exceção', () {
    extraPids.forEach((pid, spec) {
      for (var n = 0; n < spec.bytes; n++) {
        expect(spec.decode(List.filled(n, 0x10)), isNull, reason: '0x${ElmSource.hex2(pid)} com $n bytes');
      }
    });
  });

  group('máscaras de suporte', () {
    Future<(ElmSource, FakeLink)> connect(Map<String, String> masks) async {
      final link = FakeLink({...tr4Responses, ...masks});
      final src = ElmSource(link, clock: () => 0);
      expect(src.supportedPids, isNull);
      expect(await src.begin(), isTrue);
      return (src, link);
    }

    test('segue a corrente até 01A0', () async {
      final (src, link) = await connect({
        '0120': '412000000001',
        '0140': '414000000011', // 5C e o próximo bloco
        '0160': '416060000001', // 62 e 63
        '0180': '418000000001',
        '01A0': '41A004000001', // A6; o bit de C0 não é seguido
      });
      expect(link.sent, containsAllInOrder(['0100', '0120', '0140', '0160', '0180', '01A0', 'ATDPN']));
      expect(link.sent, isNot(contains('01C0')));
      expect(src.supportedPids, containsAll([0x0C, 0x5C, 0x62, 0x63, 0xA6]));
      expect(src.supportedPids!.where((p) => p % 0x20 == 0), isEmpty);
      expect(src.has(0x61), isFalse);
    });

    test('para no primeiro bloco sem continuação', () async {
      final (src, link) = await connect({'0120': '412000000001', '0140': '414000000010'});
      expect(link.sent, isNot(contains('0160')));
      expect(src.supportedPids, contains(0x5C));
      expect(src.supportedPids, isNot(contains(0x62)));
    });

    test('bloco que não respondeu a tempo não vira "o carro não tem"', () async {
      final (src, _) = await connect({'0120': ''});
      expect(src.state, ObdState.connected);
      expect(src.supportedPids, isNull);
      expect(src.has(0x0C), isTrue);
    });

    test('bloco sem resposta não inventa PIDs', () async {
      final (src, link) = await connect({'0120': 'NO DATA'});
      expect(link.sent, isNot(contains('0140')));
      expect(src.supportedPids!.every((p) => p < 0x20), isTrue);
    });
  });

  test('os PIDs do último carro voltam ao abrir o app; os da simulação não são guardados', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    var now = 0;
    final a = VehicleController(clock: () => now);
    await a.loadLastCar();
    expect(a.supportedPids, isNull);

    await a.start(MockSource(clock: () => now, seed: 1), runLoop: false);
    now += 100;
    await a.tick();
    expect(a.supportedPids, contains(0x5C));
    await a.stop();
    expect(a.supportedPids, isNull);

    await a.start(ElmSource(FakeLink(tr4Responses), clock: () => now), runLoop: false);
    now += 100;
    await a.tick();
    final tr4 = a.supportedPids;
    expect(tr4, contains(0x0B));
    await a.stop();
    expect(a.supportedPids, tr4);
    await Future<void>.delayed(Duration.zero);

    final b = VehicleController();
    await b.loadLastCar();
    expect(b.supportedPids, tr4);
    a.dispose();
    b.dispose();
  });

  test('queda e troca de carro apagam os valores extras', () {
    final d = VehicleData()..extra[0x5C] = 90;
    d.clearReadings();
    expect(d.extra, isEmpty);
    d.extra[0x5C] = 90;
    d.reset();
    expect(d.extra, isEmpty);
  });
}
