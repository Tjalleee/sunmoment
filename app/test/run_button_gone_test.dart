// The card is taken away while "Gedaan" is saving: the screen still
// learns the run is done.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/run_button.dart';

base class _Slow extends InMemorySharedPreferencesAsync {
  _Slow() : super.empty();
  @override
  Future<bool> setString(
      String key, String value, SharedPreferencesOptions options) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return super.setString(key, value, options);
  }
}

void main() {
  testWidgets('onLogged runs once when the card is gone', (t) async {
    SharedPreferencesAsyncPlatform.instance =
        _Slow();
    SharedPreferences.setMockInitialValues({});
    var logged = 0;
    final show = ValueNotifier(true);
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Scaffold(
        body: ValueListenableBuilder<bool>(
          valueListenable: show,
          builder: (_, on, _) => on
              ? AangezetButton(
                  day: DateTime(2026, 11, 16),
                  applianceId: 'wasmachine',
                  logged: false,
                  shownStartUtc: DateTime.utc(2026, 11, 16, 10),
                  onLogged: () => logged++,
                  onUnlogged: () {},
                  kwhOf: (_) => 1.0,
                )
              : const SizedBox(),
        ),
      ),
    ));
    await t.runAsync(() async {
      await t.tap(find.text(S.gedaan));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      show.value = false;
      await t.pump();
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await t.pump();
    expect(logged, 1);
  });
}
