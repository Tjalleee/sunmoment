// The first minutes: a town that was typed but not tapped is never lost
// or swapped for an earlier one, what was filled in stays when the user
// goes back, and the side the panels face follows the country.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_s_start_test.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/theme.dart';

Finder _key(String k) => find.byKey(ValueKey(k));

Future<void> _settle(WidgetTester t, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 60));
  }
}

Future<void> _tap(WidgetTester t, String k) async {
  await t.ensureVisible(_key(k).first);
  await t.pump();
  await t.tap(_key(k).first);
  await _settle(t, 3);
}

/// "Verder" or "Toon mijn plan".
Future<void> _next(WidgetTester t) async {
  await t.tap(find.byWidgetPredicate((w) => w is FilledButton).last);
  await _settle(t);
}

Settings? _done;

Future<void> _open(WidgetTester t, {String cc = 'NL'}) async {
  _done = null;
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 2.6;
  addTearDown(t.view.reset);
  t.platformDispatcher.localeTestValue = Locale('nl', cc);
  addTearDown(t.platformDispatcher.clearLocaleTestValue);
  await t.runAsync(loadWorldPlaces);
  await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: OnboardingScreen(onFinished: (s) => _done = s)));
  await _settle(t);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Read before any screen: a read begun inside a test's own time never
  // ends.
  setUpAll(() async {
    await loadWorldPlaces();
    await loadVillages('DE');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });

  testWidgets('a typed town is taken by "Toon mijn plan"', (t) async {
    await _open(t);
    await _tap(t, 'panelen_ja');
    await _next(t);
    await t.enterText(find.byType(TextField).first, 'Zeewolde');
    await _settle(t, 2);
    await _next(t);
    expect(_done?.placeName, 'Zeewolde');
  });

  testWidgets('never the earlier town while another one is typed', (t) async {
    await _open(t);
    await _tap(t, 'panelen_ja');
    await _next(t);
    await t.enterText(find.byType(TextField).first, 'Zeewolde');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await _settle(t, 2);
    await t.enterText(find.byType(TextField).first, 'Ro');
    await _settle(t, 2);
    await _next(t);
    expect(_done, isNull);
    // Towns starting with those letters are in the list: tap one.
    expect(find.text(S.kiesPlaatsUitLijst), findsOneWidget);
    // One town left: that is the one.
    await t.enterText(find.byType(TextField).first, 'Roermond');
    await _settle(t, 2);
    await _next(t);
    expect(_done?.placeName, 'Roermond');
  });

  testWidgets('letters inside another name are not the town meant',
      (t) async {
    await _open(t, cc: 'DE');
    await _tap(t, 'panelen_ja');
    await _next(t);
    await t.enterText(find.byType(TextField).first, 'Graz');
    await _settle(t, 3);
    // Only Sigrazhofen has the letters in Germany.
    expect(find.widgetWithText(ListTile, 'Sigrazhofen'), findsOneWidget);
    await _next(t);
    expect(_done, isNull);
    await _tap(t, 'plaats_elders_0');
    await _next(t);
    expect(_done!.country, Country.at);
    expect(_done!.placeName, 'Graz');
  });

  testWidgets('a town only typed still gets the question how the power is paid',
      (t) async {
    await _open(t);
    await _tap(t, 'panelen_nee');
    await _next(t);
    await t.enterText(find.byType(TextField).first, 'Zeewolde');
    await _settle(t, 2);
    await _next(t);
    expect(_done, isNull);
    expect(find.byType(ContractFields), findsOneWidget);
    await _next(t);
    expect(_done?.placeName, 'Zeewolde');
    expect(_done?.hasPanels, isFalse);
  });

  testWidgets('a name that is no town is called that', (t) async {
    await _open(t);
    await _tap(t, 'panelen_ja');
    await _next(t);
    await t.enterText(find.byType(TextField).first, 'asdfgh');
    await _settle(t, 2);
    expect(find.text(S.geenPlaatsGevonden), findsOneWidget);
  });

  testWidgets('a home abroad: the town brings its country along', (t) async {
    await _open(t);
    await _tap(t, 'panelen_ja');
    await _next(t);
    await t.enterText(find.byType(TextField).first, 'Geilo');
    await _settle(t, 3);
    expect(find.text(S.geenPlaatsGevonden), findsOneWidget);
    // Not every small town abroad is known by name; a larger one is.
    await t.enterText(find.byType(TextField).first, 'Kopenhagen');
    await _settle(t, 3);
    await _tap(t, 'plaats_elders_0');
    await _next(t);
    expect(_done!.country, Country.dk);
    expect(_done!.placeName, 'København');
    expect(placesElsewhere('Alicante', country: Country.nl).first.$1, 'ES');
    // Half a name says nothing yet.
    expect(placesElsewhere('Alic', country: Country.nl), isEmpty);
    expect(placesElsewhere('Alicante', country: Country.world, cc: 'ES'),
        isEmpty);
  });

  testWidgets('the battery of an off-grid home stays after a look at "Nee"',
      (t) async {
    await _open(t);
    await _tap(t, 'iets_anders');
    await _tap(t, 'panelen_offgrid');
    await _next(t);
    await t.enterText(find.byType(TextField).first, 'Zeewolde');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await _settle(t, 2);
    await _next(t);
    await t.enterText(_key('offgrid_kwh'), '9,6');
    await _settle(t, 2);
    Future<void> back() async {
      await t.tap(find.text(S.terug));
      await _settle(t, 3);
    }

    await back();
    await back();
    await _tap(t, 'panelen_nee');
    if (_key('panelen_offgrid').evaluate().isEmpty) {
      await _tap(t, 'iets_anders');
    }
    await _tap(t, 'panelen_offgrid');
    await _next(t);
    await _next(t);
    expect(t.widget<TextField>(_key('offgrid_kwh')).controller!.text, '9,6');
    await _next(t);
    expect(_done?.offGrid?.batteryKwh, 9.6);
  });

  testWidgets('reading a housemate\'s settings shows that it is busy',
      (t) async {
    await t.runAsync(() => joinHousehold(Household.create().pairingCode));
    final answer = Completer<({Map<String, Object?>? data, bool offline})>();
    housemateSettingsReader = () => answer.future;
    addTearDown(() => housemateSettingsReader = peekHousemateSettings);
    await _open(t);
    expect(_key('al_elders_bezig'), findsNothing);
    await _tap(t, 'al_elders');
    await _tap(t, 'huisgenoot_start');
    expect(_key('al_elders_bezig'), findsOneWidget);
    answer.complete((data: null, offline: false));
    await _settle(t);
    expect(_key('al_elders_bezig'), findsNothing);
  });

  testWidgets('Australia: north before a town is picked', (t) async {
    // The clock of a phone in Perth; a European one would be asked for its
    // country first.
    await _open(t, cc: 'ZA');
    if (find.byType(CountryPicker).evaluate().isEmpty) {
      await _tap(t, 'taal_land_wijzig');
    }
    t.widget<CountryPicker>(find.byType(CountryPicker)).onChanged('AU');
    await _settle(t);
    await _tap(t, 'panelen_ja');
    await _next(t);
    expect(find.text(S.iRichtingGeschat(S.compassLong[0])), findsOneWidget);
    expect(find.text(S.iRichtingGeschat(S.compassLong[4])), findsNothing);
  });

  test('a town is known by its other ways to write it', () {
    const koeln = Place('Köln', 50.9, 7.0);
    expect(isNameOf('Koeln', koeln), isTrue);
    expect(isNameOf('koln', koeln), isTrue);
    expect(isNameOf('Kolnische', koeln), isFalse);
    expect(isNameOf('Perth', const Place('Perth, ON', 44.9, -76.2)), isTrue);
  });
}
