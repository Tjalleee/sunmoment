// Review (onboarding and settings): a shared settings file keeps the
// panels, Wp per panel and directions within what the app allows.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/settings.dart';

void main() {
  test('imported counts, Wp and directions stay within the app limits', () {
    final j = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson()
      ..['panels'] = 999
      ..['wpPerPanel'] = 5000
      ..['azimuthDeg'] = -90
      ..['twoSided'] = true
      ..['azimuth2Deg'] = 450
      ..['panelsSide2'] = 999;
    final s = Settings.fromJson(j);
    expect(s.panels, Settings.maxPanels);
    expect(s.wpPerPanel, Settings.maxWpPerPanel);
    expect(s.azimuthDeg, 270);
    expect(s.azimuth2Deg, 90);
    expect(s.panelsSide2, Settings.maxPanels);
  });
}
