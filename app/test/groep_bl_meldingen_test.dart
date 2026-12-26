// Living by the messages and the home-screen widget alone: they name the
// same clock times, also after a tap on a button, and nothing stays that
// is over.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'jaar_simulatie_test.dart' show priceFile;
import 'nep_meldingen.dart';

const _midday = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(12 * 60, 16 * 60)]);

Settings _sun() => Settings(
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    nudgeRhythm: NudgeRhythm.every,
    applianceIds: const {'wasmachine', 'vaatwasser'})
  ..morningNotification = true
  ..notifyHour = 7
  ..notifyMinute = 30;

/// Hourly prices in Germany, no panels.
Settings _hourly() => Settings(
    country: Country.de,
    placeName: 'Köln',
    lat: 50.94,
    lon: 6.96,
    hasPanels: false,
    dynamicContract: true,
    nudgeRhythm: NudgeRhythm.every)
  ..morningNotification = true
  ..notifyHour = 7
  ..notifyMinute = 30;

/// The clear days ahead, when not all of them: one per day from yesterday.
List<double>? _clouds;

class _Sky implements WeatherSource {
  @override
  String get attribution => 'Test';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude, required double longitude, int days = 2}) {
    final now = utcNow();
    return FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day - 1),
            cloudFactorPerDay: _clouds ?? List.filled(days + 2, 1.0))
        .forecast(latitude: latitude, longitude: longitude, days: days + 2);
  }
}

void main() {
  late FakeNotificationStore phone;
  late String oldUrl;
  late http.Client Function() oldClient;

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    phone = FakeNotificationStore()..install();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('app.sunmoment/widget'), (_) async => null);
    await Notifications.useTimeZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    resetForecastFetch();
    debugForecastSource = (_) => _Sky();
    oldUrl = priceFilesUrl;
    oldClient = priceHttpClient;
    priceFilesUrl = 'https://prices.invalid';
    priceHttpClient = () => MockClient((r) async => priceFile(r.url));
  });
  tearDown(() {
    _clouds = null;
    debugForecastSource = null;
    priceFilesUrl = oldUrl;
    priceHttpClient = oldClient;
    resetForecastFetch();
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
  });

  /// Runs [f] at [day] June 2027, [h]:[m] on the town's clock.
  Future<T> at<T>(int day, int h, int m, Future<T> Function() f) => withClock(
      Clock.fixed(placeToUtc(DateTime(2027, 6, day, h, m))), f);

  Future<void> plan(Settings s, int day, int h, int m) => at(day, h, m, () async {
        await s.save();
        await Access.setPurchased(true);
        await NudgeLog.opened(placeNow());
        await runMorningPipeline();
      });

  Future<Map<String, String>> widgetRows(String day) async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    return {
      for (final r in jsonDecode(p.getString('zn_${day}_items')!) as List)
        '${(r as Map)['name']}': '${r['time']}'
    };
  }

  Future<void> tapMorning(int day, String run) => at(day, 7, 45, () async {
        phone.deliver(1);
        final p = MessagePayload.decode(phone.active[1]!['payload'] as String)!;
        expect(p.runs, contains(run));
        await handleRunAction(p, run,
            syncTimeout: const Duration(milliseconds: 10));
      });

  test('"Timer gezet" keeps the finish the message and the widget named',
      () async {
    final s = _sun();
    await plan(s, 8, 5, 30);
    final body = '${phone.pending[1]!['body']}';
    final row = (await widgetRows('today'))['Wasmachine']!;
    await tapMorning(8, 'wasmachine');
    final start = (await SunLog.load())
        .shownStart(DateTime(2027, 6, 8), 'wasmachine')!;
    final wash = s.toAppliances().firstWhere((a) => a.id == 'wasmachine');
    final ready = clockAt(round5(start.add(wash.programDuration)));
    expect(body, contains('Klaar rond $ready.'));
    expect(row, 'klaar $ready');
  });

  test('"Timer gezet" on the widget: the finish of its row', () async {
    final s = _sun();
    await plan(s, 8, 5, 30);
    final row = (await widgetRows('today'))['Wasmachine']!;
    await at(
        8,
        8,
        50,
        () => handleRunAction(
            const MessagePayload(kind: MessagePayload.widget, day: '2027-06-08'),
            'wasmachine',
            syncTimeout: const Duration(milliseconds: 10)));
    final start = (await SunLog.load())
        .shownStart(DateTime(2027, 6, 8), 'wasmachine')!;
    final wash = s.toAppliances().firstWhere((a) => a.id == 'wasmachine');
    expect(row, 'klaar ${clockAt(round5(start.add(wash.programDuration)))}');
  });

  test('the same without panels', () async {
    final s = Settings(
        placeName: 'Utrecht',
        lat: 52.09,
        lon: 5.12,
        hasPanels: false,
        nudgeRhythm: NudgeRhythm.every)
      ..contract = _midday
      ..morningNotification = true
      ..notifyHour = 7
      ..notifyMinute = 30;
    await plan(s, 8, 5, 30);
    final body = '${phone.pending[1]!['body']}';
    await tapMorning(8, 'wasmachine');
    final e = (await ShiftLog.load())
        .entries
        .firstWhere((e) => e.id == 'wasmachine');
    final wash = s.toAppliances().firstWhere((a) => a.id == 'wasmachine');
    expect(body,
        contains('Klaar rond ${clockAt(round5(e.startUtc!.add(wash.programDuration)))}.'));
  });

  test('"Op het moment zelf": the widget names the finish of that message',
      () async {
    final s = _sun()..notifyWhen = NotifyWhen.moment;
    await plan(s, 8, 5, 30);
    final body = '${phone.pending[Notifications.startNudgeId]!['body']}';
    final ready = RegExp(r'Klaar rond (\d\d:\d\d)').firstMatch(body)![1];
    expect((await widgetRows('today'))['Wasmachine'], 'klaar $ready');
  });

  test('hourly prices: this evening says about tomorrow what tomorrow says',
      () async {
    final s = _hourly();
    await plan(s, 7, 18, 0);
    final evening = await widgetRows('today');
    final night = await widgetRows('tomorrow');
    expect(evening, isNotEmpty);
    expect(
        evening, {for (final e in night.entries) e.key: 'morgen ${e.value}'});
    await plan(s, 8, 5, 30);
    expect(await widgetRows('today'), night);
    expect('${phone.pending[1]!['body']}',
        contains(night['Wasmachine']!.replaceFirst('klaar ', 'Klaar rond ')));
  });

  test('hourly prices: a run marked today is open again tomorrow, with its '
      'button from midnight on', () async {
    final s = _hourly();
    await plan(s, 8, 5, 30);
    await tapMorning(8, 'wasmachine');
    await plan(s, 8, 18, 0);
    final night = await widgetRows('tomorrow');
    expect(night.keys, contains('Wasmachine'));
    final p = await SharedPreferences.getInstance();
    await p.reload();
    final actions = jsonDecode(p.getString('zn_actions')!) as List;
    final mine = actions.firstWhere(
        (a) => a['day'] == '2027-06-09' && a['id'] == 'wasmachine') as Map;
    expect(mine['from'],
        greaterThanOrEqualTo(
            placeDateUtc(2027, 6, 9).millisecondsSinceEpoch));
    await plan(s, 9, 5, 30);
    expect(await widgetRows('today'), night);
  });

  group('the evening before and the morning', () {
    Settings both(int reach) => _sun()
      ..notifyWhen = NotifyWhen.both
      ..timerMaxAheadHours = reach
      ..dishwasherMaxAheadHours = reach;

    test('the evening gave the setting: the morning says to leave it',
        () async {
      final s = both(24);
      await plan(s, 7, 18, 0);
      expect('${phone.pending[2]!['title']}', startsWith('Wasmachine:'));
      await plan(s, 8, 5, 30);
      expect('${phone.pending[1]!['body']}'.split('\n')[1],
          S.gisterenAlGezet);
    });

    test('nothing to set in the evening: not said', () async {
      final s = both(12);
      await plan(s, 7, 18, 0);
      await plan(s, 8, 5, 30);
      expect('${phone.pending[1]!['body']}', isNot(contains(S.gisterenAlGezet)));
    });

    test('no message came that evening: not said', () async {
      await plan(both(24), 8, 5, 30);
      expect('${phone.pending[1]!['body']}', isNot(contains(S.gisterenAlGezet)));
    });
  });

  group('after "Timer gezet" the message is about what is left', () {
    test('in the message itself', () async {
      final s = _sun();
      await plan(s, 8, 5, 30);
      await tapMorning(8, 'wasmachine');
      final shown = phone.active[1]!;
      expect(shown['title'], 'Wasmachine: timer gezet. Genoteerd.');
      expect(shown['body'], startsWith('Vaatwasser: zet de timer op '));
      expect(shown['body'], isNot(contains('Wasmachine')));
      expect(shown['body'], endsWith(S.tikVoorPlan.trim()));
      // "Ongedaan maken" brings the whole message back.
      final p = MessagePayload.decode(shown['payload'] as String)!;
      await at(8, 7, 46, () => handleMessageUndo(p, 'wasmachine',
          syncTimeout: const Duration(milliseconds: 10)));
      expect(phone.active[1]!['title'], startsWith('Wasmachine: zet de timer'));
      expect(phone.active[1]!['body'], startsWith('Klaar rond '));
    });

    test('every language', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        String line(String id) =>
            S.ochtendRegel(S.applianceName(id), 'x', 'y');
        final title = line('wasmachine');
        final body = ['y', S.gisterenAlGezet, S.meldingLaterKlaar('12:30'),
          line('vaatwasser'), S.tikVoorPlan.trim()].join('\n');
        const ids = ['wasmachine', 'vaatwasser'];
        expect(
            messageWithoutDone(title, body,
                done: {'wasmachine'}, open: ['vaatwasser'], ids: ids),
            '${line('vaatwasser')}\n${S.tikVoorPlan.trim()}',
            reason: '$l');
        expect(
            messageWithoutDone(title, body,
                done: {'vaatwasser'}, open: ['wasmachine'], ids: ids),
            isNot(contains(S.applianceName('vaatwasser'))),
            reason: '$l');
        // Nothing of its own for what is left: the text as it was.
        expect(
            messageWithoutDone('a', 'b',
                done: {'wasmachine'}, open: ['vaatwasser'], ids: ids),
            'a\nb');
      }
      useLanguage(AppLanguage.nl);
    });
  });

  test('a morning message without an end of its own goes at midnight',
      () async {
    await at(8, 5, 30, () => Notifications.scheduleMorning(
        title: 't', body: 'b', hour: 7, minute: 30, day: DateTime(2027, 6, 8)));
    final android = phone.pending[1]!['platformSpecifics'] as Map;
    expect(android['timeoutAfter'],
        const Duration(hours: 16, minutes: 30).inMilliseconds);
  });

  test('"Beste wasdag: maandag" goes when its sunny hours are over', () async {
    final s = _sun()..weekMessage = true;
    // Sunday 13 June; only Monday is clear.
    _clouds = [.1, .1, 1, ...List.filled(9, .1)];
    await plan(s, 13, 12, 0);
    final m = phone.pending[3]!;
    final end = RegExp(r'–(\d\d):(\d\d)').firstMatch('${m['body']}')!;
    final sent = placeToUtc(DateTime(2027, 6, 13, 19));
    final gone = placeTime(sent.add(Duration(
        milliseconds:
            (m['platformSpecifics'] as Map)['timeoutAfter'] as int)));
    expect((gone.hour, gone.minute), (int.parse(end[1]!), int.parse(end[2]!)));
  });
}
