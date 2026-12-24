// A tap on "Gedaan" whose saving fails: the button stays, and the user
// sees and hears "Niet bewaard".
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/run_button.dart';

base class _Failing extends InMemorySharedPreferencesAsync {
  _Failing() : super.empty();
  @override
  Future<bool> setString(
          String key, String value, SharedPreferencesOptions options) =>
      throw StateError('disk');
}

void main() {
  testWidgets('a failed save keeps the button and says so', (t) async {
    SharedPreferencesAsyncPlatform.instance = _Failing();
    SharedPreferences.setMockInitialValues({});
    debugAnnounced = [];
    addTearDown(() => debugAnnounced = null);
    var logged = 0;
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Scaffold(
        body: AangezetButton(
          day: DateTime(2026, 11, 16),
          applianceId: 'wasmachine',
          logged: false,
          shownStartUtc: DateTime.utc(2026, 11, 16, 10),
          onLogged: () => logged++,
          onUnlogged: () {},
          kwhOf: (_) => 1.0,
        ),
      ),
    ));
    await t.runAsync(() async {
      await t.tap(find.text(S.gedaan));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump();
    expect(logged, 0);
    expect(find.text(S.gedaan), findsOneWidget);
    expect(find.text(S.nietBewaard), findsOneWidget);
    expect(debugAnnounced, [S.nietBewaard]);
  });
}
