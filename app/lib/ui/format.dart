/// Formatação igual à do painel: `--` quando não há leitura.
String fmt(double? v, int dec, [String nan = '--']) {
  if (v == null) return nan;
  final s = v.toStringAsFixed(dec);
  // -0.3 arredonda para "-0"
  return v < 0 && double.parse(s) == 0 ? s.substring(1) : s;
}

String fmtSigned(double? v, int dec) => v == null ? '--' : '${v >= 0 ? '+' : ''}${v.toStringAsFixed(dec)}';

/// hh:mm:ss
String fmtDuration(int ms) {
  final s = ms < 0 ? 0 : ms ~/ 1000;
  final h = s ~/ 3600;
  final m = (s ~/ 60) % 60;
  final sec = s % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(h)}:${two(m)}:${two(sec)}';
}
