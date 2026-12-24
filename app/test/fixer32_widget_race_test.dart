// Fixer 32 (review finding 73): a run logged in another isolate while the
// background task builds the widget (a tap on the morning message, posted
// just before the widget sync) stays off the widget. And (finding 76)
// after "Klopt" on netting the widget says the time changes little on
// the bill, as Today does, not that it does not matter.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/fixer32_widget_race_test.dart
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'acties_2710_test.dart' as acties;

const _messageTap = MessagePayload(
    kind: MessagePayload.widget, day: '2027-10-27', runs: ['wasmachine']);

Future<SharedPreferences> _prefs() async {
  final p = await SharedPreferences.getInstance();
  await p.reload();
  return p;
}

void main() {
  tearDown(() {
    usePlaceZone(null);
    debugBeforeWidgetSave = null;
  });

  test('a run logged during the widget sync is not written away', () async {
    await withClock(Clock.fixed(acties.at(8, 0)), () async {
      await acties.setUpPhone();
      final s = acties.settings();
      await s.save();
      await Access.startTrialIfNeeded();
      final byDay = await acties.storeForecast(s, acties.today);
      final wall = DateTime(2027, 10, 27, 8);
      var logged = false;
      debugBeforeWidgetSave = () async {
        debugBeforeWidgetSave = null;
        // As the notification isolate does: the sun log, then the widget.
        await handleRunAction(_messageTap, 'wasmachine',
            syncTimeout: Duration.zero);
        logged = true;
      };
      await syncWidgetForTest(s, byDay, wall);
      expect(logged, isTrue);
      expect(
          (await SunLog.load()).isLogged(acties.today, 'wasmachine'), isTrue);
      final p = await _prefs();
      expect(p.getStringList('zn_done'), contains('2027-10-27|wasmachine'));
      expect(p.getString('zn_done_flat'), contains('2027-10-27|wasmachine'));
    });
  });

  test('netting said: "weinig uit voor je rekening", as Today', () async {
    await withClock(Clock.fixed(acties.at(10, 0)), () async {
      await acties.setUpPhone();
      // A region where everyone nets (as kernflow_d_test's Florida),
      // on the test's own roof and clock.
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          placeCc: 'US',
          placeAdm: 'US-FL',
          applianceIds: const {'wasmachine'},
          timersConfirmed: true)
        ..nettingSaid = true;
      expect(s.nettingQuiet, isTrue);
      expect(s.ownUseSavesNothing, isFalse);
      await s.save();
      await Access.startTrialIfNeeded();
      final byDay = await acties.storeForecast(s, acties.today);
      await syncWidgetForTest(s, byDay, DateTime(2027, 10, 27, 10));
      final p = await _prefs();
      expect(p.getString('zn_today_line'), S.widgetTijdWeinigUit);
      expect(p.getString('zn_today_line'), isNot(S.widgetTijdMaaktNietUit));
      expect(S.widgetTijdWeinigUit,
          'Het tijdstip maakt weinig uit voor je rekening');
    });
  });
}
