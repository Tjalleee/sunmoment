// Starting the app when a part of the phone does not answer.
import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/start_over.dart';

class _Silent extends Fake implements FlutterSecureStorage {
  @override
  dynamic noSuchMethod(Invocation i) =>
      Completer<Map<String, String>>().future;
}

void main() {
  test('a key store that never answers does not keep the app from opening',
      () async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await wipeSecretsOnFreshInstall(
            store: _Silent(), limit: const Duration(milliseconds: 100))
        .timeout(const Duration(seconds: 5));
  });
}
