import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:painel_tr4/app/layout_prefs.dart';
import 'package:painel_tr4/layout/block.dart';
import 'package:painel_tr4/layout/composition.dart';
import 'package:painel_tr4/layout/panel_layout.dart';
import 'package:painel_tr4/metrics/catalog.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _n = BlockFormat.number;

Composition _portrait(List<Block> blocks) => Composition(PanelGrid.portrait, blocks);

/// Composição válida ao acaso: tamanhos entre o mínimo e 4×4, enchendo até [fill] células.
Composition _random(Random rnd, PanelGrid grid) {
  var c = Composition(grid, const []);
  final tries = 4 + rnd.nextInt(60);
  for (var i = 0; i < tries; i++) {
    final m = metricCatalog[rnd.nextInt(metricCatalog.length)];
    final formats = BlockFormat.values.where((f) => f.accepts(m)).toList();
    final f = formats[rnd.nextInt(formats.length)];
    final b = Block(
      m.id,
      f,
      rnd.nextInt(grid.cols),
      rnd.nextInt(grid.rows),
      f.minCols + rnd.nextInt(Block.maxSpan + 1 - f.minCols),
      f.minRows + rnd.nextInt(Block.maxSpan + 1 - f.minRows),
    );
    final next = Composition(grid, [...c.blocks, b]);
    if (next.isValid) c = next;
  }
  return c;
}

void main() {
  group('validade', () {
    test('fora da grade, sobreposto, pequeno demais, grande demais, formato recusado', () {
      expect(_portrait(const [Block('load', _n, 3, 7, 1, 1)]).isValid, isTrue);
      expect(_portrait(const [Block('load', _n, 4, 0, 1, 1)]).isValid, isFalse);
      expect(_portrait(const [Block('load', _n, 0, -1, 1, 1)]).isValid, isFalse);
      expect(_portrait(const [Block('load', _n, 0, 0, 2, 2), Block('rpm', _n, 1, 1, 1, 1)]).isValid, isFalse);
      expect(_portrait(const [Block('load', BlockFormat.arc, 0, 0, 2, 1)]).isValid, isFalse);
      expect(_portrait(const [Block('load', _n, 0, 0, 1, 5)]).isValid, isFalse);
      expect(_portrait(const [Block('load', BlockFormat.speedo, 0, 0, 3, 3)]).isValid, isFalse);
      expect(_portrait(const [Block('fuelLoop', BlockFormat.bar, 0, 0, 2, 1)]).isValid, isFalse);
      expect(_portrait(const [Block('fuelLoop', _n, 0, 0, 2, 1)]).isValid, isTrue);
      expect(_portrait(const [Block('nao_existe', _n, 0, 0, 1, 1)]).isValid, isFalse);
    });
  });

  group('mover', () {
    final c = _portrait(const [
      Block('speed', _n, 0, 0, 2, 2),
      Block('rpm', _n, 2, 0, 2, 2),
      Block('load', _n, 0, 2, 1, 1),
      Block('map', _n, 1, 2, 1, 1),
    ]);

    test('área livre: move', () {
      final r = c.move(0, 1, 5)!;
      expect((r.blocks[0].col, r.blocks[0].row), (1, 5));
      expect(r.blocks.skip(1), c.blocks.skip(1));
    });

    test('área livre que cruza a própria origem: move', () {
      final solo = _portrait(const [Block('speed', _n, 0, 0, 2, 2)]);
      expect(solo.move(0, 1, 1)!.blocks.single, const Block('speed', _n, 1, 1, 2, 2));
    });

    test('um só bloco que cabe na origem: troca', () {
      final r = c.move(0, 2, 0)!;
      expect(r.blocks[0], const Block('speed', _n, 2, 0, 2, 2));
      expect(r.blocks[1], const Block('rpm', _n, 0, 0, 2, 2));
      expect(r.isValid, isTrue);
    });

    test('grande sobre pequeno: o pequeno vai para a origem', () {
      final two = _portrait(const [Block('speed', _n, 0, 0, 2, 2), Block('load', _n, 3, 5, 1, 1)]);
      final r = two.move(0, 2, 4)!;
      expect(r.blocks[1], const Block('load', _n, 0, 0, 1, 1));
    });

    test('pequeno sobre grande que não cabe na origem: volta', () {
      expect(c.move(2, 0, 0), isNull);
    });

    test('dois blocos no destino: volta', () {
      expect(c.move(1, 0, 2), isNull);
    });

    test('fora da grade: volta', () {
      expect(c.move(0, 3, 0), isNull);
      expect(c.move(0, 0, 7), isNull);
      expect(c.move(0, -1, 0), isNull);
    });

    test('a troca que faria os dois se cruzarem: volta', () {
      final near = _portrait(const [Block('speed', _n, 0, 0, 2, 2), Block('rpm', _n, 2, 0, 2, 2)]);
      expect(near.move(0, 1, 0), isNull);
    });
  });

  test('seta: anda até o primeiro lugar permitido, mesmo com a grade cheia', () {
    // consumo e média, 2×1 lado a lado: um passo só cruzaria os dois
    final r = initialComposition.nudge(1, 1, 0)!;
    expect((r.blocks[1].col, r.blocks[2].col), (2, 0));
    expect(r.isValid, isTrue);
    expect(initialComposition.nudge(1, -1, 0), isNull, reason: 'já está na borda');
    expect(initialComposition.nudge(0, 0, 1), isNull, reason: 'o velocímetro não tem com quem trocar');
    final free = _portrait(const [Block('load', _n, 0, 0, 1, 1)]);
    expect(free.nudge(0, 0, 1)!.blocks.single.row, 1);
  });

  test('redimensionar respeita mínimo, máximo, borda e vizinhos', () {
    final c = _portrait(const [Block('load', BlockFormat.arc, 0, 0, 2, 2), Block('rpm', _n, 3, 0, 1, 1)]);
    expect(c.resize(0, 3, 4)!.blocks[0], const Block('load', BlockFormat.arc, 0, 0, 3, 4));
    expect(c.resize(0, 4, 2), isNull, reason: 'vizinho');
    expect(c.resize(0, 1, 2), isNull, reason: 'mínimo do arco');
    expect(c.resize(0, 2, 5), isNull, reason: 'máximo');
    expect(c.resize(1, 2, 1), isNull, reason: 'borda');
  });

  test('incluir: na célula pedida, no primeiro lugar livre, ou não cabe', () {
    final c = _portrait(const [Block('speed', _n, 0, 0, 4, 1)]);
    expect(c.add('load', BlockFormat.arc)!.blocks.last, const Block('load', BlockFormat.arc, 0, 1, 2, 2));
    expect(c.add('load', _n, at: (3, 7))!.blocks.last, const Block('load', _n, 3, 7, 1, 1));
    // na última coluna e linha, o arco recua para caber cobrindo a célula tocada
    expect(c.add('load', BlockFormat.arc, at: (3, 7))!.blocks.last, const Block('load', BlockFormat.arc, 2, 6, 2, 2));
    expect(c.add('load', _n, at: (0, 0)), isNull);
    expect(c.add('fuelLoop', BlockFormat.bar), isNull);
    expect(initialComposition.add('rpm', _n), isNull, reason: 'cheia');
  });

  test('remover abre as células', () {
    final r = initialComposition.remove(0);
    expect(r.blocks.length, initialComposition.blocks.length - 1);
    expect(r.emptyCells.length, 16);
    expect(r.indexAt(0, 0), isNull);
  });

  test('trocar a métrica mantém o formato se der; senão vira número', () {
    final c = _portrait(const [Block('speed', BlockFormat.speedo, 0, 0, 3, 3), Block('load', BlockFormat.bar, 0, 3, 2, 1)]);
    expect(c.withMetric(1, 'throttle')!.blocks[1].format, BlockFormat.bar);
    expect(c.withMetric(1, 'fuelLoop')!.blocks[1].format, _n);
    expect(c.withMetric(0, 'rpm')!.blocks[0], const Block('rpm', _n, 0, 0, 3, 3));
    expect(c.withMetric(0, 'nao_existe'), isNull);
  });

  test('trocar o formato cresce até o mínimo, para onde houver espaço', () {
    final corner = _portrait(const [Block('load', _n, 3, 7, 1, 1)]);
    expect(corner.withFormat(0, BlockFormat.arc)!.blocks.single, const Block('load', BlockFormat.arc, 2, 6, 2, 2));
    final free = _portrait(const [Block('load', _n, 0, 0, 1, 1)]);
    expect(free.withFormat(0, BlockFormat.arc)!.blocks.single, const Block('load', BlockFormat.arc, 0, 0, 2, 2));
    final big = _portrait(const [Block('load', BlockFormat.arc, 0, 0, 3, 3)]);
    expect(big.withFormat(0, BlockFormat.bar)!.blocks.single.cols, 3, reason: 'não encolhe');
    final last = initialComposition.blocks.length - 1;
    expect(initialComposition.withFormat(last, BlockFormat.arc), isNull, reason: 'sem espaço');
    expect(free.withFormat(0, BlockFormat.speedo), isNull, reason: 'não é velocidade');
  });

  group('empacotador', () {
    test('a composição inicial entra inteira nas duas grades, com o velocímetro à esquerda', () {
      expect(initialComposition.isValid, isTrue);
      expect(initialComposition.emptyCells, isEmpty);
      final wide = initialComposition.packedInto(PanelGrid.landscape);
      expect(wide.isValid, isTrue);
      expect(wide.emptyCells, isEmpty);
      expect(wide.blocks.first, const Block('speed', BlockFormat.speedo, 0, 0, 4, 4));
      expect(wide.blocks.length, initialComposition.blocks.length);
      for (final (i, b) in wide.blocks.indexed) {
        final a = initialComposition.blocks[i];
        expect((b.metricId, b.cols, b.rows), (a.metricId, a.cols, a.rows));
      }
    });

    test('32 blocos 1×1 cabem todos', () {
      final full = _portrait([
        for (var i = 0; i < 32; i++) Block(metricCatalog[i].id, _n, i % 4, i ~/ 4, 1, 1),
      ]);
      expect(full.packedInto(PanelGrid.landscape).blocks.length, 32);
    });

    test('encolhe do último para o primeiro antes de deixar de fora', () {
      // na paisagem, os dois 3×3 e o 1×4 não deixam lugar para o 4×2
      final c = _portrait(const [
        Block('speed', _n, 0, 0, 3, 3),
        Block('rpm', _n, 0, 3, 3, 3),
        Block('load', _n, 0, 6, 4, 2),
        Block('map', _n, 3, 0, 1, 4),
      ]);
      expect(c.isValid, isTrue);
      final wide = c.packedInto(PanelGrid.landscape);
      expect(wide.isValid, isTrue);
      expect(wide.blocks.map((b) => b.metricId).toSet(), {'speed', 'rpm', 'load', 'map'});
      final speed = wide.blocks.firstWhere((b) => b.metricId == 'speed');
      expect((speed.cols, speed.rows), (3, 3), reason: 'o primeiro não encolhe');
      final load = wide.blocks.firstWhere((b) => b.metricId == 'load');
      expect((load.cols, load.rows), (1, 1), reason: 'o último encolhe');
    });

    test('500 composições ao acaso: sempre válida, sem inventar nem repetir', () {
      final rnd = Random(42);
      var whole = 0;
      for (var i = 0; i < 500; i++) {
        final from = i.isEven ? PanelGrid.portrait : PanelGrid.landscape;
        final to = i.isEven ? PanelGrid.landscape : PanelGrid.portrait;
        final c = _random(rnd, from);
        final p = c.packedInto(to);
        expect(p.isValid, isTrue, reason: '$c -> $p');
        final left = [for (final b in c.blocks) '${b.metricId}/${b.format.name}'];
        for (final b in p.blocks) {
          expect(left.remove('${b.metricId}/${b.format.name}'), isTrue, reason: '$c -> $p');
        }
        if (left.isEmpty) whole++;
      }
      expect(whole, greaterThan(450), reason: 'deixar bloco de fora tem de ser exceção');
    });
  });

  group('gravação', () {
    test('ida e volta', () {
      final wide = initialComposition.packedInto(PanelGrid.landscape).remove(3);
      final both = PanelLayout(portrait: initialComposition, landscape: wide);
      expect(PanelLayout.decode(both.encode()), both);
      final one = PanelLayout(portrait: initialComposition);
      expect(PanelLayout.decode(one.encode()), one);
    });

    test('corrompido, de outra versão ou vazio vira o de fábrica', () {
      for (final t in [null, '', '{', '[]', '7', 'null', '{"v":2,"portrait":[]}', '{"v":1}', '{"v":1,"portrait":5}',
          '{"v":1,"portrait":[]}', '{"v":1,"portrait":[null,3,{"m":"rpm"}]}']) {
        expect(PanelLayout.decode(t), isNull, reason: '$t');
      }
    });

    test('bloco desconhecido, inválido ou sobreposto cai sozinho', () {
      Map<String, Object> b(String m, String f, int c, int r, int w, int h) =>
          {'m': m, 'f': f, 'c': c, 'r': r, 'w': w, 'h': h};
      final d = PanelLayout.decode(jsonEncode({
        'v': 1,
        'portrait': [
          b('rpm', 'number', 0, 0, 1, 1),
          b('do_futuro', 'number', 1, 0, 1, 1),
          b('load', 'holograma', 2, 0, 1, 1),
          b('load', 'arc', 0, 1, 1, 1),
          b('load', 'number', 3, 7, 2, 1),
          b('map', 'number', 0, 0, 2, 2),
          b('map', 'number', 2, 2, 2, 2),
        ],
      }))!;
      expect(d.portrait!.blocks, const [Block('rpm', _n, 0, 0, 1, 1), Block('map', _n, 2, 2, 2, 2)]);
    });

    test('a orientação nunca editada segue a outra; editada, fica com a sua', () {
      expect(const PanelLayout().forGrid(PanelGrid.portrait), initialComposition);
      final mine = _portrait(const [Block('rpm', _n, 2, 5, 2, 2)]);
      final l = const PanelLayout().withComposition(mine);
      expect(l.forGrid(PanelGrid.landscape).blocks.single, const Block('rpm', _n, 0, 0, 2, 2));
      final wide = Composition(PanelGrid.landscape, const [Block('map', _n, 7, 3, 1, 1)]);
      final both = l.withComposition(wide);
      expect(both.forGrid(PanelGrid.landscape), wide);
      expect(both.forGrid(PanelGrid.portrait), mine);
      expect(both.withComposition(Composition(PanelGrid.landscape, const [])).landscape, isNull);
      // editou só deitado: em pé aparecem as mesmas métricas
      expect(const PanelLayout().withComposition(wide).forGrid(PanelGrid.portrait).blocks.single.metricId, 'map');
    });

    test('preferências: salva, relê e restaura o padrão', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      addTearDown(() => painelLayout.value = null);
      SharedPreferences.setMockInitialValues({});
      await LayoutPrefs.load();
      expect(painelLayout.value, isNull);
      final l = PanelLayout(portrait: initialComposition.remove(2));
      await LayoutPrefs.save(l);
      painelLayout.value = null;
      await LayoutPrefs.load();
      expect(painelLayout.value, l);
      await LayoutPrefs.save(null);
      expect(painelLayout.value, isNull);
      await LayoutPrefs.load();
      expect(painelLayout.value, isNull);
    });
  });
}
