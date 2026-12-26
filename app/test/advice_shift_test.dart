// wijziging (N8, kAdviceShiftLine): "Nieuw weerbericht: de start is nu
// 13:00 (was 09:40)" on Today, only when a new forecast moved today's
// start by an hour or more (core/advice_shift.dart).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/advice_shift.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/advice_shift_store.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/l10n/strings_en.dart';
import 'package:sunmoment/l10n/strings_nl.dart';
import 'package:sunmoment/ui/today/day_cards.dart';
import 'package:sunmoment/ui/today/today_model.dart';

const _hour = 3600 * 1000;
final _t0 = DateTime.utc(2027, 4, 10, 7, 40).millisecondsSinceEpoch;

AdviceMark _mark(
        {String day = '2027-04-10',
        String id = 'washer',
        int? start,
        int? fetched = 1,
        String inputs = 'k'}) =>
    AdviceMark(
        day: day,
        applianceId: id,
        startMs: start ?? _t0,
        fetchedMs: fetched,
        inputs: inputs);

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));

  group('nextAdviceMark', () {
    test('a new forecast that moves the start an hour or more: a move', () {
      final first = nextAdviceMark(null, _mark());
      final now = _mark(start: _t0 + 3 * _hour, fetched: 2);
      final next = nextAdviceMark(first, now);
      expect(next.wasMs, _t0);
      expect(next.shiftedFrom(now),
          DateTime.fromMillisecondsSinceEpoch(_t0, isUtc: true));
    });

    test('the move stays while the advice stays', () {
      final moved = nextAdviceMark(
          nextAdviceMark(null, _mark()), _mark(start: _t0 + 3 * _hour, fetched: 2));
      final again = _mark(start: _t0 + 3 * _hour, fetched: 3);
      final next = nextAdviceMark(moved, again);
      expect(next.shiftedFrom(again), isNotNull);
    });

    test('less than an hour: no line', () {
      final first = nextAdviceMark(null, _mark());
      final now = _mark(start: _t0 + _hour - 60000, fetched: 2);
      expect(nextAdviceMark(first, now).shiftedFrom(now), isNull);
    });

    test('the same forecast: no reason the app can name, no line', () {
      final first = nextAdviceMark(null, _mark());
      final now = _mark(start: _t0 + 3 * _hour, fetched: 1);
      expect(nextAdviceMark(first, now).shiftedFrom(now), isNull);
    });

    test('no fetch time: no line', () {
      final first = nextAdviceMark(null, _mark(fetched: null));
      final now = _mark(start: _t0 + 3 * _hour, fetched: null);
      expect(nextAdviceMark(first, now).shiftedFrom(now), isNull);
    });

    test('other settings, another appliance or another day: start afresh',
        () {
      final first = nextAdviceMark(null, _mark());
      for (final now in [
        _mark(start: _t0 + 3 * _hour, fetched: 2, inputs: 'other'),
        _mark(start: _t0 + 3 * _hour, fetched: 2, id: 'vaatwasser'),
        _mark(start: _t0 + 3 * _hour, fetched: 2, day: '2027-04-11'),
      ]) {
        final next = nextAdviceMark(first, now);
        expect(next.wasMs, isNull);
        expect(next.shiftedFrom(now), isNull);
      }
    });

    test('a later small change forgets the move', () {
      final moved = nextAdviceMark(
          nextAdviceMark(null, _mark()), _mark(start: _t0 + 3 * _hour, fetched: 2));
      final now = _mark(start: _t0 + 3 * _hour + 20 * 60000, fetched: 3);
      expect(nextAdviceMark(moved, now).shiftedFrom(now), isNull);
    });

    test('a mark for other settings never shows the old move', () {
      final moved = nextAdviceMark(
          nextAdviceMark(null, _mark()), _mark(start: _t0 + 3 * _hour, fetched: 2));
      expect(
          moved.shiftedFrom(
              _mark(start: _t0 + 3 * _hour, fetched: 2, inputs: 'x')),
          isNull);
    });

    test('JSON round trip; anything else reads as nothing', () {
      final m = AdviceMark(
          day: '2027-04-10',
          applianceId: 'washer',
          startMs: _t0,
          fetchedMs: 5,
          inputs: 'abc',
          wasMs: _t0 - _hour);
      final back = AdviceMark.fromJson(jsonDecode(jsonEncode(m.toJson())))!;
      expect(back.toJson(), m.toJson());
      expect(AdviceMark.fromJson('x'), isNull);
      expect(AdviceMark.fromJson({'d': 1}), isNull);
      expect(
          AdviceMark.fromJson(
              {'d': 'a', 'a': 'b', 's': 1, 'k': 'c', 'w': 'not a number'}),
          isNull);
    });
  });

  test('settingsPrint: the same settings give the same print', () {
    final a = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    final b = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    expect(settingsPrint(a.toJson()), settingsPrint(b.toJson()));
    b.panels = a.panels + 1;
    expect(b.toJson()['panels'], isNot(a.toJson()['panels']));
    expect(settingsPrint(a.toJson()), isNot(settingsPrint(b.toJson())));
  });

  test('after an app update a moved start is not blamed on the forecast', () {
    final json = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson();
    AdviceMark on(String inputs, int start, int fetched) => AdviceMark(
        day: '2027-04-10',
        applianceId: 'washer',
        startMs: start,
        fetchedMs: fetched,
        inputs: inputs);
    // As 1.0.34 kept it: the settings alone.
    final old = on(settingsPrint(json), _t0, 1);
    final build95 = adviceInputs(json, build: '95');
    final first = on(build95, _t0 + 3 * _hour, 2);
    expect(nextAdviceMark(old, first).shiftedFrom(first), isNull);
    // The next update as well; within one version the line still comes.
    final next = on(adviceInputs(json, build: '96'), _t0, 3);
    expect(nextAdviceMark(first, next).shiftedFrom(next), isNull);
    final moved = on(build95, _t0, 3);
    expect(nextAdviceMark(first, moved).shiftedFrom(moved), isNotNull);
  });

  group('shiftLead', () {
    final now = DateTime.utc(2027, 4, 10, 8);
    PlannedRun run(Appliance a, int hour) =>
        PlannedRun(appliance: a, startUtc: DateTime.utc(2027, 4, 10, hour));

    test('the head\'s appliance, while its start is to come', () {
      final runs = [run(Appliance.washer, 11), run(Appliance.dishwasher, 12)];
      expect(
          shiftLead(runs, settled: {}, nowUtc: now, actId: 'vaatwasser')
              ?.appliance
              .id,
          'vaatwasser');
      expect(
          shiftLead(runs,
              settled: {'vaatwasser'}, nowUtc: now, actId: 'vaatwasser'),
          isNull);
      expect(
          shiftLead(runs,
              settled: {}, nowUtc: DateTime.utc(2027, 4, 10, 13),
              actId: 'vaatwasser'),
          isNull);
    });

    test('without a head only one run still to start', () {
      final runs = [run(Appliance.washer, 11), run(Appliance.dishwasher, 12)];
      expect(shiftLead(runs, settled: {}, nowUtc: now), isNull);
      expect(
          shiftLead(runs, settled: {'wasmachine'}, nowUtc: now)?.appliance.id,
          'vaatwasser');
    });
  });

  group('AdviceShiftStore', () {
    String? stored;
    setUp(() {
      stored = null;
      AdviceShiftStore.read = () async => stored;
      AdviceShiftStore.write = (v) async => stored = v;
    });

    test('notes the advice and answers the move', () async {
      expect(await AdviceShiftStore.note(_mark()), isNull);
      expect(stored, isNotNull);
      final was = await AdviceShiftStore.note(
          _mark(start: _t0 + 3 * _hour, fetched: 2));
      expect(was, DateTime.fromMillisecondsSinceEpoch(_t0, isUtc: true));
    });

    test('a damaged value starts afresh', () async {
      stored = '{not json';
      expect(await AdviceShiftStore.note(_mark()), isNull);
      expect(AdviceShiftStore.marksOf(stored), hasLength(1));
    });

    test('a failing store never throws', () async {
      AdviceShiftStore.read = () async => throw StateError('x');
      expect(await AdviceShiftStore.note(_mark()), isNull);
    });

    test('about today only: left out of the backup with a reason', () {
      expect(phoneMoveLeftOut[AdviceShiftStore.key], isNotNull);
      expect(phoneMoveKeys.contains(AdviceShiftStore.key), isFalse);
    });
  });

  test('the flag is on', () {
    expect(kAdviceShiftLine, isTrue);
    expect(adviceShiftLineEnabled, isTrue);
  });

  test('every language names both times, without a placeholder left', () {
    for (final lang in AppLanguage.values) {
      final t = Strings.of(lang).adviesVerschoven('13:00', '09:40');
      expect(t, contains('13:00'), reason: lang.name);
      expect(t, contains('09:40'), reason: lang.name);
      expect(t.contains(r'$'), isFalse, reason: lang.name);
      expect(t.endsWith('.'), isFalse, reason: lang.name);
    }
  });

  group('DayHero line', () {
    tearDown(() => S = const StringsNl());

    DayData sunny() {
      const lat = 52.1, lon = 5.1;
      final day = DateTime.utc(2027, 4, 10);
      final steps = [
        for (var h = 0; h < 24; h++)
          WeatherStep(
              startUtc: day.add(Duration(hours: h)),
              duration: const Duration(hours: 1),
              ghi: h >= 7 && h <= 16 ? 750.0 : 0.0,
              dni: h >= 7 && h <= 16 ? 500.0 : 0.0,
              dhi: h >= 7 && h <= 16 ? 250.0 : 0.0,
              temperatureC: 12,
              windMs: 3),
      ];
      final roof = PvSystem(
          planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 6)]);
      final ac = acPowerSeries(roof, steps, lat, lon);
      return DayData(
        DateTime(2027, 4, 10),
        steps,
        ac,
        buildDayPlan(
          steps: steps,
          acKw: ac,
          appliances: const [Appliance.washer],
          someoneHome: true,
        ),
        null,
      );
    }

    Future<void> pump(WidgetTester t, {String? shift, double scale = 1}) =>
        t.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
                size: const Size(360, 800),
                textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: SingleChildScrollView(
                child: DayHero(
                  data: sunny(),
                  act: const HeroAct(
                    applianceId: 'wasmachine',
                    act: 'zet de timer op 4 uur',
                    after: 'Klaar rond 15:40.',
                  ),
                  shift: shift,
                ),
              ),
            ),
          ),
        ));

    testWidgets('one quiet line under the advice', (t) async {
      await pump(t, shift: S.adviesVerschoven('13:00', '09:40'));
      expect(find.byKey(const ValueKey('advies_verschoven')), findsOneWidget);
      expect(find.text('Nieuw weerbericht: de start is nu 13:00 (was 09:40)'),
          findsOneWidget);
      final act = t.getRect(find.byKey(const ValueKey('hero_act')));
      final line = t.getRect(find.byKey(const ValueKey('advies_verschoven')));
      expect(line.top, greaterThan(act.bottom));
    });

    testWidgets('nothing without a move', (t) async {
      await pump(t);
      expect(find.byKey(const ValueKey('advies_verschoven')), findsNothing);
    });

    testWidgets('large letters, English: no overflow', (t) async {
      S = const StringsEn();
      await pump(t, shift: S.adviesVerschoven('13:00', '09:40'), scale: 2);
      expect(find.byKey(const ValueKey('advies_verschoven')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });
}
