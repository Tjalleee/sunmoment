// Review-N1731, Review-N1732, Review-N1740 (review repo, 18 Dec 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/brightsky.dart' show WeatherUnavailable;
import 'package:sunmoment/data/world_weather.dart';

void main() {
  final now = DateTime.utc(2026, 11, 8, 6);
  Map<String, dynamic> cell({List? b, List? d, List? t}) => {
        'run': '2026-11-08T00:00Z',
        'first': '2026-11-08T00:00Z',
        'b': b ?? List.filled(30, 100),
        'd': d ?? List.filled(30, 50),
        't': t ?? List.filled(30, 80),
      };
  Object run(Map<String, dynamic> c) =>
      cellStepsRun(c, 52.09, 5.12, nowUtc: now);

  test('N1732: hours without a temperature stay unknown', () {
    final r = cellStepsRun(cell(t: List.filled(10, 80)), 52.09, 5.12,
        nowUtc: now);
    expect(r.steps, hasLength(30));
    expect(r.steps[9].tempKnown, isTrue);
    expect(r.steps[9].temperatureC, 8.0);
    expect(r.steps.skip(10).every((s) => !s.tempKnown), isTrue);
  });

  test('N1740: unequal direct and diffuse series are refused (Review-031)', () {
    expect(() => run(cell(d: List.filled(29, 50))),
        throwsA(isA<WeatherUnavailable>()));
  });

  test('N1731: a null in a light series is refused, not read as 0', () {
    expect(() => run(cell(b: [...List.filled(29, 100), null])),
        throwsA(isA<WeatherUnavailable>()));
  });
}