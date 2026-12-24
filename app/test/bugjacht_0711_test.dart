// Bug hunt of 7 November 2026: a stale copy of the shift log no longer
// drops what the tip card or a notification button wrote meanwhile, a
// broken log is kept aside instead of wiped, an empty Google Play answer
// no longer takes the full version away, and a morning message whose time
// has passed is not recorded as planned. Each case failed before the fix.
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/feedback/morning_why.dart';

import 'acties_2710_test.dart' as acties;
import 'widget_knop_test.dart' as knop;

PurchaseDetails purchase(String id, PurchaseStatus status) => PurchaseDetails(
      productID: id,
      verificationData: PurchaseVerificationData(
          localVerificationData: '', serverVerificationData: '', source: ''),
      transactionDate: null,
      status: status,
    );

void main() {
  group('shift log', () {
    late String? store;
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      store = null;
      ShiftLog.read = () async => store;
      ShiftLog.write = (v) async => store = v;
    });

    test('two copies loaded earlier both add: nothing is lost', () async {
      final day = isoDay(placeNow());
      final card = await ShiftLog.load(); // the cheap-hours card
      final tip = await ShiftLog.load(); // the tip card
      await tip.add(ShiftEntry(day, 'tip:x', 1.0, money: 0.1, currency: 'EUR'));
      await card.add(ShiftEntry(day, 'wasmachine', 0.9));
      final after = await ShiftLog.load();
      expect(after.entries.map((e) => e.id), ['tip:x', 'wasmachine']);
      expect(after.lifeCount, 2);
      expect(after.lifeKwh, closeTo(1.9, 1e-9));
      expect(after.lifeMoney, {'EUR': closeTo(0.1, 1e-9)});
      // The copy that added last holds both too.
      expect(card.entries, hasLength(2));
      // A stale copy takes back only its own entry.
      await tip.remove(day, 'wasmachine');
      final left = await ShiftLog.load();
      expect(left.entries.map((e) => e.id), ['tip:x']);
      expect(left.lifeCount, 1);
    });

    test('adds at the same time keep both', () async {
      final day = isoDay(placeNow());
      final a = await ShiftLog.load(), b = await ShiftLog.load();
      await Future.wait([
        a.add(ShiftEntry(day, 'wasmachine', 0.9)),
        b.add(ShiftEntry(day, 'vaatwasser', 1.1)),
      ]);
      expect((await ShiftLog.load()).lifeCount, 2);
    });

    test('a bad entry is skipped, the rest and the totals kept', () async {
      final day = isoDay(placeNow());
      store = '{"e":[{"d":"$day","id":"wasmachine","kwh":0.9},"nope",'
          '{"d":"$day","id":"x","kwh":"a"}],"lk":12.5,"ln":20,'
          '"lm":{"EUR":3.5,"USD":"x"},"lu":0}';
      final log = await ShiftLog.load();
      expect(log.entries.single.id, 'wasmachine');
      expect(log.lifeKwh, 12.5);
      expect(log.lifeCount, 20);
      expect(log.lifeMoney, {'EUR': 3.5});
      expect(await SharedPreferencesAsync().getString(ShiftLog.corruptBackupKey),
          isNotNull);
    });

    test('an unreadable log is kept aside once before a save', () async {
      store = '{"e": broken';
      final log = await ShiftLog.load();
      expect(log.entries, isEmpty);
      final prefs = SharedPreferencesAsync();
      expect(await prefs.getString(ShiftLog.corruptBackupKey), '{"e": broken');
      // A second broken text does not overwrite the first copy.
      store = 'also broken';
      await ShiftLog.load();
      expect(await prefs.getString(ShiftLog.corruptBackupKey), '{"e": broken');
    });

    test('a good log leaves no copy', () async {
      final day = isoDay(placeNow());
      await (await ShiftLog.load()).add(ShiftEntry(day, 'wasmachine', 0.9));
      await ShiftLog.load();
      expect(await SharedPreferencesAsync().getString(ShiftLog.corruptBackupKey),
          isNull);
    });
  });

  group('yield log', () {
    setUp(() => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty());

    test('a bad day is skipped, the rest kept, the text kept aside',
        () async {
      final prefs = SharedPreferencesAsync();
      await prefs.setString('yield_log_v1',
          '{"baselineK":0.9,"baselineFor":"f","expected":{"2026-11-01":5,'
          '"2026-11-02":"x"},"actual":{"2026-11-01":4.5}}');
      final log = await YieldLog.load();
      expect(log.baselineK, 0.9);
      expect(log.baselineFor, 'f');
      expect(log.expected, {'2026-11-01': 5.0});
      expect(log.actual, {'2026-11-01': 4.5});
      expect(await prefs.getString(YieldLog.corruptBackupKey), isNotNull);
    });

    test('an unreadable log is kept aside', () async {
      final prefs = SharedPreferencesAsync();
      await prefs.setString('yield_log_v1', '{broken');
      final log = await YieldLog.load();
      expect(log.expected, isEmpty);
      expect(await prefs.getString(YieldLog.corruptBackupKey), '{broken');
    });
  });

  group('Google Play purchases', () {
    test('an empty list takes nothing away', () {
      expect(PlayShop.ownedFrom(const []), isNull);
      expect(
          PlayShop.ownedFrom(
              [purchase('something_else', PurchaseStatus.purchased)]),
          isNull);
    });

    test('bought, or listed but not paid', () {
      expect(
          PlayShop.ownedFrom(
              [purchase(Access.productId, PurchaseStatus.purchased)]),
          isTrue);
      expect(
          PlayShop.ownedFrom(
              [purchase(Access.productId, PurchaseStatus.pending)]),
          isFalse);
      expect(
          PlayShop.ownedFrom([
            purchase(Access.productId, PurchaseStatus.pending),
            purchase(Access.productId, PurchaseStatus.purchased),
          ]),
          isTrue);
    });
  });

  group('a morning message whose time has passed', () {
    test('scheduleMorning says whether it was scheduled', () async {
      await acties.setUpPhone();
      await knop.at(knop.wall(8), () async {
        expect(
            await Notifications.scheduleMorning(
                title: 't', body: 'b', hour: 7, minute: 30, day: knop.today),
            isFalse);
        expect(
            await Notifications.scheduleMorning(
                title: 't', body: 'b', hour: 9, minute: 30, day: knop.today),
            isTrue);
      });
    });

    test('is not recorded as planned', () async {
      await acties.setUpPhone();
      // Planned from a "now" of 6:00 that is 8:00 by the time it is set.
      await knop.at(knop.wall(8), () async {
        // Without the evening message (r4-m2: it would be planned for
        // tonight's cheap night, and count for today).
        final s = knop.noPanels(knop.nightTariff)..eveningNotification = false;
        final byDay = await acties.storeForecast(s, knop.today);
        await planMessages(s, byDay, knop.wall(6),
            buildWeekOutlook(s, byDay, knop.today),
            lockAtUtc: null, inRoofZone: true);
        expect(acties.callsOf('zonedSchedule', 1), isEmpty);
        expect((await MorningWhyLog.load())[isoDay(knop.today)]?.why,
            isNot(MorningWhy.planned));
        expect(await NudgeLog.firstPlannedAt(knop.today), isNull);
      });
    });

    test('in time it is', () async {
      await acties.setUpPhone();
      await knop.at(knop.wall(6), () async {
        final s = knop.noPanels(knop.nightTariff);
        final byDay = await acties.storeForecast(s, knop.today);
        await planMessages(s, byDay, knop.wall(6),
            buildWeekOutlook(s, byDay, knop.today),
            lockAtUtc: null, inRoofZone: true);
        expect(acties.callsOf('zonedSchedule', 1), hasLength(1));
        expect((await MorningWhyLog.load())[isoDay(knop.today)]?.why,
            MorningWhy.planned);
        expect(await NudgeLog.firstPlannedAt(knop.today), isNotNull);
      });
    });
  });
}
