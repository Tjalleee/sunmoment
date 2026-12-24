// KOPPEL-CLOUD (21 December 2026, internal notes): Fox ESS,
// SENEC.Connect and Victron VRM on the devices screen: their own group,
// "Werkt via internet", no address to type, the user's own key into the
// secure storage, the server choice (Fox ESS), choosing the installation
// (VRM), and the words for a key that no longer works. A cloud route with
// the user's own key, test builds only.
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart'
    show
        deviceLinkPublic,
        deviceLinkBrands,
        deviceLinkWarningsEnabled,
        kDeviceLinkBrands,
        kDeviceLinkForAll,
        kDeviceLinkWarnings;
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/cloud_http.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/victron_vrm.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

class _Fake implements DeviceReader {
  _Fake(this.source, this.make);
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
    await t.scrollUntilVisible(f, 100, scrollable: list, maxScrolls: 120);
  } on StateError {
    await t.scrollUntilVisible(f, -100, scrollable: list, maxScrolls: 120);
  }
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await _show(t, f);
  await t.ensureVisible(f);
  await t.pump();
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

  Widget screen(Settings s, List<DeviceConfig> asked,
          {LiveReading Function(DeviceConfig)? reading,
          DeviceException? Function(DeviceConfig)? fail,
          LiveService? live}) =>
      MaterialApp(
        home: DevicesScreen(
          s: s,
          edit: (c) => c(),
          discover: () async => const [],
          reader: (d) {
            asked.add(d);
            return _Fake(d.protocol?.brand ?? 'x', () {
              if (fail?.call(d) case final e?) throw e;
              return reading?.call(d) ??
                  LiveReading(
                      source: d.protocol?.brand ?? 'x',
                      at: DateTime.now(),
                      gridW: -2300);
            });
          },
          live: live ?? LiveService(readers: (_) => null),
        ),
      );

  Settings settings() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

  test('on the list, for everyone since 23 December 2026', () {
    expect(kDeviceLinkForAll, isTrue);
    expect(kDeviceLinkBrands,
        containsAll(['foxEssCloud', 'senecConnect', 'victronVrm']));
    for (final b in [
      DeviceBrand.foxEssCloud,
      DeviceBrand.senecConnect,
      DeviceBrand.victronVrm,
    ]) {
      expect(b.cloud, isTrue);
      expect(b.secretKind, DeviceSecretKind.cloudKey);
      expect(b.secretKind.needed, isTrue);
      expect(isCloudHost(b.cloudHost()), isTrue);
      expect(b.modbus, isFalse);
    }
    // The local Victron route stays, and stays local.
    expect(DeviceBrand.victron.cloud, isFalse);
    expect(DeviceBrand.offered, contains(DeviceBrand.victron));
  });

  testWidgets('Fox ESS: its own group, via the internet, the key in the '
      'secure storage, the server chosen', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final asked = <DeviceConfig>[];
    final s = settings();
    final live = LiveService(readers: (_) => null);
    addTearDown(live.stop);
    await t.pumpWidget(screen(s, asked, live: live));
    await t.pump();
    await _show(t, find.byKey(const ValueKey('koppel_groep_cloud')));
    expect(_text(t, 'koppel_groep_cloud'), S.koppelGroepCloud);
    await _show(t, find.byKey(const ValueKey('koppel_groep_uitleg_cloud')));
    expect(_text(t, 'koppel_groep_uitleg_cloud'), S.koppelGroepCloudUitleg);
    await _tap(t, 'merk_foxEssCloud');
    await _show(t, find.byKey(const ValueKey('koppel_via_internet')));
    expect(_text(t, 'koppel_via_internet'), S.koppelWerktViaInternet);
    expect(S.koppelWerktViaInternet, contains('internet'));
    expect(_text(t, 'koppel_klaar'), S.koppelKlaarCloud('Fox ESS'));
    expect(find.text(S.koppelStapFoxEss), findsOneWidget);
    // No address: the maker's server is fixed.
    expect(find.byKey(const ValueKey('koppel_ip')), findsNothing);
    // Without a key: nothing is read.
    await _tap(t, 'koppel_test');
    expect(asked, isEmpty);
    expect(_text(t, 'koppel_uitkomst'), S.koppelSleutelNodig);
    await _tap(t, 'koppel_server_$kFoxEssHostUs');
    await _type(t, 'koppel_cloud_sleutel', '  my-api-key  ');
    await _tap(t, 'koppel_test');
    await t.pump();
    final d = asked.single;
    expect(d.protocol, DeviceProtocol.foxEssCloud);
    expect(d.host, kFoxEssHostUs);
    expect(await const DeviceSecrets().read(asked.last.secretKey), 'my-api-key');
    expect(_text(t, 'koppel_uitkomst'), S.koppelGeluktTerug('2,3'));
    // The key is never shown.
    expect(
        t
            .widgetList<Text>(find.byType(Text))
            .any((w) => (w.data ?? '').contains('my-api-key')),
        isFalse);
    await _tap(t, 'koppel_bewaar');
    final saved = s.devices.usable.single;
    expect(saved.protocol, DeviceProtocol.foxEssCloud);
    expect(saved.host, kFoxEssHostUs);
    expect(saved.toJson().toString(), isNot(contains('my-api-key')));
    live.stop();
  });

  testWidgets('"Waarom?": from the maker straight to this phone, no server '
      'of ours, the key only here', (t) async {
    // The public form: no testers' notice in front of the steps.
    deviceLinkPublic = true;
    await t.pumpWidget(screen(settings(), []));
    await t.pump();
    await _tap(t, 'merk_senecConnect');
    expect(find.text(S.koppelWaaromZo), findsOneWidget);
    await _tap(t, 'koppel_waarom');
    await t.pump(const Duration(seconds: 1));
    expect(_text(t, 'koppel_waarom_tekst'), S.koppelWaaromCloud('SENEC'));
    expect(S.koppelWaaromCloud('SENEC'), contains('geen server van ons'));
    expect(S.koppelWaaromCloud('SENEC'), contains('beveiligde opslag'));
    useLanguage(AppLanguage.en);
    expect(S.koppelWaaromCloud('SENEC'), contains('no server of ours'));
  });

  testWidgets('Victron VRM: several installations, the user picks one',
      (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final asked = <DeviceConfig>[];
    await t.pumpWidget(screen(settings(), asked,
        fail: (d) => d.field == null ? const VictronChooseSite([11, 22]) : null,
        reading: (d) => LiveReading(
            source: 'Victron', at: DateTime.now(), batterySocPct: 80)));
    await t.pump();
    await _tap(t, 'merk_victronVrm');
    expect(find.text(S.koppelStapVictronVrm), findsOneWidget);
    await _type(t, 'koppel_cloud_sleutel', 'vrm-token');
    await _tap(t, 'koppel_test');
    await t.pump();
    expect(_text(t, 'koppel_uitkomst'), S.koppelKiesInstallatie);
    expect(find.byKey(const ValueKey('koppel_bewaar')), findsNothing);
    await _tap(t, 'koppel_site_22');
    await _tap(t, 'koppel_test');
    await t.pump();
    expect(asked.last.host, kVictronVrmHost);
    expect(asked.last.field, '22');
    expect(_text(t, 'koppel_uitkomst'), S.koppelGeluktBatterij(80));
  });

  testWidgets('a key that no longer works, a server that does not answer: '
      'words for the internet, not for the home wifi', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    var fault = DeviceFault.expired;
    await t.pumpWidget(screen(settings(), [],
        fail: (_) => DeviceException(fault)));
    await t.pump();
    await _tap(t, 'merk_senecConnect');
    await _type(t, 'koppel_cloud_sleutel', 'k');
    await _tap(t, 'koppel_test');
    await t.pump();
    expect(_text(t, 'koppel_uitkomst'), S.koppelCloudSleutelWeg('SENEC'));
    fault = DeviceFault.unreachable;
    await _type(t, 'koppel_cloud_sleutel', 'k2');
    await _tap(t, 'koppel_test');
    await t.pump();
    expect(_text(t, 'koppel_uitkomst'), S.koppelCloudNietBereikbaar);
    expect(_text(t, 'koppel_uitkomst'), isNot(contains('IP')));
  });

  testWidgets('the cloud brands come after the local groups', (t) async {
    await t.pumpWidget(screen(settings(), []));
    await t.pump();
    await _show(t, find.byKey(const ValueKey('merk_victronVrm')));
    final cloudY =
        t.getTopLeft(find.byKey(const ValueKey('koppel_groep_cloud'))).dy;
    final vrmY = t.getTopLeft(find.byKey(const ValueKey('merk_victronVrm'))).dy;
    expect(vrmY, greaterThan(cloudY));
  });
}
