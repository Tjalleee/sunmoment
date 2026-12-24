// a25fix7 (25-expert logic audit, 22 November 2026): rules, languages,
// start-up, the log and privacy.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart' show ruleRevocationsEnabled;
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart' show TariffPlace;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/migrations.dart';
import 'package:sunmoment/data/os_http.dart' show appUserAgent;
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/regelboek_gen.dart' show schemeRules;
import 'package:sunmoment/data/rule_revocations.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/run_log.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/ui/info_screens.dart' show weetjesShown;
import 'package:sunmoment/ui/rules_screen.dart';

class _Vault implements KeyVault, ClearableVault {
  final items = <String, String>{};
  @override
  Future<String?> read(String name) async => items[name];
  @override
  Future<bool> write(String name, String value) async {
    items[name] = value;
    return true;
  }

  @override
  Future<void> delete(String name) async => items.remove(name);
  @override
  Future<void> deleteAll() async => items.clear();
}

base class _Failing extends InMemorySharedPreferencesAsync {
  _Failing() : super.empty();
  @override
  Future<String?> getString(String key, SharedPreferencesOptions options) {
    if (key == 'last_background_run') throw StateError('broken');
    return super.getString(key, options);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(() {
    debugSetRevokedRuleIds(const {}, seq: -1);
    debugIgnoreShelfLife = false;
  });

  group('rules', () {
    test('rules-1: a weetje with a rule\'s amount goes with that rule', () {
      debugIgnoreShelfLife = false;
      final day = DateTime(2027, 9, 1, 12);
      expect(Country.nl.savingsGapIn(null, now: day), isNull);
      bool shows(Country c, String needle, String iso) {
        final nl = Strings.of(AppLanguage.nl).weetjes(c);
        return weetjesShown(c, iso)
            .any((i) => '${nl[i].$1} ${nl[i].$2}'.contains(needle));
      }

      expect(shows(Country.nl, '0,22', '2026-11-22'), isTrue);
      expect(shows(Country.nl, '0,22', '2027-09-01'), isFalse);
      expect(shows(Country.de, '7,7 cent', '2027-09-01'), isFalse);
      expect(shows(Country.ch, '27,7', '2027-09-01'), isFalse);
      expect(shows(Country.be, 'Stekkerpanelen: blijf', '2027-10-01'), isTrue);
      expect(shows(Country.be, 'Stekkerpanelen: blijf', '2027-11-16'), isFalse);
      // A weetje without a rule keeps the general date.
      expect(shows(Country.nl, 'Zet je panelen niet uit', '2027-09-01'),
          isTrue);
      // A rule that starts later does not hide its weetje (Austria).
      expect(shows(Country.at, 'hoogste kwartier', '2026-11-22'), isTrue);
      // Withdrawn: gone at once.
      debugSetRevokedRuleIds({'gap-nl'});
      expect(shows(Country.nl, '0,22', '2026-11-22'), isFalse);
    });

    test('rules-2: a withdrawn rule counts nowhere', () {
      expect(Country.nl.nettingEnds, DateTime(2027, 1, 1));
      expect(isHoliday(HolidaySet.it, DateTime(2026, 12, 25)), isTrue);
      debugSetRevokedRuleIds({'national-netting-nl', 'it', 'capacity-at'});
      expect(ruleAt(schemeRules, 'NL', '2026-11-22'), isNull);
      expect(Country.nl.nettingEnds, isNull);
      expect(isHoliday(HolidaySet.it, DateTime(2026, 12, 25)), isFalse);
      expect(holidaysIn(HolidaySet.it, 2026), isEmpty);
      final r = rulesFor(['AT'], const TariffPlace(Country.at),
          now: DateTime(2026, 11, 22, 12));
      expect(r.any((e) => e.meta.id == 'capacity-at'), isFalse);
      // Taken back off the list: all of it again (no stale cache).
      debugSetRevokedRuleIds(const {}, seq: -1);
      expect(isHoliday(HolidaySet.it, DateTime(2026, 12, 25)), isTrue);
      expect(Country.nl.nettingEnds, DateTime(2027, 1, 1));
    });

    test('rules-3: Austria\'s quarter-hour peak holds for everyone from '
        '1 July 2028 only', () {
      final feb = rulesFor(['AT'], const TariffPlace(Country.at),
          now: DateTime(2027, 2, 1, 12));
      final e = feb.firstWhere((e) => e.meta.id == 'capacity-at');
      expect(e.future, isTrue, reason: 'not a plain rule in force in 2027');
      expect(e.meta.validFrom, '2028-07-01');
      final later = rulesFor(['AT'], const TariffPlace(Country.at),
          now: DateTime(2028, 7, 2, 12));
      expect(
          later.firstWhere((e) => e.meta.id == 'capacity-at').future, isFalse);
      expect(Country.at.hasPeakChargeIn(null), isFalse);
    });

    test('rules-4: the Dutch weetjes title has no year', () {
      expect(Strings.of(AppLanguage.nl).weetjesTitel(Country.nl), 'Weetjes');
    });
  });

  test('time-2: the holiday list holds dates, not instants', () {
    final nl = holidaysIn(HolidaySet.nl, 2026);
    expect(nl, contains(DateTime(2026, 12, 25)));
    expect(nl.every((d) => d.hour == 0 && !d.isUtc), isTrue);
    // Any time of the day, also a UTC date, finds it.
    expect(isHoliday(HolidaySet.nl, DateTime(2026, 12, 25, 23, 59)), isTrue);
    expect(isHoliday(HolidaySet.nl, DateTime.utc(2026, 12, 25)), isTrue);
    expect(isHoliday(HolidaySet.nl, DateTime(2026, 12, 24, 23)), isFalse);
  });

  group('l10n', () {
    test('l10n-1: never a double full stop after a date', () {
      final d = DateTime(2027, 1, 22);
      final bad = <String>[];
      for (final lang in AppLanguage.values) {
        final s = Strings.of(lang);
        final k = s.datumKort(d), m = s.datumMetDag(d);
        for (final t in [
          s.pauzeCheck(m),
          s.recordSinds(k),
          s.verhuisVervangUitleg(k),
          s.regelsNagekeken(d),
        ]) {
          if (RegExp(r'\.\.(?!\.)').hasMatch(t)) bad.add('${lang.name}: $t');
        }
      }
      expect(bad, isEmpty);
      // The sentence still ends in one full stop.
      expect(Strings.of(AppLanguage.nl).recordSinds('22 jan.'),
          'Naar verwachting de zonnigste dag sinds 22 jan.');
      expect(Strings.of(AppLanguage.en).recordSinds('22 Jan'),
          endsWith('22 Jan.'));
    });

    test('l10n-2: a date with its year in the language\'s order', () {
      final d = DateTime(2026, 11, 1);
      // Spaces as plain spaces (some languages keep a narrow one).
      String y(AppLanguage l) => Strings.of(l)
          .datumMetJaar(d)
          .replaceAll(RegExp('[\u00A0\u202F]'), ' ');
      expect(y(AppLanguage.ja), '2026年11月1日');
      expect(y(AppLanguage.hu), '2026. nov. 1.');
      expect(y(AppLanguage.lt), '2026 m. lapkr. 1 d.');
      expect(y(AppLanguage.fi), '1.11.2026');
      expect(y(AppLanguage.nl), '1 nov. 2026');
      // The rules screen and regelsNagekeken use the same rule.
      // P063-1: Greek writes the first of the month as an ordinal
      // ("την 1η Νοε 2026"), the rest of the date as datumMetJaar.
      for (final l in AppLanguage.values) {
        expect(Strings.of(l).regelsNagekeken(d),
            contains(l == AppLanguage.el
                ? Strings.of(l).datumMetJaar(d).substring(1)
                : Strings.of(l).datumMetJaar(d)),
            reason: l.name);
      }
    });

    test('l10n-3: Hungarian milestone article', () {
      final hu = Strings.of(AppLanguage.hu);
      expect(hu.mijlpaal(5), contains('az 5.'));
      expect(hu.mijlpaal(10), contains(' a 10.'));
      expect(hu.mijlpaal(25), contains(' a 25.'));
      expect(hu.mijlpaal(50), contains('az 50.'));
      expect(hu.mijlpaal(100), contains(' a 100.'));
      expect(hu.mijlpaal(1000), contains('az 1000.'));
      expect(hu.mijlpaal(500), contains('az 500.'));
      expect(hu.mijlpaal(2000), contains(' a 2000.'));
    });

    test('l10n-5: Hebrew maqaf only before a digit', () {
      final he = Strings.of(AppLanguage.he);
      final d = DateTime(2027, 1, 22);
      final m = he.wegVanTot(he.datumMetDag(d), he.datumMetDag(d));
      expect(m, isNot(contains('מ-ו')));
      expect(m, contains('מיום '));
      expect(he.wegVanTot(he.datumKort(d), he.datumKort(d)), contains('מ-2'));
    });

    test('l10n-6: Czech weekday lowercase in running text', () {
      final cs = Strings.of(AppLanguage.cs);
      final d = DateTime(2027, 1, 22); // a Friday
      expect(cs.datumMetDag(d), startsWith('pá '));
      expect(cs.weekdagKort(DateTime.friday), 'Pá');
    });
  });

  group('settings', () {
    test('settings-1: a household joined before the setup was done keeps '
        'its key at the next start', () async {
      final vault = _Vault();
      Household.debugVault = vault;
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        final h = Household(
            id: '0123456789abcdef0123456789abcdef',
            key: Uint8List(32),
            deviceId: 'fedcba9876543210fedcba9876543210');
        await h.save();
        expect(vault.items, isNotEmpty);
        expect(await wipeSecretsOnFreshInstall(), isFalse);
        expect(vault.items, isNotEmpty);
        expect(await Household.load(), isNotNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
        Household.debugVault = null;
      }
    });

    test('settings-1: a real new install still wipes (logs do not count)',
        () async {
      FlutterSecureStorage.setMockInitialValues(
          {'device_secrets_v1.abc': 'TOKEN'});
      await SharedPreferencesAsync().setString('error_log_v1', '[]');
      expect(await wipeSecretsOnFreshInstall(), isTrue);
    });

    test('settings-2: unreadable settings at start mark nothing done',
        () async {
      SharedPreferences.setMockInitialValues({'settings_v1': '{not json'});
      await runAppMigrationsAtStart(null, unreadable: true);
      expect(await SharedPreferencesAsync().getString(doneKey), isNull);
      // A real new install: every step is done.
      await runAppMigrationsAtStart(null, unreadable: false);
      expect(jsonDecode((await SharedPreferencesAsync().getString(doneKey))!),
          contains('first_use_day'));
    });
  });

  group('logs', () {
    test('logs-2: a milestone is cheered once, also after Ongedaan maken',
        () async {
      final day = DateTime(2026, 11, 22);
      double kwh(String _) => 1.0;
      LogResult? last;
      for (final id in ['a', 'b', 'c', 'd', 'e']) {
        last = await logRun(day, id, RunSource.card, kwhOf: kwh);
      }
      expect(last!.total, 5);
      expect(last.milestone, isTrue);
      final undo = await unlogRun(day, 'e', RunSource.card, kwhOf: kwh);
      expect(undo.milestone, isFalse);
      final again = await logRun(day, 'e', RunSource.card, kwhOf: kwh);
      expect(again.total, 5);
      expect(again.milestone, isFalse);
      // The next milestone still comes.
      for (final id in ['f', 'g', 'h', 'i']) {
        last = await logRun(day, id, RunSource.card, kwhOf: kwh);
      }
      final tenth = await logRun(day, 'j', RunSource.card, kwhOf: kwh);
      expect(tenth.total, 10);
      expect(tenth.milestone, isTrue);
      // Kept across a load.
      expect((await SunLog.load()).cheered, 10);
    });

    test('logs-2: an older log (no "cheered") still cheers the next one',
        () async {
      await SharedPreferencesAsync().setString(
          'sun_log_v2', jsonEncode({'own': [], 'runs': 9}));
      final log = await SunLog.load();
      expect(log.cheered, isNull);
      final r = await logRun(DateTime(2026, 11, 22), 'a', RunSource.card,
          kwhOf: (_) => 1.0);
      expect(r.total, 10);
      expect(r.milestone, isTrue);
      expect((await SunLog.load()).cheered, 10);
    });

    test('logs-4: a figure that is no number does not lose the tap',
        () async {
      final log = await SunLog.load();
      final day = DateTime(2026, 11, 22);
      final runs = await log.logDone(day, 'wasmachine',
          kwhOf: (_) => 0.8, savedKwh: double.nan);
      expect(runs, 1);
      final again = await SunLog.load();
      expect(again.own, hasLength(1));
      expect(again.lifetimeSaved?.isFinite ?? true, isTrue);
      expect(again.lifetimeKwh?.isFinite, isTrue);
      await again.logDone(day, 'vaatwasser',
          kwhOf: (_) => double.infinity, savedKwh: double.infinity);
      final third = await SunLog.load();
      expect(third.own, hasLength(2));
      expect(third.lifetimeKwh!.isFinite, isTrue);
    });
  });

  testWidgets('privacy-1: what is sent is what is shown', (tester) async {
    SharedPreferencesAsyncPlatform.instance = _Failing();
    useLanguage(AppLanguage.en);
    await tester.runAsync(() => logErrorLine(
        '2026-11-20T05:31Z bg.pipeline SocketException: Failed host lookup'));
    String? sent;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('app.sunmoment/system'), (call) async {
      if (call.method == 'share') {
        sent = (call.arguments as Map)['text'] as String;
        return true;
      }
      return null;
    });
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const FeedbackScreen()));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    final shown = tester
        .widget<SelectableText>(find.descendant(
            of: find.byKey(const ValueKey('feedback_tech')),
            matching: find.byType(SelectableText)))
        .data!;
    expect(shown, contains('bg.pipeline'));
    await tester.enterText(find.byType(TextField), 'Hi');
    await tester.pump();
    final send = find.text(S.feedbackVersturen);
    // The screen has more than one Scrollable since the feedback review
    // (Dec 2026); the first is no longer the page, so scroll the button
    // itself into view.
    await tester.ensureVisible(send);
    await tester.pump();
    await tester.tap(send);
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(sent, 'Hi\n\n$shown');
  });

  testWidgets('an empty message or an untouched template is not sent',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const FeedbackScreen(initialKind: FeedbackKind.idee)));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    FilledButton button() => tester.widget<FilledButton>(find.ancestor(
        of: find.text(S.feedbackVersturen),
        matching: find.byWidgetPredicate((w) => w is FilledButton)));
    await tester.scrollUntilVisible(find.text(S.feedbackVersturen), 200,
        scrollable: find.byType(Scrollable).first);
    expect(button().onPressed, isNull);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(button().onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'A dark mode');
    await tester.pump();
    expect(button().onPressed, isNotNull);
  });

  test('privacy-3: the rule list request carries the app\'s User-Agent',
      () async {
    String? ua;
    ruleRevocationsEnabled = true;
    try {
      await refreshRuleRevocations(
          minInterval: Duration.zero,
          client: MockClient((r) async {
            ua = r.headers['User-Agent'];
            return http.Response('nope', 404);
          }),
          url: 'https://example.invalid/list.json',
          publicKey: 'x');
    } finally {
      ruleRevocationsEnabled = false;
    }
    expect(ua, appUserAgent);
  });

  test('robust-3: a house name is cut by characters and cleaned', () async {
    await Houses.addHouse(currentName: 'Thuis', newName: 'Tweede');
    final h = await Houses.rename('1', '${'a' * 39}\u{1F3E0}\u{1F3E0}');
    final name = h.list.firstWhere((x) => x.id == '1').name;
    expect(name.characters.length, Houses.maxName);
    final last = name.codeUnitAt(name.length - 1);
    expect(last >= 0xD800 && last <= 0xDBFF, isFalse);
    final h2 = await Houses.rename('1', 'Huis\u202Eevol\nx');
    final name2 = h2.list.firstWhere((x) => x.id == '1').name;
    expect(name2.contains('\u202E'), isFalse);
    expect(name2.contains('\n'), isFalse);
  });
}
