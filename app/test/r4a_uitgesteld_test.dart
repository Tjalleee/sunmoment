// Review 6, the items deferred from round 3 (internal notes
// review-6-ronde-3-uitgesteld.md), agent R4-A: §11.12 the trial notice
// five days before the end, §13.3 what a housemate changed, §13.6 a
// housemate starts with a code, §2.5 one place picker, §3.6 "Herinner me
// om 13:00", §2.13 a plan for a normal day without a forecast.
// (§11.18: test/r4a_access_v2_test.dart.)
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/measure_log.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/phone_name.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/banners.dart';
import 'package:sunmoment/ui/today/timer_reminder.dart';
import 'package:sunmoment/ui/top10_cards.dart';

import 'helpers_clock.dart';
import 'nep_meldingen.dart';
import 'helpers_icon.dart';
import 'helpers_start.dart';

Widget _app(Widget home, {AppLanguage l = AppLanguage.nl}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(l.languageCode, l.countryCode),
      home: home,
    );

Widget _card(Widget card) =>
    _app(Scaffold(body: SingleChildScrollView(child: card)));

void _freshPrefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _home() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'});

class _Offline implements WeatherSource {
  int asked = 0;
  int calls = 0;
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) async {
    asked++;
    calls++;
    throw const SocketException('offline');
  }
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    _freshPrefs();
    // Today (§2.13) starts reading the measurements in its test's fake
    // time; that read never ends once the test is over, and a later join
    // (§13.6) waited for it for ever. Each test starts without it.
    MeasureLog.debugReset();
  });
  tearDown(() => usePlaceZone(null));

  group('§11.12 the trial says five days before the end that it ends', () {
    final start = DateTime.utc(2026, 11, 1, 9);
    // A trial of 21 calendar days (no usable-day count).
    final access = Access(trialStartUtc: start, purchased: false);
    DateTime day(int n) => start.add(Duration(days: n - 1, hours: 1));

    test('due on day 17 to 19 (five to three days left), not on 16 or 20',
        () async {
      expect(access.trialDaysLeft(day(16)), 6);
      expect(await trialSoonDue(access, day(16)), isFalse);
      expect(access.trialDaysLeft(day(17)), 5);
      expect(await trialSoonDue(access, day(17)), isTrue);
      expect(await trialSoonDue(access, day(19)), isTrue);
      // The last two days have the banner on the context card.
      expect(access.trialDaysLeft(day(20)), 2);
      expect(await trialSoonDue(access, day(20)), isFalse);
      // Never when bought, or free.
      expect(
          await trialSoonDue(
              Access(trialStartUtc: start, purchased: true), day(17)),
          isFalse);
      expect(
          await trialSoonDue(
              Access(
                  trialStartUtc: start, purchased: false, nothingToLock: true),
              day(17)),
          isFalse);
    });

    test('a grey trial is due on the same days as a sunny one', () async {
      // P041-1 pinned the extended trial (due when 1 to 3 counted days were
      // missing). Since 28 November 2026 there is no extension: the trial
      // is 21 calendar days (internal notes), grey or not.
      final s = placeToUtc(DateTime(2027, 3, 1, 9));
      Access grey(int counted) => Access(
          trialStartUtc: s,
          purchased: false,
          usableSince: '2027-03-01',
          usableDays: {
            for (var i = 1; i <= counted; i++) isoDay(DateTime(2027, 3, i))
          });
      // Day 17 (5 days left): due, with 2 or with 17 sunny days.
      final day17 = placeToUtc(DateTime(2027, 3, 17, 10));
      await withClock(Clock.fixed(day17), () async {
        expect(grey(2).trialDaysLeft(day17), 5);
        expect(await trialSoonDue(grey(2), day17), isTrue);
        expect(await trialSoonDue(grey(16), day17), isTrue);
      });
      // Day 23: over, also with only 5 sunny days.
      final day23 = placeToUtc(DateTime(2027, 3, 23, 10));
      await withClock(Clock.fixed(day23), () async {
        expect(grey(5).inTrial(day23), isFalse);
        expect(await trialSoonDue(grey(5), day23), isFalse);
      });
    });

    testWidgets('one notice in the queue; after "Begrepen" never again',
        (t) async {
      await withClock(Clock.fixed(day(17)), () async {
        var opened = 0;
        Widget card() => _card(OneNoticeCard(
            key: UniqueKey(),
            trialSoonFor: access,
            priceNoticesFor: _home(),
            onOpenFull: () => opened++));
        await t.pumpWidget(card());
        await _settle(t);
        expect(find.byKey(const ValueKey('proef_bijna')), findsOneWidget);
        expect(find.text(S.proefNog(5)), findsOneWidget);
        expect(find.text(S.bekijkVolledig), findsOneWidget);
        // Nothing was measured: no line about what the trial brought.
        expect(find.byKey(const ValueKey('proef_bijna_resultaat')),
            findsNothing);
        await t.tap(find.byKey(const ValueKey('proef_bijna_ok')));
        await _settle(t);
        expect(find.byKey(const ValueKey('proef_bijna')), findsNothing);
        expect(await trialSoonDue(access, day(18)), isFalse);
        await t.pumpWidget(card());
        await _settle(t);
        expect(find.byKey(const ValueKey('proef_bijna')), findsNothing);
        expect(opened, 0);
      });
    });

    testWidgets('"Bekijk de volledige versie" opens it and closes the notice',
        (t) async {
      await withClock(Clock.fixed(day(18)), () async {
        var opened = 0;
        await t.pumpWidget(_card(OneNoticeCard(
            trialSoonFor: access,
            priceNoticesFor: _home(),
            onOpenFull: () => opened++)));
        await _settle(t);
        await t.tap(find.byKey(const ValueKey('proef_bijna_bekijk')));
        await _settle(t);
        expect(opened, 1);
        expect(await trialSoonDue(access, day(18)), isFalse);
      });
    });

    testWidgets('it shows what the trial brought, when something was ticked',
        (t) async {
      await withClock(Clock.fixed(day(17)), () async {
        _freshPrefs({
          'sun_log_v1': jsonEncode(['2026-11-05|vaatwasser']),
        });
        await t.pumpWidget(_card(OneNoticeCard(
            trialSoonFor: access,
            priceNoticesFor: _home(),
            onOpenFull: () {})));
        await _settle(t);
        expect(find.byKey(const ValueKey('proef_bijna_resultaat')),
            findsOneWidget);
      });
    });

    testWidgets('Settings opens at "SunMoment volledig"', (t) async {
      t.view.physicalSize = const Size(400, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(SettingsScreen(settings: _home(), openFull: true)));
      // It opens once it is known who has what, then the page moves.
      await _settle(t);
      await _settle(t);
      // The group is open: its purchase card is built and in view.
      expect(find.byKey(const ValueKey('groep6')).hitTestable(), findsWidgets);
    });
  });

  group('§13.3 "Je huisgenoot veranderde iets" says what', () {
    Map<String, dynamic> shared(Settings s) =>
        sharedDataOf(sharedSettingsOf(s))!;

    test('the sync keeps what changed, with the values of plain fields',
        () async {
      final before = _home()..panels = 10;
      final after = _home()
        ..panels = 12
        ..applianceIds = {'wasmachine'};
      await SharedSettingsStore.save({'b': shared(before)});
      await SharedSettingsStore.noteChanges({'b': shared(after)});
      expect(await SharedSettingsStore.changedDevice(), 'b');
      final what = await SharedSettingsStore.changedWhat();
      expect(what['panels'], [10, 12]);
      // A list: no values, only that it changed.
      expect(what['applianceIds'], [null, null]);
      expect(what.containsKey('placeName'), isFalse);
      await SharedSettingsStore.clearChanged();
      expect(await SharedSettingsStore.changedWhat(), isEmpty);
    });

    test('the parts: panels and place with values, the rest by its group',
        () {
      expect(
          housemateChangeParts({
            'panels': [10, 12]
          }),
          ['${S.aantalPanelen}: 10 → 12']);
      expect(
          housemateChangeParts({
            'placeName': ['Utrecht', 'Zeist'],
            'lat': [52.1, 52.09],
            'lon': [5.1, 5.23],
            'applianceIds': [null, null],
            'washerTimerKind': ['startIn', 'endTime'],
          }),
          ['${S.grpPlaats}: \u2068Utrecht\u2069 → \u2068Zeist\u2069', S.grpApparaten]);
      // The arrow turns in a right-to-left language.
      expect(
          housemateChangeParts({
            'panels': [10, 12]
          }, rtl: true).single,
          contains('←'));
      // Never more than three, and then it says there is more.
      final many = housemateChangeParts({
        'panels': [10, 12],
        'placeName': ['Utrecht', 'Zeist'],
        'applianceIds': [null, null],
        'evPhases': [0, 1],
        'priceContract': [null, null],
      });
      expect(many, hasLength(4));
      expect(many.last, '…');
      // Noted by an older version: nothing to say, the card as before.
      expect(housemateChangeParts(const {}), isEmpty);
    });

    testWidgets('the card: "Anna: Aantal panelen: 10 → 12"', (t) async {
      _freshPrefs({
        SharedSettingsStore.changedKey: 'b',
        SharedSettingsStore.whatKey: jsonEncode({
          'panels': [10, 12]
        }),
        PhoneNames.othersKey: jsonEncode({'b': 'Anna'}),
      });
      await t.pumpWidget(_card(const HousemateChangedCard()));
      await _settle(t);
      expect(find.text(S.huisgenootVeranderd), findsOneWidget);
      expect(find.text('\u2068Anna\u2069: ${S.aantalPanelen}: 10 → 12'), findsOneWidget);
    });

    testWidgets('25.15.1: what this phone set otherwise on its own line',
        (t) async {
      _freshPrefs({
        SharedSettingsStore.changedKey: 'b',
        SharedSettingsStore.whatKey: jsonEncode({
          'panels': [10, 12],
          'placeName': ['Zeist', 'Utrecht'],
        }),
        SharedSettingsStore.changedByThemKey: jsonEncode(['panels']),
      });
      await t.pumpWidget(_card(const HousemateChangedCard()));
      await _settle(t);
      expect(find.text('${S.aantalPanelen}: 10 → 12'), findsOneWidget);
      expect(
          find.text(S.huisgenootEigenAnders(
              S.veld(S.grpPlaats, '\u2068Zeist\u2069 → \u2068Utrecht\u2069'))),
          findsOneWidget);
    });

    testWidgets('without a name and without what: the card as it was',
        (t) async {
      _freshPrefs({SharedSettingsStore.changedKey: 'b'});
      await t.pumpWidget(_card(const HousemateChangedCard()));
      await _settle(t);
      expect(find.text(S.huisgenootVeranderd), findsOneWidget);
      expect(find.byKey(const ValueKey('huisgenoot_veranderd_wat')),
          findsNothing);
    });
  });

  group('§13.6 a housemate starts with a pairing code', () {
    const url = 'https://sync.example.dev';
    tearDown(() => housemateSettingsReader = peekHousemateSettings);

    test('the settings of the housemate are read before this phone has any',
        () async {
      final store = <String, Map<String, String>>{};
      final client = MockClient((r) async {
        final p = r.url.pathSegments;
        if (r.method == 'GET' && p.length == 2) {
          return http.Response(jsonEncode({'devices': store[p[1]] ?? {}}), 200);
        }
        if (r.method == 'PUT' && p.length == 3) {
          (store[p[1]] ??= {})[p[2]] = r.body;
          return http.Response('', 204);
        }
        return http.Response('', 404);
      });
      resetSyncThrottle();
      // Phone A: set up, starts a household and syncs.
      final a = InMemorySharedPreferencesAsync.empty();
      SharedPreferencesAsyncPlatform.instance = a;
      final sa = _home()..panels = 14;
      SharedPreferences.setMockInitialValues(
          {'settings_v1': jsonEncode(sa.toJson())});
      final ha = await startHousehold();
      await syncHousehold(client: client, url: url, force: true);
      // Phone B: no settings at all, joins with the code.
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      SharedPreferences.setMockInitialValues({});
      expect((await peekHousemateSettings(client: client, url: url)).data, isNull);
      await joinHousehold(ha.pairingCode);
      final shared = (await peekHousemateSettings(client: client, url: url)).data;
      expect(shared, isNotNull);
      expect(shared!['placeName'], 'Utrecht');
      expect(shared['panels'], 14);
      // Only a read: B wrote no block.
      expect(store.values.single.length, 1);
      // No network: nothing, no error.
      final offline =
          MockClient((_) async => throw const SocketException('x'));
      final off = await peekHousemateSettings(client: offline, url: url);
      expect(off.data, isNull);
      expect(off.offline, isTrue);
    });

    testWidgets('the welcome screen has the row; with the settings the app '
        'goes straight on, in this phone\'s language', (t) async {
      t.view.physicalSize = const Size(400, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      useLanguage(AppLanguage.en);
      addTearDown(() => useLanguage(AppLanguage.nl));
      // Already linked (the household screen did that part).
      await t.runAsync(() async {
        final other = Household.create();
        await joinHousehold(other.pairingCode);
      });
      final theirs = _home()
        ..panels = 14
        ..setPlace(Country.nl.places.firstWhere((p) => p.name == 'Zwolle'));
      housemateSettingsReader = () async =>
          (data: sharedDataOf(sharedSettingsOf(theirs)), offline: false);
      Settings? done;
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (s) => done = s),
          l: AppLanguage.en));
      await _settle(t);
      // Review 7, fix 25: behind "Al SunMoment ergens anders?".
      expect(find.byKey(const ValueKey('huisgenoot_start')), findsNothing);
      await t.tap(find.byKey(const ValueKey('al_elders')));
      await _settle(t);
      final row = find.byKey(const ValueKey('huisgenoot_start'));
      expect(row, findsOneWidget);
      expect(find.text(S.huisgenootStart), findsOneWidget);
      await t.tap(row);
      await _settle(t);
      await _settle(t);
      // R5-B (user test): never by itself: a visible choice first.
      expect(done, isNull);
      expect(find.text(S.huisInstellingenVraag), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('start_overnemen_ja')));
      await _settle(t);
      await _settle(t);
      expect(done, isNotNull);
      expect(done!.placeName, 'Zwolle');
      expect(done!.panels, 14);
      expect(done!.language, AppLanguage.en);
      final saved = await t.runAsync(Settings.load);
      expect(saved!.placeName, 'Zwolle');
    });

    testWidgets('no shared settings (an older phone): linked, and the '
        'normal questions follow', (t) async {
      t.view.physicalSize = const Size(400, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.runAsync(() async {
        await joinHousehold(Household.create().pairingCode);
      });
      housemateSettingsReader = () async => (data: null, offline: false);
      Settings? done;
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (s) => done = s)));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('al_elders')));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('huisgenoot_start')));
      await _settle(t);
      expect(done, isNull);
      expect(find.text(S.huisgenootStartGeen), findsOneWidget);
      expect(find.text(S.welkomTitel), findsOneWidget);
      expect(await t.runAsync(Household.load), isNotNull);
    });

    testWidgets('not linked yet: the row opens the code screen', (t) async {
      t.view.physicalSize = const Size(400, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('al_elders')));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('huisgenoot_start')));
      await _settle(t);
      expect(find.byType(HouseholdScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('huis_scan')), findsOneWidget);
    });
  });

  group('§2.5 one place picker', () {
    test('every detailed country has five large towns from its own list', () {
      for (final c in Country.values) {
        if (c == Country.world) {
          expect(c.largeTowns, isEmpty);
          continue;
        }
        expect(c.largeTowns, hasLength(5), reason: c.name);
        expect(c.largeTowns.every(c.places.contains), isTrue, reason: c.name);
      }
    });

    test('the search: the start of a name first, without accents', () {
      expect(searchCountryPlaces(Country.nl, 'utr').first.name, 'Utrecht');
      expect(searchCountryPlaces(Country.ch, 'zurich').first.name, 'Zürich');
      expect(searchCountryPlaces(Country.be, 'bruxelles').first.name,
          'Brussel / Bruxelles');
      expect(searchCountryPlaces(Country.nl, ''), isEmpty);
      expect(searchCountryPlaces(Country.nl, 'qqqzzz'), isEmpty);
      expect(searchCountryPlaces(Country.de, 'a').length, lessThanOrEqualTo(8));
    });

    testWidgets('the field, five tiles, the lock line; a tile picks',
        (t) async {
      // The villages and postcodes are set here, not read from the assets:
      // a read started inside a widget test only finishes while the test
      // gives the real clock time, so the bar "still reading" could spin
      // through every pumpAndSettle below (and a read left pending by an
      // earlier test stayed pending for the rest of the file). The two
      // Zwolles of the village file: the twin of the town in Overijssel,
      // and the village in Gelderland.
      debugSetVillages({
        'NL': const [
          Place('Zwolle', 52.51, 6.09, null, null, null, null, null,
              'Overijssel'),
          Place('Zwolle', 52.03, 6.66, null, null, null, null, null,
              'Gelderland'),
        ],
      }, const {
        '8011': (52.51, 6.09)
      }, const {
        '8011': 'Zwolle'
      });
      addTearDown(() => debugSetVillages(const {}));
      Place? picked;
      await t.pumpWidget(_app(Scaffold(
          body: StatefulBuilder(
              builder: (c, set) => PlacePicker(
                  country: Country.nl,
                  selected: picked,
                  onSelected: (p) => set(() => picked = p))))));
      await t.pumpAndSettle();
      expect(find.text(S.typJePlaats), findsOneWidget);
      expect(findIcon(Icons.search), findsOneWidget);
      expect(find.byKey(const ValueKey('plaats_tegels')), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNWidgets(5));
      expect(find.text(S.geenGpsRegel), findsOneWidget);
      expect(findIcon(Icons.lock_outline), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('plaats_tegel_Rotterdam')));
      await t.pumpAndSettle();
      expect(picked?.name, 'Rotterdam');
      // Chosen: the tiles go, the name stands in the field.
      expect(find.byKey(const ValueKey('plaats_tegels')), findsNothing);
      expect(find.text('Rotterdam'), findsOneWidget);
      // Typing searches; no hit says what to do.
      await t.enterText(find.byType(TextField), 'zwo');
      await t.pumpAndSettle();
      // The town of the list comes first; the village Zwolle in Gelderland
      // follows it, with its province under it.
      expect(find.text('Zwolle'), findsNWidgets(2));
      expect(find.text('Overijssel'), findsOneWidget);
      expect(find.text('Gelderland'), findsOneWidget);
      expect(find.byKey(const ValueKey('plaats_laden')), findsNothing);
      await t.enterText(find.byType(TextField), 'qqqzzz');
      await t.pumpAndSettle();
      expect(find.text(S.geenPlaatsGevonden), findsOneWidget);
      await t.enterText(find.byType(TextField), 'zwo');
      await t.pumpAndSettle();
      await t.tap(find.text('Zwolle').first);
      await t.pumpAndSettle();
      expect(picked?.name, 'Zwolle');
      expect(picked?.lat, 52.5, reason: 'the town, not the village');
    });

    testWidgets('the introduction and Settings use the same picker',
        (t) async {
      t.view.physicalSize = const Size(400, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
      await answerPanelsYesIfOpen(t);
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      expect(find.byType(PlacePicker), findsOneWidget);
      expect(find.byType(DropdownMenu<Place?>), findsNothing);
      // "Geen adres, geen GPS" stands above it already.
      expect(find.byKey(const ValueKey('plaats_geen_gps')), findsNothing);
      expect(find.byKey(const ValueKey('plaats_tegels')), findsOneWidget);

      await t.pumpWidget(_app(SettingsScreen(key: UniqueKey(), settings: _home())));
      await _settle(t);
      await t.tap(find.text(S.grpPlaats).first);
      await _settle(t);
      await t.pumpAndSettle();
      expect(find.byType(PlacePicker), findsOneWidget);
      expect(find.byType(DropdownMenu<Place>), findsNothing);
      expect(find.byKey(const ValueKey('plaats_geen_gps')), findsOneWidget);
      // A town is chosen: its name in the field, no tiles.
      expect(find.text('Utrecht'), findsWidgets);
      expect(find.byKey(const ValueKey('plaats_tegels')), findsNothing);
    });
  });

  group('§3.6 "Herinner me om 13:00"', () {
    late FakeNotificationStore phone;
    // A washer whose timer reaches 3 hours.
    const washer = Appliance(
        id: 'wasmachine',
        peakKw: 2.0,
        programDuration: Duration(minutes: 112),
        peakDuration: Duration(minutes: 12),
        timerKind: TimerKind.startIn,
        maxTimerAhead: Duration(hours: 3));
    // Read in the tests: the town's clock is set in setUp.
    late DateTime now;
    late PlannedRun run;
    setUp(() {
      now = placeToUtc(DateTime(2026, 11, 16, 9, 0));
      run = PlannedRun(
          appliance: washer,
          startUtc: placeToUtc(DateTime(2026, 11, 16, 16, 0)));
    });

    Future<void> setUpPhone() async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      phone = FakeNotificationStore()..install();
      await Notifications.useTimeZone('Europe/Amsterdam');
    }

    test('the instruction says from when; the message says what to set', () {
      final i = timerInstruction(run, now);
      expect(i.beyondTimerRange, isTrue);
      final from = i.settableFromUtc!;
      expect(from.isAfter(now) && from.isBefore(run.startUtc), isTrue);
      final text = TimerReminderButton.textFor(run, from);
      expect(text.title, S.applianceName('wasmachine'));
      // What the timer needs at that moment, within its reach.
      final then = timerInstruction(run, from.add(const Duration(minutes: 1)));
      expect(then.beyondTimerRange, isFalse);
      expect(then.delay, const Duration(hours: 3));
      expect(clockAt(from), '13:00');
      expect(text.body,
          'Wasmachine: Zet de timer op 3\u00A0uur. Start rond 16:00');
    });

    testWidgets('one tap: one message at that moment with "Timer gezet"; '
        'gone when the run is done', (t) async {
      await withClock(Clock.fixed(now), () async {
        await t.runAsync(setUpPhone);
        final from = timerInstruction(run, now).settableFromUtc!;
        await t.pumpWidget(_card(
            TimerReminderButton(run: run, settableFromUtc: from)));
        await _settle(t);
        final button = find.byKey(const ValueKey('herinner_me_wasmachine'));
        expect(button, findsOneWidget);
        expect(find.text(S.herinnerMeOm(clockAt(from))), findsOneWidget);
        // Nothing is planned before the tap.
        expect(phone.pending, isEmpty);
        await t.tap(button);
        await _settle(t);
        expect(phone.pending.keys, [7]);
        expect(phone.at(7), startsWith('2026-11-16T${clockAt(from)}'));
        final p =
            MessagePayload.decode(phone.pending[7]!['payload'] as String?)!;
        expect(p.kind, MessagePayload.reminder);
        expect(p.runs, ['wasmachine']);
        expect(p.timers, ['wasmachine']);
        expect(find.text(S.herinneringGezet(clockAt(from))), findsOneWidget);
        expect((await t.runAsync(Notifications.timerReminder))?.run,
            'wasmachine');
        // Another run done: it stays. This run done: it goes.
        await t.runAsync(
            () => markWidgetRunDone(DateTime(2026, 11, 16), 'vaatwasser'));
        expect(phone.pending.keys, [7]);
        await t.runAsync(
            () => markWidgetRunDone(DateTime(2026, 11, 16), 'wasmachine'));
        expect(phone.pending, isEmpty);
        expect(await t.runAsync(Notifications.timerReminder), isNull);
      });
    });

    testWidgets('"Annuleren" takes the message away again', (t) async {
      await withClock(Clock.fixed(now), () async {
        await t.runAsync(setUpPhone);
        final from = timerInstruction(run, now).settableFromUtc!;
        await t.pumpWidget(_card(
            TimerReminderButton(run: run, settableFromUtc: from)));
        await _settle(t);
        await t.tap(find.byKey(const ValueKey('herinner_me_wasmachine')));
        await _settle(t);
        expect(phone.pending.keys, [7]);
        await t.tap(find.byKey(const ValueKey('herinnering_weg_wasmachine')));
        await _settle(t);
        expect(phone.pending, isEmpty);
        expect(find.byKey(const ValueKey('herinner_me_wasmachine')),
            findsOneWidget);
      });
    });

    // Verbeteringen ronde 2 (F11): tomorrow's moment is offered now
    // ("Herinner me morgen om 13:00",
    // test/extra_v2f_herinneringen_test.dart); the day after is not.
    testWidgets('not for the day after tomorrow, and not when the moment is '
        'here', (t) async {
      await withClock(Clock.fixed(now), () async {
        for (final from in [
          placeToUtc(DateTime(2026, 11, 18, 13, 0)),
          now.add(const Duration(minutes: 2)),
        ]) {
          await t.pumpWidget(_card(TimerReminderButton(
              key: UniqueKey(), run: run, settableFromUtc: from)));
          await _settle(t);
          expect(find.byType(OutlinedButton), findsNothing);
        }
      });
    });

    test('a tap on its "Timer gezet" answers in the message\'s own place',
        () async {
      await withClock(Clock.fixed(now), () async {
        await setUpPhone();
        await Notifications.scheduleTimerReminder(
            title: 'Wasmachine',
            body: 'b',
            atUtc: placeToUtc(DateTime(2026, 11, 16, 13, 0)),
            run: 'wasmachine');
        final p =
            MessagePayload.decode(phone.pending[7]!['payload'] as String?)!;
        phone.deliver(7);
        await Notifications.confirmMorningAction(p, 'wasmachine');
        expect(phone.active.keys, [7]);
      });
    });
  });

  group('§2.13 a plan without a forecast', () {
    test('a normal day: dark at night, light at noon, between grey and clear',
        () {
      final from = DateTime.utc(2026, 6, 14, 22);
      final steps = typicalDaySteps(52.1, 5.1, from);
      expect(steps, hasLength(48));
      expect(steps.first.startUtc, from);
      expect(steps.every((s) => s.estimated && !s.tempKnown), isTrue);
      // 00:00 local: no light. 13:00 local: light.
      expect(steps[0].ghi, 0);
      final noon = steps.firstWhere((s) => s.startUtc.hour == 11);
      expect(noon.ghi, greaterThan(300));
      // Less than a clear sky (1098 · cos z · …), more than nothing.
      expect(noon.ghi, lessThan(900));
      expect(noon.dni + noon.dhi, greaterThan(0));
      // December gives much less than June.
      final dec = typicalDaySteps(52.1, 5.1, DateTime.utc(2026, 12, 14, 23))
          .firstWhere((s) => s.startUtc.hour == 11);
      expect(dec.ghi, lessThan(noon.ghi / 3));
      // The same day twice: the same plan (nothing random).
      expect(typicalDaySteps(52.1, 5.1, from)[14].ghi, steps[14].ghi);
    });

    testWidgets('the first start without internet: a plan, with the label',
        (t) async {
      t.view.physicalSize = const Size(420, 2600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      // SCEN #1: in June (enough sun for a plan); in winter there is no
      // plan, and no label (test/scen_b_test.dart).
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 6, 15, 8))), () async {
        final s = _home()..timersConfirmed = true;
        final w = _Offline();
        await t.pumpWidget(_app(TodayScreen(settings: s, weather: w)));
        for (var i = 0; i < 6; i++) {
          await _settle(t);
        }
        expect(find.byType(ErrorView), findsNothing);
        expect(find.byKey(const ValueKey('gewone_dag')), findsOneWidget);
        expect(find.textContaining(S.gewoneDagLabel), findsOneWidget);
        // 24.1.1/24.8.1: a button to try again, as on the stale banner.
        final retry = find.descendant(
            of: find.byKey(const ValueKey('gewone_dag')),
            matching: find.text(S.opnieuw));
        expect(retry, findsOneWidget);
        final before = w.calls;
        await t.tap(retry);
        for (var i = 0; i < 3; i++) {
          await _settle(t);
        }
        expect(w.calls, greaterThan(before));
        // R8 #7: a grey verdict without a forecast is a guess: never
        // "Weinig zon" as a fact in the day's card.
        final title = t.widget<Text>(find.byKey(const ValueKey('hero_title')));
        expect(title.data, isNot(S.weinigZon));
        // Not counted for the trial: that sun is not today's.
        final a = await t.runAsync(Access.load);
        expect(a!.usableDays, isEmpty);
      });
    });

    testWidgets('the normal-day note: announced, with a retry button',
        (t) async {
      t.view.physicalSize = const Size(420, 2600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 6, 15, 8))), () async {
        final s = _home()..timersConfirmed = true;
        final w = _Offline();
        await t.pumpWidget(_app(TodayScreen(settings: s, weather: w)));
        for (var i = 0; i < 6; i++) {
          await _settle(t);
        }
        final banner = find.byKey(const ValueKey('gewone_dag'));
        final live = find.ancestor(
            of: banner,
            matching: find.byWidgetPredicate((x) =>
                x is Semantics && x.properties.liveRegion == true));
        expect(live, findsWidgets);
        final retry =
            find.descendant(of: banner, matching: find.text(S.opnieuw));
        expect(retry, findsOneWidget);
        final before = w.asked;
        await t.tap(retry);
        for (var i = 0; i < 6; i++) {
          await _settle(t);
        }
        expect(w.asked, greaterThan(before));
      });
    });

    testWidgets('a kept forecast past 72 h: the label says why it went',
        (t) async {
      t.view.physicalSize = const Size(420, 2600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final now = placeToUtc(DateTime(2026, 6, 15, 8));
      await withClock(Clock.fixed(now), () async {
        final s = _home()..timersConfirmed = true;
        await t.runAsync(() => ForecastCache(
                fetchedUtc: now.subtract(const Duration(hours: 80)),
                lat: s.lat,
                lon: s.lon,
                steps: typicalDaySteps(s.lat, s.lon,
                    now.subtract(const Duration(hours: 80))))
            .save());
        await t.pumpWidget(_app(TodayScreen(settings: s, weather: _Offline())));
        for (var i = 0; i < 6; i++) {
          await _settle(t);
        }
        expect(find.byKey(const ValueKey('gewone_dag')), findsOneWidget);
        expect(find.textContaining(S.verwachtingTeOud), findsOneWidget);
      });
    });

    testWidgets('with a forecast there is no such label', (t) async {
      t.view.physicalSize = const Size(420, 2600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await atRoofTime(8, 0, () async {
        final s = _home()..timersConfirmed = true;
        await t.pumpWidget(_app(TodayScreen(
            settings: s,
            weather: FakeWeatherSource(
                firstDayUtc: roofTodayUtc(),
                cloudFactorPerDay: const [1.0, 0.6]))));
        for (var i = 0; i < 6; i++) {
          await _settle(t);
        }
        expect(find.byKey(const ValueKey('gewone_dag')), findsNothing);
      });
    });
  });
}
