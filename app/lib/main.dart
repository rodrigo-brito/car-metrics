import 'package:flutter/material.dart';

import 'app/vehicle_controller.dart';
import 'car/car_bridge.dart';
import 'obd/mock_source.dart';
import 'ui/pages/connect_page.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // fora da árvore de widgets: o Android Auto usa o mesmo controlador sem tela no celular
  final controller = VehicleController();
  CarBridge(controller).attach();
  // só em teste: --dart-define=SIMULAR=true preenche a tela do carro sem tocar no celular
  if (const bool.fromEnvironment('SIMULAR')) controller.start(MockSource());
  runApp(PainelApp(controller: controller));
}

/// Painel OBD2: computador de bordo no celular: mesmas métricas e páginas do painel ESP32,
/// lendo o adaptador KONNWEI (ELM327 por BLE) direto, ou um mock para desenvolver sem o carro.
class PainelApp extends StatefulWidget {
  const PainelApp({super.key, this.controller, this.autoScan = true});

  /// null = cria um próprio (testes).
  final VehicleController? controller;

  /// Varrer o Bluetooth ao abrir (false nos testes).
  final bool autoScan;

  @override
  State<PainelApp> createState() => _PainelAppState();
}

class _PainelAppState extends State<PainelApp> {
  late final VehicleController _controller = widget.controller ?? VehicleController();

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Painel OBD2',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: ConnectPage(controller: _controller, autoScan: widget.autoScan),
    );
  }
}
