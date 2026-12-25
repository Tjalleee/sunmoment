// "Melding komt niet?" where the morning message is not the daily one:
// the check looks at the message that does come, and says it when none is
// sent at all.
import 'package:clock/clock.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'nep_meldingen.dart';

final _now = placeDateUtc(2027, 6, 15, 9);

Settings _home(NotifyWhen when, {bool panels = true}) =>
    Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1, hasPanels: panels)
      ..notifyWhen = when;

Diagnostics _diag(Settings s, {bool morning = false, bool daily = false}) =>
    Diagnostics(
      app: const SystemInfo(
          versionName: '1',
          versionCode: 1,
          android: '15',
          sdk: 35,
          device: 'Google Pixel 8'),
      settings: s,
      notificationsAllowed: true,
      batteryUnrestricted: true,
      morningScheduled: morning,
      dailyScheduled: daily,
      lastForecastUtc: _now,
      lastBackgroundRunUtc: _now,
      unlocked: true,
    );

CheckItem _planned(Diagnostics d) => withClock(
    Clock.fixed(_now),
    () => notificationCheck(d, nowUtc: _now)
        .lastWhere((i) => i.text != S.checkAchtergrond(shownLocal(_now))));

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  test('the evening before, or at the moment itself: the message that waits '
      'counts', () {
    for (final when in [NotifyWhen.evening, NotifyWhen.moment]) {
      expect(_planned(_diag(_home(when), daily: true)),
          (ok: true, text: S.checkMeldingKlaar),
          reason: when.name);
      expect(_planned(_diag(_home(when))),
          (ok: false, text: S.checkMeldingGeen),
          reason: when.name);
    }
  });

  test('the morning message keeps its own words; off is off', () {
    final s = _home(NotifyWhen.morning);
    expect(_planned(_diag(s, morning: true)),
        (ok: true, text: S.checkGepland(true)));
    expect(_planned(_diag(s)), (ok: false, text: S.checkGepland(false)));
    expect(_planned(_diag(s..messagesOff())),
        (ok: false, text: S.checkGeplandUit));
  });

  test('where the time does not matter for the bill: that is the reason',
      () {
    // No panels and one price all day.
    final s = _home(NotifyWhen.morning, panels: false);
    final d = _diag(s);
    expect(_planned(d), (ok: false, text: S.meldingenGeenTijd));
    withClock(Clock.fixed(_now), () {
      expect(notificationProblem(d, nowUtc: _now)?.text, S.meldingenGeenTijd);
    });
  });

  test('which waiting messages count as the daily one', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    SharedPreferences.setMockInitialValues({});
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final phone = FakeNotificationStore()..install();
    expect(await Notifications.isDailyScheduled(), isFalse);
    // The Sunday message and a reminder are not.
    phone.pending[3] = {'id': 3};
    phone.pending[7] = {'id': 7};
    expect(await Notifications.isDailyScheduled(), isFalse);
    phone.pending[Notifications.startNudgeId] = {'id': 6};
    expect(await Notifications.isDailyScheduled(), isTrue);
  });
}
