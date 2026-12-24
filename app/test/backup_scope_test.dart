// Backup audit (24 November 2026): "komt alles wat je kiest in de
// back-up?" Every stored key of the app is either in the move file (which
// the automatic backup writes too) or in phoneMoveLeftOut with a reason,
// and the choices found missing (simple view, tips, the yield link's
// "Niet meer tonen") travel and come back.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/backup_scope_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/simple_view.dart';
import 'package:sunmoment/ui/today/extras.dart' show yieldLinkOffKey;

void _prefs([Map<String, Object> newer = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(newer);
}

Settings _nl() => Settings(
    country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);

/// `*` and `<id>` in a left-out entry stand for any text.
bool _matches(String pattern, String key) {
  if (!pattern.contains('*') && !pattern.contains('<')) return pattern == key;
  final re = RegExp.escape(pattern)
      .replaceAll(r'\*', '.*')
      .replaceAll('<id>', '.*');
  return RegExp('^$re\$').hasMatch(key);
}

bool _leftOut(String key) =>
    phoneMoveLeftOut.keys.any((p) => _matches(p, key));

void main() {
  group('every stored key is in the backup or left out with a reason', () {
    test('the keys of ARCHITECTURE §4', () {
      if (!export_io.Directory('../docs').existsSync()) {
        markTestSkipped('needs internal notes that are not in the open export');
        return;
      }
      final arch = File('../docs/ARCHITECTURE.md').readAsStringSync();
      final section = arch.substring(arch.indexOf('## 4. Persisted keys'),
          arch.indexOf('## 5.'));
      // The key names in the table: lower case with an underscore; a
      // pattern of the table ('*_seen_v1') groups concrete keys that the
      // test below finds in lib one by one.
      final key = RegExp(r'^[a-z][a-z0-9_]*_[a-z0-9_]*$');
      final listed = {
        for (final m in RegExp(r'`([^`\s]+)`').allMatches(section))
          if (key.hasMatch(m[1]!) || m[1]!.contains('<')) m[1]!
      };
      expect(listed, contains('settings_v1'));
      expect(listed, contains('simple_view_v1'));
      final missing = [
        for (final k in listed)
          if (!phoneMoveKeys.contains(k) && !_leftOut(k)) k
      ];
      expect(missing, isEmpty,
          reason: 'a stored key is neither in the move file (phoneMoveKeys) '
              'nor in phoneMoveLeftOut (data/phone_move.dart)');
    });

    test('the key constants of lib and the house keys', () {
      final key = RegExp(
          r'''(?:const|final)\s+(?:String\s+)?_?\w*[kK]ey\w*\s*=\s*'([a-z][a-zA-Z0-9_.]*)'\s*;''');
      final found = <String, String>{};
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File ||
            !f.path.endsWith('.dart') ||
            f.uri.pathSegments.last.startsWith('strings')) {
          continue;
        }
        for (final m in key.allMatches(f.readAsStringSync())) {
          found[m[1]!] = f.path;
        }
      }
      for (final k in houseKeys) {
        found[k.key] = 'lib/data/profiles.dart';
      }
      expect(found.length, greaterThan(80));
      expect(found, contains('free_on_request_v1'));
      expect(found, contains('auto_backup_v1'));
      final missing = [
        for (final e in found.entries)
          if (!phoneMoveKeys.contains(e.key) && !_leftOut(e.key))
            '${e.key} (${e.value})'
      ];
      expect(missing, isEmpty,
          reason: 'a stored key is neither in the move file (phoneMoveKeys) '
              'nor in phoneMoveLeftOut (data/phone_move.dart): a choice of '
              'the user goes in the file, anything else gets its reason');
    });

    test('the two lists do not overlap and every reason says what it is',
        () {
      for (final k in phoneMoveKeys) {
        expect(_leftOut(k), isFalse, reason: '$k is in the file');
      }
      for (final e in phoneMoveLeftOut.entries) {
        expect(e.value, matches(RegExp(r'^\([bcd]\) \S')), reason: e.key);
      }
    });
  });

  group('the choices found missing in the audit travel', () {
    test('simple view, tips and the yield link come back from the file',
        () async {
      _prefs();
      await _nl().save();
      await setSimpleView(true);
      await SharedPreferencesAsync().setBool(yieldLinkOffKey, true);
      const tips = '{"never":["droogrek"],"done":{"ecoProgramma":"2026-11-20"}}';
      await SharedPreferencesAsync().setString('tips_v1', tips);
      final file = await buildPhoneMoveFile(note: 'n');
      final other = (jsonDecode(file) as Map)['other'] as Map;
      expect(other['simpleView'], 'true');
      expect(other['yieldLinkOff'], 'true');
      expect(other['tips'], tips);

      // A new phone.
      _prefs();
      simpleViewChosen.value = false;
      await applyPhoneMove(readPhoneMoveFile(file));
      expect(await SharedPreferencesAsync().getBool(simpleViewKey), isTrue);
      expect(simpleViewChosen.value, isTrue, reason: 'the screen follows');
      expect(await SharedPreferencesAsync().getBool(yieldLinkOffKey), isTrue);
      expect(await SharedPreferencesAsync().getString('tips_v1'), tips);
    });

    test('a backup with the simple view off turns it off again', () async {
      _prefs();
      await _nl().save();
      final file = await buildPhoneMoveFile(note: 'n');
      expect(((jsonDecode(file) as Map)['other'] as Map)['simpleView'],
          'false');
      _prefs({simpleViewKey: true});
      simpleViewChosen.value = true;
      await applyPhoneMove(readPhoneMoveFile(file));
      expect(await SharedPreferencesAsync().getBool(simpleViewKey), isNull);
      expect(simpleViewChosen.value, isFalse);
    });

    test('an older file without them leaves this phone\'s as they are, '
        'and damaged values are not written', () async {
      _prefs();
      await _nl().save();
      final file = await buildPhoneMoveFile(note: 'n');
      final j = jsonDecode(file) as Map<String, dynamic>;
      (j['other'] as Map)
        ..remove('simpleView')
        ..remove('yieldLinkOff')
        ..remove('tips');
      expect(j['version'], 1, reason: 'the format did not change');
      _prefs({
        simpleViewKey: true,
        yieldLinkOffKey: true,
        'tips_v1': '{"never":["droogrek"]}',
      });
      await applyPhoneMove(readPhoneMoveFile(jsonEncode(j)));
      expect(await SharedPreferencesAsync().getBool(simpleViewKey), isTrue);
      expect(await SharedPreferencesAsync().getBool(yieldLinkOffKey), isTrue);
      expect(await SharedPreferencesAsync().getString('tips_v1'),
          '{"never":["droogrek"]}');

      (j['other'] as Map)
        ..['simpleView'] = 'yes'
        ..['yieldLinkOff'] = 'false'
        ..['tips'] = '[1]';
      final d = readPhoneMoveFile(jsonEncode(j));
      expect(d.extras.containsKey('simpleView'), isFalse);
      expect(d.extras.containsKey('yieldLinkOff'), isFalse);
      expect(d.extras.containsKey('tips'), isFalse);
    });
      // Backup check (19 Dec 2026): the smart plug per appliance travels as
    // the linked devices do; a damaged value is not written. The check
    // that found it now also sees key constants with capitals.
    test('the smart plugs come back from the file', () async {
      _prefs();
      await _nl().save();
      const plugs = '{"wasmachine":"192.168.1.40"}';
      await SharedPreferencesAsync().setString('smartPlugHosts', plugs);
      final file = await buildPhoneMoveFile(note: 'n');
      expect(((jsonDecode(file) as Map)['other'] as Map)['smartPlugs'], plugs);
      _prefs();
      await applyPhoneMove(readPhoneMoveFile(file));
      expect(await SharedPreferencesAsync().getString('smartPlugHosts'), plugs);

      final j = jsonDecode(file) as Map<String, dynamic>;
      (j['other'] as Map)['smartPlugs'] = 'not json';
      expect(readPhoneMoveFile(jsonEncode(j)).extras.containsKey('smartPlugs'),
          isFalse);
      expect(phoneMoveKeys, contains('smartPlugHosts'));
    });
});
}
