// P1-TELEGRAM: a Homey Energy Dongle and a Chargee Sparky found in the
// wifi (mDNS), and the devices screen that lists them.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/discovery.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/homey_dongle.dart';
import 'package:sunmoment/devices/readers/sparky_local.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

void main() {
  setUp(() => deviceLinkBrands = kDeviceLinkBrands);

  group('search in the wifi', () {
    test('Homey (TXT "p" says the API is on) and Sparky are found', () async {
      final asked = <String>[];
      final found = await discoverP1Dongles(browse: (type) async {
        asked.add(type);
        return switch (type) {
          kHomeyDongleType => const [
              FoundService('192.168.1.30', 80, {'p': '/ws', 'v': '1'}),
              FoundService('192.168.1.31', 80, {'v': '1'}),
            ],
          kSparkyType => const [FoundService('192.168.1.40', 80)],
          _ => const <FoundService>[],
        };
      });
      expect(asked, unorderedEquals([kHomeyDongleType, kSparkyType]));
      expect(found.map((f) => (f.host, f.protocol, f.apiEnabled)), [
        ('192.168.1.30', DeviceProtocol.homeyDongle, true),
        ('192.168.1.31', DeviceProtocol.homeyDongle, false),
        ('192.168.1.40', DeviceProtocol.sparkyLocal, true),
      ]);
      expect(await discoverP1Dongles(homey: false, sparky: false,
          browse: (_) async => fail('no search')), isEmpty);
    });

    testWidgets('the screen lists them; a tap picks the brand and address',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = const Size(800, 4000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      expect(deviceLinkSearchesWifi, isTrue);
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          edit: (c) => c(),
          discover: () async => const [
            FoundDevice('192.168.1.30', 80,
                protocol: DeviceProtocol.homeyDongle),
            FoundDevice('192.168.1.40', 80,
                protocol: DeviceProtocol.sparkyLocal),
          ],
          reader: (_) => null,
          secrets: const DeviceSecrets(),
          live: LiveService(readers: (_) => null),
        ),
      ));
      await t.pump();
      expect(find.text('Homey Energy Dongle · 192.168.1.30'), findsOneWidget);
      expect(find.text('Chargee Sparky / Flint · 192.168.1.40'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('gevonden_192.168.1.40')));
      await t.pump();
      expect(find.text(S.koppelStapSparky), findsOneWidget);
      expect(find.widgetWithText(TextField, '192.168.1.40'), findsOneWidget);
    });
  });
}
