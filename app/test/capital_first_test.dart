import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings_nl.dart';
import 'package:sunmoment/l10n/strings_tr.dart';

void main() {
  test('capitalFirst: Turkish dotted i, other languages as usual', () {
    expect(const StringsTr().capitalFirst('ilk gün'), 'İlk gün');
    expect(const StringsTr().capitalFirst('ışık'), 'Işık');
    expect(const StringsNl().capitalFirst('iets'), 'Iets');
    expect(const StringsNl().capitalFirst(''), '');
  });
}
