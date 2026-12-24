import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/savings.dart';

void main() {
  test('full-width yen and unit are read as a price', () {
    expect(perKwhNumber('￥31', 'JPY'), 31);
    expect(perKwhNumber('３１円／ｋＷｈ', 'JPY'), 31);
    expect(perKwhNumber('31円/kWh', 'JPY'), 31);
  });
}
