import '../data/vehicle_data.dart';
import '../l10n/strings.dart';
import '../ui/format.dart';
import '../ui/levels.dart';
import '../ui/widgets/sport_dials.dart';
import 'metric.dart';

/// Tudo o que o painel sabe mostrar, na ordem da lista de escolha. As fórmulas e faixas estão em
/// `docs/compositor/METRICAS.md`.
final List<Metric> metricCatalog = [
  // viagem
  Metric.number('speed', MetricGroup.trip, (i) => i.data.speedKmh, unit: 'km/h', lo: 0, hi: dialMaxSpeed),
  Metric.number('avgSpeed', MetricGroup.trip, (i) => i.trip.avgSpeed, unit: 'km/h', lo: 0, hi: dialMaxSpeed),
  Metric.number('maxSpeed', MetricGroup.trip, (i) => i.trip.maxSpeed, unit: 'km/h', lo: 0, hi: dialMaxSpeed),
  Metric.number('tripDistance', MetricGroup.trip, (i) => i.trip.distanceKm, unit: 'km', lo: 0, hi: 500, decimals: 1),
  Metric('tripTime', MetricGroup.trip, isText: true, (i) {
    final ms = i.elapsedMs;
    return Reading(
      value: null,
      text: ms == null ? '--' : fmtDuration(ms),
      level: ms == null ? Level.muted : Level.accent,
    );
  }),

  // combustível
  Metric('consumption', MetricGroup.fuel, (i) {
    final moving = (i.data.speedKmh ?? 0) > 2;
    return moving ? _perLiter(i.data.kmPerL, kmPerLLevel) : _perHour(i.data.fuelLph);
  }),
  Metric('kmPerL', MetricGroup.fuel, (i) => _perLiter(i.data.kmPerL, kmPerLLevel)),
  Metric('fuelLph', MetricGroup.fuel, (i) => _perHour(i.data.fuelLph)),
  Metric('avgKmPerL', MetricGroup.fuel, (i) => _perLiter(i.trip.avgKmPerL, avgKmPerLLevel)),
  Metric.number('tripFuel', MetricGroup.fuel, (i) => i.trip.fuelL, unit: 'L', lo: 0, hi: 60, decimals: 2),
  Metric.number('fuelLevel', MetricGroup.fuel, (i) => i.data.fuelPct, unit: '%', lo: 0, hi: 100, level: fuelTankLevel),

  // motor
  Metric.number('rpm', MetricGroup.engine, (i) => i.data.rpm, unit: 'rpm', lo: 0, hi: dialMaxRpm, level: rpmLevel),
  Metric.number('load', MetricGroup.engine, (i) => i.data.loadPct, unit: '%', lo: 0, hi: 100),
  Metric.number('throttle', MetricGroup.engine, (i) => i.data.throttlePct,
      unit: '%', lo: 0, hi: 100, level: (v) => v == null ? Level.muted : Level.ok),
  Metric.number('timing', MetricGroup.engine, (i) => i.data.timingDeg, unit: '°', lo: -20, hi: 60),

  // temperaturas
  Metric.number('coolant', MetricGroup.temperature, (i) => i.data.coolantC,
      unit: '°C', lo: 40, hi: 130, level: coolantLevel),
  Metric.number('intake', MetricGroup.temperature, (i) => i.data.intakeC, unit: '°C', lo: 0, hi: 80),

  // ar e pressão
  Metric.number('map', MetricGroup.air, (i) => i.data.mapKpa, unit: 'kPa', lo: 0, hi: 110),
  Metric.number('maf', MetricGroup.air, (i) => i.data.mafGs, unit: 'g/s', lo: 0, hi: 200, decimals: 1),

  // mistura
  Metric('trimShort', MetricGroup.mixture, (i) => _trim(i.data.stftPct)),
  Metric('trimLong', MetricGroup.mixture, (i) => _trim(i.data.ltftPct)),
  Metric.number('o2s1', MetricGroup.mixture, (i) => i.data.o2s1V, unit: 'V', lo: 0, hi: 1.2, decimals: 2),
  Metric.number('o2s2', MetricGroup.mixture, (i) => i.data.o2s2V,
      unit: 'V', lo: 0, hi: 1.2, decimals: 2, level: o2PostLevel),
  Metric('fuelLoop', MetricGroup.mixture, isText: true, (i) {
    final v = i.data.fuelSystem;
    return Reading(value: null, text: fuelSystemName(v), level: fuelLoopLevel(v));
  }),

  // veículo
  Metric.number('battery', MetricGroup.vehicle, (i) => i.data.batteryV,
      unit: 'V', lo: 11, hi: 16, decimals: 1, level: batteryLevel),
  Metric.number('distMil', MetricGroup.vehicle, (i) => i.data.distMilKm,
      unit: 'km', lo: 0, hi: 1000, level: (v) => (v ?? 0) > 0 ? Level.warn : plainLevel(v)),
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

Reading _perHour(double? v) =>
    Reading(value: v, text: fmt(v, 1), unit: tr.lPerH, lo: 0, hi: 10, level: fuelLphLevel(v));

Reading _trim(double? v) => Reading(
      value: v,
      text: fmtSigned(v, 1),
      unit: '%',
      lo: -25,
      hi: 25,
      level: trimLevel(v),
      centered: true,
    );
