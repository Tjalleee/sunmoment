// Demo video (.github/workflows/demovideo.yml, 23 December 2026): the app
// is recorded on the iOS simulator, where Flutter runs in debug only. With
// --dart-define=STORE_PARITY=true ([kStoreParity]) it must show what the
// store build shows. This file proves it in two parts:
//
// 1. Always (the normal suite): [kReleaseBuild] is the ONLY place the app
//    asks whether it is a release build. No kReleaseMode, kProfileMode or
//    dart.vm.product elsewhere; kDebugMode only in front of a debugPrint
//    (a log line, nothing on screen). So once kReleaseBuild is true, every
//    switch takes its store value. And no store build sets the define.
// 2. With the define (the workflow's first job runs this file so):
//    kReleaseBuild is true and the values that differ between debug and
//    release take their release value, setters included (a test hook
//    cannot change them), the brand list on the devices screen first.
//
//   cd app && flutter test test/store_parity_test.dart
//   cd app && flutter test test/store_parity_test.dart --dart-define=STORE_PARITY=true
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

/// The Dart files of the app itself (lib and its own packages).
List<File> _appFiles() => [
  for (final root in [
    Directory('lib'),
    ...Directory('packages')
        .listSync()
        .whereType<Directory>()
        .map((d) => Directory('${d.path}/lib'))
        .where((d) => d.existsSync()),
  ])
    ...root
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart')),
];

/// [line] without a trailing // comment and empty for a comment line.
String _code(String line) {
  final t = line.trimLeft();
  if (t.startsWith('//')) return '';
  return line;
}

const _skipWithout =
    'only with --dart-define=STORE_PARITY=true (demovideo.yml runs it so)';

void main() {
  group('kReleaseBuild is the one switch (always)', () {
    test('no other build-mode question in the app', () {
      final found = <String>[];
      for (final f in _appFiles()) {
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final l = _code(lines[i]);
          if (l.isEmpty) continue;
          final where = '${f.path}:${i + 1}: ${l.trim()}';
          if (RegExp(r'\bkReleaseMode\b|\bkProfileMode\b').hasMatch(l)) {
            found.add(where);
          }
          if (l.contains('dart.vm.product') &&
              !(f.path.endsWith('lib/config.dart') &&
                  l.trim().startsWith('const kReleaseBuild ='))) {
            found.add(where);
          }
          // kDebugMode only to print a line to the debug log.
          if (RegExp(r'\bkDebugMode\b').hasMatch(l) &&
              !RegExp(r'if \(kDebugMode\) debugPrint\(').hasMatch(l)) {
            found.add(where);
          }
        }
      }
      expect(found, isEmpty);
    });

    test('kStoreParity only feeds kReleaseBuild', () {
      final uses = <String>[];
      for (final f in _appFiles()) {
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final l = _code(lines[i]);
          if (l.contains('kStoreParity') || l.contains('STORE_PARITY')) {
            uses.add('${f.path.split('/').last}: ${l.trim()}');
          }
        }
      }
      expect(uses, [
        "config.dart: const kReleaseBuild = bool.fromEnvironment('dart.vm.product') || kStoreParity;",
        "config.dart: const kStoreParity = bool.fromEnvironment('STORE_PARITY');",
      ]);
    });

    test('no build for testers or a store sets STORE_PARITY', () {
      if (!export_io.Directory('../.github').existsSync()) {
        markTestSkipped('needs workflow files that are not in the open export');
        return;
      }
      final setters = <String>[];
      final roots = [Directory('tool'), Directory('../.github/workflows')];
      for (final r in roots.where((d) => d.existsSync())) {
        for (final f in r.listSync(recursive: true).whereType<File>()) {
          if (f.path.endsWith('demovideo.yml')) continue;
          if (f.path.endsWith('.py') && f.path.contains('_test')) continue;
          // Python's own cache (after a tool ran without -B) is not source
          // and not text: reading it made this test fail on a developer's
          // machine.
          if (f.path.contains('__pycache__')) continue;
          final text = f.readAsStringSync();
          if (text.contains('STORE_PARITY')) setters.add(f.path);
        }
      }
      expect(setters, isEmpty);
    });

    test('a normal test run is not the store build', () {
      if (kStoreParity) return;
      expect(kReleaseBuild, isFalse);
    });

    test('the app hides the debug banner itself', () {
      expect(
        File('lib/main.dart').readAsStringSync(),
        contains('debugShowCheckedModeBanner: false'),
      );
    });
  });

  group('with STORE_PARITY: the store values', () {
    tearDown(() {
      deviceLinkBrands = kDeviceLinkBrands;
      debugTibberClientId = null;
      homeConnectClientId = '';
      debugDefaultTargetPlatformOverride = null;
    });

    test('kReleaseBuild is true', () {
      expect(kStoreParity, isTrue);
      expect(kReleaseBuild, isTrue);
    }, skip: kStoreParity ? false : _skipWithout);

    test('the brands are the release brands, whatever a test sets', () {
      expect(deviceLinkBrands, releaseDeviceLinkBrands);
      expect(deviceLinkBrands.intersection(kDeviceLinkRefused), isEmpty);
      deviceLinkBrands = {for (final b in DeviceBrand.values) b.key};
      expect(deviceLinkBrands, releaseDeviceLinkBrands);
    }, skip: kStoreParity ? false : _skipWithout);

    test('the computed switches have their release value', () {
      expect(kDeviceLink, kDeviceLinkBuild || kDeviceLinkForAll);
      expect(deviceLinkOn, kDeviceLink);
      expect(kSafePair, kSafePairBuild || kSafePairForAll);
      expect(kBackupSecrets, kDeviceLinkBuild || kBackupSecretsForAll);
      expect(backupSecretsOn, kBackupSecrets);
      expect(deviceLinkTrialRow, !kDeviceLinkForAll);
      expect(deviceLinkPublic, kDeviceLinkForAll);
      // Home Connect: test builds only.
      expect(kHomeConnectTestBuild, kDeviceLinkBuild);
      homeConnectClientId = 'test-client';
      expect(homeConnectClientId, kHomeConnectClientId);
      expect(homeConnectOn, isFalse);
      // Tibber: the constant, never the tests' own client id.
      debugTibberClientId = 'test-client';
      expect(tibberClientId, kTibberClientId);
      // Free on request: on iPhone as the release computes it.
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(freeOnRequestEnabled, kFreeOnRequest && kFreeOnRequestIos);
    }, skip: kStoreParity ? false : _skipWithout);

    test('every "kReleaseBuild ?" switch: a setter cannot change it', () {
      // A sample of the getter/setter pairs of config.dart; the scan above
      // shows they all read the constant once kReleaseBuild is true.
      chartsEnabled = !kCharts;
      expect(chartsEnabled, kCharts);
      tipCardEnabled = !kTipCard;
      expect(tipCardEnabled, kTipCard);
      deviceLinkWarningsEnabled = !kDeviceLinkWarnings;
      expect(deviceLinkWarningsEnabled, kDeviceLinkWarnings);
      housesEnabled = !kHouses;
      expect(housesEnabled, kHouses);
    }, skip: kStoreParity ? false : _skipWithout);

    test('every getter of config.dart that asks kReleaseBuild takes the '
        'constant first', () {
      // "kReleaseBuild ? <release> : <test value>": the release side is
      // never a variable a test sets (a leading underscore or debug…).
      final src = File('lib/config.dart').readAsStringSync();
      final m = RegExp(r'kReleaseBuild\s*\?\s*([^:]+?)\s*:', dotAll: true)
          .allMatches(src)
          .map((x) => x.group(1)!.replaceAll(RegExp(r'\s+'), ' '))
          .toList();
      expect(m.length, greaterThan(40));
      for (final release in m) {
        expect(release, isNot(startsWith('_')), reason: release);
        expect(release, isNot(contains('debug')), reason: release);
      }
    });

    testWidgets('the devices screen lists the release brands only (iPhone)', (
      t,
    ) async {
      // The simulator of the recording is an iPhone (DeviceBrand.offered
      // leaves out what iOS cannot read).
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      useLanguage(AppLanguage.en);
      SharedPreferences.setMockInitialValues({});
      deviceLinkBrands = {for (final b in DeviceBrand.values) b.key};
      t.view.physicalSize = const Size(1000, 30000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: DevicesScreen(
            s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
            edit: (c) => c(),
            discover: () async => const [],
            reader: (_) => null,
            live: LiveService(readers: (_) => null),
          ),
        ),
      );
      await t.pump();
      // The folded group "for advanced users" open, so every row is built.
      final adv = find.byKey(const ValueKey('koppel_groep_gevorderden'));
      if (adv.evaluate().isNotEmpty) {
        await t.tap(adv);
        await t.pumpAndSettle();
      }
      final shown = <String>{
        for (final e
            in find
                .byWidgetPredicate(
                  (w) =>
                      w.key is ValueKey<String> &&
                      RegExp(r'^merk_(?!nieuw_)')
                          .hasMatch((w.key! as ValueKey<String>).value),
                )
                .evaluate())
          (e.widget.key! as ValueKey<String>).value.substring(5),
      };
      final expected = {for (final b in DeviceBrand.offered) b.key};
      expect(expected, isNotEmpty);
      expect(expected.difference(releaseDeviceLinkBrands), isEmpty);
      expect(shown, expected);
      for (final k in kDeviceLinkRefused) {
        expect(shown, isNot(contains(k)));
      }
      expect(shown, contains('iammeter'));
      useLanguage(AppLanguage.nl);
      debugDefaultTargetPlatformOverride = null;
    }, skip: !kStoreParity);
  });
}
