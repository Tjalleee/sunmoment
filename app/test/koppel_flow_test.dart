// KOPPEL-FLOW (21 December 2026): the devices screen's search above the
// brand list, a line under each group on what it tells the timer, "why"
// folds where the user cannot do a step alone, SolarEdge's one Modbus
// connection, what to have ready before Test, and a concrete next step
// after "not reachable".
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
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
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

class _Unreachable implements DeviceReader {
  @override
  String get source => 'x';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async =>
      throw const DeviceException(DeviceFault.unreachable, 'timeout');
}

// Every brand of the list, also those a build may leave out.
final _all = {for (final b in DeviceBrand.values) b.key};

Future<void> _big(WidgetTester t) async {
  t.view.physicalSize = const Size(1000, 12000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Widget _screen() => MaterialApp(
      home: DevicesScreen(
        s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
        edit: (c) => c(),
        discover: () async => const [],
        reader: (_) => _Unreachable(),
        live: LiveService(readers: (_) => null),
        // Noon in Utrecht: no "inverter asleep" sentence.
        clock: () => DateTime.utc(2026, 6, 21, 11),
      ),
    );

Future<void> _open(WidgetTester t) async {
  await _big(t);
  await t.pumpWidget(_screen());
  await t.pump();
  await t.pump();
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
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
    deviceLinkBrands = _all;
    deviceLinkWarningsEnabled = false;
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
    useLanguage(AppLanguage.nl);
  });

  group('search', () {
    test('folds case and accents', () {
      expect(deviceSearchFold('WattWächter'), 'wattwachter');
      expect(deviceSearchFold('KOSTAL'), 'kostal');
      expect(deviceSearchFold('Ładowarka Ñandú'), 'ladowarka nandu');
      expect(deviceSearchFold('Straße'), 'strasse');
      // A base letter plus a combining accent.
      expect(deviceSearchFold('a\u0308'), 'a');
    });

    testWidgets('filters on the title; empty groups hide', (t) async {
      await _open(t);
      expect(find.byKey(const ValueKey('koppel_zoek_merk')), findsOneWidget);
      expect(find.byKey(const ValueKey('merk_shelly')), findsOneWidget);

      await t.enterText(
          find.byKey(const ValueKey('koppel_zoek_merk')), 'WACHTER');
      await t.pump();
      expect(find.byKey(const ValueKey('merk_wattwaechter')), findsOneWidget);
      expect(find.byKey(const ValueKey('merk_shelly')), findsNothing);
      expect(find.byKey(const ValueKey('koppel_groep_p1')), findsOneWidget);
      expect(find.byKey(const ValueKey('koppel_groep_inverter')), findsNothing);
      expect(find.byKey(const ValueKey('koppel_groep_battery')), findsNothing);
      expect(find.byKey(const ValueKey('koppel_groep_charger')), findsNothing);
      expect(find.byKey(const ValueKey('koppel_zoek_geen')), findsNothing);

      await t.enterText(find.byKey(const ValueKey('koppel_zoek_merk')), 'keba');
      await t.pump();
      expect(find.byKey(const ValueKey('merk_kebaP30')), findsOneWidget);
      expect(find.byKey(const ValueKey('merk_kebaP40')), findsOneWidget);
      expect(find.byKey(const ValueKey('koppel_groep_charger')), findsOneWidget);
      expect(find.byKey(const ValueKey('koppel_groep_p1')), findsNothing);

      await t.enterText(
          find.byKey(const ValueKey('koppel_zoek_merk')), 'zzzqqq');
      await t.pump();
      expect(find.byKey(const ValueKey('koppel_zoek_geen')), findsOneWidget);
      expect(_text(t, 'koppel_zoek_via_hub'), S.koppelZoekViaHub);
      for (final k in DeviceKind.values) {
        expect(find.byKey(ValueKey('koppel_groep_${k.name}')), findsNothing);
      }

      await t.enterText(find.byKey(const ValueKey('koppel_zoek_merk')), '');
      await t.pump();
      expect(find.byKey(const ValueKey('merk_shelly')), findsOneWidget);
    });

    testWidgets('the chosen brand stays while the search changes', (t) async {
      await _open(t);
      await _tap(t, 'merk_fronius_solar_api');
      await t.enterText(find.byKey(const ValueKey('koppel_zoek_merk')), 'sma');
      await t.pump();
      expect(find.byKey(const ValueKey('merk_fronius_solar_api')), findsOneWidget);
      expect(find.byKey(const ValueKey('koppel_ip')), findsOneWidget);
      expect(find.byKey(const ValueKey('merk_sma')), findsOneWidget);
      expect(find.byKey(const ValueKey('merk_shelly')), findsNothing);
    });
  });

  testWidgets('a line under each group says what it tells the timer',
      (t) async {
    await _open(t);
    expect(_text(t, 'koppel_groep_uitleg_p1'), S.koppelGroepMeterUitleg);
    expect(_text(t, 'koppel_groep_uitleg_inverter'),
        S.koppelGroepOmvormerUitleg);
    expect(
        _text(t, 'koppel_groep_uitleg_battery'), S.koppelGroepBatterijUitleg);
    expect(
        _text(t, 'koppel_groep_uitleg_charger'), S.koppelGroepLaadpaalUitleg);
    expect(S.koppelGroepMeterUitleg, contains('teruglevert'));
    useLanguage(AppLanguage.en);
    expect(S.koppelGroepLaadpaalUitleg, contains('car'));
  });

  group('why', () {
    final cases = <String, (String Function(), String Function())>{
      'sma': (() => S.koppelWaaromInstallateur, () => S.koppelWaaromSma),
      'kostal': (() => S.koppelWaaromInstallateur, () => S.koppelWaaromKostal),
      'solarEdge': (
        () => S.koppelWaaromInstallateur,
        () => S.koppelWaaromSolarEdge
      ),
      'sungrow': (
        () => S.koppelWaaromInstallateur,
        () => S.koppelWaaromSungrow
      ),
      'goodwe': (() => S.koppelWaaromInstallateur, () => S.koppelWaaromGoodwe),
      'kebaP30': (
        () => S.koppelWaaromInstallateur,
        () => S.koppelWaaromKebaP30
      ),
      'homevolt': (() => S.koppelWaaromZo, () => S.koppelWaaromHomevolt),
      'powerfox': (() => S.koppelWaaromZo, () => S.koppelWaaromPowerfox),
      'homeAssistant': (
        () => S.koppelWaaromZo,
        () => S.koppelWaaromHomeAssistant
      ),
      // KOPPEL-H (21 December 2026).
      'mennekes': (
        () => S.koppelWaaromInstallateur,
        () => S.koppelWaaromMennekes
      ),
      // KOPPEL-H2 (21 December 2026).
      'sunStrong': (() => S.koppelWaaromZo, () => S.koppelWaaromSunStrong),
      'boschK40': (() => S.koppelWaaromZo, () => S.koppelWaaromBosch),
      // KOPPEL-CLOUD (21 December 2026): from the maker's server straight
      // to this phone, with the user's own key.
      'foxEssCloud': (
        () => S.koppelWaaromZo,
        () => S.koppelWaaromCloud('Fox ESS')
      ),
      'senecConnect': (
        () => S.koppelWaaromZo,
        () => S.koppelWaaromCloud('SENEC')
      ),
      'victronVrm': (
        () => S.koppelWaaromZo,
        () => S.koppelWaaromCloud('Victron')
      ),
    };
    for (final MapEntry(key: brand, value: (title, body)) in cases.entries) {
      testWidgets('$brand: a fold with the reason', (t) async {
        await _open(t);
        await _tap(t, 'merk_$brand');
        expect(find.byKey(const ValueKey('koppel_waarom')), findsOneWidget);
        expect(find.text(title()), findsOneWidget);
        expect(find.byKey(const ValueKey('koppel_waarom_tekst')), findsNothing);
        await _tap(t, 'koppel_waarom');
        await t.pump(const Duration(seconds: 1));
        expect(_text(t, 'koppel_waarom_tekst'), body());
      });
    }

    testWidgets('a brand the user links alone has no fold', (t) async {
      await _open(t);
      await _tap(t, 'merk_shelly');
      expect(find.byKey(const ValueKey('koppel_waarom')), findsNothing);
    });

    test('MENNEKES: only an electrician turns the server on, per its guide',
        () {
      expect(S.koppelWaaromMennekes, contains('elektricien'));
      expect(S.koppelWaaromMennekes, contains('installateur'));
      useLanguage(AppLanguage.en);
      expect(S.koppelWaaromMennekes, contains('qualified electrician'));
      expect(S.koppelWaaromMennekes, contains('installer'));
      useLanguage(AppLanguage.de);
      expect(S.koppelWaaromMennekes, contains('Elektrofachkraft'));
    });

    test('KEBA P30: mains voltage, an electrician opens the charger', () {
      expect(S.koppelWaaromKebaP30, contains('netspanning'));
      useLanguage(AppLanguage.en);
      expect(S.koppelWaaromKebaP30, contains('mains voltage'));
      expect(S.koppelWaaromKebaP30, contains('electrician'));
    });
  });

  group('SolarEdge', () {
    for (final lang in [AppLanguage.nl, AppLanguage.en]) {
      testWidgets('${lang.name}: one Modbus connection and what it means',
          (t) async {
        useLanguage(lang);
        await _open(t);
        await _tap(t, 'merk_solarEdge');
        final m = _text(t, 'koppel_solaredge_een');
        expect(m, S.koppelSolarEdgeEenVerbinding);
        for (final w in ['evcc', 'Home Assistant', 'Shelly', 'P1']) {
          expect(m, contains(w));
        }
        expect(
            m,
            contains(lang == AppLanguage.nl
                ? 'maar één Modbus-verbinding tegelijk'
                : 'only one Modbus connection at a time'));
        expect(
            m, contains(lang == AppLanguage.nl ? 'netwerkkabel' : 'network cable'));
      });
    }

    testWidgets('not reachable: ask whether something else uses Modbus',
        (t) async {
      await _open(t);
      await _tap(t, 'merk_solarEdge');
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.9');
      await t.pump();
      await _tap(t, 'koppel_test');
      await t.pump();
      await t.pump();
      final m = _text(t, 'koppel_uitkomst');
      expect(m, startsWith(S.koppelNietBereikbaar));
      expect(m, contains(S.koppelVraagModbusAan));
      expect(m, contains(S.koppelSolarEdgeBezet));
    });
  });

  testWidgets('SMA not reachable: ask the installer whether Modbus is on',
      (t) async {
    await _open(t);
    await _tap(t, 'merk_sma');
    await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.9');
    await t.pump();
    await _tap(t, 'koppel_test');
    await t.pump();
    await t.pump();
    final m = _text(t, 'koppel_uitkomst');
    expect(m, contains(S.koppelVraagModbusAan));
    expect(m, isNot(contains(S.koppelSolarEdgeBezet)));
  });

  testWidgets('MENNEKES not reachable: ask whether Modbus TCP is on',
      (t) async {
    await _open(t);
    await _tap(t, 'merk_mennekes');
    await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.9');
    await t.pump();
    await _tap(t, 'koppel_test');
    await t.pump();
    await t.pump();
    final m = _text(t, 'koppel_uitkomst');
    expect(m, startsWith(S.koppelNietBereikbaar));
    expect(m, contains(S.koppelVraagModbusAan));
    expect(m, isNot(contains(S.koppelSolarEdgeBezet)));
  });

  group('SunEnergyXT', () {
    for (final lang in [AppLanguage.nl, AppLanguage.en, AppLanguage.de]) {
      testWidgets('${lang.name}: local mode locks the maker app out, in sight',
          (t) async {
        useLanguage(lang);
        await _open(t);
        await _tap(t, 'merk_sunEnergyXt');
        // Not folded away: said before the user turns local mode on.
        expect(_text(t, 'koppel_sunenergyxt_lokaal'), S.koppelSunEnergyXtLokaal);
        expect(S.koppelSunEnergyXtLokaal, contains('SunEnergyXT'));
        expect(S.koppelStapSunEnergyXt, contains('11'));
      });
    }

    testWidgets('other brands: no such note', (t) async {
      await _open(t);
      await _tap(t, 'merk_solakon');
      expect(find.byKey(const ValueKey('koppel_sunenergyxt_lokaal')),
          findsNothing);
    });
  });

  testWidgets('Shelly not reachable: no installer step', (t) async {
    await _open(t);
    await _tap(t, 'merk_shelly');
    await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.9');
    await t.pump();
    await _tap(t, 'koppel_test');
    await t.pump();
    await t.pump();
    expect(_text(t, 'koppel_uitkomst'), isNot(contains(S.koppelVraagModbusAan)));
  });

  group('have ready before Test', () {
    for (final (brand, text) in [
      ('homeAssistant', () => S.koppelKlaarToken),
      ('homevolt', () => S.koppelKlaarWachtwoord),
      ('fritz', () => S.koppelKlaarLogin),
      ('powerfox', () => S.koppelKlaarApparaatId),
    ]) {
      testWidgets(brand, (t) async {
        await _open(t);
        await _tap(t, 'merk_$brand');
        expect(_text(t, 'koppel_klaar'), text());
      });
    }
    testWidgets('a brand with only an address: no line', (t) async {
      await _open(t);
      await _tap(t, 'merk_fronius_solar_api');
      expect(find.byKey(const ValueKey('koppel_klaar')), findsNothing);
      // An optional password (Tasmota) is not "needed".
      await _tap(t, 'merk_tasmota');
      expect(find.byKey(const ValueKey('koppel_klaar')), findsNothing);
    });
  });

  test('no step or why text names a default password, in any language', () {
    final bad = RegExp(
        r'standaardwachtwoord|standaard wachtwoord|default password|'
        r'standardpasswort|standard-passwort|mot de passe par d[ée]faut|'
        r'contraseña predeterminada|password predefinita|1234abcd|pw1111|'
        r'admin:|admin/admin|\b0000\b|\b1111\b|\b1234\b',
        caseSensitive: false);
    final files = Directory('l10n_arb')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.arb'))
        .toList();
    expect(files, hasLength(23));
    var n = 0;
    for (final f in files) {
      final arb = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final MapEntry(:key, :value) in arb.entries) {
        if (!key.startsWith('koppelStap') &&
            !key.startsWith('koppelWaarom') &&
            !key.startsWith('koppelSolarEdge') &&
            !key.startsWith('koppelSunEnergyXt') &&
            !key.startsWith('koppelKlaar')) {
          continue;
        }
        n++;
        expect(bad.hasMatch(value as String), isFalse,
            reason: '${f.path} $key: $value');
      }
    }
    expect(n, greaterThan(23 * 50));
    // And deviceWhy hands out only those texts.
    for (final b in DeviceBrand.values) {
      final w = deviceWhy(b);
      if (w != null) expect(bad.hasMatch(w.$2), isFalse, reason: b.name);
    }
  });
}
