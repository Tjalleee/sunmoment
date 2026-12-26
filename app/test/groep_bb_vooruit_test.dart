// Messages set ahead for a home whose plan is on the price: without the
// app opened and without background runs they are the only ones.
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'nep_meldingen.dart';

const _night = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]);
const _midday = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(12 * 60, 16 * 60)]);

Settings _home(Contract c, {bool panels = false}) => Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: panels,
      nudgeRhythm: NudgeRhythm.every,
    )
      ..contract = c
      ..notifyHour = 7
      ..notifyMinute = 30;

void main() {
  late FakeNotificationStore phone;

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    phone = FakeNotificationStore()..install();
    await Notifications.useTimeZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  Future<void> planAt(Settings s, DateTime utc) =>
      withClock(Clock.fixed(utc), () async {
        final now = placeNow();
        final today = DateTime(now.year, now.month, now.day);
        final steps = await FakeWeatherSource(
                firstDayUtc: DateTime.utc(now.year, now.month, now.day - 1),
                cloudFactorPerDay: List.filled(10, 1.0))
            .forecast(latitude: s.lat, longitude: s.lon, days: 10);
        final byDay = groupByLocalDay(steps);
        await planMessages(s, byDay, now, buildWeekOutlook(s, byDay, today),
            lockAtUtc: null, inRoofZone: true, fetchedUtc: utcNow());
      });

  List<String> moments() =>
      [for (final id in phone.pending.keys) phone.at(id)!.substring(0, 16)]
        ..sort();

  // Monday 14 June 2027, 18:00 in Utrecht.
  final monday = DateTime.utc(2027, 6, 14, 16);

  test('fixed cheap hours: a message for every day of the week, not only '
      'tomorrow', () async {
    await planAt(_home(_midday), monday);
    expect(moments().first, '2027-06-15T07:30');
    expect(moments().length, greaterThanOrEqualTo(5));
    for (final m in phone.pending.values) {
      expect(m['title'], startsWith('Vandaag goedkoop'));
    }
  });

  test('the rhythm holds for the days ahead: two a week, never close '
      'together', () async {
    await planAt(
        _home(_midday)..nudgeRhythm = NudgeRhythm.values
            .firstWhere((r) => r.perWeek == 2),
        monday);
    final days = [for (final m in moments()) DateTime.parse(m)];
    expect(days.length, inInclusiveRange(2, 3));
    for (var i = 1; i < days.length; i++) {
      expect(days[i].difference(days[i - 1]).inDays, greaterThanOrEqualTo(3));
    }
  });

  test('hourly prices: nothing ahead, those prices are not known yet',
      () async {
    await planAt(_home(_midday)..dynamicContract = true, monday);
    expect(phone.pending.keys.where(aheadIds.contains), isEmpty);
  });

  test('a paused day gets none', () async {
    await planAt(
        _home(_midday)
          ..awayFrom = '2027-06-16'
          ..awayUntil = '2027-06-17',
        monday);
    expect(moments(), contains(startsWith('2027-06-15')));
    expect(moments(), contains(startsWith('2027-06-18')));
    expect(moments(), isNot(contains(startsWith('2027-06-16'))));
    expect(moments(), isNot(contains(startsWith('2027-06-17'))));
  });

  test('a message set for when the timer reaches the night survives a run '
      'earlier that day', () async {
    final s = _home(_night);
    await planAt(s, monday);
    final wednesday =
        moments().firstWhere((m) => m.startsWith('2027-06-16'));
    expect(wednesday.compareTo('2027-06-16T09:00'), greaterThan(0),
        reason: 'the timer cannot reach the night at 07:30');
    // Nothing ran on Tuesday; the app opens on Wednesday at 09:00.
    phone.pending.remove(1);
    await planAt(s, DateTime.utc(2027, 6, 16, 7));
    expect(moments(), contains(wednesday));
  });

  test('panels, but exporting pays more: the days ahead are about the price, '
      'never the sun', () async {
    final s = _home(_night, panels: true)
      ..country = Country.de
      ..ownTariff =
          const OwnTariff(price: 0.10, export: 0.40, currency: 'EUR');
    expect(s.planOnPriceOnly, isTrue);
    await planAt(s, monday);
    expect(phone.pending, isNotEmpty);
    for (final m in phone.pending.values) {
      expect('${m['title']}', isNot(contains('onnig')));
      expect('${m['title']}', contains('goedkoop'));
    }
  });

  test('panels, but exporting pays more: "Timer gezet" in the message marks '
      'the run where Today, the widget and the next message look', () async {
    final s = _home(_night, panels: true)
      ..country = Country.de
      ..applianceIds = {'wasmachine', 'vaatwasser'}
      ..ownTariff =
          const OwnTariff(price: 0.10, export: 0.40, currency: 'EUR');
    expect(s.planOnPriceOnly, isTrue);
    await withClock(Clock.fixed(DateTime.utc(2027, 6, 14, 12)), () async {
      await Access.startTrialIfNeeded();
      expect(await logRunFromMessage(s, '2027-06-14', 'vaatwasser'),
          ActionOutcome.logged);
      expect((await ShiftLog.load()).has('2027-06-14', 'vaatwasser'), isTrue);
      expect(
          (await SunLog.load()).isLogged(DateTime(2027, 6, 14), 'vaatwasser'),
          isFalse);
    });
  });

  test('"Op het moment zelf" on fixed cheap hours: "Nu goedkoop" is set for '
      'every day of the week', () async {
    final s = _home(_midday)
      ..notifyWhen = NotifyWhen.moment
      ..cheapNowNotification = true;
    await planAt(s, monday);
    expect(moments().first, startsWith('2027-06-15T12'));
    expect(moments().length, greaterThanOrEqualTo(6));
    for (final m in phone.pending.values) {
      expect(m['title'], S.nuGoedkoopTitel);
    }
    // Wednesday 13:00: today's came; no second one, and none of them
    // counts as a message left untapped.
    phone.pending
        .removeWhere((id, _) => phone.at(id)!.compareTo('2027-06-16T13') < 0);
    await planAt(s, DateTime.utc(2027, 6, 16, 11));
    expect(moments().where((m) => m.startsWith('2027-06-16')), isEmpty);
    expect(moments().first, startsWith('2027-06-17T12'));
    expect(await NudgeLog.has(DateTime(2027, 6, 16)), isFalse);
  });

  test('"Nu goedkoop" set ahead for today: the app opened that morning '
      'leaves one, a run marked done takes it away', () async {
    final s = _home(_midday)
      ..applianceIds = {'wasmachine'}
      ..notifyWhen = NotifyWhen.moment
      ..cheapNowNotification = true;
    await planAt(s, monday);
    await planAt(s, DateTime.utc(2027, 6, 15, 7));
    expect(moments().where((m) => m.startsWith('2027-06-15')).length, 1);

    phone.pending.clear();
    await planAt(s, monday);
    await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 7)),
        Notifications.cancelCheapNow);
    expect(moments().where((m) => m.startsWith('2027-06-15')), isEmpty);
    expect(moments(), contains(startsWith('2027-06-16')));
  });

  test('"De avond ervoor" on a night tariff: the evenings are set ahead',
      () async {
    final s = _home(_night)..notifyWhen = NotifyWhen.evening;
    await planAt(s, monday);
    final first = moments();
    expect(first.length, greaterThanOrEqualTo(6));
    expect(first.first, startsWith('2027-06-14T'));
    expect({for (final m in first) m.substring(0, 10)}.length, first.length,
        reason: 'one an evening');
    for (final m in phone.pending.values) {
      expect(m['title'], startsWith('Vannacht goedkoop'));
    }
    // The payload is about that very evening.
    final wed = phone.pending.keys
        .firstWhere((id) => phone.at(id)!.startsWith('2027-06-16'));
    expect(
        MessagePayload.decode(phone.pending[wed]!['payload'] as String)!.day,
        '2027-06-16');
    // The rhythm and a paused day hold here too.
    phone.pending.clear();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await planAt(
        s
          ..nudgeRhythm =
              NudgeRhythm.values.firstWhere((r) => r.perWeek == 2),
        monday);
    expect(moments().length, inInclusiveRange(2, 3));
  });

  test('panels, but exporting pays more: "Nu goedkoop" follows the plan on '
      'the price, as Today', () async {
    final s = _home(_midday, panels: true)
      ..country = Country.de
      ..applianceIds = {'wasmachine'}
      ..notifyWhen = NotifyWhen.moment
      ..cheapNowNotification = true
      ..ownTariff =
          const OwnTariff(price: 0.10, export: 0.40, currency: 'EUR');
    expect(s.planOnPriceOnly, isTrue);
    await planAt(s, DateTime.utc(2027, 6, 14, 5));
    expect(phone.at(Notifications.cheapNowId), startsWith('2027-06-14T12'));
  });

  test('two phones: a run the housemate marked is not asked for here',
      () async {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1,
        nudgeRhythm: NudgeRhythm.every)
      ..applianceIds = {'wasmachine', 'vaatwasser'}
      ..notifyHour = 7
      ..notifyMinute = 30;
    String text() => '${phone.pending[1]?['title']} ${phone.pending[1]?['body']}'
        .toLowerCase();
    // Tuesday 06:30 on this phone.
    final early = DateTime.utc(2027, 6, 15, 4, 30);
    await planAt(s, early);
    expect(phone.at(1), startsWith('2027-06-15'));
    expect(text(), contains('wasmachine'));
    await withClock(
        Clock.fixed(early),
        () => SunLog.mergeHousemates({
              'other': ['2027-06-15|wasmachine']
            }, const {}, localToday: DateTime(2027, 6, 15)));
    await planAt(s, early);
    expect(text(), isNot(contains('wasmachine')));
    expect(text(), contains('vaatwasser'));
    // Both done: nothing left to ask today.
    await withClock(
        Clock.fixed(early),
        () => SunLog.mergeHousemates({
              'other': ['2027-06-15|wasmachine', '2027-06-15|vaatwasser']
            }, const {}, localToday: DateTime(2027, 6, 15)));
    await planAt(s, early);
    expect(moments().where((m) => m.startsWith('2027-06-15')), isEmpty);
  });
}
