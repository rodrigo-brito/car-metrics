import 'dart:async';

import 'package:flutter/services.dart';

import '../app/device_prefs.dart';
import '../app/vehicle_controller.dart';
import '../data/vehicle_data.dart';
import '../obd/ble_link.dart';
import '../obd/ble_scanner.dart';
import '../obd/elm_source.dart';
import '../obd/obd_source.dart';
import 'car_snapshot.dart';

/// Liga o [VehicleController] à tela do Android Auto (`CarLink.kt`). Funciona sem nenhuma
/// tela aberta no celular: conecta sozinho no adaptador padrão e tenta de novo quando falha.
///
/// Do Kotlin chegam `carOn`, `carOff` e `reconnect`; daqui saem `ready` e `state`.
class CarBridge {
  CarBridge(
    this.controller, {
    Future<CarIssue> Function()? checkBluetooth,
    ObdSource Function(SavedDevice)? sourceFor,
  })  : _checkBluetooth = checkBluetooth ?? _defaultCheck,
        _sourceFor = sourceFor ?? _defaultSource;

  static const channel = MethodChannel('painel_obd2/car');
  static const pushEvery = Duration(seconds: 1);
  static const retryEvery = Duration(seconds: 10);

  final VehicleController controller;
  final Future<CarIssue> Function() _checkBluetooth;
  final ObdSource Function(SavedDevice) _sourceFor;

  Timer? _pushTimer;
  Timer? _retryTimer;
  bool _connecting = false;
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
        // argumento true = app aberto no celular: a leitura continua lá
        if (call.arguments != true) await controller.stop();
      case 'reconnect':
        unawaited(_connect(force: true));
    }
    return null;
  }

  void _start() {
    if (carOn) return;
    _pushTimer = Timer.periodic(pushEvery, (_) => _push());
    _retryTimer = Timer.periodic(retryEvery, (_) => _retry());
    unawaited(_connect());
    _push();
  }

  void _stopTimers() {
    _pushTimer?.cancel();
    _retryTimer?.cancel();
    _pushTimer = _retryTimer = null;
  }

  /// Só insiste depois de uma falha; se a pessoa desconectou no celular, respeita.
  void _retry() {
    if (_issue != CarIssue.none || controller.state == ObdState.error) unawaited(_connect());
  }

  Future<void> _connect({bool force = false}) async {
    if (_connecting || controller.starting || controller.state == ObdState.mock) return;
    if (controller.running && controller.state != ObdState.error && !force) return;
    _connecting = true;
    try {
      final saved = await DevicePrefs.load();
      _issue = saved == null ? CarIssue.noAdapter : await _checkBluetooth();
      // o carro pode ter saído, ou o celular ter conectado, enquanto verificava
      if (saved == null || _issue != CarIssue.none || !carOn || controller.starting) return;
      // reconexão no meio do caminho não zera a viagem
      await controller.start(_sourceFor(saved), keepTrip: controller.trip.startMs != 0);
    } on Exception {
      // Bluetooth inutilizável agora; o temporizador tenta de novo
      _issue = CarIssue.bluetoothOff;
    } finally {
      _connecting = false;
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
