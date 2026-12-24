// Ronde 7, groep AN: de widget, de snelkoppelingen en wat de Dart-kant
// voor de widget schrijft.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'acties_2710_test.dart' as acties;

Future<Map<String, Object?>> _prefs() async {
  final p = await SharedPreferences.getInstance();
  await p.reload();
  return {for (final k in p.getKeys()) k: p.get(k)};
}

List<Map> _actions(Map<String, Object?> p) =>
    (jsonDecode(p['zn_actions'] as String? ?? '[]') as List).cast<Map>();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('app.sunmoment/widget'), (call) async => null);
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  group('AN1: "bijgewerkt" op een dag die voorbij is', () {
    test('da, sv en nb zeggen geen "på" (dat is volgende week)', () {
      for (final l in [AppLanguage.da, AppLanguage.sv, AppLanguage.nb]) {
        final t = Strings.of(l).widgetBijgewerktOp(1, '05:15');
        expect(t.contains('på '), isFalse, reason: '${l.name}: $t');
        expect(t, contains('05:15'));
        expect(t, contains(Strings.of(l).weekdagLang(1)));
      }
    });
  });

  group('AN2: richting en tegel ook zonder plan', () {
    test('na de proef in het Arabisch: rechts naar links, tegel in het '
        'Arabisch', () async {
      SharedPreferences.setMockInitialValues({});
      useLanguage(AppLanguage.nl);
      await lockWidget();
      var p = await _prefs();
      expect(p['flutter.zn_rtl'] ?? p['zn_rtl'], '0');
      useLanguage(AppLanguage.ar);
      await lockWidget();
      p = await _prefs();
      expect(p['zn_rtl'], '1');
      expect(p['zn_tile_label'], S.tegelLabel);
      expect(p['zn_stale'], S.widgetProefVoorbij);
    });

    test('een geleegde widget volgt de taal ook', () async {
      SharedPreferences.setMockInitialValues({});
      useLanguage(AppLanguage.he);
      await clearWidgetDays();
      final p = await _prefs();
      expect(p['zn_rtl'], '1');
      expect(p['zn_tile_label'], S.tegelLabel);
      // Again: nothing to write.
      var writes = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('app.sunmoment/widget'),
              (call) async {
        writes++;
        return null;
      });
      await clearWidgetDays();
      expect(writes, 0);
    });
  });

  group('AN10: korte labels van de snelkoppelingen', () {
    test('een emoji uit meer delen blijft heel', () {
      const chef = '👩‍🍳';
      expect(shortLabel('Oven $chef'), 'Oven $chef');
      final long = shortLabel('Keuken$chef$chef$chef$chef$chef');
      expect(long.endsWith('…'), isTrue);
      expect(long.replaceAll('…', ''), 'Keuken$chef$chef$chef');
      expect(shortLabel('Wasmachine'), 'Wasmachine');
      expect(shortLabel('Vaatwassers'), 'Vaatwasse…');
    });
  });

  group('AN4/AN7: de knop op de widget', () {
    test('AN4: offline op de verwachting van gisteravond: toch de knop',
        () async {
      await withClock(Clock.fixed(acties.at(8, 0)), () async {
        await acties.setUpPhone();
        final s = acties.settings();
        await s.save();
        await Access.startTrialIfNeeded();
        final byDay = await acties.storeForecast(s, acties.today);
        await syncWidgetForTest(s, byDay, DateTime(2027, 10, 27, 8),
            fetchedLocal: DateTime(2027, 10, 26, 22),
            madeUtc: acties.at(22, 0, day: 26));
        final p = await _prefs();
        final today = [
          for (final a in _actions(p))
            if (a['day'] == '2027-10-27') a
        ];
        expect(today, isNotEmpty);
        final shortcuts =
            (jsonDecode(p['zn_shortcuts'] as String) as List).cast<Map>();
        expect(shortcuts.any((x) => (x['id'] as String).startsWith('aan_')),
            isTrue);
      });
    });

    test('AN7: de avond ervoor: morgens knop pas vanaf middernacht',
        () async {
      await withClock(Clock.fixed(acties.at(21, 30)), () async {
        await acties.setUpPhone();
        final s = acties.settings();
        await s.save();
        await Access.startTrialIfNeeded();
        final byDay = await acties.storeForecast(s, acties.today);
        await syncWidgetForTest(s, byDay, DateTime(2027, 10, 27, 21, 30));
        final p = await _prefs();
        final midnight = placeDateUtc(2027, 10, 28).millisecondsSinceEpoch;
        final next = [
          for (final a in _actions(p))
            if (a['day'] == '2027-10-28') a
        ];
        expect(next, isNotEmpty);
        for (final a in next) {
          expect(a['from'] as int, greaterThanOrEqualTo(midnight));
          if (a['until'] != null) {
            expect(a['until'] as int, greaterThan(a['from'] as int));
          }
        }
        // The widget shows tomorrow's slot under that date.
        expect(p['zn_tomorrow_date'], '2027-10-28');
      });
    });

    test('AN7: niet als het tijdstip niet uitmaakt of men weg is', () async {
      await withClock(Clock.fixed(acties.at(21, 30)), () async {
        await acties.setUpPhone();
        final s = acties.settings();
        final byDay = await acties.storeForecast(s, acties.today);
        final tomorrow = DateTime(2027, 10, 28);
        expect(
            tomorrowWidgetActions(s, byDay, tomorrow, nowUtc: utcNow()),
            isNotEmpty);
        final away = Settings.fromJson(s.toJson())
          ..awayFrom = '2027-10-28'
          ..awayUntil = '2027-10-29';
        expect(away.awayOn(tomorrow), isTrue);
        expect(tomorrowWidgetActions(away, byDay, tomorrow, nowUtc: utcNow()),
            isEmpty);
        expect(
            tomorrowWidgetActions(s, byDay, tomorrow,
                nowUtc: utcNow(), stale: (_) => true),
            isEmpty);
      });
    });
  });

  group('AN12: het deel zon na de naam, niet in de tijdkolom', () {
    test('de tijd blijft kort, de naam draagt het deel', () async {
      SharedPreferences.setMockInitialValues({});
      const washer = Appliance(
        id: 'wasmachine',
        peakKw: 2,
        programDuration: Duration(minutes: 112),
        peakDuration: Duration(minutes: 12),
        timerKind: TimerKind.readyIn,
      );
      final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: DateTime.utc(2026, 11, 20, 9),
        windowEndUtc: DateTime.utc(2026, 11, 20, 13, 30),
        maxSurplusKw: 3,
        runs: [
          PlannedRun(
              appliance: washer, startUtc: DateTime.utc(2026, 11, 20, 13))
        ],
        afterSun: const {'wasmachine': 0.7},
      );
      final w = widgetDay(plan, DateTime(2026, 11, 20),
          nowUtc: DateTime.utc(2026, 11, 20, 7))!;
      await saveWidgetDays(
          today: w, tomorrow: null, nowLocal: DateTime(2026, 11, 20, 8));
      final p = await _prefs();
      final row = (jsonDecode(p['zn_today_items'] as String) as List)
          .single as Map;
      expect(row['time'], isNot(contains(S.dektKort(70))));
      expect(row['time'], startsWith(S.widgetKlaar('').trim()));
      expect(row['name'], '${S.applianceName('wasmachine')} '
          '(${S.dektKort(70)})');
      // AN14: the window in words for a screen reader.
      expect(
          p['zn_today_head_spoken'],
          S.tijdVanTot(clockAt(DateTime.utc(2026, 11, 20, 9)),
              clockAt(DateTime.utc(2026, 11, 20, 13, 30))));
      // On its own too, for the tile and the Lock Screen line.
      expect(row['share'], ' (${S.dektKort(70)})');
      // The joined line (Quick Settings, older widgets) keeps it too.
      expect(p['zn_today_line'], contains(S.dektKort(70)));
      // A tap redoes the rows from zn_today_runs: the share stays.
      await markWidgetRunDone(DateTime(2026, 11, 20), 'vaatwasser');
      final again = (jsonDecode((await _prefs())['zn_today_items'] as String)
              as List)
          .single as Map;
      expect(again['name'], row['name']);
      expect(again['time'], row['time']);
    });
  });

  group('AN13: simulatie over de nachten van de klokwissel', () {
    // What the widget shows at a moment, as SunMomentWidgetViews.read
    // and the Swift twin pick it.
    ({String slot, bool onDay})? shown(Map<String, Object?> p, int nowMs) {
      for (final day in const ['today', 'tomorrow']) {
        final until = int.tryParse(p['zn_${day}_until'] as String? ?? '');
        if (until == null || nowMs >= until) continue;
        final from = int.tryParse(p['zn_${day}_from'] as String? ?? '');
        return (slot: day, onDay: from != null && nowMs >= from);
      }
      return null;
    }

    for (final (y, m, d) in const [(2027, 3, 27), (2027, 10, 30)]) {
      test('$y-$m-$d 18:00 tot de dag erna 12:00, elk halfuur', () async {
        final first = placeDateUtc(y, m, d, 18);
        for (var i = 0; i <= 36; i++) {
          final nowUtc = first.add(Duration(minutes: 30 * i));
          await withClock(Clock.fixed(nowUtc), () async {
            await acties.setUpPhone();
            final s = acties.settings();
            await s.save();
            await Access.startTrialIfNeeded();
            final local = placeTime(nowUtc);
            final day = DateTime(local.year, local.month, local.day);
            final byDay = await acties.storeForecast(s, day);
            await syncWidgetForTest(s, byDay, local);
            final p = await _prefs();
            final at = nowUtc.millisecondsSinceEpoch;
            final w = shown(p, at);
            final why = '$local';
            expect(w, isNotNull, reason: why);
            final date = p['zn_${w!.slot}_date'] as String;
            // On its day the slot is about the day on the roof's clock;
            // before it, about tomorrow.
            final shownDay = w.onDay
                ? day
                : DateTime(day.year, day.month, day.day + 1);
            expect(date, isoDay(shownDay), reason: why);
            // Its own midnight is that date's midnight, also on a day of
            // 23 or 25 hours.
            expect(int.parse(p['zn_${w.slot}_from'] as String),
                placeDateUtc(shownDay.year, shownDay.month, shownDay.day)
                    .millisecondsSinceEpoch,
                reason: why);
            // "gisteren" from the next midnight on the roof's clock.
            expect(int.parse(p['zn_updated_day_end'] as String),
                placeDateUtc(day.year, day.month, day.day + 1)
                    .millisecondsSinceEpoch,
                reason: why);
            // Every button is for a day that has begun when it shows,
            // and goes at that day's end at the latest.
            for (final a in _actions(p)) {
              final ad = DateTime.parse(a['day'] as String);
              final start =
                  placeDateUtc(ad.year, ad.month, ad.day).millisecondsSinceEpoch;
              final end = placeDateUtc(ad.year, ad.month, ad.day + 1)
                  .millisecondsSinceEpoch;
              final from = a['from'] as int? ?? at;
              expect(from >= start || ad == day, isTrue, reason: '$why $a');
              expect(a['until'] as int? ?? end, lessThanOrEqualTo(end),
                  reason: '$why $a');
            }
          });
        }
      });
    }
  });
}
