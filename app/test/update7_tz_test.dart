// update 7 (tz): the app on the town's clock whatever the phone's zone.
//
// Run with any TZ (e.g. TZ=Etc/GMT+12, TZ=Asia/Tokyo): every check below
// builds its moments in UTC and sets the town's zone itself, so the
// result must not depend on the phone's own zone. The town zones are
// chosen so that at least one differs from any phone zone.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/banners.dart';

void main() {
  tearDown(() => usePlaceZone(null));

  group('the check screen and the feedback mail: the town\'s clock', () {
    // 12:00 UTC on 23 November 2026.
    final noonUtc = DateTime.utc(2026, 11, 23, 12);

    test('the last background run reads as the app\'s other times', () {
      for (final (zone, shown) in [
        ('Europe/Amsterdam', '2026-11-23 13:00'),
        ('Asia/Kathmandu', '2026-11-23 17:45'),
        ('Pacific/Auckland', '2026-11-24 01:00'),
        ('Pacific/Honolulu', '2026-11-23 02:00'),
      ]) {
        usePlaceZone(zone);
        // Before: the phone's own clock (utc.toLocal()).
        expect(formatLocal(noonUtc), shown, reason: zone);
        expect(formatLocal(noonUtc), endsWith(clockAt(noonUtc)),
            reason: zone);
      }
    });
  });

  group('a replan from the app keeps the town\'s clock', () {
    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('no stored settings: the zone in use stays', () async {
      // Before: usePlaceZone(null), so Today (back from the background)
      // went on the phone's clock: on a phone at UTC-12 "Morgen" was not
      // picked in the evening (handiger_2810_test).
      usePlaceZone('Asia/Kathmandu');
      try {
        await scheduleNextFetch();
      } catch (_) {
        // No background plugin in a test: only the zone matters here.
      }
      expect(placeZoneName, 'Asia/Kathmandu');
    });

    test('keepPlaceZone: a name sets it, null keeps it', () {
      usePlaceZone('Europe/Amsterdam');
      keepPlaceZone(null);
      expect(placeZoneName, 'Europe/Amsterdam');
      keepPlaceZone('Pacific/Chatham');
      expect(placeZoneName, 'Pacific/Chatham');
    });
  });

  group('"laatst gezien": the day by the town\'s dates', () {
    test('a week back and six days back, in towns far from the phone', () {
      useLanguage(AppLanguage.nl);
      // Before: the town's wall time was compared as a moment with the
      // phone's midnight, so near midnight the weekday and the date
      // swapped (phone on Kiritimati, Dutch roof: last Monday read
      // "maandag"). At least one town is far from any phone zone.
      for (final zone in [
        'Pacific/Kiritimati',
        'Pacific/Honolulu',
        'Asia/Kathmandu',
        'Europe/Amsterdam',
      ]) {
        usePlaceZone(zone);
        // Monday 16 November 2026, 12:00 in the town.
        final now = placeToUtc(DateTime(2026, 11, 16, 12));
        String seen(DateTime wall) =>
            withClock(Clock.fixed(now), () => seenLabel(placeToUtc(wall)));
        expect(seen(DateTime(2026, 11, 10, 0, 30)), 'dinsdag 00:30',
            reason: zone);
        expect(seen(DateTime(2026, 11, 9, 23, 30)), 'ma 9 nov. 23:30',
            reason: zone);
        expect(seen(DateTime(2026, 11, 14, 23, 30)), 'zaterdag 23:30',
            reason: zone);
        expect(seen(DateTime(2026, 11, 15, 0, 30)), 'gisteren 00:30',
            reason: zone);
        // A moment after today (the phone's clock was set back): the date.
        expect(seen(DateTime(2026, 11, 17, 0, 30)), 'di 17 nov. 00:30',
            reason: zone);
      }
    });
  });

  test('placeToUtc gives a plain UTC moment that equals DateTime.utc', () {
    // Before: a TZDateTime, and TZDateTime == DateTime is false for the
    // same moment (update2_u2widget_test D13 with the zone set).
    usePlaceZone('Europe/Amsterdam');
    final u = placeToUtc(DateTime(2026, 11, 18));
    expect(u, DateTime.utc(2026, 11, 17, 23));
    expect(u.isUtc, isTrue);
  });

  test('"Meld toch, op de tijd thuis" survives the phone\'s clock change',
      () {
    // A roof on Kiritimati (no summer time); the user chose the messages
    // on the home clock in January. In July the phone (same zone, now on
    // summer time where it has one) must still send them. Before: the
    // offset had changed, the choice lapsed and the messages stopped.
    usePlaceZone('Pacific/Kiritimati');
    final january = DateTime.utc(2027, 1, 15, 12);
    final july = DateTime.utc(2027, 7, 15, 12);
    final s = Settings(placeName: 'Kiritimati', lat: 1.87, lon: -157.4)
      ..notifyAbroadOffsetMin =
          withClock(Clock.fixed(january), phoneOffsetMin);
    expect(withClock(Clock.fixed(july), () => messagesOnHomeClock(s)),
        isTrue);
    expect(withClock(Clock.fixed(january), () => messagesOnHomeClock(s)),
        isTrue);
    // Another zone's offset (never the phone's, 13:07 off): still off.
    s.notifyAbroadOffsetMin = 787;
    withClock(Clock.fixed(july), () {
      expect(messagesOnHomeClock(s), phoneInPlaceZone());
    });
  });
}
