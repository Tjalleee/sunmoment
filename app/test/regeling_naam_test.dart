import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings_fr.dart';
import 'package:sunmoment/l10n/strings_nl.dart';

void main() {
  test('Walloon "compensation" reads as this language\'s word', () {
    expect(StringsNl().regelingNaam('compensation'), 'salderen');
    expect(StringsFr().regelingNaam('compensation'), 'compensation');
    expect(StringsNl().regelingNaam('scambio sul posto'), 'scambio sul posto');
  });
}
