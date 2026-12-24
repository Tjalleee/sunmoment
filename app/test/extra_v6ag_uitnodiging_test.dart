// Ronde 6, groep AG (batterij): de telefoon die uitnodigt vraagt de server
// niet elke 3 seconden om een verzoek terwijl de app in de achtergrond is.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/sync/crypto.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/invite.dart';
import 'package:sunmoment/ui/invite_card.dart';

import 'veilig_koppelen_test.dart' show FakeServer, url;

Widget _app(Widget child) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

Future<void> _settle(WidgetTester t, {int rounds = 6}) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(kInvitePoll);
  }
}

void main() {
  late FakeServer server;
  setUp(() {
    SyncCrypto.debugOverride = const DartSyncCrypto();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    server = FakeServer();
    debugInviteUrl = url;
  });
  tearDown(() {
    SyncCrypto.debugOverride = null;
    debugInviteUrl = null;
    debugInviteClient = null;
  });

  test('AG8: asks only in front (or a moment inactive)', () {
    expect(inviteHostAwake(null), isTrue);
    expect(inviteHostAwake(AppLifecycleState.resumed), isTrue);
    expect(inviteHostAwake(AppLifecycleState.inactive), isTrue);
    expect(inviteHostAwake(AppLifecycleState.hidden), isFalse);
    expect(inviteHostAwake(AppLifecycleState.paused), isFalse);
  });

  testWidgets('AG8: no polls behind the screen, at once again on return',
      (t) async {
    var asks = 0;
    debugInviteClient = MockClient((r) async {
      asks++;
      return server.handle(r);
    });
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpWidget(
        _app(InviteCard(household: Household.create(), onLinked: () {})));
    await _settle(t);
    expect(find.byKey(const ValueKey('uitnodiging_code')), findsOneWidget);
    expect(asks, greaterThan(2));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    final before = asks;
    await _settle(t, rounds: 10);
    expect(asks, before);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(t, rounds: 2);
    expect(asks, greaterThan(before));
    await t.pumpWidget(const SizedBox());
    await _settle(t, rounds: 2);
  });
}
