// Group V: linked devices. What the test and the card of a device say for
// the answers makers document (busy, a login, another unit, no meter), an
// inverter after dark, and a hybrid inverter whose battery looked like sun.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/measured_sun.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/homewizard_v1.dart';
import 'package:sunmoment/devices/readers/shelly_em.dart';
import 'package:sunmoment/devices/readers/youless.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';
import 'package:sunmoment/ui/today/live_line.dart';

DeviceConfig _dev(DeviceProtocol p, String host) =>
    DeviceConfig(protocol: p, host: host, label: p.brand, addedAt: '2026-12-22');

final _day = DateTime.utc(2026, 6, 21, 12);
final _night = DateTime.utc(2026, 12, 21, 21);

/// The line on the card of [d] after [f] with [detail] at [now].
Future<void> _card(WidgetTester t, DeviceConfig d, DeviceFault f,
    {String? detail, DateTime? now, DeviceConfig? other}) async {
  final at = now ?? _day;
  final live = LiveService(readers: (_) => null)..lastFault[d.linkKey] = f;
  if (detail != null) live.lastFaultDetail[d.linkKey] = detail;
  if (other != null) live.lastSeen[other.linkKey] = at;
  await t.pumpWidget(MaterialApp(
    home: DevicesScreen(
      key: UniqueKey(),
      s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..devices = DevicesConfig([d, ?other]),
      edit: (c) => c(),
      discover: () async => const [],
      reader: (_) => null,
      live: live,
      clock: () => at,
    ),
  ));
  await t.pump();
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

  DeviceException unknown(String detail) =>
      DeviceException(DeviceFault.unknownAnswer, detail);

  group('the test says what the person can do', () {
    test('busy: wait a minute, not "an answer the app does not know"', () {
      for (final d in [
        'status 429',
        'status 500',
        'status 502',
        'status 503',
        'modbus exception 5',
        'modbus exception 6',
      ]) {
        expect(deviceFaultText(DeviceBrand.fronius, unknown(d)), S.vKoppelDruk,
            reason: d);
      }
      expect(deviceFaultText(DeviceBrand.fronius, unknown('status 404')),
          isNot(S.vKoppelDruk));
      expect(deviceFaultText(DeviceBrand.sunspec, unknown('modbus exception 2')),
          isNot(S.vKoppelDruk));
    });

    test('a login: the device asks for a password', () {
      for (final d in ['status 401', 'status 403', 'realtime 401']) {
        expect(deviceFaultText(DeviceBrand.evcc, unknown(d)),
            S.amKoppelWachtwoordGevraagd,
            reason: d);
      }
    });

    test('FRITZ!Box: blocked, stray light, no values, no meter reader', () {
      String? f(String d, [DeviceFault x = DeviceFault.unknownAnswer]) =>
          deviceFaultText(DeviceBrand.fritz, DeviceException(x, d));
      expect(f('blocked 30', DeviceFault.expired), S.koppelFritzGeblokkeerd);
      expect(f('meter: scatteredLight'), S.koppelFritzStrooilicht);
      expect(f('meter: noData'), S.koppelFritzGeenWaarden);
      for (final d in ['no FSE250', 'not connected', 'no feed-in unit']) {
        expect(f(d), S.vKoppelFritzGeenMeter, reason: d);
      }
    });

    test('another unit, a meter that is offline or old, WARP without a meter',
        () {
      expect(deviceFaultText(DeviceBrand.ecoflow, unknown('not master')),
          S.vKoppelEcoflowHoofd);
      expect(
          deviceFaultText(DeviceBrand.bluettiMeter, unknown('meter offline')),
          S.vKoppelGeenVerseMeting);
      expect(deviceFaultText(DeviceBrand.neurio, unknown('stale')),
          S.vKoppelGeenVerseMeting);
      expect(deviceFaultText(DeviceBrand.homeAssistant, unknown('no values')),
          S.vKoppelGeenVerseMeting);
      expect(deviceFaultText(DeviceBrand.warp, unknown('meter 404')),
          S.koppelStapWarp);
    });

    test('the maker\'s server: busy, its own fault, no system', () {
      String? c(DeviceFault f, String d) =>
          deviceCloudFaultText('Merk', DeviceException(f, d));
      expect(c(DeviceFault.unreachable, 'busy'), S.vKoppelCloudDruk('Merk'));
      expect(c(DeviceFault.unknownAnswer, 'status 503'),
          S.vKoppelCloudStoring('Merk'));
      expect(c(DeviceFault.unknownAnswer, 'no site'),
          S.koppelCloudLeeg('Merk'));
      expect(c(DeviceFault.unreachable, 'timeout'), isNull);
      expect(c(DeviceFault.unknownAnswer, 'status 404'), isNull);
    });
  });

  group('the card of a linked device', () {
    final fronius = _dev(DeviceProtocol.froniusSolarApi, '192.168.1.20');
    final shelly = _dev(DeviceProtocol.shellyEm, '192.168.1.30');
    final vrm = _dev(DeviceProtocol.victronVrm, 'vrmapi.victronenergy.com');

    testWidgets('an unknown answer: tap to test, no report "below"',
        (t) async {
      await _card(t, fronius, DeviceFault.unknownAnswer);
      expect(find.textContaining(S.vKoppelKaartOnbekend), findsOneWidget);
      expect(find.textContaining(S.koppelOnbekend), findsNothing);
      await _card(t, vrm, DeviceFault.unknownAnswer, detail: 'status 404');
      expect(find.textContaining(S.vKoppelKaartOnbekend), findsOneWidget);
    });

    testWidgets('busy, for a device and for a maker\'s server', (t) async {
      await _card(t, fronius, DeviceFault.unknownAnswer, detail: 'status 503');
      expect(find.textContaining(S.vKoppelDruk), findsOneWidget);
      await _card(t, vrm, DeviceFault.unreachable, detail: 'busy');
      expect(
          find.textContaining(S.vKoppelCloudDruk('Victron')), findsOneWidget);
      expect(find.textContaining(S.koppelCloudNietBereikbaar), findsNothing);
    });

    testWidgets('an inverter after dark: it may be asleep', (t) async {
      await _card(t, fronius, DeviceFault.unreachable, now: _night);
      expect(find.textContaining(S.koppelNacht), findsOneWidget);
      // Another device answers, so the phone is at home: only the night.
      await _card(t, fronius, DeviceFault.unreachable,
          now: _night, other: shelly);
      expect(find.textContaining(S.koppelNacht), findsOneWidget);
      expect(find.textContaining(S.tKoppelAnderAntwoordt), findsNothing);
      // By day, and for a meter, nothing about the night.
      await _card(t, fronius, DeviceFault.unreachable);
      expect(find.textContaining(S.koppelNacht), findsNothing);
      await _card(t, shelly, DeviceFault.unreachable, now: _night);
      expect(find.textContaining(S.koppelNacht), findsNothing);
    });

    testWidgets('another certificate: link it again', (t) async {
      await _card(t, _dev(DeviceProtocol.sunStrongPvs, '192.168.1.40'),
          DeviceFault.unknownAnswer,
          detail: 'certificate');
      expect(find.textContaining(S.koppelCertAnders), findsOneWidget);
    });
  });

  group('what the maker documents', () {
    test('Shelly: a meter that says it fails gives no reading', () {
      LiveReading p(Map<String, Object> extra) => ShellyEmReader.parse(
          {'total_act_power': 0.0, ...extra}, 'total_act_power', _day);
      expect(p({}).gridW, 0);
      expect(p({'errors': ['phase_sequence']}).gridW, 0);
      for (final bad in [
        {'errors': ['power_meter_failure']},
        {'errors': ['ct_type_not_set']},
        {'b_errors': ['out_of_range:active_power']},
      ]) {
        expect(
            () => p(bad),
            throwsA(isA<DeviceException>()
                .having((e) => e.detail, 'detail', 'meter fault')),
            reason: '$bad');
      }
      expect(deviceFaultText(DeviceBrand.shelly, unknown('meter fault')),
          S.vKoppelGeenVerseMeting);
    });

    test('HomeWizard: 403 is the local API that is off', () async {
      debugAllowLoopback = true;
      final before = HttpOverrides.current;
      HttpOverrides.global = null;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((q) => q.response
        ..statusCode = 403
        ..write('{"error":{"id":202,"description":"API not enabled"}}')
        ..close());
      try {
        await expectLater(
            HomeWizardV1Reader('127.0.0.1', port: server.port).read(),
            throwsA(isA<DeviceException>()
                .having((e) => e.fault, 'fault', DeviceFault.apiOff)));
      } finally {
        await server.close(force: true);
        HttpOverrides.global = before;
        debugAllowLoopback = false;
      }
    });

    test('YouLess: the panels\' input has its own time', () {
      LiveReading p(int age, num ps0) => YoulessReader.parse([
            {
              'tm': _day.millisecondsSinceEpoch ~/ 1000,
              'pwr': 300,
              'ts0': _day.millisecondsSinceEpoch ~/ 1000 - age,
              'ps0': ps0,
            }
          ], _day, s0IsSolar: true);
      expect(p(30, 900).pvW, 900);
      expect(p(3 * 3600, 900).pvW, isNull);
      expect(p(3 * 3600, 900).gridW, 300);
      expect(p(3 * 3600, 0).pvW, 0);
    });
  });

  test('at the feed-in limit fewer watts say nothing about the panels', () {
    bool less(double? grid, int? limit) => lessSunThanExpected(
        LiveReading(at: _day, source: 'x', pvW: 1000, gridW: grid), _day, 4,
        panelKwp: 5, exportLimitW: limit);
    expect(less(-780, null), isTrue);
    expect(less(-780, 800), isFalse);
    expect(less(20, 0), isFalse);
    expect(less(null, 800), isFalse);
    // The house takes power: nothing is held back.
    expect(less(300, 800), isTrue);
  });

  group('sun that is none', () {
    LiveService svc() =>
        LiveService(readers: (_) => null)..place = (52.1, 5.1);
    LiveReading r(DateTime at, {double? battery, double pv = 1800}) =>
        LiveReading(
            at: at, source: 'x', pvW: pv, gridW: 100, batteryW: battery);

    test('a hybrid inverter in the evening: the battery, not the panels', () {
      expect(svc().noNightSun(r(_night)).pvW, isNull);
      expect(svc().noNightSun(r(_night)).gridW, 100);
      expect(svc().noNightSun(r(_night, battery: 1800)).pvW, 0);
      expect(svc().noNightSun(r(_night, battery: 1800)).batteryW, 1800);
    });

    test('by day, at dusk, the inverter\'s own noise, place unknown: as is',
        () {
      expect(svc().noNightSun(r(_day)).pvW, 1800);
      // Utrecht, 21 June 20:20 UTC: the sun has just set.
      expect(svc().noNightSun(r(DateTime.utc(2026, 6, 21, 20, 20))).pvW, 1800);
      expect(svc().noNightSun(r(_night, pv: 12)).pvW, 12);
      final none = LiveService(readers: (_) => null);
      expect(none.noNightSun(r(_night)).pvW, 1800);
    });

    test('a battery whose power is not known: own use is not known', () {
      LiveReading b({double? w, double? soc}) => LiveReading(
          at: _day,
          source: 'x',
          pvW: 3000,
          gridW: 0,
          batteryW: w,
          batterySocPct: soc);
      expect(ownSunW(b(soc: 40)), isNull);
      expect(ownSunW(b(soc: 40, w: -2500)), 500);
      expect(ownSunW(b()), 3000);
    });
  });
}
