// Group H, round 2 (22 December 2026): the household, invite and
// recovery screens.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v2h_schermen_test.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart' show backupSecretsOn, kBackupSecrets;
import 'package:sunmoment/data/backup_secrets.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/crypto.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/invite.dart';
import 'package:sunmoment/sync/phone_name.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/announce.dart' show debugAnnounced;
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/invite_card.dart';
import 'package:sunmoment/ui/phone_name_field.dart';
import 'package:sunmoment/ui/settings/backup_secrets_tile.dart';
import 'package:sunmoment/ui/settings/settings_group.dart'
    show showSettingsMessage;
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/settings_unreadable.dart';

import 'huishouden_test.dart' show Phone;
import 'veilig_koppelen_test.dart' show FakeServer, url;

/// A secure store that will not let go of anything (locked, broken).
class _NoDelete extends FlutterSecureStorage {
  const _NoDelete();
  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      throw StateError('locked');
}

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

void main() {
  setUp(() {
    resetSyncThrottle();
    useLanguage(AppLanguage.nl);
  });

  testWidgets('leaving says it worked and shows the start again', (t) async {
    Phone(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)).use();
    await t.runAsync(() => Household.create()
        .withSync(DateTime.utc(2026, 6, 1), 1)
        .save());
    await t.pumpWidget(_app(const HouseholdScreen()));
    await _settle(t, rounds: 3);
    final leave = find.text(S.huisOntkoppelen);
    await t.ensureVisible(leave);
    await t.pumpAndSettle();
    await t.tap(leave);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('ontkoppelen_ok')));
    await _settle(t, rounds: 3);
    await t.pumpAndSettle();
    // No sync server in a test: nothing waits for the server.
    expect(find.text(S.hOntkoppeld), findsOneWidget);
    expect(find.text(S.huisStart), findsOneWidget);
    expect(await t.runAsync(Household.load), isNull);
  });

  testWidgets('"Opnieuw" that does not help says so', (t) async {
    final said = debugAnnounced = <String>[];
    addTearDown(() => debugAnnounced = null);
    var tries = 0;
    await t.pumpWidget(_app(SettingsUnreadableScreen(
        onRetry: () async => tries++, onStartOver: () {})));
    expect(find.byKey(const ValueKey('onleesbaar_nog_steeds')), findsNothing);
    await t.tap(find.byKey(const ValueKey('onleesbaar_opnieuw')));
    await t.pumpAndSettle();
    expect(tries, 1);
    expect(find.byKey(const ValueKey('onleesbaar_nog_steeds')), findsOneWidget);
    expect(said, contains(S.hNogSteedsOnleesbaar));
  });

  testWidgets('the phone name field shows the name as it is kept',
      (t) async {
    Phone(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)).use();
    var saved = 0;
    await t.pumpWidget(_app(Scaffold(
        body: PhoneNameField(onSaved: () => saved++))));
    await t.pumpAndSettle();
    await t.enterText(
        find.byKey(const ValueKey('telefoon_naam')), '  Anna\u200b  ');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await _settle(t, rounds: 2);
    expect(t.widget<TextField>(find.byKey(const ValueKey('telefoon_naam')))
        .controller!.text, 'Anna');
    expect(await t.runAsync(PhoneNames.own), 'Anna');
    expect(saved, 1);
  });

  group('invites', () {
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

    testWidgets('guest without network: "Opnieuw" asks again with the code',
        (t) async {
      final host = (await t.runAsync(
          () => InviteHost.create(url: url, client: server.client)))!;
      var offline = true;
      debugInviteClient = MockClient((r) async => offline
          ? throw http.ClientException('offline')
          : server.handle(r));
      await t.pumpWidget(_app(InviteJoinScreen(code: host.code.text)));
      await _settle(t);
      expect(find.text(S.uitnodigingGeenVerbinding), findsOneWidget);
      final again = find.byKey(const ValueKey('uitnodiging_gast_opnieuw'));
      expect(again, findsOneWidget);
      offline = false;
      await t.tap(again);
      await _settle(t);
      expect(find.byKey(const ValueKey('uitnodiging_getal')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await _settle(t, rounds: 2);
    });

    testWidgets('guest: a code that ended offers no "Opnieuw"', (t) async {
      final host = (await t.runAsync(
          () => InviteHost.create(url: url, client: server.client)))!;
      await t.runAsync(host.close);
      await t.pumpWidget(_app(InviteJoinScreen(code: host.code.text)));
      await _settle(t);
      expect(find.text(S.uitnodigingAfgelopen), findsOneWidget);
      expect(find.byKey(const ValueKey('uitnodiging_gast_opnieuw')),
          findsNothing);
    });

    testWidgets('guest: 429 says to try again in an hour', (t) async {
      final host = (await t.runAsync(
          () => InviteHost.create(url: url, client: server.client)))!;
      debugInviteClient = MockClient((r) async =>
          r.method == 'PUT' ? http.Response('', 429) : server.handle(r));
      await t.pumpWidget(_app(InviteJoinScreen(code: host.code.text)));
      await _settle(t);
      expect(find.text(S.hTeVaakGeprobeerd), findsOneWidget);
    });

    testWidgets('host: 429 says to try again in an hour, not "no connection"',
        (t) async {
      debugInviteClient = MockClient((r) async => http.Response('', 429));
      await t.pumpWidget(_app(Scaffold(
          body: InviteCard(household: Household.create(), onLinked: () {}))));
      await _settle(t);
      expect(find.text(S.hTeVaakGeprobeerd), findsOneWidget);
      expect(find.text(S.uitnodigingGeenVerbinding), findsNothing);
    });

    testWidgets('host: 429 with Retry-After names the minutes (H20)',
        (t) async {
      debugInviteClient = MockClient((r) async =>
          http.Response('', 429, headers: {'retry-after': '700'}));
      await t.pumpWidget(_app(Scaffold(
          body: InviteCard(household: Household.create(), onLinked: () {}))));
      await _settle(t);
      expect(find.text(S.hTeVaakOver(12)), findsOneWidget);
      expect(find.text(S.hTeVaakGeprobeerd), findsNothing);
    });

    testWidgets('host leaves while the new phone takes it: it still links',
        (t) async {
      final h = Household.create();
      await t.pumpWidget(_app(Scaffold(
          body: SingleChildScrollView(
              child: InviteCard(household: h, onLinked: () {})))));
      await _settle(t);
      final code = t
          .widget<Text>(find.byKey(const ValueKey('uitnodiging_code')))
          .data!;
      final (guest, _) = (await t.runAsync(
          () => InviteGuest.start(code, url: url, client: server.client)))!;
      await _settle(t);
      await t.tap(find.byKey(ValueKey('uitnodiging_getal_${guest!.number}')));
      await _settle(t);
      expect(find.byKey(const ValueKey('uitnodiging_overgeven')),
          findsOneWidget);
      // The user leaves the screen now.
      await t.pumpWidget(const SizedBox());
      await _settle(t, rounds: 2);
      final c = (await t.runAsync(guest.check))!;
      expect(c.state, GuestState.joined,
          reason: 'the invite stays until the new phone took it');
      expect(c.household!.id, h.id);
      await t.runAsync(guest.close);
      await _settle(t, rounds: 3);
      expect(server.store[guest.code.id] ?? const {}, isEmpty,
          reason: 'closed once taken');
    });
  });

  test('closeInviteWhenTaken closes after the polls when nobody takes it',
      () async {
    SyncCrypto.debugOverride = const DartSyncCrypto();
    addTearDown(() => SyncCrypto.debugOverride = null);
    final server = FakeServer();
    final host =
        (await InviteHost.create(url: url, client: server.client))!;
    final (guest, _) = await InviteGuest.start(host.code.text,
        url: url, client: server.client);
    final r = (await host.check()).request!;
    await host.answer(r, r.number, Household.create());
    await closeInviteWhenTaken(host, r,
        polls: 2, every: const Duration(milliseconds: 1));
    final c = await guest!.check();
    expect(c.state, GuestState.ended);
  });

  testWidgets('device keys switch: "off" is only said once it is off',
      (t) async {
    final store = BackupSecrets.store;
    addTearDown(() {
      BackupSecrets.store = store;
      backupSecretsOn = kBackupSecrets;
    });
    backupSecretsOn = true;
    FlutterSecureStorage.setMockInitialValues({backupSecretsKey: '{}'});
    BackupSecrets.store = const _NoDelete();
    await t.pumpWidget(_app(const Scaffold(
        body: SingleChildScrollView(child: BackupSecretsTile()))));
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump();
    final sw = find.byKey(const ValueKey('backup_sleutels_switch'));
    expect(t.widget<SwitchListTile>(sw).value, isTrue);
    await t.tap(sw);
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pumpAndSettle();
    expect(find.text(S.backupSleutelsUitMelding), findsNothing);
    expect(find.text(S.bewarenMislukt), findsOneWidget);
    expect(t.widget<SwitchListTile>(sw).value, isTrue);
  });

  testWidgets('Settings from the chips: the panel details in view',
      (t) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    Phone(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)).use();
    await t.pumpWidget(_app(SettingsScreen(
        settings: Settings(
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            applianceIds: {'wasmachine'})
          ..hasPanels = true,
        openBattery: true,
        openPanelDetails: true)));
    await t.pumpAndSettle();
    final details = find.byKey(const ValueKey('panelen_details'));
    expect(details, findsOneWidget);
    final box = t.getRect(details);
    final screen = t.view.physicalSize / t.view.devicePixelRatio;
    expect(box.top, greaterThanOrEqualTo(0));
    expect(box.top, lessThan(screen.height),
        reason: 'scrolled into view, not below the place');
    expect(t.takeException(), isNull);
  });

  testWidgets('a message of Settings is said too (VoiceOver)', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final said = debugAnnounced = <String>[];
    addTearDown(() => debugAnnounced = null);
    await t.pumpWidget(_app(Scaffold(
        body: Builder(
            builder: (c) => TextButton(
                onPressed: () => showSettingsMessage(ScaffoldMessenger.of(c),
                    SnackBar(content: Text(S.bewarenMislukt))),
                child: const Text('x'))))));
    await t.tap(find.text('x'));
    await t.pump();
    expect(said, [S.bewarenMislukt]);
    expect(find.text(S.bewarenMislukt), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });
}
