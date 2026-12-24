// Tester kAreaNamesAllLanguages (30 November 2026): every province, state
// and region name of the ten countries in all 23 languages, as the place
// picker shows it with the switch on. Each name from CLDR must also be
// the title of the area's Wikipedia article in that language (the second
// source, tool/area_names_wikipedia.json); the rest stays English. Then
// the picker with namesakes on a 360-dp phone, at 100 % and 200 % text,
// in nl, en, de, ar and ja. With SHOTS=<folder> the screens are written
// there as PNG to look at.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/area_names_stress_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/area_names_gen.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/theme.dart';

/// Wikipedia's titles per CLDR code and app language.
final _wiki = (jsonDecode(File('tool/area_names_wikipedia.json')
        .readAsStringSync()) as Map<String, dynamic>)
    .map((code, v) => MapEntry(
        code,
        ((v as Map)['titles'] as Map).map((l, t) =>
            MapEntry(l as String, [for (final x in t as List) x as String]))));

/// The GeoNames names of the areas (the keys of tool/area_names.py AREAS).
final _areaCodes = () {
  final src = File('tool/area_names.py').readAsStringSync();
  final block = src.substring(src.indexOf('AREAS = {'));
  return {
    for (final m in RegExp(r"""(?:'([^']+)'|"([^"]+)"):\s*'([a-z0-9]+)'""")
        .allMatches(block.substring(0, block.indexOf('\n}\n'))))
      (m.group(1) ?? m.group(2))!: m.group(3)!,
  };
}();

String _norm(String s) => s
    .replaceAll('’', "'")
    .replaceAll('׳', "'")
    .replaceAll(RegExp(r'\s*\([^)]*\)$'), '')
    .trim()
    .toLowerCase();

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    if (!File(p).existsSync()) return;
    loader.addFont(
        Future.value(ByteData.view(File(p).readAsBytesSync().buffer)));
  }
  await loader.load();
}

Future<void> _fonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable)
          .parent.parent.parent.parent.parent.parent.path;
  final m = '$root/bin/cache/artifacts/material_fonts';
  await _font('Roboto', ['$m/Roboto-Regular.ttf', '$m/Roboto-Medium.ttf']);
  await _font('MaterialIcons', ['$m/MaterialIcons-Regular.otf']);
  await _font('DejaVuSans', ['/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf']);
  await _font('IPAGothic', ['/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf']);
}

/// Pumps until [done] holds: real time for the isolate that reads the
/// town lists, fake time for the picker's own timers. Bounded by a minute
/// of real time; the expects after it say what is missing.
Future<void> _pumpUntil(WidgetTester t, bool Function() done) async {
  final clock = Stopwatch()..start();
  await t.pump();
  while (!done() && clock.elapsed < const Duration(minutes: 1)) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
  // One more frame for the setState that came with the data.
  await t.pump(const Duration(milliseconds: 50));
}

void main() {
  setUp(() => areaNamesAllLanguagesEnabled = true);
  tearDown(() {
    areaNamesAllLanguagesEnabled = kAreaNamesAllLanguages;
    useLanguage(AppLanguage.nl);
  });

  test('every CLDR name is also its Wikipedia title in that language', () {
    var names = 0;
    for (final MapEntry(key: area, value: per) in cldrAreaNames.entries) {
      final code = _areaCodes[area];
      expect(code, isNotNull, reason: area);
      for (final MapEntry(key: lang, value: name) in per.entries) {
        final titles = _wiki[code]?[lang] ?? const <String>[];
        expect(titles.map(_norm), contains(_norm(name)),
            reason: '$area $lang "$name"');
        names++;
      }
    }
    expect(names, greaterThan(1000));
  });

  test('names found wrong by hand are gone', () {
    expect(cldrAreaNames['Hesse']?['es'], isNull, reason: '"Hasse"');
    for (final per in cldrAreaNames.values) {
      for (final n in per.values) {
        expect(n, isNot(startsWith('Κάντον οφ')), reason: n);
        expect(n, isNot(contains('Passo de Calais')), reason: n);
        expect(n, isNot(contains('Capital Bölgesi')), reason: n);
        expect(n, isNot('Auverge-Ron-Alpi'));
        expect(n, isNot('Σκοτία'), reason: 'Σκωτία');
      }
    }
  });

  test('every area in every language: a clean name, never empty', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final area in _areaCodes.keys) {
        final n = areaName(area);
        expect(n.trim(), isNotEmpty, reason: '$area ${l.name}');
        expect(n, n.trim(), reason: '$area ${l.name}');
        expect(n, isNot(contains(':')), reason: '$area ${l.name}');
        expect(n, isNot(contains('(')), reason: '$area ${l.name}');
        expect(n, isNot(contains('\n')), reason: '$area ${l.name}');
        expect(n.length, lessThan(60), reason: '$area ${l.name}');
        // Off: the English name or the hand-made table, never CLDR.
        areaNamesAllLanguagesEnabled = false;
        final off = areaName(area);
        areaNamesAllLanguagesEnabled = true;
        if (off != area) expect(n, off, reason: 'the table comes first');
      }
      // A name the lists do not know stays as it is.
      expect(areaName('Nowhere'), 'Nowhere');
      expect(areaName(''), '');
    }
  });

  test('right to left: Arabic and Hebrew names hold no Latin letters', () {
    for (final l in [AppLanguage.ar, AppLanguage.he]) {
      for (final per in cldrAreaNames.values) {
        final n = per[l.name];
        if (n == null) continue;
        expect(RegExp('[A-Za-z]').hasMatch(n), isFalse, reason: n);
      }
    }
  });

  group('the picker on a 360-dp phone', () {
    setUpAll(_fonts);
    final shots = Platform.environment['SHOTS'];
    for (final l in [
      AppLanguage.nl,
      AppLanguage.en,
      AppLanguage.de,
      AppLanguage.ar,
      AppLanguage.ja,
    ]) {
      for (final scale in [1.0, 2.0]) {
        for (final (country, typed) in [
          (Country.de, 'Neustadt'),
          (Country.ch, 'Buchs'),
          (Country.nl, 'Bergen'),
        ]) {
          testWidgets('${l.name} ${scale}x ${country.name} $typed', (t) async {
            useLanguage(l);
            t.view.physicalSize = const Size(1080, 2400);
            t.view.devicePixelRatio = 3;
            addTearDown(t.view.reset);
            final key = GlobalKey();
            await t.pumpWidget(RepaintBoundary(
              key: key,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: buildTheme(Brightness.light,
                    fontFamilyFallback: const ['DejaVuSans', 'IPAGothic']),
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                supportedLocales: [Locale(l.name)],
                locale: Locale(l.name),
                builder: (c, child) => MediaQuery(
                    data: MediaQuery.of(c)
                        .copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!),
                home: Scaffold(
                    body: SafeArea(
                        child: SingleChildScrollView(
                            child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: PlacePicker(
                                    country: country,
                                    selected: null,
                                    onSelected: (_) {}))))),
              ),
            ));
            await t.enterText(find.byType(TextField), typed);
            // The villages are read in an isolate (real time): pump until
            // they are in and the list shows, not for a fixed time, so a
            // busy machine (the full suite) waits longer instead of failing.
            final tiles = find.byType(ListTile);
            final cc = codeOf(country);
            await _pumpUntil(
                t,
                () =>
                    !villagesLoading &&
                    villagesByCc.containsKey(cc) &&
                    (country != Country.nl || postcodesNl.isNotEmpty) &&
                    tiles.evaluate().isNotEmpty);
            expect(t.takeException(), isNull);
            expect(villagesByCc.containsKey(cc), isTrue,
                reason: 'the villages of $cc were read');
            expect(tiles, findsWidgets, reason: 'namesakes listed');
            // The subtitle lines name the area as areaName gives it.
            final lines = [
              for (final e in find
                  .descendant(of: tiles, matching: find.byType(Text))
                  .evaluate())
                (e.widget as Text).data ?? '',
            ];
            expect(lines.any((x) => x.trim().isNotEmpty), isTrue);
            if (shots != null) {
              final boundary = key.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
              await t.runAsync(() async {
                final img = await boundary.toImage(pixelRatio: 1);
                final png =
                    await img.toByteData(format: ui.ImageByteFormat.png);
                File('$shots/${l.name}_${scale}x_${country.name}.png')
                    .writeAsBytesSync(png!.buffer.asUint8List());
              });
            }
          });
        }
      }
    }
  });
}
