/// PIDs do modo 01 que só o compositor usa. O valor convertido vai para `VehicleData.extra[pid]`.
/// Fórmulas em `docs/compositor/METRICAS.md`.
library;

/// Quantos bytes o PID precisa e como convertê-los.
class PidSpec {
  const PidSpec(this.bytes, this._conv);
  final int bytes;
  final double Function(List<int> b) _conv;

  /// `null` se a resposta veio curta.
  double? decode(List<int> b) => b.length < bytes ? null : _conv(b);
}

double _word(List<int> b) => b[0] * 256.0 + b[1];
double _percent(List<int> b) => b[0] * 100.0 / 255;
double _celsius(List<int> b) => b[0] - 40.0;
double _trim(List<int> b) => (b[0] - 128) * 100.0 / 128;
double _ratio(List<int> b) => 2 * _word(b) / 65536;

final Map<int, PidSpec> extraPids = {
  0x08: const PidSpec(1, _trim), // trim curto, banco 2
  0x09: const PidSpec(1, _trim), // trim longo, banco 2
  0x0A: PidSpec(1, (b) => b[0] * 3.0), // pressão de combustível, kPa
  0x1F: const PidSpec(2, _word), // tempo de motor ligado, s
  0x22: PidSpec(2, (b) => 0.079 * _word(b)), // pressão da flauta relativa ao coletor, kPa
  0x23: PidSpec(2, (b) => 10 * _word(b)), // pressão da flauta, kPa
  0x24: const PidSpec(2, _ratio), // lambda (sonda em tensão)
  0x2C: const PidSpec(1, _percent), // EGR comandada
  0x2E: const PidSpec(1, _percent), // purga do cânister
  0x31: const PidSpec(2, _word), // km desde que os códigos foram apagados
  0x33: PidSpec(1, (b) => b[0].toDouble()), // pressão atmosférica, kPa
  0x34: const PidSpec(2, _ratio), // lambda (sonda em corrente)
  0x3C: PidSpec(2, (b) => _word(b) / 10 - 40), // catalisador, °C
  0x42: PidSpec(2, (b) => _word(b) / 1000), // tensão no módulo, V
  0x43: PidSpec(2, (b) => _word(b) * 100 / 255), // carga absoluta, %
  0x44: const PidSpec(2, _ratio), // lambda pedida
  0x45: const PidSpec(1, _percent), // borboleta relativa
  0x46: const PidSpec(1, _celsius), // ar ambiente
  0x49: const PidSpec(1, _percent), // pedal, sensor D
  0x4C: const PidSpec(1, _percent), // borboleta comandada
  0x52: const PidSpec(1, _percent), // etanol
  0x5A: const PidSpec(1, _percent), // pedal, relativo
  0x5B: const PidSpec(1, _percent), // bateria híbrida
  0x5C: const PidSpec(1, _celsius), // óleo
  0x5E: PidSpec(2, (b) => _word(b) / 20), // vazão de combustível, l/h
  0x62: PidSpec(1, (b) => b[0] - 125.0), // torque, % do de referência
  0x63: const PidSpec(2, _word), // torque de referência, N·m
  0xA6: PidSpec(4, (b) => (_word(b) * 65536 + b[2] * 256 + b[3]) / 10), // hodômetro, km
};
