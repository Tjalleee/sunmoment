// 23.7.1 / 23.5.1 / 23.5.2 / 23.6.1: the result of "Al eerder gekocht?"
// after "Gratis gebruiken" is said; loading circles and the grid company
// error are read out; spoken units take the right plural form.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/toegankelijk_impl2_22_test.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/settings/full_version_group.dart';

class _Shop implements Shop {
  final bool? answer;
  _Shop(this.answer);
  @override
  Future<String?> price() async => null;
  @override
  Future<StorePrice?> priceInfo() async => null;
  @override
  Future<bool> buy() async => false;
  @override
  Future<bool?> restore() async {
    if (answer == null) throw Exception('store gone');
    return answer;
  }

  @override
  Stream<ShopEvent> get changes => const Stream.empty();
}

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  for (final (answer, said) in [
    (true, () => S.gekocht),
    (false, () => S.herstelNogNiets),
    (null, () => S.winkelWegHier),
  ]) {
    testWidgets('23.7.1: restore after "gratis" is said ($answer)', (t) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final old = shop;
      shop = _Shop(answer);
      debugAnnounced = [];
      addTearDown(() {
        debugAnnounced = null;
        shop = old;
      });
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: ListView(children: [FreeChosenPart(onUnlocked: () {})]))));
      await t.tap(find.byKey(const ValueKey('gratis_herstel')));
      await t.pump();
      await t.pump();
      expect(debugAnnounced, [said()]);
      expect(find.text(said()), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  test('23.6.1: spoken units take the plural form', () {
    String a(AppLanguage l, int n) => Strings.of(l).ampSpoken(n);
    String k(AppLanguage l, int n) => Strings.of(l).kwhSpoken(n);
    const pl = AppLanguage.pl, cs = AppLanguage.cs, lt = AppLanguage.lt;
    expect([for (final n in [1, 2, 5, 12, 22, 32]) a(pl, n)], [
      '1 amper', '2 ampery', '5 amperów', '12 amperów', '22 ampery',
      '32 ampery'
    ]);
    expect([for (final n in [1, 2, 5, 12, 22, 32]) k(pl, n)], [
      '1 kilowatogodzina', '2 kilowatogodziny', '5 kilowatogodzin',
      '12 kilowatogodzin', '22 kilowatogodziny', '32 kilowatogodziny'
    ]);
    expect([for (final n in [1, 2, 5, 12, 22, 32]) a(cs, n)], [
      '1 ampér', '2 ampéry', '5 ampérů', '12 ampérů', '22 ampérů',
      '32 ampérů'
    ]);
    expect([for (final n in [1, 2, 5, 12, 22, 32]) k(cs, n)], [
      '1 kilowatthodina', '2 kilowatthodiny', '5 kilowatthodin',
      '12 kilowatthodin', '22 kilowatthodin', '32 kilowatthodin'
    ]);
    expect([for (final n in [1, 2, 5, 12, 21, 32]) a(lt, n)], [
      '1 amperas', '2 amperai', '5 amperai', '12 amperų', '21 amperas',
      '32 amperai'
    ]);
    expect([for (final n in [1, 2, 10, 12, 22]) k(lt, n)], [
      '1 kilovatvalandė', '2 kilovatvalandės', '10 kilovatvalandžių',
      '12 kilovatvalandžių', '22 kilovatvalandės'
    ]);
    expect(a(AppLanguage.en, 1), '1 ampere');
    expect(a(AppLanguage.en, 16), '16 amperes');
    expect(k(AppLanguage.en, 1), '1 kilowatt hour');
    expect(k(AppLanguage.en, 2), '2 kilowatt hours');
  });
}
