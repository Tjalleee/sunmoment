// Verbeteringen G (G1–G4, 22 December 2026): HomeWizard refused permission
// in writing on 21 December 2026 (internal notes, row
// "HomeWizard P1": "route dicht"). No release build may offer, look for or
// read it; a user who searches for it, or still has an earlier link, gets
// the routes that are allowed and built instead.
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

void main() {
  setUp(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = false;
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
  });

  group('G1: no release path turns HomeWizard on', () {
    test('both HomeWizard keys are refused and not on the green list', () {
      expect(kDeviceLinkRefused,
          {DeviceBrand.homewizard.key, DeviceBrand.homewizardV2.key});
      expect(kDeviceLinkBrands.intersection(kDeviceLinkRefused), isEmpty);
      // What a release build reads: the green list without the refused.
      expect(releaseDeviceLinkBrands,
          kDeviceLinkBrands.difference(kDeviceLinkRefused));
      expect(releaseDeviceLinkBrands.intersection(kDeviceLinkRefused),
          isEmpty);
      expect(() => releaseDeviceLinkBrands.add('homewizard_v1'),
          throwsUnsupportedError);
    });

    test('the register still says no for HomeWizard', () {
      if (!export_io.Directory('../docs').existsSync()) {
        markTestSkipped('needs internal notes that are not in the open export');
        return;
      }
      final reg = File('../docs/koppelen/register.md').readAsLinesSync();
      final row = reg.firstWhere((l) => l.startsWith('| HomeWizard P1 |'));
      expect(row, contains('rood'));
      expect(row, contains('weigert'));
    });

    test('a stored HomeWizard link is not read by the green list', () {
      for (final p in [
        DeviceProtocol.homewizardV1,
        DeviceProtocol.homewizardV2,
      ]) {
        final d = DeviceConfig(
            protocol: p,
            host: '192.168.1.30',
            serial: '5c2fafaabbcc',
            label: 'HomeWizard P1',
            addedAt: '2026-11-10');
        deviceLinkBrands = releaseDeviceLinkBrands;
        expect(deviceBrandAllowed(d), isFalse, reason: p.name);
      }
      deviceLinkBrands = releaseDeviceLinkBrands;
      expect(deviceLinkOffersHomeWizard, isFalse);
      expect(deviceLinkSearchesWifi, isTrue,
          reason: 'Homey and Sparky are still looked for');
    });
  });

  group('G3: the search', () {
    test('words for HomeWizard', () {
      for (final q in [
        'HomeWizard',
        'homewi',
        'Home Wizard P1',
        'home-wizard',
        'Energy Socket',
        'energysocket',
        'HWE-P1',
        ' wizard ',
        // G21: misspelt, and the brand with a product after it.
        'Home Wizzard',
        'homewizard p1 meter',
        'HomeWiz',
      ]) {
        expect(deviceSearchIsHomeWizard(q), isTrue, reason: q);
      }
      for (final q in ['', 'home', 'homey', 'Home Assistant', 'P1', 'socket',
          'energy', 'homevolt']) {
        expect(deviceSearchIsHomeWizard(q), isFalse, reason: q);
      }
    });

    testWidgets('a search for HomeWizard: the allowed routes, as buttons',
        (t) async {
      await _open(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1));
      expect(find.byKey(const ValueKey('koppel_homewizard_hint')), findsNothing);
      await t.enterText(
          find.byKey(const ValueKey('koppel_zoek_merk')), 'HomeWizard');
      await t.pump();
      expect(find.byKey(const ValueKey('koppel_homewizard_hint')),
          findsOneWidget);
      expect(find.text(S.koppelGHomeWizardVraag), findsOneWidget);
      expect(find.text(S.koppelGHomeWizardUitleg), findsOneWidget);
      // Not "no brand found" under it: the hint is the answer.
      expect(find.byKey(const ValueKey('koppel_zoek_geen')), findsNothing);
      for (final b in [...kHomeWizardHubs, ...kHomeWizardP1Readers]) {
        expect(find.byKey(ValueKey('koppel_hw_${b.key}')), findsOneWidget,
            reason: b.name);
      }
      // A button: the search goes, the brand is chosen with its steps.
      await t.tap(find.byKey(
          ValueKey('koppel_hw_${DeviceBrand.smartGateways.key}')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('koppel_homewizard_hint')), findsNothing);
      final field = t.widget<TextField>(
          find.byKey(const ValueKey('koppel_zoek_merk')));
      expect(field.controller!.text, isEmpty);
      expect(find.text(S.koppelStapSmartGateways), findsOneWidget);
    });

    testWidgets('G20: large text on a small phone: the hint fits',
        (t) async {
      t.view.physicalSize = const Size(320, 6000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
          builder: (c, child) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!),
          home: DevicesScreen(
            s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
            edit: (c) => c(),
            discover: () async => const [],
            reader: (_) => null,
            secrets: _Secrets(),
            live: LiveService(readers: (_) => null),
          ),
      ));
      await t.pump();
      await t.enterText(
          find.byKey(const ValueKey('koppel_zoek_merk')), 'homewizard');
      await t.pump();
      expect(find.byKey(const ValueKey('koppel_homewizard_hint')),
          findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('a build that offers HomeWizard (debug): no hint', (t) async {
      deviceLinkBrands = {for (final b in DeviceBrand.values) b.key};
      await _open(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1));
      await t.enterText(
          find.byKey(const ValueKey('koppel_zoek_merk')), 'HomeWizard');
      await t.pump();
      expect(find.byKey(const ValueKey('koppel_homewizard_hint')), findsNothing);
    });
  });

  testWidgets('G4: an earlier HomeWizard link shows the hint once',
      (t) async {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..devices = DevicesConfig([
        DeviceConfig(
            protocol: DeviceProtocol.homewizardV1,
            host: '192.168.1.30',
            label: 'HomeWizard P1',
            addedAt: '2026-11-10'),
      ]);
    await _open(t, s);
    expect(find.text(S.koppelMerkNietInProef), findsOneWidget);
    expect(find.byKey(const ValueKey('koppel_homewizard_hint')),
        findsOneWidget);
    // Searching for it too: still one hint.
    await t.enterText(
        find.byKey(const ValueKey('koppel_zoek_merk')), 'homewizard');
    await t.pump();
    expect(find.byKey(const ValueKey('koppel_homewizard_hint')),
        findsOneWidget);
  });

  test('G3: the names stay names in every language', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.koppelGHomeWizardVraag, contains('HomeWizard'), reason: l.name);
      expect(s.koppelGHomeWizardVraag, contains('Energy Socket'),
          reason: l.name);
      for (final name in ['HomeWizard', 'Home Assistant', 'evcc']) {
        expect(s.koppelGHomeWizardUitleg, contains(name), reason: l.name);
      }
      expect(s.koppelGHomeWizardAndere, contains('P1'), reason: l.name);
    }
  });
}

Future<void> _open(WidgetTester t, Settings s) async {
  // Tall enough that the hint and the search are built at once.
  t.view.physicalSize = const Size(1000, 6000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    home: DevicesScreen(
      s: s,
      edit: (c) => c(),
      discover: () async => const [],
      reader: (_) => null,
      secrets: _Secrets(),
      live: LiveService(readers: (_) => null),
    ),
  ));
  await t.pump();
}

class _Secrets extends DeviceSecrets {
  _Secrets();
  @override
  Future<void> delete(String key) async {}
}
