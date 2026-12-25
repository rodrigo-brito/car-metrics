import '../data/vehicle_data.dart';
import '../l10n/strings.dart';
import '../ui/format.dart';
import '../ui/levels.dart';
import '../ui/widgets/sport_dials.dart';
import 'metric.dart';

/// O consumo sai do MAF ou, sem ele, do MAP.
const _fuelNeeds = [
  [0x10, 0x0B],
];

/// Tudo o que o painel sabe mostrar, na ordem da lista de escolha. As fórmulas e faixas estão em
/// `docs/compositor/METRICAS.md`.
final List<Metric> metricCatalog = [
  // viagem
  Metric.number('speed', MetricGroup.trip, (i) => i.data.speedKmh, needs: const [[0x0D]], unit: 'km/h', lo: 0, hi: dialMaxSpeed),
  Metric.number('avgSpeed', MetricGroup.trip, (i) => i.trip.avgSpeed, needs: const [[0x0D]], unit: 'km/h', lo: 0, hi: dialMaxSpeed),
  Metric.number('maxSpeed', MetricGroup.trip, (i) => i.trip.maxSpeed, needs: const [[0x0D]], unit: 'km/h', lo: 0, hi: dialMaxSpeed),
  Metric.number('tripDistance', MetricGroup.trip, (i) => i.trip.distanceKm, needs: const [[0x0D]], unit: 'km', lo: 0, hi: 500, decimals: 1),
  Metric('tripTime', MetricGroup.trip, isText: true, (i) {
    final ms = i.elapsedMs;
    return Reading(
      value: null,
      text: ms == null ? '--' : fmtDuration(ms),
      level: ms == null ? Level.muted : Level.accent,
    );
  }),

  // combustível
  Metric('consumption', MetricGroup.fuel, needs: _fuelNeeds, (i) {
    final moving = (i.data.speedKmh ?? 0) > 2;
    return moving ? _perLiter(i.data.kmPerL, kmPerLLevel) : _perHour(i.data.fuelLph);
  }),
  Metric('kmPerL', MetricGroup.fuel, needs: const [[0x0D], ..._fuelNeeds], (i) => _perLiter(i.data.kmPerL, kmPerLLevel)),
  Metric('fuelLph', MetricGroup.fuel, needs: _fuelNeeds, (i) => _perHour(i.data.fuelLph)),
  Metric('avgKmPerL', MetricGroup.fuel, needs: const [[0x0D], ..._fuelNeeds], (i) => _perLiter(i.trip.avgKmPerL, avgKmPerLLevel)),
  Metric.number('tripFuel', MetricGroup.fuel, (i) => i.trip.fuelL, needs: _fuelNeeds, unit: 'L', lo: 0, hi: 60, decimals: 2),
  Metric.number('fuelLevel', MetricGroup.fuel, (i) => i.data.fuelPct, needs: const [[0x2F]], unit: '%', lo: 0, hi: 100, level: fuelTankLevel),
  Metric('fuelRate', MetricGroup.fuel, needs: const [[0x5E]], (i) => _perHour(i.data.extra[0x5E], hi: 30)),
  Metric.number('ethanol', MetricGroup.fuel, (i) => i.data.extra[0x52],
      needs: const [[0x52]], unit: '%', lo: 0, hi: 100),
  Metric.number('fuelPressure', MetricGroup.fuel, (i) => i.data.extra[0x0A],
      needs: const [[0x0A]], unit: 'kPa', lo: 0, hi: 765),
  Metric.number('railPressureRel', MetricGroup.fuel, (i) => i.data.extra[0x22],
      needs: const [[0x22]], unit: 'kPa', lo: 0, hi: 5200),
  Metric.number('railPressure', MetricGroup.fuel, (i) => i.data.extra[0x23],
      needs: const [[0x23]], unit: 'kPa', lo: 0, hi: 200000),

  // motor
  Metric.number('rpm', MetricGroup.engine, (i) => i.data.rpm, needs: const [[0x0C]], unit: 'rpm', lo: 0, hi: dialMaxRpm, level: rpmLevel),
  Metric.number('load', MetricGroup.engine, (i) => i.data.loadPct, needs: const [[0x04]], unit: '%', lo: 0, hi: 100),
  Metric.number('throttle', MetricGroup.engine, (i) => i.data.throttlePct,
      needs: const [[0x11]], unit: '%', lo: 0, hi: 100, level: (v) => v == null ? Level.muted : Level.ok),
  Metric.number('timing', MetricGroup.engine, (i) => i.data.timingDeg, needs: const [[0x0E]], unit: '°', lo: -20, hi: 60),
  Metric.number('absLoad', MetricGroup.engine, (i) => i.data.extra[0x43],
      needs: const [[0x43]], unit: '%', lo: 0, hi: 200),
  Metric.number('throttleRel', MetricGroup.engine, (i) => i.data.extra[0x45],
      needs: const [[0x45]], unit: '%', lo: 0, hi: 100),
  Metric.number('throttleCmd', MetricGroup.engine, (i) => i.data.extra[0x4C],
      needs: const [[0x4C]], unit: '%', lo: 0, hi: 100),
  Metric.number('pedal', MetricGroup.engine, (i) => i.data.extra[0x49] ?? i.data.extra[0x5A],
      needs: const [[0x49, 0x5A]], unit: '%', lo: 0, hi: 100),
  Metric.number('torquePct', MetricGroup.engine, (i) => i.data.extra[0x62],
      needs: const [[0x62]], unit: '%', lo: -25, hi: 100),
  Metric.number('torque', MetricGroup.engine, (i) => _torque(i.data),
      needs: const [[0x62], [0x63]], unit: 'N·m', lo: 0, hi: 500),
  Metric.number('power', MetricGroup.engine, (i) => _power(i.data),
      needs: const [[0x62], [0x63], [0x0C]], unit: 'cv', lo: 0, hi: 300),
  Metric.number('egr', MetricGroup.engine, (i) => i.data.extra[0x2C],
      needs: const [[0x2C]], unit: '%', lo: 0, hi: 100),
  Metric.number('evapPurge', MetricGroup.engine, (i) => i.data.extra[0x2E],
      needs: const [[0x2E]], unit: '%', lo: 0, hi: 100),

  // temperaturas
  Metric.number('coolant', MetricGroup.temperature, (i) => i.data.coolantC,
      needs: const [[0x05]], unit: '°C', lo: 40, hi: 130, level: coolantLevel),
  Metric.number('intake', MetricGroup.temperature, (i) => i.data.intakeC, needs: const [[0x0F]], unit: '°C', lo: 0, hi: 80),
  Metric.number('oilTemp', MetricGroup.temperature, (i) => i.data.extra[0x5C],
      needs: const [[0x5C]], unit: '°C', lo: 40, hi: 150, level: oilLevel),
  Metric.number('ambientTemp', MetricGroup.temperature, (i) => i.data.extra[0x46],
      needs: const [[0x46]], unit: '°C', lo: -10, hi: 50),
  Metric.number('catalystTemp', MetricGroup.temperature, (i) => i.data.extra[0x3C],
      needs: const [[0x3C]], unit: '°C', lo: 0, hi: 1000),

  // ar e pressão
  Metric.number('map', MetricGroup.air, (i) => i.data.mapKpa, needs: const [[0x0B]], unit: 'kPa', lo: 0, hi: 110),
  Metric.number('maf', MetricGroup.air, (i) => i.data.mafGs, needs: const [[0x10]], unit: 'g/s', lo: 0, hi: 200, decimals: 1),
  Metric.number('barometer', MetricGroup.air, (i) => i.data.extra[0x33],
      needs: const [[0x33]], unit: 'kPa', lo: 60, hi: 110),
  Metric.number('boost', MetricGroup.air, (i) => _boost(i.data),
      needs: const [[0x0B]], uses: const [0x33], unit: 'bar', lo: -1, hi: 2, decimals: 2),

  // mistura
  Metric('trimShort', MetricGroup.mixture, needs: const [[0x06]], (i) => _trim(i.data.stftPct)),
  Metric('trimLong', MetricGroup.mixture, needs: const [[0x07]], (i) => _trim(i.data.ltftPct)),
  Metric('trimShort2', MetricGroup.mixture, needs: const [[0x08]], (i) => _trim(i.data.extra[0x08])),
  Metric('trimLong2', MetricGroup.mixture, needs: const [[0x09]], (i) => _trim(i.data.extra[0x09])),
  Metric.number('o2s1', MetricGroup.mixture, (i) => i.data.o2s1V, needs: const [[0x14]], unit: 'V', lo: 0, hi: 1.2, decimals: 2),
  Metric.number('o2s2', MetricGroup.mixture, (i) => i.data.o2s2V,
      needs: const [[0x15]], unit: 'V', lo: 0, hi: 1.2, decimals: 2, level: o2PostLevel),
  Metric.number('lambda', MetricGroup.mixture, (i) => i.data.extra[0x24] ?? i.data.extra[0x34],
      needs: const [[0x24, 0x34]], unit: 'λ', lo: 0.7, hi: 1.3, decimals: 2),
  Metric.number('lambdaTarget', MetricGroup.mixture, (i) => i.data.extra[0x44],
      needs: const [[0x44]], unit: 'λ', lo: 0.7, hi: 1.3, decimals: 2),
  Metric('fuelLoop', MetricGroup.mixture, isText: true, needs: const [[0x03]], (i) {
    final v = i.data.fuelSystem;
    return Reading(value: null, text: fuelSystemName(v), level: fuelLoopLevel(v));
  }),

  // veículo
  Metric.number('battery', MetricGroup.vehicle, (i) => i.data.batteryV,
      unit: 'V', lo: 11, hi: 16, decimals: 1, level: batteryLevel),
  Metric.number('ecuVoltage', MetricGroup.vehicle, (i) => i.data.extra[0x42],
      needs: const [[0x42]], unit: 'V', lo: 11, hi: 16, decimals: 1, level: batteryLevel),
  Metric('engineTime', MetricGroup.vehicle, isText: true, needs: const [[0x1F]], (i) {
    final s = i.data.extra[0x1F];
    return Reading(value: null, text: s == null ? '--' : fmtDuration((s * 1000).round()), level: plainLevel(s));
  }),
  Metric.number('distMil', MetricGroup.vehicle, (i) => i.data.distMilKm,
      needs: const [[0x21]], unit: 'km', lo: 0, hi: 1000, level: (v) => (v ?? 0) > 0 ? Level.warn : plainLevel(v)),
  Metric.number('distCleared', MetricGroup.vehicle, (i) => i.data.extra[0x31],
      needs: const [[0x31]], unit: 'km', lo: 0, hi: 65535),
  Metric.number('odometer', MetricGroup.vehicle, (i) => i.data.extra[0xA6],
      needs: const [[0xA6]], unit: 'km', lo: 0, hi: 500000),
  Metric.number('hybridBattery', MetricGroup.vehicle, (i) => i.data.extra[0x5B],
      needs: const [[0x5B]], unit: '%', lo: 0, hi: 100),
];

final Map<String, Metric> _byId = {for (final m in metricCatalog) m.id: m};

/// `null` = id desconhecido, por exemplo de uma versão mais nova do app.
Metric? metricById(String id) => _byId[id];

Reading _perLiter(double? v, Level Function(double?) level) => Reading(
      value: v,
      text: fmt(v, (v ?? 0) >= 10 ? 0 : 1),
      unit: tr.kmPerL,
      lo: 0,
      hi: 20,
      level: level(v),
    );

Reading _perHour(double? v, {double hi = 10}) =>
    Reading(value: v, text: fmt(v, 1), unit: tr.lPerH, lo: 0, hi: hi, level: fuelLphLevel(v));

Reading _trim(double? v) => Reading(
      value: v,
      text: fmtSigned(v, 1),
      unit: '%',
      lo: -25,
      hi: 25,
      level: trimLevel(v),
      centered: true,
    );

/// Pressão do turbo em bar. Sem o barômetro do carro, supõe o nível do mar.
double? _boost(VehicleData d) {
  final map = d.mapKpa;
  return map == null ? null : (map - (d.extra[0x33] ?? 101.3)) / 100;
}

/// N·m
double? _torque(VehicleData d) {
  final pct = d.extra[0x62];
  final ref = d.extra[0x63];
  return pct == null || ref == null ? null : pct / 100 * ref;
}

/// cv
double? _power(VehicleData d) {
  final torque = _torque(d);
  final rpm = d.rpm;
  return torque == null || rpm == null ? null : torque * rpm / 7023.5;
}
