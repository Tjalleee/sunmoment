import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  test('Strings.of gives the Austrian German variant', () {
    final s = Strings.of(AppLanguage.de, austrian: true);
    expect(s.maandNaam(DateTime.january), 'Jänner');
    expect(Strings.of(AppLanguage.de).maandNaam(DateTime.january), 'Januar');
  });

  test('Norwegian label names Bokmål', () {
    expect(AppLanguage.nb.nativeName, 'Norsk bokmål');
  });
}
