// 18.4.1: on the last trial day the app names the time the trial ends.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  // Start 1 June 2026 at 14:30 Amsterdam (12:30 UTC): ends 22 June 14:30.
  final start = DateTime.utc(2026, 6, 1, 12, 30);
  final access = Access(trialStartUtc: start, purchased: false);

  test('later today: "eindigt vandaag om"', () {
    expect(trialEndText(access, DateTime.utc(2026, 6, 22, 8)),
        'Proefperiode: eindigt vandaag om 14:30');
  });

  test('tomorrow early, within 24 hours: "eindigt morgen om"', () {
    // Start at 01:00 Amsterdam: ends 22 June at 01:00.
    final early = Access(
        trialStartUtc: DateTime.utc(2026, 5, 31, 23), purchased: false);
    expect(trialEndText(early, DateTime.utc(2026, 6, 21, 20)),
        'Proefperiode: eindigt morgen om 01:00');
  });

  test('more than 24 hours away, after the end, or bought: nothing', () {
    expect(trialEndText(access, DateTime.utc(2026, 6, 20, 12)), isNull);
    expect(trialEndText(access, DateTime.utc(2026, 6, 22, 13)), isNull);
    expect(
        trialEndText(Access(trialStartUtc: start, purchased: true),
            DateTime.utc(2026, 6, 22, 8)),
        isNull);
  });

  test('both texts exist in every language', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.proefEindigtOm('9:05'), contains('9:05'), reason: l.name);
      expect(s.proefEindigtMorgenOm('9:05'), contains('9:05'),
          reason: l.name);
    }
  });
}
