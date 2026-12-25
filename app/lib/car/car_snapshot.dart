import '../l10n/strings.dart';
import '../app/vehicle_controller.dart';
import '../data/vehicle_data.dart';
import '../layout/panel_layout.dart';
import '../metrics/catalog.dart';
import '../metrics/metric.dart';
import '../metrics/pages.dart';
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

/// Métricas da aba Dirigir do carro, fora a velocidade, que já é o velocímetro: as do painel
/// montado, em ordem de leitura, completadas com as de fábrica até a quantidade que a tela espera.
/// Métrica de texto não cabe num mostrador.
List<String> carDriveSelection(PanelLayout? layout, Set<int>? supported) {
  final composition = layout?.portrait ?? layout?.landscape;
  final chosen = [
    for (final b in composition?.inReadingOrder ?? const [])
      if (b.metric case final Metric m? when !m.isText && m.id != 'speed' && m.availableWith(supported)) m.id,
  ];
  return {...chosen, ...carDriveMetrics}.take(carDriveMetrics.length).toList();
}

/// Monta o que a tela do Android Auto mostra, já formatado: o Kotlin só desenha.
///
/// Os títulos e a quantidade de itens são SEMPRE os mesmos durante uma sessão do carro. O Android
/// Auto conta como tela nova qualquer mudança neles, e fecha o app depois de cinco; valores podem
/// mudar à vontade. Por isso as métricas da aba Dirigir vêm de `carDriveMetrics` do controlador,
/// que a `CarBridge` só troca quando o carro conecta.
Map<String, Object?> carSnapshot(VehicleController c, {CarIssue issue = CarIssue.none}) {
  final live = c.state == ObdState.connected || c.state == ObdState.mock;

  // sem conexão, a leitura antiga não pode parecer atual
  final d = live ? c.data : VehicleData();
  final t = live ? c.trip : TripData();
  final speed = d.speedKmh;
  final rpm = d.rpm;

  /// `pct` = quanto do arco (0 a 1) encher; com `centered`, de -1 a 1 a partir do meio.
  Map<String, Object?> item(String id) {
    final m = metricById(id)!;
    final r = m.read(d, t, elapsedMs: c.tripElapsedMs);
    return {
      'title': _title(m),
      'value': live ? r.text : '--',
      'unit': r.unit,
      'level': (live ? r.level : Level.muted).name,
      'pct': live ? r.part : null,
      'centered': r.centered,
    };
  }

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
    // os cinco primeiros são os da tela comum; os dois últimos completam a de 1080p
    'drive': [for (final id in c.carDriveMetrics) item(id)],
    'engine': [for (final id in const ['load', 'throttle', 'intake', 'map', 'trimShort', 'trimLong']) item(id)],
    // completam a aba Motor em 1080p
    'engineExtra': [item('coolant'), item('battery')],
    'status': [
      {'title': tr.carAdapter, 'text': _adapterText(c, issue)},
      {'title': tr.carMil, 'text': _milText(c.data, live)},
      {'title': tr.carDtcs, 'text': _dtcText(c.data, live)},
      {
        'title': tr.carTrip,
        'text': '${fmt(c.trip.distanceKm, 1)} km · ${fmt(c.trip.fuelL, 2)} L · ${tr.max} ${fmt(c.trip.maxSpeed, 0)} km/h',
      },
    ],
  };
}

String _title(Metric m) => switch (m.id) {
      'consumption' => tr.carConsumption,
      'avgKmPerL' => tr.carAverage,
      'coolant' => tr.carEngine,
      'battery' => tr.carBattery,
      'load' => tr.carLoad,
      'throttle' => tr.carThrottle,
      'intake' => tr.carIntake,
      'trimShort' => tr.carTrimShort,
      'trimLong' => tr.carTrimLong,
      _ => m.short.replaceRange(0, 1, m.short[0].toUpperCase()),
    };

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
