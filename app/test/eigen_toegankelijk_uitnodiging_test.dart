// Job 7 (own checks, 20 December 2026): the screens of safe pairing
// (lib/ui/invite_card.dart, new on 19 December) against Flutter's
// accessibility guidelines and the app's own ButtonsCanBePressed check.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/sync/crypto.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/invite.dart';
import 'package:sunmoment/ui/invite_card.dart';

import 'helpers_a11y.dart';
import 'veilig_koppelen_test.dart' show FakeServer, url;

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t, {int rounds = 6}) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(kInvitePoll);
  }
}

Future<void> _guidelines(WidgetTester t) async {
  await expectLater(t, meetsGuideline(androidTapTargetGuideline));
  await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(t, meetsGuideline(textContrastGuideline));
  await expectLater(t, meetsGuideline(const ButtonsCanBePressedGuideline()));
}

void main() {
  late FakeServer server;
  setUp(() {
    SyncCrypto.debugOverride = const DartSyncCrypto();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    server = FakeServer();
    debugInviteUrl = url;
    debugInviteClient = server.client;
  });
  tearDown(() {
    SyncCrypto.debugOverride = null;
    debugInviteUrl = null;
    debugInviteClient = null;
  });

  testWidgets('host: the code and the three numbers to choose from',
      (t) async {
    final h = Household.create();
    final sem = t.ensureSemantics();
    await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
            child: InviteCard(household: h, onLinked: () {})))));
    await _settle(t);
    await _guidelines(t);
    final code = t
        .widget<Text>(find.byKey(const ValueKey('uitnodiging_code')))
        .data!;
    await t.runAsync(
        () => InviteGuest.start(code, url: url, client: server.client));
    await _settle(t);
    expect(find.byKey(const ValueKey('uitnodiging_verzoek')), findsOneWidget);
    await _guidelines(t);
    sem.dispose();
  });

  testWidgets('guest: the number to say aloud', (t) async {
    final host = (await t.runAsync(
        () => InviteHost.create(url: url, client: server.client)))!;
    final sem = t.ensureSemantics();
    await t.pumpWidget(_app(InviteJoinScreen(code: host.code.text)));
    await _settle(t);
    expect(find.byKey(const ValueKey('uitnodiging_getal')), findsOneWidget);
    await _guidelines(t);
    sem.dispose();
  });
}
