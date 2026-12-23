import 'dart:async';

import 'package:painel_tr4/l10n/strings.dart';

/// Os testes procuram os textos em português; o idioma padrão do flutter_test é inglês.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  debugStrings = Strings.pt;
  await testMain();
}
