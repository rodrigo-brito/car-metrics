import 'dart:math';

import 'package:flutter/material.dart';

import '../format.dart';
import '../theme.dart';

/// Fundo de escala do conta-giros e do velocímetro de ponteiro (Clubsport).
const double dialMaxRpm = 7000;
const double dialMaxSpeed = 240;

/// Os mostradores esportivos. Tudo é desenhado num quadro de -100 a 100 nos dois eixos e
/// ampliado para o tamanho pedido. `PainelArt.kt` repete estes desenhos com as MESMAS
/// medidas e cores para o Android Auto: mudou aqui, mude lá.
class SportDialPainter extends CustomPainter {
  SportDialPainter(this.theme, {required this.speedKmh, required this.rpm});
  final PainelTheme theme;
  final double? speedKmh;
  final double? rpm;

  double get _rpm => (rpm ?? 0).clamp(0, dialMaxRpm).toDouble();
  String get _speedText => fmt(speedKmh, 0);
  String get _rpmText => fmt(rpm, 0);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.shortestSide / 200);
    switch (theme.dial) {
      case DialStyle.track:
        _track(canvas);
      case DialStyle.formula:
        _formula(canvas);
      case DialStyle.neon:
        _neon(canvas);
      case DialStyle.retro:
        _retro(canvas);
      case DialStyle.clubsport:
        _clubsport(canvas);
      case DialStyle.classic:
        break; // desenhado em gauge.dart
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SportDialPainter old) => old.theme != theme || old.speedKmh != speedKmh || old.rpm != rpm;

  /// Pista: conta-giros de ponteiro vermelho, velocidade no centro.
  void _track(Canvas c) {
    const red = Color(0xFFFF2A2A);
    const ink = Color(0xFFF4F4F6);
    double at(num v) => 135 + 270 * v / dialMaxRpm;
    c.drawCircle(Offset.zero, 98, _fill(const Color(0xFF141418)));
    c.drawCircle(Offset.zero, 97, _stroke(const Color(0xFF3A3A42), 2));
    _arc(c, 90, at(6000), at(7000), red, 8);
    for (var v = 0; v <= 7000; v += 250) {
      final major = v % 1000 == 0;
      final color = v < 6000 ? ink : (major ? Colors.white : red);
      _tick(c, at(v), major ? 78 : 86, 94, color, major ? 3 : 1.2);
    }
    for (var k = 0; k <= 7; k++) {
      _text(c, '$k', _polar(66, at(k * 1000)), 17, k >= 6 ? const Color(0xFFFF4A4A) : ink);
    }
    _needle(c, at(_rpm), 40, 90, 3.6, red);
    c.drawCircle(Offset.zero, 46, _fill(const Color(0xFF0A0A0C)));
    c.drawCircle(Offset.zero, 46, _stroke(red, 2.5));
    _text(c, _speedText, const Offset(0, -5), 50, Colors.white, room: 80);
    _text(c, 'km/h', const Offset(0, 25), 11, theme.muted, bold: false);
    _text(c, '$_rpmText rpm', const Offset(0, 80), 13, ink);
  }

  /// Fórmula: visor de volante, com luzes de troca de marcha e barra de rpm.
  void _formula(Canvas c) {
    const face = Color(0xFF0C1424);
    const red = Color(0xFFFF3030);
    final box = RRect.fromRectAndRadius(const Rect.fromLTRB(-98, -82, 98, 82), const Radius.circular(14));
    c.drawRRect(box, _fill(face));
    c.drawRRect(box, _stroke(const Color(0xFF24385E), 2));
    for (var k = 0; k < 15; k++) {
      final color = k < 7 ? const Color(0xFF19E068) : (k < 12 ? red : const Color(0xFF3D8BFF));
      final on = _rpm >= 2000 + 335 * k;
      c.drawCircle(Offset(-84 + 12.0 * k, -64), 4.8, _fill(on ? color : Color.lerp(color, face, 0.8)!));
    }
    _text(c, _speedText, const Offset(0, -5), 92, Colors.white, room: 170);
    _text(c, 'km/h', const Offset(0, 41), 13, theme.muted, bold: false);
    const r = Radius.circular(3);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-88, 54, 176, 19), r), _fill(const Color(0xFF182640)));
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-88, 54, 176 * _rpm / dialMaxRpm, 19), r),
      _fill(const Color(0xFF2A6FDB)),
    );
    c.drawRect(const Rect.fromLTWH(-88 + 176 * 6 / 7, 75, 176 / 7, 2.5), _fill(red));
    _text(c, 'RPM', const Offset(-81, 63.5), 11, Colors.white, align: -1);
    _text(c, _rpmText, const Offset(81, 63.5), 14, Colors.white, align: 1);
  }

  /// Neon: anel de 60 traços que acendem do ciano ao rosa, com brilho em volta.
  void _neon(Canvas c) {
    c.drawCircle(Offset.zero, 98, _fill(const Color(0xFF0E0620)));
    const n = 60;
    final glow = Paint()
      ..strokeWidth = 7
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    for (var k = 0; k < n; k++) {
      final t = (k + 0.5) / n;
      final a = 120 + 300 * t;
      final redline = t >= 6 / 7;
      if (t * dialMaxRpm > _rpm) {
        _tick(c, a, 78, 95, redline ? const Color(0xFF55152F) : const Color(0xFF2C1B4E), 4.4);
        continue;
      }
      final color = redline
          ? const Color(0xFFFF3355)
          : Color.lerp(const Color(0xFF22E6FF), const Color(0xFFFF4FD8), t * 7 / 6)!;
      c.drawLine(_polar(78, a), _polar(95, a), glow..color = color.withValues(alpha: 0.5));
      _tick(c, a, 78, 95, color, 4.4);
    }
    _arc(c, 71, 120, 420, const Color(0xFF7A4DFF), 1.4);
    _text(c, _speedText, const Offset(0, -10), 64, Colors.white, room: 125);
    _text(c, 'km/h', const Offset(0, 28), 13, theme.muted, bold: false);
    _text(c, '$_rpmText rpm', const Offset(0, 50), 15, const Color(0xFFFF8BE6));
  }

  /// Retrô: painel digital dos anos 80, barras de rpm e dígitos de sete segmentos.
  void _retro(Canvas c) {
    const face = Color(0xFF06100E);
    final box = RRect.fromRectAndRadius(const Rect.fromLTRB(-98, -90, 98, 90), const Radius.circular(8));
    c.drawRRect(box, _fill(face));
    c.drawRRect(box, _stroke(theme.line, 2));
    const n = 28;
    for (var k = 0; k < n; k++) {
      final t = (k + 1) / n;
      final h = 12 + 54 * pow(t, 0.6).toDouble();
      final color = k < 22 ? theme.accent : (k < 24 ? const Color(0xFFFFB020) : const Color(0xFFFF4030));
      final on = t * dialMaxRpm <= _rpm;
      c.drawRect(Rect.fromLTWH(-89 + k * 6.4, -14 - h, 4.8, h), _fill(on ? color : Color.lerp(color, face, 0.84)!));
    }
    for (var k = 0; k <= 7; k++) {
      _text(c, '$k', Offset(-86 + k * 24.6, -6), 9, k >= 6 ? const Color(0xFFFF6A5C) : theme.muted);
    }
    final digits = _speedText.padLeft(3);
    for (var i = 0; i < 3; i++) {
      _sevenSegments(c, digits[i], -72 + i * 42.0, 6);
    }
    _text(c, 'km/h', const Offset(72, 58), 14, theme.muted, bold: false);
    _text(c, '$_rpmText rpm', const Offset(0, 79), 12, theme.accent);
  }

  static const _segments = {
    '0': 'abcdef', '1': 'bc', '2': 'abged', '3': 'abgcd', '4': 'fgbc', //
    '5': 'afgcd', '6': 'afgedc', '7': 'abc', '8': 'abcdefg', '9': 'abcdfg', '-': 'g',
  };

  /// Um dígito com canto superior esquerdo em ([x0], [y0]); os segmentos apagados aparecem de leve.
  void _sevenSegments(Canvas c, String digit, double x0, double y0) {
    const w = 34.0, h = 62.0, t = 7.0;
    const places = <String, (double, double, bool)>{
      'a': (0, 0, true),
      'g': (0, h / 2 - t / 2, true),
      'd': (0, h - t, true),
      'f': (0, 0, false),
      'b': (w - t, 0, false),
      'e': (0, h / 2, false),
      'c': (w - t, h / 2, false),
    };
    final lit = _segments[digit] ?? '';
    for (final on in [false, true]) {
      places.forEach((name, p) {
        if (lit.contains(name) != on) return;
        final (x, y, flat) = p;
        final pts = flat
            ? [
                Offset(x + t * 0.6, y + t / 2),
                Offset(x + t, y),
                Offset(x + w - t, y),
                Offset(x + w - t * 0.6, y + t / 2),
                Offset(x + w - t, y + t),
                Offset(x + t, y + t),
              ]
            : [
                Offset(x + t / 2, y + t * 0.6),
                Offset(x + t, y + t),
                Offset(x + t, y + h / 2 - t / 2),
                Offset(x + t / 2, y + h / 2 - t * 0.1),
                Offset(x, y + h / 2 - t / 2),
                Offset(x, y + t),
              ];
        final path = Path()
          ..addPolygon([
            // levemente inclinado
            for (final o in pts) Offset(x0 + o.dx - (y0 + o.dy - 37) * 0.1, y0 + o.dy),
          ], true);
        c.drawPath(path, _fill(on ? theme.accent : const Color(0xFF0D231F)));
      });
    }
  }

  /// Clubsport: velocímetro branco de ponteiro, com o rpm num arco em volta do centro.
  void _clubsport(Canvas c) {
    const ink = Color(0xFF17181B);
    double at(num v) => 135 + 270 * v / dialMaxSpeed;
    c.drawCircle(Offset.zero, 98, _fill(const Color(0xFFF3F1EC)));
    c.drawCircle(Offset.zero, 96.5, _stroke(const Color(0xFFB9B7B2), 3));
    for (var v = 0; v <= 240; v += 10) {
      final major = v % 20 == 0;
      _tick(c, at(v), major ? 80 : 86, 92, ink, major ? 3 : 1.4);
      if (major) _text(c, '$v', _polar(67, at(v)), 13, ink);
    }
    _needle(c, at((speedKmh ?? 0).clamp(0, dialMaxSpeed)), 44, 88, 3.4, const Color(0xFFE5380B));
    c.drawCircle(Offset.zero, 50, _fill(ink));
    _arc(c, 45, 135, 405, const Color(0xFF3A3C42), 6);
    _arc(c, 45, 135 + 270 * 6 / 7, 405, const Color(0xFF7A1F14), 6);
    _arc(c, 45, 135, 135 + 270 * _rpm / dialMaxRpm, const Color(0xFFFF5A1F), 6);
    _text(c, _speedText, const Offset(0, -4), 42, Colors.white, room: 74);
    _text(c, 'km/h', const Offset(0, 22), 10, theme.muted, bold: false);
    _text(c, '$_rpmText rpm', const Offset(0, 80), 13, ink);
  }

  Offset _polar(double r, double deg) => Offset(r * cos(deg * pi / 180), r * sin(deg * pi / 180));

  Paint _fill(Color color) => Paint()..color = color;

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;

  void _tick(Canvas c, double deg, double from, double to, Color color, double width) =>
      c.drawLine(_polar(from, deg), _polar(to, deg), _stroke(color, width));

  void _arc(Canvas c, double r, double from, double to, Color color, double width) => c.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: r), from * pi / 180, (to - from) * pi / 180, false, _stroke(color, width));

  void _needle(Canvas c, double deg, double from, double to, double halfWidth, Color color) {
    c.save();
    c.rotate(deg * pi / 180);
    c.drawPath(
      Path()
        ..addPolygon([Offset(from, -halfWidth), Offset(to, -0.8), Offset(to, 0.8), Offset(from, halfWidth)], true),
      _fill(color),
    );
    c.restore();
  }

  /// Texto centrado em [at] ([align] -1 = começa ali, 1 = termina ali); encolhe se passar de [room].
  void _text(Canvas c, String s, Offset at, double size, Color color,
      {bool bold = true, int align = 0, double room = double.infinity}) {
    final p = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: color,
          fontSize: size,
          height: 1,
          fontFamily: theme.fontFamily,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          fontStyle: bold ? theme.numberStyle : FontStyle.normal,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final k = p.width > room ? room / p.width : 1.0;
    // centra pela altura dos números, não pela linha
    final baseline = p.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(k);
    p.paint(c, Offset(-p.width * (align + 1) / 2, size * 0.355 - baseline));
    c.restore();
    p.dispose();
  }
}
