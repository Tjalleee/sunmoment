// Random homes and days, and what the app shows for them: the screen
// (Today and Tomorrow), the planned messages and the widget. A home is a map
// of plain values (a [Spec]), so a find can be printed and made smaller by
// hand. Used by groep_bx_tegenspraak_test.dart.
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/nudge_budget.dart' show NudgeRhythm;
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:timezone/timezone.dart' as tz;

import 'nep_meldingen.dart';

typedef Spec = Map<String, Object?>;

/// name: (country, cc, tz, lat, lon, currency, usual price, export)
const places = <String, (Country, String?, String?, double, double, String, double, double)>{
  'Utrecht': (Country.nl, null, null, 52.09, 5.12, 'EUR', .27, .05),
  'Gent': (Country.be, null, null, 51.05, 3.72, 'EUR', .33, .04),
  'Berlin': (Country.de, null, null, 52.52, 13.4, 'EUR', .34, .08),
  'Wien': (Country.at, null, null, 48.2, 16.37, 'EUR', .30, .06),
  'Bern': (Country.ch, null, null, 46.95, 7.45, 'CHF', .29, .08),
  'London': (Country.gb, null, null, 51.5, -.12, 'GBP', .25, .15),
  'Lyon': (Country.fr, null, null, 45.76, 4.84, 'EUR', .20, .04),
  'Aarhus': (Country.dk, null, null, 56.16, 10.2, 'DKK', 2.2, .5),
  'Madrid': (Country.world, 'ES', 'Europe/Madrid', 40.4, -3.7, 'EUR', .16, .05),
  'Tromsø': (Country.world, 'NO', 'Europe/Oslo', 69.65, 18.95, 'NOK', 1.3, .5),
  'Warszawa': (Country.world, 'PL', 'Europe/Warsaw', 52.23, 21.0, 'PLN', 1.1, .3),
  'Sydney': (Country.world, 'AU', 'Australia/Sydney', -33.87, 151.2, 'AUD', .33, .04),
  'Phoenix': (Country.world, 'US', 'America/Phoenix', 33.45, -112.07, 'USD', .15, .07),
  'Delhi': (Country.world, 'IN', 'Asia/Kolkata', 28.6, 77.2, 'INR', 8, 3),
  'Tokyo': (Country.world, 'JP', 'Asia/Tokyo', 35.68, 139.7, 'JPY', 31, 8),
  'Cape Town': (Country.world, 'ZA', 'Africa/Johannesburg', -33.93, 18.42, 'ZAR', 3.5, .9),
};

T _pick<T>(Random r, List<T> l) => l[r.nextInt(l.length)];

Spec randomSpec(Random r) {
  final place = _pick(r, places.keys.toList());
  final eu = places[place]!.$1 != Country.world ||
      place == 'Madrid' || place == 'Warszawa' || place == 'Tromsø';
  final offGrid = r.nextInt(12) == 0;
  final panels = offGrid || r.nextInt(6) != 0;
  final kwp = !panels ? 0.0 : _pick(r, [.4, .8, 1.6, 2.5, 4.0, 4.0, 6.0, 9.0, 16.0]);
  final apps = <String>[
    for (final a in ['wasmachine', 'vaatwasser', 'wasdroger'])
      if (r.nextInt(4) != 0) a
  ];
  final timers = <String, Object?>{};
  for (final a in ['wasmachine', 'vaatwasser', 'wasdroger']) {
    timers[a] = {
      'kind': _pick(r, ['startIn', 'readyIn', 'endTime', 'none', 'none']),
      'ahead': _pick(r, [3, 6, 8, 9, 12, 19, 24, 24]),
      'step': _pick(r, [30, 60, 60, 120, 180]),
      'min': _pick(r, [null, null, 45, 60, 90, 180, 240]),
    };
  }
  final dst = eu
      ? [DateTime(2027, 3, 27), DateTime(2027, 3, 28), DateTime(2027, 10, 30), DateTime(2027, 10, 31)]
      : [DateTime(2027, 4, 3), DateTime(2027, 4, 4), DateTime(2027, 10, 2), DateTime(2027, 10, 3)];
  final day = r.nextInt(12) == 0
      ? _pick(r, dst)
      : DateTime(2027, 1, 5 + r.nextInt(350));
  final contract = offGrid
      ? 'single'
      : _pick(r, ['single', 'single', 'unknown', 'tou', 'tou', 'dynamic', 'dynamic']);
  return {
    'place': place,
    'lang': r.nextInt(3) == 0 ? _pick(r, AppLanguage.values).name : 'nl',
    'day': '${day.year}-${'${day.month}'.padLeft(2, '0')}-${'${day.day}'.padLeft(2, '0')}',
    'panels': panels,
    'kwp': kwp,
    'plugIn': kwp > 0 && kwp <= .8 && r.nextInt(3) != 0,
    'az': _pick(r, [180, 180, 135, 225, 90, 270]),
    'tilt': _pick(r, [35, 35, 15, 60]),
    'offGrid': offGrid,
    'contract': contract,
    'tariff': r.nextInt(3) != 0,
    'expFactor': _pick(r, [1.0, 1.0, 1.0, 0.0, 1.3, 4.0]),
    'tou': _pick(r, [
      [[1380, 420]],
      [[1320, 360]],
      [[660, 900], [0, 360]],
      [[720, 960]],
      [[120, 420]],
      [[60, 240], [780, 900]],
    ]),
    'weekendCheap': r.nextInt(3) == 0,
    'batt': offGrid ? 'none' : _pick(r, ['none', 'none', 'none', 'home', 'home', 'plug']),
    'battKwh': _pick(r, [2.5, 5.0, 10.0, 15.0]),
    'ev': !offGrid && r.nextInt(3) == 0,
    'evPhases': _pick(r, [1, 3]),
    'evHome': _pick(r, ['daily', 'weekend', 'varies']),
    'boiler': _pick(r, ['none', 'none', 'electric', 'heatPump', 'solarElectric']),
    'heatKw': _pick(r, [null, null, null, 1.0, 2.5]),
    'limitW': _pick(r, [null, null, null, 0, 1500, 4000]),
    'apps': apps,
    'own': [
      for (var i = 0; i < _pick(r, [0, 0, 0, 1, 2]); i++)
        {
          'n': _pick(r, ['Zwembadpomp', 'Broodbakmachine', 'Oven', 'Pomp. klein']),
          'w': _pick(r, [100, 300, 750, 1500, 2200, 3000]),
          'm': _pick(r, [30, 60, 120, 240, 480]),
          'heavy': r.nextBool(),
          'kind': _pick(r, ['startIn', 'readyIn', 'endTime', 'none']),
          'ahead': _pick(r, [6, 12, 24]),
          'away': r.nextBool(),
        }
    ],
    'timers': timers,
    'timersOk': r.nextInt(5) != 0,
    'unknown': r.nextInt(6) == 0 ? ['wasmachine'] : const [],
    'attended': r.nextInt(6) == 0 ? ['vaatwasser'] : const [],
    'dryerAway': r.nextInt(3) == 0,
    'readyBy': r.nextInt(8) == 0
        ? {_pick(r, ['wasmachine', 'vaatwasser']): _pick(r, [780, 960, 1080, 420])}
        : const {},
    'home': r.nextInt(3) != 0,
    'comes': _pick(r, [null, 13, 15, 17, 18, 20]),
    'week': r.nextInt(6) == 0
        ? [for (var i = 0; i < 7; i++) _pick(r, [-1, -2, 17, 15])]
        : null,
    'quiet': r.nextInt(3) == 0 ? _pick(r, [[22, 7], [23, 9], [20, 8], [13, 15], [21, 11]]) : null,
    'when': _pick(r, ['morning', 'morning', 'evening', 'moment', 'both']),
    'notifyMin': _pick(r, [450, 450, 390, 480, 540, 600]),
    'eveMin': _pick(r, [1260, 1200, 1140, 1320]),
    'rhythm': _pick(r, ['few', 'some', 'every']),
    'access': _pick(r, ['bought', 'bought', 'bought', 'bought', 'trial', 'over']),
    // cloud per day (yesterday .. +8) and an hourly ripple.
    'cloud': () {
      final kind = r.nextInt(5);
      return [
        for (var i = 0; i < 11; i++)
          (kind == 0
                  ? 1.0
                  : kind == 1
                      ? .15 + .2 * r.nextDouble()
                      : kind == 2
                          ? .4 + .3 * r.nextDouble()
                          : r.nextDouble().clamp(.08, 1.0))
              .toDouble()
      ];
    }(),
    'ripple': _pick(r, [0.0, 0.0, .3, .7]),
    'temp': _pick(r, [null, 2.0, 12.0, 30.0]),
    'seed': r.nextInt(1 << 30),
    'atMin': _pick(r, [20, 310, 425, 9 * 60 + 7, 11 * 60 + 44, 12 * 60, 13 * 60 + 40, 15 * 60 + 3, 17 * 60 + 31, 19 * 60 + 12, 21 * 60, 23 * 60 + 22]),
    'priceShape': _pick(r, ['duck', 'duck', 'flat', 'night', 'negative', 'late']),
  };
}

TimerKind _tk(Object? s) => TimerKind.values.byName(s as String);

Settings homeOf(Spec c) {
  final p = places[c['place']]!;
  final timers = (c['timers'] as Map).cast<String, Object?>();
  Map<String, Object?> t(String id) => (timers[id] as Map).cast<String, Object?>();
  final w = t('wasmachine'), v = t('vaatwasser'), d = t('wasdroger');
  final kwp = (c['kwp'] as num).toDouble();
  final offGrid = c['offGrid'] == true;
  final kind = switch (c['contract']) {
    'single' => ContractKind.single,
    'unknown' => ContractKind.unknown,
    'tou' => ContractKind.timeOfUse,
    _ => ContractKind.dynamic,
  };
  final price = p.$7, exp = p.$8 * (c['expFactor'] as num);
  final n = max(1, (kwp / .4).round());
  final s = Settings(
    language: AppLanguage.values.byName(c['lang'] as String),
    country: p.$1,
    placeName: c['place'] as String,
    placeCc: p.$2,
    placeTz: p.$3,
    lat: p.$4,
    lon: p.$5,
    hasPanels: c['panels'] == true,
    panels: n,
    wpPerPanel: 400,
    plugInSolar: c['plugIn'] == true,
    azimuthDeg: p.$4 < 0
        ? (((c['az'] as num) + 180) % 360).toDouble()
        : (c['az'] as num).toDouble(),
    tiltDeg: (c['tilt'] as num).toDouble(),
    offGrid: offGrid
        ? OffGrid(batteryKwh: (c['battKwh'] as num).toDouble(), baseKwhPerDay: 2.5)
        : null,
    dynamicContract: kind == ContractKind.dynamic,
    contract: Contract(
        kind: kind,
        blocks: kind == ContractKind.timeOfUse
            ? [for (final b in c['tou'] as List) HourBlock((b as List)[0] as int, b[1] as int)]
            : const [],
        weekendCheap: kind == ContractKind.timeOfUse && c['weekendCheap'] == true,
        prices: kind == ContractKind.timeOfUse && c['tariff'] == true
            ? {Band.peak: price, Band.offPeak: price * .6}
            : const {},
        price: kind == ContractKind.single && c['tariff'] == true ? price : null,
        currency: p.$6),
    ownTariff: c['tariff'] == true && c['panels'] == true && !offGrid
        ? OwnTariff(price: price, export: exp, currency: p.$6)
        : null,
    battery: switch (c['batt']) {
      'home' => BatteryKind.home,
      'plug' => BatteryKind.plug,
      _ => BatteryKind.none,
    },
    homeBatteryKwh: c['batt'] == 'home' ? (c['battKwh'] as num).toDouble() : null,
    plugBatteryKwh: c['batt'] == 'plug' ? 2.0 : null,
    evPhases: c['ev'] == true ? c['evPhases'] as int : 0,
    evHome: EvHome.values.byName(c['evHome'] as String),
    boiler: BoilerKind.values.byName(c['boiler'] as String),
    heatPumpKw: (c['heatKw'] as num?)?.toDouble(),
    exportLimitW: c['limitW'] as int?,
    applianceIds: {...(c['apps'] as List).cast<String>()},
    customAppliances: [
      for (final (i, o) in (c['own'] as List).indexed)
        CustomAppliance(
            id: 'eigen_${i + 1}',
            name: (o as Map)['n'] as String,
            watt: o['w'] as int,
            minutes: o['m'] as int,
            heavyAtStart: o['heavy'] as bool,
            timerKind: _tk(o['kind']),
            maxAheadHours: o['ahead'] as int,
            mayRunAway: o['away'] as bool),
    ],
    washerTimerKind: _tk(w['kind']),
    timerMaxAheadHours: w['ahead'] as int,
    washerTimerStepMinutes: w['step'] as int,
    washerProgramMinutes: w['min'] as int?,
    dishwasherTimerKind: _tk(v['kind']),
    dishwasherMaxAheadHours: v['ahead'] as int,
    dishwasherTimerStepMinutes: v['step'] as int,
    dishwasherProgramMinutes: v['min'] as int?,
    dryerTimerKind: _tk(d['kind']),
    dryerMaxAheadHours: d['ahead'] as int,
    dryerTimerStepMinutes: d['step'] as int,
    dryerProgramMinutes: d['min'] as int?,
    timersConfirmed: c['timersOk'] == true,
    timerUnknownIds: {
      for (final id in c['unknown'] as List)
        if ((c['apps'] as List).contains(id) && t(id as String)['kind'] == 'none') id
    },
    attendedOnly: {for (final x in c['attended'] as List) x as String},
    dryerMayRunAway: c['dryerAway'] == true,
    someoneHome: c['home'] == true,
    homecomingHour: c['home'] == true ? null : c['comes'] as int?,
    weekHome: (c['week'] as List?)?.cast<int>(),
    quietHours: c['quiet'] != null,
    quietFromHour: (c['quiet'] as List?)?[0] as int? ?? 22,
    quietToHour: (c['quiet'] as List?)?[1] as int? ?? 7,
    nudgeRhythm: NudgeRhythm.values.byName(
        c['rhythm'] == 'every' ? NudgeRhythm.values.last.name : c['rhythm'] as String),
  );
  // The app only keeps this on where it has hourly prices.
  if (s.dynamicContract && !offersDynamicPrices(s)) s.dynamicContract = false;
  s.readyBy = {
    for (final e in (c['readyBy'] as Map).entries) e.key as String: e.value as int
  };
  s
    ..morningNotification = c['when'] == 'morning' || c['when'] == 'both'
    ..eveningNotification = c['when'] == 'evening' || c['when'] == 'both'
    ..notifyHour = (c['notifyMin'] as int) ~/ 60
    ..notifyMinute = (c['notifyMin'] as int) % 60
    ..eveningHour = (c['eveMin'] as int) ~/ 60
    ..eveningMinute = (c['eveMin'] as int) % 60;
  s.notifyWhen = NotifyWhen.values.byName(c['when'] as String);
  return s;
}

/// The sky of [c]: per UTC day its cloud factor, with an hourly ripple.
class SpecWeather implements WeatherSource {
  final Spec c;
  SpecWeather(this.c);
  @override
  String get attribution => 'Test';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude, required double longitude, int days = 2}) async {
    final d0 = DateTime.parse(c['day'] as String);
    final first = DateTime.utc(d0.year, d0.month, d0.day - 2);
    final cloud = (c['cloud'] as List).cast<num>();
    final ripple = (c['ripple'] as num).toDouble();
    final rnd = Random(c['seed'] as int);
    final wave = [for (var i = 0; i < 24 * 12; i++) rnd.nextDouble()];
    final base = FakeWeatherSource(
        firstDayUtc: first,
        cloudFactorPerDay: [for (final x in cloud) x.toDouble()],
        tempPerDay: List.filled(11, (c['temp'] as num?)?.toDouble() ??
            12 - 10 * cos((d0.month - 1) / 6 * pi) * (latitude < 0 ? -1 : 1)));
    final steps = await base.forecast(latitude: latitude, longitude: longitude, days: 11);
    if (ripple == 0) return steps;
    return [
      for (final (i, s) in steps.indexed)
        WeatherStep(
            startUtc: s.startUtc,
            duration: s.duration,
            ghi: s.ghi * (1 - ripple * wave[i]),
            dni: s.dni * (1 - ripple * wave[i]),
            dhi: s.dhi * (1 - ripple * wave[i]),
            temperatureC: s.temperatureC,
            windMs: s.windMs)
    ];
  }
}

http.Response priceFileOf(Spec c, Uri url) {
  final parts = url.pathSegments;
  if (parts.length != 4 || parts[2] == 'net') return http.Response('', 404);
  final day = DateTime.tryParse(parts[3].replaceAll('.json', ''));
  if (day == null) return http.Response('', 404);
  final zone = c['place'] == 'Tokyo' ? 'Asia/Tokyo' : 'Europe/Brussels';
  final loc = tz.getLocation(zone);
  final now = tz.TZDateTime.from(utcNow(), loc);
  if (now.isBefore(tz.TZDateTime(loc, day.year, day.month, day.day - 1, c['priceShape'] == 'late' ? 23 : 13))) {
    return http.Response('', 404);
  }
  final start = tz.TZDateTime(loc, day.year, day.month, day.day);
  final end = tz.TZDateTime(loc, day.year, day.month, day.day + 1);
  final hours = end.difference(start).inHours;
  final rnd = Random((c['seed'] as int) + day.day);
  final jpy = c['place'] == 'Tokyo' ? 160 : 1;
  final p = <double>[];
  for (var i = 0; i < hours; i++) {
    final h = tz.TZDateTime.from(start.add(Duration(hours: i)), loc).hour;
    var v = switch (c['priceShape']) {
      'flat' => 80.0,
      'night' => h < 6 ? 20.0 : h >= 17 && h < 21 ? 180.0 : 110.0,
      'negative' => h >= 11 && h < 16 ? -60.0 : 90.0,
      _ => 90 + (h >= 17 && h <= 20 ? 90.0 : 0) - (h >= 11 && h <= 15 ? 60 : 0) - (h < 5 ? 25 : 0),
    };
    if (c['priceShape'] != 'flat') v += (rnd.nextDouble() - .5) * 20;
    p.add(double.parse((v * jpy).toStringAsFixed(2)));
  }
  return http.Response(
      jsonEncode({
        'v': 1,
        'zone': parts[2],
        'day': parts[3].replaceAll('.json', ''),
        'start': start.toUtc().toIso8601String(),
        'step': 60,
        'p': p,
      }),
      200);
}

/// One surface at one moment.
class Seen {
  final DateTime atUtc;
  List<String> today = const [], tomorrow = const [];
  Seen(this.atUtc);
}

typedef Message = ({int id, DateTime at, String title, String body, String? payload});

class Outcome {
  final messages = <Message>[];
  final widget = <String, Object?>{};
}

Future<void> prepare(Spec c) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
  resetForecastFetch();
  debugForecastSource = (_) => SpecWeather(c);
  priceFilesUrl = 'https://prices.invalid';
  priceHttpClient = () => MockClient((r) async => priceFileOf(c, r.url));
  final s = homeOf(c);
  usePlaceZone(s.tzName);
  useLanguage(s.language);
  await Notifications.useTimeZone(s.tzName);
}

DateTime momentOf(Spec c, int minute, [int plusDays = 0]) {
  usePlaceZone(homeOf(c).tzName);
  final d = DateTime.parse(c['day'] as String);
  return placeDateUtc(d.year, d.month, d.day + plusDays, minute ~/ 60, minute % 60);
}

List<String> textsOnScreen(WidgetTester t) {
  final out = <String>[];
  void walk(Element e) {
    final w = e.widget;
    if (w is Offstage && w.offstage) return;
    if (w is RichText) {
      final x = w.text.toPlainText(includeSemanticsLabels: false, includePlaceholders: false);
      if (x.trim().isNotEmpty && !_icon.hasMatch(x)) out.add(x);
      return;
    }
    e.visitChildren(walk);
  }
  final root = find.byType(TodayScreen).evaluate();
  if (root.isNotEmpty) walk(root.first);
  return out;
}

final _icon = RegExp(r'^[\uE000-\uF8FF\u{F0000}-\u{FFFFD}]+$', unicode: true);

Future<Seen> lookAt(WidgetTester t, Spec c, DateTime at,
    {bool tomorrow = true, List<String>? errors}) async {
  final seen = Seen(at);
  final old = FlutterError.onError;
  FlutterError.onError = (d) => errors?.add('screen: ${d.exceptionAsString().split('\n').first} ${d.library}');
  try {
    await withClock(Clock.fixed(at), () async {
      final s = await t.runAsync(Settings.load);
      await t.pumpWidget(MaterialApp(
        key: UniqueKey(),
        debugShowCheckedModeBanner: false,
        locale: Locale(s!.language.languageCode, s.language.countryCode),
        supportedLocales: [Locale(s.language.languageCode, s.language.countryCode)],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: TodayScreen(settings: s, weather: SpecWeather(c)),
      ));
      Future<void> settle(int n) async {
        for (var i = 0; i < n; i++) {
          await t.runAsync(() => Future<void>.delayed(Duration.zero));
          await t.pump(const Duration(milliseconds: 60));
        }
      }
      await settle(12);
      seen.today = textsOnScreen(t);
      if (tomorrow) {
        final tab = find.byType(SegmentedButton<int>);
        if (tab.evaluate().isNotEmpty) {
          t.widget<SegmentedButton<int>>(tab.first).onSelectionChanged!({1});
          await settle(8);
          seen.tomorrow = textsOnScreen(t);
        }
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    });
  } finally {
    FlutterError.onError = old;
  }
  return seen;
}

final phone = FakeNotificationStore();

/// Runs the phone of [c]: the pipeline at [at], then what it planned.
Future<void> pipelineAt(Spec c, DateTime at, Outcome o) async {
  phone.pending.clear();
  phone.active.clear();
  await withClock(Clock.fixed(at), () async {
    resetForecastFetch();
    await runMorningPipeline();
    final p = await SharedPreferences.getInstance();
    await p.reload();
    o.widget.clear();
    for (final k in p.getKeys()) {
      if (k.startsWith('zn_')) o.widget[k] = p.get(k);
    }
  });
  o.messages.clear();
  for (final e in phone.pending.entries) {
    o.messages.add((
      id: e.key,
      at: DateTime.parse(e.value['scheduledDateTimeISO8601'] as String).toUtc(),
      title: '${e.value['title']}',
      body: '${e.value['body']}',
      payload: e.value['payload'] as String?
    ));
  }
  o.messages.sort((a, b) => a.at.compareTo(b.at));
}

Future<void> firstUse(Spec c, DateTime at) async {
  await withClock(Clock.fixed(at), () async {
    final s = homeOf(c);
    if (!phoneInPlaceZone()) s.notifyAbroadOffsetMin = phoneOffsetMin();
    await s.save();
    switch (c['access']) {
      case 'bought':
        await Access.setPurchased(true);
      case 'over':
        await withClock(Clock.fixed(at.subtract(const Duration(days: 60))),
            () => Access.startTrialIfNeeded(settings: s));
      default:
        await Access.startTrialIfNeeded(settings: s);
    }
    await NudgeLog.opened(placeNow());
  });
}

String clean(String s) => s.replaceAll(RegExp('[\u2066-\u2069\u200e\u200f]'), '');
