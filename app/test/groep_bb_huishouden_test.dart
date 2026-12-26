// Two phones in one household: a reminder set on this phone for a run the
// housemate has already started goes with the next sync.
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/sync.dart';

import 'huishouden_sync_test.dart' show FakeServer, Phone, sync;
import 'nep_meldingen.dart';

void main() {
  test('the reminder for a run the housemate marked goes with the sync, the '
      'one for another run stays', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final shown = FakeNotificationStore()..install();
    await Notifications.useTimeZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    Settings home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    final server = FakeServer();
    final a = Phone(home()), b = Phone(home());
    final n = placeNow();
    final today = DateTime(n.year, n.month, n.day);

    a.use();
    final h = await startHousehold();
    await sync(server);
    b.use();
    await joinHousehold(h.pairingCode);
    await sync(server);
    for (final run in ['wasmachine', 'vaatwasser']) {
      await Notifications.scheduleTimerReminder(
          title: run,
          body: run,
          atUtc: utcNow().add(const Duration(minutes: 30)),
          run: run);
    }
    expect((await Notifications.timerReminders()).length, 2);

    a.use();
    await (await SunLog.load()).logDone(today, 'wasmachine');
    await sync(server);
    b.use();
    await sync(server);
    expect([for (final r in await Notifications.timerReminders()) r.run],
        ['vaatwasser']);
    expect([for (final m in shown.pending.values) m['title']],
        everyElement(isNot('wasmachine')));
  });
}
