// IAMMETER (20 December 2026): the reader against answers of the maker's
// own simulators (simulator.iammeter.com/WEM3080/ and /WEM3050T/, read on
// 20-12-2026), which the maker pointed to for testing without hardware.
//
// The sign: in the three-phase answer, phase B has -977.3 W with more
// reverse kWh (1107.598) than forward kWh (611.870), and phase A +1497.6 W
// with forward kWh only. So + is power from the grid and - is power fed
// back, as the reader takes it (readers/iammeter.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/iammeter.dart';

void main() {
  final at = DateTime.utc(2026, 12, 20, 12);

  test('WEM3080 (one phase), with frequency and power factor added', () {
    final r = IammeterReader.parse({
      'method': '1-544',
      'mac': '020000003080',
      'version': 'simulator-1.0',
      'server': 'em',
      'SN': 'CZZHUQJA',
      'Data': [228.70, 6.55, 1498.6, 1415.24, 0.00, 50.00, 1.00],
    }, at);
    expect(r.gridW, closeTo(1498.6, 1e-9));
    expect(r.source, 'IAMMETER');
  });

  test('WEM3050T (three phases): the sum, feeding back on one phase', () {
    final r = IammeterReader.parse({
      'method': '4-9',
      'mac': '020000003050',
      'version': 'simulator-1.0',
      'server': 'em',
      'SN': '1AD9B537',
      'Datas': [
        [228.7, 6.548, 1497.6, 1415.242, 0.000, 50.00, 1.00],
        [228.7, 4.320, -977.3, 611.870, 1107.598, 50.00, 0.99],
        [220.0, 0.000, 0.0, 0.000, 0.000, 0.00, 0.00],
      ],
    }, at);
    expect(r.gridW, closeTo(520.3, 1e-9));
  });

  test('flipped by the user: the other way round', () {
    final r = IammeterReader.parse({
      'Data': [228.70, 6.55, 1498.6, 1415.24, 0.00, 50.00, 1.00],
    }, at, flip: true);
    expect(r.gridW, closeTo(-1498.6, 1e-9));
  });
}
