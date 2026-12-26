import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/l10n/strings.dart';

import 'willekeurig_huis.dart';

/// Random homes on random days: the screen, the messages and the widget must
/// tell the same story. The seeds are fixed, so a failure comes back; the
/// message names the home ([randomSpec] of that seed).

const _names = {
  'wasmachine': 'Wasmachine',
  'vaatwasser': 'Vaatwasser',
  'wasdroger': 'Wasdroger',
};

final _clock = RegExp(r'(?<![\d,.])([01]?\d|2[0-4]):([0-5]\d)(?!\d)');
Set<int> _minutes(String s) => {
      for (final m in _clock.allMatches(clean(s)))
        int.parse(m[1]!) * 60 + int.parse(m[2]!)
    };

/// The rows under the plan: from here on a time is not a machine's.
final _after = RegExp('^(Meer details|Stroom en prijs|Auto|Boiler|'
    'Komende dagen|Je batterij|Ongeveer|Voor de veiligheid|Zon op|'
    'Ook goed|Je plan)');

/// A time that is no start or finish: from when a timer can be set, the
/// sunny window, the reminder.
final _other = RegExp(r'(vanaf|Zon|[Zz]onnig:?) \d\d:\d\d([–-]\d\d:\d\d)?');

/// The start and finish times [lines] give each of [names]; "Zet hem nu
/// aan" is [now].
Map<String, Set<int>> _times(List<String> lines, List<String> names, int now) {
  final out = <String, Set<int>>{};
  String? name;
  for (final l in lines.expand((e) => clean(e).split('\n'))) {
    final found = [for (final n in names) if (l.contains(n)) n];
    if (found.isNotEmpty) name = found.length == 1 ? found.single : null;
    if (_after.hasMatch(l)) name = null;
    if (name == null || l.contains('Herinner')) continue;
    (out[name] ??= {}).addAll(_minutes(l.replaceAll(_other, '')));
    if (l.contains(RegExp('[Zz]et hem nu aan'))) out[name]!.add(now);
  }
  return out;
}

String _sky(Iterable<String> texts) {
  for (final t in texts) {
    if (t.contains(RegExp('[Ww]einig zon'))) return 'weinig';
    if (t.contains(RegExp('[Ww]isselend'))) return 'wisselend';
    if (t.contains(RegExp('[Zz]onnig'))) return 'zonnig';
  }
  return '';
}

/// What no text may hold, in any language.
void _sound(String where, Iterable<String> texts) {
  for (final x in texts) {
    final t = clean(x);
    expect(
        RegExp(r'\bnull\b|NaN|Infinity|[{}]|Instance of|  |(?<!\.)\.\.(?!\.)|,,')
            .hasMatch(t),
        isFalse,
        reason: '$where: $t');
    final lines = t.split('\n');
    expect(lines.toSet().length, lines.length, reason: '$where twice: $t');
    for (final m in RegExp(r'(-?\d+)\s?%').allMatches(t)) {
      expect(int.parse(m[1]!), inInclusiveRange(0, 100), reason: '$where: $t');
    }
  }
}

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(1200, 12000);
  t.view.devicePixelRatio = 2.0;
  addTearDown(t.view.reset);
  addTearDown(() => useLanguage(AppLanguage.nl));
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  phone.install();
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('app.sunmoment/widget'), (_) async => null);
}

/// The phone of [c] at [at]: messages and widget made, the screen read.
Future<(Outcome, Seen)> _show(WidgetTester t, Spec c, DateTime at) async {
  final o = Outcome();
  await t.runAsync(() async {
    await prepare(c);
    await firstUse(c, at);
    await pipelineAt(c, at, o);
  });
  final errors = <String>[];
  final seen = await lookAt(t, c, at, errors: errors);
  expect(errors, isEmpty);
  return (o, seen);
}

/// A plain home on [day]: one price, no battery, a washing machine by hand.
Spec _home(String place, String day, Map<String, Object?> also) => {
      ...randomSpec(Random(1)),
      'place': place,
      'lang': 'nl',
      'day': day,
      'panels': true,
      'kwp': 4.0,
      'plugIn': false,
      'az': 180,
      'tilt': 35,
      'offGrid': false,
      'contract': 'single',
      'tariff': true,
      'expFactor': 1.0,
      'weekendCheap': false,
      'batt': 'none',
      'ev': false,
      'boiler': 'none',
      'heatKw': null,
      'limitW': null,
      'apps': ['wasmachine'],
      'own': <Object?>[],
      'timers': {
        for (final a in _names.keys)
          a: {'kind': 'none', 'ahead': 24, 'step': 60, 'min': null},
      },
      'timersOk': true,
      'unknown': <String>[],
      'attended': <String>[],
      'readyBy': <String, int>{},
      'home': true,
      'comes': null,
      'week': null,
      'quiet': null,
      'when': 'morning',
      'notifyMin': 450,
      'rhythm': 'every',
      'access': 'bought',
      'cloud': List.filled(11, 1.0),
      'ripple': 0.0,
      'temp': null,
      'atMin': 425,
      'priceShape': 'duck',
      ...also,
    };

void main() {
  testWidgets('random homes: screen, messages and widget agree', (t) async {
    _phone(t);
    for (var seed = 0; seed < 12; seed++) {
      final c = randomSpec(Random(seed));
      // Every fourth home in its own language, for the texts alone.
      if (seed % 4 != 3) c['lang'] = 'nl';
      final at = momentOf(c, c['atMin'] as int);
      final (o, seen) = await _show(t, c, at);
      final id = '#$seed ${c['place']} ${c['lang']}';
      _sound('$id today', seen.today);
      _sound('$id tomorrow', seen.tomorrow);
      for (final m in o.messages) {
        _sound('$id message ${m.id}', [m.title, m.body]);
        expect(m.at.isBefore(at), isFalse, reason: '$id message ${m.id}');
      }
      final w = {
        for (final e in o.widget.entries)
          if (e.value is String) e.key: e.value as String
      };
      _sound('$id widget', [
        for (final e in w.entries)
          if (e.key.contains(RegExp('_(title|line|extra|label|head|note)')))
            e.value
      ]);
      if (c['lang'] != 'nl' || c['access'] == 'over') continue;

      final apps = homeOf(c).toAppliances();
      final names = [for (final a in apps) S.applianceName(a.id)];
      void agree(String where, List<String> said, List<String> screen,
          DateTime moment,
          {bool steps = false}) {
        final f = placeFields(moment);
        final now = f.hour * 60 + f.minute;
        final a = _times(said, names, now), b = _times(screen, names, now);
        for (final e in a.entries) {
          final shown = b[e.key] ?? const <int>{};
          if (e.value.isEmpty || shown.isEmpty) continue;
          final app =
              apps.firstWhere((x) => S.applianceName(x.id) == e.key);
          // The widget gives the time of a timer set in the morning: one
          // step of the timer beside the screen at most.
          final slack = 5 +
              (steps && app.timerKind != TimerKind.none
                  ? app.timerStep.inMinutes
                  : 0);
          final near = e.value.any((x) => shown.any((y) => [
                0,
                app.programDuration.inMinutes
              ].any((d) {
                final gap = (x - y - d) % 1440;
                return gap <= slack || gap >= 1440 - slack;
              })));
          expect(near, isTrue,
              reason: '$id $where ${e.key} said ${e.value}, screen $shown\n'
                  '${said.join('\n')}');
        }
      }

      final hour = placeFields(at).hour;
      for (final (slot, screen, title) in [
        ('today', seen.today, 'zn_today_title_on_day'),
        ('tomorrow', seen.tomorrow, 'zn_tomorrow_title'),
      ]) {
        if (hour < 23) {
          agree('widget $slot', (w['zn_${slot}_line'] ?? '').split(' · '),
              screen, at,
              steps: true);
        }
        final word = _sky([w[title] ?? '']);
        final day = _sky(screen.where((x) =>
            x == 'Zonnige dag' || x == 'Wisselend' || x == 'Weinig zon'));
        if (word.isNotEmpty && day.isNotEmpty) {
          expect(word, day, reason: '$id widget $slot: ${w[title]}');
        }
      }
      for (final m in o.messages) {
        if (m.id > 2 || m.at.difference(at).inHours > 26) continue;
        final evening = m.id == 2 && !m.title.startsWith('Vannacht');
        final then = await lookAt(t, c, m.at, tomorrow: evening);
        agree('message ${m.id}', ['${m.title}\n${m.body}'],
            evening ? then.tomorrow : then.today, m.at);
      }
    }
  });

  testWidgets('a small balcony set on a cloudless day: the widget says sunny, '
      'as the screen', (t) async {
    _phone(t);
    final c = _home('Berlin', '2027-06-10', {'kwp': .4, 'plugIn': true});
    final (o, seen) = await _show(t, c, momentOf(c, 10 * 60));
    expect(seen.today, contains('Zonnige dag'));
    expect(o.widget['zn_today_title_on_day'], 'Vandaag zonnig');
    expect(o.widget['zn_today_icon'], 'sun');
  });

  testWidgets('the boiler card gives one setting on both tabs, whatever '
      "today's temperature", (t) async {
    _phone(t);
    String? boiler(List<String> l) =>
        l.where((x) => x.startsWith('Boiler:')).firstOrNull?.split('\n').first;
    final said = <String?>{};
    for (final temp in [2.0, 30.0]) {
      final c = _home('Aarhus', '2027-05-21', {
        'heatKw': 2.5,
        'boiler': 'heatPump',
        'temp': temp,
        'kwp': 2.5,
        'az': 270,
      });
      final (_, seen) = await _show(t, c, momentOf(c, 10 * 60));
      expect(boiler(seen.today), isNotNull);
      said
        ..add(boiler(seen.today))
        ..add(boiler(seen.tomorrow));
    }
    expect(said, hasLength(1));
  });

  testWidgets('a grey tomorrow: the car charges in the cheap hours, not '
      '"whenever it suits you"', (t) async {
    _phone(t);
    final c = _home('Bern', '2027-02-03', {
      'contract': 'tou',
      'tou': [
        [1380, 420]
      ],
      'ev': true,
      'evHome': 'daily',
      'evPhases': 1,
      'cloud': [.9, .9, .9, .1, .1, .1, .1, .1, .1, .1, .1],
    });
    final (_, seen) = await _show(t, c, momentOf(c, 19 * 60));
    for (final (i, tab) in [seen.today, seen.tomorrow].indexed) {
      final car = tab.where((x) => x.startsWith('Auto')).join('\n');
      expect(car, contains('23:00'), reason: 'tab $i: ${tab.join('\n')}');
      expect(car, isNot(contains('wanneer het je uitkomt')));
    }
  });

  testWidgets('the message on the price leaves out what runs on the battery '
      'tonight', (t) async {
    _phone(t);
    final c = _home('Berlin', '2027-03-10', {
      'contract': 'tou',
      'tou': [
        [1320, 360]
      ],
      'batt': 'home',
      'battKwh': 5.0,
      'quiet': [13, 15],
      'own': [
        {
          'n': 'Pomp',
          'w': 2200,
          'm': 240,
          'heavy': true,
          'kind': 'startIn',
          'ahead': 12,
          'away': true
        },
      ],
      'timers': {
        'wasmachine': {'kind': 'readyIn', 'ahead': 24, 'step': 120, 'min': 180},
        'vaatwasser': {'kind': 'none', 'ahead': 24, 'step': 60, 'min': null},
        'wasdroger': {'kind': 'none', 'ahead': 24, 'step': 60, 'min': null},
      },
    });
    final (o, _) = await _show(t, c, momentOf(c, c['atMin'] as int));
    final screen = (await lookAt(t, c, momentOf(c, 18 * 60))).today;
    final battery = {
      for (final x in screen)
        if (x.contains(': vanavond uit je batterij')) x.split(':').first
    };
    expect(battery, isNotEmpty, reason: screen.join('\n'));
    for (final m in o.messages.where((m) => m.id == 1)) {
      for (final n in battery) {
        expect('${m.title}\n${m.body}', isNot(contains(n)));
      }
    }
  });

  testWidgets('the trial is over, the heat pump takes the sun: not "little '
      'sun" under "sunny day"', (t) async {
    _phone(t);
    final c = _home('Gent', '2027-01-05',
        {'kwp': 1.0, 'heatKw': 2.5, 'temp': 2.0, 'access': 'over'});
    final (_, seen) = await _show(t, c, momentOf(c, 10 * 60));
    expect(seen.today, contains('Zonnige dag'));
    expect(seen.today.where((x) => x.startsWith('Je proef is voorbij')),
        ['Je proef is voorbij']);
  });

  testWidgets('a timer in steps of two hours on the price: message and row '
      'say the same', (t) async {
    _phone(t);
    final c = _home('Lyon', '2027-02-17', {
      'panels': false,
      'kwp': 0.0,
      'contract': 'tou',
      'tou': [
        [660, 900]
      ],
      'timers': {
        for (final a in _names.keys)
          a: {'kind': 'startIn', 'ahead': 12, 'step': 120, 'min': 60},
      },
      'notifyMin': 9 * 60,
    });
    final (o, _) = await _show(t, c, momentOf(c, 20));
    final m = o.messages.firstWhere((m) => m.id == 1);
    final row = (await lookAt(t, c, m.at)).today;
    expect(m.body.replaceAll('\u00A0', ' '), contains('zet de timer op 2 uur'));
    expect(row.map((x) => x.replaceAll('\u00A0', ' ')),
        contains('Wasmachine: zet de timer op 2 uur.'));
  });

  testWidgets('one price: tomorrow on the screen keeps the times the widget '
      'and the message have', (t) async {
    _phone(t);
    final c = _home('Tokyo', '2027-01-20', {
      'kwp': 16.0,
      'az': 225,
      'heatKw': 1.0,
      'apps': ['vaatwasser', 'wasdroger'],
      'tariff': false,
      'timers': {
        'wasmachine': {'kind': 'none', 'ahead': 24, 'step': 60, 'min': null},
        'vaatwasser': {'kind': 'endTime', 'ahead': 9, 'step': 30, 'min': 45},
        'wasdroger': {'kind': 'readyIn', 'ahead': 19, 'step': 60, 'min': 60},
      },
      'notifyMin': 10 * 60,
    });
    final (o, _) = await _show(t, c, momentOf(c, 21 * 60));
    final m = o.messages.firstWhere((m) => m.id == 1);
    expect(m.title, 'Wasdroger: zet hem nu aan');
    final screen = (await lookAt(t, c, m.at)).today;
    expect(screen, contains('Wasdroger: zet hem nu aan.'));
  });

  test('widget: never a start that has passed', () {
    // A timer in steps of three hours, set at 09:00, would start at 12:00.
    final now = placeDateUtc(2027, 7, 11, 13, 40);
    final a = Appliance.dishwasher.copyWith(
        timerKind: TimerKind.startIn, timerStep: const Duration(hours: 3));
    final start = placeDateUtc(2027, 7, 11, 13, 50);
    final run = PlannedRun(appliance: a, startUtc: start, room: (
      fromUtc: placeDateUtc(2027, 7, 11, 10),
      untilUtc: start,
      notBeforeUtc: null
    ));
    final day = widgetDay(
        DayPlan(
            verdict: DayVerdict.zonnig,
            windowStartUtc: placeDateUtc(2027, 7, 11, 10),
            windowEndUtc: placeDateUtc(2027, 7, 11, 19),
            maxSurplusKw: 3,
            runs: [run]),
        DateTime(2027, 7, 11),
        nowUtc: now,
        anchorUtc: placeDateUtc(2027, 7, 11, 9))!;
    expect(day.line, isNot(contains('12:00')));
  });

  test('a timer in steps of three hours takes the cheaper side of the cheap '
      'hours', () {
    usePlaceZone('Europe/Amsterdam');
    // Cheap from 12:00 to 16:00; at 09:07 the timer gives 12:07 or 15:07.
    final now = placeDateUtc(2027, 3, 10, 9, 7);
    final s = homeOf(_home('Utrecht', '2027-03-10', {
      'panels': false,
      'kwp': 0.0,
      'contract': 'tou',
      'tou': [
        [720, 960]
      ],
      'apps': ['wasmachine', 'vaatwasser'],
      'timers': {
        for (final a in _names.keys)
          a: {'kind': 'startIn', 'ahead': 9, 'step': 180, 'min': 120},
      },
    }));
    final t = planTariffDay(s.tariffSchedule!, DateTime(2027, 3, 10),
        nowUtc: now,
        appliances: s.toAppliances(),
        someoneHome: true,
        timers: false);
    final apps = {for (final a in s.toAppliances()) a.id: a};
    var seen = 0;
    for (final CheapRun r in t.runs) {
      for (final id in r.applianceIds) {
        final v = runView(LateRun(r.runOf(apps[id]!), over: false), now);
        final end = placeFields(v.shownStartUtc.add(const Duration(hours: 2)));
        expect(end.hour * 60 + end.minute, lessThanOrEqualTo(16 * 60),
            reason: '$id planned ${placeFields(r.startUtc)}');
        seen++;
      }
    }
    expect(seen, 2);
  });

  test('a machine outside the sunny window counts the clouds as the ones in '
      'it', () async {
    var seen = 0;
    for (var seed = 0; seed < 120; seed++) {
      final c = {
        ...randomSpec(Random(seed)),
        'panels': true,
        'kwp': 1.6,
        'plugIn': false,
        'offGrid': false,
        'contract': 'single',
        'batt': 'none',
        'heatKw': null,
        'apps': _names.keys.toList(),
        'home': true,
        'week': null,
        'ripple': 0.0,
        'cloud': List.filled(11, .6),
      };
      final s = homeOf(c);
      usePlaceZone(s.tzName);
      final now = momentOf(c, 7 * 60);
      final byDay = groupByLocalDay(await SpecWeather(c)
          .forecast(latitude: s.lat, longitude: s.lon));
      withClock(Clock.fixed(now), () {
        final p = placeNow();
        final plan =
            planDay(s, byDay, DateTime(p.year, p.month, p.day)).plan;
        final gain = plan.gain;
        if (gain == null) return;
        for (final r in plan.greyRuns) {
          seen++;
          expect(plan.greyShares[r.appliance.id],
              lessThanOrEqualTo(
                  countedSunShare(gain, r.appliance, r.startUtc, const []) +
                      1e-9),
              reason: '#$seed ${r.appliance.id}');
        }
      });
    }
    expect(seen, greaterThan(4));
  });
}
