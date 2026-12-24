// Settings and menus, round 2: a test of an older choice does not mark the
// new one as tested, a double tap starts one test, a re-test of a linked
// HomeWizard v2 keeps its key, a newer app's links stay as they are, odd
// numbers in a stored link do not drop every link, and "Klaar vóór" is
// only moved when the housemate sent it.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/homewizard_v2.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

final _now = DateTime.utc(2026, 11, 14, 12);

class _Slow implements DeviceReader {
  final done = Completer<LiveReading>();
  @override
  String get source => 'x';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) => done.future;
}

class _Fixed implements DeviceReader {
  @override
  String get source => 'x';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async =>
      LiveReading(at: _now, source: 'HomeWizard', gridW: 300);
}

Future<void> tapKey(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.scrollUntilVisible(f, 100, scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
}

Future<void> enterIp(WidgetTester t, String ip) async {
  await tapKey(t, 'koppel_ip');
  await t.enterText(find.byKey(const ValueKey('koppel_ip')), ip);
  await t.pump();
}

Settings _s() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  setUp(() {
    deviceLinkBrands = {for (final b in DeviceBrand.values) b.key};
    deviceLinkWarningsEnabled = false;
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
  });

  Widget screen(Settings s,
          {DeviceReader? Function(DeviceConfig)? reader,
          Future<HomeWizardTokenStep> Function(String)? token,
          LiveService? live}) =>
      MaterialApp(
        home: DevicesScreen(
          s: s,
          edit: (c) => c(),
          discover: () async => const [],
          reader: reader ?? readerFor,
          live: live ?? LiveService(readers: (_) => null),
          tokenStep: token ?? requestHomeWizardToken,
          buttonPoll: const Duration(milliseconds: 10),
          clock: () => _now,
        ),
      );

  testWidgets('a new address while a test runs: no Bewaar', (t) async {
    final r = _Slow();
    await t.pumpWidget(screen(_s(), reader: (_) => r));
    await t.pump();
    await tapKey(t, 'merk_homewizard_v1');
    await t.pump();
    await enterIp(t, '192.168.1.20');
    await tapKey(t, 'koppel_test');
    await t.drag(find.byType(Scrollable).first, const Offset(0, 150));
    await t.pump();
    await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.21');
    await t.pump();
    r.done.complete(LiveReading(at: _now, source: 'HomeWizard', gridW: 300));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('koppel_bewaar')), findsNothing);
    expect(find.byKey(const ValueKey('koppel_uitkomst')), findsNothing);
  });

  testWidgets('a double tap on Test starts one test', (t) async {
    var calls = 0;
    final r = _Slow();
    await t.pumpWidget(screen(_s(), reader: (_) {
      calls++;
      return r;
    }));
    await t.pump();
    await tapKey(t, 'merk_homewizard_v1');
    await t.pump();
    await enterIp(t, '192.168.1.20');
    final f = find.byKey(const ValueKey('koppel_test'));
    await t.ensureVisible(f);
    await t.pump();
    await t.tap(f);
    await t.tap(f, warnIfMissed: false);
    await t.pump();
    r.done.complete(LiveReading(at: _now, source: 'HomeWizard', gridW: 300));
    await t.pumpAndSettle();
    expect(calls, 1);
    expect(find.byKey(const ValueKey('koppel_bewaar')), findsOneWidget);
  });

  testWidgets('re-testing a linked HomeWizard v2 keeps its key', (t) async {
    const serial = '5c2fafaabbcc';
    final s = _s()
      ..devices = DevicesConfig([
        DeviceConfig(
            protocol: DeviceProtocol.homewizardV2,
            host: '192.168.1.20',
            serial: serial,
            label: 'HomeWizard P1',
            addedAt: '2026-11-14'),
      ]);
    await const DeviceSecrets().write(serial, 'OLD');
    await t.pumpWidget(screen(s,
        token: (_) async => const HomeWizardToken(serial, 'NEW'),
        reader: (_) => _Fixed()));
    await t.pump();
    await tapKey(t, 'merk_homewizardV2');
    await t.pump();
    await enterIp(t, '192.168.1.20');
    await tapKey(t, 'koppel_test');
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
    await t.pump();
    expect(await const DeviceSecrets().read(serial), isNotNull);
  });

  testWidgets('links of a newer app: says so, no Test', (t) async {
    final s = _s()
      ..devices = DevicesConfig.fromJson({
        'v': 99,
        'items': [
          {'protocol': 'homewizard_v1', 'host': '192.168.1.20'},
        ],
      });
    expect(s.devices.readOnly, isTrue);
    await t.pumpWidget(screen(s, reader: (_) => _Fixed()));
    await t.pump();
    expect(find.text(S.koppelNieuwereVersie), findsOneWidget);
    await tapKey(t, 'merk_homewizard_v1');
    await t.pump();
    await enterIp(t, '192.168.1.21');
    final b = t.widget<OutlinedButton>(find.byKey(const ValueKey('koppel_test')));
    expect(b.onPressed, isNull);
  });

  test('a port as text or as true does not drop the links', () {
    final c = DevicesConfig.fromJson({
      'v': '1',
      'items': [
        {'protocol': 'sunspec', 'host': '192.168.1.5', 'port': '502'},
        {'protocol': 'homewizard_v1', 'host': '192.168.1.6', 'port': true,
          'unitId': 'x'},
      ],
    });
    expect(c.readOnly, isFalse);
    expect(c.items, hasLength(2));
    expect(c.items[0].port, 502);
    expect(c.items[1].port, isNull);
    expect(c.items[1].unitId, isNull);
  });

  test('"Klaar vóór" stays when the housemate did not send it', () {
    final a = _s()
      ..customAppliances.addAll(const [
        CustomAppliance(id: 'eigen_1', name: 'Boiler'),
        CustomAppliance(id: 'eigen_2', name: 'Aquarium'),
      ])
      ..lastCustomApplianceNo = 2;
    final b = _s()
      ..customAppliances.addAll(const [
        CustomAppliance(id: 'eigen_1', name: 'Aquarium'),
        CustomAppliance(id: 'eigen_2', name: 'Boiler'),
      ])
      ..lastCustomApplianceNo = 2
      ..readyBy = {'eigen_1': 600, 'eigen_2': 700};
    final shared = sharedDataOf(sharedSettingsOf(a, tag: '1a2b3c4d'))!;
    shared.remove('readyBy');
    shared['~keys'] = [
      for (final k in (shared['~keys'] as List)) if (k != 'readyBy') k,
    ];
    final taken = takeOverSettings(b, shared, tag: '9f9f9f9f')!;
    expect(taken.readyBy, {'eigen_1': 600, 'eigen_2': 700});
  });
}
