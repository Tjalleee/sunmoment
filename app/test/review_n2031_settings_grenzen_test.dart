// Review-N2036, Review-N2037 (review repo, 18 Dec 2026): Exacte grenzen van de meldingstijd uit een opgeslagen/gedeeld bestand (0 en 23:59 blijven, 24/60 wordt 07:30) zijn niet gepind; alleen een extreme waarde (99:263). Een off-by-one zou de ochtendmelding stil verzetten.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/settings.dart';

void main() {
  test('Review-N2036/37: notifyHour 0..23 and notifyMinute 0..59 inclusive; one past is the default', () {
    Map<String, dynamic> j(int h, int m) => {
          ...Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson(),
          'notifyHour': h,
          'notifyMinute': m,
        };
    final lo = Settings.fromJson(j(0, 0));
    expect((lo.notifyHour, lo.notifyMinute), (0, 0));
    final hi = Settings.fromJson(j(23, 59));
    expect((hi.notifyHour, hi.notifyMinute), (23, 59));
    final out = Settings.fromJson(j(24, 60));
    expect((out.notifyHour, out.notifyMinute), (7, 30));
    final neg = Settings.fromJson(j(-1, -1));
    expect((neg.notifyHour, neg.notifyMinute), (7, 30));
  });
}
