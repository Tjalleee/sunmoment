// Cycle 3, group R (17 November 2026): engineering hygiene, angles
// 171–180 (internal notes). Nothing the
// user sees changed in this round; these tests pin what was tidied:
//
// 172/173  a number or a rule that the screen and the background both
//          use is written once, and both sides give the same answer;
// 175      no test without a body;
// 178      the stricter analyzer rules stay switched on;
// 179      no text in lib/l10n that nothing in the app shows;
// 180      every bundled asset is read by the app, every file in assets/
//          is bundled or belongs to the icon tool.
//
// The file scans (175, 178, 179, 180) read the sources from the working
// directory: run from app/, as every test here.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/scheduler/common.dart'
    show frozenExpectedKwh, planFor;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/record_day.dart';
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/l10n/strings.dart';

String _read(String path) => File(path).readAsStringSync();

/// Every Dart file under [dir].
List<File> _dartFiles(String dir) => [
      for (final f in Directory(dir).listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart')) f,
    ]..sort((a, b) => a.path.compareTo(b.path));

/// [code] without its `//` comments (a URL in a text has `://`: kept).
String _noComments(String code) =>
    code.replaceAll(RegExp(r'(?<!:)//[^\n]*'), '');

/// A log with [days] stored days before [today], each expecting [kwh].
YieldLog _logBefore(DateTime today, int days, double kwh) {
  final log = YieldLog();
  for (var i = 1; i <= days; i++) {
    log.expected[isoDay(DateTime(today.year, today.month, today.day - i))] =
        kwh;
  }
  return log;
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('172/173 the low-sun half year: one rule', () {
    test('October to March in the north, April to September in the south, '
        'never between the tropics', () {
      bool at(int month, double lat) =>
          lowSunHalfYear(DateTime(2027, month, 15, 12), lat);
      for (final m in [10, 11, 12, 1, 2, 3]) {
        expect(at(m, 52.1), isTrue, reason: 'north, month $m');
        expect(at(m, -33.9), isFalse, reason: 'south, month $m');
      }
      for (final m in [4, 5, 6, 7, 8, 9]) {
        expect(at(m, 52.1), isFalse, reason: 'north, month $m');
        expect(at(m, -33.9), isTrue, reason: 'south, month $m');
      }
      // The tropics: no such season, on either side and on the equator.
      for (var m = 1; m <= 12; m++) {
        for (final lat in [0.0, 1.3, -1.3, 23.4, -23.4]) {
          expect(at(m, lat), isFalse, reason: 'lat $lat, month $m');
        }
      }
      // The edge itself is outside the tropics.
      expect(kTropicLatitudeDeg, 23.44);
      expect(at(1, 23.44), isTrue);
      expect(at(7, -23.44), isTrue);
    });

    test('the winter slot of the Sunday message (background) opens exactly '
        'in that half year, the promise on the card (screen) uses it too',
        () {
      for (var month = 1; month <= 12; month++) {
        // The first Sunday of the month, 10:00: before the 19:00 slot.
        var day = DateTime(2027, month, 1, 10);
        while (day.weekday != DateTime.sunday) {
          day = DateTime(day.year, day.month, day.day + 1, 10);
        }
        for (final lat in [
          65.0, 52.1, 23.5, 23.4, 1.3, 0.0, -1.3, -23.4, -23.5, -33.9, -60.0
        ]) {
          expect(weeklySlotFor(day, latitude: lat) != null,
              lowSunHalfYear(day, lat),
              reason: 'month $month, lat $lat');
        }
      }
      // The card asks the same function; neither side keeps its own copy
      // of the months or of the tropics' edge.
      final card = _noComments(_read('lib/ui/today/ask_cards.dart'));
      final policy = _noComments(
          _read('lib/background/scheduler/message_policy.dart'));
      expect(card, contains('lowSunHalfYear(placeNow(), s.lat)'));
      expect(policy, contains('lowSunHalfYear(nowLocal, latitude)'));
      for (final code in [card, policy]) {
        expect(code, isNot(contains('23.5')));
        expect(code, isNot(contains('month >= 10')));
      }
    });
  });

  group('172/173 "no record on a dark day": one yardstick', () {
    test('a day is bright enough from 1.5 kWh per kW of the roof', () {
      expect(brightDayMinKwhPerKw, 1.5);
      expect(brightEnoughDay(6.0, 4.0), isTrue);
      expect(brightEnoughDay(5.99, 4.0), isFalse);
      expect(brightEnoughDay(0.61, 0.4), isTrue); // a balcony set
      expect(brightEnoughDay(100, 0), isFalse); // no roof
      expect(brightEnoughDay(100, -1), isFalse);
    });

    test('the line on Today and the record day flip at the same kWh', () {
      final today = DateTime(2027, 3, 1);
      const rated = 4.0;
      // 70 grey days on record: far enough back for the line, enough
      // days for the record.
      final log = _logBefore(today, 70, 1.0);
      for (final (kwh, bright) in [(5.99, false), (6.0, true), (9.0, true)]) {
        final line = sunBackSince(log, today,
            todayKwh: kwh, sunny: true, ratedKw: rated);
        final record = recordDay(log, today,
            todayKwh: kwh, sunny: true, ratedKw: rated);
        expect(line != null, bright, reason: 'line at $kwh kWh');
        expect(record != null, bright, reason: 'record at $kwh kWh');
      }
    });

    test('the morning message "De zon is terug" and the line on Today '
        'agree on clear days from Utrecht to the far north', () async {
      var dark = 0, bright = 0;
      for (final lat in [52.1, 58.0, 62.0, 64.0, 66.0]) {
        final s = Settings.fromJson(
            {'placeName': 'Test', 'lat': lat, 'lon': 5.1});
        final rated = s.toPvSystem().ratedAcKw;
        for (final target in [
          DateTime(2026, 12, 15),
          DateTime(2027, 1, 15),
          DateTime(2027, 2, 1),
          DateTime(2027, 2, 15),
          DateTime(2027, 3, 15),
          DateTime(2027, 5, 15),
        ]) {
          final steps = await FakeWeatherSource(
                  firstDayUtc:
                      DateTime.utc(target.year, target.month, target.day - 1),
                  cloudFactorPerDay: List.filled(4, 1.0))
              .forecast(latitude: s.lat, longitude: s.lon, days: 4);
          final byDay = groupByLocalDay(steps);
          final plan = planFor(s, byDay, target);
          final kwh = frozenExpectedKwh(s, byDay, target, YieldLog());
          if (plan == null || kwh == null) continue;
          // 70 days on record, each a third of this day: grey weeks.
          final log = _logBefore(target, 70, kwh / 3);
          final why = 'lat $lat ${isoDay(target)}: '
              '${kwh.toStringAsFixed(1)} kWh on '
              '${rated.toStringAsFixed(1)} kW, ${plan.verdict}';
          printOnFailure(why);
          // As the plan judges the day.
          final sunny = plan.verdict == DayVerdict.zonnig;
          expect(
              sunBackMessageDue(s, byDay, target, plan, log),
              sunBackSince(log, target,
                      todayKwh: kwh, sunny: sunny, ratedKw: rated) !=
                  null,
              reason: why);
          // And when the day is called sunny whatever it gives (the fake
          // sky never calls a day under the yardstick sunny by itself):
          // only the yardstick decides, for both.
          const calledSunny = DayPlan(
              verdict: DayVerdict.zonnig,
              windowStartUtc: null,
              windowEndUtc: null,
              maxSurplusKw: 1,
              runs: []);
          final message =
              sunBackMessageDue(s, byDay, target, calledSunny, log);
          final line = sunBackSince(log, target,
              todayKwh: kwh, sunny: true, ratedKw: rated);
          expect(message, brightEnoughDay(kwh, rated), reason: why);
          expect(line != null, brightEnoughDay(kwh, rated), reason: why);
          brightEnoughDay(kwh, rated) ? bright++ : dark++;
        }
      }
      // The days are on both sides of the yardstick.
      expect(dark, greaterThan(0));
      expect(bright, greaterThan(0));
    });

    test('nobody keeps the 1.5 as a number of its own', () {
      for (final path in [
        'lib/data/yield_log.dart',
        'lib/core/record_day.dart',
        'lib/background/scheduler/message_policy.dart',
      ]) {
        final code = _noComments(_read(path));
        expect(code, isNot(contains('1.5 *')), reason: path);
        expect(code, contains('brightEnoughDay('), reason: path);
      }
    });
  });

  group('172/173 the heat pump is named when the plan counted it', () {
    DayPlan plan(double heatingKw, DayVerdict verdict,
            {DateTime? window, double houseDeltaKw = 0}) =>
        DayPlan(
            verdict: verdict,
            windowStartUtc: window,
            windowEndUtc: window?.add(const Duration(hours: 3)),
            maxSurplusKw: 1,
            runs: const [],
            heatingKw: heatingKw,
            houseDeltaKw: houseDeltaKw);

    // update 4 (u4plan, #17): from just over 0.05 kW, so the line never
    // says "0,0 kW".
    test('from just over 0.05 kW, on a day with sun to take from', () {
      expect(kHeatPumpNoticeKw, 0.05);
      expect(plan(0.051, DayVerdict.zonnig).heatPumpNoticeable, isTrue);
      expect(plan(0.051, DayVerdict.wisselend).heatPumpNoticeable, isTrue);
      expect(plan(0.05, DayVerdict.zonnig).heatPumpNoticeable, isFalse);
      expect(plan(0.011, DayVerdict.zonnig).heatPumpNoticeable, isFalse);
      expect(plan(0, DayVerdict.zonnig).heatPumpNoticeable, isFalse);
      // A grey day: there was no sun to take.
      expect(plan(2, DayVerdict.weinigZon).heatPumpNoticeable, isFalse);
      // The user's own base load is not the heat pump.
      expect(
          plan(0.5, DayVerdict.zonnig, houseDeltaKw: 0.5).heatPumpNoticeable,
          isFalse);
    });

    test('"the heat pump took the sun" is that, without a window', () {
      final window = DateTime.utc(2027, 3, 1, 10);
      for (final kw in [0.0, 0.01, 0.011, 0.051, 2.0]) {
        for (final v in DayVerdict.values) {
          final without = plan(kw, v);
          expect(without.heatingTookTheSun, without.heatPumpNoticeable,
              reason: '$kw kW, $v');
          expect(plan(kw, v, window: window).heatingTookTheSun, isFalse);
        }
      }
      // The line in the day's card asks the plan, not its own number.
      final card = _noComments(_read('lib/ui/today/day_cards.dart'));
      expect(card, contains('plan.heatPumpNoticeable'));
      expect(card, isNot(contains('heatPumpKw > ')));
    });
  });

  group('172 one floor for a day worth comparing', () {
    test('0.35 kWh per kW of the roof, never under 0.5 kWh', () {
      expect(minComparableDayKwh(0.4), 0.5); // a balcony set
      expect(minComparableDayKwh(1.0), 0.5);
      expect(minComparableDayKwh(4.0), closeTo(1.4, 1e-12));
      expect(minComparableDayKwh(30.0), closeTo(10.5, 1e-12));
    });

    test('the watchdog and the learned factor count the same days', () {
      final today = DateTime(2027, 6, 20);
      const rated = 4.0; // the floor is 1.4 kWh
      final log = YieldLog();
      // Ten days: five just under the floor, five just over it.
      for (var i = 1; i <= 10; i++) {
        final key =
            isoDay(DateTime(today.year, today.month, today.day - i));
        final expected = i.isEven ? 1.39 : 1.41;
        log.expected[key] = expected;
        log.actual[key] = expected * 0.9;
      }
      final watchdog = watchdogStatus(log, today: today, ratedKw: rated);
      final learned = usableYieldDays(log, today: today, ratedKw: rated);
      expect(watchdog.samples, 5);
      expect(learned, hasLength(5));
    });

    test('the background run counts as held back after 36 hours, for the '
        'check list and for the problem named first', () {
      expect(backgroundRunStaleAfter, const Duration(hours: 36));
      final code = _noComments(_read('lib/feedback/diagnostics.dart'));
      // u2widget (low, dim 88): a fourth use, the run that never came.
      // N4 (vertrouwen, kNotificationChecklist): a fifth, the check list.
      // 25 December 2026: three of them now ask one function (freshAt).
      expect('backgroundRunStaleAfter'.allMatches(code), hasLength(3));
      expect('freshAt('.allMatches(code), hasLength(4));
      expect(code, isNot(contains('Duration(hours: 36);\n  final now')));
      expect('hours: 36'.allMatches(code), hasLength(1));
    });
  });

  group('175 tests say what they check', () {
    test('no test has an empty body', () {
      final empty = RegExp(
          r"(?:test|testWidgets)\(\s*'((?:[^'\\]|\\.)*)'[^{;]*\{\s*\}\s*"
          r'(?:,[^;]*)?\);');
      final found = <String>[];
      for (final f in _dartFiles('test')) {
        for (final m in empty.allMatches(f.readAsStringSync())) {
          found.add('${f.path}: ${m.group(1)}');
        }
      }
      expect(found, isEmpty);
    });
  });

  group('178 the stricter analyzer rules stay on', () {
    test('analysis_options.yaml: strict casts and the bug-catching lints',
        () {
      final options = _read('analysis_options.yaml');
      expect(options, contains(RegExp(r'\n    strict-casts: true\n')));
      for (final rule in [
        'unawaited_futures',
        'cancel_subscriptions',
        'no_adjacent_strings_in_list',
        'only_throw_errors',
        'throw_in_finally',
        'unnecessary_statements',
        'no_self_assignments',
        'literal_only_boolean_expressions',
        'invalid_case_patterns',
        'test_types_in_equals',
        'avoid_void_async',
        'always_declare_return_types',
        'prefer_void_to_null',
        'avoid_type_to_string',
        'no_runtimeType_toString',
      ]) {
        expect(options, contains('\n    $rule: true\n'), reason: rule);
      }
    });

    test('a rule is switched off for one line only with its reason', () {
      // "ignore_for_file" would hide a whole file from these rules.
      final rules = RegExp(r'unawaited_futures|cancel_subscriptions|'
          r'no_adjacent_strings_in_list|only_throw_errors');
      final found = <String>[];
      for (final f in _dartFiles('lib')) {
        final lines = f.readAsLinesSync();
        for (final (i, line) in lines.indexed) {
          if (!line.contains('ignore') || !rules.hasMatch(line)) continue;
          if (line.contains('ignore_for_file') ||
              i == 0 ||
              !lines[i - 1].trimLeft().startsWith('//')) {
            found.add('${f.path}:${i + 1}');
          }
        }
      }
      expect(found, isEmpty);
    });
  });

  group('179 no text that nothing shows', () {
    test('every member of Strings is used by the app or by another text',
        () {
      final source = _read('lib/l10n/strings.dart');
      final body = source.substring(source.indexOf('abstract class Strings'));
      final names = {
        for (final m in RegExp(
                r'^  (?!static|const|//|factory|return)[\w<>?, ()]+?'
                r'\b(?:get )?(\w+)\s*(?:;|\(|=>|\{)',
                multiLine: true)
            .allMatches(body))
          m.group(1)!,
      }..removeAll(const {'for', 'if', 'while', 'switch', 'null'});
      expect(names.length, greaterThan(1400));

      final app = StringBuffer();
      final languages = <String>[];
      for (final f in _dartFiles('lib')) {
        final name = f.uri.pathSegments.last;
        if (f.path.contains('lib/l10n/') && name.startsWith('strings')) {
          if (name != 'strings.dart') languages.add(f.readAsStringSync());
        } else {
          app.writeln(f.readAsStringSync());
        }
      }
      expect(languages, hasLength(AppLanguage.values.length));
      final used = {
        for (final m in RegExp(r'\.(\w+)\b').allMatches(app.toString()))
          m.group(1)!,
      };

      // Used inside the language files only, by a language that does not
      // define it itself (the base class does).
      const insideOnly = {'groupThousands'};
      final dead = <String>[];
      for (final n in names) {
        if (used.contains(n) || insideOnly.contains(n)) continue;
        final word = RegExp('\\b${RegExp.escape(n)}\\b');
        // More than its own declaration: another text builds on it.
        if (word.allMatches(source).length > 1) continue;
        if (languages.any((l) => word.allMatches(l).length > 1)) continue;
        dead.add(n);
      }
      expect(dead, isEmpty,
          reason: 'texts no screen, message or other text uses: remove '
              'them from strings.dart and the 23 languages, then run '
              'tool/l10n_arb.py --write');
    });

    test('the two texts removed in this round stay away', () {
      // "max. 800 W" and "±5,2 kWp" had no place on any screen any more;
      // `.maxWatt` and `.kwp` in the app are fields of other classes.
      final strings = Strings.of(AppLanguage.nl) as dynamic;
      // ignore: avoid_dynamic_calls
      expect(() => strings.maxWatt(800), throwsNoSuchMethodError);
      // ignore: avoid_dynamic_calls
      expect(() => strings.kwp('5,2'), throwsNoSuchMethodError);
      expect(_read('l10n_arb/app_nl.arb'), isNot(contains('"maxWatt"')));
      expect(_read('l10n_arb/app_nl.arb'), isNot(contains('"kwp"')));
    });
  });

  group('180 no asset that nothing reads', () {
    test('every bundled asset is read in lib, and every file in assets/ is '
        'bundled or drawn for the icon tool', () {
      final pubspec = _read('pubspec.yaml');
      final bundled = [
        for (final m in RegExp(r'^    - (assets/\S+)$', multiLine: true)
            .allMatches(pubspec))
          m.group(1)!,
      ];
      expect(bundled, isNotEmpty);
      final app = [for (final f in _dartFiles('lib')) f.readAsStringSync()]
          .join('\n');
      for (final a in bundled) {
        expect(File(a).existsSync(), isTrue, reason: '$a is missing');
        expect(app, contains(a.split('/').last),
            reason: '$a is bundled but nothing in lib reads it');
      }
      // The three icon images are no part of the app: the launcher-icon
      // tool reads them (flutter_launcher_icons in pubspec.yaml).
      final onDisk = [
        for (final f in Directory('assets').listSync(recursive: true))
          if (f is File) f.path.replaceAll(r'\', '/'),
      ];
      for (final path in onDisk) {
        expect(bundled.contains(path) || pubspec.contains('"$path"'), isTrue,
            reason: '$path is neither bundled nor used by the icon tool');
      }
    });
  });
}
