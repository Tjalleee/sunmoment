// K9 (23 December 2026): step 5 of internal notes
// on the devices screen, for the day linking is public ([deviceLinkPublic]):
// the independence line under the brands (§6.2, step 5.2), the hint
// "Koppel alleen een apparaat dat van jou is …" with "Verder" (5.3), the
// folded group "Voor gevorderden" with its warnings (5.4), the label "Nieuw –
// nog weinig getest met dit merk" per brand (owner), the guarantee line per
// brand (5.7) and "genoeg voor de wasmachine" in the live line (5.10).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/k9_koppel_openbaar_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';
import 'package:sunmoment/ui/today/live_line.dart';

/// The brands of [kDeviceLinkBrands] that the public form only offers
/// under "Voor gevorderden": Modbus, and the interfaces without a password
/// (deviceProtocolOpen, sources in ui/devices_screen.dart).
const _advanced = {
  // Modbus TCP.
  'sma', 'solarEdge', 'kostal', 'victron', 'sungrow', 'goodwe', 'anker',
  'kebaP40', 'ecoflow', 'bluetti', 'bluettiMeter', 'kostalKsem', 'solakon',
  'mennekes',
  // Another interface without a password.
  'kebaP30', 'youless', 'goE', 'goEController', 'nrgkick', 'indevolt', 'sunEnergyXt',
};

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
    deviceLinkPublic = true;
    SharedPreferences.setMockInitialValues({});
    debugAllowLoopback = true;
  });
  tearDown(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
    deviceLinkPublic = kDeviceLinkForAll;
    debugAllowLoopback = false;
  });

  group('the switch', () {
    test('the public form follows kDeviceLinkForAll (on since the release of 23 December 2026)', () {
      expect(kDeviceLinkForAll, isTrue);
      deviceLinkPublic = kDeviceLinkForAll;
      expect(deviceLinkPublic, isTrue);
    });
  });

  group('step 5.4: which brands are for advanced users', () {
    test('every brand on the green list, Modbus or open, and no other', () {
      final got = {
        for (final b in DeviceBrand.values)
          if (kDeviceLinkBrands.contains(b.key) && deviceBrandAdvanced(b))
            b.key,
      };
      expect(got, _advanced);
      // The plain HTTP and cloud brands with a login or a token stay in
      // the main list.
      for (final b in [
        DeviceBrand.fronius,
        DeviceBrand.shelly,
        DeviceBrand.homeAssistant,
        DeviceBrand.solarAssistant,
        DeviceBrand.foxEssCloud,
        DeviceBrand.boschK40,
      ]) {
        expect(deviceBrandAdvanced(b), isFalse, reason: b.key);
      }
    });

    testWidgets('public: folded at the end; a tap opens it', (t) async {
      await _open(t, _settings());
      expect(_rowKeys(t), isNot(contains('merk_victron')));
      expect(_rowKeys(t), contains('merk_fronius_solar_api'));
      // No advanced brand in the open list.
      for (final k in _advanced) {
        expect(_rowKeys(t), isNot(contains('merk_$k')), reason: k);
      }
      // The group comes after every other group.
      final keys = _rowKeys(t);
      final at = keys.indexOf('koppel_groep_gevorderden');
      expect(at, greaterThan(keys.indexOf('koppel_groep_cloud')));
      await _tap(t, 'koppel_groep_gevorderden');
      await t.pumpAndSettle();
      expect(find.text(S.koppelGevorderden), findsOneWidget);
      expect(find.text(S.koppelGevorderdenUitleg), findsOneWidget);
      for (final k in _advanced) {
        expect(_rowKeys(t), contains('merk_$k'), reason: k);
      }
      // Closed again.
      await _tap(t, 'koppel_groep_gevorderden');
      await t.pumpAndSettle();
      expect(_rowKeys(t), isNot(contains('merk_victron')));
    });

    testWidgets('public: a search opens the group for what it finds',
        (t) async {
      await _open(t, _settings());
      await t.enterText(
          find.byKey(const ValueKey('koppel_zoek_merk')), 'victron');
      await t.pump();
      expect(_rowKeys(t), contains('merk_victron'));
      expect(_rowKeys(t), contains('koppel_groep_gevorderden'));
    });

    testWidgets('test version: one list, no group', (t) async {
      deviceLinkPublic = false;
      await _open(t, _settings());
      expect(_rowKeys(t), isNot(contains('koppel_groep_gevorderden')));
      expect(_rowKeys(t), contains('merk_victron'));
      expect(_rowKeys(t), contains('merk_goE'));
    });

    testWidgets('Modbus brand in the group: the Modbus warning first',
        (t) async {
      await _open(t, _settings());
      await _tap(t, 'koppel_groep_gevorderden');
      await t.pumpAndSettle();
      await _tap(t, 'merk_victron');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('koppel_modbus_waarschuwing')),
          findsOneWidget);
      expect(find.text(S.koppelModbusWaarschuwing), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('koppel_modbus_zelf')));
      await t.pumpAndSettle();
      expect(find.text(S.koppelStapVictron), findsOneWidget);
    });

    testWidgets('go-e: the warning for an interface without a password',
        (t) async {
      await _open(t, _settings());
      await _tap(t, 'koppel_groep_gevorderden');
      await t.pumpAndSettle();
      await _tap(t, 'merk_goE');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('koppel_open_waarschuwing')),
          findsOneWidget);
      expect(find.text(S.koppelOpenWaarschuwing), findsOneWidget);
      expect(find.text(S.koppelModbusWaarschuwing), findsNothing);
      await t.tap(find.byKey(const ValueKey('koppel_modbus_niet_nu')));
      await t.pumpAndSettle();
      expect(find.text(S.koppelStapGoE), findsNothing);
      await _tap(t, 'merk_goE');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('koppel_modbus_zelf')));
      await t.pumpAndSettle();
      expect(find.text(S.koppelStapGoE), findsOneWidget);
    });

    testWidgets('the warning for an open interface also in test versions',
        (t) async {
      deviceLinkPublic = false;
      await _open(t, _settings());
      await _tap(t, 'merk_nrgkick');
      await t.pumpAndSettle();
      expect(find.text(S.koppelOpenWaarschuwing), findsOneWidget);
    });

    testWidgets('Ontkoppel an open interface: turn it off yourself',
        (t) async {
      final s = _settings()
        ..devices = DevicesConfig([
          DeviceConfig(
              protocol: DeviceProtocol.goE,
              host: '192.168.1.41',
              label: 'go-e',
              addedAt: '2026-12-23'),
        ]);
      await _open(t, s, secrets: _Secrets());
      await t.tap(find.byKey(const ValueKey('ontkoppel_192.168.1.41')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('ontkoppel_ja')));
      await t.pump();
      await t.pump();
      expect(find.text(S.koppelOpenUit), findsOneWidget);
      expect(find.text(S.koppelModbusUit), findsNothing);
    });
  });

  group('step 5.3: the hint before the first link', () {
    testWidgets('public: once, with Verder, no testers\' notice',
        (t) async {
      var reads = 0;
      await _open(t, _settings(), reader: (_) => _Fixed(() => reads++));
      await _tap(t, 'merk_fronius_solar_api');
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '127.0.0.1');
      await t.pump();
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('koppel_eigen_aanwijzing')),
          findsOneWidget);
      expect(find.text(S.koppelAlleenEigen), findsOneWidget);
      expect(find.text(S.koppelTesterMededeling), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(reads, 0, reason: 'nothing is read before "Verder"');
      await t.tap(find.byKey(const ValueKey('koppel_eigen_verder')));
      await t.pumpAndSettle();
      expect(reads, 1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(kDeviceOwnNoticeKey), isTrue);
      expect(prefs.getBool(kDeviceTrialNoticeKey), isNull);
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(find.text(S.koppelAlleenEigen), findsNothing);
      expect(reads, 2);
    });

    testWidgets('public: closed without Verder, no test, not stored',
        (t) async {
      var reads = 0;
      await _open(t, _settings(), reader: (_) => _Fixed(() => reads++));
      await _tap(t, 'merk_fronius_solar_api');
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '127.0.0.1');
      await t.pump();
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      expect(reads, 0);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(kDeviceOwnNoticeKey), isNull);
    });

    testWidgets('test version: the testers\' notice stays', (t) async {
      deviceLinkPublic = false;
      await _open(t, _settings(), reader: (_) => _Fixed(() {}));
      await _tap(t, 'merk_fronius_solar_api');
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '127.0.0.1');
      await t.pump();
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(find.text(S.koppelTesterMededeling), findsOneWidget);
      expect(find.text(S.koppelAlleenEigen), findsNothing);
    });
  });

  group('new and little tested', () {
    testWidgets('said once above the list, not under every brand; the '
        'explanation at the test', (t) async {
      await _open(t, _settings());
      expect(find.byKey(const ValueKey('koppel_proef_alle')), findsNothing);
      expect(find.text(S.koppelNieuwLabel), findsOneWidget);
      expect(
          t.getTopLeft(find.byKey(const ValueKey('koppel_nieuw'))).dy,
          lessThan(t
              .getTopLeft(find.byKey(const ValueKey('koppel_zoek_merk')))
              .dy));
      expect(S.koppelNieuwLabel,
          'Koppelen is nieuw en nog weinig getest. De test laat meteen zien '
          'of het bij jou werkt.');
      await _show(t, 'merk_fronius_solar_api');
      expect(
          t
              .widget<ListTile>(
                  find.byKey(const ValueKey('merk_fronius_solar_api')))
              .subtitle,
          isNull);
      // The sentence that says why, under the brand the user tapped.
      expect(find.byKey(const ValueKey('koppel_nieuw_uitleg')), findsNothing);
      await _tap(t, 'merk_fronius_solar_api');
      await t.pumpAndSettle();
      expect(find.text(S.koppelNieuwUitleg), findsOneWidget);
    });

    testWidgets('a brand with a linked device here: no "not confirmed yet"; '
        'another brand still says so', (t) async {
      final s = _settings()
        ..devices = DevicesConfig([
          DeviceConfig(
              protocol: DeviceProtocol.froniusSolarApi,
              host: '192.168.1.20',
              label: 'Fronius',
              addedAt: '2026-12-01')
        ]);
      await _open(t, s);
      await _tap(t, 'merk_fronius_solar_api');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('koppel_ip')), findsOneWidget);
      expect(find.byKey(const ValueKey('koppel_nieuw_uitleg')), findsNothing);
      await _tap(t, 'merk_homeAssistant');
      await t.pumpAndSettle();
      expect(find.text(S.koppelNieuwUitleg), findsOneWidget);
    });

    test('no "beta" in any language; one sentence of explanation', () {
      for (final f in _arbs()) {
        final j = _arb(f);
        final label = (j['koppelNieuwLabel'] as String).toLowerCase();
        for (final w in ['bèta', 'beta', 'béta', 'beeta', 'בטא', 'ベータ',
            'بيتا', 'βήτα']) {
          expect(label, isNot(contains(w)), reason: f.path);
        }
        final why = j['koppelNieuwUitleg'] as String;
        // One sentence: only the full stop at the end (Japanese: one 。).
        final stops = RegExp(r'[.。](\s|$)').allMatches(why).length;
        expect(stops, 1, reason: '${f.path}: $why');
      }
    });
  });

  group('step 5.7: the guarantee line', () {
    test('a maker\'s own line only where the maker states one', () {
      String w(DeviceBrand b) => deviceWarrantyText(b);
      expect(w(DeviceBrand.kostal),
          '${S.koppelGarantieKostal}${S.zinTussen}${S.koppelGarantieMaker}');
      expect(w(DeviceBrand.anker), startsWith(S.koppelGarantieAnker));
      expect(w(DeviceBrand.victron), startsWith(S.koppelGarantieVictron));
      expect(w(DeviceBrand.fritz), startsWith(S.koppelGarantieFritz));
      expect(w(DeviceBrand.sunStrong), startsWith(S.koppelGarantieSunStrong));
      expect(w(DeviceBrand.homevolt), startsWith(S.koppelGarantieHomevolt));
      expect(w(DeviceBrand.openDtu), startsWith(S.koppelGarantieOpenDtu));
      // The Bosch gateway gets a token from the app: its own line.
      expect(w(DeviceBrand.boschK40), S.koppelGarantieBosch);
      for (final b in [
        DeviceBrand.fronius,
        DeviceBrand.shelly,
        DeviceBrand.sma,
        DeviceBrand.victronVrm,
        DeviceBrand.kostalKsem,
      ]) {
        expect(w(b), S.koppelGarantieAlgemeen, reason: b.key);
      }
    });

    test('never "verandert niets aan je apparaat" (advice §6.5)', () {
      for (final f in _arbs().where((f) =>
          f.path.endsWith('app_nl.arb') || f.path.endsWith('app_en.arb'))) {
        final j = _arb(f);
        for (final k in j.keys.where((k) => k.startsWith('koppelGarantie'))) {
          final v = (j[k] as String).toLowerCase();
          expect(v, isNot(contains('verandert niets')), reason: k);
          expect(v, isNot(contains('changes nothing')), reason: k);
          expect(v, isNot(contains('wettelijke rechten')), reason: k);
        }
      }
    });

    testWidgets('under the steps of the chosen brand', (t) async {
      await _open(t, _settings());
      await _tap(t, 'merk_fronius_solar_api');
      await t.pumpAndSettle();
      final line =
          t.widget<Text>(find.byKey(const ValueKey('koppel_garantie')));
      expect(line.data, S.koppelGarantieAlgemeen);
    });
  });

  group('step 5.2: the independence line', () {
    testWidgets('under the brands, in both forms', (t) async {
      for (final public in [true, false]) {
        deviceLinkPublic = public;
        await _open(t, _settings());
        final keys = _rowKeys(t);
        expect(keys.last, 'koppel_onafhankelijk', reason: '$public');
        expect(keys.indexOf('koppel_onafhankelijk'),
            greaterThan(keys.indexOf('koppel_batterij_via')));
        await _tap(t, 'koppel_onafhankelijk');
        expect(find.text(S.koppelOnafhankelijk), findsOneWidget);
        await t.pumpWidget(const SizedBox());
      }
    });

    test('the advice\'s words in Dutch', () {
      expect(
          S.koppelOnafhankelijk,
          'SunMoment is een onafhankelijke app van Gala Apps. De genoemde '
          'fabrikanten hebben de app niet gemaakt, getest of goedgekeurd en '
          'geven er geen hulp bij. De merknamen zijn van hun eigenaren en '
          'staan hier alleen om te zeggen welk apparaat je kunt uitlezen.');
    });
  });

  group('step 5.10: "genoeg voor de wasmachine"', () {
    final now = DateTime.utc(2027, 5, 1, 12);
    String kw(double v) => S.decimal(v, digits: 1);
    final fits = <LiveFit>[
      (name: S.wasmachine, kw: 2.0),
      (name: S.wasdroger, kw: 0.8),
    ];
    LiveReading spare(double w) =>
        LiveReading(at: now, source: 'x', gridW: -w);

    test('names the own appliances the power covers', () {
      expect(liveLineText(spare(2100), now, adviseFits: fits),
          S.liveOverGenoeg(kw(2.1), S.joinNames([S.wasmachine, S.wasdroger])));
      expect(liveLineText(spare(1200), now, adviseFits: fits),
          S.liveOverGenoeg(kw(1.2), S.wasdroger));
      expect(S.liveOverGenoeg('2,1', S.wasmachine),
          'Nu 2,1\u00A0kW over, genoeg voor: Wasmachine.');
    });

    test('too little for any of them: only the power', () {
      expect(liveLineText(spare(500), now, adviseFits: fits),
          S.liveOverKort(kw(0.5)));
    });

    test('under a head that says to wait: only the power', () {
      expect(liveLineText(spare(2100), now, advise: false, adviseFits: fits),
          S.liveOverKort(kw(2.1)));
    });

    test('without own appliances: as before', () {
      expect(liveLineText(spare(1800), now), S.liveOver(kw(1.8)));
      expect(liveLineText(spare(1800), now, adviseFits: const []),
          S.liveOver(kw(1.8)));
    });

    testWidgets('the line on Today shows it', (t) async {
      final svc = LiveService(readers: (_) => null);
      svc.reading.value = LiveReading(
          at: DateTime.now().toUtc(), source: 'x', gridW: -2100);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: LiveLine(service: svc, adviseFits: fits))));
      expect(
          find.text(S.liveOverGenoeg(
              kw(2.1), S.joinNames([S.wasmachine, S.wasdroger]))),
          findsOneWidget);
      expect(find.text(S.liveOver(kw(2.1))), findsNothing);
    });

    test('Arabic and Hebrew: the kW stays left to right', () {
      for (final l in [AppLanguage.ar, AppLanguage.he]) {
        useLanguage(l);
        final v = S.liveOverGenoeg('2.1', 'X');
        expect(v, contains('2.1\u00A0kW'), reason: '$l');
        expect(v, contains('X'), reason: '$l');
      }
      useLanguage(AppLanguage.nl);
    });

    test('the same name once', () {
      expect(
          liveLineText(spare(2500), now,
              adviseFits: [...fits, (name: S.wasmachine, kw: 2.0)]),
          S.liveOverGenoeg(kw(2.5), S.joinNames([S.wasmachine, S.wasdroger])));
    });
  });

  group('texts in all 23 languages', () {
    const keys = [
      'koppelOnafhankelijk', 'koppelAlleenEigen', 'koppelGevorderden',
      'koppelGevorderdenUitleg', 'koppelOpenWaarschuwing', 'koppelOpenUit',
      'koppelNieuwLabel', 'koppelNieuwUitleg', 'koppelGarantieAlgemeen',
      'koppelGarantieMaker', 'koppelGarantieBosch', 'koppelGarantieKostal',
      'koppelGarantieAnker', 'koppelGarantieVictron', 'koppelGarantieFritz',
      'koppelGarantieSunStrong', 'koppelGarantieHomevolt',
      'koppelGarantieOpenDtu', 'liveOverGenoeg',
    ];

    test('there and translated', () {
      final arbs = _arbs();
      expect(arbs, hasLength(23));
      final nl = _arb(arbs.firstWhere((f) => f.path.endsWith('app_nl.arb')));
      for (final f in arbs) {
        final j = _arb(f);
        for (final k in keys) {
          final v = j[k] as String;
          // Arabic and Hebrew wrap the kW in an isolate (_ltr), which the
          // ARB export leaves empty, as for liveOver.
          if (v.isEmpty &&
              k == 'liveOverGenoeg' &&
              (f.path.endsWith('app_ar.arb') ||
                  f.path.endsWith('app_he.arb'))) {
            continue;
          }
          expect(v.trim(), isNotEmpty, reason: '${f.path} $k');
          if (!f.path.endsWith('app_nl.arb')) {
            expect(v, isNot(nl[k]), reason: '${f.path} $k is not translated');
          }
        }
        expect(j['koppelOnafhankelijk'], contains('Gala Apps'),
            reason: f.path);
      }
    });

    test('French: a no-break space before : ; ? !', () {
      final fr = _arb(_arbs().firstWhere((f) => f.path.endsWith('app_fr.arb')));
      for (final k in keys) {
        final v = fr[k] as String;
        for (final m in RegExp(r'[:;?!]').allMatches(v)) {
          expect(v[m.start - 1], '\u00A0', reason: '$k: $v');
        }
      }
    });
  });
}

Settings _settings() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

List<File> _arbs() => Directory('l10n_arb')
    .listSync()
    .whereType<File>()
    .where((f) => f.path.endsWith('.arb'))
    .toList();

Map<String, dynamic> _arb(File f) =>
    jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;

/// The keys of the rows of the screen's list, in order (a brand's tile
/// sits in a KeyedSubtree), whether built or not.
List<String> _rowKeys(WidgetTester t) {
  final list = t.widget<ListView>(find.byKey(const ValueKey('koppel_lijst')));
  final children =
      (list.childrenDelegate as SliverChildListDelegate).children;
  String? keyOf(Widget w) {
    final k = w is KeyedSubtree ? w.child.key : w.key;
    if (k is ValueKey<String>) return k.value;
    // A Padding around a keyed Text or InkWell.
    if (w is Padding && w.child != null) return keyOf(w.child!);
    if (w is Semantics && w.child != null) return keyOf(w.child!);
    return null;
  }

  return [for (final c in children) ?keyOf(c)];
}

Future<void> _open(WidgetTester t, Settings s,
    {DeviceReader? Function(DeviceConfig)? reader,
    DeviceSecrets? secrets}) async {
  await t.pumpWidget(MaterialApp(
    home: DevicesScreen(
      s: s,
      edit: (c) => c(),
      discover: () async => const [],
      reader: reader ?? (_) => null,
      secrets: secrets ?? const DeviceSecrets(),
      live: LiveService(readers: (_) => null),
    ),
  ));
  await t.pump();
}

Future<void> _tap(WidgetTester t, String key) async {
  await _show(t, key);
  await t.tap(find.byKey(ValueKey(key)));
}

/// Scrolls the list until [key] is in sight.
Future<void> _show(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  final list = find.byType(Scrollable).first;
  if (f.evaluate().isEmpty) {
    try {
      await t.scrollUntilVisible(f, 100, scrollable: list, maxScrolls: 120);
    } on StateError {
      await t.scrollUntilVisible(f, -100, scrollable: list, maxScrolls: 120);
    }
  }
  await t.ensureVisible(f);
  await t.pump();
}

class _Secrets extends DeviceSecrets {
  _Secrets();
  @override
  Future<void> delete(String key) async {}
}

class _Fixed implements DeviceReader {
  _Fixed(this.onRead);
  final void Function() onRead;
  @override
  String get source => 'Fronius';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    onRead();
    return LiveReading(
        at: DateTime.now().toUtc(), source: 'Fronius', gridW: -900);
  }
}
