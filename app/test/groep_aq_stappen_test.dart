// Group AQ: the steps say where to turn it on in the maker's own menu words.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

Future<void> _open(WidgetTester t, DeviceBrand b) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(400, 14000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    home: DevicesScreen(
      key: UniqueKey(),
      s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
      edit: (c) => c(),
      discover: () async => const [],
      reader: (_) => null,
      secrets: const DeviceSecrets(),
      live: LiveService(readers: (_) => null),
    ),
  ));
  await t.pump();
  final tile = find.byKey(ValueKey('merk_${b.key}'));
  final more = find.byKey(const ValueKey('koppel_groep_gevorderden'));
  if (tile.evaluate().isEmpty && more.evaluate().isNotEmpty) {
    await t.tap(more);
    await t.pumpAndSettle();
  }
  await t.tap(tile);
  await t.pumpAndSettle();
  final self = find.byKey(const ValueKey('koppel_modbus_zelf'));
  if (self.evaluate().isNotEmpty) {
    await t.tap(self);
    await t.pumpAndSettle();
  }
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = false;
  });
  tearDown(() => deviceLinkWarningsEnabled = kDeviceLinkWarnings);

  testWidgets('each brand with a known menu shows it under its steps',
      (t) async {
    for (final e in kDeviceMenuPaths.entries) {
      expect(DeviceBrand.offered, contains(e.key));
      await _open(t, e.key);
      expect(find.text(S.aqKoppelMenu(e.value)), findsOneWidget,
          reason: e.key.name);
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('no menu known: no line; Shelly: the address first', (t) async {
    await _open(t, DeviceBrand.shelly);
    expect(find.byKey(const ValueKey('koppel_menu')), findsNothing);
    expect(find.text('${S.aqKoppelStapAdres} ${S.koppelStapShelly}'),
        findsOneWidget);
  });

  test('the menu words stay as they are in every language', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l).aqKoppelMenu('Local API → HTTP');
      expect(s, contains('Local API → HTTP'));
      expect(s.length, greaterThan(20));
    }
  });
}
