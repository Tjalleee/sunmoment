// Fixer 77 (r205): "Gedaan" / "Timer gezet" on Today's card is spoken
// after the tap, as the shortcut path is (today.dart): the tapped button
// is swapped for "Ongedaan maken", so a screen reader loses its focus.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/run_button.dart';

void main() {
  for (final timer in [false, true]) {
    testWidgets('a tap on the card button is spoken (timer: $timer)',
        (t) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      SharedPreferences.setMockInitialValues({});
      debugAnnounced = [];
      addTearDown(() => debugAnnounced = null);
      await t.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: AangezetButton(
            day: DateTime(2026, 11, 16),
            applianceId: 'wasmachine',
            logged: false,
            timer: timer,
            shownStartUtc: DateTime.utc(2026, 11, 16, 10),
            onLogged: () {},
            onUnlogged: () {},
            kwhOf: (_) => 1.0,
          ),
        ),
      ));
      await t.runAsync(() async {
        await t.tap(find.text(timer ? S.timerGezet : S.gedaan));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await t.pump();
      final name = S.applianceName('wasmachine');
      final said = timer ? S.actieTimerGezet(name) : S.actieAangezet(name);
      expect(debugAnnounced, ['$said. ${S.ongedaanMaken}.']);
    });
  }
}
