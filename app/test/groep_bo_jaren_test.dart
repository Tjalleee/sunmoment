// "Per maand" for someone who has the app for years: a total per year,
// and this year against the same months of last year.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/month_sums.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/month_history_screen.dart';
import 'package:sunmoment/ui/today/extras.dart';

import 'helpers_clock.dart';

MonthHistory _h(Map<String, int> runs) => MonthHistory.of(
    {for (final e in runs.entries) e.key: MonthSum(e.value, e.value * 1.0)},
    lifeRuns: 0);

Widget _app(Widget home, {double scale = 1}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values)
          Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!),
      home: home,
    );

void main() {
  setUp(() {
    usePlaceZone(nlZone);
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  test('the same months: whole ones only, and only where both years count',
      () {
    final h = _h({
      '2027-04': 9, // the first month: may be half
      '2027-05': 12,
      '2027-06': 14,
      '2027-12': 1,
      '2028-04': 11,
      '2028-05': 15,
      '2028-06': 3,
    });
    expect(h.yearSum(2027).runs, 36);
    expect(h.yearSum(2028).runs, 29);
    // June still runs: May alone.
    expect(h.sameMonths(DateTime(2028, 6, 10)),
        (from: 5, to: 5, runs: 15, lastYear: 2027, lastRuns: 12));
    expect(h.sameMonths(DateTime(2028, 5, 10)), isNull);
    // From the third year on the whole year so far.
    expect(h.sameMonths(DateTime(2029, 7, 1)),
        (from: 1, to: 6, runs: 0, lastYear: 2028, lastRuns: 29));
    // January: no whole month yet; nothing in either: nothing to say.
    expect(h.sameMonths(DateTime(2029, 1, 31)), isNull);
    expect(h.sameMonths(DateTime(2029, 3, 1)), isNull);
    expect(_h({}).sameMonths(DateTime(2029, 7, 1)), isNull);
  });

  testWidgets('a head per year once there is more than one', (t) async {
    t.view.physicalSize = const Size(400, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await withClock(Clock.fixed(placeDateUtc(2028, 6, 10, 10)), () async {
      await t.pumpWidget(_app(MonthHistoryScreen(
          sun: _h({'2027-01': 1, '2027-02': 4, '2027-05': 6, '2028-05': 9}))));
      expect(find.byKey(const ValueKey('per_jaar_zon_2028')), findsOneWidget);
      expect(find.byKey(const ValueKey('per_jaar_zon_2027')), findsOneWidget);
      expect(find.textContaining('11× op eigen zon'), findsOneWidget);
      expect(find.text('Februari\u00A0–\u00A0mei: 9× (2027: 10×)'),
          findsOneWidget);
      await t.pumpWidget(_app(MonthHistoryScreen(
          key: UniqueKey(), sun: _h({'2028-04': 1, '2028-05': 9}))));
      expect(find.byKey(const ValueKey('per_jaar_zon_2028')), findsNothing);
    });
  });

  testWidgets('every language fits 320 dp with large text', (t) async {
    t.view.physicalSize = const Size(320, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = _h({'2027-01': 120, '2027-05': 60, '2028-05': 90});
    await withClock(Clock.fixed(placeDateUtc(2028, 6, 10, 10)), () async {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        await t.pumpWidget(
            _app(MonthHistoryScreen(sun: h, cheap: h), scale: 2));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: l.name);
      }
    });
  });

  test('December\'s card names the whole year, only when it is whole', () {
    SunMonth month(int m, {int runs = 3, bool together = false}) => SunMonth(
        month: m,
        runs: runs,
        days: runs,
        kwh: 3,
        perAppliance: const {},
        together: together,
        year: 2027);
    final h = _h({'2027-04': 9, '2027-12': 3, '2028-01': 1});
    expect(yearLineFor(month(12), h), startsWith('2027: 12× op eigen zon'));
    expect(yearLineFor(month(11), h), isNull);
    expect(yearLineFor(month(12, together: true), h), isNull);
    expect(yearLineFor(month(12), _h({'2027-12': 3})), isNull);
    // Runs of before the months were kept: the year is not whole.
    final lost = MonthHistory.of(
        {'2027-10': const MonthSum(5, 5), '2027-12': const MonthSum(3, 3)},
        lifeRuns: 40);
    expect(yearLineFor(month(12), lost), isNull);
  });

  test('the milestones go on after a hundred runs', () {
    expect(SunLog.milestones, containsAll([100, 250, 500, 1000]));
  });
}
