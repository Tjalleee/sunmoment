// An amount that is half typed is not an error yet; one that is left like
// that is. And the answers of another roof go with the move.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/place_group.dart';
import 'package:sunmoment/ui/setup_fields.dart';

Widget _app(Widget body) => MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl')],
    home: Scaffold(body: SingleChildScrollView(child: body)));

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  testWidgets('a price is not red at "0" and "0,"', (t) async {
    final price = TextEditingController(), export = TextEditingController();
    addTearDown(price.dispose);
    addTearDown(export.dispose);
    await t.pumpWidget(_app(
        TariffFields(price: price, export: export, currency: 'EUR')));
    final field = find.byType(TextField).first;
    await t.showKeyboard(field);
    for (final part in ['0', '0,', '0,0', '0,28']) {
      await t.enterText(field, part);
      await t.pumpAndSettle();
      expect(find.text(S.tariefFout), findsNothing, reason: part);
    }
    // Left at zero: said.
    await t.enterText(field, '0,');
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    expect(find.text(S.tariefFout), findsOneWidget);
  });

  testWidgets('a yearly yield is not red at "3" and "35"', (t) async {
    final c = TextEditingController();
    addTearDown(c.dispose);
    await t.pumpWidget(_app(YearlyYieldField(controller: c)));
    final field = find.byType(TextField);
    await t.showKeyboard(field);
    for (final part in ['3', '35', '3500']) {
      await t.enterText(field, part);
      await t.pumpAndSettle();
      expect(t.widget<TextField>(field).decoration!.errorText, isNull,
          reason: part);
    }
    await t.enterText(field, '35');
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    expect(t.widget<TextField>(field).decoration!.errorText,
        yearlyKwhError('35'));
  });

  test('"Ja, ander dak" asks again when the system was installed', () {
    final s = Settings(
        placeName: 'Berlin', lat: 52.5, lon: 13.4, country: Country.de)
      ..panels = 10
      ..answerDeNewSystem(true);
    startRoofOver(s);
    expect(s.deNewSystem, isNull);
    expect(s.exportLimitW, isNull);
  });

  test('the way to the place names the group it is in', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.ogOnderweg, contains(S.grpPlaatsPanelen), reason: l.name);
    }
    useLanguage(AppLanguage.nl);
  });
}
