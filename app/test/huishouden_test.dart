// Household sync (lib/sync): phones of one household share their sun log,
// end-to-end encrypted, through a server that only stores opaque blocks.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/plan_context.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/crypto.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/announce.dart' show debugAnnounced;
import 'package:sunmoment/ui/household_screen.dart';
import 'helpers_clock.dart';
import 'sleutel_ios_test.dart' show FakeVault;

/// The server's job, in memory: one block per phone, per household.
class FakeServer {
  final store = <String, Map<String, String>>{};
  final seen = <String>[];
  late final client = MockClient((r) async {
    seen.add('${r.method} ${r.url.path} ${r.body}');
    final p = r.url.pathSegments; // v1, household, [device]
    if (r.method == 'GET' && p.length == 2) {
      return http.Response(jsonEncode({'devices': store[p[1]] ?? {}}), 200);
    }
    if (r.method == 'PUT' && p.length == 3) {
      (store[p[1]] ??= {})[p[2]] = r.body;
      return http.Response('', 204);
    }
    if (r.method == 'DELETE' && p.length == 3) {
      store[p[1]]?.remove(p[2]);
      return http.Response('', 204);
    }
    return http.Response('', 404);
  });
}

/// One phone: its own settings and its own storage.
class Phone {
  final async = InMemorySharedPreferencesAsync.empty();
  final Map<String, Object> legacy;
  Phone(Settings s) : legacy = {'settings_v1': jsonEncode(s.toJson())};

  void use() {
    SharedPreferencesAsyncPlatform.instance = async;
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues(legacy);
  }
}

Settings _settings(List<CustomAppliance> custom) =>
    Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..customAppliances.addAll(custom);

void main() {
  const url = 'https://sync.example.dev';

  setUp(resetSyncThrottle);

  test('a pairing code carries the household and its key, nothing else',
      () {
    final h = Household.create();
    final code = h.pairingCode;
    expect(code, startsWith(Household.codePrefix));
    final j = Household.join(code)!;
    expect(j.id, h.id);
    expect(j.key, h.key);
    expect(j.deviceId, isNot(h.deviceId), reason: 'own slot per phone');
    expect(Household.join('SM1-abc'), isNull);
    expect(Household.join('hello'), isNull);
    // Spaces and line breaks from a message app are fine.
    expect(Household.join(' ${code.substring(0, 20)}\n${code.substring(20)} '),
        isNotNull);
  });

  test('own appliances get a tag on the way out, and lose it on return', () {
    const dev = '1a2b3c4d';
    expect(toWire('2027-06-15|wasmachine', dev), '2027-06-15|wasmachine');
    expect(toWire('2027-06-15|eigen_1', dev), '2027-06-15|eigen_1@1a2b3c4d');
    expect(toWire('2027-06-15|eigen_1@ffffffff', dev),
        '2027-06-15|eigen_1@ffffffff');
    expect(fromWire('2027-06-15|eigen_1@1a2b3c4d', dev), '2027-06-15|eigen_1');
    expect(fromWire('2027-06-15|eigen_1@ffffffff', dev),
        '2027-06-15|eigen_1@ffffffff');
  });

  test('Review-N2113: a block of another format version is not read', () async {
    final h = Household.create();
    final v2 = await seal(h, h.deviceId, {'v': 2, 'entries': <String>[]});
    expect(await open(h, h.deviceId, v2), isNull);
    final noV = await seal(h, h.deviceId, {'entries': <String>[]});
    expect(await open(h, h.deviceId, noV), isNull);
    final v1 = await seal(h, h.deviceId, {'v': 1, 'entries': <String>[]});
    expect(await open(h, h.deviceId, v1), isNotNull);
  });

  test('the server sees no runs, no appliances and no key', () async {
    final h = Household.create();
    final log = SunLog(['2027-06-15|wasmachine', '2027-06-15|eigen_1']);
    final blob = await seal(
        h,
        h.deviceId,
        // An own pump of 1000 W for an hour (CustomAppliance's defaults).
        buildPayload(log, const PlanContext(ownKwh: {'eigen_1': 1.0}),
            '1a2b3c4d', DateTime(2027, 6, 20)));
    expect(blob, isNot(contains('wasmachine')));
    expect(utf8.decode(base64.decode(blob), allowMalformed: true),
        isNot(contains('wasmachine')));
    expect(blob, isNot(contains(base64.encode(h.key))));
    // Readable with the key and for its own slot only.
    expect(await open(h, h.deviceId, blob), isNotNull);
    expect(await open(h, 'f' * 32, blob), isNull, reason: 'other slot');
    expect(await open(Household.create(), h.deviceId, blob), isNull,
        reason: 'other household');
  });

  test('two phones: runs of both count once, own appliances stay apart',
      () async {
    final server = FakeServer();
    final today = roofToday();
    String day(int back) {
      final d = DateTime(today.year, today.month, today.day - back);
      return '${d.year.toString().padLeft(4, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }

    // Phone A: a pump as its own appliance 1, washing today.
    final a = Phone(_settings(
        [const CustomAppliance(id: 'eigen_1', name: 'Pomp', watt: 600)]));
    // Phone B: an air conditioner as ITS own appliance 1.
    final b = Phone(_settings(
        [const CustomAppliance(id: 'eigen_1', name: 'Airco', watt: 1200)]));

    a.use();
    final ha = Household.create();
    await ha.save();
    await SunLog([
      '${day(0)}|wasmachine',
      '${day(1)}|eigen_1',
    ]).save();
    expect((await syncHousehold(client: server.client, url: url))!.others, 0);

    b.use();
    await Household.join(ha.pairingCode)!.save();
    await SunLog([
      '${day(0)}|wasmachine', // the same run, tapped on both phones
      '${day(0)}|vaatwasser',
      '${day(2)}|eigen_1',
    ]).save();
    resetSyncThrottle();
    final rb = (await syncHousehold(client: server.client, url: url))!;
    expect(rb.others, 1);
    expect(rb.added, 1, reason: "A's pump; the washing machine was there");

    a.use();
    resetSyncThrottle();
    final ra = (await syncHousehold(client: server.client, url: url))!;
    expect(ra.added, 2, reason: "B's dishwasher and B's air conditioner");
    final logA = await SunLog.load();
    expect(logA.entries.where((e) => e.endsWith('|wasmachine')), hasLength(1));
    expect(logA.entries, contains('${day(1)}|eigen_1'), reason: 'own pump');
    final airco = logA.entries.singleWhere((e) => e.contains('eigen_1@'));
    expect(airco, startsWith(day(2)));
    // B's air conditioner counts with B's kWh, not A's pump.
    final id = airco.split('|').last;
    expect(PlanContext.none.runKwh(id, logA.foreignKwh), closeTo(1.2, 1e-9));

    // And back: B does not get its own air conditioner twice.
    b.use();
    resetSyncThrottle();
    expect((await syncHousehold(client: server.client, url: url))!.added, 0);
    final logB = await SunLog.load();
    expect(logB.entries.where((e) => e.contains('eigen_1')), hasLength(2),
        reason: 'its own air conditioner and A\'s pump');

    // The server never saw a run or an appliance in clear text.
    for (final s in server.seen) {
      expect(s, isNot(contains('wasmachine')));
      expect(s, isNot(contains('eigen_1')));
    }
  });

  test('leaving: the block goes from the server, the key from the phone',
      () async {
    final server = FakeServer();
    final a = Phone(_settings(const []));
    a.use();
    final h = Household.create();
    await h.save();
    await syncHousehold(client: server.client, url: url);
    expect(server.store[h.id], hasLength(1));
    await leaveHousehold(client: server.client, url: url);
    expect(server.store[h.id], isEmpty);
    expect(await Household.load(), isNull);
  });

  test('without a sync server or household nothing happens', () async {
    final a = Phone(_settings(const []));
    a.use();
    expect(await syncHousehold(url: ''), isNull);
    expect(await syncHousehold(url: url, client: FakeServer().client), isNull);
  });

  Widget app() => MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: const HouseholdScreen(),
      );

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('screen: start a household, and its code is there to share',
      (t) async {
    Phone(_settings(const [])).use();
    await t.pumpWidget(app());
    await settle(t);
    // Before linking: what else the housemates get is said up front.
    expect(find.byKey(const ValueKey('huis_delen_vooraf')), findsOneWidget);
    await t.tap(find.text(S.huisStart));
    await settle(t);
    final h = (await t.runAsync(Household.load))!;
    expect(find.text(S.huisGekoppeld(0)), findsOneWidget);
    // Review 5 (r5-c): two short lines more above the code; scroll to it.
    await t.scrollUntilVisible(find.text(S.huisCodeDelen), 200,
        // R3-F: the name field is a scrollable too.
        scrollable: find.byType(Scrollable).first);
    expect(find.text(h.pairingCode), findsOneWidget);
    expect(find.text(S.huisCodeDelen), findsOneWidget);
  });

  testWidgets('screen: a wrong code says so, a right one links', (t) async {
    final other = Household.create();
    Phone(_settings(const [])).use();
    await t.pumpWidget(app());
    await settle(t);
    await t.tap(find.text(S.huisHebCode));
    await settle(t);
    await t.enterText(find.byType(TextField), 'SM1-onzin');
    await t.tap(find.text(S.huisKoppelen));
    await settle(t);
    expect(find.text(S.huisCodeFout), findsOneWidget);
    await t.enterText(find.byType(TextField), other.pairingCode);
    await t.tap(find.text(S.huisKoppelen));
    await settle(t);
    final h = (await t.runAsync(Household.load))!;
    expect(h.id, other.id);
    // At the bottom of the screen, apart from the rest.
    await t.scrollUntilVisible(find.text(S.huisOntkoppelen), 200,
        // R3-F: the name field is a scrollable too.
        scrollable: find.byType(Scrollable).first);
    expect(find.text(S.huisOntkoppelen), findsOneWidget);
  });

  // Fixer 54 (r138): a button with the word "Plakken" takes the code from
  // the clipboard; 16.12.1: a valid code links at once, as a scan does.
  Future<void> pasteWith(WidgetTester t, String clip) async {
    t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') return {'text': clip};
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    Phone(_settings(const [])).use();
    await t.pumpWidget(app());
    await settle(t);
    await t.tap(find.text(S.huisHebCode));
    await settle(t);
    final paste = find.byKey(const ValueKey('huis_plakken'));
    expect(find.descendant(of: paste, matching: find.text(S.huisPlakken)),
        findsOneWidget);
    // One paste control: the button, no icon in the field as well.
    expect(find.byTooltip(S.huisPlakken), findsNothing);
    await t.ensureVisible(paste);
    await t.tap(paste);
    await settle(t);
  }

  testWidgets('screen: "Plakken" with a code from a message links at once',
      (t) async {
    final other = Household.create();
    final said = <String>[];
    debugAnnounced = said;
    // VoiceOver: the bar is said as well (TalkBack reads it by itself).
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    Household.debugVault = FakeVault();
    SyncCrypto.debugOverride = const DartSyncCrypto();
    addTearDown(() {
      SyncCrypto.debugOverride = null;
      debugAnnounced = null;
      Household.debugVault = null;
    });
    await pasteWith(t, 'Mijn code: ${other.pairingCode} groet');
    expect((await t.runAsync(Household.load))?.id, other.id);
    // 16.8.1: said, not only shown.
    expect(said.any((s) => s.startsWith(S.huisWelGekoppeld)), isTrue);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('screen: "Plakken" without a code says so and does not link',
      (t) async {
    await pasteWith(t, 'boodschappen');
    expect(find.text(S.huisGeenCodeOpKlembord), findsOneWidget);
    expect(await t.runAsync(Household.load), isNull);
  });

  testWidgets('screen: the code is not read out sign by sign', (t) async {
    final sem = t.ensureSemantics();
    Phone(_settings(const [])).use();
    await t.pumpWidget(app());
    await settle(t);
    await t.tap(find.text(S.huisStart));
    await settle(t);
    final h = (await t.runAsync(Household.load))!;
    await t.scrollUntilVisible(find.text(S.huisCodeDelen), 200,
        scrollable: find.byType(Scrollable).first);
    // Lux round: the code block grows in; read it once it is all there.
    await t.pump(const Duration(milliseconds: 400));
    expect(find.bySemanticsLabel(S.huisCodeLabel), findsOneWidget);
    expect(find.bySemanticsLabel(h.pairingCode), findsNothing);
    sem.dispose();
  });

  // Lux round: "Wat wordt er gedeeld?" and "Nog een telefoon koppelen"
  // grow and shrink over several frames, and only one is open at a time.
  testWidgets('screen: the two blocks open calmly, one at a time', (t) async {
    // Tall enough for the open block with "Mijn metingen delen met
    // huisgenoten" (21 December 2026) and the row below it.
    t.view.physicalSize = const Size(2400, 2700);
    addTearDown(t.view.reset);
    Phone(_settings(const [])).use();
    await t.runAsync(() => Household.create()
        .withSync(DateTime.utc(2026, 6, 1), 1)
        .save());
    await t.pumpWidget(app());
    await settle(t);
    final shared = find.byKey(const ValueKey('huis_wat_gedeeld'));
    final code = find.byKey(const ValueKey('huis_nog_een_telefoon'));
    expect(shared, findsOneWidget);
    expect(find.byKey(const ValueKey('huis_alleen_zon')), findsNothing);
    final y0 = t.getTopLeft(code).dy;
    await t.tap(shared);
    await t.pump();
    final ys = <double>[];
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 50));
      ys.add(t.getTopLeft(code).dy);
    }
    await t.pumpAndSettle();
    final y1 = t.getTopLeft(code).dy;
    expect(y1, greaterThan(y0 + 40));
    // In between: below the start, above the end, never back up.
    expect(ys.first, greaterThan(y0));
    expect(ys.first, lessThan(y1));
    for (var i = 1; i < ys.length; i++) {
      expect(ys[i], greaterThanOrEqualTo(ys[i - 1]));
    }
    expect(find.byKey(const ValueKey('huis_alleen_zon')), findsOneWidget);
    // The other row opens: the first block closes.
    await t.ensureVisible(code);
    await t.pumpAndSettle();
    await t.tap(code);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('huis_alleen_zon')), findsNothing);
    expect(find.text(S.huisCodeUitleg), findsOneWidget);
  });
}
