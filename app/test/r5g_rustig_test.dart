// Review 5, §5.1 (r5-g): "regel van één", Today calm. One queue for the
// interruptions (below the plan; only the timer question above it), one
// line under the plan, one context card, and the plan's first row within
// the first 720 dp. Kernflow round A, A4: the two daily cards below the
// week strip went into the one box (test/kernflow_a_vak_test.dart).
//
// The worst realistic case of the design review (panels, washer,
// dishwasher and dryer, a car, a home battery, the Netherlands, winter,
// the last days of the trial, a crash and the notification question) must
// stay at six cards or fewer plus the week strip.
//
// Rendered with Roboto from the Flutter SDK. A render to look at:
// --dart-define=R5G_SHOT=/some/dir writes r5g_worst_case.png there.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/feedback/crash_report.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/banners.dart';
import 'package:sunmoment/ui/today/day_cards.dart';
import 'package:sunmoment/ui/today/flex_card.dart';
import 'package:sunmoment/ui/today/plan_timeline.dart';
import 'package:sunmoment/ui/today/week_strip.dart';
import 'package:sunmoment/ui/top10_cards.dart';

const _shotDir = String.fromEnvironment('R5G_SHOT');

final _day = DateTime(2026, 11, 3);

/// The town's clock (Amsterdam, set in setUp) at [h]:[m] on [_day],
/// whatever the phone's zone (another zone only adds the "andere
/// tijdzone" banner, which the checks leave out).
Future<T> _at<T>(int h, int m, Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(_day.year, _day.month, _day.day, h, m))),
    body);

String _iso(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

void _prefs(Map<String, Object> data) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 14; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// The trial started [daysAgo] days before [_day], 09:00.
Map<String, Object> _trial(int daysAgo) => {
      'access_trial_start_utc': placeToUtc(
              DateTime(_day.year, _day.month, _day.day - daysAgo, 9))
          .toIso8601String(),
    };

/// A run on the sun yesterday: the week card has something to say.
Map<String, Object> _ranYesterday() => {
      'sun_log_v2': jsonEncode({
        'own': [
          '${_iso(DateTime(_day.year, _day.month, _day.day - 1))}|wasmachine'
        ],
        'starts': {},
        'kwh': 1.0,
      }),
    };

Settings _worst() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
    timerMaxAheadHours: 24,
    timersConfirmed: true,
    someoneHome: true,
    morningNotification: false,
    evPhases: 1,
    evKwh: 20,
    battery: BatteryKind.home,
    homeBatteryKwh: 10,
    openAsks: {Settings.askNotify});

Future<void> _fonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable)
          .parent.parent.parent.parent.parent.parent.path;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      if (!File(f).existsSync()) return;
      final bytes = File(f).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('Roboto', [
    '$dir/Roboto-Regular.ttf',
    '$dir/Roboto-Medium.ttf',
    '$dir/Roboto-Bold.ttf',
  ]);
  await load('MaterialIcons', ['$dir/MaterialIcons-Regular.otf']);
}

final _shot = GlobalKey();

Future<void> _today(WidgetTester t, Settings s,
    {List<double> clouds = const [1.0, 1.0, 1.0]}) async {
  // A phone: 412 × 2667 dp (tall, to see everything), text at 1.0.
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.625;
  addTearDown(t.view.reset);
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(RepaintBoundary(
    key: _shot,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light,
          palette: kPalette, fontFamily: 'Roboto'),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: TodayScreen(
        key: UniqueKey(),
        settings: s,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(_day.year, _day.month, _day.day),
            cloudFactorPerDay: clouds),
      ),
    ),
  ));
  await _settle(t);
}

/// The cards on screen that are not inside another card, with what they
/// are, for the failure message.
List<String> _cards(WidgetTester t) => [
      for (final e in find.byType(Card).evaluate())
        if (!_inside<Card>(e)) _name(e),
    ];

bool _inside<W extends Widget>(Element e) {
  var found = false;
  e.visitAncestorElements((a) {
    if (a.widget is W) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

/// The nearest ancestor (or the card itself) with a key, or of a known
/// type.
String _name(Element e) {
  String? name = e.widget.key?.toString();
  e.visitAncestorElements((a) {
    if (name != null) return false;
    final w = a.widget;
    if (w is WeekStrip ||
        w is DayHero ||
        w is FlexCard ||
        w is PaywallCard ||
        w is OneNoticeCard) {
      name = w.runtimeType.toString();
    } else if (w.key is ValueKey<String>) {
      name = w.key.toString();
    }
    return name == null;
  });
  return name ?? e.widget.runtimeType.toString();
}

Future<void> _writeShot(WidgetTester t, String name) async {
  if (_shotDir.isEmpty) return;
  await t.runAsync(() async {
    final boundary =
        _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_shotDir/$name.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    // Real letters (Roboto), not the test font's squares: the 720 dp is
    // about what a phone shows.
    await _fonts();
  });
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
  });

  testWidgets(
      'worst case: at most six cards plus the week strip, the plan above '
      '720 dp, one queue below the plan', (t) async {
    _prefs({
      // The trial's last day but one.
      ..._trial(Access.trialDays - 1),
      ..._ranYesterday(),
      crashDueKey: placeToUtc(DateTime(2026, 11, 2, 20)).toIso8601String(),
    });
    await _at(9, 0, () => _today(t, _worst()));
    final cards = _cards(t);
    // ignore: avoid_print
    print('r5-g worst case cards (${cards.length}): $cards');
    await _writeShot(t, 'r5g_worst_case');

    // The week strip is there, and not counted.
    expect(find.byType(WeekStrip), findsOneWidget);
    final strip = [
      for (final e in find.byType(Card).evaluate())
        if (!_inside<Card>(e) && _inside<WeekStrip>(e)) e
    ];
    expect(cards.length - strip.length, lessThanOrEqualTo(6),
        reason: '$cards');

    // The plan's first row within the first 720 dp at text size 1.0. A
    // machine on another clock than the town's (TZ=UTC) adds the banner
    // "andere tijdzone" above the tabs: that one is not counted.
    final firstRow = find.byType(PlanRow).first;
    final banner = find.byType(InfoBanner).evaluate().isEmpty
        ? 0.0
        : t.getRect(find.byType(InfoBanner)).height + 8;
    expect(t.getRect(firstRow).bottom - banner, lessThanOrEqualTo(720),
        reason: 'first row at ${t.getRect(firstRow)}, banner $banner');

    // One interruption: the crash comes before the notification question,
    // and it stands below the plan.
    expect(find.byKey(const ValueKey('crash_rapport')), findsOneWidget);
    expect(find.byKey(const ValueKey('vraag_melding')), findsNothing);
    expect(t.getRect(find.byKey(const ValueKey('crash_rapport'))).top,
        greaterThan(t.getRect(firstRow).bottom));

    // One context card: the car; the trial says it in the foot line.
    expect(find.byType(FlexCard), findsOneWidget);
    expect(find.byType(PaywallCard), findsNothing);

    // One line under the plan: no "past niet", no battery evening there.
    // R3-I: review 6, §6.6 (R3-B): with a sized battery that one line is
    // the battery line, instead of the kWh line.
    expect(find.byKey(const ValueKey('plan_kwh')), findsNothing);
    expect(find.byKey(const ValueKey('plan_batterij')), findsOneWidget);
    expect(find.byKey(const ValueKey('past_niet')), findsNothing);
    expect(find.byKey(const ValueKey('batterij_avond')), findsNothing);

    // Kernflow A4: no second row of cards; the one box is the only
    // place for a card of the day (pure rules: kernflow_a_vak_test.dart).
    expect(find.byType(OneNoticeCard), findsOneWidget);
  });
}
