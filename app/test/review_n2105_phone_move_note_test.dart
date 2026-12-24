// Review-N2105 (review repo, 18 Dec 2026).
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';

void _emptyPhone() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  FlutterSecureStorage.setMockInitialValues({});
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Review-N2105: a failed move leaves no "setting went back" note',
      () async {
    _emptyPhone();
    await Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).save();
    final j = jsonDecode(await buildPhoneMoveFile(note: 'n'))
        as Map<String, dynamic>;
    (j['settings'] as Map<String, dynamic>)['eveningHour'] = 'laat';
    _emptyPhone();
    await Settings(placeName: 'Zwolle', lat: 52.5, lon: 6.1).save();
    final write = ShiftLog.write;
    ShiftLog.write = (_) async => throw StateError('disk full');
    addTearDown(() => ShiftLog.write = write);
    await expectLater(applyPhoneMove(readPhoneMoveFile(jsonEncode(j))),
        throwsA(isA<PhoneMoveWriteError>()));
    expect((await Settings.load())!.placeName, 'Zwolle');
    expect(await Settings.resetField(), isNull); // fails now: 'eveningHour'
  });
}
