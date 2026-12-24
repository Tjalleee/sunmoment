// Review 5, §7 (r5-f): Settings ordered. "Thuis en weg" (who is home,
// per weekday, the pause, the quiet hours with a stable title), each
// appliance's details under its own "Meer details", short summaries, the
// evening time as a list, labels above the compare fields.
import 'helpers_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/safe_start_card.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart' show tariffFromFields;
import 'package:sunmoment/core/sun_gain.dart' show kWasherRunKwh;

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

Settings _utrecht() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'});

const _cheapNights = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  Future<void> pump(WidgetTester t, Settings s) async {
    t.view.physicalSize = const Size(1080, 7000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    await t.pumpWidget(_app(SettingsScreen(settings: s)));
    await t.pumpAndSettle();
  }

  Future<void> open(WidgetTester t, String key) async {
    await t.ensureVisible(find.byKey(ValueKey(key)));
    await t.pumpAndSettle();
    // Kernflow A5: a part of one of the six groups, open already.
    await openPart(t, key);
    await t.pumpAndSettle();
  }

  Finder inGroup(String group, Finder f) =>
      find.descendant(of: find.byKey(ValueKey(group)), matching: f);

  testWidgets('"Thuis en weg": home, per weekday, pause, quiet hours',
      (t) async {
    final s = _utrecht()..contract = _cheapNights;
    await pump(t, s);
    expect(find.text(S.grpThuisWeg), findsOneWidget);
    expect(find.text(S.thuisKortIemand), findsOneWidget);
    await open(t, 'groep_thuis');
    for (final key in ['weekrooster', 'pauze', 'stille_uren']) {
      expect(inGroup('groep_thuis', find.byKey(ValueKey(key))), findsOneWidget,
          reason: key);
    }
    expect(inGroup('groep_thuis', find.text(S.thuisVraag)), findsOneWidget);
    expect(find.text(S.weekroosterTitel), findsOneWidget);
    // A stable title; the hours in the line under it.
    expect(find.text(S.stilleUrenTitel), findsOneWidget);
    expect(find.textContaining(S.stilleUrenTijden('22:00', '07:00')),
        findsOneWidget);
    await t.tap(find.byKey(const ValueKey('stille_uren')));
    await t.pumpAndSettle();
    expect(s.quietHours, isTrue);
    expect(find.text(S.stilleUrenTitel), findsOneWidget);
    expect(find.text('${S.thuisKortIemand} · ${S.stilleUrenAanKort}'),
        findsOneWidget);

    // Not in Apparaten or Meldingen any more.
    await open(t, 'groep3');
    await open(t, 'groep5');
    for (final g in ['groep3', 'groep5']) {
      for (final key in ['weekrooster', 'pauze', 'weg', 'stille_uren']) {
        expect(inGroup(g, find.byKey(ValueKey(key))), findsNothing,
            reason: '$g $key');
      }
    }
  });

  testWidgets('quiet hours only where they can do something', (t) async {
    // Cycle 3, group G: with panels the sun plan keeps out of them, so
    // the switch is there; without panels and with one price it is not.
    await pump(t, _utrecht()..hasPanels = false);
    await open(t, 'groep_thuis');
    expect(find.byKey(const ValueKey('stille_uren')), findsNothing);
    expect(find.text(S.stilleUrenTitel), findsNothing);
  });

  testWidgets('quiet hours with panels and one price: the switch is there',
      (t) async {
    await pump(t, _utrecht());
    await open(t, 'groep_thuis');
    expect(find.byKey(const ValueKey('stille_uren')), findsOneWidget);
  });

  testWidgets('an away period shows in Meldingen and "Thuis en weg"',
      (t) async {
    final now = placeNow();
    final until = DateTime(now.year, now.month, now.day + 5);
    final s = _utrecht()
      ..awayFrom = isoDay(DateTime(now.year, now.month, now.day))
      ..awayUntil = isoDay(until);
    await pump(t, s);
    // Under Meldingen and under "Thuis en weg"; and (kernflow A5) once in
    // the summary of the group they are parts of.
    expect(find.text(S.wegKort(S.datumKort(until))), findsNWidgets(3));
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('groep5')),
            matching: find.text(S.wegKort(S.datumKort(until)))),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('groep_thuis')),
            matching: find.text(S.wegKort(S.datumKort(until)))),
        findsOneWidget);
  });

  testWidgets('each appliance: only "Welke timer?", the rest folded',
      (t) async {
    await pump(t, _utrecht());
    await open(t, 'groep3');
    expect(find.text(S.timerVraag), findsOneWidget);
    expect(find.byKey(const ValueKey('kwh_wasmachine')), findsNothing);
    expect(find.byKey(const ValueKey('programma_duur')), findsNothing);
    expect(find.text(S.timerStapVraag), findsNothing);
    final details = find.byKey(const ValueKey('details_wasmachine'));
    expect(details, findsOneWidget);
    expect(find.byKey(const ValueKey('details_vaatwasser')), findsOneWidget);
    // Closed, it says what is set.
    expect(
        find.descendant(
            of: details,
            matching: find.textContaining(S.withKwh(S.decimal(kWasherRunKwh, digits: 2)))),
        findsOneWidget);
    await t.ensureVisible(details);
    await t.tap(find.descendant(of: details, matching: find.byType(ListTile)).first);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('kwh_wasmachine')), findsOneWidget);
    expect(
        find.descendant(
            of: details,
            matching: find.byKey(const ValueKey('programma_duur'))),
        findsOneWidget);
    // The dishwasher's stay closed.
    expect(find.byKey(const ValueKey('kwh_vaatwasser')), findsNothing);
  });

  testWidgets('summaries: the price in figures, the heat pump', (t) async {
    final s = _utrecht()
      ..heatPumpKw = 2.5
      ..ownTariff = tariffFromFields('0,28', '0,05', 'EUR');
    await pump(t, s);
    expect(
        find.text(S.tariefKortKaal(S.moneyIso('EUR', S.perKwhInput(0.28, 'EUR')),
            S.moneyIso('EUR', S.perKwhInput(0.05, 'EUR')))),
        findsOneWidget);
    expect(find.textContaining(S.warmtepompKort('2,5')), findsOneWidget);
    expect(find.text(S.grpDak), findsOneWidget);
  });

  testWidgets('the evening time is a list, as the morning', (t) async {
    final s = _utrecht()..eveningNotification = true;
    await pump(t, s);
    await open(t, 'groep5');
    final row = find.text(S.tijdAvondmelding);
    await t.ensureVisible(row);
    await t.tap(row);
    await t.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsNothing);
    await t.tap(find.byKey(const ValueKey('avondtijd_20_30')));
    await t.pumpAndSettle();
    expect((s.eveningHour, s.eveningMinute), (20, 30));
  });

  // P046-5: the list starts where the text says ("vanaf 16:00").
  test('evening choices: 16:00 to 22:00, a current time kept', () {
    final l = eveningTimeChoices(const TimeOfDay(hour: 21, minute: 0));
    expect(l.first, const TimeOfDay(hour: Settings.eveningEarliestHour, minute: 0));
    expect(l.last, const TimeOfDay(hour: 22, minute: 0));
    expect(l, hasLength(13));
    final odd = eveningTimeChoices(const TimeOfDay(hour: 16, minute: 45));
    expect(odd, contains(const TimeOfDay(hour: 16, minute: 45)));
    expect(odd, hasLength(14));
  });

  test('the safe-start card names "Thuis en weg" for moved keys', () {
    for (final k in [
      'someoneHome',
      'homecomingHour',
      'weekHome',
      'quietHours',
      'quietUntil',
      'away'
    ]) {
      expect(resetGroupName(k), S.grpThuisWeg, reason: k);
    }
    expect(resetGroupName('washerRunKwh'), S.grpApparaten);
  });
}
