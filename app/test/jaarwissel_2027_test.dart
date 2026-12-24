// Round C1 (7 December 2026, items A1 and A2): one year change over the
// surfaces that name the sun's money. A Dutch house (netting until 31
// December 2026, feed-in costs) and a German one; the moments 31-12 22:00,
// 1-1 07:00, 2-1, 31-1 and 1-2. Today (the month card and "sinds je
// begon"), "Je besparing" (week, month, the month before, since the
// start), the month message and the widget must say the same amount for
// the same period, and never value a kWh of 2026 at what one of 2027 is
// worth. "December" in "Je besparing" did that in January before A1.
//
//   cd app && TZ=UTC flutter test test/jaarwissel_2027_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/flag_messages.dart'
    show buildMonthMessage;
import 'package:sunmoment/background/widget_sync.dart' show widgetDay;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart'
    show SavingsScreen, moneyText;
import 'package:sunmoment/ui/today/extras.dart'
    show monthMoneyLine, zonweekMoneyLine;

const _washer = Appliance(
  id: 'wasmachine',
  peakKw: 2,
  programDuration: Duration(minutes: 112),
  peakDuration: Duration(minutes: 12),
  timerKind: TimerKind.readyIn,
);

/// A sunny plan for [day] with one run, for the widget.
DayPlan _plan(DateTime day) {
  final start = placeToUtc(DateTime(day.year, day.month, day.day, 11));
  return DayPlan(
    verdict: DayVerdict.zonnig,
    windowStartUtc: start,
    windowEndUtc: start.add(const Duration(hours: 4)),
    maxSurplusKw: 3,
    runs: [PlannedRun(appliance: _washer, startUtc: start)],
  );
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  Future<T> at<T>(DateTime local, Future<T> Function() body) =>
      withClock(Clock.fixed(placeToUtc(local)), body);
  double kwhOf(String id) => 2.0;

  Future<void> log(DateTime day, List<String> ids, double saved) =>
      at(DateTime(day.year, day.month, day.day, 12), () async {
        final l = await SunLog.load();
        for (final id in ids) {
          await l.logDone(day, id, kwhOf: kwhOf, savedKwh: saved);
        }
      });

  /// All texts in the card with [key] on "Je besparing", or null.
  List<String>? card(WidgetTester t, String key) {
    final f = find.byKey(ValueKey(key));
    if (f.evaluate().isEmpty) return null;
    return [
      for (final e
          in find.descendant(of: f, matching: find.byType(Text)).evaluate())
        (e.widget as Text).data ?? '',
    ];
  }

  /// What one moment shows, everywhere.
  Future<void> check(
    WidgetTester t,
    Settings s,
    DateTime now, {
    double? prevAmount,
    double? wrongPrev,
    double? monthAmount,
    double? weekAmount,
  }) async {
    await at(now, () async {
      final today = DateTime(now.year, now.month, now.day);
      final sun = await SunLog.load();
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl', 'NL')],
          locale: const Locale('nl', 'NL'),
          home: SavingsScreen(settings: s, log: sun)));
      await t.pumpAndSettle();
      final why = '${s.country} $now';
      String? m(double? v) => v == null ? null : moneyText('EUR', v);

      // The month before: its own year's value.
      final prev = card(t, 'overzicht_vorige_maand');
      if (prevAmount != null) {
        expect(prev, isNotNull, reason: why);
        expect(prev!.join('\n'), contains(m(prevAmount)), reason: why);
      }
      if (wrongPrev != null && prev != null) {
        expect(prev.join('\n'), isNot(contains(m(wrongPrev))), reason: why);
      }
      if (monthAmount != null) {
        expect(card(t, 'overzicht_maand')!.join('\n'),
            contains(m(monthAmount)), reason: why);
      }
      if (weekAmount != null) {
        expect(card(t, 'overzicht_week')!.join('\n'),
            contains(m(weekAmount)), reason: why);
      }

      // Today's month card (days 1–7) about the same month: the same
      // amount and the same runs as the card in "Je besparing", and the
      // month message the same runs, without money.
      final ctx = s.planContext();
      double k(String id) => ctx.sunRunKwh(id, sun.foreignKwh);
      final month = lastMonth(sun.entries, sun.own, today, k,
          savedOf: (e) => sun.savedOf(e, k), usedOf: (e) => sun.used[e]);
      final msg = buildMonthMessage(month);
      if (month != null) {
        expect(prev, isNotNull, reason: why);
        final line = monthMoneyLine(month, s.savings, s, today);
        final prevText = prev!.join('\n');
        if (line == null) {
          expect(prevText, isNot(contains('€')), reason: why);
        } else {
          final money = RegExp(r'€\s?[\d.,]+').firstMatch(line)!.group(0)!;
          expect(prevText, contains(money), reason: '$why: $line');
        }
        expect(msg!.title, prev.first, reason: why);
        expect(prev, contains(msg.body), reason: why);
        expect(msg.body, isNot(contains('€')), reason: why);
      } else {
        expect(msg, isNull, reason: why);
      }

      // "Sinds je begon" on Today and in "Je besparing".
      final begin = card(t, 'overzicht_begin');
      final zon = zonweekMoneyLine(s, sun, today);
      if (zon != null) {
        final money = RegExp(r'€\s?[\d.,]+').firstMatch(zon)!.group(0)!;
        expect(begin!.join('\n'), contains(money), reason: '$why: $zon');
      }

      // The widget names times, never an amount.
      final w = widgetDay(_plan(today), today, nowUtc: placeToUtc(now))!;
      for (final text in [
        w.titleBefore,
        w.titleOnDay,
        w.line,
        w.extraBefore,
        w.extraOnDay,
        ...w.runs.map((r) => r.label),
      ]) {
        expect(text, isNot(contains('€')), reason: why);
      }
      expect(t.takeException(), isNull, reason: why);
    });
  }

  Future<void> yearChange(WidgetTester t, Settings s,
      {required double before, required double after}) async {
    t.view.physicalSize = const Size(1080, 5000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    // November: 3 runs of 5 kWh. December: 4 runs of 5 kWh.
    for (final d in [10, 11, 12]) {
      await log(DateTime(2026, 11, d), ['wasmachine'], 5);
    }
    await log(DateTime(2026, 12, 28), ['wasmachine', 'vaatwasser'], 5);
    await log(DateTime(2026, 12, 29), ['wasmachine'], 5);
    await log(DateTime(2026, 12, 30), ['wasmachine'], 5);

    await check(t, s, DateTime(2026, 12, 31, 22),
        prevAmount: 15 * before, monthAmount: 20 * before,
        weekAmount: 20 * before);
    await check(t, s, DateTime(2027, 1, 1, 7),
        prevAmount: 20 * before,
        wrongPrev: before == after ? null : 20 * after,
        weekAmount: 20 * before);
    await log(DateTime(2027, 1, 1), ['wasmachine'], 4);
    await check(t, s, DateTime(2027, 1, 2, 9),
        prevAmount: 20 * before,
        wrongPrev: before == after ? null : 20 * after,
        monthAmount: 4 * after,
        weekAmount: 20 * before + 4 * after);
    await log(DateTime(2027, 1, 4), ['wasmachine'], 5);
    await log(DateTime(2027, 1, 5), ['wasmachine'], 5);
    await check(t, s, DateTime(2027, 1, 31, 9),
        prevAmount: 20 * before,
        wrongPrev: before == after ? null : 20 * after,
        monthAmount: 14 * after);
    await check(t, s, DateTime(2027, 2, 1, 9), prevAmount: 14 * after);
  }

  testWidgets('NL: December at its netting value, in every place', (t) async {
    final s = Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        ownTariff: const OwnTariff(
            price: 0.25, export: 0.06, exportCost: 0.12, currency: 'EUR'));
    // Sanity: while netting a kWh saved the feed-in costs, after it the
    // gap (as invalshoeken_groep_d_test checks the rule itself).
    await at(DateTime(2026, 12, 31, 12), () async {
      expect(worthNow(s.savings, 1, DateTime(2026, 12, 31)),
          closeTo(0.12, 1e-9));
    });
    await at(DateTime(2027, 1, 2, 12), () async {
      expect(worthNow(s.savings, 1, DateTime(2027, 1, 2)),
          closeTo(0.31, 1e-9));
    });
    await yearChange(t, s, before: 0.12, after: 0.31);
  });

  testWidgets('DE: the same amount for the same month everywhere',
      (t) async {
    usePlaceZone('Europe/Berlin');
    final s = Settings(
        country: Country.de,
        placeName: 'München',
        lat: 48.1,
        lon: 11.6,
        ownTariff: const OwnTariff(price: 0.35, export: 0.08, currency: 'EUR'));
    final v = await at(DateTime(2026, 12, 31, 12),
        () async => worthNow(s.savings, 1, DateTime(2026, 12, 31))!);
    final w = await at(DateTime(2027, 1, 2, 12),
        () async => worthNow(s.savings, 1, DateTime(2027, 1, 2))!);
    await yearChange(t, s, before: v, after: w);
  });
}
