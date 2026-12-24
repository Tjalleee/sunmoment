// Tester (30 Nov 2026), kContractEndCard (E19, cluster epsilon): the
// date maths (42 days before, the day itself, an end in the past, far in
// the future, DST days, a leap day, a phone in another zone), "Begrepen"
// per end date (a changed date comes back once; two houses with their
// own date do not bring each other's card back), the one box on Today
// (one card a day, below the plan), the card in every language at 100%
// and 200% text, and the stored date in the move file and a file without
// it.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/contract_end_card_stress_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/ui/today/contract_end_card.dart';

import 'helpers_clock.dart';

Settings _s([DateTime? end]) =>
    Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)..contractEnd = end;

void _prefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

void main() {
  setUp(() {
    usePlaceZone(nlZone);
    useLanguage(AppLanguage.nl);
    contractEndCardEnabled = true;
  });
  tearDown(() => contractEndCardEnabled = kContractEndCard);

  group('the dates', () {
    test('from exactly 42 days before up to the day itself', () {
      for (final end in [
        DateTime(2027, 3, 1), // the window crosses February
        DateTime(2027, 4, 30), // over the March DST change
        DateTime(2027, 11, 15), // over the October DST change
        DateTime(2028, 2, 29), // a leap day
        DateTime(2028, 1, 1), // over New Year
        DateTime(2027, 12, 31),
      ]) {
        final first = DateTime(end.year, end.month, end.day - 42);
        expect(contractEndNear(end, first), isTrue, reason: '$end');
        expect(
            contractEndNear(
                end, DateTime(first.year, first.month, first.day - 1)),
            isFalse,
            reason: '$end');
        expect(contractEndNear(end, end), isTrue, reason: '$end');
        expect(
            contractEndNear(end, DateTime(end.year, end.month, end.day + 1)),
            isFalse,
            reason: '$end');
        // Every day in between.
        for (var d = 0; d <= 42; d++) {
          expect(
              contractEndNear(
                  end, DateTime(first.year, first.month, first.day + d)),
              isTrue,
              reason: '$end day $d');
        }
      }
    });

    test('times of day do not count: 23:59 and 00:00', () {
      final end = DateTime(2027, 3, 1);
      expect(contractEndNear(end, DateTime(2027, 3, 1, 23, 59)), isTrue);
      expect(contractEndNear(end, DateTime(2027, 3, 2, 0, 0)), isFalse);
      expect(contractEndNear(DateTime(2027, 3, 1, 23, 59),
          DateTime(2027, 1, 18, 0, 1)), isTrue);
    });

    test('just past: due; long past and far ahead: not', () async {
      _prefs();
      final today = DateTime(2026, 11, 30);
      // 9.16: up to 90 days after the end the card still comes.
      expect(await ContractEndCard.due(_s(DateTime(2026, 11, 29)), today),
          isTrue);
      expect(await ContractEndCard.due(_s(DateTime(2026, 8, 31)), today),
          isFalse);
      expect(await ContractEndCard.due(_s(DateTime(2001, 1, 1)), today),
          isFalse);
      expect(await ContractEndCard.due(_s(DateTime(2099, 12, 31)), today),
          isFalse);
      expect(await ContractEndCard.due(_s(DateTime(2027, 1, 12)), today),
          isFalse);
      expect(await ContractEndCard.due(_s(DateTime(2027, 1, 11)), today),
          isTrue);
      expect(await ContractEndCard.due(_s(DateTime(2026, 11, 30)), today),
          isTrue);
      expect(await ContractEndCard.due(_s(), today), isFalse);
    });
  });

  group('"Begrepen"', () {
    test('a changed end date comes back once, then stays away', () async {
      _prefs();
      final today = DateTime(2027, 2, 1);
      final s = _s(DateTime(2027, 3, 1));
      expect(await ContractEndCard.due(s, today), isTrue);
      await SharedPreferencesAsync().setString(contractEndSeenKey,
          contractEndSeenWith(null, DateTime(2027, 3, 1)));
      expect(await ContractEndCard.due(s, today), isFalse);
      s.contractEnd = DateTime(2027, 3, 8);
      expect(await ContractEndCard.due(s, today), isTrue);
      await SharedPreferencesAsync().setString(
          contractEndSeenKey,
          contractEndSeenWith(
              await SharedPreferencesAsync().getString(contractEndSeenKey),
              DateTime(2027, 3, 8)));
      expect(await ContractEndCard.due(s, today), isFalse);
      // Back to the first date (a second house, or the user undoing a
      // typo): it was closed already, so it does not come back.
      s.contractEnd = DateTime(2027, 3, 1);
      expect(await ContractEndCard.due(s, today), isFalse);
    });

    test('the stored list: old single value, garbage, at most four', () {
      expect(contractEndSeen(null), isEmpty);
      expect(contractEndSeen(''), isEmpty);
      expect(contractEndSeen('2027-03-01'), ['2027-03-01']);
      expect(contractEndSeen(' 2027-03-01 ,, x '), ['2027-03-01', 'x']);
      var raw = '2027-03-01';
      for (var m = 1; m <= 6; m++) {
        raw = contractEndSeenWith(raw, DateTime(2028, m, 1));
      }
      expect(contractEndSeen(raw), [
        '2028-03-01',
        '2028-04-01',
        '2028-05-01',
        '2028-06-01',
      ]);
      // Adding one that is there moves it to the end, no duplicate.
      expect(contractEndSeen(contractEndSeenWith(raw, DateTime(2028, 4, 1))),
          ['2028-03-01', '2028-05-01', '2028-06-01', '2028-04-01']);
    });

    test('an old stored value (one date) still closes that date', () async {
      _prefs({contractEndSeenKey: '2027-03-01'});
      expect(
          await ContractEndCard.due(
              _s(DateTime(2027, 3, 1)), DateTime(2027, 2, 1)),
          isFalse);
    });

    testWidgets('the tap keeps the earlier closed dates', (t) async {
      _prefs({contractEndSeenKey: '2027-03-01'});
      final s = _s(DateTime(2027, 9, 1));
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: ContractEndCard(settings: s, end: s.contractEnd!))));
      await t.tap(find.byKey(const ValueKey('contract_einde_begrepen')));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
      expect(find.byKey(const ValueKey('contract_einde_kaart')), findsNothing);
      expect(
          contractEndSeen(
              await t.runAsync<String?>(() =>
                  SharedPreferencesAsync().getString(contractEndSeenKey))),
          ['2027-03-01', '2027-09-01']);
    });
  });

  group('the one box', () {
    String day(int d) => isoDay(DateTime(2027, 1, 20 + d));

    test('one card a day; after Begrepen nothing new until tomorrow', () {
      var state = const BoxState();
      final due = {BoxCard.contractEnd, BoxCard.firstWeek, BoxCard.week};
      final p = pickBox(due, state, today: day(0));
      // Money comes before the trial and the look back.
      expect(p.shown, BoxCard.contractEnd);
      state = p.state;
      // Closed: no longer due; the box stays empty that day.
      final again = pickBox({BoxCard.firstWeek, BoxCard.week}, state,
          today: day(0));
      expect(again.shown, isNull);
      // The next day the next card.
      expect(pickBox({BoxCard.firstWeek, BoxCard.week}, state, today: day(1))
          .shown, BoxCard.firstWeek);
    });

    test('left open with everything else due, it comes within its window',
        () {
      // The worst case of kernflow_a_vak_test.dart, with this card in:
      // every card of groups 2 to 5 due and left open, a look back due
      // every day. The card must have its turn long before the end date
      // (42 days).
      final due = {
        for (final c in BoxCard.values)
          if (c.group != BoxGroup.recovery &&
              c != BoxCard.yesterday &&
              c != BoxCard.tip &&
              c != BoxCard.greyRun)
            c
      };
      var state = const BoxState();
      int? first;
      for (var d = 0; d < 42 && first == null; d++) {
        final p = pickBox(due, state, today: day(d), askVariant: 'notify');
        state = p.state;
        if (p.shown == BoxCard.contractEnd) first = d;
      }
      expect(first, isNotNull);
      expect(first, lessThan(14));
    });

    test('a recovery card may come in between; the contract waits', () {
      final p = pickBox({BoxCard.crash, BoxCard.contractEnd},
          const BoxState(),
          today: day(0));
      expect(p.shown, BoxCard.crash);
      // It does not take the day's place: the next build of the same day
      // without the crash shows the contract card.
      expect(pickBox({BoxCard.contractEnd}, p.state, today: day(0)).shown,
          BoxCard.contractEnd);
    });
  });

  group('the card in every language', () {
    for (final scale in [1.0, 2.0]) {
      testWidgets('100% and 200% on 360 dp: no overflow (x$scale)',
          (t) async {
        t.view.physicalSize = const Size(360, 2000);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        for (final l in AppLanguage.values) {
          useLanguage(l);
          _prefs();
          final s = _s(DateTime(2027, 3, 1))..hasPanels = true;
          await t.pumpWidget(MaterialApp(
              home: MediaQuery(
                  data: MediaQueryData(
                      size: const Size(360, 2000),
                      textScaler: TextScaler.linear(scale)),
                  child: Directionality(
                      textDirection:
                          l.isRtl ? TextDirection.rtl : TextDirection.ltr,
                      child: Scaffold(
                          body: SingleChildScrollView(
                              child: ContractEndCard(
                                  settings: s, end: s.contractEnd!)))))));
          expect(t.takeException(), isNull, reason: l.name);
          final head = S.contractEindeKop(S.datumMetJaar(DateTime(2027, 3, 1)));
          expect(head.trim(), isNotEmpty, reason: l.name);
          expect(find.text(head), findsOneWidget, reason: l.name);
          for (final p in [
            S.contractKijkUren,
            S.contractKijkTerug,
            S.begrepen,
          ]) {
            expect(p.trim(), isNotEmpty, reason: l.name);
          }
          // A translation where one exists: not the English text.
          if (l != AppLanguage.en) {
            useLanguage(AppLanguage.en);
            final en = S.contractKijkUren;
            useLanguage(l);
            expect(S.contractKijkUren, isNot(en), reason: l.name);
          }
        }
        useLanguage(AppLanguage.nl);
      });
    }
  });

  group('stored', () {
    test('in settings_v1: a round trip; an old file without it', () {
      final s = _s(DateTime(2028, 2, 29));
      final back = Settings.fromJson(s.toJson());
      expect(back.contractEnd, DateTime(2028, 2, 29));
      final old = s.toJson()..remove('contractEnd');
      expect(Settings.fromJson(old).contractEnd, isNull);
      for (final bad in [
        '2027-02-30x',
        '27-02-2027',
        12,
        true,
        <String, Object>{},
        '',
      ]) {
        expect(
            Settings.fromJson(s.toJson()..['contractEnd'] = bad).contractEnd,
            isNull,
            reason: '$bad');
      }
      // 30 February: never a crash.
      expect(
          () => Settings.fromJson(s.toJson()..['contractEnd'] = '2027-02-30'),
          returnsNormally);
    });
  });
}
