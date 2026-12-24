// Review 9 (R9B, 14 November 2026; internal notes §2):
// a regression test per bug (#1, #2, #3, #4, #6, #10, #15) and focused
// tests for #5, #7, #8 and #13.
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/access_state.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/more_menu.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/ui/today/messages_off_line.dart';
import 'package:sunmoment/ui/why_text.dart' show sentenceStart;

import 'helpers_settings.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale:
          Locale(appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'});

void main() {
  setUp(() {
    _freshPrefs();
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  group('#1 "Hoe vaak per week?" only where it does something', () {
    for (final on in [false, true]) {
      testWidgets('week proposal and wash habit ${on ? 'on' : 'off'}',
          (t) async {
        weekProposalOnTodayEnabled = on;
        addTearDown(() => weekProposalOnTodayEnabled = kWeekProposalOnToday);
        t.view.physicalSize = const Size(1080, 30000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        await t.pumpWidget(_app(SettingsScreen(settings: _utrecht())));
        await t.pumpAndSettle();
        await openSettingsGroups(t);
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('per_week_uitleg')),
            on ? findsOneWidget : findsNothing);
      });
    }
  });

  group('#2 the calculator while netting', () {
    testWidgets('the Netherlands in 2026: not "now worth € 0,22"', (t) async {
      await withClock(Clock.fixed(DateTime(2026, 6, 1, 12)), () async {
        final s = _utrecht();
        await t.pumpWidget(_app(OwnPowerScreen(settings: s)));
        final fields = find.byType(TextField);
        await t.enterText(fields.at(0), '0,30');
        await t.enterText(fields.at(1), '0,08');
        await t.pump();
        final shown = t
            .widget<Text>(find.byKey(const ValueKey('rekenhulp_uitkomst')))
            .data!;
        // Before the fix: S.tariefResultaat ("is nu … meer waard").
        expect(shown, isNot(contains('nu ')));
        expect(shown, contains('saldeert'));
        expect(shown, contains('2027'));
      });
    });

    test('the same answer as the overview after netting ends', () {
      withClock(Clock.fixed(DateTime(2027, 3, 1, 12)), () {
        final c = chooseSavings(Country.nl, null,
            own: const OwnTariff(price: 0.30, export: 0.08, currency: 'EUR'),
            now: DateTime(2027, 3, 1));
        expect(c.gap?.fromYear, isNull);
        expect(c.gap?.low, closeTo(0.22, 1e-9));
      });
    });
  });

  group('#3 the day in its case, a capital at the start', () {
    test('every language: seven days, a whole sentence start', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (var d = 1; d <= 7; d++) {
          final dag = sentenceStart(S.opDag(d));
          expect(dag, isNotEmpty);
          final line = S.waaromBewaar(dag, '1', '0,5', '0,3', isToday: true);
          expect(line.startsWith(dag), isTrue, reason: '${l.name} $d');
          final first = line.substring(0, 1);
          expect(first, first.toUpperCase(), reason: '${l.name}: $line');
        }
      }
    });

    test('the cases the review named', () {
      String start(AppLanguage l, int d) {
        useLanguage(l);
        return sentenceStart(S.opDag(d));
      }

      expect(start(AppLanguage.pl, 3), 'W środę');
      expect(start(AppLanguage.pl, 6), 'W sobotę');
      expect(start(AppLanguage.pl, 7), 'W niedzielę');
      expect(start(AppLanguage.cs, 3), 'Ve středu');
      expect(start(AppLanguage.cs, 7), 'V neděli');
      expect(start(AppLanguage.lt, 1), 'Pirmadienį');
      expect(start(AppLanguage.hu, 1), 'Hétfőn');
      expect(start(AppLanguage.et, 1), 'Esmaspäeval');
      expect(start(AppLanguage.pt, 6), 'No sábado');
      expect(start(AppLanguage.el, 6), 'Το Σάββατο');
      expect(start(AppLanguage.it, 1), 'Lunedì');
      expect(start(AppLanguage.ro, 1), 'Luni');
      expect(start(AppLanguage.nl, 1), 'Op maandag');
      expect(start(AppLanguage.ja, 1), '月曜日は');
      useLanguage(AppLanguage.pl);
      expect(S.waaromBewaar(start(AppLanguage.pl, 3), '1', '0,5', '0,3',
              isToday: false),
          startsWith('W środę pranie'));
    });
  });

  group('#4 the phone blocks the messages', () {
    tearDown(() {
      readMessagesAllowed = () async => null;
      phoneBlocksMessages.value = false;
    });

    test('the foot line shows while the switch says on', () async {
      final s = _utrecht()..morningNotification = true;
      readMessagesAllowed = () async => true;
      await checkPhoneBlocksMessages();
      expect(messagesOffLineDue(s), isFalse);
      readMessagesAllowed = () async => false;
      await checkPhoneBlocksMessages();
      expect(phoneBlocksMessages.value, isTrue);
      expect(messagesOffLineDue(s), isTrue);
      // Unknown (no answer): not blocked.
      readMessagesAllowed = () async => throw Exception('no plugin');
      await checkPhoneBlocksMessages();
      expect(messagesOffLineDue(s), isFalse);
    });

    testWidgets('Settings says so, with the way to the phone', (t) async {
      readMessagesAllowed = () async => false;
      t.view.physicalSize = const Size(1080, 30000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = _utrecht()..morningNotification = true;
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openSettingsGroups(t);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('telefoon_blokkeert')), findsOneWidget);
      expect(find.byKey(const ValueKey('telefoon_blokkeert_open')),
          findsOneWidget);
    });
  });

  group('#5 the old switches become "Op het moment zelf"', () {
    test('Startsein with the morning message', () {
      final s = _utrecht()
        ..washerTimerKind = TimerKind.none
        ..morningNotification = true
        ..eveningNotification = false
        ..startNudge = true;
      expect(s.notifyWhen, NotifyWhen.morning);
      s.migrateOldMessageSwitches();
      expect(s.notifyWhen, NotifyWhen.moment);
      // Once: a second call changes nothing; the keys stay readable.
      s.migrateOldMessageSwitches();
      expect(s.notifyWhen, NotifyWhen.moment);
      final j = s.toJson();
      expect(j['morningNotification'], isTrue);
      expect(j['startNudge'], isTrue);
      expect(j['notifyWhen'], 'moment');
    });

    test('"Nu goedkoop" without panels beside the morning', () {
      final s = _utrecht()
        ..hasPanels = false
        ..morningNotification = true
        ..cheapNowNotification = true;
      s.migrateOldMessageSwitches();
      expect(s.notifyWhen, NotifyWhen.moment);
      expect(s.cheapNowNotification, isTrue);
    });

    test('nothing to move: nothing changes', () {
      final s = _utrecht()..morningNotification = true;
      s.migrateOldMessageSwitches();
      expect(s.notifyWhen, NotifyWhen.morning);
      final withTimer = _utrecht()
        ..washerTimerKind = TimerKind.readyIn
        ..startNudge = true;
      withTimer.migrateOldMessageSwitches();
      expect(withTimer.notifyWhen, NotifyWhen.morning);
    });
  });

  group('#6 and #15: the words under the coming days', () {
    test('no soft hyphen in any language (Flutter draws none)', () {
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final text = f.readAsStringSync();
        expect(text.contains('­'), isFalse, reason: f.path);
        expect(text.toLowerCase().contains(r'­'), isFalse,
            reason: f.path);
      }
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final v in DayVerdict.values) {
          expect(S.dagKortTegel(v).contains('­'), isFalse);
        }
      }
    });

    test('de "teils sonnig", pl one short word', () {
      useLanguage(AppLanguage.de);
      // Fixer 68 (review 178): the same words as the notifications.
      expect(S.dagKortTegel(DayVerdict.wisselend), 'teils sonnig');
      useLanguage(AppLanguage.pl);
      final pl = S.dagKortTegel(DayVerdict.wisselend);
      expect(pl.contains(' '), isFalse);
      expect(pl.length, lessThanOrEqualTo(10));
    });
  });

  group('#7 a payment that waits', () {
    test('kept until the store says more', () {
      final now = DateTime.utc(2026, 11, 14);
      var s = nextAccess(const AccessState.empty(), const BuyPending(true),
          nowUtc: now, nothingToLock: false);
      expect(s.buyPending, isTrue);
      expect(AccessState.fromJson(s.toJson()).buyPending, isTrue);
      final bought = nextAccess(s, const Bought(true),
          nowUtc: now, nothingToLock: false);
      expect(bought.buyPending, isFalse);
      expect(bought.bought, isTrue);
      s = nextAccess(s, const BuyPending(false),
          nowUtc: now, nothingToLock: false);
      expect(s.buyPending, isFalse);
    });

    test('stored', () async {
      expect(await Access.buyPending(), isFalse);
      await Access.setBuyPending(true);
      expect(await Access.buyPending(), isTrue);
      await Access.setPurchased(true);
      expect(await Access.buyPending(), isFalse);
    });
  });

  group('#8 a refund is said once on Today', () {
    test('noted, then closed', () async {
      expect(BoxCard.refunded.group, BoxGroup.recovery);
      expect(await Access.refundNoticeDue(), isFalse);
      await Access.noteRefund();
      expect(await Access.refundNoticeDue(), isTrue);
      await Access.closeRefundNotice();
      expect(await Access.refundNoticeDue(), isFalse);
    });
  });


  group('#13 earning back: only items that saved count', () {
    test('a run that saved nothing does not lower the average', () {
      const m = Measured(
          runs: 12, money: 2.31, currency: 'EUR', paying: 6);
      // 2.31 / 6 = 0.385 per run; 0.68 to go: 2 runs (was 4 with 12).
      expect(runsToEarnBack(m, 2.99, 'EUR'), 2);
      const old = Measured(runs: 12, money: 2.31, currency: 'EUR');
      expect(runsToEarnBack(old, 2.99, 'EUR'), 4);
      const none = Measured(runs: 3, money: 2.31, currency: 'EUR', paying: 0);
      expect(runsToEarnBack(none, 2.99, 'EUR'), isNull);
    });
  });

  test('every language has the new texts', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.rekenhulpSaldeert(null, null, null), isNotEmpty);
      expect(S.rekenhulpSaldeert('X', 'Y', 2027), allOf(contains('X'),
          contains('Y'), contains('2027')));
      expect(S.telefoonBlokkeertMeldingen, isNotEmpty);
      expect(S.betalingNogVerwerkt, isNotEmpty);
      expect(S.opnieuwKijken, isNotEmpty);
      expect(S.terugbetaaldTekst, isNotEmpty);
    }
  });

  // Keeps the groups' accordion as the app has it.
  tearDownAll(() => SettingsAccordion.debugKeepOpen = false);
}
