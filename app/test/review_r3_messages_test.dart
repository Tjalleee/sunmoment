// Review r3 (Meldingen en achtergrondtaken): the iOS "klaar rond"
// fallback switch.
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/config.dart';

void main() {
  test('iOS "klaar rond" fallback: off by default, quiet when on', () {
    expect(kIosRunOngoingFallback, isFalse);
    const d = Notifications.iosRunOngoingDetails;
    expect(d.presentSound, isFalse);
    expect(d.presentBanner, isFalse);
    expect(d.interruptionLevel, InterruptionLevel.passive);
  });
}
