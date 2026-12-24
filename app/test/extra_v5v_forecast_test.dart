// Ronde 5, groep V: the forecast and the days ahead.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/widget_sync.dart' show greyDayEndUtc;
import 'package:sunmoment/core/advice_shift.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/advice_shift_store.dart';
import 'package:sunmoment/data/brightsky.dart' show WeatherUnavailable;
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/world_weather.dart' show cellStepsRun;
import 'package:sunmoment/ui/today/today_controller.dart' as tc;

const _min = 60 * 1000;
final _t0 = DateTime.utc(2027, 4, 10, 7, 40).millisecondsSinceEpoch;

AdviceMark _mark({required int start, required int fetched}) => AdviceMark(
    day: '2027-04-10',
    applianceId: 'washer',
    startMs: start,
    fetchedMs: fetched,
    inputs: 'k');

DayOutlook _day(int i, {DayVerdict verdict = DayVerdict.zonnig}) => DayOutlook(
      day: DateTime(2026, 12, 21 + i),
      index: i,
      hasForecast: true,
      verdict: verdict,
      blockKwh: 2,
      fromUtc: DateTime.utc(2026, 12, 21 + i, 10),
      toUtc: DateTime.utc(2026, 12, 21 + i, 12),
    );

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));

  group('V2: small moves that add up get their line', () {
    test('three moves of 40 minutes: the third names the first start', () {
      var m = nextAdviceMark(null, _mark(start: _t0, fetched: 1));
      final a = _mark(start: _t0 + 40 * _min, fetched: 2);
      m = nextAdviceMark(m, a);
      expect(m.shiftedFrom(a), isNull, reason: '40 minutes: no line yet');
      final b = _mark(start: _t0 + 80 * _min, fetched: 3);
      m = nextAdviceMark(m, b);
      expect(m.shiftedFrom(b),
          DateTime.fromMillisecondsSinceEpoch(_t0, isUtc: true));
    });

    test('back and forth by small moves: no line', () {
      var m = nextAdviceMark(null, _mark(start: _t0, fetched: 1));
      for (final (i, d) in [40, 0, 40, 20].indexed) {
        final now = _mark(start: _t0 + d * _min, fetched: i + 2);
        m = nextAdviceMark(m, now);
        expect(m.shiftedFrom(now), isNull);
      }
    });

    test('a move without a new forecast forgets the start kept', () {
      var m = nextAdviceMark(null, _mark(start: _t0, fetched: 1));
      m = nextAdviceMark(m, _mark(start: _t0 + 40 * _min, fetched: 2));
      m = nextAdviceMark(m, _mark(start: _t0 + 50 * _min, fetched: 2));
      expect(m.baseMs, isNull);
      final now = _mark(start: _t0 + 90 * _min, fetched: 3);
      expect(nextAdviceMark(m, now).shiftedFrom(now), isNull);
    });

    test('the kept start survives JSON; a bad one reads as nothing', () {
      var m = nextAdviceMark(null, _mark(start: _t0, fetched: 1));
      m = nextAdviceMark(m, _mark(start: _t0 + 40 * _min, fetched: 2));
      expect(m.baseMs, _t0);
      expect(AdviceMark.fromJson(m.toJson())!.baseMs, _t0);
      expect(
          AdviceMark.fromJson({...m.toJson(), 'b': 'x'}), isNull);
    });
  });

  group('V1: Today ends a grey day where the widget does', () {
    test('after a 15:15 sunset: tomorrow, before 17:00', () {
      final end = DateTime.utc(2026, 12, 21, 14, 15);
      expect(
          tc.tomorrowFirst(
              windowEndUtc: null,
              nowUtc: DateTime.utc(2026, 12, 21, 14, 30),
              wallHour: 15,
              tomorrowHasForecast: true,
              greyEndUtc: end),
          isTrue);
    });

    test('a June evening in daylight: still today at 17:30', () {
      expect(
          tc.tomorrowFirst(
              windowEndUtc: null,
              nowUtc: DateTime.utc(2027, 6, 21, 15, 30),
              wallHour: 17,
              tomorrowHasForecast: true,
              greyEndUtc: DateTime.utc(2027, 6, 21, 19)),
          isFalse);
    });

    test('the widget\'s rule gives those ends in Oslo and Amsterdam', () {
      usePlaceZone('Europe/Oslo');
      final oslo = greyDayEndUtc(DateTime(2026, 12, 21), 59.9, 10.75);
      // Sunset in Oslo on 21 December is about 15:12 local (14:12 UTC).
      expect(oslo.isBefore(DateTime.utc(2026, 12, 21, 16)), isTrue);
      usePlaceZone('Europe/Amsterdam');
      final june = greyDayEndUtc(DateTime(2027, 6, 21), 52.37, 4.9);
      expect(june.isAfter(DateTime.utc(2027, 6, 21, 15)), isTrue);
    });

    test('without a grey end: 17:00 as before', () {
      expect(
          tc.tomorrowFirst(
              windowEndUtc: null,
              nowUtc: DateTime.utc(2026, 12, 21, 16),
              wallHour: 17,
              tomorrowHasForecast: true),
          isTrue);
    });
  });

  group('V3: an old forecast makes tomorrow unsure too', () {
    final week = WeekOutlook(
        days: [for (var i = 0; i < 4; i++) _day(i)], floorKwh: 0.5);
    final today = DateTime(2026, 12, 21);

    test('a forecast of today: tomorrow is an estimate, later days unsure',
        () {
      final same = week.madeOn(today, today);
      expect(identical(same, week), isTrue);
      expect(same.days[1].uncertain, isFalse);
      expect(same.days[2].uncertain, isTrue);
    });

    test('a forecast of yesterday: tomorrow is unsure', () {
      final old = week.madeOn(DateTime(2026, 12, 20), today);
      expect(old.days[0].uncertain, isFalse);
      expect(old.days[1].uncertain, isTrue);
      expect(old.days[1].verdict, week.days[1].verdict);
      expect(old.days[1].fromUtc, week.days[1].fromUtc);
      expect(old.floorKwh, week.floorKwh);
    });

    test('a forecast "of tomorrow" (a clock set back) changes nothing', () {
      expect(identical(week.madeOn(DateTime(2026, 12, 22), today), week),
          isTrue);
    });
  });

  group('V4: a kept forecast from the future is not "too old"', () {
    ForecastCache at(DateTime fetched) => ForecastCache(
        fetchedUtc: fetched, lat: 52, lon: 5, steps: const []);

    test('fetched tomorrow by the phone\'s old clock: unusable, not too old',
        () {
      withClock(Clock.fixed(DateTime.utc(2026, 12, 21, 12)), () {
        final c = at(DateTime.utc(2026, 12, 22, 12));
        expect(c.isUsable, isFalse);
        expect(c.tooOld, isFalse);
      });
    });

    test('four days old: too old', () {
      withClock(Clock.fixed(DateTime.utc(2026, 12, 21, 12)), () {
        final c = at(DateTime.utc(2026, 12, 17, 12));
        expect(c.isUsable, isFalse);
        expect(c.tooOld, isTrue);
      });
    });
  });

  group('V8: a mark per day, so Morgen gets its line too', () {
    String? stored;
    setUp(() {
      stored = null;
      AdviceShiftStore.read = () async => stored;
      AdviceShiftStore.write = (v) async => stored = v;
    });
    AdviceMark on(String day, int start, int fetched) => AdviceMark(
        day: day,
        applianceId: 'washer',
        startMs: start,
        fetchedMs: fetched,
        inputs: 'k');

    test('the evening\'s start for tomorrow survives a look at today',
        () async {
      // Evening: Morgen shows 11:00.
      expect(await AdviceShiftStore.note(on('2027-04-11', _t0, 1)), isNull);
      // A look at today in between.
      expect(await AdviceShiftStore.note(on('2027-04-10', _t0, 1)), isNull);
      // A new forecast moves tomorrow by three hours: the line comes.
      final was = await AdviceShiftStore.note(
          on('2027-04-11', _t0 + 180 * _min, 2));
      expect(was, DateTime.fromMillisecondsSinceEpoch(_t0, isUtc: true));
      expect(AdviceShiftStore.marksOf(stored), hasLength(2));
    });

    test('at most two days are kept, the newest first', () async {
      for (final d in ['2027-04-09', '2027-04-10', '2027-04-11']) {
        await AdviceShiftStore.note(on(d, _t0, 1));
      }
      expect([for (final m in AdviceShiftStore.marksOf(stored)) m.day],
          ['2027-04-11', '2027-04-10']);
    });

    test('a value of one mark (before) still reads', () async {
      stored = '{"d":"2027-04-10","a":"washer","s":$_t0,"f":1,"k":"k"}';
      final was = await AdviceShiftStore.note(
          on('2027-04-10', _t0 + 120 * _min, 2));
      expect(was, DateTime.fromMillisecondsSinceEpoch(_t0, isUtc: true));
    });
  });

  group('V12: a world pack that ends before now is no forecast', () {
    Map<String, dynamic> cell(DateTime first, int hours) => {
          'run': first.toIso8601String(),
          'first': first.toIso8601String(),
          'b': List.filled(hours, 100),
          'd': List.filled(hours, 50),
          't': List.filled(hours, 120),
        };
    final run = DateTime.utc(2026, 12, 20, 0);

    test('30 hours from a run 26 hours ago: refused', () {
      expect(
          () => cellStepsRun(cell(run, 30), 52, 5,
              nowUtc: run.add(const Duration(hours: 26))),
          throwsA(isA<WeatherUnavailable>()));
    });

    test('the same pack 10 hours after its run: used', () {
      final got = cellStepsRun(cell(run, 30), 52, 5,
          nowUtc: run.add(const Duration(hours: 10)));
      expect(got.steps, hasLength(30));
    });
  });
}
