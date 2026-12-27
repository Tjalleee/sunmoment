// A move with linked devices: Settings asks whether they come along.
// Keeping them is the default; removing takes the links and their keys,
// and "Ongedaan maken" brings both back.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/moved_links.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/settings_screen.dart';

import 'helpers_settings.dart';

final _meter = DeviceConfig(
    protocol: DeviceProtocol.homeAssistant,
    host: '192.168.1.5',
    label: 'Home Assistant',
    addedAt: '2026-12-01');
final _inverter = DeviceConfig(
    protocol: DeviceProtocol.froniusSolarApi,
    host: '192.168.1.20',
    label: 'Fronius',
    addedAt: '2026-12-01');

Settings _home({bool panels = true, bool linked = true}) => Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: panels,
      panels: 10,
      timersConfirmed: true,
      applianceIds: {'wasmachine'},
    )..devices =
        linked ? DevicesConfig([_meter, _inverter]) : DevicesConfig.empty;

Finder _key(String k) => find.byKey(ValueKey(k));

Future<void> _open(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1080, 14000);
  t.view.devicePixelRatio = 2.6;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      home: SettingsScreen(settings: s)));
  await t.pumpAndSettle();
  await openSettingsGroups(t);
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, String k) async {
  await t.tap(_key(k));
  await t.pumpAndSettle();
}

Future<String?> _secret(WidgetTester t) async =>
    await t.runAsync<String?>(() => const DeviceSecrets().read(_meter.secretKey));

/// Another town from the picker.
Future<void> _pickTown(WidgetTester t) async {
  final p = Country.nl.places.firstWhere((p) => p.name == 'Rotterdam');
  t.widget<PlacePicker>(find.byType(PlacePicker)).onSelected(p);
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    FlutterSecureStorage.setMockInitialValues({
      '$kDeviceSecretsPrefix${_meter.secretKey}': 'token',
    });
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
        const MethodChannel('dexterous.com/flutter/local_notifications'),
        (call) async => call.method == 'initialize' ? true : null);
    m.setMockMethodCallHandler(
        const MethodChannel('app.sunmoment/widget'), (call) async => null);
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    LiveService.instance.stop();
    usePlaceZone(null);
  });

  testWidgets('another town, "Koppelingen houden": nothing goes', (t) async {
    final s = _home();
    await _open(t, s);
    await _pickTown(t);
    await _tap(t, 'zelfde_panelen');
    expect(find.text(S.verhuisKoppelVraag), findsOneWidget);
    expect(find.textContaining('Home Assistant'), findsWidgets);
    expect(find.textContaining('Fronius'), findsWidgets);
    await _tap(t, 'verhuis_koppel_houd');
    expect(s.placeName, 'Rotterdam');
    expect(s.devices.items, hasLength(2));
    expect(await _secret(t), 'token');
  });

  testWidgets('closed without an answer: the move goes on, the links stay',
      (t) async {
    final s = _home();
    await _open(t, s);
    await _pickTown(t);
    await _tap(t, 'zelfde_panelen');
    await t.tapAt(const Offset(2, 2));
    await t.pumpAndSettle();
    expect(find.text(S.verhuisKoppelVraag), findsNothing);
    expect(s.placeName, 'Rotterdam');
    expect(s.devices.items, hasLength(2));
    expect(await _secret(t), 'token');
  });

  testWidgets('within the same town, "Koppelingen wissen": links and keys '
      'go; undo brings both back', (t) async {
    final s = _home();
    await _open(t, s);
    await _tap(t, 'verhuisd');
    await _tap(t, 'ander_dak');
    await _tap(t, 'verhuis_koppel_weg');
    expect(s.devices.items, isEmpty);
    expect(await _secret(t), isNull);
    final stored = await t.runAsync(Settings.load);
    expect(stored?.devices.items ?? const [], isEmpty);
    await t.tap(find.text(S.ongedaanMaken));
    await t.pumpAndSettle();
    expect([for (final d in s.devices.items) d.label],
        ['Home Assistant', 'Fronius']);
    expect(await _secret(t), 'token');
    LiveService.instance.stop();
    await t.pump(const Duration(minutes: 1));
  });

  testWidgets('the question about the roof closed: nothing changes, no '
      'second question', (t) async {
    final s = _home();
    await _open(t, s);
    await _tap(t, 'verhuisd');
    await t.tapAt(const Offset(2, 2));
    await t.pumpAndSettle();
    expect(find.text(S.verhuisKoppelVraag), findsNothing);
    expect(s.devices.items, hasLength(2));
  });

  testWidgets('without panels a linked meter is asked about too', (t) async {
    final s = _home(panels: false);
    await _open(t, s);
    await _pickTown(t);
    await _tap(t, 'plan_verandert_ja');
    expect(find.text(S.verhuisKoppelVraag), findsOneWidget);
    await _tap(t, 'verhuis_koppel_weg');
    expect(s.devices.items, isEmpty);
  });

  testWidgets('another country and then the own town there: asked once',
      (t) async {
    final s = _home();
    await _open(t, s);
    t.widget<CountryPicker>(find.byType(CountryPicker)).onChanged('BE');
    await t.pumpAndSettle();
    await _tap(t, 'zelfde_panelen');
    expect(find.text(S.verhuisKoppelVraag), findsOneWidget);
    await _tap(t, 'verhuis_koppel_houd');
    expect(s.country, Country.be);
    final gent = Country.be.places.firstWhere((p) => p.name != s.placeName);
    t.widget<PlacePicker>(find.byType(PlacePicker)).onSelected(gent);
    await t.pumpAndSettle();
    expect(find.text(S.verhuisKoppelVraag), findsNothing);
    expect(s.placeName, gent.name);
    expect(s.devices.items, hasLength(2));
  });

  testWidgets('nothing linked, or linking not in this build: no question',
      (t) async {
    final s = _home(linked: false);
    await _open(t, s);
    await _tap(t, 'verhuisd');
    await _tap(t, 'zelfde_panelen');
    expect(find.text(S.verhuisKoppelVraag), findsNothing);

    deviceLinkOn = false;
    addTearDown(() => deviceLinkOn = kDeviceLink);
    expect(MovedLinks.of(_home()), isNull);
  });

  test('links of a newer app are left alone', () {
    final s = _home()
      ..devices = DevicesConfig.fromJson({
        'v': kDevicesVersion + 1,
        'items': [_meter.toJson()],
      });
    expect(s.devices.readOnly, isTrue);
    expect(MovedLinks.of(s), isNull);
  });

  test('a device linked since the move stays on undo', () async {
    final s = _home();
    final l = MovedLinks.of(s)!..remove(s);
    final other = DeviceConfig(
        protocol: DeviceProtocol.froniusSolarApi,
        host: '192.168.1.77',
        label: 'Nieuw',
        addedAt: '2026-12-20');
    s.devices = s.devices.withDevice(other);
    l.restore(s);
    expect({for (final d in s.devices.items) d.label},
        {'Home Assistant', 'Nieuw'});
    LiveService.instance.stop();
  });
}
