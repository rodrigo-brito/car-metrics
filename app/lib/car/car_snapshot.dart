import '../l10n/strings.dart';
import '../app/vehicle_controller.dart';
import '../data/vehicle_data.dart';
import '../ui/format.dart';
import '../ui/levels.dart';
import '../ui/theme.dart';
import '../ui/widgets/sport_dials.dart';

/// O que falta para a tela do carro ter dados. O texto aparece na aba Status.
enum CarIssue {
  none,
  noAdapter,
  noPermission,
  bluetoothOff;

  String get message => switch (this) {
        none => '',
        noAdapter => tr.carNoAdapter,
        noPermission => tr.carNoPermission,
        bluetoothOff => tr.carBluetoothOff,
      };
}

/// Monta o que a tela do Android Auto mostra, já formatado: o Kotlin só desenha.
///
/// Os títulos e a quantidade de itens são SEMPRE os mesmos. O Android Auto conta como tela
/// nova qualquer mudança neles, e fecha o app depois de cinco; valores podem mudar à vontade.
Map<String, Object?> carSnapshot(VehicleController c, {CarIssue issue = CarIssue.none}) {
  final d = c.data;
  final t = c.trip;
  final live = c.state == ObdState.connected || c.state == ObdState.mock;
  final moving = (d.speedKmh ?? 0) > 2;

  // sem conexão, a leitura antiga não pode parecer atual
  double? now(double? v) => live ? v : null;

  /// [pct] = quanto do arco (0 a 1) encher; com [centered], de -1 a 1 a partir do meio.
  Map<String, Object?> item(String title, String value, String unit, Level level,
          {double? pct, bool centered = false}) =>
      {
        'title': title,
        'value': value,
        'unit': unit,
        'level': level.name,
        'pct': pct?.clamp(centered ? -1.0 : 0.0, 1.0),
        'centered': centered,
      };

  double? part(double? v, double lo, double hi) => v == null ? null : (v - lo) / (hi - lo);

  final speed = now(d.speedKmh);
  final rpm = now(d.rpm);
  final cool = now(d.coolantC);
  final batt = now(d.batteryV);
  final kml = now(d.kmPerL);
  final lph = now(d.fuelLph);
  final avg = now(t.avgKmPerL);
  final load = now(d.loadPct);
  final throttle = now(d.throttlePct);
  final intake = now(d.intakeC);
  final map = now(d.mapKpa);
  final stft = now(d.stftPct);
  final ltft = now(d.ltftPct);
  final loadItem =
      item(tr.carLoad, fmt(load, 0), '%', load == null ? Level.muted : Level.accent, pct: part(load, 0, 100));
  final alert = c.alert;
  final theme = painelTheme.value;
  return {
    'theme': {
      'id': theme.id,
      'bg': theme.bg.toARGB32(),
      'track': theme.line.toARGB32(),
      'txt': theme.txt.toARGB32(),
      'muted': theme.muted.toARGB32(),
      'accent': theme.accent.toARGB32(),
      'italic': theme.italic,
    },
    'needsSetup': issue == CarIssue.noAdapter || issue == CarIssue.noPermission,
    'alert': alert == null ? null : '${alert.title}: ${alert.value}',
    // velocímetro com arco de rpm, como o SpeedGauge
    'gauge': {
      'speed': fmt(speed, 0),
      'speedPart': ((speed ?? 0).roundToDouble() / dialMaxSpeed).clamp(0.0, 1.0),
      // de 50 em 50: o último dígito só tremeria
      'rpm': rpm == null ? '--' : '${(rpm / 50).round() * 50}',
      'rpmPart': ((rpm ?? 0) / dialMaxRpm).clamp(0.0, 1.0),
      'rpmHigh': (rpm ?? 0) > rpmHigh,
    },
    'drive': [
      live && moving
          ? item(tr.carConsumption, fmt(kml, (kml ?? 0) >= 10 ? 0 : 1), tr.kmPerL, kmPerLLevel(kml), pct: part(kml, 0, 20))
          : item(tr.carConsumption, fmt(lph, 1), tr.lPerH, fuelLphLevel(lph), pct: part(lph, 0, 10)),
      item(tr.carAverage, fmt(avg, (avg ?? 0) >= 10 ? 0 : 1), tr.kmPerL, avgKmPerLLevel(avg), pct: part(avg, 0, 20)),
      item(tr.carEngine, fmt(cool, 0), '°C', coolantLevel(cool), pct: part(cool, 40, 130)),
      item(tr.carBattery, fmt(batt, 1), 'V', batteryLevel(batt), pct: part(batt, 11, 16)),
      loadItem,
    ],
    'engine': [
      loadItem,
      item(tr.carThrottle, fmt(throttle, 0), '%', throttle == null ? Level.muted : Level.ok,
          pct: part(throttle, 0, 100)),
      item(tr.carIntake, fmt(intake, 0), '°C', intake == null ? Level.muted : Level.accent, pct: part(intake, 0, 80)),
      item('MAP', fmt(map, 0), 'kPa', map == null ? Level.muted : Level.accent, pct: part(map, 0, 110)),
      item(tr.carTrimShort, fmtSigned(stft, 1), '%', trimLevel(stft), pct: part(stft, 0, 25), centered: true),
      item(tr.carTrimLong, fmtSigned(ltft, 1), '%', trimLevel(ltft), pct: part(ltft, 0, 25), centered: true),
    ],
    'status': [
      {'title': tr.carAdapter, 'text': _adapterText(c, issue)},
      {'title': tr.carMil, 'text': _milText(d, live)},
      {'title': tr.carDtcs, 'text': _dtcText(d, live)},
      {
        'title': tr.carTrip,
        'text': '${fmt(t.distanceKm, 1)} km · ${fmt(t.fuelL, 2)} L · ${tr.max} ${fmt(t.maxSpeed, 0)} km/h',
      },
    ],
  };
}

String _adapterText(VehicleController c, CarIssue issue) {
  if (issue != CarIssue.none) return issue.message;
  final src = c.source;
  if (src == null) return tr.disconnected;
  if (c.reconnecting) return c.lastDrop.isEmpty ? tr.stReconnecting : '${tr.stReconnecting} (${c.lastDrop})';
  final name = obdStateName(c.state);
  return c.state == ObdState.error && src.lastError.isNotEmpty ? '$name: ${src.lastError}' : name;
}

String _milText(VehicleData d, bool live) {
  if (!live) return '--';
  return d.milOn ? '${tr.carMilOn} · ${d.dtcCount} ${d.dtcCount == 1 ? tr.fault : tr.faults}' : tr.milOff;
}

String _dtcText(VehicleData d, bool live) {
  if (!live || !d.dtcsRead) return '--';
  if (d.dtcs.isEmpty) return tr.none;
  final shown = d.dtcs.take(4).join(', ');
  final more = d.dtcs.length - 4;
  return more > 0 ? '$shown ${tr.carAndMore.replaceFirst('{n}', '$more')}' : shown;
}
