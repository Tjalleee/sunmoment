// Persona audit F2 (6 December 2026): Germany, a system since 25 February
// 2025 (EEG § 9 Abs. 2, facts.json de-export-cap-60): the feed-in limit
// 60 % of the panels' power is suggested and filled in when the user says
// yes, visible and editable in "Teruglevergrens" (the plan's existing
// feed-in limit, core/day_inputs.dart). A limit the user typed is never
// changed.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

Settings _home({Country country = Country.de, int panels = 25}) => Settings(
    placeName: country == Country.de ? 'Frankfurt am Main' : 'Utrecht',
    country: country,
    lat: 50.1,
    lon: 8.7,
    hasPanels: true,
    panels: panels,
    wpPerPanel: 400);

void main() {
  setUp(() {
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  test('10 kWp in Germany, new system: 6000 W suggested', () {
    final s = _home();
    expect(s.totalKwp, closeTo(10, 1e-9));
    expect(s.deCapLimitW, isNull, reason: 'not answered yet');
    s.deNewSystem = true;
    expect(s.deCapLimitW, 6000);
  });

  test('the yes fills the empty limit in; the plan reads it', () {
    final s = _home();
    s.answerDeNewSystem(true);
    expect(s.deNewSystem, isTrue);
    expect(s.exportLimitW, 6000);
  });

  test('a limit the user typed stays; no clears only the suggestion', () {
    final s = _home()..exportLimitW = 4000;
    s.answerDeNewSystem(true);
    expect(s.exportLimitW, 4000);
    s.answerDeNewSystem(false);
    expect(s.exportLimitW, 4000, reason: 'typed by the user');
    final t = _home()..answerDeNewSystem(true);
    t.answerDeNewSystem(false);
    expect(t.exportLimitW, isNull, reason: 'the rule no longer applies');
    expect(t.deCapLimitW, isNull);
  });

  test('not elsewhere, not for a plug-in set, not without panels', () {
    expect((_home(country: Country.nl)..deNewSystem = true).deCapLimitW,
        isNull);
    expect((_home()
              ..deNewSystem = true
              ..plugInSolar = true)
            .deCapLimitW,
        isNull);
    expect((_home()
              ..deNewSystem = true
              ..hasPanels = false)
            .deCapLimitW,
        isNull);
  });

  test('the suggestion sentence names the watts in every language', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.de60Voorstel('6000 W'), contains('6000 W'), reason: l.name);
      expect(S.de60Voorstel('6000 W'), contains('60'), reason: l.name);
    }
    useLanguage(AppLanguage.nl);
  });

  test('the plan input carries the filled-in limit', () {
    final s = _home()..answerDeNewSystem(true);
    expect(planExportLimitKw(s), 6.0);
  });
}
