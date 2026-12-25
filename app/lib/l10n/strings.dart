import 'package:flutter/widgets.dart';

import 'metric_names.dart';

/// Textos do idioma do celular. Lido fora dos widgets também (alertas, adaptador, Android Auto),
/// por isso não depende de BuildContext.
Strings get tr => debugStrings ?? Strings.resolve(WidgetsBinding.instance.platformDispatcher.locales);

/// Fixa o idioma nos testes.
Strings? debugStrings;

/// Todo texto novo entra aqui nos três idiomas; faltando um, não compila.
/// As abas e o botão da tela do carro ficam nos `strings.xml` do Android.
class Strings {
  const Strings({
    required this.code,
    required this.themeTitle,
    required this.themeHint,
    required this.themeClassic,
    required this.themeTrack,
    required this.themeFormula,
    required this.themeRetro,
    required this.pageDrive,
    required this.pageEngine,
    required this.pageDiag,
    required this.pageIncline,
    required this.cancel,
    required this.simulation,
    required this.none,
    required this.fault,
    required this.faults,
    required this.max,
    required this.kmPerL,
    required this.lPerH,
    required this.stIdle,
    required this.stConnecting,
    required this.stInitializing,
    required this.stWaitingEcu,
    required this.stConnected,
    required this.stError,
    required this.stReconnecting,
    required this.disconnected,
    required this.loopOpen,
    required this.loopClosed,
    required this.loopOpenLoad,
    required this.loopOpenFault,
    required this.loopClosedFault,
    required this.and,
    required this.stdOther,
    required this.consumption,
    required this.average,
    required this.engine,
    required this.battery,
    required this.load,
    required this.throttle,
    required this.intake,
    required this.timing,
    required this.loop,
    required this.o2s1,
    required this.o2s2,
    required this.trimShort,
    required this.trimLong,
    required this.flexHint,
    required this.tripDist,
    required this.tripFuel,
    required this.milLabel,
    required this.milOn,
    required this.milOff,
    required this.milBadge,
    required this.kmWithMil,
    required this.codes,
    required this.reading,
    required this.vehicle,
    required this.standard,
    required this.protocol,
    required this.source,
    required this.signal,
    required this.drops,
    required this.rereadCodes,
    required this.clearFaults,
    required this.clearHint,
    required this.clearTitle,
    required this.clearBody,
    required this.clear,
    required this.cleared,
    required this.clearFailed,
    required this.disconnect,
    required this.tapToDismiss,
    required this.alertHot,
    required this.alertBattery,
    required this.alertMil,
    required this.inclinometer,
    required this.inclineZeroTitle,
    required this.inclineZeroBody,
    required this.inclineZero,
    required this.inclineZeroFlat,
    required this.inclineResetMax,
    required this.inclineNotCalibrated,
    required this.roll,
    required this.pitch,
    required this.level,
    required this.toRight,
    required this.toLeft,
    required this.uphill,
    required this.downhill,
    required this.leftShort,
    required this.rightShort,
    required this.accelUnavailable,
    required this.tagline,
    required this.search,
    required this.simulationButton,
    required this.inclineNoObd,
    required this.btDevices,
    required this.searching,
    required this.tapSearch,
    required this.noDevices,
    required this.tapDevice,
    required this.isDefault,
    required this.connect,
    required this.forgetDefault,
    required this.noName,
    required this.btUnavailable,
    required this.scanFailed,
    required this.connCancelled,
    required this.notConnectedTo,
    required this.permNearby,
    required this.permLocation,
    required this.noBle,
    required this.turnOnBt,
    required this.bleConnFailed,
    required this.bleDiscoveryFailed,
    required this.bleNoService,
    required this.bleNoChars,
    required this.bleSubscribeFailed,
    required this.bleDisconnected,
    required this.bleWriteFailed,
    required this.connFailed,
    required this.initFailed,
    required this.connLost,
    required this.adapterSilent,
    required this.commError,
    required this.dtcReadError,
    required this.noAtReply,
    required this.noEcuReply,
    required this.carNoAdapter,
    required this.carNoPermission,
    required this.carBluetoothOff,
    required this.carNoDevices,
    required this.carScanPermission,
    required this.carAdapter,
    required this.carMil,
    required this.carMilOn,
    required this.carDtcs,
    required this.carTrip,
    required this.carConsumption,
    required this.carAverage,
    required this.carEngine,
    required this.carBattery,
    required this.carLoad,
    required this.carThrottle,
    required this.carIntake,
    required this.carTrimShort,
    required this.carTrimLong,
    required this.carAndMore,
    required this.done,
    required this.undo,
    required this.editPanel,
    required this.editHint,
    required this.editStopped,
    required this.addBlock,
    required this.removeBlock,
    required this.changeMetric,
    required this.noRoom,
    required this.panelEmpty,
    required this.panelSlow,
    required this.formatNumber,
    required this.formatBar,
    required this.formatArc,
    required this.formatNeedle,
    required this.formatGraph,
    required this.formatSpeedo,
    required this.blockWidth,
    required this.blockHeight,
    required this.moveLeft,
    required this.moveRight,
    required this.moveUp,
    required this.moveDown,
    required this.searchMetric,
    required this.notReported,
    required this.nothingFound,
    required this.discard,
    required this.discardTitle,
    required this.discardBody,
    required this.restore,
    required this.restoreTitle,
    required this.restoreBody,
    required this.metrics,
    required this.metricGroups,
  });

  /// Primeiro idioma da lista do celular que o app tem; sem nenhum, inglês.
  static Strings resolve(List<Locale> locales) {
    for (final l in locales) {
      for (final s in all) {
        if (s.code == l.languageCode) return s;
      }
    }
    return en;
  }

  static const all = [en, pt, es];

  final String code;

  // telas
  final String themeTitle;
  final String themeHint;
  final String themeClassic;
  final String themeTrack;
  final String themeFormula;
  final String themeRetro;
  final String pageDrive;
  final String pageEngine;
  final String pageDiag;
  final String pageIncline;

  // comuns
  final String cancel;
  final String simulation;
  final String none;
  final String fault;
  final String faults;
  final String max;
  final String kmPerL;
  final String lPerH;

  // estados da conexão
  final String stIdle;
  final String stConnecting;
  final String stInitializing;
  final String stWaitingEcu;
  final String stConnected;
  final String stError;
  final String stReconnecting;
  final String disconnected;

  // malha de combustível e norma OBD
  final String loopOpen;
  final String loopClosed;
  final String loopOpenLoad;
  final String loopOpenFault;
  final String loopClosedFault;
  final String and;
  final String stdOther;

  // métricas
  final String consumption;
  final String average;
  final String engine;
  final String battery;
  final String load;
  final String throttle;
  final String intake;
  final String timing;
  final String loop;
  final String o2s1;
  final String o2s2;
  final String trimShort;
  final String trimLong;
  final String flexHint;
  final String tripDist;
  final String tripFuel;

  // diagnóstico
  final String milLabel;
  final String milOn;
  final String milOff;
  final String milBadge;
  final String kmWithMil;
  final String codes;
  final String reading;
  final String vehicle;
  final String standard;
  final String protocol;
  final String source;
  final String signal;
  final String drops;
  final String rereadCodes;
  final String clearFaults;
  final String clearHint;
  final String clearTitle;
  final String clearBody;
  final String clear;
  final String cleared;
  final String clearFailed;

  // barra de status e alertas
  final String disconnect;
  final String tapToDismiss;
  final String alertHot;
  final String alertBattery;
  final String alertMil;

  // inclinômetro
  final String inclinometer;
  final String inclineZeroTitle;
  final String inclineZeroBody;
  final String inclineZero;
  final String inclineZeroFlat;
  final String inclineResetMax;
  final String inclineNotCalibrated;
  final String roll;
  final String pitch;
  final String level;
  final String toRight;
  final String toLeft;
  final String uphill;
  final String downhill;
  final String leftShort;
  final String rightShort;
  final String accelUnavailable;

  // conexão
  final String tagline;
  final String search;
  final String simulationButton;
  final String inclineNoObd;
  final String btDevices;
  final String searching;
  final String tapSearch;
  final String noDevices;
  final String tapDevice;
  final String isDefault;
  final String connect;
  final String forgetDefault;
  final String noName;
  final String btUnavailable;
  final String scanFailed;
  final String connCancelled;
  final String notConnectedTo;
  final String permNearby;
  final String permLocation;
  final String noBle;
  final String turnOnBt;

  // erros do adaptador
  final String bleConnFailed;
  final String bleDiscoveryFailed;
  final String bleNoService;
  final String bleNoChars;
  final String bleSubscribeFailed;
  final String bleDisconnected;
  final String bleWriteFailed;
  final String connFailed;
  final String initFailed;
  final String connLost;
  final String adapterSilent;
  final String commError;
  final String dtcReadError;
  final String noAtReply;
  final String noEcuReply;

  // tela do Android Auto
  final String carNoAdapter;
  final String carNoPermission;
  final String carBluetoothOff;
  final String carNoDevices;
  final String carScanPermission;
  final String carAdapter;
  final String carMil;
  final String carMilOn;
  final String carDtcs;
  final String carTrip;
  final String carConsumption;
  final String carAverage;
  final String carEngine;
  final String carBattery;
  final String carLoad;
  final String carThrottle;
  final String carIntake;
  final String carTrimShort;
  final String carTrimLong;
  final String carAndMore;

  // compositor: por id da métrica e por grupo; `catalog_test.dart` cobra que não falte nenhum
  final String done;
  final String undo;
  final String editPanel;
  final String editHint;
  final String editStopped;
  final String addBlock;
  final String removeBlock;
  final String changeMetric;
  final String noRoom;
  final String panelEmpty;
  final String panelSlow;
  final String formatNumber;
  final String formatBar;
  final String formatArc;
  final String formatNeedle;
  final String formatGraph;
  final String formatSpeedo;
  final String blockWidth;
  final String blockHeight;
  final String moveLeft;
  final String moveRight;
  final String moveUp;
  final String moveDown;
  final String searchMetric;
  final String notReported;
  final String nothingFound;
  final String discard;
  final String discardTitle;
  final String discardBody;
  final String restore;
  final String restoreTitle;
  final String restoreBody;
  final Map<String, MetricName> metrics;
  final Map<String, String> metricGroups;

  static const pt = Strings(
    code: 'pt',
    themeTitle: 'Tema do painel',
    themeHint: 'Vale no celular e no Android Auto.',
    themeClassic: 'Clássico',
    themeTrack: 'Pista',
    themeFormula: 'Fórmula',
    themeRetro: 'Retrô',
    pageDrive: 'DIRIGIR',
    pageEngine: 'MOTOR',
    pageDiag: 'DIAGNÓSTICO',
    pageIncline: 'INCLINAÇÃO',
    cancel: 'Cancelar',
    simulation: 'simulação',
    none: 'nenhum',
    fault: 'falha',
    faults: 'falhas',
    max: 'máx',
    kmPerL: 'km/l',
    lPerH: 'l/h',
    stIdle: 'parado',
    stConnecting: 'conectando',
    stInitializing: 'inicializando',
    stWaitingEcu: 'sem ECU (ignição?)',
    stConnected: 'conectado',
    stError: 'erro',
    stReconnecting: 'reconectando',
    disconnected: 'desconectado',
    loopOpen: 'malha aberta',
    loopClosed: 'malha fechada',
    loopOpenLoad: 'aberta (carga)',
    loopOpenFault: 'aberta (falha)',
    loopClosedFault: 'fechada (falha)',
    and: 'e',
    stdOther: 'outra',
    consumption: 'consumo',
    average: 'média',
    engine: 'motor',
    battery: 'bateria',
    load: 'carga',
    throttle: 'borboleta',
    intake: 'admissão',
    timing: 'avanço',
    loop: 'malha',
    o2s1: 'sonda 1',
    o2s2: 'sonda 2',
    trimShort: 'trim curto',
    trimLong: 'trim longo',
    flexHint: 'Num flex, o trim longo andando para o positivo depois de abastecer indica etanol no tanque.',
    tripDist: 'dist',
    tripFuel: 'comb.',
    milLabel: 'luz injeção',
    milOn: 'ACESA',
    milOff: 'apagada',
    milBadge: 'INJEÇÃO',
    kmWithMil: 'km com luz',
    codes: 'códigos',
    reading: 'lendo...',
    vehicle: 'veículo',
    standard: 'norma',
    protocol: 'protocolo',
    source: 'fonte',
    signal: 'sinal',
    drops: 'quedas',
    rereadCodes: 'Reler códigos',
    clearFaults: 'Apagar falhas',
    clearHint: 'Apagar envia o modo 04 à ECU: limpa os códigos e a luz de injeção, mas não a causa.',
    clearTitle: 'Apagar falhas?',
    clearBody: 'Os códigos armazenados e a luz de injeção serão apagados na ECU.',
    clear: 'Apagar',
    cleared: 'Falhas apagadas',
    clearFailed: 'A ECU não confirmou o apagamento',
    disconnect: 'Desconectar',
    tapToDismiss: 'toque para dispensar',
    alertHot: 'MOTOR QUENTE',
    alertBattery: 'BATERIA BAIXA',
    alertMil: 'LUZ DE INJEÇÃO',
    inclinometer: 'Inclinômetro',
    inclineZeroTitle: 'Zerar inclinômetro?',
    inclineZeroBody: 'Pare o carro num lugar plano, com o celular já preso no suporte na posição de uso. A posição atual passa a valer 0° nos dois sentidos.',
    inclineZero: 'Zerar',
    inclineZeroFlat: 'Zerar no plano',
    inclineResetMax: 'Zerar máximos',
    inclineNotCalibrated: 'Sem calibração: supondo o celular em pé no suporte. Pare no plano e toque em "Zerar no plano".',
    roll: 'LATERAL',
    pitch: 'LONGITUDINAL',
    level: 'nivelado',
    toRight: 'para a direita',
    toLeft: 'para a esquerda',
    uphill: 'subida',
    downhill: 'descida',
    leftShort: 'esq',
    rightShort: 'dir',
    accelUnavailable: 'acelerômetro indisponível',
    tagline: 'computador de bordo · adaptador ELM327 por Bluetooth',
    search: 'Procurar',
    simulationButton: 'Simulação',
    inclineNoObd: 'Inclinômetro (sem OBD)',
    btDevices: 'DISPOSITIVOS BLUETOOTH',
    searching: 'procurando...',
    tapSearch: 'Toque em "Procurar".',
    noDevices: 'Nenhum dispositivo encontrado. O adaptador só aparece com a ignição no contato e some enquanto outro aparelho estiver conectado nele (ele aceita um cliente por vez).',
    tapDevice: 'Toque num dispositivo para conectar; ele passa a ser o padrão. O painel ESP32, se estiver ligado, perde a conexão enquanto o app estiver em uso.',
    isDefault: 'padrão',
    connect: 'Conectar',
    forgetDefault: 'Esquecer padrão',
    noName: '(sem nome)',
    btUnavailable: 'Bluetooth indisponível',
    scanFailed: 'varredura falhou',
    connCancelled: 'conexão cancelada',
    notConnectedTo: 'não conectou em',
    permNearby: 'permita "Dispositivos por perto" (Bluetooth) para este app nas configurações do Android',
    permLocation: 'no Android 11 ou anterior a varredura Bluetooth exige a permissão de localização',
    noBle: 'este aparelho não tem Bluetooth LE',
    turnOnBt: 'ligue o Bluetooth',
    bleConnFailed: 'conexão BLE falhou',
    bleDiscoveryFailed: 'descoberta de serviços falhou',
    bleNoService: 'serviço FFF0 ausente',
    bleNoChars: 'características FFF1/FFF2 ausentes',
    bleSubscribeFailed: 'subscribe FFF1 falhou',
    bleDisconnected: 'BLE desconectado',
    bleWriteFailed: 'escrita BLE falhou',
    connFailed: 'conexão falhou',
    initFailed: 'falha na inicialização',
    connLost: 'conexão caiu',
    adapterSilent: 'adaptador parou de responder',
    commError: 'erro de comunicação',
    dtcReadError: 'erro ao ler falhas',
    noAtReply: 'adaptador não respondeu aos comandos AT',
    noEcuReply: 'ECU não respondeu (ignição ligada?)',
    carNoAdapter: 'Com o carro parado, toque em "Adaptador" para escolher',
    carNoPermission: 'Com o carro parado, abra o app no celular e permita o Bluetooth',
    carBluetoothOff: 'Ligue o Bluetooth do celular',
    carScanPermission: 'Permita o Bluetooth para este app no celular',
    carNoDevices: 'Nenhum adaptador por perto. Ligue a ignição e desconecte outros aparelhos dele.',
    carAdapter: 'Adaptador',
    carMil: 'Luz de injeção',
    carMilOn: 'acesa',
    carDtcs: 'Códigos de falha',
    carTrip: 'Viagem',
    carConsumption: 'Consumo',
    carAverage: 'Média',
    carEngine: 'Motor',
    carBattery: 'Bateria',
    carLoad: 'Carga',
    carThrottle: 'Borboleta',
    carIntake: 'Admissão',
    carTrimShort: 'Trim curto',
    carTrimLong: 'Trim longo',
    carAndMore: 'e mais {n}',
    done: 'Concluir',
    undo: 'Desfazer',
    editPanel: 'Montar painel',
    editHint: 'Toque para mudar, segure para arrastar',
    editStopped: 'Pare o carro para montar o painel.',
    addBlock: 'Incluir bloco',
    removeBlock: 'Remover',
    changeMetric: 'Trocar métrica',
    noRoom: 'Não há espaço livre. Remova ou diminua um bloco.',
    panelEmpty: 'Inclua pelo menos um bloco.',
    panelSlow: 'Com tantas métricas, os valores vão atualizar mais devagar.',
    formatNumber: 'Número',
    formatBar: 'Barra',
    formatArc: 'Arco',
    formatNeedle: 'Ponteiro',
    formatGraph: 'Gráfico',
    formatSpeedo: 'Velocímetro',
    blockWidth: 'Largura',
    blockHeight: 'Altura',
    moveLeft: 'Mover para a esquerda',
    moveRight: 'Mover para a direita',
    moveUp: 'Mover para cima',
    moveDown: 'Mover para baixo',
    searchMetric: 'Buscar métrica',
    notReported: 'Seu carro não informa',
    nothingFound: 'Nenhuma métrica encontrada.',
    discard: 'Descartar',
    discardTitle: 'Descartar mudanças?',
    discardBody: 'O painel volta a ser como estava antes de abrir o editor.',
    restore: 'Restaurar padrão',
    restoreTitle: 'Restaurar o painel padrão?',
    restoreBody: 'O painel que você montou será apagado, em pé e deitado.',
    metrics: ptMetrics,
    metricGroups: ptMetricGroups,
  );

  static const en = Strings(
    code: 'en',
    themeTitle: 'Dashboard theme',
    themeHint: 'Applies to the phone and Android Auto.',
    themeClassic: 'Classic',
    themeTrack: 'Track',
    themeFormula: 'Formula',
    themeRetro: 'Retro',
    pageDrive: 'DRIVE',
    pageEngine: 'ENGINE',
    pageDiag: 'DIAGNOSTICS',
    pageIncline: 'INCLINE',
    cancel: 'Cancel',
    simulation: 'simulation',
    none: 'none',
    fault: 'fault',
    faults: 'faults',
    max: 'max',
    kmPerL: 'km/L',
    lPerH: 'L/h',
    stIdle: 'idle',
    stConnecting: 'connecting',
    stInitializing: 'initializing',
    stWaitingEcu: 'no ECU (ignition?)',
    stConnected: 'connected',
    stError: 'error',
    stReconnecting: 'reconnecting',
    disconnected: 'disconnected',
    loopOpen: 'open loop',
    loopClosed: 'closed loop',
    loopOpenLoad: 'open (load)',
    loopOpenFault: 'open (fault)',
    loopClosedFault: 'closed (fault)',
    and: 'and',
    stdOther: 'other',
    consumption: 'consumption',
    average: 'average',
    engine: 'engine',
    battery: 'battery',
    load: 'load',
    throttle: 'throttle',
    intake: 'intake',
    timing: 'timing',
    loop: 'loop',
    o2s1: 'O2 sensor 1',
    o2s2: 'O2 sensor 2',
    trimShort: 'short trim',
    trimLong: 'long trim',
    flexHint: 'On flex-fuel cars, a long trim that drifts positive after refueling points to ethanol in the tank.',
    tripDist: 'dist',
    tripFuel: 'fuel',
    milLabel: 'check engine',
    milOn: 'ON',
    milOff: 'off',
    milBadge: 'CHECK',
    kmWithMil: 'km with light on',
    codes: 'codes',
    reading: 'reading...',
    vehicle: 'vehicle',
    standard: 'standard',
    protocol: 'protocol',
    source: 'source',
    signal: 'signal',
    drops: 'drops',
    rereadCodes: 'Read again',
    clearFaults: 'Clear faults',
    clearHint: 'Clearing sends mode 04 to the ECU: it erases the codes and turns off the check engine light, but does not fix the cause.',
    clearTitle: 'Clear faults?',
    clearBody: 'The stored codes and the check engine light will be cleared in the ECU.',
    clear: 'Clear',
    cleared: 'Faults cleared',
    clearFailed: 'The ECU did not confirm the clearing',
    disconnect: 'Disconnect',
    tapToDismiss: 'tap to dismiss',
    alertHot: 'ENGINE HOT',
    alertBattery: 'LOW BATTERY',
    alertMil: 'CHECK ENGINE',
    inclinometer: 'Inclinometer',
    inclineZeroTitle: 'Zero the inclinometer?',
    inclineZeroBody: 'Park on level ground with the phone already in its mount, as you will use it. The current position becomes 0° in both directions.',
    inclineZero: 'Zero',
    inclineZeroFlat: 'Zero on level',
    inclineResetMax: 'Reset max',
    inclineNotCalibrated: 'Not calibrated: assuming the phone is upright in its mount. Park on level ground and tap "Zero on level".',
    roll: 'SIDE TILT',
    pitch: 'PITCH',
    level: 'level',
    toRight: 'to the right',
    toLeft: 'to the left',
    uphill: 'uphill',
    downhill: 'downhill',
    leftShort: 'left',
    rightShort: 'right',
    accelUnavailable: 'accelerometer unavailable',
    tagline: 'trip computer · ELM327 adapter over Bluetooth',
    search: 'Search',
    simulationButton: 'Simulation',
    inclineNoObd: 'Inclinometer (no OBD)',
    btDevices: 'BLUETOOTH DEVICES',
    searching: 'searching...',
    tapSearch: 'Tap "Search".',
    noDevices: 'No devices found. The adapter only shows up with the ignition on, and disappears while another device is connected to it (it accepts one client at a time).',
    tapDevice: 'Tap a device to connect; it becomes the default. The ESP32 dashboard, if it is on, loses its connection while the app is in use.',
    isDefault: 'default',
    connect: 'Connect',
    forgetDefault: 'Forget default',
    noName: '(no name)',
    btUnavailable: 'Bluetooth unavailable',
    scanFailed: 'scan failed',
    connCancelled: 'connection cancelled',
    notConnectedTo: 'could not connect to',
    permNearby: 'allow "Nearby devices" (Bluetooth) for this app in Android settings',
    permLocation: 'on Android 11 or earlier, Bluetooth scanning requires the location permission',
    noBle: 'this device has no Bluetooth LE',
    turnOnBt: 'turn on Bluetooth',
    bleConnFailed: 'BLE connection failed',
    bleDiscoveryFailed: 'service discovery failed',
    bleNoService: 'FFF0 service missing',
    bleNoChars: 'FFF1/FFF2 characteristics missing',
    bleSubscribeFailed: 'FFF1 subscribe failed',
    bleDisconnected: 'BLE disconnected',
    bleWriteFailed: 'BLE write failed',
    connFailed: 'connection failed',
    initFailed: 'initialization failed',
    connLost: 'connection lost',
    adapterSilent: 'adapter stopped responding',
    commError: 'communication error',
    dtcReadError: 'error reading faults',
    noAtReply: 'adapter did not answer the AT commands',
    noEcuReply: 'ECU did not answer (is the ignition on?)',
    carNoAdapter: 'While parked, tap "Adapter" to choose one',
    carNoPermission: 'While parked, open the app on your phone and allow Bluetooth',
    carBluetoothOff: 'Turn on Bluetooth on your phone',
    carScanPermission: 'Allow Bluetooth for this app on your phone',
    carNoDevices: 'No adapters nearby. Turn on the ignition and disconnect other devices from it.',
    carAdapter: 'Adapter',
    carMil: 'Check engine light',
    carMilOn: 'on',
    carDtcs: 'Fault codes',
    carTrip: 'Trip',
    carConsumption: 'Consumption',
    carAverage: 'Average',
    carEngine: 'Engine',
    carBattery: 'Battery',
    carLoad: 'Load',
    carThrottle: 'Throttle',
    carIntake: 'Intake',
    carTrimShort: 'Short trim',
    carTrimLong: 'Long trim',
    carAndMore: 'and {n} more',
    done: 'Done',
    undo: 'Undo',
    editPanel: 'Edit dashboard',
    editHint: 'Tap to change, hold to drag',
    editStopped: 'Stop the car to edit the dashboard.',
    addBlock: 'Add block',
    removeBlock: 'Remove',
    changeMetric: 'Change metric',
    noRoom: 'No free space. Remove or shrink a block.',
    panelEmpty: 'Add at least one block.',
    panelSlow: 'With this many metrics, values will update more slowly.',
    formatNumber: 'Number',
    formatBar: 'Bar',
    formatArc: 'Arc',
    formatNeedle: 'Needle',
    formatGraph: 'Graph',
    formatSpeedo: 'Speedometer',
    blockWidth: 'Width',
    blockHeight: 'Height',
    moveLeft: 'Move left',
    moveRight: 'Move right',
    moveUp: 'Move up',
    moveDown: 'Move down',
    searchMetric: 'Search metrics',
    notReported: 'Not reported by your car',
    nothingFound: 'No metrics found.',
    discard: 'Discard',
    discardTitle: 'Discard changes?',
    discardBody: 'The dashboard goes back to how it was before you opened the editor.',
    restore: 'Restore default',
    restoreTitle: 'Restore the default dashboard?',
    restoreBody: 'The dashboard you built will be deleted, in portrait and landscape.',
    metrics: enMetrics,
    metricGroups: enMetricGroups,
  );

  static const es = Strings(
    code: 'es',
    themeTitle: 'Tema del panel',
    themeHint: 'Se aplica en el teléfono y en Android Auto.',
    themeClassic: 'Clásico',
    themeTrack: 'Pista',
    themeFormula: 'Fórmula',
    themeRetro: 'Retro',
    pageDrive: 'CONDUCIR',
    pageEngine: 'MOTOR',
    pageDiag: 'DIAGNÓSTICO',
    pageIncline: 'INCLINACIÓN',
    cancel: 'Cancelar',
    simulation: 'simulación',
    none: 'ninguno',
    fault: 'falla',
    faults: 'fallas',
    max: 'máx',
    kmPerL: 'km/l',
    lPerH: 'l/h',
    stIdle: 'detenido',
    stConnecting: 'conectando',
    stInitializing: 'inicializando',
    stWaitingEcu: 'sin ECU (¿contacto?)',
    stConnected: 'conectado',
    stError: 'error',
    stReconnecting: 'reconectando',
    disconnected: 'desconectado',
    loopOpen: 'lazo abierto',
    loopClosed: 'lazo cerrado',
    loopOpenLoad: 'abierto (carga)',
    loopOpenFault: 'abierto (falla)',
    loopClosedFault: 'cerrado (falla)',
    and: 'y',
    stdOther: 'otra',
    consumption: 'consumo',
    average: 'promedio',
    engine: 'motor',
    battery: 'batería',
    load: 'carga',
    throttle: 'mariposa',
    intake: 'admisión',
    timing: 'avance',
    loop: 'lazo',
    o2s1: 'sonda 1',
    o2s2: 'sonda 2',
    trimShort: 'ajuste corto',
    trimLong: 'ajuste largo',
    flexHint: 'En autos flex, un ajuste largo que se va a positivo después de cargar combustible indica etanol en el tanque.',
    tripDist: 'dist',
    tripFuel: 'comb.',
    milLabel: 'check engine',
    milOn: 'ENCENDIDA',
    milOff: 'apagada',
    milBadge: 'CHECK',
    kmWithMil: 'km con la luz',
    codes: 'códigos',
    reading: 'leyendo...',
    vehicle: 'vehículo',
    standard: 'norma',
    protocol: 'protocolo',
    source: 'fuente',
    signal: 'señal',
    drops: 'caídas',
    rereadCodes: 'Releer códigos',
    clearFaults: 'Borrar fallas',
    clearHint: 'Borrar envía el modo 04 a la ECU: limpia los códigos y la luz de check engine, pero no la causa.',
    clearTitle: '¿Borrar fallas?',
    clearBody: 'Los códigos guardados y la luz de check engine se borrarán en la ECU.',
    clear: 'Borrar',
    cleared: 'Fallas borradas',
    clearFailed: 'La ECU no confirmó el borrado',
    disconnect: 'Desconectar',
    tapToDismiss: 'toca para cerrar',
    alertHot: 'MOTOR CALIENTE',
    alertBattery: 'BATERÍA BAJA',
    alertMil: 'CHECK ENGINE',
    inclinometer: 'Inclinómetro',
    inclineZeroTitle: '¿Poner el inclinómetro a cero?',
    inclineZeroBody: 'Detén el auto en un lugar plano, con el teléfono ya fijo en el soporte en la posición de uso. La posición actual pasa a valer 0° en ambos sentidos.',
    inclineZero: 'Poner a cero',
    inclineZeroFlat: 'Cero en plano',
    inclineResetMax: 'Borrar máximos',
    inclineNotCalibrated: 'Sin calibrar: se supone el teléfono vertical en el soporte. Detente en plano y toca "Cero en plano".',
    roll: 'LATERAL',
    pitch: 'LONGITUDINAL',
    level: 'nivelado',
    toRight: 'a la derecha',
    toLeft: 'a la izquierda',
    uphill: 'subida',
    downhill: 'bajada',
    leftShort: 'izq',
    rightShort: 'der',
    accelUnavailable: 'acelerómetro no disponible',
    tagline: 'computadora de a bordo · adaptador ELM327 por Bluetooth',
    search: 'Buscar',
    simulationButton: 'Simulación',
    inclineNoObd: 'Inclinómetro (sin OBD)',
    btDevices: 'DISPOSITIVOS BLUETOOTH',
    searching: 'buscando...',
    tapSearch: 'Toca "Buscar".',
    noDevices: 'No se encontraron dispositivos. El adaptador solo aparece con el contacto puesto y desaparece mientras otro equipo esté conectado a él (acepta un cliente por vez).',
    tapDevice: 'Toca un dispositivo para conectar; pasa a ser el predeterminado. El panel ESP32, si está encendido, pierde la conexión mientras la app esté en uso.',
    isDefault: 'predeterminado',
    connect: 'Conectar',
    forgetDefault: 'Olvidar predeterminado',
    noName: '(sin nombre)',
    btUnavailable: 'Bluetooth no disponible',
    scanFailed: 'falló la búsqueda',
    connCancelled: 'conexión cancelada',
    notConnectedTo: 'no se pudo conectar a',
    permNearby: 'permite "Dispositivos cercanos" (Bluetooth) para esta app en los ajustes de Android',
    permLocation: 'en Android 11 o anterior, la búsqueda Bluetooth exige el permiso de ubicación',
    noBle: 'este equipo no tiene Bluetooth LE',
    turnOnBt: 'enciende el Bluetooth',
    bleConnFailed: 'falló la conexión BLE',
    bleDiscoveryFailed: 'falló la búsqueda de servicios',
    bleNoService: 'falta el servicio FFF0',
    bleNoChars: 'faltan las características FFF1/FFF2',
    bleSubscribeFailed: 'falló la suscripción a FFF1',
    bleDisconnected: 'BLE desconectado',
    bleWriteFailed: 'falló la escritura BLE',
    connFailed: 'falló la conexión',
    initFailed: 'falló la inicialización',
    connLost: 'se perdió la conexión',
    adapterSilent: 'el adaptador dejó de responder',
    commError: 'error de comunicación',
    dtcReadError: 'error al leer las fallas',
    noAtReply: 'el adaptador no respondió a los comandos AT',
    noEcuReply: 'la ECU no respondió (¿contacto puesto?)',
    carNoAdapter: 'Con el auto detenido, toca "Adaptador" para elegir uno',
    carNoPermission: 'Con el auto detenido, abre la app en el teléfono y permite el Bluetooth',
    carBluetoothOff: 'Enciende el Bluetooth del teléfono',
    carScanPermission: 'Permite el Bluetooth para esta app en el teléfono',
    carNoDevices: 'No hay adaptadores cerca. Pon el contacto y desconecta otros equipos de él.',
    carAdapter: 'Adaptador',
    carMil: 'Luz de check engine',
    carMilOn: 'encendida',
    carDtcs: 'Códigos de falla',
    carTrip: 'Viaje',
    carConsumption: 'Consumo',
    carAverage: 'Promedio',
    carEngine: 'Motor',
    carBattery: 'Batería',
    carLoad: 'Carga',
    carThrottle: 'Mariposa',
    carIntake: 'Admisión',
    carTrimShort: 'Ajuste corto',
    carTrimLong: 'Ajuste largo',
    carAndMore: 'y {n} más',
    done: 'Listo',
    undo: 'Deshacer',
    editPanel: 'Armar panel',
    editHint: 'Toca para cambiar, mantén para arrastrar',
    editStopped: 'Detén el auto para armar el panel.',
    addBlock: 'Agregar bloque',
    removeBlock: 'Quitar',
    changeMetric: 'Cambiar métrica',
    noRoom: 'No hay espacio libre. Quita o achica un bloque.',
    panelEmpty: 'Agrega al menos un bloque.',
    panelSlow: 'Con tantas métricas, los valores se actualizarán más lento.',
    formatNumber: 'Número',
    formatBar: 'Barra',
    formatArc: 'Arco',
    formatNeedle: 'Aguja',
    formatGraph: 'Gráfico',
    formatSpeedo: 'Velocímetro',
    blockWidth: 'Ancho',
    blockHeight: 'Alto',
    moveLeft: 'Mover a la izquierda',
    moveRight: 'Mover a la derecha',
    moveUp: 'Mover hacia arriba',
    moveDown: 'Mover hacia abajo',
    searchMetric: 'Buscar métrica',
    notReported: 'Tu auto no lo informa',
    nothingFound: 'No se encontró ninguna métrica.',
    discard: 'Descartar',
    discardTitle: '¿Descartar cambios?',
    discardBody: 'El panel vuelve a como estaba antes de abrir el editor.',
    restore: 'Restaurar original',
    restoreTitle: '¿Restaurar el panel original?',
    restoreBody: 'Se borrará el panel que armaste, en vertical y horizontal.',
    metrics: esMetrics,
    metricGroups: esMetricGroups,
  );
}
