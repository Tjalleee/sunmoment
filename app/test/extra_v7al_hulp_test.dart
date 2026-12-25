// Ronde 7, groep AL: Instellingen en de veelgestelde vragen. The help
// pages (internal notes, through tool/faq_gen.py) follow what rounds 4-6 built:
// sticky advice, the home battery, the backup, the midday rest, the timer
// brands and the "Melding komt niet?" screen, in all 23 languages, with
// the app's own names; the flags behind those answers are pinned here, so
// a flag turned off fails this test until the answer changes too.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show rankHours;
import 'package:sunmoment/data/day_prices.dart' show DayPrices;
import 'package:sunmoment/core/tariff.dart' show HourBlock;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/content_width.dart' show ContentWidth;
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/info_screens.dart' show MeldingHulpScreen;
import 'package:sunmoment/ui/settings/grid_hours_screen.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';

/// Spaces and apostrophes the same way on both sides (as faq_talen_test).
String _norm(String s) => s
    .replaceAll('\u00A0', ' ')
    .replaceAll('\u202F', ' ')
    .replaceAll('’', "'");

/// [label] as a help page quotes it: no closing full stop.
String _bare(String label) => label.replaceAll(RegExp(r'[.。]$'), '');

String _all(List<FaqItem> list) =>
    _norm([for (final (q, a) in list) ...[q, ...a]].join('\n'));

int _index(List<FaqItem> list, String question) =>
    list.indexWhere((q) => q.$1 == question);

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(const {});
  });

  group('the help pages follow rounds 4-6', () {
    test('the flags behind the new answers are on', () {
      // "Ik heb een thuisbatterij": the advice to charge from the grid on
      // a cheap night, and why not with hourly prices; the evening runs
      // from the battery; the own round trip.
      expect(kBatteryGridAdvice, isTrue);
      expect(kBatteryGridDynamicNote, isTrue);
      expect(kEveningBattery, isTrue);
      expect(kOwnBatteryRoundTrip, isTrue);
      // "Ik heb een nieuwe telefoon": the automatic backup.
      expect(kAutoBackup, isTrue);
      // The dryer: the midday rest beside the night.
      expect(kSecondQuietBlock, isTrue);
      // The timer: what each brand's manual says.
      expect(kTimerBrands, isTrue);
    });

    test('every language names the new places as the app shows them', () {
      for (final MapEntry(key: l, value: list) in faqByLanguage.entries) {
        final s = Strings.of(l);
        final text = _all(list);
        for (final name in [
          s.hulpMelding,
          s.testMeldingKnop,
          s.backupTitel,
          s.stilleUren2Titel,
          s.wanneerMoment,
          s.meerDetails,
          s.timerMerkKop,
        ]) {
          expect(text, contains(_norm(_bare(name))), reason: '${l.name}: $name');
        }
      }
    });

    test('the car is filled in under Appliances, in every language', () {
      final nl = faqByLanguage[AppLanguage.nl]!;
      final car = _index(nl, 'Elektrische auto, boiler of warmtepomp');
      expect(car, greaterThanOrEqualTo(0));
      for (final MapEntry(key: l, value: list) in faqByLanguage.entries) {
        expect(_norm(list[car].$2.first),
            contains(_norm(Strings.of(l).grpApparaten)),
            reason: l.name);
      }
    });

    test('"why the time moves" stands after the forecast, in every '
        'language, with three answers', () {
      final nl = faqByLanguage[AppLanguage.nl]!;
      final forecast = _index(nl, 'Klopt de verwachting niet?');
      final sticky =
          _index(nl, 'Waarom verschuift het tijdstip, of juist niet?');
      expect(sticky, forecast + 1);
      final en = faqByLanguage[AppLanguage.en]!;
      expect(en[sticky].$1, 'Why does the time move, or why does it not?');
      for (final MapEntry(key: l, value: list) in faqByLanguage.entries) {
        expect(list, hasLength(nl.length), reason: l.name);
        expect(list[sticky].$2, hasLength(3), reason: l.name);
      }
      // The places the app finds by number stay where they were.
      expect(nl[faqNettingIndex].$1, contains('saldeer'));
      expect(nl[faqNlDynamicIndex.$1].$1,
          'Mijn energie-app noemt andere uren of prijzen');
    });

    test('the battery answers: three more, before "never controls it"', () {
      final nl = faqByLanguage[AppLanguage.nl]!;
      final b = _index(nl, 'Ik heb een thuisbatterij of stekkerbatterij');
      expect(nl[b].$2, hasLength(8));
      // Since linking (1.0.33) the app can read a linked battery.
      expect(nl[b].$2.last, startsWith('De app stuurt je batterij nooit aan.'));
      expect(nl[b].$2[5], contains('vaste goedkope uren'));
      expect(nl[b].$2[5], contains('elk uur'));
    });

    test('"per uur of per kwartier": half-hour prices count per hour too, '
        'as the answer now says', () {
      // A NEM-style day: 48 half hours, each hour's two halves 10 and 30.
      final p = DayPrices(
          zone: 'NSW1',
          day: '2026-12-23',
          startUtc: DateTime.utc(2026, 12, 22, 13),
          step: const Duration(minutes: 30),
          prices: [for (var i = 0; i < 48; i++) i.isEven ? 10.0 : 30.0]);
      final hours = rankHours(p);
      expect(hours, hasLength(24));
      expect(hours.every((h) => h.mean == 20), isTrue);
      final nl = faqByLanguage[AppLanguage.nl]!;
      final q = _index(nl, 'Kijkt de app per uur of per kwartier?');
      expect(nl[q].$2.first, contains('per half uur'));
      expect(faqByLanguage[AppLanguage.en]![q].$2.first,
          contains('per half hour'));
      expect(faqByLanguage[AppLanguage.ja]![q].$2.first, contains('30分'));
    });

    test('Japanese: no space after a full stop', () {
      expect(_all(faqJa), isNot(contains('。 ')));
    });
  });

  group('the questions screen', () {
    testWidgets('each question is a heading for a screen reader',
        (t) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(const MaterialApp(home: FaqScreen()));
      final first = faqNl.first.$1;
      final node = t.getSemantics(find.text(first));
      expect(node.flagsCollection.isHeader, isTrue);
      handle.dispose();
    });

    testWidgets('a search with one hit opens its answer, once', (t) async {
      await t.pumpWidget(const MaterialApp(home: FaqScreen()));
      final nl = faqNl;
      final i = _index(nl, 'Waarom verschuift het tijdstip, of juist niet?');
      final answer = nl[i].$2.first;
      expect(find.text(answer), findsNothing);
      await t.enterText(
          find.byKey(const ValueKey('faq_zoek')), 'verschuift tijdstip');
      await t.pumpAndSettle();
      expect(find.text(nl[i].$1), findsOneWidget);
      expect(find.text(answer), findsOneWidget);
      // Closed by the reader: stays closed while the search stays.
      await t.tap(find.text(nl[i].$1));
      await t.pumpAndSettle();
      expect(find.text(answer), findsNothing);
      await t.enterText(
          find.byKey(const ValueKey('faq_zoek')), 'verschuift tijdstip ');
      await t.pumpAndSettle();
      expect(find.text(answer), findsNothing);
    });

    testWidgets('several hits stay closed', (t) async {
      await t.pumpWidget(const MaterialApp(home: FaqScreen()));
      await t.enterText(find.byKey(const ValueKey('faq_zoek')), 'batterij');
      await t.pumpAndSettle();
      expect(find.byType(ExpansionTile).evaluate().length, greaterThan(1));
      for (final e in find.byType(ExpansionTile).evaluate()) {
        expect((e.widget as ExpansionTile).controller!.isExpanded, isFalse);
      }
    });
  });

  group('Settings', () {
    testWidgets('the switch "Dagmelding" says what it is for', (t) async {
      usePlaceZone('Europe/Amsterdam');
      addTearDown(() => usePlaceZone(null));
      SettingsAccordion.debugAllOpen = true;
      addTearDown(() => SettingsAccordion.debugAllOpen = false);
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          hasPanels: true,
          panels: 10,
          applianceIds: {'wasmachine'},
          timersConfirmed: true);
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl', 'NL')],
          locale: const Locale('nl', 'NL'),
          home: SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('meldingen_aan')), findsOneWidget);
      expect(find.byKey(const ValueKey('meldingen_aan_uitleg')),
          findsOneWidget);
      expect(find.text(S.kanaalDagUitleg), findsOneWidget);
    });

    testWidgets('"Melding komt niet?" also under Hulp en info', (t) async {
      usePlaceZone('Europe/Amsterdam');
      addTearDown(() => usePlaceZone(null));
      SettingsAccordion.debugAllOpen = true;
      addTearDown(() => SettingsAccordion.debugAllOpen = false);
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          hasPanels: true,
          panels: 10,
          applianceIds: {'wasmachine'},
          timersConfirmed: true);
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl', 'NL')],
          locale: const Locale('nl', 'NL'),
          home: SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      final row = find.byKey(const ValueKey('hulp_melding_rij'));
      expect(row, findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('groep7')), matching: row),
          findsOneWidget);
      await t.ensureVisible(row);
      await t.pumpAndSettle();
      await t.tap(row);
      // The check of this phone reads its channels: real time, as
      // r6r3a_ui_test does.
      for (var i = 0; i < 12; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(MeldingHulpScreen), findsOneWidget);
    });

    test('grid hours: a block moved to the quarter is known', () {
      HourBlock b(int f, int t) => gridBlockFrom(f, t)!;
      expect(gridBlockRounded(0, 60, b(0, 60)), isFalse);
      expect(gridBlockRounded(22 * 60, 6 * 60, b(22 * 60, 6 * 60)), isFalse);
      expect(gridBlockRounded(22 * 60 + 10, 6 * 60, b(22 * 60 + 10, 6 * 60)),
          isTrue);
      expect(gridBlockRounded(9 * 60, 17 * 60 + 50, b(9 * 60, 17 * 60 + 50)),
          isTrue);
      // Midnight as the end: 00:00, not moved.
      expect(gridBlockRounded(22 * 60, 0, b(22 * 60, 0)), isFalse);
    });

    testWidgets('grid hours: the same block twice is said, not dropped '
        'silently; the screen keeps the readable width', (t) async {
      final s = Settings(
          country: Country.de,
          placeName: 'Köln',
          lat: 50.9,
          lon: 6.9,
          hasPanels: true,
          timersConfirmed: true);
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: GridHoursScreen(settings: s, save: () async {})));
      expect(find.byType(ContentWidth), findsOneWidget);
      Future<void> add() async {
        await t.tap(find.byKey(const ValueKey('net_uren_toevoegen')));
        await t.pumpAndSettle();
        await t.tap(find.text('OK'));
        await t.pumpAndSettle();
        await t.tap(find.text('OK'));
        await t.pumpAndSettle();
      }

      await add();
      expect(s.gridCheapBlocks, hasLength(1));
      expect(find.text(S.alNetUrenAlEr), findsNothing);
      await add();
      expect(s.gridCheapBlocks, hasLength(1));
      expect(find.text(S.alNetUrenAlEr), findsOneWidget);
    });
  });
}
