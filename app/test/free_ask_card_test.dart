// Owner, 19 Dec 2026: the monthly question after "Gratis gebruiken"
// (lib/ui/today/free_ask_card.dart).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/free_ask_card.dart';

List<String> runs(DateTime today, int n) => [
      for (var i = 0; i < n; i++)
        '${DateTime(today.year, today.month, today.day - i * 3).toIso8601String().substring(0, 10)}|wash',
    ];

void main() {
  final today = DateTime(2027, 3, 10);

  group('due', () {
    test('never before 30 days since the start', () {
      const s = FreeAskState(start: '2027-02-10');
      expect(freeAskDueFor(s, today, 10), isFalse); // 28 days
      expect(freeAskDueFor(s, DateTime(2027, 3, 12), 10), isTrue); // 30
    });
    test('only with use: at least 4 days with a run', () {
      const s = FreeAskState(start: '2027-01-01');
      expect(freeAskDueFor(s, today, 3), isFalse);
      expect(freeAskDueFor(s, today, 4), isTrue);
    });
    test('"Gratis doorgaan" waits another month', () {
      const s = FreeAskState(start: '2026-12-01', last: '2027-03-01');
      expect(freeAskDueFor(s, today, 20), isFalse);
      expect(freeAskDueFor(s, DateTime(2027, 3, 31), 20), isTrue);
    });
    test('"Niet meer vragen" is final', () {
      const s = FreeAskState(start: '2026-01-01', never: true);
      expect(freeAskDueFor(s, today, 30), isFalse);
    });
    test('E6: shown and left unanswered waits a month from that day', () {
      // Due on 1 March (start 30 days before), shown, not answered.
      const s = FreeAskState(start: '2027-01-30', shown: '2027-03-01');
      // That day it keeps its place.
      expect(freeAskDueFor(s, DateTime(2027, 3, 1), 10), isTrue);
      // Two days later: not again.
      expect(freeAskDueFor(s, DateTime(2027, 3, 3), 10), isFalse);
      // 30 days after it was shown: due again.
      expect(freeAskDueFor(s, DateTime(2027, 3, 31), 10), isTrue);
    });
    test('E6: "Gratis doorgaan" on the day it was shown closes it', () {
      const s = FreeAskState(
          start: '2027-01-30', shown: '2027-03-01', last: '2027-03-01');
      expect(freeAskDueFor(s, DateTime(2027, 3, 1), 10), isFalse);
      expect(freeAskDueFor(s, DateTime(2027, 3, 31), 10), isTrue);
    });
    test('no start day: not due', () {
      expect(freeAskDueFor(const FreeAskState(), today, 30), isFalse);
    });
  });

  test('active days count each day once, within 30 days', () {
    final own = [
      ...runs(today, 5),
      '2027-03-10|dry',
      '2026-12-01|wash', // too old
      'rubbish',
    ];
    expect(freeAskActiveDays(own, today), 5);
  });

  test('state survives a round trip and bad input', () {
    const s = FreeAskState(start: '2027-01-01', last: '2027-02-01', never: true);
    final back = FreeAskState.parse(s.encode());
    expect(back.start, '2027-01-01');
    expect(back.last, '2027-02-01');
    expect(back.never, isTrue);
    for (final bad in ['', '[]', '{', '{"start": 5}', '{"start":"x"}']) {
      final p = FreeAskState.parse(bad);
      expect(p.start, isNull);
      expect(p.never, isFalse);
    }
  });

  group('E8: freeAskDue', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });
    final log = SunLog(runs(today, 4));
    Access free({bool purchased = false,
            bool freeOnRequest = true,
            bool storeCannotSell = false,
            bool nothingToLock = false}) =>
        Access(
            trialStartUtc: null,
            purchased: purchased,
            freeOnRequest: freeOnRequest,
            storeCannotSell: storeCannotSell,
            nothingToLock: nothingToLock);
    Future<void> seed(FreeAskState s) =>
        SharedPreferencesAsync().setString(freeAskKey, s.encode());

    test('the first call writes the start and shows nothing', () async {
      expect(await freeAskDue(free(), today, log: log), isFalse);
      final s = FreeAskState.parse(
          await SharedPreferencesAsync().getString(freeAskKey));
      expect(s.start, '2027-03-10');
    });
    test('due 31 days after the start with 4 days of use', () async {
      await seed(const FreeAskState(start: '2027-02-07'));
      expect(await freeAskDue(free(), today, log: log), isTrue);
    });
    test('never after a purchase or without "Gratis gebruiken"', () async {
      await seed(const FreeAskState(start: '2027-02-07'));
      expect(await freeAskDue(free(purchased: true), today, log: log),
          isFalse);
      expect(await freeAskDue(free(freeOnRequest: false), today, log: log),
          isFalse);
    });
    test('E7: never where buying cannot work or nothing is locked',
        () async {
      await seed(const FreeAskState(start: '2027-02-07'));
      expect(await freeAskDue(free(storeCannotSell: true), today, log: log),
          isFalse);
      expect(await freeAskDue(free(nothingToLock: true), today, log: log),
          isFalse);
    });
    test('"Niet meer vragen" stops it', () async {
      await seed(const FreeAskState(start: '2027-02-07', never: true));
      expect(await freeAskDue(free(), today, log: log), isFalse);
    });
  });

  group('card', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    Future<void> pump(WidgetTester t) => t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: FreeAskCard(onUnlocked: () {})))));

    testWidgets('shows the question and three choices', (t) async {
      await pump(t);
      expect(find.text(S.gratisVraagKop), findsOneWidget);
      expect(find.text(S.tochKopen), findsOneWidget);
      expect(find.text(S.gratisDoorgaan), findsOneWidget);
      expect(find.text(S.nietMeerVragen), findsOneWidget);
    });

    testWidgets('E6: on screen saves the day it was shown', (t) async {
      await pump(t);
      await t.pumpAndSettle();
      final raw = await t.runAsync(
          () => SharedPreferencesAsync().getString(freeAskKey));
      expect(FreeAskState.parse(raw).shown, isNotNull);
    });

    testWidgets('E9: the question is a heading', (t) async {
      final handle = t.ensureSemantics();
      await pump(t);
      final node = t.getSemantics(find.text(S.gratisVraagKop));
      expect(node.label, S.gratisVraagKop);
      expect(node.flagsCollection.isHeader, isTrue);
      handle.dispose();
    });

    testWidgets('"Gratis doorgaan" closes it and saves today', (t) async {
      await pump(t);
      await t.tap(find.text(S.gratisDoorgaan));
      await t.pumpAndSettle();
      expect(find.text(S.gratisVraagKop), findsNothing);
      final raw = await t.runAsync(
          () => SharedPreferencesAsync().getString(freeAskKey));
      final s = FreeAskState.parse(raw);
      expect(s.last, isNotNull);
      expect(s.never, isFalse);
    });

    testWidgets('"Niet meer vragen" saves never', (t) async {
      await pump(t);
      await t.tap(find.text(S.nietMeerVragen));
      await t.pumpAndSettle();
      expect(find.text(S.gratisVraagKop), findsNothing);
      final raw = await t.runAsync(
          () => SharedPreferencesAsync().getString(freeAskKey));
      expect(FreeAskState.parse(raw).never, isTrue);
    });
  });
}
