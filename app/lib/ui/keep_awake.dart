import 'package:flutter/services.dart';

/// Impede a tela de apagar enquanto o painel está aberto. Sem isso o Android congela o app
/// segundos depois e a conexão com o adaptador cai.
class KeepAwake {
  KeepAwake._();

  static const channel = MethodChannel('painel_obd2/screen');

  static Future<void> set(bool on) async {
    try {
      await channel.invokeMethod<void>('keepOn', on);
    } on MissingPluginException {
      // fora do Android, ou sem tela (Android Auto)
    }
  }
}
