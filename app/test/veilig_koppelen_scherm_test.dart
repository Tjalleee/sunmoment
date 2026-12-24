// SAFE-PAIR (19 December 2026): the invite screens (lib/ui/invite_card.dart)
// against the in-memory server of veilig_koppelen_test.dart.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/l10n/strings.dart';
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

/// Lets the server's futures and the screen's polls run.
Future<void> _settle(WidgetTester t, {int rounds = 6}) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(kInvitePoll);
  }
}

String _codeOn(WidgetTester t) => t
    .widget<Text>(find.byKey(const ValueKey('uitnodiging_code')))
    .data!;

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

  testWidgets('host: code, then the right number links the asking phone',
      (t) async {
    final h = Household.create();
    var linked = 0;
    await t.pumpWidget(
        _app(InviteCard(household: h, onLinked: () => linked++)));
    await _settle(t);
    final code = _codeOn(t);
    expect(InviteCode.parse(code), isNotNull);
    // The code holds no household key: the older code is nowhere.
    expect(code.contains(h.pairingCode), isFalse);
    expect(find.text(S.uitnodigingUitleg), findsOneWidget);

    final (guest, fault) = (await t.runAsync(
        () => InviteGuest.start(code, url: url, client: server.client)))!;
    expect(fault, isNull);
    await _settle(t);
    expect(find.byKey(const ValueKey('uitnodiging_verzoek')), findsOneWidget);
    expect(find.text(S.uitnodigingVerzoekZonderNaam), findsOneWidget);
    // Three numbers to choose from, one of them the guest's.
    expect(find.byKey(ValueKey('uitnodiging_getal_${guest!.number}')),
        findsOneWidget);
    // Only someone with the code may be asking: the hint to refuse.
    expect(find.text(S.uitnodigingGeenGetal), findsOneWidget);
    await t.tap(find.byKey(ValueKey('uitnodiging_getal_${guest.number}')));
    await _settle(t);
    // Sent, but not "linked" before the new phone took it.
    expect(find.byKey(const ValueKey('uitnodiging_overgeven')), findsOneWidget);
    expect(find.text(S.uitnodigingWachtOvername), findsOneWidget);
    expect(find.byKey(const ValueKey('uitnodiging_klaar')), findsNothing);
    expect(linked, 0);
    final c = (await t.runAsync(guest.check))!;
    expect(c.state, GuestState.joined);
    expect(c.household!.id, h.id);
    await t.runAsync(guest.close);
    await _settle(t);
    expect(find.byKey(const ValueKey('uitnodiging_klaar')), findsOneWidget);
    expect(linked, 1);
    await t.pumpWidget(const SizedBox());
    await _settle(t, rounds: 2);
  });

  testWidgets('host: the new phone never takes it: says so after two '
      'minutes, not "linked"', (t) async {
    final h = Household.create();
    var linked = 0;
    await t.pumpWidget(
        _app(InviteCard(household: h, onLinked: () => linked++)));
    await _settle(t);
    final (guest, _) = (await t.runAsync(() =>
        InviteGuest.start(_codeOn(t), url: url, client: server.client)))!;
    await _settle(t);
    await t.tap(find.byKey(ValueKey('uitnodiging_getal_${guest!.number}')));
    await _settle(t, rounds: 42);
    expect(find.text(S.uitnodigingNietOvergenomen), findsOneWidget);
    expect(linked, 0);
    expect(find.byKey(const ValueKey('uitnodiging_nieuw')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await _settle(t, rounds: 2);
  });

  testWidgets('host: the new phone could not keep it: says so', (t) async {
    final h = Household.create();
    var linked = 0;
    await t.pumpWidget(
        _app(InviteCard(household: h, onLinked: () => linked++)));
    await _settle(t);
    final (guest, _) = (await t.runAsync(() =>
        InviteGuest.start(_codeOn(t), url: url, client: server.client)))!;
    await _settle(t);
    await t.tap(find.byKey(ValueKey('uitnodiging_getal_${guest!.number}')));
    await _settle(t);
    await t.runAsync(guest.fail);
    await _settle(t);
    expect(find.text(S.uitnodigingMislukt), findsOneWidget);
    expect(linked, 0);
    await t.pumpWidget(const SizedBox());
    await _settle(t, rounds: 2);
  });

  testWidgets('host: no server for a while: a line says it keeps trying',
      (t) async {
    var offline = false;
    debugInviteClient = MockClient((r) async => offline
        ? throw http.ClientException('offline')
        : server.handle(r));
    await t.pumpWidget(
        _app(InviteCard(household: Household.create(), onLinked: () {})));
    await _settle(t);
    expect(find.byKey(const ValueKey('uitnodiging_offline')), findsNothing);
    offline = true;
    await _settle(t, rounds: 4);
    expect(find.byKey(const ValueKey('uitnodiging_offline')), findsOneWidget);
    expect(find.text(S.uitnodigingBlijvenProberen), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await _settle(t, rounds: 2);
  });

  testWidgets('host: a wrong number shares nothing and ends the invite',
      (t) async {
    final h = Household.create();
    await t.pumpWidget(_app(InviteCard(household: h, onLinked: () {})));
    await _settle(t);
    final (guest, _) = (await t.runAsync(() =>
        InviteGuest.start(_codeOn(t), url: url, client: server.client)))!;
    await _settle(t);
    final wrong = [
      for (var n = 10; n < 100; n++)
        if (n != guest!.number &&
            find
                .byKey(ValueKey('uitnodiging_getal_$n'))
                .evaluate()
                .isNotEmpty)
          n
    ].first;
    await t.tap(find.byKey(ValueKey('uitnodiging_getal_$wrong')));
    await _settle(t);
    expect(find.text(S.uitnodigingFoutGetal), findsOneWidget);
    expect(find.byKey(const ValueKey('uitnodiging_nieuw')), findsOneWidget);
    final c = (await t.runAsync(guest!.check))!;
    expect(c.state, GuestState.ended);
    expect(c.household, isNull);
    await t.pumpWidget(const SizedBox());
    await _settle(t, rounds: 2);
  });

  testWidgets('host: refuse ends it; a new code can be made', (t) async {
    final h = Household.create();
    await t.pumpWidget(_app(InviteCard(household: h, onLinked: () {})));
    await _settle(t);
    final first = _codeOn(t);
    await t.runAsync(
        () => InviteGuest.start(first, url: url, client: server.client));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('uitnodiging_weigeren')));
    await _settle(t);
    expect(find.text(S.uitnodigingGeweigerd), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('uitnodiging_nieuw')));
    await _settle(t);
    expect(_codeOn(t), isNot(first));
    await t.pumpWidget(const SizedBox());
    await _settle(t, rounds: 2);
  });

  testWidgets('host: no server, says so with a retry', (t) async {
    debugInviteUrl = '';
    await t.pumpWidget(
        _app(InviteCard(household: Household.create(), onLinked: () {})));
    await _settle(t);
    expect(find.byKey(const ValueKey('uitnodiging_mislukt')), findsOneWidget);
    expect(find.text(S.opnieuw), findsOneWidget);
  });

  testWidgets('guest: shows the number, joins once the host taps it',
      (t) async {
    final h = Household.create();
    final host = (await t.runAsync(
        () => InviteHost.create(url: url, client: server.client)))!;
    Household? joined;
    await t.pumpWidget(_app(Builder(
        builder: (context) => TextButton(
            onPressed: () async {
              joined = await Navigator.of(context).push<Household>(
                  MaterialPageRoute(
                      builder: (_) =>
                          InviteJoinScreen(code: host.code.text)));
            },
            child: const Text('ga')))));
    await t.tap(find.text('ga'));
    await _settle(t);
    final shown = t
        .widget<Text>(find.byKey(const ValueKey('uitnodiging_getal')))
        .data!;
    expect(find.text(S.uitnodigingGetalTitel), findsOneWidget);
    final r = (await t.runAsync(host.check))!.request!;
    expect('${r.number}', shown);
    expect((await t.runAsync(() => host.answer(r, r.number, h)))!, isTrue);
    await _settle(t, rounds: 10);
    expect(joined?.id, h.id);
    expect(find.text('ga'), findsOneWidget);
  });

  testWidgets('guest: a code that no longer works says so', (t) async {
    final host = (await t.runAsync(
        () => InviteHost.create(url: url, client: server.client)))!;
    final code = host.code.text;
    await t.runAsync(host.close);
    await t.pumpWidget(_app(const SizedBox()));
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: InviteJoinScreen(code: code)));
    await _settle(t);
    expect(find.byKey(const ValueKey('uitnodiging_gast_einde')),
        findsOneWidget);
    expect(find.text(S.uitnodigingAfgelopen), findsOneWidget);
  });

  test('every language has the invite texts, with their placeholders', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.uitnodigingGeldigTot('12:34'), contains('12:34'), reason: '$l');
      expect(s.uitnodigingVerzoek('Ann'), contains('Ann'), reason: '$l');
      expect(s.uitnodigingGetalUitleg('42'), contains('42'), reason: '$l');
      expect(s.uitnodigingWachtenOp('Ann'), contains('Ann'), reason: '$l');
      expect(s.uitnodigingBericht('SM2-x'), endsWith('SM2-x'), reason: '$l');
      expect(s.uitnodigingUitleg, isNotEmpty, reason: '$l');
    }
  });
}
