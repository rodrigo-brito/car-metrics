import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/strings.dart';
import 'app/layout_prefs.dart';
import 'app/theme_prefs.dart';
import 'app/vehicle_controller.dart';
import 'car/car_bridge.dart';
import 'obd/mock_source.dart';
import 'ui/pages/connect_page.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // antes da primeira tela, para não piscar o tema e o painel de fábrica
  await Future.wait([ThemePrefs.load(), LayoutPrefs.load()]);
  // fora da árvore de widgets: o Android Auto usa o mesmo controlador sem tela no celular
  final controller = VehicleController();
  unawaited(controller.loadLastCar());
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

class _PainelAppState extends State<PainelApp> with WidgetsBindingObserver {
  late final VehicleController _controller = widget.controller ?? VehicleController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    painelTheme.addListener(_onTheme);
  }

  /// As telas leem as cores direto de [Palette]: redesenha todas, inclusive as que estão por
  /// baixo, sem remontar (a navegação e a conexão continuam como estão).
  void _onTheme() {
    void refresh(Element e) {
      e.markNeedsBuild();
      if (e is RenderObjectElement) e.renderObject.markNeedsPaint();
      e.visitChildren(refresh);
    }

    refresh(context as Element);
  }

  @override
  void didChangeLocales(List<Locale>? locales) => setState(() {});

  @override
  void dispose() {
    painelTheme.removeListener(_onTheme);
    WidgetsBinding.instance.removeObserver(this);
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // trocar o idioma remonta as telas: elas leem os textos direto de tr
      key: ValueKey(tr.code),
      locale: Locale(tr.code),
      supportedLocales: [for (final s in Strings.all) Locale(s.code)],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      title: 'Painel OBD2',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: ConnectPage(controller: _controller, autoScan: widget.autoScan),
    );
  }
}
