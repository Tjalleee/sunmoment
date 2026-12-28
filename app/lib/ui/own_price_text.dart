// UURPRIJS THUIS (27 December 2026): the words for who tells the user's own
// price (data/own_price.dart).
library;

import '../core/place_clock.dart';
import '../data/own_price.dart';
import '../l10n/strings.dart';

/// "Bron: Tibber (je eigen contract)", "Bron: evcc (bij je thuis)".
String ownPriceSourceText(OwnPriceSource o) => o == OwnPriceSource.tibber
    ? S.eigenPrijsBron
    : S.thuisPrijsBron(ownPriceBoxName(o));

/// The box as its maker writes it: 'evcc', 'AMS reader'.
String ownPriceBoxName(OwnPriceSource o) => o.protocol?.brand ?? 'Tibber';

/// How far the kept own prices go, to [until] (after [nowUtc]).
String ownPriceKnownText(DateTime until, DateTime nowUtc) {
  final now = placeTime(nowUtc);
  final tomorrow = placeDateUtc(now.year, now.month, now.day + 1);
  final dayAfter = placeDateUtc(now.year, now.month, now.day + 2);
  if (!until.isBefore(dayAfter)) return S.eigenPrijsBekendMorgen;
  if (until == tomorrow) return S.eigenPrijsBekendVandaag;
  return S.eigenPrijsBekendTot(until.isBefore(tomorrow)
      ? S.vandaagTijd(clockAt(until))
      : S.morgenTijd(clockAt(until)));
}
