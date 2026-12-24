// KOPPEL-WERELD (20 December 2026): the key, password or login a brand
// needs is typed on the devices screen, goes to the secure storage under
// the link's key before the test, and the reader reads it from there.
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart'
    show
        deviceLinkBrands,
        deviceLinkWarningsEnabled,
        kDeviceLinkBrands,
        kDeviceLinkWarnings;
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/secret_reader.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

class _Fixed implements DeviceReader {
  _Fixed(this.source);
  @override
  final String source;
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async =>
      LiveReading(source: source, at: DateTime.now(), gridW: 450);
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

void main() {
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
            return _Fixed(d.protocol?.brand ?? "x");
          },
          live: LiveService(readers: (_) => null),
        ),
      );

  testWidgets('Home Assistant: no token, no test; a token is stored',
      (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final asked = <DeviceConfig>[];
    await t.pumpWidget(screen(asked));
    await t.pump();
    await _tap(t, 'merk_homeAssistant');
    await t.pump();
    await _type(t, 'koppel_ip', '192.168.1.40');
    await _show(t, find.byKey(const ValueKey('koppel_sleutel')));
    expect(find.byKey(const ValueKey('koppel_sleutel')), findsOneWidget);
    expect(find.byKey(const ValueKey('koppel_gebruiker')), findsNothing);
    await _tap(t, 'koppel_test');
    await t.pump();
    await t.pump();
    expect(find.text(S.koppelSleutelNodig), findsOneWidget);
    expect(asked, isEmpty);

    await _type(t, 'koppel_sleutel', '  abc.def.ghi  ');
    await _tap(t, 'koppel_test');
    await t.pump();
    await t.pump();
    expect(asked, hasLength(1));
    expect(asked.single.protocol, DeviceProtocol.homeAssistant);
    expect(await const DeviceSecrets().read(asked.single.secretKey),
        'abc.def.ghi');
  });

  testWidgets('Sessy: user name and password go together as a login',
      (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final asked = <DeviceConfig>[];
    await t.pumpWidget(screen(asked));
    await t.pump();
    await _tap(t, 'merk_sessy');
    await t.pump();
    await _type(t, 'koppel_ip', '192.168.1.41');
    await _type(t, 'koppel_gebruiker', 'ABCD1234');
    await _type(t, 'koppel_sleutel', 'geheim');
    await _tap(t, 'koppel_test');
    await t.pump();
    await t.pump();
    expect(asked, hasLength(1));
    final login = deviceLoginFromSecret(
        await const DeviceSecrets().read(asked.single.secretKey));
    expect(login?.user, 'ABCD1234');
    expect(login?.password, 'geheim');
  });

  testWidgets('Tasmota: the password is optional; the value path is kept',
      (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final asked = <DeviceConfig>[];
    await t.pumpWidget(screen(asked));
    await t.pump();
    await _tap(t, 'merk_tasmota');
    await t.pump();
    await _type(t, 'koppel_ip', '192.168.1.42');
    await _type(t, 'koppel_meetwaarde', 'SML.Power_curr');
    await _tap(t, 'koppel_test');
    await t.pump();
    await t.pump();
    expect(asked, hasLength(1));
    expect(asked.single.field, 'SML.Power_curr');
    expect(await const DeviceSecrets().read(asked.single.secretKey), isNull);
  });

  test('every new brand has steps and a known secret kind', () {
    useLanguage(AppLanguage.nl);
    for (final b in DeviceBrand.values) {
      expect(b.title, isNotEmpty);
      // Needed kinds are only the ones the maker requires.
      if (b.secretKind.needed) {
        expect(
            {'homeAssistant', 'peblar', 'homevolt', 'sessy', 'sessyP1',
                'powerfox', 'fritz',
                // KOPPEL-H2 (21 December 2026): a token, the serial
                // number, the label password once for a token.
                'solarAssistant', 'sunStrong', 'boschK40',
                // KOPPEL-CLOUD (21 December 2026): the user's own key for
                // the maker's server.
                'foxEssCloud', 'senecConnect', 'victronVrm'},
            contains(b.key),
            reason: b.key);
      }
    }
  });

  test('installer route: the steps ask the installer, no default password',
      () {
    for (final lang in [AppLanguage.nl, AppLanguage.en]) {
      useLanguage(lang);
      for (final s in [
        S.koppelStapSma,
        S.koppelStapKostal,
        S.koppelStapSungrow,
        S.koppelStapSolarEdge,
        S.koppelStapKebaP30,
        // KOPPEL-H (21 December 2026): MENNEKES through the electrician.
        S.koppelStapMennekes,
      ]) {
        expect(s.toLowerCase(), anyOf(contains('installateur'),
            contains('installer')));
        expect(s.toLowerCase(), isNot(contains('0000')));
        expect(s.toLowerCase(), isNot(contains('1111')));
      }
    }
  });
}
