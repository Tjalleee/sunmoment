// Cycle 3, group W (angles 221–230: ecosystem fit), 17 November 2026:
// internal notes. Read with the launch
// switches as config.dart has them (decision G1).
//
// 226: "Plan delen" (the shortcut on the app icon) for a home without
//      panels handed over a sun plan for ten panels that are not there
//      ("Vandaag zonnig … Wasmachine: zet hem nu aan"), while Today said
//      "goedkoop: 23:00–07:00". Now: the plan on the price, as the widget
//      says it; nothing when the time does not matter.
// 226: the same shortcut after the trial (a shortcut pinned to the home
//      screen stays) handed over the plan with its times; now nothing, as
//      the share button on Today.
// 226: the app icon offers "Plan delen" without panels only when there is
//      a plan on the price to hand over (not with one price all day).
// 225: a run on the cheap hours had no "Toevoegen aan agenda" (only the
//      runs on the sun had it): now in the same menu, the same entry.
// 228: "Deel je goedkope uren" (behind kCheapHoursNote, off): the fixed
//      cheap hours of seven days as text; nothing for a sun plan, hourly
//      prices or one price; off: no button.
// 221/222/223/230: the help pages answer "my energy app names other
//      hours", "my inverter app shows other kWh", "does the app switch
//      my appliances on" and name what holds notifications back.
// 226: nothing in a shared text that WhatsApp reads as formatting.
// 229: what a button shows is in what Voice Access hears (23 languages).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_w_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/cheap_hours_note.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/month_share.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/share_text.dart';
import 'package:sunmoment/ui/today/earn_back.dart' show neighbourShareText;
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';
import 'helpers_settings.dart';

const _appliances = {'wasmachine', 'vaatwasser', 'wasdroger'};

/// Cheap from 23:00 to 07:00, own hours.
const _night = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]);

Settings _home({bool panels = true, Contract? contract}) => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    contract: contract,
    applianceIds: _appliances);

const _system = MethodChannel('app.sunmoment/system');

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  // These tests were written for the times without E4's margin at the
  // edge of the cheap hours (on since 29 November 2026; its own tests are
  // in prijs_groep_test.dart).
  setUpAll(() => cheapEdgeMarginEnabled = false);
  tearDownAll(() => cheapEdgeMarginEnabled = kEdgeMargin);
  setUp(() {
    usePlaceZone(nlZone);
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('226: "Plan delen" from the app icon', () {
    String? copied;
    String? subject;

    /// Opens Today as the shortcut "Plan delen" does; [copied] is what it
    /// handed over (without a share sheet: the clipboard; with [sheet]
    /// the share sheet, and [subject] what a mail app gets above it).
    Future<void> share(WidgetTester t, Settings s,
        {Map<String, Object>? prefs, bool sheet = false}) async {
      subject = null;
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance = prefs == null
          ? InMemorySharedPreferencesAsync.empty()
          : InMemorySharedPreferencesAsync.withData(prefs);
      copied = null;
      String? pending = 'delen';
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_system, (call) async {
        if (call.method == 'takeLaunchAction') {
          final a = pending;
          pending = null;
          return a;
        }
        if (call.method == 'share' && sheet) {
          subject = (call.arguments as Map)['subject'] as String?;
          copied = (call.arguments as Map)['text'] as String?;
          return true;
        }
        return null;
      });
      messenger.setMockMethodCallHandler(SystemChannels.platform,
          (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(_system, null);
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
      final today = roofToday();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(today.year, today.month, today.day)),
        ),
      ));
      await _settle(t);
    }

    testWidgets('without panels, cheap at night: the plan on the price',
        (t) async {
      await atRoofTime(9, 40, () async {
        await share(t, _home(panels: false, contract: _night));
        expect(copied, isNotNull);
        // No sun plan for panels that are not there.
        expect(copied, isNot(contains('zonnig')));
        expect(copied, isNot(contains(S.deelVoet)),
            reason: 'no weather forecast behind a plan on the price');
        final lines = copied!.split('\n');
        // Fixer 35 (r94): a night tariff is "Vannacht", as Today.
        // The first line is the date.
        expect(lines[1], S.prijsVannachtTitel('23:00–07:00'));
        // The runs Today shows, in the widget's words (a timer that
        // asks for the finish time: "klaar 01:30").
        expect(copied,
            contains('${S.vaatwasser} ${S.widgetKlaar('01:30')}'));
        expect(copied, isNot(contains(S.wasdroger)),
            reason: 'the dryer never runs at night: no row');
        expect(lines.last, S.appName);
      });
    });

    testWidgets('without panels: no "Zonplan" as the mail\'s subject',
        (t) async {
      await atRoofTime(9, 40, () async {
        await share(t, _home(panels: false, contract: _night), sheet: true);
        expect(copied, isNotNull);
        expect(subject, S.appName);
      });
    });

    testWidgets('with panels: "Zonplan van SunMoment" above it', (t) async {
      await atRoofTime(9, 40, () async {
        await share(t, _home(), sheet: true);
        expect(subject, S.deelOnderwerp);
      });
    });

    testWidgets('without panels, one price all day: nothing to hand over',
        (t) async {
      await atRoofTime(9, 40, () async {
        await share(
            t,
            _home(
                panels: false,
                contract: const Contract(kind: ContractKind.single)));
        expect(copied, isNull);
      });
    });

    testWidgets('with panels: the sun plan, as before', (t) async {
      await atRoofTime(9, 40, () async {
        await share(t, _home());
        expect(copied, contains(S.deelVoet));
        expect(copied, contains(S.wasmachine));
      });
    });

    testWidgets('after the trial: nothing, as the button on Today',
        (t) async {
      await atRoofTime(9, 40, () async {
        await share(t, _home(), prefs: {
          'access_trial_start_utc': utcNow()
              .subtract(const Duration(days: 30))
              .toIso8601String(),
        });
        expect(copied, isNull);
      });
    });
  });

  group('226: the app icon offers "Plan delen" only with a plan', () {
    final day = DateTime(2027, 11, 3);

    /// The shortcut ids the widget sync stores for [s] at 10:00.
    Future<List<String>> ids(Settings s) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      return withClock(
          Clock.fixed(placeToUtc(DateTime(2027, 11, 3, 10))), () async {
        await Access.startTrialIfNeeded();
        final steps = await FakeWeatherSource(
                firstDayUtc: DateTime.utc(day.year, day.month, day.day - 1),
                cloudFactorPerDay: List.filled(5, 1.0))
            .forecast(latitude: s.lat, longitude: s.lon, days: 5);
        await ForecastCache(
                fetchedUtc: utcNow(), lat: s.lat, lon: s.lon, steps: steps)
            .save();
        await syncWidgetForTest(
            s, groupByLocalDay(steps), DateTime(2027, 11, 3, 10));
        final p = await SharedPreferences.getInstance();
        return [
          for (final x in jsonDecode(p.getString(shortcutsKey)!) as List)
            (x as Map)['id'] as String
        ];
      });
    }

    test('without panels, one price all day: no "Plan delen"', () async {
      final got = await ids(_home(
          panels: false,
          contract: const Contract(kind: ContractKind.single)));
      expect(got, contains('morgen'));
      expect(got, isNot(contains('delen')));
    });

    test('without panels, cheap at night: "Plan delen"', () async {
      expect(await ids(_home(panels: false, contract: _night)),
          contains('delen'));
    });

    test('with panels: "Plan delen", as before', () async {
      expect(await ids(_home()), contains('delen'));
    });
  });

  group('225: "Toevoegen aan agenda" on the cheap hours too', () {
    testWidgets('without panels: the run at its cheap start, to its end',
        (t) async {
      await atRoofTime(9, 40, () async {
        t.view.physicalSize = const Size(1080, 9000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        Map<Object?, Object?>? entry;
        final messenger = t.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(_system, (call) async {
          if (call.method == 'addToCalendar') {
            entry = call.arguments as Map;
            return true;
          }
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(_system, null));
        final today = roofToday();
        await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: TodayScreen(
            settings: _home(panels: false, contract: _night)
              ..timerMaxAheadHours = 24
              ..timersConfirmed = true,
            weather: FakeWeatherSource(
                firstDayUtc:
                    DateTime.utc(today.year, today.month, today.day)),
          ),
        ));
        await _settle(t);
        final menu = find.byKey(const ValueKey('keuzes_goedkoop_vaatwasser'));
        expect(menu, findsOneWidget);
        await t.ensureVisible(menu);
        await t.pump();
        await t.tap(menu);
        await t.pumpAndSettle();
        final item = find.byKey(const ValueKey('agenda_vaatwasser'));
        expect(item, findsOneWidget);
        expect(find.text(S.inAgenda), findsOneWidget);
        await t.tap(item);
        await t.pumpAndSettle();
        expect(entry, isNotNull);
        expect(entry!['title'], S.agendaTitel(S.vaatwasser));
        // In the cheap night: from 23:00, for the program's length.
        final begin = DateTime.fromMillisecondsSinceEpoch(
            entry!['beginMs'] as int,
            isUtc: true);
        final end = DateTime.fromMillisecondsSinceEpoch(
            entry!['endMs'] as int,
            isUtc: true);
        expect(placeTime(begin).hour, 23);
        expect(end.isAfter(begin), isTrue);
        expect(end.difference(begin), lessThan(const Duration(hours: 6)));
      });
    });
  });

  group('228: the cheap hours of the week, to share or print', () {
    // Monday 16 November 2026.
    final monday = DateTime(2026, 11, 16);

    test('night hours: a line per day, the night named once', () {
      final note =
          cheapHoursNote(_home(panels: false, contract: _night), today: monday)!;
      final lines = note.split('\n');
      expect(lines.first, S.koelkastTitel);
      expect(lines.last, S.koelkastVoet);
      expect(lines.length, 10);
      for (var i = 0; i < 7; i++) {
        final day = DateTime(2026, 11, 16 + i);
        expect(lines[1 + i], '${S.datumMetDag(day)}: 23:00–07:00');
      }
      // Not "00:00–07:00, 23:00–07:00": the morning is last night's end.
      expect(note, isNot(contains('00:00')));
    });

    test('review 3-5: the date and hours joined as each language does', () {
      addTearDown(() => useLanguage(AppLanguage.nl));
      for (final l in [AppLanguage.fr, AppLanguage.ja]) {
        useLanguage(l);
        final lines = cheapHoursNote(_home(panels: false, contract: _night),
                today: monday)!
            .split('\n');
        expect(lines[1], S.veld(S.datumMetDag(monday), '23:00–07:00'));
      }
      useLanguage(AppLanguage.fr);
      expect(cheapHoursNote(_home(panels: false, contract: _night),
              today: monday),
          contains('\u00A0:'));
    });

    test('a cheap weekend: "de hele dag", and Monday morning named', () {
      const c = Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(23 * 60, 7 * 60)],
          weekendCheap: true);
      final lines =
          cheapHoursNote(_home(contract: c), today: DateTime(2026, 11, 20))!
              .split('\n');
      // Friday: the night into the cheap Saturday ends at midnight.
      expect(lines[1], endsWith(': 23:00–00:00'));
      expect(lines[2], endsWith(': ${S.heleDagUren}'));
      expect(lines[3], endsWith(': ${S.heleDagUren}'));
      // Monday after a cheap Sunday: its morning is named here.
      expect(lines[4], endsWith(': 00:00–07:00, 23:00–07:00'));
      expect(lines[5], endsWith(': 23:00–07:00'));
    });

    test('cheap until 08:00: the real end, not the planner\'s 07:00', () {
      const c = Contract(
          kind: ContractKind.timeOfUse, blocks: [HourBlock(22 * 60, 8 * 60)]);
      final lines =
          cheapHoursNote(_home(contract: c), today: monday)!.split('\n');
      expect(lines[1], endsWith(': 22:00–08:00'));
    });

    test('an afternoon block and the night: both, in order', () {
      const c = Contract(kind: ContractKind.timeOfUse, blocks: [
        HourBlock(13 * 60, 15 * 60),
        HourBlock(23 * 60, 7 * 60),
      ]);
      final lines =
          cheapHoursNote(_home(contract: c), today: monday)!.split('\n');
      expect(lines[1], endsWith(': 13:00–15:00, 23:00–07:00'));
    });

    test('nothing without fixed cheap hours', () {
      // One price, no contract, hourly prices, hours not filled in.
      expect(
          cheapHoursNote(
              _home(contract: const Contract(kind: ContractKind.single)),
              today: monday),
          isNull);
      expect(cheapHoursNote(_home(), today: monday), isNull);
      expect(
          cheapHoursNote(
              _home(contract: const Contract(kind: ContractKind.dynamic))
                ..dynamicContract = true,
              today: monday),
          isNull);
      expect(
          cheapHoursNote(
              _home(contract: const Contract(kind: ContractKind.timeOfUse)),
              today: monday),
          isNull);
    });

    test('23 languages: ten lines, the hours in each', () {
      addTearDown(() => useLanguage(AppLanguage.nl));
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final note = cheapHoursNote(_home(contract: _night), today: monday)!;
        final lines = note.split('\n');
        expect(lines.length, 10, reason: l.name);
        expect(S.koelkastKnop, isNotEmpty, reason: l.name);
        expect(lines.first, isNotEmpty, reason: l.name);
        expect(lines.last, contains('SunMoment'), reason: l.name);
        for (final line in lines.sublist(1, 8)) {
          expect(line.replaceAll(RegExp(r'[\u2066-\u2069]'), ''),
              endsWith('23:00–07:00'),
              reason: '${l.name}: $line');
        }
      }
    });

    Future<void> openSettings(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 12000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: SettingsScreen(settings: s),
      ));
      await _settle(t);
      await openSettingsGroups(t);
      await _settle(t);
    }

    const button = ValueKey('goedkope_uren_delen');

    testWidgets('off: no button', (t) async {
      expect(kCheapHoursNote, isTrue, reason: 'on since 29 November 2026');
      cheapHoursNoteEnabled = false;
      addTearDown(() => cheapHoursNoteEnabled = kCheapHoursNote);
      await openSettings(t, _home(panels: false, contract: _night));
      expect(find.byKey(const ValueKey('groep_contract')), findsOneWidget);
      expect(find.byKey(button), findsNothing);
    });

    testWidgets('on: the button hands the note to the share sheet',
        (t) async {
      cheapHoursNoteEnabled = true;
      addTearDown(() => cheapHoursNoteEnabled = kCheapHoursNote);
      String? subject, text;
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_system, (call) async {
        if (call.method == 'share') {
          subject = (call.arguments as Map)['subject'] as String?;
          text = (call.arguments as Map)['text'] as String?;
          return true;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(_system, null));
      final s = _home(panels: false, contract: _night);
      await openSettings(t, s);
      expect(find.byKey(button), findsOneWidget);
      expect(find.text(S.koelkastKnop), findsOneWidget);
      await t.ensureVisible(find.byKey(button));
      await t.pump();
      await t.tap(find.byKey(button));
      await _settle(t);
      expect(subject, S.koelkastTitel);
      expect(text, cheapHoursNote(s));
      expect(text, contains('23:00–07:00'));
    });

    testWidgets('on, one price all day: no button', (t) async {
      cheapHoursNoteEnabled = true;
      addTearDown(() => cheapHoursNoteEnabled = kCheapHoursNote);
      await openSettings(
          t,
          _home(
              panels: false,
              contract: const Contract(kind: ContractKind.single)));
      expect(find.byKey(button), findsNothing);
    });
  });

  group('226: no shared text reads as WhatsApp formatting', () {
    // faq.whatsapp.com (opened 17 November 2026): *bold*, _italic_,
    // ~strikethrough~, `code`; a line that starts with "- ", "* ", "1. "
    // or "> " becomes a list or a quote.
    final marks = RegExp(r'[*_~`]');
    final lineStart = RegExp(r'^(?:[-*>] |\d+\. )', multiLine: true);

    test('23 languages: the plan, the hours, the month, the neighbour', () {
      addTearDown(() => useLanguage(AppLanguage.nl));
      final monday = DateTime(2026, 11, 16);
      const month = SunMonth(
          year: 2026,
          month: 10,
          runs: 12,
          days: 9,
          kwh: 9.4,
          perAppliance: {'wasmachine': 12},
          together: false,
          saved: 5.2);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final texts = {
          'hours': cheapHoursNote(_home(contract: _night), today: monday)!,
          'month': monthShareText(month, TargetPlatform.android),
          'neighbour': neighbourShareText(TargetPlatform.iOS),
          'head': S.deelKop(
              sunny: true, window: '11:00–14:00', isToday: true),
          'run': S.deelRegel(S.wasmachine, '11:30', '14:10'),
          'now': S.deelRegel(S.wasmachine, null, '14:10'),
          'grey': S.geenGoedMoment(isToday: true),
          'foot': S.deelVoet,
          'price': S.prijsGoedkoopTitel('23:00–07:00', isToday: true),
          'ready': '${S.vaatwasser} ${S.widgetKlaar('01:30')}',
          'start': '${S.vaatwasser} ${S.widgetStart('23:00')}',
        };
        texts.forEach((name, text) {
          // The Play link is an address, not prose.
          final prose = text.replaceAll(playStoreUrl, '');
          expect(marks.hasMatch(prose), isFalse,
              reason: '${l.name} $name: $text');
          expect(lineStart.hasMatch(prose), isFalse,
              reason: '${l.name} $name: $text');
        });
      }
    });

    test('no plan on the price: nothing to hand over', () {
      expect(buildPriceShareText(null, isToday: true), isNull);
    });

    test('a run that is started or left alone today is left out', () {
      withClock(Clock.fixed(placeToUtc(DateTime(2027, 11, 3, 10))), () {
        final s = _home(panels: false, contract: _night);
        final day = DateTime(2027, 11, 3);
        final w = priceWidgetDay(
            pricePlan(s, day, nowUtc: utcNow(), isToday: true), s, day,
            isToday: true);
        final all = buildPriceShareText(w, isToday: true)!;
        expect(all, contains(S.vaatwasser));
        expect(all, contains(S.wasmachine));
        final rest =
            buildPriceShareText(w, isToday: true, done: {'vaatwasser'})!;
        expect(rest, isNot(contains(S.vaatwasser)));
        expect(rest, contains(S.wasmachine));
        expect(
            buildPriceShareText(w,
                isToday: true, done: {'vaatwasser', 'wasmachine'}),
            isNull);
      });
    });
  });

  group('229: what a button shows is in what Voice Access hears', () {
    // Voice Access taps a button by the words on it; a screen reader's
    // longer label must hold those words (WCAG 2.5.3, label in name).
    String plain(String s) => s
        .toLowerCase()
        .replaceAll(RegExp('[?？؟;¿]'), '')
        .replaceAll('ê', 'e')
        .trim();

    test('23 languages: log buttons, the run menu, "Waarom?"', () {
      addTearDown(() => useLanguage(AppLanguage.nl));
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final name = S.wasmachine;
        final pairs = <String, (String, String)>{
          'timer': (S.markeerTimerGezet(name), S.timerGezet),
          'on': (S.markeerAangezet(name), S.gedaan),
          'menu': (S.runKeuzes(name), S.andersMenu),
          'why': (S.waaromVan(name), S.waarom),
        };
        pairs.forEach((k, v) {
          expect(plain(v.$1), contains(plain(v.$2)),
              reason: '${l.name} $k: "${v.$1}" lacks "${v.$2}"');
        });
      }
    });
  });

  group('221–223, 230: the help pages on other apps and the phone', () {
    FaqItem ask(List<FaqItem> faq, String part) =>
        faq.firstWhere((q) => q.$1.contains(part));

    test('"does the app switch my appliances on": no, in nl, en and de',
        () {
      expect(ask(faqNl, 'apparaten zelf aan').$2.first, startsWith('Nee.'));
      expect(ask(faqEn, 'switch my appliances').$2.first, startsWith('No.'));
      expect(ask(faqDe, 'Geräte selbst ein').$2.first, startsWith('Nein.'));
      // The calendar entry is named as the app names it.
      useLanguage(AppLanguage.nl);
      expect(ask(faqNl, 'apparaten zelf aan').$2.join(' '),
          allOf(contains(S.andersMenu), contains(S.inAgenda)));
      useLanguage(AppLanguage.en);
      expect(ask(faqEn, 'switch my appliances').$2.join(' '),
          allOf(contains(S.andersMenu), contains(S.inAgenda)));
      useLanguage(AppLanguage.de);
      expect(ask(faqDe, 'Geräte selbst ein').$2.join(' '),
          allOf(contains(S.andersMenu), contains(S.inAgenda)));
      useLanguage(AppLanguage.nl);
    });

    test('"my energy app names other hours": the sun first, the exchange '
        'price, and the setting by its name', () {
      addTearDown(() => useLanguage(AppLanguage.nl));
      for (final (lang, faq, part) in [
        (AppLanguage.nl, faqNl, 'energie-app'),
        (AppLanguage.en, faqEn, 'energy app'),
        (AppLanguage.de, faqDe, 'Energie-App'),
      ]) {
        useLanguage(lang);
        final a = ask(faq, part).$2.join(' ');
        expect(a, contains(S.stroomEnPrijs), reason: lang.name);
        // Since 24 December 2026 the app has no hourly prices in EUR or
        // DKK, so the own price per kWh is never there: the answer says
        // it cannot yet (test/extra_v3o_faq_klopt_test.dart).
        expect(a, isNot(contains(S.allInTitel)), reason: lang.name);
        // No supplier by name (the app names none).
        for (final brand in ['Tibber', 'Frank', 'Zonneplan']) {
          expect(a, isNot(contains(brand)), reason: lang.name);
        }
      }
    });

    test('"my inverter app": other kWh are explained', () {
      expect(ask(faqNl, 'omvormer').$2.join(' '), contains('andere kWh'));
      expect(ask(faqEn, 'inverter').$2.join(' '), contains('other kWh'));
      expect(ask(faqDe, 'Wechselrichter').$2.join(' '),
          contains('andere kWh'));
    });

    test('"the notification does not come": what the phone holds back', () {
      expect(faqNl.first.$2.join(' '),
          allOf(contains('werkprofiel'), contains('Schermtijd')));
      expect(faqEn.first.$2.join(' '),
          allOf(contains('work profile'), contains('Screen Time')));
      expect(faqDe.first.$2.join(' '),
          allOf(contains('Arbeitsprofil'), contains('Bildschirmzeit')));
    });
  });
}
