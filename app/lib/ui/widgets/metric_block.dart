import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/vehicle_controller.dart';
import '../../layout/block.dart';
import '../../metrics/history.dart';
import '../../metrics/metric.dart';
import '../theme.dart';
import 'gauge.dart';
import 'one_line.dart';

/// Um bloco do compositor: a métrica no formato pedido, enchendo o espaço que ganhar.
/// As medidas são todas frações do bloco; nada estoura, seja qual for o tamanho ou a fonte.
class MetricBlock extends StatelessWidget {
  const MetricBlock({super.key, required this.metric, required this.format, required this.controller});

  final Metric metric;
  final BlockFormat format;
  final VehicleController controller;

  @override
  Widget build(BuildContext context) {
    final r = metric.read(controller.data, controller.trip, elapsedMs: controller.tripElapsedMs);
    return Semantics(
      container: true,
      label: '${metric.full}: ${r.text} ${r.unit}'.trim(),
      excludeSemantics: true,
      child: format == BlockFormat.speedo
          ? LayoutBuilder(
              builder: (context, box) => Center(
                child: SpeedGauge(
                  speedKmh: controller.data.speedKmh,
                  rpm: controller.data.rpm,
                  size: min(box.maxWidth, box.maxHeight),
                ),
              ),
            )
          : _Card(
              color: r.level.color,
              builder: (w, h) => switch (format) {
                BlockFormat.bar => _number(w, h, r, bar: true),
                BlockFormat.arc => _dial(w, h, r, needle: false),
                BlockFormat.needle => _dial(w, h, r, needle: true),
                BlockFormat.graph => _graph(w, h, r),
                _ => _number(w, h, r),
              },
            ),
    );
  }

  /// Tamanho do rótulo num bloco de altura [h].
  static double _labelSize(double h) => (h * 0.16).clamp(10.0, 20.0);

  Widget _label(double size, {Alignment alignment = Alignment.centerLeft}) => SizedBox(
        height: size * 1.35,
        child: OneLine(metric.short, alignment: alignment, style: TextStyle(color: Palette.muted, fontSize: size)),
      );

  Widget _number(double w, double h, Reading r, {bool bar = false}) {
    final small = _labelSize(h);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(small),
        Expanded(child: _Value(r, w: w, h: h, unitSize: small)),
        if (bar)
          Padding(
            padding: EdgeInsets.only(top: h * 0.04),
            child: SizedBox(
              height: (h * 0.08).clamp(4.0, 14.0),
              child: CustomPaint(painter: _BarPainter(r.part, r.centered, r.level.color, painelTheme.value)),
            ),
          ),
      ],
    );
  }

  Widget _dial(double w, double h, Reading r, {required bool needle}) {
    final small = _labelSize(h);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(small),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final side = min(box.maxWidth, box.maxHeight * 1.1); // o arco não chega embaixo
              return Center(
                child: SizedBox(
                  width: side,
                  height: side / 1.1,
                  child: CustomPaint(
                    painter: _DialPainter(r.part, r.centered, r.level.color, painelTheme.value, needle: needle),
                    child: Align(
                      // no arco o número fica no meio; com ponteiro, embaixo do eixo
                      alignment: Alignment(0, needle ? 0.98 : 0.2),
                      child: SizedBox(
                        width: side * (needle ? 0.5 : 0.62),
                        height: side * (needle ? 0.28 : 0.44),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(r.text, maxLines: 1, style: _numberStyle(side * (needle ? 0.17 : 0.27))),
                              Text(
                                r.unit,
                                maxLines: 1,
                                style: TextStyle(color: Palette.muted, fontSize: side * 0.09, height: 1.1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _graph(double w, double h, Reading r) {
    final small = _labelSize(h);
    final chart = CustomPaint(
      size: Size.infinite,
      painter: _GraphPainter(
        List.of(controller.historyOf(metric.id)?.samples ?? const []),
        r,
        painelTheme.value,
      ),
    );
    // baixo e largo: número à esquerda, gráfico à direita; senão, um em cima do outro
    if (h < w * 0.62) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [_label(small), Expanded(child: _Value(r, w: w * 0.4, h: h, unitSize: small))],
            ),
          ),
          SizedBox(width: w * 0.03),
          Expanded(flex: 5, child: chart),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(small),
        Expanded(flex: 2, child: _Value(r, w: w, h: h * 0.6, unitSize: small)),
        SizedBox(height: h * 0.03),
        Expanded(flex: 3, child: chart),
      ],
    );
  }
}

TextStyle _numberStyle(double size) => TextStyle(
      color: Palette.txt,
      fontSize: size,
      fontStyle: painelTheme.value.numberStyle,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()], // o número não dança quando muda
      height: 1,
    );

/// Valor e unidade. Em bloco estreito a unidade vai para baixo, e o número ganha a largura toda.
class _Value extends StatelessWidget {
  const _Value(this.r, {required this.w, required this.h, required this.unitSize});
  final Reading r;
  final double w;
  final double h;
  final double unitSize;

  @override
  Widget build(BuildContext context) {
    final narrow = w < h * 1.35;
    final number = Text(r.text, maxLines: 1, style: _numberStyle(min(h * 0.46, w * (narrow ? 0.4 : 0.3))));
    final unit = Text(r.unit, maxLines: 1, style: TextStyle(color: Palette.muted, fontSize: unitSize));
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: r.unit.isEmpty
          ? number
          : narrow
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [number, unit])
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [number, SizedBox(width: unitSize * 0.3), unit],
                ),
    );
  }
}

/// O mesmo cartão do `ValueTile`: filete ao lado no clássico, em cima nos esportivos.
class _Card extends StatelessWidget {
  const _Card({required this.color, required this.builder});
  final Color color;
  final Widget Function(double w, double h) builder;

  @override
  Widget build(BuildContext context) {
    final t = painelTheme.value;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: t.panel, borderRadius: BorderRadius.circular(t.radius)),
      child: Flex(
        direction: t.isClassic ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(width: 4, height: 3, color: color),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final pad = (min(box.maxWidth, box.maxHeight) * 0.07).clamp(3.0, 12.0);
                return Padding(
                  padding: EdgeInsets.all(pad),
                  child: builder(box.maxWidth - 2 * pad, box.maxHeight - 2 * pad),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra do valor; a centrada sai do meio.
class _BarPainter extends CustomPainter {
  _BarPainter(this.part, this.centered, this.color, this.theme);
  final double? part;
  final bool centered;
  final Color color;
  final PainelTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    final track = RRect.fromRectAndRadius(Offset.zero & size, r);
    canvas.drawRRect(track, Paint()..color = theme.line);
    final p = part;
    canvas.save();
    canvas.clipRRect(track);
    if (p != null) {
      final mid = size.width / 2;
      final rect = centered
          ? Rect.fromLTRB(min(mid, mid + mid * p), 0, max(mid, mid + mid * p), size.height)
          : Rect.fromLTWH(0, 0, size.width * p, size.height);
      canvas.drawRect(rect, Paint()..color = color);
    }
    canvas.restore();
    if (centered) {
      canvas.drawRect(Rect.fromCenter(center: size.center(Offset.zero), width: 1.5, height: size.height), Paint()..color = theme.txt);
    }
  }

  @override
  bool shouldRepaint(_BarPainter o) =>
      o.part != part || o.centered != centered || o.color != color || o.theme != theme;
}

/// Mostrador de 240°: arco cheio até o valor, ou ponteiro sobre marcas.
class _DialPainter extends CustomPainter {
  _DialPainter(this.part, this.centered, this.color, this.theme, {required this.needle});
  final double? part;
  final bool centered;
  final Color color;
  final PainelTheme theme;
  final bool needle;

  static const _start = 150 * pi / 180;
  static const _span = 240 * pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2;
    final center = Offset(radius, radius);
    // a centrada vai de -1 a 1; no mostrador, zero fica no alto
    final p = part;
    final at = p == null ? null : (centered ? (p + 1) / 2 : p);
    final thick = radius * (needle ? 0.07 : 0.17);
    final rect = Rect.fromCircle(center: center, radius: radius - thick / 2);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thick
      ..color = theme.line;
    canvas.drawArc(rect, _start, _span, false, stroke);
    if (!needle) {
      if (at != null) {
        final from = centered ? 0.5 : 0.0;
        canvas.drawArc(rect, _start + _span * min(from, at), _span * (at - from).abs(), false, stroke..color = color);
      }
      if (centered) _radial(canvas, center, _start + _span / 2, radius - thick, radius, 2, theme.txt);
      return;
    }
    for (var k = 0; k <= 20; k++) {
      final major = k % 5 == 0;
      _radial(canvas, center, _start + _span * k / 20, radius * (major ? 0.72 : 0.82), radius * 0.92,
          radius * (major ? 0.035 : 0.018), major ? theme.txt : theme.muted);
    }
    if (at != null) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(_start + _span * at);
      final w = radius * 0.05;
      canvas.drawPath(
        Path()..addPolygon([Offset(-radius * 0.14, -w), Offset(radius * 0.88, -w * 0.25), Offset(radius * 0.88, w * 0.25), Offset(-radius * 0.14, w)], true),
        Paint()..color = color,
      );
      canvas.restore();
    }
    canvas.drawCircle(center, radius * 0.1, Paint()..color = theme.txt);
  }

  void _radial(Canvas canvas, Offset c, double angle, double from, double to, double width, Color color) {
    final dir = Offset(cos(angle), sin(angle));
    canvas.drawLine(c + dir * from, c + dir * to, Paint()..color = color..strokeWidth = width);
  }

  @override
  bool shouldRepaint(_DialPainter o) =>
      o.part != part || o.centered != centered || o.color != color || o.theme != theme || o.needle != needle;
}

/// O último minuto. A escala se ajusta ao que apareceu, mas nunca amplia mais que um quinto da
/// faixa do mostrador: ruído de leitura não pode parecer uma oscilação.
class _GraphPainter extends CustomPainter {
  _GraphPainter(this.samples, this.reading, this.theme);
  final List<Sample> samples;
  final Reading reading;
  final PainelTheme theme;

  /// Mais que isso sem amostra (outra página aberta) é falha, não uma reta ligando os pontos.
  static const _maxGapMs = 5000;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()
      ..color = theme.line
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height), Offset(size.width, size.height), base);
    // o consumo troca de unidade ao parar: só se compara o que está na unidade de agora
    double? valueOf(Sample s) => s.unit == reading.unit ? s.value : null;
    final values = samples.map(valueOf).nonNulls;
    if (values.isEmpty) return;
    var lo = values.reduce(min);
    var hi = values.reduce(max);
    final missing = (reading.hi - reading.lo) / 5 - (hi - lo);
    if (missing > 0) {
      lo -= missing / 2;
      hi += missing / 2;
    }
    const inset = 2.0;
    final end = samples.last.at;
    Offset point(Sample s, double v) => Offset(
          size.width * (1 - (end - s.at) / MetricHistory.windowMs),
          inset + (size.height - 2 * inset) * (1 - (v - lo) / (hi - lo)),
        );
    if (reading.centered && lo < 0 && hi > 0) {
      final y = inset + (size.height - 2 * inset) * (hi / (hi - lo));
      canvas.drawLine(Offset(0, y), Offset(size.width, y), base);
    }
    final line = Paint()
      ..color = reading.level.color
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = (size.height * 0.03).clamp(1.5, 4.0);
    final path = Path();
    var pen = false;
    var last = samples.first.at;
    for (final s in samples) {
      if (s.at - last > _maxGapMs) pen = false;
      last = s.at;
      final v = valueOf(s);
      if (v == null) {
        pen = false;
        continue;
      }
      final o = point(s, v);
      pen ? path.lineTo(o.dx, o.dy) : path.moveTo(o.dx, o.dy);
      pen = true;
    }
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawPath(path, line);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GraphPainter o) =>
      o.theme != theme ||
      o.reading.unit != reading.unit ||
      o.reading.level != reading.level ||
      o.samples.length != samples.length ||
      (samples.isNotEmpty && o.samples.last != samples.last);
}
