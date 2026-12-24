// Review 6, §11.17 (round 3): Access does not read the settings from
// storage again when the caller hands them over.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';

Settings home({required bool panels}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    contract: const Contract(kind: ContractKind.single));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('load and startTrialIfNeeded use the settings they are given',
      () async {
    // Nothing is stored: without the parameter there are no settings, so
    // the normal trial starts and nothing counts as "nothing to lock".
    await Access.startTrialIfNeeded();
    expect((await Access.load()).nothingToLock, isFalse);
    expect((await Access.load()).trialStartUtc, isNotNull);

    // Handed over (not stored): the answer follows these settings.
    final free = home(panels: false), panels = home(panels: true);
    expect((await Access.load(settings: free)).nothingToLock, isTrue);
    expect((await Access.load(settings: panels)).nothingToLock, isFalse);
    // And storage is still what counts without them.
    expect((await Access.load()).nothingToLock, isFalse);
  });
}
