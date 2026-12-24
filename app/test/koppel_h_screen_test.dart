// KOPPEL-H (21 December 2026, internal notes
// H-regio-nieuw.md §2–6): KOSTAL Smart Energy Meter, Neurio, Solakon ONE,
// SunEnergyXT and MENNEKES AMTRON on the devices screen: each needs only
// an address, is tested as its own protocol, and gets its own reader.
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart'
    show
        deviceLinkPublic, kDeviceLinkForAll,
        deviceLinkBrands,
        deviceLinkWarningsEnabled,
        kDeviceLinkBrands,
        kDeviceLinkWarnings;
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/modbus/modbus_tcp_client.dart'
    show WordOrder;
import 'package:sunmoment/devices/readers/kostal_ksem.dart';
import 'package:sunmoment/devices/readers/mennekes_amtron.dart';
import 'package:sunmoment/devices/readers/neurio.dart';
import 'package:sunmoment/devices/readers/solakon_one.dart';
import 'package:sunmoment/devices/readers/sunenergyxt_local.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

class _Fixed implements DeviceReader {
  _Fixed(this.source);
  @override
  final String source;
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async =>
      LiveReading(source: source, at: DateTime.now(), gridW: 1200);
}

Future<void> _show(WidgetTester t, Finder f) async {
  if (f.evaluate().isNotEmpty) return;
  final list = find.byType(Scrollable).first;
  try {
    await t.scrollUntilVisible(f, 100, scrollable: list, maxScrolls: 80);
  } on StateError {
    await t.scrollUntilVisible(f, -100, scrollable: list, maxScrolls: 80);
  }
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await _show(t, f);
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
}

Future<void> _type(WidgetTester t, String key, String text) async {
  final f = find.byKey(ValueKey(key));
  await _show(t, f);
  await t.ensureVisible(f);
  await t.enterText(f, text);
  await t.pump();
}

DeviceConfig _d(DeviceProtocol p,
        {int? port, int? unit, bool flip = false, String? order}) =>
    DeviceConfig(
        protocol: p,
        host: '192.168.1.50',
        port: port,
        unitId: unit,
        flipSign: flip,
        wordOrder: order,
        label: p.brand,
        addedAt: '2026-12-21');

void main() {
  // K9: these tests read the devices screen of a test version (one list,
  // the testers' notice); the public form (kDeviceLinkForAll: the folded
  // group "Voor gevorderden", the own-device hint) is covered in
  // k9_koppel_openbaar_test.dart.
  setUp(() => deviceLinkPublic = false);
  tearDown(() => deviceLinkPublic = kDeviceLinkForAll);
  setUp(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = false;
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
  });

  Widget screen(List<DeviceConfig> asked) => MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          edit: (c) => c(),
          discover: () async => const [],
          reader: (d) {
            asked.add(d);
            return _Fixed(d.protocol?.brand ?? 'x');
          },
          live: LiveService(readers: (_) => null),
        ),
      );

  const cases = {
    'kostalKsem': (DeviceProtocol.kostalKsem, false),
    'neurio': (DeviceProtocol.neurio, true),
    'solakon': (DeviceProtocol.solakonOne, true),
    'sunEnergyXt': (DeviceProtocol.sunEnergyXt, false),
    'mennekes': (DeviceProtocol.mennekesAmtron, false),
  };

  for (final MapEntry(key: brand, value: (protocol, flip)) in cases.entries) {
    testWidgets('$brand: only the address, tested as ${protocol.code}',
        (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      final asked = <DeviceConfig>[];
      await t.pumpWidget(screen(asked));
      await t.pump();
      await _tap(t, 'merk_$brand');
      await t.pump();
      expect(find.byKey(const ValueKey('koppel_sleutel')), findsNothing);
      expect(find.byKey(const ValueKey('koppel_gebruiker')), findsNothing);
      expect(find.byKey(const ValueKey('koppel_klaar')), findsNothing);
      await _show(t, find.byKey(const ValueKey('koppel_test')));
      expect(find.byKey(const ValueKey('koppel_teken_om')),
          flip ? findsOneWidget : findsNothing);
      await _type(t, 'koppel_ip', '192.168.1.50');
      await _tap(t, 'koppel_test');
      await t.pump();
      await t.pump();
      expect(asked, hasLength(1));
      expect(asked.single.protocol, protocol);
      expect(asked.single.host, '192.168.1.50');
      expect(
          t.widget<Text>(find.byKey(const ValueKey('koppel_uitkomst'))).data,
          contains(S.koppelGeluktAf('1,2')));
    });
  }

  test('green in this build, with steps in every language', () {
    for (final brand in cases.keys) {
      expect(kDeviceLinkBrands, contains(brand));
      final b = DeviceBrand.values.firstWhere((x) => x.key == brand);
      expect(DeviceBrand.offered, contains(b));
      expect(b.secretKind, DeviceSecretKind.none, reason: brand);
    }
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      for (final s in [
        S.koppelStapKostalKsem,
        S.koppelStapNeurio,
        S.koppelStapSolakon,
        S.koppelStapSunEnergyXt,
        S.koppelSunEnergyXtLokaal,
        S.koppelStapMennekes,
        S.koppelWaaromMennekes,
      ]) {
        expect(s, isNotEmpty, reason: lang.name);
        expect(s, isNot(contains('  ')), reason: lang.name);
      }
      expect(S.koppelStapMennekes, contains('AMTRON'), reason: lang.name);
      expect(S.koppelWaaromMennekes, contains('MENNEKES'), reason: lang.name);
      expect(S.koppelSunEnergyXtLokaal, contains('SunEnergyXT'),
          reason: lang.name);
    }
    useLanguage(AppLanguage.nl);
  });

  test('the groups: meters, batteries and a charger', () {
    expect(DeviceBrand.kostalKsem.group, DeviceKind.p1);
    expect(DeviceBrand.neurio.group, DeviceKind.p1);
    expect(DeviceBrand.solakon.group, DeviceKind.battery);
    expect(DeviceBrand.sunEnergyXt.group, DeviceKind.battery);
    expect(DeviceBrand.mennekes.group, DeviceKind.charger);
    // The search finds them by the names people know.
    for (final (q, b) in [
      ('ksem', DeviceBrand.kostalKsem),
      ('pwrview', DeviceBrand.neurio),
      ('solakon', DeviceBrand.solakon),
      ('bk215', DeviceBrand.sunEnergyXt),
      ('amtron', DeviceBrand.mennekes),
    ]) {
      expect(deviceSearchFold(b.title), contains(q), reason: b.name);
    }
  });

  group('readerFor', () {
    test('KOSTAL KSEM: port 502 and unit 1 unless stored', () {
      final r = readerFor(_d(DeviceProtocol.kostalKsem))! as KostalKsemReader;
      expect((r.host, r.port, r.unit), ('192.168.1.50', 502, 1));
      final o = readerFor(_d(DeviceProtocol.kostalKsem, port: 1502, unit: 71))!
          as KostalKsemReader;
      expect((o.port, o.unit), (1502, 71));
    });

    test('Neurio: the sign turned when the user asked', () {
      final r = readerFor(_d(DeviceProtocol.neurio, flip: true))!
          as NeurioReader;
      expect(r.flipGrid, isTrue);
      expect(r.source, 'Neurio');
      expect((readerFor(_d(DeviceProtocol.neurio))! as NeurioReader).flipGrid,
          isFalse);
    });

    test('Solakon ONE: word order and sign as stored', () {
      final r = readerFor(_d(DeviceProtocol.solakonOne,
          flip: true, order: 'lowFirst', unit: 3))! as SolakonOneReader;
      expect(r.order, WordOrder.lowFirst);
      expect(r.flipGrid, isTrue);
      expect(r.unit, 3);
      final d = readerFor(_d(DeviceProtocol.solakonOne))! as SolakonOneReader;
      expect((d.port, d.unit, d.order, d.flipGrid),
          (502, 1, WordOrder.highFirst, false));
    });

    test('SunEnergyXT: port 8000; one read waits for a whole broadcast', () {
      final r = readerFor(_d(DeviceProtocol.sunEnergyXt))!
          as SunEnergyXtLocalReader;
      expect(r.port, kSunEnergyXtPort);
      expect(r.source, 'SunEnergyXT');
      // The battery sends every 5 s: the read waits longer than the usual
      // timeout (the reader stretches it; the Test button has no limit of
      // its own).
      expect(kSunEnergyXtWait > kReadTimeout, isTrue);
      expect(kSunEnergyXtWait >= const Duration(seconds: 10), isTrue);
    });

    test('MENNEKES: unit 1, word order as stored', () {
      final r = readerFor(_d(DeviceProtocol.mennekesAmtron, order: 'lowFirst'))!
          as MennekesAmtronReader;
      expect((r.port, r.unit, r.order), (502, 1, WordOrder.lowFirst));
    });
  });

  test('live: Solakon and SunEnergyXT count as batteries, the meters as meters',
      () {
    final t0 = DateTime.utc(2026, 12, 21, 12);
    // A meter's grid comes first, also when another device says one.
    final m = LiveService.merge([
      LiveReading(at: t0, source: 'Solakon', gridW: 100, batterySocPct: 40),
      LiveReading(at: t0, source: 'KOSTAL', gridW: -800),
    ]);
    expect(m.gridW, -800);
    final n = LiveService.merge([
      LiveReading(at: t0, source: 'Solakon', gridW: 100),
      LiveReading(at: t0, source: 'Neurio', gridW: 300),
    ]);
    expect(n.gridW, 300);
    // The battery's own level comes first (the Battery group before
    // other devices; with two batteries named, it is named first).
    final b = LiveService.merge([
      LiveReading(at: t0, source: 'Home Assistant', batterySocPct: 10),
      LiveReading(at: t0, source: 'SunEnergyXT', batterySocPct: 88),
    ]);
    expect(b.batterySocs?.first ?? b.batterySocPct, 88);
  });
}
