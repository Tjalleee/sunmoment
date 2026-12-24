// Review-N1056 (review repository, 18 December 2026): synthetic secrets run
// through the whole feedback path, from an error to the technical block of
// the mail: logError → recentErrors → diagnosticsText. No piece of six
// characters of a secret may come out.
//
// The test found a real leak: a pairing code (base64url, it holds the
// household key) fell apart at "-" and "_" into pieces that the rule for
// long codes did not catch, so long runs of its letters stayed in the
// text (only digits became #). redactErrorMessage now takes such a code
// as one piece.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';

/// The first run of six characters of [secret] found in [text], or null.
String? _leak(String text, String secret) {
  for (var i = 0; i + 6 <= secret.length; i++) {
    final piece = secret.substring(i, i + 6);
    if (text.contains(piece)) return piece;
  }
  return null;
}

/// The secrets of one synthetic household and the error texts that carry
/// them, as a careless message might.
({List<String> secrets, List<String> messages}) _case(Random r) {
  final h = Household.create(
      entropy: Uint8List.fromList(List.generate(64, (_) => r.nextInt(256))));
  final code = h.pairingCode;
  final key = base64.encode(h.key);
  final secrets = [
    code.substring(Household.codePrefix.length),
    key,
    h.id,
    h.deviceId,
  ];
  final messages = [
    'join failed for $code',
    'pasted "$code" then',
    'token=$code&x=1',
    'key $key at slot',
    'sync GET /v1/${h.id}?except=${h.deviceId} failed',
    'slot ${h.id}/${h.deviceId} gone',
  ];
  return (secrets: secrets, messages: messages);
}

Diagnostics _diag(List<String> errors) => Diagnostics(
      app: const SystemInfo(
        versionName: '1.0.31',
        versionCode: 31,
        android: '15',
        sdk: 35,
        device: 'test',
      ),
      settings: Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        language: AppLanguage.nl,
        country: Country.nl,
      ),
      notificationsAllowed: true,
      batteryUnrestricted: true,
      morningScheduled: true,
      lastForecastUtc: DateTime.utc(2027, 4, 10, 3, 31),
      lastBackgroundRunUtc: DateTime.utc(2027, 4, 10, 3, 31),
      recentErrors: errors,
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('2000 synthetic households: no piece of a secret in a logged line',
      () {
    final r = Random(1056);
    for (var n = 0; n < 2000; n++) {
      final c = _case(r);
      for (final m in c.messages) {
        final out = redactErrorMessage(m);
        for (final s in c.secrets) {
          expect(_leak(out, s), isNull, reason: '$m\n→ $out');
        }
      }
    }
  });

  test('the whole path: logError → recentErrors → the technical block',
      () async {
    final r = Random(2026);
    for (var round = 0; round < 20; round++) {
      final c = _case(r);
      for (final m in c.messages) {
        await logError('sync', StateError(m));
      }
      final text = diagnosticsText(_diag(await recentErrors()));
      expect(text, contains('recent errors:'));
      for (final s in c.secrets) {
        expect(_leak(text, s), isNull, reason: text);
      }
    }
  });

  test('ordinary error messages stay readable', () {
    expect(
        redactErrorMessage(
            'PlatformException(storekit2_restore_failed, null, null, null)'),
        'PlatformException(storekit#_restore_failed, null, null, null)');
    expect(redactErrorMessage('time-of-use contract unknown-provider-response'),
        'time-of-use contract unknown-provider-response');
    expect(redactErrorMessage('Bad state: No element'), 'Bad state: No element');
    expect(
        redactErrorMessage('HttpException: Connection closed before full '
            'header was received'),
        'HttpException: Connection closed before full header was received');
    expect(
        redactErrorMessage(
            'FormatException: Unexpected character (at character 12)'),
        'FormatException: Unexpected character (at character #)');
  });
}
