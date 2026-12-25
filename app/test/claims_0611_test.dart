// Claims check of 6 November 2026 (internal notes):
// texts that promised more than the app does.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';

Diagnostics _diag(Settings s) => Diagnostics(
      app: const SystemInfo(
          versionName: '1',
          versionCode: 1,
          android: '15',
          sdk: 35,
          device: 'Pixel 8'),
      settings: s,
      notificationsAllowed: true,
      morningChannelOn: true,
      batteryUnrestricted: true,
      morningScheduled: false,
      lastForecastUtc: null,
      lastBackgroundRunUtc: clock.now().toUtc(),
      unlocked: true,
    );

Settings _utrecht({bool panels = true}) => Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      language: AppLanguage.nl,
      country: Country.nl,
    )..hasPanels = panels;

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('the new and changed texts in every language', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      // Without panels the check names no sunny days.
      expect(s.checkGeplandGeenPanelen.trim(), isNotEmpty, reason: l.name);
      expect(s.checkGeplandGeenPanelen, isNot(s.checkGepland(false)),
          reason: l.name);
      // The short trial text is the first sentence of the long one: it
      // promises nothing free after the trial.
      expect(s.proefStartUitleg(21), startsWith(s.proefStartKort(21)),
          reason: l.name);
      expect(s.proefStartKort(21), contains('21'), reason: l.name);
      expect(s.proefStartKort(21).length,
          lessThan(s.proefStartUitleg(21).length),
          reason: l.name);
      // The overview's money line: the kWh sentence, then how the money
      // is counted (only the extra own sun, product decision of
      // 6 November 2026), no longer "what each run uses × …".
      expect(s.overzichtUitleg(geld: true),
          startsWith(s.overzichtUitleg(geld: false)),
          reason: l.name);
      if (l != AppLanguage.nl) {
        expect(s.checkGeplandGeenPanelen,
            isNot(Strings.of(AppLanguage.nl).checkGeplandGeenPanelen),
            reason: l.name);
      }
    }
  });

  test('the notification check without panels gives the cheap-hours reason',
      () {
    final now = clock.now().toUtc();
    String planned(Settings s) => notificationCheck(_diag(s), nowUtc: now)
        .firstWhere((c) => !c.ok)
        .text;
    expect(planned(_utrecht()), S.checkGepland(false));
    // One price all day: the app sends nothing, and says so.
    expect(planned(_utrecht(panels: false)), S.meldingenGeenTijd);
    // With cheap hours: the cheap-hours reason.
    const night = Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(23 * 60, 7 * 60)],
          prices: {Band.peak: 0.30, Band.offPeak: 0.20},
          currency: 'EUR');
    expect(planned(_utrecht(panels: false)..contract = night),
        S.checkGeplandGeenPanelen);
  });
}
