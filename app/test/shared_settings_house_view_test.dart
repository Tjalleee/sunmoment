import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/sync/shared_settings.dart';

void main() {
  final a = '${CustomAppliance.idPrefix}a';
  final b = '${CustomAppliance.idPrefix}b';
  final x = '${CustomAppliance.idPrefix}x';
  final y = '${CustomAppliance.idPrefix}y';

  test('readyBy of an unknown own appliance falls back to its id', () {
    final v = SharedSettingsStore.houseView({
      'customAppliances': <Object>[],
      'readyBy': {a: '07:00'},
    });
    expect(v['readyBy'], {'name:$a': '07:00'});
  });

  test('two own appliances with one name: nothing lost, order free', () {
    Map<String, dynamic> phone(String i, String j) => {
          'customAppliances': [
            {'id': i, 'name': 'Pomp', 'watts': 100},
            {'id': j, 'name': 'Pomp', 'watts': 200},
          ],
          'readyBy': {i: '07:00', j: '08:00'},
          'machineNotes': {i: 'kelder', j: 'tuin'},
        };
    final one = SharedSettingsStore.houseView(phone(a, b));
    final two = SharedSettingsStore.houseView(phone(y, x));
    expect((one['readyBy'] as Map)['name:Pomp'], hasLength(2));
    expect(one, two);
  });
}
