// Cycle 3, group I (angles 81–90: trust and emotion), 17 November 2026:
// internal notes. Read with the launch
// switches as config.dart has them (decision G1).
//
// 81: the day after the app was wrong: "Klopte" no longer makes the
//     question vanish without a word; the help page names the real way
//     to say it: on Today (since 24 November 2026) and in Settings.
// 82: a week without runs (a grey week) shows no empty week on Today.
// 83: the milestone without confetti and exclamation mark.
// 85: the notice a few days before the trial ends says that nothing is
//     paid by itself, and what stays free.
// 86: after a refund: the settings and the log stay.
// 90: "Alles wissen": cannot be undone, how to keep a copy first, and
//     that a linked phone leaves the household.
// The rest (84, 87, 88, 89): guards, see the doc.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_i_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/auto_backup.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/settings/move_group.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/extras.dart';
import 'package:sunmoment/ui/top10_cards.dart';

const _zone = 'Europe/Amsterdam';

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 10,
    applianceIds: {'wasmachine', 'vaatwasser'});

void _prefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Widget _card(Widget card) =>
    _app(Scaffold(body: ListView(children: [card])));

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<T> _at<T>(DateTime day, int hour, Future<T> Function() body) =>
    withClock(
        Clock.fixed(
            placeToUtc(DateTime(day.year, day.month, day.day, hour))),
        body);

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(_zone);
  });
  tearDown(() => usePlaceZone(null));

  group('81 the day after the app was wrong', () {
    final day = DateTime(2027, 5, 20);

    Future<Settings> question(WidgetTester t, {double calibration = 1.0}) async {
      final s = _utrecht()..calibration = calibration;
      _prefs();
      final log =
          YieldLog(baselineK: 1.0, baselineFor: s.baselineFingerprint);
      log.expected['2027-05-19'] = 20;
      await t.runAsync(() => log.save());
      await t.pumpWidget(
          _card(YesterdayCard(settings: s, onChanged: () {})));
      await _settle(t);
      expect(find.text(S.kloptGisteren), findsOneWidget);
      return s;
    }

    testWidgets('(fix) "Klopte": the question goes with a word of thanks, '
        'not without a word', (t) async {
      await _at(day, 10, () async {
        final s = await question(t);
        await t.tap(find.text(S.klopte));
        await _settle(t, 4);
        expect(find.text(S.kloptGisteren), findsNothing);
        expect(find.text(S.bedanktKlopte), findsOneWidget);
        expect(find.text(S.bedanktKalibratie), findsNothing);
        expect(s.calibration, 1.0);
      });
    });

    testWidgets('(fix) "Te zonnig" when the app cannot go lower: thanks, '
        'and no promise that it adjusts', (t) async {
      await _at(day, 10, () async {
        await question(t, calibration: 0.6);
        await t.tap(find.text(S.teZonnig));
        await _settle(t, 4);
        expect(find.text(S.bedanktKalibratie), findsNothing);
        expect(find.text(S.bedanktKlopte), findsOneWidget);
      });
    });

    testWidgets('"Te zonnig" in the normal case: it adjusts, and says so',
        (t) async {
      await _at(day, 10, () async {
        final s = await question(t);
        await t.tap(find.text(S.teZonnig));
        await _settle(t, 4);
        expect(find.text(S.bedanktKalibratie), findsOneWidget);
        expect(s.calibration, closeTo(0.95, 1e-9));
      });
    });

    test('(fix) the help page sends you where the app really asks: '
        'Today (on since 24 November 2026) and Settings', () {
      expect(kYesterdayOnToday, isTrue,
          reason: 'with the question off Today the help may not name it');
      for (final lang in [AppLanguage.nl, AppLanguage.en, AppLanguage.de]) {
        useLanguage(lang);
        final item = faqFor(lang).firstWhere((q) =>
            q.$2.any((a) => a.contains(S.opbrengstLink.split('?').first)));
        final all = item.$2.join(' ');
        expect(all, contains(RegExp(r'Op Vandaag|On Today|Auf „Heute“')),
            reason: lang.name);
        expect(all, contains(S.overzichtTitel), reason: lang.name);
        expect(all, contains(S.kloptGisteren), reason: lang.name);
        expect(all, contains(S.grpDak), reason: lang.name);
        expect(all, contains(S.meerDetails), reason: lang.name);
      }
    });
  });

  group('82 a week without runs makes no one feel guilty', () {
    Future<void> today(WidgetTester t, List<String> runs) async {
      final day = DateTime(2027, 5, 20); // a Thursday
      _prefs({
        'sun_log_v2': jsonEncode({'own': runs, 'starts': {}}),
        'access_trial_start_utc':
            DateTime.utc(2027, 5, 5).toIso8601String(),
      });
      await _at(day, 10, () async {
        t.view.physicalSize = const Size(1080, 7000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        await t.pumpWidget(_app(TodayScreen(
            key: UniqueKey(),
            settings: _utrecht(),
            weather: FakeWeatherSource(
                firstDayUtc: DateTime.utc(day.year, day.month, day.day),
                cloudFactorPerDay: const [0.1, 0.1, 0.1]))));
        await _settle(t, 14);
      });
    }

    testWidgets('(fix) a grey week after good ones: no "Deze week nog niet '
        'op eigen zon" with seven empty days on Today', (t) async {
      await today(t, ['2027-05-10|wasmachine', '2027-05-11|vaatwasser']);
      expect(find.text(S.zonweek(0)), findsNothing);
      // At most the money since the start (gain), never the empty days.
      final card = find.byKey(const ValueKey('zonweek_kaart'));
      for (var d = 1; d <= 7; d++) {
        expect(
            find.descendant(of: card, matching: find.text(S.weekdagKort(d))),
            findsNothing);
      }
    });

    testWidgets('a run this week: the week card is there', (t) async {
      await today(t, ['2027-05-10|wasmachine', '2027-05-18|wasmachine']);
      expect(find.byKey(const ValueKey('zonweek_kaart')), findsOneWidget);
      expect(find.text(S.zonweek(1)), findsOneWidget);
    });
  });

  test('83 (fix) the milestone without confetti or exclamation mark, in '
      'every language', () {
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      for (final n in [5, 10, 25, 50, 100]) {
        final m = S.mijlpaal(n);
        expect(m, isNot(contains('\u{1F389}')), reason: '${lang.name} $m');
        expect(m, isNot(contains(RegExp('[!！¡]'))), reason: '${lang.name} $m');
        expect(m, contains('$n'), reason: '${lang.name} $m');
      }
    }
  });

  group('85 the trial ends fairly', () {
    final start = DateTime.utc(2027, 5, 1, 9);
    final access = Access(trialStartUtc: start, purchased: false);

    testWidgets('(fix) the notice a few days before the end: nothing is '
        'paid by itself, and what stays free', (t) async {
      _prefs();
      await withClock(Clock.fixed(start.add(const Duration(days: 16, hours: 1))),
          () async {
        await t.pumpWidget(_card(TrialSoonCard(
            access: access,
            settings: _utrecht(),
            onOpenFull: () {},
            onClose: () {})));
        await _settle(t, 4);
        expect(find.text(S.proefNog(5)), findsOneWidget);
        expect(find.textContaining(S.nooitVanzelf), findsOneWidget);
        expect(find.textContaining(S.koopGratis), findsOneWidget);
      });
    });
  });

  testWidgets('86 (fix) after a refund: what is not lost', (t) async {
    await t.pumpWidget(_card(RefundedCard(onClose: () {})));
    expect(find.textContaining(S.terugbetaaldTekst), findsOneWidget);
    expect(find.textContaining(S.terugbetaaldBewaard), findsOneWidget);
    // Fix 24.7.1: another store account is possible; look again.
    expect(find.text(S.opnieuwKijken), findsOneWidget);
    expect(find.text(S.begrepen), findsOneWidget);
  });

  group('84, 87–89 guards: the first Today, uncertainty and silence', () {
    Future<String> firstToday(
        WidgetTester t, DateTime day, int hour, List<double> clouds) async {
      _prefs();
      return _at(day, hour, () async {
        await Access.startTrialIfNeeded();
        t.view.physicalSize = const Size(1080, 7000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        await t.pumpWidget(_app(TodayScreen(
            key: UniqueKey(),
            settings: _utrecht(),
            autoTomorrow: true,
            weather: FakeWeatherSource(
                firstDayUtc: DateTime.utc(day.year, day.month, day.day),
                cloudFactorPerDay: clouds))));
        await _settle(t, 14);
        return t
            .widgetList<Text>(find.byType(Text))
            .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
            .join('\n');
      });
    }

    testWidgets('87/88 the first sunny morning: a concrete action and what '
        'it can bring, on the first screen after the setup', (t) async {
      final text =
          await firstToday(t, DateTime(2027, 5, 18), 9, const [1.0, 1.0, 1.0]);
      expect(text, contains(RegExp(r'zet de timer op \d+\s*uur')));
      expect(text, contains('per jaar'));
      expect(text, contains(S.weekOnzeker));
    });

    testWidgets('84/89 the first grey day: says why it is quiet and when it '
        'gets better, without alarm', (t) async {
      final text = await firstToday(
          t, DateTime(2026, 11, 18), 10, const [0.1, 0.1, 0.1, 0.1, 0.1]);
      expect(text, contains('Weinig zon'));
      expect(text, contains('Waarom?'));
      expect(text, contains(S.weekOnzeker));
      // Calm: no exclamation mark, no warning words on Today.
      expect(text, isNot(contains('!')));
      expect(text.toLowerCase(),
          isNot(contains(RegExp(r'waarschuw|let op|helaas|jammer|mis je'))));
    });

    test('89 the help explains silent days first, in the three help '
        'languages', () {
      for (final lang in [AppLanguage.nl, AppLanguage.en, AppLanguage.de]) {
        final first = faqFor(lang).first;
        expect(first.$2.first,
            contains(RegExp(r'grijze dag|grey day|grauen Tag')),
            reason: lang.name);
      }
    });
  });

  group('90 a dignified exit: "Alles wissen"', () {
    Future<String> dialogText(WidgetTester t, {Houses? houses}) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_card(MoveGroup(
          houses: houses,
          beforeSwitch: () async {},
          onSwitched: () async {},
          onImported: (_) {})));
      await _settle(t, 4);
      final button = find.byKey(const ValueKey('opnieuw_beginnen'));
      if (button.hitTestable().evaluate().isEmpty) {
        await t.tap(find.text(S.jeGegevens).first);
        await _settle(t, 6);
      }
      await t.ensureVisible(button);
      await t.tap(button);
      await _settle(t, 4);
      final dialog = find.byType(Dialog);
      expect(dialog, findsOneWidget);
      return t
          .widgetList<Text>(
              find.descendant(of: dialog, matching: find.byType(Text)))
          .map((w) => w.data ?? '')
          .join('\n');
    }

    testWidgets('(fix) says it cannot be undone and how to keep a copy',
        (t) async {
      _prefs();
      final text = await dialogText(t);
      expect(text, contains(S.allesWissenUitleg));
      expect(text, contains(S.allesWissenBewaar(S.verhuisBewaren)));
      expect(text, isNot(contains(S.allesWissenHuishouden)));
    });

    testWidgets('17.17.1: with more houses the window names the other '
        'houses that go too; with one house it does not', (t) async {
      _prefs();
      final two = await dialogText(t,
          houses: const Houses(
              [House('1', 'Thuis'), House('2', 'Zomerhuis')], '1'));
      expect(two, contains(S.allesWissenHuizen('\u2068Zomerhuis\u2069')));
      await t.pumpWidget(const SizedBox());
      final one = await dialogText(t,
          houses: const Houses([House('1', 'Thuis')], '1'));
      expect(one, isNot(contains('Zomerhuis')));
    });

    testWidgets('(fix) linked to housemates: this phone leaves the '
        'household, the others keep theirs', (t) async {
      _prefs();
      await t.runAsync(() => Household.create().save());
      final text = await dialogText(t);
      expect(text, contains(S.allesWissenHuishouden));
    });

    testWidgets('P033-2: with the automatic backup on, the window names the '
        'folder and the wipe gives up the access to it', (t) async {
      _prefs({
        autoBackupKey: jsonEncode(
            {'on': true, 'folder': 'content://tree/docs', 'folderName': 'Documents'})
      });
      final folder = _Folder();
      AutoBackup.folder = folder;
      addTearDown(AutoBackup.resetForTest);
      final text = await dialogText(t);
      expect(text, contains(S.allesWissenBackupMap('Documents')));
      await t.tap(find.byKey(const ValueKey('opnieuw_beginnen_ja')));
      for (var i = 0; i < 20 && folder.released.isEmpty; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump();
      }
      expect(folder.released, ['content://tree/docs']);
    });
  });
}

/// A backup folder that only notes what was given up (P033-2).
class _Folder implements BackupFolder {
  final released = <String>[];
  @override
  Future<PickedFolder?> pick() async => null;
  @override
  Future<void> release(String folder) async => released.add(folder);
  @override
  Future<List<String>?> list(String folder) async => const [];
  @override
  Future<FolderWrite> write(String folder, String name, String text) async =>
      FolderWrite.ok;
  @override
  Future<bool> delete(String folder, String name) async => true;
  @override
  Future<String?> read(String folder, String name) async => null;
}
