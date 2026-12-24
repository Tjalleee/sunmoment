// The promise "Onafhankelijk" (Privacy and sources) says "Geen afspraken
// met energiebedrijven". The Tibber link needs an OAuth client, and
// registering one means accepting the developer terms of an energy
// company. Today no client is registered (kTibberClientId is empty) and
// the app has no referral or affiliate link, so the sentence holds. Once
// a client id is set, the wording must have been settled first (product
// decision); this test makes that step visible.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  test('no energy-company client while the promise says "no deals"', () {
    final promise = Strings.of(AppLanguage.nl).belofteOnafhankelijkCheck;
    expect(
      kTibberClientId.isEmpty ||
          !promise.contains('Geen afspraken met energiebedrijven'),
      isTrue,
      reason:
          'Tibber-client gezet terwijl de belofte nog "Geen afspraken '
          'met energiebedrijven" zegt: eerst de zin laten vaststellen.',
    );
  });
}
