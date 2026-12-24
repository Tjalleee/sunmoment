// c5pkg7 (concurrentie p6, 21 November 2026): what a brand's manual calls
// the timer, for the help screen "Hoe zet ik de timer?" only
// (ui/timer_help.dart, behind [timerBrandsEnabled]). Text, never a choice:
// nothing here picks or pre-selects the user's timer kind (internal notes,
// keuze 1, and the decision of 12 November 2026).
//
// Every entry is one model whose manual was read, with the page it was read
// on. The research, with quotes and the brands left out (and why), is in
// internal notes. Add an entry only with a manual
// that was read; never a brand on its own.
library;

import '../core/appliance_spec.dart' show ApplianceId;
import '../core/day_plan.dart' show TimerKind;

/// One model's timer as its manual describes it.
class TimerBrandEntry {
  const TimerBrandEntry({
    required this.brand,
    required this.appliance,
    required this.model,
    required this.kind,
    required this.manualLanguage,
    required this.buttonName,
    required this.sourceUrl,
    this.sourceIsCopy = false,
    this.stepMinutes,
    this.minHours,
    this.maxHours,
  });

  /// The brand's name, as plain text (no logo).
  final String brand;

  /// Only the washing machine and the dishwasher have a timer question.
  final ApplianceId appliance;

  /// The model the manual is for; null for a maker's help page that
  /// names no model.
  final String? model;

  /// Which of the app's timer kinds the manual's description matches.
  final TimerKind kind;

  /// The language of the manual that was read ("nl", "en"). The name of
  /// the button is shown only in an app in that language: in another
  /// language it may be called something else, and we did not read it.
  final String manualLanguage;

  /// The name of the button or function, exactly as in the manual.
  final String buttonName;

  /// The page or PDF that was read (https).
  final String sourceUrl;

  /// True when [sourceUrl] is a copy (a shop or a manual site), not the
  /// maker's own site.
  final bool sourceIsCopy;

  /// The step the manual names (30 or 60 minutes), when one step holds
  /// for the whole range; null otherwise.
  final int? stepMinutes;

  /// The shortest time the manual names, in hours, when it names one.
  final int? minHours;

  /// The longest time the manual names, in hours.
  final int? maxHours;
}

/// The models read, by brand in alphabetical order (checked by
/// test/update5_c5pkg7_test.dart).
const timerBrandEntries = <TimerBrandEntry>[
  TimerBrandEntry(
    brand: 'AEG',
    appliance: ApplianceId.washer,
    model: 'L7FEC946U',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    maxHours: 20,
    sourceUrl:
        'https://www.manualslib.com/manual/2649267/Aeg-L7fec946u.html?page=18',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Bosch',
    appliance: ApplianceId.washer,
    model: 'WAY32841NL',
    kind: TimerKind.readyIn,
    manualLanguage: 'nl',
    buttonName: 'Klaar in',
    stepMinutes: 60,
    maxHours: 24,
    sourceUrl: 'https://media3.bosch-home.com/Documents/9000873365_A.pdf',
  ),
  TimerBrandEntry(
    brand: 'Bosch',
    appliance: ApplianceId.dishwasher,
    model: 'SMV4HDX52E',
    kind: TimerKind.startIn,
    manualLanguage: 'nl',
    buttonName: 'Tijdinstelling',
    maxHours: 24,
    sourceUrl: 'https://media3.bosch-home.com/Documents/9001451558_A.pdf',
  ),
  TimerBrandEntry(
    brand: 'Fisher & Paykel',
    appliance: ApplianceId.washer,
    model: 'WH8060J5',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    maxHours: 12,
    sourceUrl: 'https://www.fisherpaykel.com/on/demandware.static/-/'
        'Sites-fpa-master-catalog/default/dw18f52a9a/'
        'GeneralFiles-FisherPaykelAU/'
        'FP-UserGuide-en-WH8060J5-WH9060J5-Washer-0-433048B-NZ-AU.pdf',
  ),
  TimerBrandEntry(
    brand: 'Indesit',
    appliance: ApplianceId.washer,
    model: 'BWEBE 91496X WK N',
    kind: TimerKind.startIn,
    manualLanguage: 'nl',
    buttonName: 'Uitgestelde start',
    // 24 December 2026: the shop's new copy of the same manual ("Toets
    // UITGESTELDE START": the time until the start).
    sourceUrl: 'https://files.bemmelenkroon.nl/downloads/product/'
        '74771/cac68ad/handleiding.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'LG',
    appliance: ApplianceId.washer,
    model: 'J5',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay End',
    sourceUrl:
        'https://www.manualslib.com/manual/1699613/Lg-J5-Series.html?page=26',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Miele',
    appliance: ApplianceId.washer,
    model: 'WCD 320',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay start',
    maxHours: 24,
    sourceUrl:
        'https://www.manualslib.com/manual/2269244/Miele-Wcd-320.html?page=29',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Miele',
    appliance: ApplianceId.dishwasher,
    model: 'G 7311',
    kind: TimerKind.endTime,
    manualLanguage: 'en',
    buttonName: 'Finish at',
    sourceUrl:
        'https://www.manualslib.com/manual/3169474/Miele-G-7311.html?page=58',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Samsung',
    appliance: ApplianceId.washer,
    // The page is for Samsung's washing machines and names no model.
    model: null,
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay End',
    stepMinutes: 60,
    minHours: 3,
    maxHours: 19,
    sourceUrl: 'https://www.samsung.com/uk/support/home-appliances/'
        'how-do-i-set-up-the-delay-end-function-on-my-washing-machine/',
  ),
  TimerBrandEntry(
    brand: 'Siemens',
    appliance: ApplianceId.washer,
    model: 'WM16Y740NL',
    kind: TimerKind.readyIn,
    manualLanguage: 'nl',
    buttonName: 'Klaar in',
    stepMinutes: 60,
    maxHours: 24,
    sourceUrl: 'https://media3.bsh-group.com/Documents/9000766888_A.pdf',
  ),
  TimerBrandEntry(
    brand: 'Siemens',
    appliance: ApplianceId.washer,
    model: 'WD4HU541EU',
    kind: TimerKind.readyIn,
    manualLanguage: 'nl',
    buttonName: 'Klaar in',
    stepMinutes: 30,
    maxHours: 24,
    sourceUrl: 'https://media3.bsh-group.com/Documents/9001495848_C.pdf',
  ),
  TimerBrandEntry(
    brand: 'Westinghouse',
    appliance: ApplianceId.washer,
    model: 'WWF8025DQWA',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay End',
    minHours: 1,
    maxHours: 20,
    sourceUrl: 'https://www.westinghouse.com.au/documenthandler.ashx?file='
        'aHR0cHM6Ly9yZXNvdXJjZS5lbGVjdHJvbHV4LmNvbS5hdS9QdWJsaWMvRmlsZS8_'
        'SWQ9Mzc1MjQ1',
  ),
];

/// The brands in [timerBrandEntries], each once, in their order.
List<String> get timerBrands => [
      for (final e in timerBrandEntries)
        if (!_seenBefore(e)) e.brand,
    ];

bool _seenBefore(TimerBrandEntry e) {
  for (final o in timerBrandEntries) {
    if (identical(o, e)) return false;
    if (o.brand == e.brand) return true;
  }
  return false;
}

/// The entries of [brand], washing machine first.
List<TimerBrandEntry> timerBrandModels(String brand) => [
      for (final e in timerBrandEntries)
        if (e.brand == brand) e,
    ];
