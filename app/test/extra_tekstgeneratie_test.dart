// SM-035: the sentence builders in every language, with many inputs.
// The run sentence (core/day_sentence.dart), the weather line
// (core/explanation.dart), the grey day's head (core/headline.dart) and
// the "Waarom?" sheets built on core/why.dart (ui/why_text.dart), each
// for sunny and grey days, with and without panels, with a battery, on
// hourly and fixed prices, for the built-in and an own appliance.
//
// Every produced string is checked for the slips a template leaves
// behind: an empty text, a "$" placeholder or "${", "null", "NaN" or
// "Infinity", two spaces in a row, a space before "." or ",", and in
// French an ordinary space before ":", ";", "?" or "!" (French wants a
// no-break space there, U+00A0 or U+202F).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_tekstgeneratie_test.dart
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler/common.dart' show outlookWindow;
import 'package:sunmoment/background/scheduler/message_policy.dart'
    show greyMorningBody;
import 'package:sunmoment/background/scheduler/widget_texts.dart'
    show widgetLowSunLine;
import 'package:sunmoment/core/battery.dart' show BatteryHouse;
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/core/explanation.dart';
import 'package:sunmoment/core/headline.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/core/why.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/why_sheet.dart';
import 'package:sunmoment/ui/why_text.dart';

const _ams = 'Europe/Amsterdam';

/// One way of writing: a language, or a regional variant of it.
class _Variant {
  final String label;
  final AppLanguage language;
  final Strings? strings;
  const _Variant(this.label, this.language, [this.strings]);

  bool get french => language == AppLanguage.fr;

  void use() {
    useLanguage(language);
    if (strings != null) S = strings!;
  }
}

final _variants = [
  for (final l in AppLanguage.values) _Variant(l.name, l),
  _Variant('de-CH', AppLanguage.de, Strings.of(AppLanguage.de, swiss: true)),
  _Variant('de-AT', AppLanguage.de, Strings.of(AppLanguage.de, austrian: true)),
  _Variant('fr-CH', AppLanguage.fr, Strings.of(AppLanguage.fr, swiss: true)),
  _Variant('es-MX', AppLanguage.es, Strings.of(AppLanguage.es, mexican: true)),
];

final _placeholder = RegExp(r'\$[A-Za-z_{]');
final _word = RegExp(r'\b(null|NaN|Infinity)\b');
final _doubleSpace = RegExp(r'[ \u00A0\u202F]{2,}');
final _spaceBeforeStop = RegExp(r'[ \u00A0\u202F][.,]');
final _frenchOrdinary = RegExp(r' [:;?!]');
// Beyond the list asked for: ".." (not an ellipsis), ",,", "::", a French
// sign glued to its word, and a space at either end.
final _doubledStop = RegExp(r'(?<!\.)\.\.(?!\.)|,,|::');
final _frenchGlued = RegExp(
  r"[A-Za-zÀ-ÿ’»)0-9][;!?](?=\s|$)|[A-Za-zÀ-ÿ’»)0-9]:(?=\s)",
);
final _edgeSpace = RegExp(r'^[ \u00A0\u202F]|[ \u00A0\u202F]$');

/// The slips in [text], each with [where].
List<String> _slips(String text, String where, {required bool french}) {
  final out = <String>[];
  void bad(String what) => out.add('$where: $what in «$text»');
  if (text.trim().isEmpty) bad('empty');
  if (_placeholder.hasMatch(text)) bad('placeholder');
  if (_word.hasMatch(text)) bad('null/NaN/Infinity');
  if (_edgeSpace.hasMatch(text)) bad('space at the start or end');
  // A line break with spaces around it is layout, not a slip; check
  // each line on its own.
  for (final line in text.split('\n')) {
    if (_doubleSpace.hasMatch(line)) bad('two spaces');
    if (_spaceBeforeStop.hasMatch(line)) bad('space before . or ,');
    if (_doubledStop.hasMatch(line)) bad('doubled punctuation');
    if (french && _frenchGlued.hasMatch(line)) {
      bad('no space before ; ? ! or a colon');
    }
    if (french && _frenchOrdinary.hasMatch(line)) {
      bad('ordinary space before : ; ? !');
    }
  }
  return out;
}

/// Collects the texts of one test and checks them at the end.
class _Texts {
  final _Variant v;
  final slips = <String>[];
  var count = 0;
  _Texts(this.v);

  void add(String? text, String where) {
    if (text == null) return;
    count++;
    slips.addAll(_slips(text, '${v.label} $where', french: v.french));
  }

  void why(Why? w, String where) {
    if (w == null) return;
    add(w.title, '$where title');
    for (final (i, l) in w.lines.indexed) {
      add(l.text, '$where line $i');
    }
    for (final (i, u) in w.uncertain.indexed) {
      add(u, '$where uncertain $i');
    }
    for (final (i, s) in w.sources.indexed) {
      add(s, '$where source $i');
    }
  }

  void expectClean() {
    expect(count, greaterThan(0), reason: 'no texts were made');
    expect(slips, isEmpty, reason: slips.take(40).join('\n'));
  }
}

// --- skies and plans ------------------------------------------------------

/// A day of hourly steps for [day]: a sine of the light scaled by [k],
/// with [wobble] making the clouds come and go.
List<WeatherStep> _sky(
  DateTime day,
  double k, {
  double temp = 18,
  bool wobble = false,
}) {
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  return [
    for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1)))
      () {
        final h = placeFields(t).hour + 0.5;
        final x = (h - 5) / 16;
        var g = x <= 0 || x >= 1 ? 0.0 : 900 * k * sin(pi * x);
        if (wobble && placeFields(t).hour.isOdd) g *= 0.3;
        return WeatherStep(
          startUtc: t,
          duration: const Duration(hours: 1),
          ghi: g,
          dni: g * 0.8,
          dhi: g * 0.2,
          temperatureC: temp,
          windMs: 2,
        );
      }(),
  ];
}

class _Scenario {
  final String label;
  final DateTime day;
  final double k;
  final Settings Function() settings;
  final bool wobble;
  final double temp;
  const _Scenario(
    this.label,
    this.day,
    this.k,
    this.settings, {
    this.wobble = false,
    this.temp = 18,
  });
}

Settings _base() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
  ..panels = 12
  ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'};

const _own = CustomAppliance(
  id: 'eigen_1',
  name: 'Bread maker',
  watt: 600,
  minutes: 120,
  timerKind: TimerKind.readyIn,
  mayRunAway: true,
);

final _scenarios = [
  _Scenario('June clear', DateTime(2027, 6, 21), 1, _base),
  _Scenario('June mixed', DateTime(2027, 6, 21), 0.6, _base, wobble: true),
  _Scenario('June grey', DateTime(2027, 6, 21), 0.1, _base),
  _Scenario('June hot', DateTime(2027, 6, 21), 1, _base, temp: 36),
  _Scenario('March clear', DateTime(2027, 3, 28), 1, _base),
  _Scenario('December clear', DateTime(2027, 12, 21), 1, _base),
  _Scenario('December grey', DateTime(2027, 12, 21), 0.05, _base),
  _Scenario(
    'battery, June clear',
    DateTime(2027, 6, 21),
    1,
    () => _base()
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 10
      ..homeBatteryKw = 5,
  ),
  _Scenario(
    'small battery, March mixed',
    DateTime(2027, 3, 28),
    0.5,
    () => _base()
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 0.5
      ..homeBatteryKw = 0.3,
    wobble: true,
  ),
  _Scenario(
    'big battery, October grey',
    DateTime(2027, 10, 31),
    0.2,
    () => _base()
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 100
      ..homeBatteryKw = 10,
  ),
  _Scenario(
    'start timers',
    DateTime(2027, 6, 21),
    1,
    () => _base()
      ..washerTimerKind = TimerKind.startIn
      ..dishwasherTimerKind = TimerKind.startIn
      ..dryerTimerKind = TimerKind.startIn,
  ),
  _Scenario(
    'end times',
    DateTime(2027, 6, 21),
    1,
    () => _base()
      ..washerTimerKind = TimerKind.endTime
      ..dishwasherTimerKind = TimerKind.endTime
      ..dryerTimerKind = TimerKind.endTime,
  ),
  _Scenario(
    'no timers, nobody home',
    DateTime(2027, 6, 21),
    1,
    () => _base()
      ..washerTimerKind = TimerKind.none
      ..dishwasherTimerKind = TimerKind.none
      ..dryerTimerKind = TimerKind.none
      ..someoneHome = false
      ..homecomingHour = 15,
  ),
  _Scenario(
    'dryer only',
    DateTime(2027, 6, 21),
    0.7,
    () => _base()..applianceIds = {'wasdroger'},
  ),
  _Scenario(
    'own appliance',
    DateTime(2027, 6, 21),
    1,
    () => _base()
      ..applianceIds = {'vaatwasser'}
      ..customAppliances = [_own],
  ),
  _Scenario(
    'few panels',
    DateTime(2027, 4, 15),
    0.8,
    () => _base()..panels = 2,
  ),
  _Scenario('clock change', DateTime(2027, 10, 31), 1, _base),
];

/// The scenarios' plans and skies, made once on the town's clock.
final _plans = <String, (DayPlan, List<WeatherStep>, Settings)>{};

(DayPlan, List<WeatherStep>, Settings) _planOf(_Scenario sc) =>
    _plans.putIfAbsent(sc.label, () {
      final s = sc.settings();
      useApplianceNames({for (final c in s.customAppliances) c.id: c.name});
      final steps = _sky(sc.day, sc.k, temp: sc.temp, wobble: sc.wobble);
      final plan = withClock(
        Clock.fixed(placeDateUtc(sc.day.year, sc.day.month, sc.day.day, 6)),
        () => planDays(s, {sc.day: steps}, sc.day).first.plan,
      );
      return (plan, steps, s);
    });

// --- the week for the grey head --------------------------------------------

DayOutlook _outlook(int i, DayVerdict v, double kwh, DateTime base) {
  final d = DateTime(base.year, base.month, base.day + i);
  final usable = v != DayVerdict.weinigZon || kwh > 0;
  return DayOutlook(
    day: d,
    index: i,
    hasForecast: true,
    verdict: v,
    blockKwh: kwh,
    washKwh: kwh,
    fromUtc: usable ? placeToUtc(DateTime(d.year, d.month, d.day, 11)) : null,
    toUtc: usable ? placeToUtc(DateTime(d.year, d.month, d.day, 13)) : null,
  );
}

List<(WeekOutlook, DateTime)> _weeks() {
  const vs = [DayVerdict.weinigZon, DayVerdict.wisselend, DayVerdict.zonnig];
  return [
    for (var n = 0; n < 14; n++)
      () {
        final base = DateTime(2026, 11, 2 + n);
        final days = [
          for (var i = 0; i < 7; i++)
            () {
              final v = i == 0 ? DayVerdict.weinigZon : vs[(n * 7 + i * 3) % 3];
              final kwh = switch (v) {
                DayVerdict.weinigZon => (n + i) % 4 == 0 ? 0.8 : 0.0,
                DayVerdict.wisselend => 1.5 + ((n + i) % 3) * 0.4,
                _ => 3.0 + (n % 2),
              };
              return _outlook(i, v, kwh, base);
            }(),
        ];
        return (
          WeekOutlook(days: days, floorKwh: 1),
          placeToUtc(base.add(const Duration(hours: 7))),
        );
      }(),
    // Nothing better all week.
    () {
      final base = DateTime(2026, 12, 7);
      return (
        WeekOutlook(
          days: [
            for (var i = 0; i < 7; i++)
              _outlook(i, DayVerdict.weinigZon, 0, base),
          ],
          floorKwh: 1,
        ),
        placeToUtc(base.add(const Duration(hours: 7))),
      );
    }(),
  ];
}

// --- prices -----------------------------------------------------------------

DayPrices _prices(List<double> means, DateTime d) => DayPrices(
  zone: 'NL',
  day:
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}',
  startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
  step: const Duration(minutes: 15),
  prices: [for (final m in means) ...List.filled(4, m)],
);

final _priceDay = DateTime(2026, 11, 3);

/// Hourly price shapes (EUR per MWh): cheap nights, a negative noon, flat.
final _priceShapes = <String, List<double>>{
  'night': [
    for (var h = 0; h < 24; h++)
      h < 6 ? 60.0 : (h >= 17 && h < 21 ? 200 : 100 + h.toDouble()),
  ],
  'negative noon': [
    for (var h = 0; h < 24; h++) h >= 11 && h < 15 ? -20.0 : 120.0,
  ],
  'flat': List.filled(24, 100.0),
  'dear': [for (var h = 0; h < 24; h++) 300.0 + h * 7],
};

const _tou = TariffSchedule(
  blocks: [HourBlock(23 * 60, 7 * 60)],
  ownPrices: {Band.peak: 0.30, Band.offPeak: 0.20},
);
const _touNoPrices = TariffSchedule(blocks: [HourBlock(23 * 60, 7 * 60)]);

const _currencies = [
  'EUR',
  'DKK',
  'SEK',
  'NOK',
  'PLN',
  'CZK',
  'HUF',
  'CHF',
  'GBP',
  'RON',
  'TRY',
  'ILS',
  'JPY',
  'AUD',
  'MXN',
  'BRL',
  'USD',
];

void main() {
  setUp(() {
    usePlaceZone(_ams);
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    useLanguage(AppLanguage.nl);
    useApplianceNames(const {});
    usePlaceZone(null);
  });

  test('every language is covered', () {
    expect(AppLanguage.values.length, 23);
    expect(_variants.length, 27);
  });

  test('the checker itself finds the slips', () {
    List<String> s(String t, {bool fr = false}) => _slips(t, 'x', french: fr);
    expect(s('Klaar rond 11:40.'), isEmpty);
    expect(s(''), isNotEmpty);
    expect(s(r'Klaar rond $tijd.'), isNotEmpty);
    expect(s(r'Klaar ${t}'), isNotEmpty);
    expect(s('Klaar  rond'), isNotEmpty);
    expect(s('Klaar rond .'), isNotEmpty);
    expect(s('Klaar , rond'), isNotEmpty);
    expect(s('Klaar null'), isNotEmpty);
    expect(s('NaN kWh'), isNotEmpty);
    expect(s('Infinity kWh'), isNotEmpty);
    expect(s('Prêt ?', fr: true), isNotEmpty);
    expect(s('Prêt\u00A0?', fr: true), isEmpty);
    expect(s('Prêt\u202F!', fr: true), isEmpty);
    expect(s('Ready ?'), isEmpty);
    expect(s('Prêt?', fr: true), isNotEmpty);
    expect(s('0,25 kr.. Dat'), isNotEmpty);
    expect(s('Wacht…'), isEmpty);
    expect(s('Wacht...'), isEmpty);
    expect(s(' Klaar'), isNotEmpty);
    // A dollar amount is not a placeholder.
    expect(s(r'$0.12 per kWh'), isEmpty);
  });

  for (final v in _variants) {
    group(v.label, () {
      setUp(v.use);

      // ---------------------------------------------------- day_sentence
      test('day sentence: every run, every moment, every scenario', () {
        final t = _Texts(v);
        for (final sc in _scenarios) {
          final (plan, _, _) = _planOf(sc);
          v.use();
          if (plan.windowStartUtc != null && plan.windowEndUtc != null) {
            t.add(sunReason(plan), '${sc.label} sunReason');
          }
          for (final hour in [5, 7, 9, 12, 15, 19, 23]) {
            final now = placeToUtc(
              DateTime(sc.day.year, sc.day.month, sc.day.day, hour),
            );
            for (final view in runViews(plan, now)) {
              for (final unknown in [false, true]) {
                final s = runSentence(view, unknownTimer: unknown);
                final at =
                    '${sc.label} ${view.applianceId} $hour:00 '
                    'unknown $unknown';
                t.add(s.head, '$at head');
                t.add(s.line(), '$at line');
                t.add(s.line(S.regelNaWas), '$at line+extra');
                if (s.after.isNotEmpty) t.add(s.after, '$at after');
                t.add(s.act, '$at act');
              }
            }
          }
        }
        t.add(greyGenericLine(offGrid: false), 'greyGeneric');
        t.add(greyGenericLine(offGrid: true), 'greyGeneric offGrid');
        t.expectClean();
      });

      test('day sentence: an end time around the clock change', () {
        final t = _Texts(v);
        // 31 October 2027: the clocks go back at 03:00.
        final i = TimerInstruction(
          kind: TimerKind.endTime,
          atUtc: placeToUtc(DateTime(2027, 10, 31, 12, 30)),
          clockShift: const Duration(hours: 1),
        );
        t.add(endTimeClock(i), 'endTimeClock');
        t.add(S.eindtijd(endTimeClock(i)), 'eindtijd');
        t.expectClean();
      });

      // ----------------------------------------------------- explanation
      test('explanation: every kind, percentage and day', () {
        final t = _Texts(v);
        for (final kind in ExplanationKind.values) {
          for (final pct in [0, 1, 4, 5, 12, 33, 99, 100]) {
            for (final isToday in [true, false]) {
              for (final balkon in [false, true]) {
                t.add(
                  S.uitleg(kind, pct, isToday: isToday, balkon: balkon),
                  '$kind $pct% today $isToday balkon $balkon',
                );
              }
            }
          }
        }
        t.expectClean();
      });

      test('explanation: from the scenarios\' skies', () {
        final t = _Texts(v);
        for (final sc in _scenarios) {
          final (plan, steps, s) = _planOf(sc);
          v.use();
          final e = dayExplanation(
            steps: steps,
            latitude: s.lat,
            longitude: s.lon,
          );
          if (e == null) continue;
          for (final snow in [false, true]) {
            final kind = explanationForPlan(
              e.kind,
              plan,
              snow: snow,
              noonElevationDeg: e.noonElevationDeg,
            );
            if (kind == null) continue;
            for (final isToday in [true, false]) {
              t.add(
                S.uitleg(kind, e.pct, isToday: isToday),
                '${sc.label} $kind snow $snow today $isToday',
              );
            }
          }
        }
        // At least the plain kinds, should no sky give a line.
        t.add(
          S.uitleg(ExplanationKind.heavyClouds, 0, isToday: true),
          'heavyClouds',
        );
        t.expectClean();
      });

      // -------------------------------------------------------- headline
      test('headline: the grey head in the message and the widget', () {
        final t = _Texts(v);
        for (final (wi, (week, nowUtc)) in _weeks().indexed) {
          for (final tooLittle in [false, true]) {
            for (final index in [0, 1, 2]) {
              final h = greyHeadline(week, index, nowUtc, tooLittle: tooLittle);
              final at = 'week $wi day $index tooLittle $tooLittle ${h.kind}';
              for (final laundry in [true, false]) {
                t.add(
                  greyMorningBody(
                    week,
                    index,
                    nowUtc,
                    tooLittle: tooLittle,
                    laundry: laundry,
                  ),
                  '$at message laundry $laundry',
                );
                t.add(
                  widgetLowSunLine(
                    week,
                    index,
                    nowUtc,
                    tooLittle: tooLittle,
                    laundry: laundry,
                  ),
                  '$at widget laundry $laundry',
                );
              }
              if (h.day case final d?) {
                for (final onzeker in [false, true]) {
                  for (final tomorrow in [false, true]) {
                    t.add(
                      S.bewaarVoor(
                        weekday: d.day.weekday,
                        isTomorrow: tomorrow,
                        venster: outlookWindow(d),
                        onzeker: onzeker,
                      ),
                      '$at bewaarVoor $onzeker $tomorrow',
                    );
                    t.add(
                      S.wachtVoor(
                        weekday: d.day.weekday,
                        isTomorrow: tomorrow,
                        venster: outlookWindow(d),
                        onzeker: onzeker,
                      ),
                      '$at wachtVoor $onzeker $tomorrow',
                    );
                  }
                }
                t.add(
                  S.besteKans(outlookWindow(d), isToday: false),
                  '$at besteKans tomorrow',
                );
              }
            }
          }
        }
        for (final wd in [for (var d = 1; d <= 7; d++) d]) {
          for (final onzeker in [false, true]) {
            t.add(S.widgetBewaarVoor(wd, onzeker: onzeker), 'widget $wd');
            t.add(S.widgetWachtVoor(wd, onzeker: onzeker), 'widget wacht $wd');
          }
        }
        t.add(S.teWeinigZon(isToday: true), 'teWeinigZon today');
        t.add(S.teWeinigZon(isToday: false), 'teWeinigZon tomorrow');
        t.add(S.teWeinigZonKort, 'teWeinigZonKort');
        t.expectClean();
      });

      // ------------------------------------------------- why (sun, plan)
      test('why: the sun run, the plan and the battery', () {
        final t = _Texts(v);
        for (final sc in _scenarios) {
          final (plan, steps, s) = _planOf(sc);
          v.use();
          for (final hour in [7, 12, 17]) {
            final now = placeToUtc(
              DateTime(sc.day.year, sc.day.month, sc.day.day, hour),
            );
            for (final view in runViews(plan, now)) {
              for (final typical in [false, true]) {
                t.why(
                  sunRunWhy(
                    plan: plan,
                    view: view,
                    settings: s,
                    nowUtc: now,
                    steps: steps,
                    forecastSince: '06:00',
                    typical: typical,
                  ),
                  '${sc.label} ${view.applianceId} $hour:00 '
                  'typical $typical sunRunWhy',
                );
              }
              final f = sunRunFacts(plan, view.applianceId);
              if (f != null) {
                t.add(whyKwh(f.savedShownKwh), '${sc.label} savedShown');
                t.add(S.approxKwh(whyKwh(f.sunKwh)), '${sc.label} sunKwh');
              }
            }
          }
          t.why(planSavingWhy(plan, s, day: sc.day), '${sc.label} planSaving');
          if (plan.battery case final b?) {
            t.why(batteryWhy(b), '${sc.label} batteryWhy');
            t.why(
              batteryWhy(b, heatingKw: 1.2, saving: 'x', plug: true),
              '${sc.label} batteryWhy plug',
            );
          }
        }
        t.add(batteryExplanation(), 'batteryExplanation');
        t.add(
          batteryExplanation(BatteryHouse.none, 0.8),
          'batteryExplanation plug',
        );
        t.expectClean();
      });

      // -------------------------------------------------- why (grey day)
      test('why: the grey day', () {
        final t = _Texts(v);
        final weeks = _weeks();
        for (final (wi, (week, nowUtc)) in weeks.indexed) {
          for (final verdict in [DayVerdict.weinigZon, DayVerdict.wisselend]) {
            final plan = DayPlan(
              verdict: verdict,
              windowStartUtc: null,
              windowEndUtc: null,
              maxSurplusKw: verdict == DayVerdict.wisselend ? 0.4 : 0.1,
              runs: const [],
            );
            for (final tab in [0, 1]) {
              for (final laundry in [true, false]) {
                for (final typical in [false, true]) {
                  t.why(
                    greyDayWhy(
                      plan: plan,
                      week: week,
                      tab: tab,
                      nowUtc: nowUtc,
                      steps: const [],
                      forecastSince: '06:00',
                      typical: typical,
                      laundry: laundry,
                    ),
                    'week $wi $verdict tab $tab laundry $laundry '
                    'typical $typical',
                  );
                }
              }
            }
          }
        }
        // The grey scenarios' own plans (too little sun, no panels' sun).
        for (final sc in _scenarios) {
          final (plan, steps, _) = _planOf(sc);
          v.use();
          if (plan.verdict == DayVerdict.zonnig) continue;
          final (week, nowUtc) = weeks.first;
          t.why(
            greyDayWhy(
              plan: plan,
              week: week,
              tab: 0,
              nowUtc: nowUtc,
              steps: steps,
            ),
            '${sc.label} greyDayWhy',
          );
        }
        t.expectClean();
      });

      // ------------------------------------------------------ why (price)
      test('why: the price run, hourly and on fixed hours', () {
        final t = _Texts(v);
        for (final panels in [true, false]) {
          final s = Settings(
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            hasPanels: panels,
          )..dynamicContract = true;
          for (final MapEntry(key: shape, value: means)
              in _priceShapes.entries) {
            final hours = rankHours(_prices(means, _priceDay));
            for (final a in [
              Appliance.washer,
              Appliance.dishwasher,
              Appliance.dryer,
            ]) {
              for (final h in [0, 2, 3, 12, 22]) {
                final start = placeToUtc(
                  DateTime(_priceDay.year, _priceDay.month, _priceDay.day, h),
                );
                for (final washerPlanned in [false, true]) {
                  t.why(
                    priceRunWhy(
                      settings: s,
                      appliance: a,
                      startUtc: start,
                      nowUtc: placeToUtc(
                        DateTime(
                          _priceDay.year,
                          _priceDay.month,
                          _priceDay.day,
                          0,
                          30,
                        ),
                      ),
                      isToday: h != 0,
                      hours: hours,
                      washerPlanned: washerPlanned,
                    ),
                    'panels $panels $shape ${a.id} $h:00 '
                    'washerPlanned $washerPlanned hourly',
                  );
                }
              }
            }
          }
          for (final schedule in [_tou, _touNoPrices]) {
            final sc = Settings(
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              hasPanels: panels,
              contract: Contract(
                kind: ContractKind.timeOfUse,
                blocks: schedule.blocks,
                prices: schedule.ownPrices,
              ),
            );
            for (final a in [Appliance.washer, Appliance.dishwasher]) {
              for (final h in [23, 1, 6, 12]) {
                final day = h == 23 ? 1 : 2;
                t.why(
                  priceRunWhy(
                    settings: sc,
                    appliance: a,
                    startUtc: placeToUtc(DateTime(2026, 12, day, h)),
                    nowUtc: placeToUtc(DateTime(2026, 12, 1, 18)),
                    isToday: day == 1,
                    schedule: schedule,
                  ),
                  'panels $panels tou ${schedule.ownPrices.isNotEmpty} '
                  '${a.id} $h:00',
                );
              }
            }
          }
        }
        t.expectClean();
      });

      test('why: the price run in Denmark, in kroner', () {
        usePlaceZone('Europe/Copenhagen');
        final t = _Texts(v);
        final plain = Settings(
          country: Country.dk,
          placeName: 'Aarhus',
          lat: 56.1,
          lon: 10.2,
        )..dynamicContract = true;
        final formula = Settings(
          country: Country.dk,
          placeName: 'Aarhus',
          lat: 56.1,
          lon: 10.2,
          allInFormula: const AllInFormula(
            taxPerKwh: 0.9,
            markupPerKwh: 0.1,
            vatPercent: 25,
            currency: 'DKK',
          ),
        )..dynamicContract = true;
        for (final dk in [plain, formula]) {
          for (final MapEntry(key: shape, value: means)
              in _priceShapes.entries) {
            final p = _prices(means, _priceDay);
            final hours = rankHours(
              DayPrices(
                zone: 'DK1',
                day: p.day,
                startUtc: p.startUtc,
                step: p.step,
                prices: p.prices,
              ),
            );
            for (final h in [2, 12, 22]) {
              t.why(
                priceRunWhy(
                  settings: dk,
                  appliance: Appliance.washer,
                  startUtc: placeToUtc(
                    DateTime(_priceDay.year, _priceDay.month, _priceDay.day, h),
                  ),
                  nowUtc: placeToUtc(
                    DateTime(_priceDay.year, _priceDay.month, _priceDay.day, 1),
                  ),
                  isToday: true,
                  hours: hours,
                ),
                'DK formula ${dk.allInFormula != null} $shape $h:00',
              );
            }
          }
        }
        t.expectClean();
      });

      test('why: the price sum in every currency, edge values too', () {
        final t = _Texts(v);
        const facts = [
          PriceRunFacts(kwh: 0.65, normal: 0.31, at: 0.12, saved: 0.12),
          PriceRunFacts(kwh: 1.2, normal: 0.25, at: 0.25, saved: 0),
          PriceRunFacts(kwh: 0.9, normal: 0.20, at: 0.35, saved: 0),
          PriceRunFacts(kwh: 0.004, normal: 0.3, at: 0.1, saved: 0.0008),
          PriceRunFacts(kwh: 2.5, normal: 0.40, at: -0.05, saved: 1.125),
          PriceRunFacts(kwh: 12, normal: 3.1, at: 0.7, saved: 28.8),
          PriceRunFacts(kwh: 0, normal: 0.3, at: 0.1, saved: 0),
        ];
        for (final iso in _currencies) {
          for (final (i, f) in facts.indexed) {
            t.add(priceSumLine(f, iso).text, '$iso fact $i line');
            if (f.saved > 0) t.add(priceSum(f, iso), '$iso fact $i sum');
            t.add(perKwhText(iso, f.at), '$iso fact $i perKwh');
            t.add(amountText(iso, f.saved), '$iso fact $i amount');
            t.add(
              kwhTimes(f.kwh, iso, f.normal, f.kwh * f.normal),
              '$iso fact $i kwhTimes',
            );
          }
        }
        t.expectClean();
      });
    });
  }
}
