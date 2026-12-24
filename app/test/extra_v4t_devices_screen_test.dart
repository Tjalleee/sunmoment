// Group T (250 verbeteringen, ronde 4): what the devices screen says about
// a device over time: a device that stopped answering while another one
// answers (so the phone is at home), a test whose reading the device
// itself dates minutes back, and the test report's timing lines.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/place_clock.dart' show clockAt;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/test_report.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

DeviceConfig _dev(DeviceProtocol p, String host) =>
    DeviceConfig(protocol: p, host: host, label: p.brand, addedAt: '2026-12-22');

final _fronius = _dev(DeviceProtocol.froniusSolarApi, '192.168.1.20');
final _shelly = _dev(DeviceProtocol.shellyEm, '192.168.1.30');
final _vrm = DeviceConfig(
    protocol: DeviceProtocol.victronVrm,
    host: 'vrmapi.victronenergy.com',
    label: 'Victron VRM',
    addedAt: '2026-12-22');

/// A device that fails with [error] while it is set, else answers.
class _Flaky implements DeviceReader {
  DeviceException? error;
  @override
  String get source => 'Fronius';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    if (error case final e?) throw e;
    return LiveReading(at: DateTime.now().toUtc(), source: 'Fronius', pvW: 900);
  }
}

class _MapSecrets extends DeviceSecrets {
  _MapSecrets(this.items);
  final Map<String, String> items;
  @override
  Future<String?> read(String key) async => items[key];
  @override
  Future<void> write(String key, String token) async => items[key] = token;
  @override
  Future<void> delete(String key) async => items.remove(key);
}

class _Fixed implements DeviceReader {
  _Fixed(this.r);
  final LiveReading r;
  @override
  String get source => r.source;
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async => r;
}

void main() {
  setUp(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = false;
    SharedPreferences.setMockInitialValues({});
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
  });

  final now = DateTime.utc(2026, 6, 21, 12);

  group('another device answers: the phone is at home', () {
    test('only a device in the home network, recently, later than it', () {
      final linked = [_fronius, _shelly, _vrm];
      bool others(Map<String, DateTime> seen) =>
          deviceOthersAnswer(_fronius, linked, seen, now);
      expect(others({}), isFalse);
      expect(others({_shelly.linkKey: now}), isTrue);
      // Too long ago: maybe the phone left home since.
      expect(
          others({_shelly.linkKey: now.subtract(const Duration(minutes: 6))}),
          isFalse);
      // A cloud device answers anywhere.
      expect(others({_vrm.linkKey: now}), isFalse);
      // The device itself answered after the other one.
      expect(
          others({
            _shelly.linkKey: now.subtract(const Duration(minutes: 2)),
            _fronius.linkKey: now.subtract(const Duration(minutes: 1)),
          }),
          isFalse);
    });

    testWidgets('the card asks about the device, not about being at home',
        (t) async {
      final live = LiveService(readers: (_) => null)
        ..lastFault[_fronius.linkKey] = DeviceFault.unreachable
        ..lastSeen[_fronius.linkKey] =
            now.subtract(const Duration(hours: 1))
        ..lastSeen[_shelly.linkKey] = now.subtract(const Duration(seconds: 20));
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
            ..devices = DevicesConfig([_fronius, _shelly]),
          edit: (c) => c(),
          discover: () async => const [],
          reader: (_) => null,
          live: live,
          clock: () => now,
        ),
      ));
      await t.pump();
      expect(find.textContaining(S.tKoppelAnderAntwoordt), findsOneWidget);
      expect(find.textContaining(S.koppelNietBereikbaar), findsNothing);
    });

    testWidgets('alone: still "are you at home?" (regression)', (t) async {
      final live = LiveService(readers: (_) => null)
        ..lastFault[_fronius.linkKey] = DeviceFault.unreachable;
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
            ..devices = DevicesConfig([_fronius]),
          edit: (c) => c(),
          discover: () async => const [],
          reader: (_) => null,
          live: live,
          clock: () => now,
        ),
      ));
      await t.pump();
      expect(find.textContaining(S.koppelNietBereikbaar), findsOneWidget);
      expect(find.textContaining(S.tKoppelAnderAntwoordt), findsNothing);
    });
  });

  group('a test whose reading the device dates back', () {
    test('only more than two minutes back, on the same day', () {
      LiveReading at(DateTime a) =>
          LiveReading(at: a, source: 'YouLess', gridW: 500);
      expect(deviceSampleOld(at(now), now), isNull);
      expect(
          deviceSampleOld(at(now.subtract(const Duration(minutes: 2))), now),
          isNull);
      final old = now.subtract(const Duration(minutes: 7));
      expect(deviceSampleOld(at(old), now), clockAt(old));
      expect(
          deviceSampleOld(at(now.subtract(const Duration(days: 1))), now),
          isNull);
    });

    testWidgets('the test says it, and "laatst gezien" is the phone\'s time',
        (t) async {
      t.view.physicalSize = const Size(1000, 6000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final old = now.subtract(const Duration(minutes: 7));
      final live = LiveService(readers: (_) => null);
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
            ..devices = DevicesConfig([_fronius]),
          edit: (c) => c(),
          discover: () async => const [],
          reader: (_) => _Fixed(
              LiveReading(at: old, source: 'Fronius', pvW: 2400)),
          live: live,
          clock: () => now,
        ),
      ));
      await t.pump();
      await t.tap(find.byKey(ValueKey('gekoppeld_${_fronius.host}')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('koppel_test')));
      await t.pumpAndSettle();
      expect(find.textContaining(S.tKoppelMetingVan(clockAt(old))),
          findsOneWidget);
      expect(live.lastSeen[_fronius.linkKey], now);
    });
  });

  group('the test report', () {
    test('says how long the answer took and how far back the reading is', () {
      final text = deviceTestReport(
        brand: 'YouLess',
        protocol: 'youless',
        reading: LiveReading(at: now, source: 'YouLess', gridW: 500),
        took: const Duration(milliseconds: 1234),
        sampleAge: const Duration(minutes: 3),
      );
      expect(text, contains('Answer time: 1234 ms'));
      expect(text, contains("Reading time: 180 s before the phone's clock"));
    });

    test('a reading of now says no reading time; an error its time', () {
      final ok = deviceTestReport(
        brand: 'Fronius',
        protocol: 'fronius_solar_api',
        reading: LiveReading(at: now, source: 'Fronius', pvW: 500),
        sampleAge: const Duration(seconds: 2),
      );
      expect(ok, isNot(contains('Reading time')));
      final err = deviceTestReport(
        brand: 'Fronius',
        protocol: 'fronius_solar_api',
        error: const DeviceException(DeviceFault.unreachable, 'timeout'),
        took: const Duration(seconds: 5),
      );
      expect(err, contains('Answer time: 5000 ms'));
    });
  });

  group('the cards follow Today\'s rounds', () {
    testWidgets('a device that comes back: its fault goes, at once',
        (t) async {
      final r = _Flaky()
        ..error = const DeviceException(DeviceFault.unreachable);
      final live = LiveService(readers: (_) => r, inForeground: () => true);
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
            ..devices = DevicesConfig([_fronius]),
          edit: (c) => c(),
          discover: () async => const [],
          reader: (_) => null,
          live: live,
        ),
      ));
      await t.runAsync(() async {
        live.start(DevicesConfig([_fronius]));
        await pumpEventQueue();
      });
      await t.pump();
      expect(find.textContaining(S.koppelNietBereikbaar), findsOneWidget);
      r.error = null;
      await t.runAsync(() async {
        await live.pollOnce(); // sits out one round after the failure
        await live.pollOnce();
      });
      await t.pump();
      expect(find.textContaining(S.koppelNietBereikbaar), findsNothing,
          reason: 'the card kept what it said when the screen opened');
      live.stop();
    });

    testWidgets('no key on this phone: asked for, not "refused"', (t) async {
      final r = _Flaky()
        ..error = const DeviceException(DeviceFault.expired, 'no key');
      final live = LiveService(readers: (_) => r, inForeground: () => true);
      final ha = _dev(DeviceProtocol.homeAssistant, '192.168.1.5');
      await t.runAsync(() async {
        live.start(DevicesConfig([ha]));
        await pumpEventQueue();
      });
      expect(live.keyMissing, {ha.linkKey});
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
            ..devices = DevicesConfig([ha]),
          edit: (c) => c(),
          discover: () async => const [],
          reader: (_) => null,
          live: live,
        ),
      ));
      await t.pump();
      expect(find.textContaining(S.koppelSleutelNodig), findsOneWidget);
      expect(find.textContaining(S.koppelLoginFout), findsNothing);
      // A key the device refuses afterwards: "refused" again.
      r.error = const DeviceException(DeviceFault.expired);
      await t.runAsync(() async {
        await live.pollOnce();
        await live.pollOnce();
      });
      await t.pump();
      expect(live.keyMissing, isEmpty);
      expect(find.textContaining(S.koppelLoginFout), findsOneWidget);
      live.stop();
    });
  });

  testWidgets('unlinked after a test with a new key: no key stays behind',
      (t) async {
    t.view.physicalSize = const Size(1000, 14000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final ha = _dev(DeviceProtocol.homeAssistant, '192.168.1.5');
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..devices = DevicesConfig([ha]);
    final secrets = _MapSecrets({ha.secretKey: 'TOKEN-A'});
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => Scaffold(
          body: TextButton(
            key: const ValueKey('open'),
            onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(
                builder: (_) => DevicesScreen(
                      s: s,
                      edit: (f) => f(),
                      discover: () async => const [],
                      reader: (_) => _Fixed(LiveReading(
                          at: now, source: 'Home Assistant', gridW: 900)),
                      secrets: secrets,
                      live: LiveService(readers: (_) => null),
                      clock: () => now,
                    ))),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pumpAndSettle();
    Future<void> tap(String key) async {
      final f = find.byKey(ValueKey(key));
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    // Test again with a new key: it is written, the old one kept aside.
    await tap('gekoppeld_${ha.host}');
    final key = find.byKey(const ValueKey('koppel_sleutel'));
    await t.ensureVisible(key);
    await t.enterText(key, 'TOKEN-B');
    await t.pump();
    await tap('koppel_test');
    expect(secrets.items[ha.secretKey], 'TOKEN-B');
    // Then "Ontkoppel": the key is wiped ...
    await tap('ontkoppel_${ha.host}');
    await tap('ontkoppel_ja');
    expect(secrets.items, isEmpty);
    // ... and leaving the screen does not put the old one back.
    // No "save it?" for the link just removed: its test block closed.
    expect(find.byKey(const ValueKey('koppel_test')), findsNothing);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('koppel_opslaan_vraag')), findsNothing);
    expect(find.byType(DevicesScreen), findsNothing);
    expect(secrets.items, isEmpty,
        reason: 'the unlinked device\'s old key was written back');
  });
}
