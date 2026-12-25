import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/strings.dart';
import '../config.dart';
import '../data/vehicle_data.dart';
import '../layout/block.dart';
import '../layout/composition.dart';
import '../layout/panel_layout.dart';
import '../metrics/catalog.dart';
import '../metrics/history.dart';
import '../metrics/pages.dart';
import '../metrics/pages.dart' as pages show carDriveMetrics;
import '../obd/obd_source.dart';
import '../ui/format.dart';

/// Alerta em tela cheia (motor quente, bateria baixa, luz de injeção).
class ActiveAlert {
  const ActiveAlert(this.title, this.value, {required this.severe});
  final String title;
  final String value;

  /// true = vermelho (motor quente); false = laranja.
  final bool severe;
}

/// Equivalente ao `loop()` do firmware: dirige a fonte de dados um passo por vez,
/// deriva consumo, integra a viagem, cuida de páginas e alertas, e avisa a interface.
class VehicleController extends ChangeNotifier {
  VehicleController({int Function()? clock}) : _clock = clock ?? _wallClock {
    painelLayout.addListener(_onLayout);
    _readLayout();
  }

  static int _wallClock() => DateTime.now().millisecondsSinceEpoch;

  final int Function() _clock;
  final VehicleData data = VehicleData();
  final TripData trip = TripData();

  /// Histórico da sonda 1 para o mini gráfico (anel de 48 amostras, uma por quadro).
  final List<double> o2History = List<double>.filled(48, 0.45);
  int _o2Idx = 0;
  int get o2Index => _o2Idx;

  ObdSource? _source;
  ObdSource? get source => _source;
  ObdState get state => _source?.state ?? ObdState.idle;

  static const _kPids = 'car_pids';
  Set<int>? _lastCarPids;

  /// PIDs do carro conectado ou, desconectado, os do último; `null` = nunca conectou.
  Set<int>? get supportedPids => _source?.supportedPids ?? _lastCarPids;

  Future<void> loadLastCar() async {
    try {
      final p = await SharedPreferences.getInstance();
      final saved = p.getStringList(_kPids);
      if (saved == null || _lastCarPids != null) return;
      _lastCarPids = saved.map(int.tryParse).nonNulls.toSet();
      notifyListeners();
    } catch (_) {
      // sem preferências: vale como carro desconhecido
    }
  }

  void _rememberPids(ObdSource src) {
    final pids = src.supportedPids;
    if (src.state != ObdState.connected || pids == null || setEquals(pids, _lastCarPids)) return;
    _lastCarPids = pids;
    unawaited(_savePids(pids));
  }

  Future<void> _savePids(Set<int> pids) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_kPids, [for (final v in pids) '$v']);
    } catch (_) {
      // sem preferências: vale só até fechar o app
    }
  }

  /// Métricas da página Dirigir do celular: as do painel montado pela pessoa ou as de fábrica.
  List<String> get driveMetrics => _driveMetrics;
  List<String> _driveMetrics = drivePageMetrics;

  /// Orientação em que o painel montado está na tela; cada uma pode ter as suas métricas.
  PanelGrid _driveGrid = PanelGrid.portrait;
  set driveGrid(PanelGrid grid) {
    if (grid == _driveGrid) return;
    _driveGrid = grid;
    _readLayout(); // sem avisar: quem muda é a própria página, ao se desenhar
  }

  void _onLayout() {
    _readLayout();
    notifyListeners();
  }

  /// Blocos que o editor está mostrando, no lugar dos salvos; `null` = editor fechado.
  List<Block>? _draft;
  set draft(List<Block>? blocks) {
    _draft = blocks;
    _readLayout();
  }

  /// A lista de métricas está aberta: lê tudo o que o carro tem, para mostrar os valores.
  bool browsing = false;

  /// Não se mexe no painel com o carro andando. A simulação anda sempre, então não conta.
  bool get editingLocked => state != ObdState.mock && (data.speedKmh ?? 0) > editMaxKmh;

  void _readLayout() {
    final blocks = _draft ?? painelLayout.value?.forGrid(_driveGrid).blocks;
    _driveMetrics = blocks == null ? drivePageMetrics : [for (final b in blocks) b.metricId];
    keepHistoryOf({
      for (final b in blocks ?? const <Block>[])
        if (b.format == BlockFormat.graph) b.metricId,
    });
  }

  final Map<String, MetricHistory> _histories = {};

  /// O último minuto da métrica; `null` se ela não está em nenhum gráfico.
  MetricHistory? historyOf(String metricId) => _histories[metricId];

  /// Só estas têm o histórico guardado. As que já estavam continuam de onde pararam.
  void keepHistoryOf(Set<String> metricIds) {
    _histories.removeWhere((id, _) => !metricIds.contains(id));
    for (final id in metricIds) {
      _histories.putIfAbsent(id, MetricHistory.new);
    }
  }

  void _sampleHistories(int now) {
    if (_page != 0) return; // fora da página o carro não é consultado: o valor guardado está velho
    _histories.forEach((id, h) {
      final r = metricById(id)?.read(data, trip, elapsedMs: tripElapsedMs);
      if (r != null) h.add(now, r);
    });
  }

  /// A tela do Android Auto está aberta. Ela mostra Dirigir e Motor, seja qual for a página no celular.
  bool carActive = false;

  /// Métricas da aba Dirigir do carro. Só mudam quando o carro conecta (`carSnapshot` diz por quê).
  List<String> carDriveMetrics = pages.carDriveMetrics;

  Set<int> _wanted() => pidsFor([
        if (_page == 0) ...driveMetrics,
        if (carActive) ...carDriveMetrics,
        if (_page == 1 || carActive) ...enginePageMetrics,
        if (_page == 2) ...diagPageMetrics,
        if (browsing) ...metricCatalog.map((m) => m.id),
      ], supportedPids);

  int _page = 0;
  int get page => _page;

  bool _blink = false;
  bool get blink => _blink;

  ActiveAlert? _alert;
  ActiveAlert? get alert => _alert;

  Timer? _timer;
  Timer? _alertTimer;
  bool _busy = false;
  int _lastIntegrate = 0;
  int _lastNotify = 0;
  int _lastBlink = 0;
  bool _aCool = false;
  bool _aBatt = false;
  bool _aMil = false;

  bool get running => _timer != null;

  /// Conexão em andamento, pedida pelo celular ou pela tela do carro.
  bool _starting = false;
  bool get starting => _starting;

  /// Cria a fonte de novo depois de uma queda; null = não reconecta (simulação).
  ObdSource Function()? _remake;
  Timer? _reconnectTimer;
  int _tries = 0;

  /// Espera antes de cada nova tentativa; a última se repete.
  static const reconnectDelays = [Duration(seconds: 1), Duration(seconds: 3), Duration(seconds: 5), Duration(seconds: 10)];

  /// Caiu durante o uso e está tentando voltar.
  bool _reconnecting = false;
  bool get reconnecting => _reconnecting;

  /// Quedas desde que a pessoa conectou, e o motivo da última.
  int _drops = 0;
  int get drops => _drops;
  String _lastDrop = '';
  String get lastDrop => _lastDrop;

  int get tripElapsedMs => trip.startMs == 0 ? 0 : _clock() - trip.startMs;

  /// Conecta na fonte e, se deu certo, começa o laço de leitura. [runLoop] false deixa
  /// o avanço por conta de quem chama [tick] (testes). [keepTrip] mantém os acumulados da
  /// viagem, para reconectar no meio do caminho. Com [remake], uma queda depois de conectado
  /// é refeita sozinha.
  Future<bool> start(
    ObdSource src, {
    bool runLoop = true,
    bool keepTrip = false,
    ObdSource Function()? remake,
  }) async {
    await stop();
    _remake = remake;
    if (!keepTrip) {
      _drops = 0;
      _lastDrop = '';
    }
    _source = src;
    _starting = true;
    src.onStateChanged = notifyListeners;
    data.reset();
    if (!keepTrip) trip.reset(_clock());
    _aCool = _aBatt = _aMil = false;
    _o2Idx = 0;
    o2History.fillRange(0, o2History.length, 0.45);
    _histories.updateAll((_, __) => MetricHistory());
    notifyListeners();
    final bool ok;
    try {
      ok = await src.begin();
    } finally {
      if (_source == src) _starting = false;
    }
    // parou ou trocou de fonte enquanto conectava
    if (_source != src) return false;
    if (!ok) {
      notifyListeners();
      return false;
    }
    final now = _clock();
    if (!keepTrip) trip.reset(now);
    _lastIntegrate = now;
    _lastNotify = 0;
    if (runLoop) {
      _timer = Timer.periodic(const Duration(milliseconds: 20), (_) {
        tick();
      });
    }
    notifyListeners();
    return true;
  }

  /// Um passo do laço: um comando na fonte, derivação, viagem, alertas, redesenho.
  Future<void> tick() async {
    final src = _source;
    if (_busy || src == null) return;
    _busy = true;
    try {
      src.wanted = _wanted();
      await src.update(data);
      if (_source != src) return; // parou ou trocou de fonte durante a leitura
      if (src.state == ObdState.error) _scheduleReconnect(src);
      _rememberPids(src);
      final now = _clock();
      deriveAndIntegrate(data, trip, now - _lastIntegrate);
      _lastIntegrate = now;
      if (now - _lastBlink >= 500) {
        _lastBlink = now;
        _blink = !_blink;
      }
      if (_alert == null) _checkAlerts(now);
      if (now - _lastNotify >= uiRefreshMs) {
        _lastNotify = now;
        _sampleHistories(now);
        final o2 = data.o2s1V;
        if (o2 != null) {
          o2History[_o2Idx] = o2;
          _o2Idx = (_o2Idx + 1) % o2History.length;
        }
        notifyListeners();
      }
    } finally {
      _busy = false;
    }
  }

  void _scheduleReconnect(ObdSource src) {
    if (_remake == null || _starting || _reconnectTimer != null) return;
    if (!_reconnecting) {
      _reconnecting = true;
      _tries = 0;
      _drops++;
      _lastDrop = src.lastError;
      data.clearReadings();
    }
    final i = _tries < reconnectDelays.length ? _tries : reconnectDelays.length - 1;
    _tries++;
    _reconnectTimer = Timer(reconnectDelays[i], () {
      _reconnectTimer = null;
      unawaited(_reconnect(src));
    });
  }

  /// Refaz a conexão sem mexer na viagem nem na página. Se falhar, o próximo [tick] agenda outra.
  Future<void> _reconnect(ObdSource old) async {
    final make = _remake;
    if (make == null || _source != old) return;
    _starting = true;
    old.onStateChanged = null;
    await old.dispose();
    if (_source != old) return;
    final src = make();
    _source = src;
    src.onStateChanged = notifyListeners;
    try {
      if (await src.begin() && _source == src) _reconnecting = false;
    } finally {
      if (_source == src) {
        _starting = false;
        _lastIntegrate = _clock(); // o intervalo sem leitura não entra na viagem
        notifyListeners();
      }
    }
  }

  /// Troca de página; ao entrar no diagnóstico relê os códigos (modo 03), como o firmware.
  void goToPage(int p) {
    if (p == _page) return;
    _page = p;
    if (p == 2) requestDtcs();
    notifyListeners();
  }

  Future<void> requestDtcs() async {
    final src = _source;
    if (src == null) return;
    data.dtcsRead = false;
    notifyListeners();
    await src.requestDtcs(data);
    notifyListeners();
  }

  /// Modo 04 e releitura. Devolve true se a ECU confirmou.
  Future<bool> clearDtcs() async {
    final src = _source;
    if (src == null) return false;
    final ok = await src.clearDtcs(data);
    data.dtcsRead = false;
    notifyListeners();
    await src.requestDtcs(data);
    notifyListeners();
    return ok;
  }

  void dismissAlert() {
    _alertTimer?.cancel();
    _alertTimer = null;
    if (_alert != null) {
      _alert = null;
      notifyListeners();
    }
  }

  /// Cada condição dispara uma vez e rearma quando volta ao normal.
  void _checkAlerts(int now) {
    final engineOn = (data.rpm ?? 0) > 400;
    final cool = data.coolantC;
    if (cool != null && cool > alertCoolantC) {
      if (!_aCool) {
        _aCool = true;
        _showAlert(tr.alertHot, '${fmt(cool, 0)} °C', severe: true);
      }
    } else {
      _aCool = false;
    }
    final v = data.batteryV;
    if (engineOn && v != null && v < alertBatteryV) {
      if (!_aBatt) {
        _aBatt = true;
        _showAlert(tr.alertBattery, '${fmt(v, 1)} V', severe: false);
      }
    } else if (v != null && v >= alertBatteryV + 0.3) {
      _aBatt = false;
    }
    if (data.milOn) {
      if (!_aMil) {
        _aMil = true;
        _showAlert(tr.alertMil, '${data.dtcCount} ${data.dtcCount == 1 ? tr.fault : tr.faults}', severe: false);
      }
    } else {
      _aMil = false;
    }
  }

  void _showAlert(String title, String value, {required bool severe}) {
    _alert = ActiveAlert(title, value, severe: severe);
    _alertTimer?.cancel();
    _alertTimer = Timer(const Duration(milliseconds: alertShowMs), () {
      _alertTimer = null;
      _alert = null;
      notifyListeners();
    });
    notifyListeners();
  }

  /// Para o laço e desconecta.
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _alertTimer?.cancel();
    _alertTimer = null;
    _alert = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _remake = null;
    _reconnecting = false;
    final src = _source;
    _source = null;
    _starting = false;
    if (src != null) {
      src.onStateChanged = null;
      await src.dispose();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    painelLayout.removeListener(_onLayout);
    _timer?.cancel();
    _alertTimer?.cancel();
    _reconnectTimer?.cancel();
    final src = _source;
    _source = null;
    if (src != null) {
      src.onStateChanged = null;
      src.dispose();
    }
    super.dispose();
  }
}
