// Review-N2029 (review repo, 18 Dec 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/background/widget_sync.dart';

import 'acties_2710_test.dart' as acties;

void main() {
  test('broken zn_today_runs: the tick is kept, the line stays', () async {
    await acties.setUpPhone(); // fake notifications + in-memory prefs
    SharedPreferences.setMockInitialValues({
      'zn_today_date': '2026-12-18',
      'zn_today_runs': '{kapot',
      'zn_today_line': 'Wasmachine start 11:00',
    });
    await markWidgetRunDone(DateTime(2026, 12, 18), 'wasmachine');
    final p = await SharedPreferences.getInstance();
    expect(p.getStringList('zn_done'), contains('2026-12-18|wasmachine'));
    expect(p.getString('zn_done_flat'), '2026-12-18|wasmachine');
    expect(p.getString('zn_today_line'), 'Wasmachine start 11:00');
  });
}