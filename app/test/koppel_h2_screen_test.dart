// KOPPEL-H2 (21 December 2026, internal notes): SolarAssistant
// (a token), SunStrong PVS5/PVS6 (the serial number; the app works out the
// password itself and never shows it) and the Bosch / Buderus / IVT K 40
// RF Open Local API (the label's Login and Pass, used once for a token)
// on the devices screen, with their readers, the heat-pump group and the
// live merge.
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show HitTestResult;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/lan_tls.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/bosch_k40.dart';
import 'package:sunmoment/devices/readers/solar_assistant.dart';
import 'package:sunmoment/devices/readers/sunstrong_pvs.dart';
import 'package:sunmoment/devices/secret_reader.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

class _Fixed implements DeviceReader {
  _Fixed(this.source, this.make);
  @override
  final String source;
  final LiveReading Function() make;
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async => make();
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
  // At the top edge something else can lie over it (K9: the screen grew a
  // line above the list); then into the middle of the list.
  final box = t.renderObject<RenderBox>(f);
  final hit = HitTestResult();
  WidgetsBinding.instance.hitTestInView(
      hit, box.localToGlobal(box.size.center(Offset.zero)), t.view.viewId);
  if (!hit.path.any((e) => e.target == box)) {
    await Scrollable.ensureVisible(t.element(f), alignment: 0.5);
    await t.pump();
  }
  await t.tap(f);
  await t.pump();
}

Future<void> _type(WidgetTester t, String key, String text) async {
  final f = find.byKey(ValueKey(key));
  await _show(t, f);
  await t.ensureVisible(f);
  await t.enterText(f, text);
  await t.pump();
}

String _text(WidgetTester t, String key) =>
    t.widget<Text>(find.byKey(ValueKey(key))).data!;

/// Every Text on screen (to check that a password is never shown).
Iterable<String> _allText(WidgetTester t) => t
    .widgetList<Text>(find.byType(Text))
    .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '');

const _host = '192.168.1.50';

DeviceConfig _d(DeviceProtocol p) => DeviceConfig(
    protocol: p, host: _host, label: p.brand, addedAt: '2026-12-21');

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
    debugDefaultTargetPlatformOverride = null;
  });

  Widget screen(
    List<DeviceConfig> asked, {
    LiveReading Function()? reading,
    Future<BoschTokenStep> Function(String, String, String)? bosch,
  }) =>
      MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          edit: (c) => c(),
          discover: () async => const [],
          reader: (d) {
            asked.add(d);
            return _Fixed(
                d.protocol?.brand ?? 'x',
                reading ??
                    () => LiveReading(
                        source: d.protocol?.brand ?? 'x',
                        at: DateTime.now(),
                        gridW: 1200));
          },
          live: LiveService(readers: (_) => null),
          boschToken: bosch ?? (h, l, p) async => const BoschToken('tok'),
          buttonPoll: const Duration(milliseconds: 10),
        ),
      );

  testWidgets('SolarAssistant: a token, kept in the secure storage',
      (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final asked = <DeviceConfig>[];
    await t.pumpWidget(screen(asked));
    await t.pump();
    await _tap(t, 'merk_solarAssistant');
    expect(_text(t, 'koppel_klaar'), S.koppelKlaarToken);
    await _type(t, 'koppel_ip', _host);
    await _type(t, 'koppel_sleutel', '  sa-token  ');
    await _tap(t, 'koppel_test');
    await t.pump();
    expect(asked.single.protocol, DeviceProtocol.solarAssistant);
    expect(await const DeviceSecrets().read(asked.single.secretKey), 'sa-token');
    expect(_text(t, 'koppel_uitkomst'), contains(S.koppelGeluktAf('1,2')));
  });

  testWidgets('SunStrong: the serial number; only the derived password is '
      'stored, never shown', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final asked = <DeviceConfig>[];
    await t.pumpWidget(screen(asked));
    await t.pump();
    await _tap(t, 'merk_sunStrong');
    expect(_text(t, 'koppel_klaar'), S.koppelKlaarSerienummer);
    expect(find.byKey(const ValueKey('koppel_sleutel')), findsNothing);
    await _tap(t, 'koppel_waarom');
    await t.pumpAndSettle();
    expect(_text(t, 'koppel_waarom_tekst'), S.koppelWaaromSunStrong);
    await _type(t, 'koppel_ip', _host);
    // Too short to hold a password: said, nothing stored.
    await _type(t, 'koppel_serienummer', '1234');
    await _tap(t, 'koppel_test');
    // Verbeteringen A39: a serial was typed, only too short.
    expect(_text(t, 'koppel_uitkomst'), S.koppelSerienummerKort);
    expect(asked, isEmpty);
    await _type(t, 'koppel_serienummer', 'ZT01234567890ABC12');
    await _tap(t, 'koppel_test');
    await t.pump();
    expect(asked.single.protocol, DeviceProtocol.sunStrongPvs);
    // The serial is not in the link (settings_v1 goes with a phone move).
    expect(asked.single.serial, isNull);
    final stored = await const DeviceSecrets().read(asked.single.secretKey);
    expect(lanPinnedFromSecret(stored), (key: 'ABC12', pin: null));
    expect(stored, isNot(contains('ZT0')));
    expect(_allText(t).where((s) => s.contains('ABC12')), isEmpty);
  });

  testWidgets('Bosch: the buttons, then a token; the label password is not '
      'stored and leaves the screen', (t) async {
    // The notice before the first Test was read already (its own tests
    // are in update5_c5pkg8_test and k9_koppel_openbaar_test).
    SharedPreferences.setMockInitialValues(
        {kDeviceTrialNoticeKey: true, kDeviceOwnNoticeKey: true});
    FlutterSecureStorage.setMockInitialValues({});
    final asked = <DeviceConfig>[];
    final tries = <(String, String, String)>[];
    var n = 0;
    await t.pumpWidget(screen(asked,
        reading: () =>
            LiveReading(source: 'Bosch', at: DateTime.now(), heatPumpW: 1400),
        bosch: (h, l, p) async {
          tries.add((h, l, p));
          return n++ < 2 ? const BoschPressButtons() : const BoschToken('tok');
        }));
    await t.pump();
    await _show(t, find.byKey(const ValueKey('merk_boschK40')));
    expect(_text(t, 'koppel_groep_heatPump'), S.koppelGroepWarmtepomp);
    expect(_text(t, 'koppel_groep_uitleg_heatPump'),
        S.koppelGroepWarmtepompUitleg);
    await _tap(t, 'merk_boschK40');
    await _show(t, find.byKey(const ValueKey('koppel_klaar')));
    expect(_text(t, 'koppel_klaar'), S.koppelKlaarLabel);
    await _tap(t, 'koppel_waarom');
    await t.pumpAndSettle();
    await _show(t, find.byKey(const ValueKey('koppel_waarom_tekst')));
    expect(_text(t, 'koppel_waarom_tekst'), S.koppelWaaromBosch);
    await _type(t, 'koppel_ip', _host);
    // Without the label: said, no request.
    await _tap(t, 'koppel_test');
    await _show(t, find.byKey(const ValueKey('koppel_uitkomst')));
    expect(_text(t, 'koppel_uitkomst'), S.koppelSleutelNodig);
    expect(tries, isEmpty);
    await _type(t, 'koppel_label_login', 'K40LOGIN');
    await _type(t, 'koppel_label_pass', 'AbCd-EfGh');
    await _tap(t, 'koppel_test');
    await t.pump();
    expect(_text(t, 'koppel_uitkomst'), S.koppelDrukKnoppen);
    await t.pump(const Duration(milliseconds: 20));
    await t.pump(const Duration(milliseconds: 20));
    await t.pump();
    await t.pump();
    expect(tries, hasLength(3));
    expect(tries.first, (_host, 'K40LOGIN', 'AbCd-EfGh'));
    expect(asked.single.protocol, DeviceProtocol.boschK40);
    final stored = await const DeviceSecrets().read(asked.single.secretKey);
    expect(lanPinnedFromSecret(stored), (key: 'tok', pin: null));
    expect(stored, isNot(contains('AbCd')));
    // Gone from the fields too.
    expect(
        t
            .widget<TextField>(find.byKey(const ValueKey('koppel_label_pass')))
            .controller!
            .text,
        isEmpty);
    expect(_text(t, 'koppel_uitkomst'), S.koppelGeluktWarmtepomp('1,4'));
  });

  testWidgets('Bosch: buttons never pressed: said after a minute',
      (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    var now = DateTime.utc(2026, 12, 21, 12);
    await t.pumpWidget(MaterialApp(
      home: DevicesScreen(
        s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
        edit: (c) => c(),
        discover: () async => const [],
        reader: (_) => null,
        live: LiveService(readers: (_) => null),
        boschToken: (h, l, p) async {
          now = now.add(const Duration(seconds: 31));
          return const BoschPressButtons();
        },
        buttonPoll: const Duration(milliseconds: 10),
        clock: () => now,
      ),
    ));
    await t.pump();
    await _tap(t, 'merk_boschK40');
    await _type(t, 'koppel_ip', _host);
    await _type(t, 'koppel_label_login', 'K40LOGIN');
    await _type(t, 'koppel_label_pass', 'AbCdEfGh');
    await _tap(t, 'koppel_test');
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 20));
    }
    expect(_text(t, 'koppel_uitkomst'), S.koppelKnoppenTeLaat);
    expect(await const DeviceSecrets().read(_host), isNull);
  });

  test('success texts: a heat pump that runs, else its hot water', () {
    final at = DateTime.utc(2026, 12, 21, 12);
    expect(
        deviceSuccessText(
            LiveReading(at: at, source: 'Bosch', heatPumpW: 1400, dhwTempC: 44),
            DeviceBrand.boschK40),
        S.koppelGeluktWarmtepomp('1,4'));
    expect(
        deviceSuccessText(
            LiveReading(at: at, source: 'Bosch', heatPumpW: 0, dhwTempC: 44.4),
            DeviceBrand.boschK40),
        S.koppelGeluktBoiler('44'));
  });

  test('green in this build; on iOS only SolarAssistant (HTTPS there only '
      'through iOS itself)', () {
    for (final k in ['solarAssistant', 'sunStrong', 'boschK40']) {
      expect(kDeviceLinkBrands, contains(k));
    }
    expect(DeviceBrand.offered,
        containsAll([DeviceBrand.solarAssistant, DeviceBrand.sunStrong, DeviceBrand.boschK40]));
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(DeviceBrand.offered, contains(DeviceBrand.solarAssistant));
    expect(DeviceBrand.offered, isNot(contains(DeviceBrand.sunStrong)));
    expect(DeviceBrand.offered, isNot(contains(DeviceBrand.boschK40)));
    debugDefaultTargetPlatformOverride = null;
    expect(DeviceBrand.solarAssistant.secretKind, DeviceSecretKind.token);
    expect(DeviceBrand.sunStrong.secretKind, DeviceSecretKind.serialNumber);
    expect(DeviceBrand.boschK40.secretKind, DeviceSecretKind.gatewayLabel);
    expect(DeviceSecretKind.serialNumber.needed, isTrue);
    expect(DeviceSecretKind.gatewayLabel.needed, isTrue);
  });

  test('groups and search', () {
    expect(DeviceBrand.solarAssistant.group, DeviceKind.battery);
    expect(DeviceBrand.sunStrong.group, DeviceKind.inverter);
    expect(DeviceBrand.boschK40.group, DeviceKind.heatPump);
    for (final (q, b) in [
      ('solarassistant', DeviceBrand.solarAssistant),
      ('sunpower', DeviceBrand.sunStrong),
      ('pvs6', DeviceBrand.sunStrong),
      ('buderus', DeviceBrand.boschK40),
      ('ivt', DeviceBrand.boschK40),
      ('mx400', DeviceBrand.boschK40),
    ]) {
      expect(deviceSearchFold(b.title), contains(q), reason: b.name);
    }
  });

  test('texts in every language: the brand named, the password never', () {
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      for (final s in [
        S.koppelStapSolarAssistant,
        S.koppelStapSunStrong,
        S.koppelWaaromSunStrong,
        S.koppelStapBosch,
        S.koppelWaaromBosch,
        S.koppelKlaarSerienummer,
        S.koppelKlaarLabel,
        S.koppelSerienummer,
        S.koppelLabelLogin,
        S.koppelLabelPass,
        S.koppelDrukKnoppen,
        S.koppelKnoppenTeLaat,
        S.koppelCertAnders,
        S.koppelGroepWarmtepomp,
        S.koppelGroepWarmtepompUitleg,
        S.koppelGeluktWarmtepomp('1,4'),
        S.koppelGeluktBoiler('44'),
      ]) {
        expect(s, isNotEmpty, reason: lang.name);
        expect(s, isNot(contains('  ')), reason: '${lang.name}: $s');
      }
      expect(S.koppelStapSolarAssistant, contains('SolarAssistant'));
      expect(S.koppelStapSunStrong, contains('PVS'));
      expect(S.koppelWaaromSunStrong, contains('SunStrong'));
      expect(S.koppelStapBosch, contains('K 40 RF'));
      expect(S.koppelStapBosch, contains('WLAN'));
      expect(S.koppelStapBosch, contains('Wireless'));
      expect(S.koppelWaaromBosch, contains('Bosch'));
      expect(S.koppelDrukKnoppen, contains('Wireless'));
      expect(S.koppelGeluktWarmtepomp('1,4'), contains('1,4'));
      expect(S.koppelGeluktBoiler('44'), contains('44'));
      // Never the maker's user name or a password itself.
      for (final s in [S.koppelStapSunStrong, S.koppelWaaromSunStrong]) {
        expect(s, isNot(contains('ssm_owner')), reason: lang.name);
      }
    }
    useLanguage(AppLanguage.nl);
    expect(S.koppelWaaromSunStrong, contains('nooit'));
    expect(S.koppelWaaromBosch, contains('bewaart het niet'));
    useLanguage(AppLanguage.en);
    expect(S.koppelWaaromSunStrong, contains('never shows it'));
    expect(S.koppelWaaromBosch, contains("doesn't store it"));
    useLanguage(AppLanguage.nl);
  });

  group('readerFor', () {
    test('SolarAssistant: the token from the secure storage', () {
      final r = readerFor(_d(DeviceProtocol.solarAssistant))!
          as SecretDeviceReader;
      expect(r.source, 'SolarAssistant');
      // Verbeteringen A4: per link, not per address.
      expect(r.secretKey, 'solar_assistant@$_host');
      final b = r.build('tok') as SolarAssistantReader;
      expect((b.host, b.token), (_host, 'tok'));
    });

    test('SunStrong and Bosch: the stored key and pin', () {
      final s = readerFor(_d(DeviceProtocol.sunStrongPvs))!
          as SecretDeviceReader;
      final pvs = s.build(lanPinnedToSecret('ABC12', 'ab')) as SunStrongPvsReader;
      expect((pvs.password, pvs.pin, pvs.source), ('ABC12', 'ab', 'SunStrong'));
      expect(() => s.build('not json'), throwsA(isA<DeviceException>()));
      final b = readerFor(_d(DeviceProtocol.boschK40))! as SecretDeviceReader;
      final k40 = b.build(lanPinnedToSecret('tok')) as BoschK40Reader;
      expect((k40.token, k40.pin, k40.source), ('tok', null, 'Bosch'));
    });
  });

  test('live: SolarAssistant is a battery; a heat pump adds its own values',
      () {
    final t0 = DateTime.utc(2026, 12, 21, 12);
    final m = LiveService.merge([
      LiveReading(at: t0, source: 'Home Assistant', batterySocPct: 10),
      LiveReading(at: t0, source: 'SolarAssistant', batterySocPct: 77),
      LiveReading(at: t0, source: 'Bosch', heatPumpW: 900, dhwTempC: 47),
      LiveReading(at: t0, source: 'HomeWizard', gridW: 300),
    ]);
    expect(m.batterySocs?.first ?? m.batterySocPct, 77);
    expect((m.heatPumpW, m.dhwTempC, m.gridW), (900.0, 47.0, 300.0));
    // A heat pump alone says nothing on Today's live line yet.
    expect(
        liveLine(LiveReading(at: t0, source: 'Bosch', heatPumpW: 900), t0),
        isNull);
  });
}
