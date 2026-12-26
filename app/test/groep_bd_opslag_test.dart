// Two faults at once in the phone's storage: nothing old stays on the
// widget, and an import that fails puts back what was there.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';

/// Removing the import mark fails [times] times.
base class _Stuck extends InMemorySharedPreferencesAsync {
  int times;
  _Stuck(this.times) : super.empty();

  @override
  Future<bool> clear(ClearPreferencesParameters parameters,
      SharedPreferencesOptions options) async {
    if ((parameters.filter.allowList?.contains(phoneMoveIncomingKey) ??
            false) &&
        times-- > 0) {
      throw PlatformException(code: 'IOException', message: 'ENOSPC');
    }
    return super.clear(parameters, options);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('settings that broke: the background run takes the old times off '
      'the widget too', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    SharedPreferences.setMockInitialValues({
      'settings_v1': '{"lat": 52.1, "lo',
      'zn_today_until': '1800000000000',
      'zn_tomorrow_until': '1800086400000',
      'zn_stale': 'Je proefperiode is voorbij',
      'zn_shortcuts': '[{"id":"x"}]',
    });
    var redrawn = 0;
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('app.sunmoment/widget'),
        (c) async {
      if (c.method == 'update') redrawn++;
      return null;
    });
    await runMorningPipeline(background: true);
    final p = await SharedPreferences.getInstance();
    expect(p.containsKey('zn_today_until'), isFalse);
    expect(p.containsKey('zn_tomorrow_until'), isFalse);
    expect(p.containsKey('zn_stale'), isFalse,
        reason: 'the trial did not end');
    expect(p.getString('settings_v1'), '{"lat": 52.1, "lo');
    expect(redrawn, 1);
    // Once: the next runs have nothing left to do.
    await runMorningPipeline(background: true);
    expect(redrawn, 1);
  });

  test('an import that fails while its mark cannot go: all is put back',
      () async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).save();
    final text = await buildPhoneMoveFile(note: 'n');

    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance = _Stuck(1);
    await Settings(placeName: 'Zwolle', lat: 52.5, lon: 6.1).save();
    await SunLog([]).logDone(DateTime(2026, 11, 20), 'washer');
    final write = ShiftLog.write;
    ShiftLog.write = (_) async => throw StateError('disk full');
    addTearDown(() => ShiftLog.write = write);
    await expectLater(applyPhoneMove(readPhoneMoveFile(text)),
        throwsA(isA<PhoneMoveWriteError>()));
    expect((await Settings.load())!.placeName, 'Zwolle');
    expect((await SunLog.load()).isLogged(DateTime(2026, 11, 20), 'washer'),
        isTrue);
    // The screen said it did not work: the next start does not do it.
    expect(await finishPhoneMove(), isFalse);
    expect((await Settings.load())!.placeName, 'Zwolle');
  });

  test('an old log with something else in its list still opens', () async {
    await SharedPreferencesAsync().setString('sun_log_v1', '[{}]');
    expect((await SunLog.load()).entries, isEmpty);
  });

  for (final bad in const [
    '"starts":[]',
    '"taps":"x"',
    '"runs":"12"',
    '"cheered":{}',
    '"mates":[1]',
    '"mateSaved":7',
    '"mateStarts":"x"',
    '"saved":[]',
  ]) {
    test('one broken part of the log ($bad) keeps the runs', () async {
      final text = '{"own":["2026-11-20|washer"],$bad}';
      await SharedPreferencesAsync().setString('sun_log_v2', text);
      expect(
          (await SunLog.load()).isLogged(DateTime(2026, 11, 20), 'washer'),
          isTrue);
      // What was there is kept aside before a save replaces it.
      expect(
          await SharedPreferencesAsync().getString(SunLog.corruptBackupKey),
          text);
    });
  }
}
