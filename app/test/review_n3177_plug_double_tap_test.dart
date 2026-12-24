// Review-N3177 (19 Dec 2026): two quick taps on "Aan via stekker" send one
// Switch.Set, and a plug that did not answer shows one message.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/devices/smart_plug.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/run_button.dart';

void main() {
  testWidgets('a double tap on the plug button sends one request',
      (t) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    useLanguage(AppLanguage.nl);
    final wasPlug = smartPlugSwitchEnabled, wasLink = deviceLinkOn;
    smartPlugSwitchEnabled = true;
    deviceLinkOn = true;
    SmartPlugs.hosts.value = const {'wasmachine': '192.168.1.40'};
    final answer = Completer<PlugResult>();
    var asked = 0;
    debugSmartPlugOn = (_) {
      asked++;
      return answer.future;
    };
    addTearDown(() {
      debugSmartPlugOn = null;
      smartPlugSwitchEnabled = wasPlug;
      deviceLinkOn = wasLink;
      SmartPlugs.hosts.value = const {};
    });
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Scaffold(
        body: AangezetButton(
          day: DateTime(2026, 11, 16),
          applianceId: 'wasmachine',
          logged: false,
          plugAllowed: true,
          shownStartUtc: DateTime.utc(2026, 11, 16, 10),
          onLogged: () {},
          onUnlogged: () {},
          kwhOf: (_) => 1.0,
        ),
      ),
    ));
    final button = find.byKey(const ValueKey('stekker_aan'));
    expect(button, findsOneWidget);
    await t.tap(button);
    await t.tap(button);
    // Stekker-simulatie: the plug's password is read first (secure store).
    await t.pump();
    expect(asked, 1);
    answer.complete(const PlugResult(PlugOutcome.unreachable));
    await t.pump();
    await t.pump();
    expect(find.text(S.stekkerFout), findsOneWidget);
  });
}
