import 'dart:async';

import 'package:flutter/services.dart';

import '../app/device_prefs.dart';
import '../l10n/strings.dart';
import '../app/vehicle_controller.dart';
import '../data/vehicle_data.dart';
import '../layout/panel_layout.dart';
import '../obd/ble_link.dart';
import '../obd/ble_scanner.dart';
import '../obd/elm_source.dart';
import '../obd/obd_source.dart';
import 'car_snapshot.dart';

/// Liga o [VehicleController] à tela do Android Auto (`CarLink.kt`). Funciona sem nenhuma
/// tela aberta no celular: conecta sozinho no adaptador padrão e tenta de novo quando falha.
///
/// Do Kotlin chegam `carOn`, `carOff`, `reconnect`, `scan` e `choose`; daqui saem `ready` e `state`.
class CarBridge {
  CarBridge(
    this.controller, {
    Future<CarIssue> Function()? checkBluetooth,
    ObdSource Function(SavedDevice)? sourceFor,
    Future<List<BleScanDevice>> Function()? scan,
    Future<bool> Function()? canScan,
  })  : _checkBluetooth = checkBluetooth ?? _defaultCheck,
        _sourceFor = sourceFor ?? _defaultSource,
        _scan = scan ?? BleScanner.scanOnce,
        _canScan = canScan ?? BlePermissions.canScan;

  static const channel = MethodChannel('painel_obd2/car');
  static const pushEvery = Duration(seconds: 1);
  static const retryEvery = Duration(seconds: 10);

  final VehicleController controller;
  final Future<CarIssue> Function() _checkBluetooth;
  final ObdSource Function(SavedDevice) _sourceFor;
  final Future<List<BleScanDevice>> Function() _scan;
  final Future<bool> Function() _canScan;

  Timer? _pushTimer;
  Timer? _retryTimer;
  bool _connecting = false;
  bool _scanning = false;

  /// Pediram outro adaptador no meio de uma tentativa: refaz quando ela terminar.
  bool _again = false;

  /// Escolhido na tela do carro e ainda não conectado; só vira o padrão quando funcionar.
  SavedDevice? _chosen;
  bool _askedDtcs = false;
  CarIssue _issue = CarIssue.none;

  bool get carOn => _pushTimer != null;
  bool get _live => controller.state == ObdState.connected || controller.state == ObdState.mock;

  static Future<CarIssue> _defaultCheck() async {
    if (!await BlePermissions.granted()) return CarIssue.noPermission;
    if (!await BleScanner.isAdapterOn()) return CarIssue.bluetoothOff;
    return CarIssue.none;
  }

  static ObdSource _defaultSource(SavedDevice s) =>
      ElmSource(BleLink(BleScanner.deviceFromId(s.id), label: s.label));

  Future<void> attach() async {
    channel.setMethodCallHandler(_onCall);
    // o carro pode ter conectado antes de o Dart subir
    if (await _invoke('ready') == true) _start();
  }

  void dispose() {
    channel.setMethodCallHandler(null);
    _stopTimers();
  }

  Future<Object?> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'carOn':
        _start();
      case 'carOff':
        _stopTimers();
        _chosen = null;
        // argumento true = app aberto no celular: a leitura continua lá
        if (call.arguments != true) await controller.stop();
      case 'reconnect':
        unawaited(_connect(force: true));
      case 'scan':
        return _devices();
      case 'choose':
        final a = call.arguments as Map;
        _chosen = SavedDevice(id: a['id'] as String, name: a['name'] as String);
        unawaited(_connect(force: true));
    }
    return null;
  }

  void _start() {
    if (carOn) return;
    controller
      ..carActive = true
      ..carDriveMetrics = carDriveSelection(painelLayout.value, controller.supportedPids);
    _pushTimer = Timer.periodic(pushEvery, (_) => _push());
    _retryTimer = Timer.periodic(retryEvery, (_) => _retry());
    unawaited(_connect());
    _push();
  }

  void _stopTimers() {
    controller.carActive = false;
    _pushTimer?.cancel();
    _retryTimer?.cancel();
    _pushTimer = _retryTimer = null;
  }

  /// Lista para o seletor: o adaptador em uso não se anuncia, por isso o padrão entra sempre.
  /// Devolve `error` quando não dá para procurar.
  Future<Map<String, Object?>> _devices() async {
    final issue = await _checkBluetooth();
    if (issue != CarIssue.none) return {'error': issue.message};
    final saved = _chosen ?? await DevicePrefs.load();
    var found = <BleScanDevice>[];
    if (await _canScan()) {
      _scanning = true;
      try {
        found = sortDevices(await _scan(), saved?.id);
      } finally {
        _scanning = false;
      }
    } else if (saved == null) {
      return {'error': tr.carScanPermission};
    }
    return {
      'devices': [
        if (saved != null) {'id': saved.id, 'name': saved.label, 'detail': _live ? tr.stConnected : tr.isDefault},
        for (final d in found)
          if (d.id != saved?.id)
            {'id': d.id, 'name': d.name.isEmpty ? d.id : d.name, 'detail': '${d.looksLikeObd ? 'OBD · ' : ''}${d.rssi} dBm'},
      ],
      'empty': tr.carNoDevices,
    };
  }

  /// Só insiste depois de uma falha; se a pessoa desconectou no celular, respeita. Queda
  /// durante o uso não passa por aqui: o controlador reconecta sozinho.
  void _retry() {
    if (_scanning || controller.running && _issue == CarIssue.none) return;
    if (_issue != CarIssue.none || controller.state == ObdState.error) unawaited(_connect());
  }

  Future<void> _connect({bool force = false}) async {
    if (_connecting) {
      if (force && _chosen != null) {
        _again = true;
        await controller.stop(); // desiste do que estava tentando
      }
      return;
    }
    if (controller.state == ObdState.mock && _chosen == null) return;
    // tentando o antigo: a escolha nova passa na frente
    if (controller.starting && _chosen == null) return;
    if (controller.running && controller.state != ObdState.error && !force) return;
    _connecting = true;
    try {
      final chosen = _chosen;
      final saved = chosen ?? await DevicePrefs.load();
      _issue = saved == null ? CarIssue.noAdapter : await _checkBluetooth();
      // o carro pode ter saído, ou o celular ter conectado, enquanto verificava
      if (saved == null || _issue != CarIssue.none || !carOn) return;
      if (controller.starting && chosen == null) return;
      // reconexão no meio do caminho não zera a viagem
      final ok = await controller.start(
        _sourceFor(saved),
        keepTrip: controller.trip.startMs != 0,
        remake: () => _sourceFor(saved),
      );
      if (ok && chosen != null) {
        await DevicePrefs.save(chosen);
        if (_chosen == chosen) _chosen = null;
      }
    } on Exception {
      // Bluetooth inutilizável agora; o temporizador tenta de novo
      _issue = CarIssue.bluetoothOff;
    } finally {
      _connecting = false;
      if (_again) {
        _again = false;
        unawaited(_connect(force: true));
      }
      _push();
    }
  }

  void _push() {
    if (!carOn) return;
    // conectou pelo celular: a pendência anterior deixou de valer
    if (_live) _issue = CarIssue.none;
    if (!_live) {
      _askedDtcs = false;
    } else if (!_askedDtcs && !controller.data.dtcsRead) {
      _askedDtcs = true;
      unawaited(controller.requestDtcs());
    }
    unawaited(_invoke('state', carSnapshot(controller, issue: _issue)));
  }

  Future<Object?> _invoke(String method, [Object? args]) async {
    try {
      return await channel.invokeMethod<Object?>(method, args);
    } on MissingPluginException {
      return null; // fora do Android, ou nos testes
    } on PlatformException {
      return null;
    }
  }
}
