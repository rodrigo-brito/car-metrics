import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:painel_tr4/l10n/strings.dart';
import 'package:painel_tr4/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('escolhe o primeiro idioma do celular que o app tem', () {
    expect(Strings.resolve(const [Locale('es', 'AR')]), Strings.es);
    expect(Strings.resolve(const [Locale('pt', 'PT')]), Strings.pt);
    expect(Strings.resolve(const [Locale('fr'), Locale('es')]), Strings.es);
    expect(Strings.resolve(const [Locale('fr')]), Strings.en);
    expect(Strings.resolve(const []), Strings.en);
  });

  testWidgets('trocar o idioma do celular troca as telas', (tester) async {
    SharedPreferences.setMockInitialValues({});
    debugStrings = null;
    addTearDown(() => debugStrings = Strings.pt);
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    tester.platformDispatcher.localesTestValue = const [Locale('es', 'AR')];
    await tester.pumpWidget(const PainelApp(autoScan: false));
    await tester.pump();
    expect(find.text('Buscar'), findsOneWidget);
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    await tester.pump();
    await tester.pump();
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Buscar'), findsNothing);
  });
}
