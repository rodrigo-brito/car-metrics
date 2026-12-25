import 'metric.dart';

typedef Sample = ({int at, double? value, String unit});

/// O último minuto de uma métrica, para o formato de gráfico.
class MetricHistory {
  static const windowMs = 60000;
  static const everyMs = 500;

  final List<Sample> _samples = [];
  List<Sample> get samples => _samples;

  /// Sem leitura entra como falha na linha, para uma queda não virar um traço reto.
  void add(int now, Reading r) {
    if (_samples.isNotEmpty && now - _samples.last.at < everyMs) return;
    _samples.add((at: now, value: r.value, unit: r.unit));
    _samples.removeWhere((s) => now - s.at > windowMs);
  }
}
