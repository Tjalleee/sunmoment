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

import 'dart:math' show min;

import '../core/day_plan.dart' show TimerKind;
import 'places.dart' show foldForSearch;

/// The kinds of machine in the list, in the order of their chips on the
/// help screen. Wider than ApplianceId (core/appliance_spec.dart): the
/// planner knows three built-in machines, a timer sits on many more.
enum TimerMachine {
  washer,
  washerDryer,
  dishwasher,
  dryer,
  waterHeater,
  airco,
  car,
  charger,
  poolPump,
  dehumidifier,
  riceCooker,
  slowCooker,
  breadMaker,
}

/// How a set timer is cancelled.
enum TimerCancel {
  switchOff,
  pressToZero,
  pauseThenZero,
  holdStart,
  holdTimer,
  pressTimer,
  otherProgramme,
}

/// What the manual says a power cut does to a set timer.
enum TimerPowerCut { timerLost, setClock, clockKeeps }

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
    this.halfHoursUpTo,
    this.minHours,
    this.maxHours,
    this.maxVaries = false,
    this.clockWindow = false,
    this.startClock = false,
    this.startPlusHours = false,
    this.cancel,
    this.extraPressStarts = false,
    this.powerCut,
    this.noTimerPlug = false,
    this.shortStartsNow = false,
    this.oneScheduleOnly = false,
    this.unlockFirst = false,
    this.flapButton = false,
    this.faultModels,
  });

  /// The brand's name, as plain text (no logo).
  final String brand;

  /// The kind of machine.
  final TimerMachine appliance;

  /// The model the manual is for; null for a maker's help page that
  /// names no model (or its address, when a second page differs).
  final String? model;

  /// Which of the app's timer kinds the manual's description matches.
  final TimerKind kind;

  /// The language of the manual that was read ("nl", "en", "de"). The name of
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

  /// The step the manual names, minutes, when one step holds for the whole
  /// range; null otherwise. One of Settings.timerStepChoices, or 10 (rice
  /// cookers, bread makers, air conditioners).
  final int? stepMinutes;

  /// Half hours up to this many minutes, whole hours above it; null when
  /// the manual names no such change. In the app such a timer goes in whole
  /// hours: those can always be set.
  final int? halfHoursUpTo;

  /// The shortest time the manual names, in hours, when it names one.
  final int? minHours;

  /// The longest time the manual names, in hours.
  final int? maxHours;

  /// True when the maker says that [maxHours] differs per model.
  final bool maxVaries;

  /// True for a timer with an on and an off time on the clock. Its [kind]
  /// is [TimerKind.none]: the app gives the times, not a number of hours.
  final bool clockWindow;

  /// True for a timer with only a start time on the clock. Its [kind] is
  /// [TimerKind.none], as with [clockWindow].
  final bool startClock;

  /// True for a timer with a start time on the clock and a number of
  /// hours. Its [kind] is [TimerKind.none], as with [clockWindow].
  final bool startPlusHours;

  /// How to cancel, when the manual says so.
  final TimerCancel? cancel;

  /// True when one more press after the timer went off starts the
  /// programme.
  final bool extraPressStarts;

  /// What a power cut does, when the manual says so.
  final TimerPowerCut? powerCut;

  /// True when the manual forbids an external switching device, such as a
  /// timer, between the socket and the machine.
  final bool noTimerPlug;

  /// True when a time shorter than the programme starts it at once.
  final bool shortStartsNow;

  /// True when a schedule in the car and one in the charger can block
  /// each other.
  final bool oneScheduleOnly;

  /// True when a locked charger does not start its schedule.
  final bool unlockFirst;

  /// True when the car waits only after a press on the button in its
  /// charging flap, within a minute of locking it.
  final bool flapButton;

  /// Models with a timer fault the maker announced ([sourceUrl]).
  final String? faultModels;
}

/// The models read, by brand in alphabetical order whatever the case
/// ("go-e" between GE and Gorenje; checked by
/// test/update5_c5pkg7_test.dart).
const timerBrandEntries = <TimerBrandEntry>[
  TimerBrandEntry(
    brand: 'AEG',
    appliance: TimerMachine.washer,
    model: 'L7FEC946U',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    halfHoursUpTo: 90,
    maxHours: 20,
    sourceUrl:
        'https://www.manualslib.com/manual/2649267/Aeg-L7fec946u.html?page=18',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'AEG',
    appliance: TimerMachine.washer,
    model: 'LTR7E70268',
    kind: TimerKind.startIn,
    manualLanguage: 'de',
    buttonName: 'Zeitvorwahl',
    halfHoursUpTo: 90,
    maxHours: 20,
    cancel: TimerCancel.pauseThenZero,
    sourceUrl:
        'https://electrolux.bynder.com/asset/666f1ed8-1040-4f0e-8d1d-07'
        'e2c48ab454/250125G24W-pdf.pdf',
  ),
  TimerBrandEntry(
    brand: 'AEG',
    appliance: TimerMachine.dishwasher,
    model: null,
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay start',
    minHours: 1,
    maxHours: 24,
    sourceUrl:
        'https://support.aeg.co.uk/support-articles/article/symbols-and'
        '-programmes-on-your-aeg-dishwasher',
  ),
  TimerBrandEntry(
    brand: 'Amica',
    appliance: TimerMachine.dishwasher,
    model: 'ZWV624W, ZWV624I',
    kind: TimerKind.startIn,
    manualLanguage: 'pl',
    buttonName: 'czas opóźnienia uruchomienia programu',
    minHours: 1,
    maxHours: 24,
    sourceUrl:
        'https://file.amica.pl/b/e/9/e/be9e912b6a0a18f9b1842b324015cdf7'
        'f1dcb3d8_SER_0002707_ART.pdf',
  ),
  TimerBrandEntry(
    brand: 'Amica',
    appliance: TimerMachine.dishwasher,
    model: 'ZIM 416',
    kind: TimerKind.startIn,
    manualLanguage: 'pl',
    buttonName: 'Przycisk opóźnienia startu',
    stepMinutes: 180,
    maxHours: 12,
    sourceUrl:
        'https://file.amica.pl/e/2/f/e/e2fe301c91a9f4da910b7a4f06ff2c5b'
        '82dd697b_SER_0002588_ART.pdf',
  ),
  TimerBrandEntry(
    brand: 'AQUA',
    appliance: TimerMachine.washer,
    model: 'AQW-S7E2',
    kind: TimerKind.readyIn,
    manualLanguage: 'ja',
    buttonName: '予約',
    maxHours: 12,
    powerCut: TimerPowerCut.timerLost,
    sourceUrl:
        'https://aqua-has.com/wp-content/uploads/2023/02/AQW-S7E2_manua'
        'l_20220616.pdf',
  ),
  TimerBrandEntry(
    brand: 'AQUA',
    appliance: TimerMachine.washer,
    model: 'AQW-KS6E',
    kind: TimerKind.readyIn,
    manualLanguage: 'ja',
    buttonName: '予約',
    stepMinutes: 60,
    maxHours: 12,
    cancel: TimerCancel.switchOff,
    powerCut: TimerPowerCut.timerLost,
    sourceUrl:
        'https://aqua-has.com/wp-content/uploads/2021/11/torisetsu_3312'
        '0170913094214.pdf',
  ),
  TimerBrandEntry(
    brand: 'Ariston',
    appliance: TimerMachine.waterHeater,
    model: 'Nuos Plus S2',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'PRGTIME',
    clockWindow: true,
    sourceUrl:
        'https://qualityheating.co.uk/cdn/shop/files/Ariston_Nuos_P'
        'lus_S2_Manual.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Aroma',
    appliance: TimerMachine.riceCooker,
    model: 'MTC-8010',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay Timer',
    minHours: 1,
    maxHours: 15,
    sourceUrl:
        'https://www.aromaco.com/wp-content/uploads/2021/08/MTC-8010_ma'
        'nual.pdf',
  ),
  TimerBrandEntry(
    brand: 'Asko',
    appliance: TimerMachine.washer,
    model: 'WM86L',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay start',
    halfHoursUpTo: 360,
    maxHours: 24,
    cancel: TimerCancel.holdStart,
    noTimerPlug: true,
    sourceUrl:
        'https://partners.gorenje.com/fts/htmlNavodila/951604en.html',
  ),
  TimerBrandEntry(
    brand: 'AstralPool',
    appliance: TimerMachine.poolPump,
    model: 'Viron P320/P520 XT',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'TMR',
    clockWindow: true,
    sourceUrl:
        'https://cdn.shopify.com/s/files/1/1218/7656/files/Astral_V'
        'iron_XT_Manual.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Balay',
    appliance: TimerMachine.washer,
    model: null,
    kind: TimerKind.readyIn,
    manualLanguage: 'es',
    buttonName: 'terminado en',
    stepMinutes: 60,
    maxHours: 24,
    sourceUrl: 'https://media3.bsh-group.com/Documents/9001085360_C.pdf',
  ),
  TimerBrandEntry(
    brand: 'Balay',
    appliance: TimerMachine.dishwasher,
    model: '3VF5012NP',
    kind: TimerKind.startIn,
    manualLanguage: 'es',
    buttonName: 'Programación diferida',
    stepMinutes: 180,
    maxHours: 9,
    cancel: TimerCancel.pressToZero,
    noTimerPlug: true,
    sourceUrl: 'https://media3.bsh-group.com/Documents/9001831803_D.pdf',
  ),
  TimerBrandEntry(
    brand: 'Balay',
    appliance: TimerMachine.dishwasher,
    model: '3VT4031NA',
    kind: TimerKind.startIn,
    manualLanguage: 'es',
    buttonName: 'Programación diferida',
    stepMinutes: 180,
    maxHours: 9,
    cancel: TimerCancel.pressToZero,
    sourceUrl: 'https://media3.bsh-group.com/Documents/9001839872_A.pdf',
  ),
  TimerBrandEntry(
    brand: 'Balay',
    appliance: TimerMachine.dishwasher,
    model: '3VF6360SA',
    kind: TimerKind.startIn,
    manualLanguage: 'es',
    buttonName: 'Programación diferida',
    cancel: TimerCancel.pressToZero,
    sourceUrl: 'https://media3.bsh-group.com/Documents/9001955028_B.pdf',
  ),
  TimerBrandEntry(
    brand: 'Bauknecht',
    appliance: TimerMachine.washer,
    model: 'B W 9A30 BS',
    kind: TimerKind.readyIn,
    manualLanguage: 'de',
    buttonName: 'Endzeit',
    maxHours: 24,
    sourceUrl: 'https://manuals.coolblue.de/28/bauknecht-b-w-9a30-bs.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Bauknecht',
    appliance: TimerMachine.washer,
    model: 'WAPC 86560',
    kind: TimerKind.startIn,
    manualLanguage: 'de',
    buttonName: 'Startvorwahl',
    cancel: TimerCancel.switchOff,
    noTimerPlug: true,
    sourceUrl:
        'https://cdn.migros.ch/mservice-documents/58e6a02ade75c272cede1'
        '24b2a7fd7e801760daa/bedienungsanleitung.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Beko',
    appliance: TimerMachine.washer,
    model: null,
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Time Delay',
    maxHours: 24,
    cancel: TimerCancel.switchOff,
    sourceUrl:
        'https://www.beko.co.uk/support/how-to-guides/washing-machines/'
        'how-to-use-the-delay-function-on-your-washing-machine',
  ),
  TimerBrandEntry(
    brand: 'Beko',
    appliance: TimerMachine.washer,
    model: 'WTL72051W',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delayed Start',
    stepMinutes: 180,
    maxHours: 9,
    cancel: TimerCancel.pressToZero,
    sourceUrl:
        'https://www.appliancesdirect.co.uk/PDFs/WTL72051W_UserManual1.'
        'PDF?v=1',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Beko',
    appliance: TimerMachine.washer,
    model: 'WTG641M1',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delayed Start',
    stepMinutes: 60,
    maxHours: 19,
    sourceUrl: 'https://storage.beko.co.uk/bekoupload/manuals/WTG641M1.pdf',
  ),
  TimerBrandEntry(
    brand: 'Beko',
    appliance: TimerMachine.dishwasher,
    model: 'DIN15210',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Time Delay',
    maxHours: 9,
    cancel: TimerCancel.holdStart,
    sourceUrl:
        'https://storage.beko.co.uk/bekoupload/manuals/DIN15210.pdf',
  ),
  TimerBrandEntry(
    brand: 'Beko',
    appliance: TimerMachine.dryer,
    model: null,
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Time Delay',
    maxHours: 24,
    cancel: TimerCancel.otherProgramme,
    sourceUrl:
        'https://www.beko.co.uk/support/how-to-guides/tumble-dryers/how'
        '-to-use-the-delay-function-on-your-tumble-dryer',
  ),
  TimerBrandEntry(
    brand: 'Bosch',
    appliance: TimerMachine.washer,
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
    appliance: TimerMachine.dishwasher,
    model: 'SMV4HDX52E',
    kind: TimerKind.startIn,
    manualLanguage: 'nl',
    buttonName: 'Tijdinstelling',
    maxHours: 24,
    noTimerPlug: true,
    sourceUrl: 'https://media3.bosch-home.com/Documents/9001451558_A.pdf',
  ),
  TimerBrandEntry(
    brand: 'Bosch',
    appliance: TimerMachine.dishwasher,
    model: 'SMV25EX02E',
    kind: TimerKind.startIn,
    manualLanguage: 'fr',
    buttonName: 'Départ différé',
    stepMinutes: 180,
    maxHours: 9,
    cancel: TimerCancel.pressToZero,
    noTimerPlug: true,
    sourceUrl:
        'https://media3.bosch-home.com/Documents/9001932102_A.pdf',
  ),
  TimerBrandEntry(
    brand: 'Bosch',
    appliance: TimerMachine.dishwasher,
    model: 'SKS2ITI00E',
    kind: TimerKind.startIn,
    manualLanguage: 'fr',
    buttonName: 'Départ différé',
    maxHours: 24,
    cancel: TimerCancel.pressToZero,
    noTimerPlug: true,
    sourceUrl:
        'https://media3.bosch-home.com/Documents/9001941094_B.pdf',
  ),
  TimerBrandEntry(
    brand: 'Bosch',
    appliance: TimerMachine.dishwasher,
    model: 'SMI6EBS02E',
    kind: TimerKind.startIn,
    manualLanguage: 'fr',
    buttonName: 'Départ différé',
    maxHours: 24,
    cancel: TimerCancel.pressToZero,
    noTimerPlug: true,
    sourceUrl:
        'https://media3.bosch-home.com/Documents/9001865475_B.pdf',
  ),
  TimerBrandEntry(
    brand: 'Bosch',
    appliance: TimerMachine.dryer,
    model: 'WQG24591BY',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Finished in',
    noTimerPlug: true,
    sourceUrl:
        'https://media3.bosch-home.com/Documents/9001987596_A.pdf',
  ),
  TimerBrandEntry(
    brand: 'Brastemp',
    appliance: TimerMachine.washer,
    model: 'BWT15A9, BWT16A9',
    kind: TimerKind.startIn,
    manualLanguage: 'pt',
    buttonName: 'Agendar início',
    maxHours: 10,
    sourceUrl:
        'https://www.brastemp.com.br/experience/tech/como-usar-a-maquin'
        'a-de-lavar-brastemp-bwt15a9-bwt16a9',
  ),
  TimerBrandEntry(
    brand: 'Brastemp',
    appliance: TimerMachine.dishwasher,
    model: null,
    kind: TimerKind.startIn,
    manualLanguage: 'pt',
    buttonName: 'Adiar início',
    maxHours: 12,
    sourceUrl:
        'https://www.brastemp.com.br/experience/tech/como-usar-a-lava-l'
        'oucas-brastemp-10-servicos/',
  ),
  TimerBrandEntry(
    brand: 'BYD',
    appliance: TimerMachine.car,
    model: 'Atto 3',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Scheduled Charging',
    startClock: true,
    sourceUrl:
        'https://www.byd.com/material/byd-site/eu/support/service/manua'
        'l/20250812/BYD%20ATTO%203%202024%20Owner%27s%20Manual-Left-han'
        'd%20Drive-EN.pdf',
  ),
  TimerBrandEntry(
    brand: 'Candy',
    appliance: TimerMachine.washer,
    model: 'Aqua 100',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Start delay',
    stepMinutes: 180,
    maxHours: 9,
    sourceUrl:
        'https://www.ruka.fi/sites/ruka/files/inline-files/AR55%20Candy'
        '%20Aqua%20100%20washing%20machine%20ENG.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'ChargePoint',
    appliance: TimerMachine.charger,
    model: 'Home Flex',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Schedule',
    clockWindow: true,
    sourceUrl: 'https://www.chargepoint.com/drivers/home/settings/flex/',
  ),
  TimerBrandEntry(
    brand: 'Chevrolet',
    appliance: TimerMachine.car,
    model: null,
    kind: TimerKind.endTime,
    manualLanguage: 'en',
    buttonName: 'Departure schedule',
    sourceUrl:
        'https://www.chevrolet.com/support/vehicle/ev-charging/battery/'
        'energy-app',
  ),
  TimerBrandEntry(
    brand: 'Constructa',
    appliance: TimerMachine.dishwasher,
    model: 'CG5SW01HTD',
    kind: TimerKind.startIn,
    manualLanguage: 'de',
    buttonName: 'Zeitvorwahl',
    maxHours: 24,
    cancel: TimerCancel.pressToZero,
    noTimerPlug: true,
    sourceUrl: 'https://media3.bsh-group.com/Documents/9002086362_A.pdf',
  ),
  TimerBrandEntry(
    brand: 'Crock-Pot',
    appliance: TimerMachine.slowCooker,
    model: 'Express CSC051X',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Timer',
    sourceUrl:
        'https://www.clasohlson.com/medias/sys_master/h26/he1/175506027'
        '97086.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Cuckoo',
    appliance: TimerMachine.riceCooker,
    model: 'CR-0605F',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Timer',
    stepMinutes: 10,
    minHours: 1,
    maxHours: 24,
    sourceUrl:
        'https://cuckooamerica.com/cdn/shop/files/CR-0605F_User_Man'
        'ual.pdf',
  ),
  TimerBrandEntry(
    brand: 'Cuckoo',
    appliance: TimerMachine.riceCooker,
    model: 'CRP-HY1083F',
    kind: TimerKind.endTime,
    manualLanguage: 'en',
    buttonName: 'Preset',
    maxHours: 13,
    shortStartsNow: true,
    sourceUrl:
        'https://cdn.shopify.com/s/files/1/0589/3344/4782/files/CRP'
        '-HY1083F_User_Manual.pdf',
  ),
  TimerBrandEntry(
    brand: 'Cuisinart',
    appliance: TimerMachine.breadMaker,
    model: 'CBK-110',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start Timer',
    stepMinutes: 10,
    maxHours: 13,
    cancel: TimerCancel.holdStart,
    sourceUrl:
        'https://www.williams-sonoma.com/netstorage/pdf/Cuisinart-2lb-B'
        'read-Model-CBK-110-UserManual.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Cupra',
    appliance: TimerMachine.car,
    model: null,
    kind: TimerKind.endTime,
    manualLanguage: 'en',
    buttonName: 'Departure Times',
    sourceUrl:
        'https://www.cupraofficial.com/owners/cupra-connect/service-ava'
        'ilability/service-details.connect-services.service-029',
  ),
  TimerBrandEntry(
    brand: 'Daikin',
    appliance: TimerMachine.airco,
    model: 'CTXA-D, FTXA-D',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Timer',
    clockWindow: true,
    stepMinutes: 10,
    powerCut: TimerPowerCut.setClock,
    sourceUrl:
        'https://www.daikin.eu/content/dam/document-library/operati'
        'on-manuals/ac/split/ctxa-dc/CTXA-D%28C.G.L.P.Y%29.FTXA-D%2'
        '8C.G.L.P.Y%29_Operation%20manual_3PEN829276-6A_English.pdf',
  ),
  TimerBrandEntry(
    brand: 'De\'Longhi',
    appliance: TimerMachine.airco,
    model: 'PAC L90',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Timer',
    stepMinutes: 60,
    maxHours: 24,
    cancel: TimerCancel.pressToZero,
    sourceUrl:
        'https://dls.delonghigroup.com/files/docs/5/GB-5751015400.p'
        'df',
  ),
  TimerBrandEntry(
    brand: 'Defy',
    appliance: TimerMachine.washer,
    model: 'DAW369, DAW370',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delayed Start',
    stepMinutes: 30,
    maxHours: 24,
    cancel: TimerCancel.pauseThenZero,
    sourceUrl:
        'https://archive.org/download/manualsonline-id-a26d1a5d-ab0'
        '2-4fe5-9210-0f2e84ec0258/a26d1a5d-ab02-4fe5-9210-0f2e84ec0'
        '258.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Drean',
    appliance: TimerMachine.washer,
    model: 'Next ECO',
    kind: TimerKind.startIn,
    manualLanguage: 'es',
    buttonName: 'Inicio Diferido',
    stepMinutes: 60,
    maxHours: 24,
    cancel: TimerCancel.holdTimer,
    powerCut: TimerPowerCut.clockKeeps,
    sourceUrl:
        'https://blog.drean.com.ar/wp-content/uploads/2022/04/Manua'
        'l-Drean-Next-ECO.pdf',
  ),
  TimerBrandEntry(
    brand: 'Drean',
    appliance: TimerMachine.washerDryer,
    model: 'LSCDR1106I',
    kind: TimerKind.readyIn,
    manualLanguage: 'es',
    buttonName: 'Retardar',
    stepMinutes: 30,
    maxHours: 24,
    sourceUrl:
        'https://blog.drean.com.ar/wp-content/uploads/2022/05/Manua'
        'l-de-Lavasecarropas-Drean-LSCDR1106I.pdf',
  ),
  TimerBrandEntry(
    brand: 'Dux',
    appliance: TimerMachine.waterHeater,
    model: 'Ecosmart',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Timer',
    clockWindow: true,
    sourceUrl:
        'https://www.dux.com.au/wp-content/uploads/2025/11/H4149-B-'
        'Ecosmart-HP-DHC-Manual.pdf',
  ),
  TimerBrandEntry(
    brand: 'Electrolux',
    appliance: TimerMachine.washer,
    model: 'EW6F3414UT',
    kind: TimerKind.startIn,
    manualLanguage: 'tr',
    buttonName: 'Başlangıç Erteleme',
    minHours: 1,
    maxHours: 20,
    cancel: TimerCancel.pauseThenZero,
    sourceUrl:
        'https://electrolux.bynder.com/asset/aa2ca5fc-116f-47b6-ab62-1a'
        '948ba9b729/240514QA4O-pdf.pdf',
  ),
  TimerBrandEntry(
    brand: 'Electrolux',
    appliance: TimerMachine.washer,
    model: 'LFE14',
    kind: TimerKind.startIn,
    manualLanguage: 'pt',
    buttonName: 'Adiar Início',
    sourceUrl:
        'https://images.colombo.com.br/produtos/781061/781061_14649'
        '77162672.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Electrolux',
    appliance: TimerMachine.dishwasher,
    model: null,
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    maxHours: 24,
    maxVaries: true,
    cancel: TimerCancel.holdStart,
    sourceUrl:
        'https://support.electrolux.ca/support-articles/article/1847430'
        '-dishwashers-how-do-i-set-the-delay-start-feature-',
  ),
  TimerBrandEntry(
    brand: 'Emerald',
    appliance: TimerMachine.waterHeater,
    model: 'All-In-One',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Timer',
    clockWindow: true,
    cancel: TimerCancel.holdTimer,
    sourceUrl:
        'https://www.emerald.com.au/wp-content/uploads/2025/03/Emer'
        'ald-Heat-Pump-All-In-One-controller-instructions.pdf',
  ),
  TimerBrandEntry(
    brand: 'Fisher & Paykel',
    appliance: TimerMachine.washer,
    model: 'WH8060J5',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    halfHoursUpTo: 60,
    maxHours: 12,
    cancel: TimerCancel.switchOff,
    sourceUrl: 'https://www.fisherpaykel.com/on/demandware.static/-/'
        'Sites-fpa-master-catalog/default/dw18f52a9a/'
        'GeneralFiles-FisherPaykelAU/'
        'FP-UserGuide-en-WH8060J5-WH9060J5-Washer-0-433048B-NZ-AU.pdf',
  ),
  TimerBrandEntry(
    brand: 'Fisher & Paykel',
    appliance: TimerMachine.dishwasher,
    model: 'DD60D2NX9',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay start',
    stepMinutes: 60,
    maxHours: 12,
    cancel: TimerCancel.holdTimer,
    sourceUrl:
        'https://www.fisherpaykel.com/on/demandware.static/-/Sites-fpa-'
        'master-catalog/default/dw1a875718/GeneralFiles-FisherPaykelUK/'
        'FP-UserGuide-en-DD60D2NX9-DD60D2NB9-DD60D2HNX9-DD60D2HNB9-Dish'
        'Drawer-0-431384D-NZ-AU-UK-IE-SG.pdf',
  ),
  TimerBrandEntry(
    brand: 'Frigidaire',
    appliance: TimerMachine.washer,
    model: 'Front Load',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    maxHours: 6,
    cancel: TimerCancel.switchOff,
    sourceUrl:
        'https://frigidaire.bynder.com/asset/0460c286-efb6-4f8c-a980-44'
        '2f1281dce7/A33032801-en-pdf.pdf',
  ),
  TimerBrandEntry(
    brand: 'Frigidaire',
    appliance: TimerMachine.dishwasher,
    model: null,
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay',
    maxHours: 12,
    sourceUrl:
        'https://frigidaire.bynder.com/m/767b961f8273a1b1/original/A299'
        '74401Aen-pdf.pdf',
  ),
  TimerBrandEntry(
    brand: 'Fujitsu',
    appliance: TimerMachine.airco,
    model: 'ASTG09KMCA, ASTG12KMCA',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Timer',
    clockWindow: true,
    powerCut: TimerPowerCut.setClock,
    sourceUrl:
        'https://wch.thegoodguys.com.au/dxdam/pdf/50020117_fujitsu.'
        'pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'GE',
    appliance: TimerMachine.washer,
    model: 'Top Load',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Wash',
    stepMinutes: 60,
    maxHours: 9,
    sourceUrl:
        'https://products.geappliances.com/appliance/gea-support-search'
        '-content?contentId=35642',
  ),
  TimerBrandEntry(
    brand: 'GE',
    appliance: TimerMachine.washer,
    model: 'GFW148SSMWW',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Wash',
    stepMinutes: 60,
    maxHours: 24,
    sourceUrl: 'https://static.pcrichard.com/docs/GFW148SSMWW_Owners-Manual_01.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'GE',
    appliance: TimerMachine.washerDryer,
    model: 'Profile UltraFast Combo',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Time Delay',
    maxHours: 24,
    sourceUrl:
        'https://products.geappliances.com/appliance/gea-support-search'
        '-content?contentId=000063924',
  ),
  TimerBrandEntry(
    brand: 'GE',
    appliance: TimerMachine.dishwasher,
    model: null,
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    stepMinutes: 60,
    maxHours: 14,
    maxVaries: true,
    sourceUrl:
        'https://products.geappliances.com/appliance/gea-support-search'
        '-content?contentId=17913',
  ),
  TimerBrandEntry(
    brand: 'go-e',
    appliance: TimerMachine.charger,
    model: 'go-e Charger',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Scheduler',
    clockWindow: true,
    sourceUrl: 'https://go-e.com/en/magazine/go-e-charger-app-features-settings',
  ),
  TimerBrandEntry(
    brand: 'Gorenje',
    appliance: TimerMachine.washer,
    model: null,
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay End',
    halfHoursUpTo: 360,
    maxHours: 24,
    cancel: TimerCancel.switchOff,
    noTimerPlug: true,
    sourceUrl:
        'https://partners.gorenje.com/fts/htmlNavodila/856532en.html',
  ),
  TimerBrandEntry(
    brand: 'Gorenje',
    appliance: TimerMachine.dishwasher,
    model: 'GV67261XXLCUS',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delayed start',
    stepMinutes: 60,
    minHours: 1,
    maxHours: 24,
    cancel: TimerCancel.switchOff,
    sourceUrl:
        'https://www.canadianappliance.ca/pdf/gorenje/built-in-dish'
        'washer/GV67261XXLCUS-instructions-for-use-canada.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Gree',
    appliance: TimerMachine.airco,
    model: 'Vireo',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Timer On',
    stepMinutes: 30,
    maxHours: 24,
    cancel: TimerCancel.pressTimer,
    sourceUrl:
        'https://greecomfort.com/assets/our-products/vireo-r32/document'
        's/vireo-r32-installation-owner-s-manual-a.pdf',
  ),
  TimerBrandEntry(
    brand: 'Grundig',
    appliance: TimerMachine.washerDryer,
    model: 'GWDE18400W',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delayed Start',
    maxHours: 24,
    cancel: TimerCancel.switchOff,
    noTimerPlug: true,
    sourceUrl:
        'https://www.getliving.com/wp-content/uploads/2023/01/grund'
        'ig_freestanding_washer_dryer_gwde18400w_1.065b9afc57b6.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Haier',
    appliance: TimerMachine.washer,
    model: 'HW120-B1558',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'End time delay',
    stepMinutes: 60,
    maxHours: 24,
    shortStartsNow: true,
    sourceUrl:
        'https://www.haier.com/in/service-support/self-service/20170321'
        '_102687.shtml',
  ),
  TimerBrandEntry(
    brand: 'Haier',
    appliance: TimerMachine.washer,
    model: 'HW80-BP14929',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay',
    stepMinutes: 30,
    maxHours: 24,
    shortStartsNow: true,
    sourceUrl:
        'https://media.hornbach.de/hb/ownersmanual/as.90131201.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Haier',
    appliance: TimerMachine.washer,
    model: 'HWF10DW1',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay',
    stepMinutes: 30,
    maxHours: 24,
    shortStartsNow: true,
    sourceUrl:
        'https://commercial.appliancesonline.com.au/public/manuals/'
        'HWF10DW1-Haier-User-Manual.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Haier',
    appliance: TimerMachine.airco,
    model: 'Pinnacle',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Timer On',
    halfHoursUpTo: 720,
    maxHours: 24,
    powerCut: TimerPowerCut.timerLost,
    sourceUrl:
        'https://www.haier.com.au/on/demandware.static/-/Sites-haier-ma'
        'ster-catalog/default/dwf51172e0/GeneralFiles-HaierAU/pinnacle-'
        'aircon-user-guide.pdf',
  ),
  TimerBrandEntry(
    brand: 'Hayward',
    appliance: TimerMachine.poolPump,
    model: 'TriStar VS 950',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Timer Menu',
    clockWindow: true,
    sourceUrl:
        'https://cdn.shopify.com/s/files/1/2473/3280/files/TriStarVS-IS'
        '32950VSP.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Hisense',
    appliance: TimerMachine.washer,
    model: 'WFGA9014V',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    halfHoursUpTo: 360,
    maxHours: 24,
    cancel: TimerCancel.holdTimer,
    noTimerPlug: true,
    sourceUrl: 'https://www.appliancesdirect.co.uk/PDFs/A1WFGA9014V_1_Original.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Hisense',
    appliance: TimerMachine.washer,
    model: 'HWGA9014',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Start Delay',
    halfHoursUpTo: 360,
    maxHours: 24,
    cancel: TimerCancel.holdTimer,
    noTimerPlug: true,
    sourceUrl:
        'https://www.winnings.com.au/manuals/ak/1/3/5/0/1350c716cd413a5'
        'deaa6f537c093fa568634e471_HWGA9014_Hisense_User_Manual.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Hitachi',
    appliance: TimerMachine.washer,
    model: 'BD-STX130P',
    kind: TimerKind.readyIn,
    manualLanguage: 'ja',
    buttonName: '予約',
    minHours: 3,
    maxHours: 24,
    cancel: TimerCancel.switchOff,
    powerCut: TimerPowerCut.timerLost,
    shortStartsNow: true,
    sourceUrl:
        'https://kadenfan.hitachi.co.jp/support/wash/manual/bd-stx130p/'
        '071.html',
  ),
  TimerBrandEntry(
    brand: 'Hitachi',
    appliance: TimerMachine.washer,
    model: 'NW-D700E',
    kind: TimerKind.readyIn,
    manualLanguage: 'ja',
    buttonName: '予約',
    stepMinutes: 60,
    minHours: 3,
    maxHours: 24,
    cancel: TimerCancel.switchOff,
    powerCut: TimerPowerCut.timerLost,
    sourceUrl:
        'https://kadenfan.hitachi.co.jp/support/wash/item/docs/nw-d'
        '700_e.pdf',
  ),
  TimerBrandEntry(
    brand: 'Hitachi',
    appliance: TimerMachine.riceCooker,
    model: 'RZ-V100HM',
    kind: TimerKind.endTime,
    manualLanguage: 'ja',
    buttonName: '予約',
    shortStartsNow: true,
    sourceUrl:
        'https://kadenfan.hitachi.co.jp/support/kitchen/item/docs/rz-v1'
        '00hm_M_c.pdf',
  ),
  TimerBrandEntry(
    brand: 'Hoover',
    appliance: TimerMachine.washer,
    model: 'DXOA 67LW3',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    stepMinutes: 60,
    maxHours: 24,
    cancel: TimerCancel.pressToZero,
    sourceUrl:
        'https://service.hoover.co.uk/media/h0heg2a0/dxoa-67lw3-1-80-pd'
        'f.pdf',
  ),
  TimerBrandEntry(
    brand: 'Hoover',
    appliance: TimerMachine.washer,
    model: 'DWFT 411AH7',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    cancel: TimerCancel.switchOff,
    sourceUrl: 'https://service.hoover.co.uk/media/btef1adl/dwft-411ah7-80-pdf.pdf',
  ),
  TimerBrandEntry(
    brand: 'Hotpoint',
    appliance: TimerMachine.dishwasher,
    model: 'HSIC 3M19 C UK N',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay',
    stepMinutes: 60,
    maxHours: 12,
    cancel: TimerCancel.pressToZero,
    sourceUrl:
        'https://www.appliancesdirect.co.uk/PDFs/780505681HSIC3M19CUKN_'
        '1_7419284_Original.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Hyundai',
    appliance: TimerMachine.car,
    model: 'Inster',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Scheduled Charging',
    clockWindow: true,
    sourceUrl:
        'https://ownersmanual.hyundai.com/full_webhelp/CE1/2025/en_'
        'US/topic_mv5_3nj_t5b.html',
  ),
  TimerBrandEntry(
    brand: 'IFB',
    appliance: TimerMachine.washer,
    model: 'AW60-9021',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay',
    maxHours: 48,
    cancel: TimerCancel.switchOff,
    sourceUrl:
        'https://www.manualsdir.com/manuals/127051/ifb-appliances-a'
        'w60-9021.html?page=8',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'IKEA',
    appliance: TimerMachine.dishwasher,
    model: 'RÅGLANDA',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay',
    stepMinutes: 60,
    maxHours: 12,
    cancel: TimerCancel.pressToZero,
    sourceUrl:
        'https://www.ikea.com/ch/de/manuals/raglanda-geschirrspueler-in'
        'tegr-ikea-500__AA-2412057-2-1.pdf',
  ),
  TimerBrandEntry(
    brand: 'Indesit',
    appliance: TimerMachine.washer,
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
    brand: 'Indesit',
    appliance: TimerMachine.washerDryer,
    model: 'BDE 961483X W UK N',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delayed Start',
    cancel: TimerCancel.pressToZero,
    sourceUrl:
        'https://www.nhg.org.uk/media/blnh1rch/washing-machine-dryer-indesit-bde-961483x-w-uk-n-user-guide.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Instant Pot',
    appliance: TimerMachine.slowCooker,
    model: 'Duo Plus',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    sourceUrl:
        'https://www.williams-sonoma.com/netstorage/pdf/116080-1160'
        '81-Instant-Pot-Duo-Plus-8qt-6qt-and-3qt-Manual.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Jandy',
    appliance: TimerMachine.poolPump,
    model: 'JEP-R',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Timer Program',
    clockWindow: true,
    sourceUrl: 'https://images.inyopools.com/cloud/documents/jandy-jepr-manual.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Kia',
    appliance: TimerMachine.car,
    model: 'EV6',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Scheduled Charging',
    clockWindow: true,
    sourceUrl:
        'https://www.kia.com/content/dam/kia2/in/en/content/ev6-manual/'
        'topics/chapter1_3_3.html',
  ),
  TimerBrandEntry(
    brand: 'KitchenAid',
    appliance: TimerMachine.dishwasher,
    model: null,
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    maxHours: 12,
    maxVaries: true,
    extraPressStarts: true,
    sourceUrl:
        'https://producthelp.kitchenaid.com/Dishwashers/Product_Info/Di'
        'shwasher_Product_Assistance/How_to_Set_and_Cancel_a_Delay_Star'
        't',
  ),
  TimerBrandEntry(
    brand: 'LG',
    appliance: TimerMachine.washer,
    model: 'TX2212ST5O',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay End',
    stepMinutes: 60,
    minHours: 3,
    maxHours: 19,
    cancel: TimerCancel.pressToZero,
    sourceUrl:
        'https://gscs-b2c.lge.com/open/downloadFile?fileId=8jxO3vqj'
        'jIIzMcQBiRFCg',
  ),
  TimerBrandEntry(
    brand: 'LG',
    appliance: TimerMachine.washer,
    model: 'WashTower WKEX300H',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    stepMinutes: 30,
    minHours: 1,
    maxHours: 19,
    noTimerPlug: true,
    sourceUrl:
        'https://gscs-b2c.lge.com/open/downloadFile?fileId=jGJe8keC'
        'EReOUK07TjiRZw',
  ),
  TimerBrandEntry(
    brand: 'LG',
    appliance: TimerMachine.dryer,
    model: 'RHX1009N',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay End',
    stepMinutes: 60,
    minHours: 3,
    maxHours: 19,
    cancel: TimerCancel.otherProgramme,
    powerCut: TimerPowerCut.timerLost,
    noTimerPlug: true,
    sourceUrl:
        'https://gscs-b2c.lge.com/open/downloadFile?fileId=d4L7J1IX'
        'RYwnJOH5lkwCNw',
  ),
  TimerBrandEntry(
    brand: 'LG',
    appliance: TimerMachine.airco,
    model: 'S18EQ',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'On Timer',
    startClock: true,
    sourceUrl:
        'https://www.appliancesdirect.co.uk/files/pdf/LG-S18EQ%20MFL697'
        '80804_180131_downsized-English.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'LG',
    appliance: TimerMachine.dishwasher,
    model: null,
    kind: TimerKind.startIn,
    manualLanguage: 'ko',
    buttonName: '예약',
    stepMinutes: 60,
    maxHours: 24,
    maxVaries: true,
    cancel: TimerCancel.switchOff,
    sourceUrl:
        'https://www.lge.co.kr/support/solutions-20151034519635',
  ),
  TimerBrandEntry(
    brand: 'Madimack',
    appliance: TimerMachine.poolPump,
    model: 'InverPro',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Timer Mode',
    clockWindow: true,
    sourceUrl:
        'https://thepoolshoppe.ca/wp-content/uploads/2024/03/InverPro-S'
        'etup-Guide.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Maytag',
    appliance: TimerMachine.washer,
    model: 'Front Load',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Wash',
    stepMinutes: 60,
    maxHours: 12,
    maxVaries: true,
    sourceUrl:
        'https://producthelp.maytag.com/Laundry/Washers/Front_Load_Wash'
        'ers/Error_Codes/Other_Error_Codes/1h%2C_2h%2C_3h....up_to_12h_'
        '-_Front_Load_Washer',
  ),
  TimerBrandEntry(
    brand: 'Maytag',
    appliance: TimerMachine.dishwasher,
    model: null,
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    maxHours: 12,
    maxVaries: true,
    extraPressStarts: true,
    sourceUrl:
        'https://producthelp.maytag.com/Dishwashers/Product_Info/Dishwa'
        'sher_Product_Assistance/How_to_Set_and_Cancel_a_Delay_Start',
  ),
  TimerBrandEntry(
    brand: 'Mazda',
    appliance: TimerMachine.car,
    model: 'CX-90 PHEV',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Charging timer',
    stepMinutes: 10,
    clockWindow: true,
    sourceUrl:
        'https://www.mazdausa.com/static/manuals/2025/cx-90-phev/conten'
        'ts/65290400.html',
  ),
  TimerBrandEntry(
    brand: 'Midea',
    appliance: TimerMachine.washer,
    model: 'MF205W90WBA30/W-UK',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay End',
    maxHours: 24,
    cancel: TimerCancel.pressToZero,
    noTimerPlug: true,
    sourceUrl:
        'https://www.midea.com/content/dam/midea-aem/uk/laundry/was'
        'hing-machines/mf205w90wba30-w-uk/User-Manual-MF205W90WBA30'
        'W-UK.pdf',
  ),
  TimerBrandEntry(
    brand: 'Midea',
    appliance: TimerMachine.dishwasher,
    model: 'MDWEF1433G',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay',
    stepMinutes: 60,
    maxHours: 24,
    sourceUrl:
        'https://www.midea.com/content/dam/midea-aem/uk/kwh/mdwef14'
        '33g(ss)-wg-uk/UM-MDWEF1433G-SS-WUG-UK-MIDEA.pdf',
  ),
  TimerBrandEntry(
    brand: 'Midea',
    appliance: TimerMachine.dryer,
    model: 'MD200H80W',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay',
    maxHours: 24,
    noTimerPlug: true,
    sourceUrl:
        'https://www.midea.com/content/dam/midea-aem/sg/washing-mac'
        'hine/dryer/midea-md200h80w/16138200001885%E8%AF%B4%E6%98%8'
        'E%E4%B9%A6--%E8%8B%B1%E6%96%87.pdf',
  ),
  TimerBrandEntry(
    brand: 'Midea',
    appliance: TimerMachine.airco,
    model: 'PortaSplit',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Timer',
    stepMinutes: 30,
    maxHours: 24,
    cancel: TimerCancel.pressToZero,
    sourceUrl:
        'https://www.midea.com/content/dam/midea-aem/uk/air-treatme'
        'nt/porta-split-air-conditioner/Portasplit-User-Manual-ENG.'
        'pdf',
  ),
  TimerBrandEntry(
    brand: 'Midea',
    appliance: TimerMachine.airco,
    model: 'MP12SVWBA3RCM',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Timer',
    halfHoursUpTo: 600,
    maxHours: 24,
    cancel: TimerCancel.pressToZero,
    sourceUrl:
        'https://www.midea.com/content/dam/midea-aem/ca/air-conditi'
        'oners/portable-air-conditioners/14000-btu-12000-btu-sacc-d'
        'uo-smart-inverter-3-in-1-portable-air-conditioner-mp12svwb'
        'a3rcm/MP12SVWBA3RCM_Manual_EN.pdf',
  ),
  TimerBrandEntry(
    brand: 'Midea',
    appliance: TimerMachine.dehumidifier,
    model: 'MAD50C1AWS',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Timer',
    halfHoursUpTo: 600,
    maxHours: 24,
    cancel: TimerCancel.pressToZero,
    sourceUrl:
        'https://www.midea.com/content/dam/midea-aem/ca/air-conditi'
        'oners/dehumidifiers/50-pint-dehumidifer-mad50c1aws/MAD50C1'
        'AWS_Manual.pdf',
  ),
  TimerBrandEntry(
    brand: 'Miele',
    appliance: TimerMachine.washer,
    model: 'WCD 320',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay start',
    halfHoursUpTo: 600,
    maxHours: 24,
    sourceUrl:
        'https://www.manualslib.com/manual/2269244/Miele-Wcd-320.html?page=29',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Miele',
    appliance: TimerMachine.dishwasher,
    model: 'G 7311',
    kind: TimerKind.endTime,
    manualLanguage: 'en',
    buttonName: 'Finish at',
    sourceUrl:
        'https://www.manualslib.com/manual/3169474/Miele-G-7311.html?page=58',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Miele',
    appliance: TimerMachine.dishwasher,
    model: 'HG07',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Timer',
    halfHoursUpTo: 180,
    maxHours: 24,
    sourceUrl:
        'https://media.miele.com/downloads/df/cd/01_C7F12828EDF11EDEB1B'
        '56259D4FBDFCD.pdf',
  ),
  TimerBrandEntry(
    brand: 'Miele',
    appliance: TimerMachine.dryer,
    model: 'M.-Nr. 13 148 360',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay start',
    maxHours: 24,
    cancel: TimerCancel.switchOff,
    sourceUrl:
        'https://media.miele.com/downloads/de/f4/00_6045BD182B051FE1A5F'
        '71FB4D176DEF4.pdf',
  ),
  TimerBrandEntry(
    brand: 'Mitsubishi Electric',
    appliance: TimerMachine.airco,
    model: 'MSZ-AP60/80VGD2',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Timer',
    clockWindow: true,
    stepMinutes: 10,
    powerCut: TimerPowerCut.timerLost,
    sourceUrl:
        'https://www.mitsubishielectric.com.au/wp-content/uploads/2'
        '022/02/MSZ-AP60-80VGD2_OM_VG79Y683H03.pdf',
  ),
  TimerBrandEntry(
    brand: 'myenergi',
    appliance: TimerMachine.charger,
    model: 'zappi v2.1',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Boost Timer',
    startPlusHours: true,
    sourceUrl:
        'https://www.myenergi.com/wp-content/uploads/2022/07/zappi-v2.1'
        '-User-Manual-Rev-2.1.5-June-2022.pdf',
  ),
  TimerBrandEntry(
    brand: 'Neff',
    appliance: TimerMachine.dishwasher,
    model: 'S299YB801E',
    kind: TimerKind.startIn,
    manualLanguage: 'de',
    buttonName: 'Zeitvorwahl',
    maxHours: 24,
    cancel: TimerCancel.holdTimer,
    noTimerPlug: true,
    sourceUrl: 'https://media3.neff-international.com/Documents/9001779106_A.pdf',
  ),
  TimerBrandEntry(
    brand: 'Nissan',
    appliance: TimerMachine.car,
    model: 'Leaf',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Charge Schedule',
    clockWindow: true,
    oneScheduleOnly: true,
    sourceUrl:
        'https://www.nissan.com.cy/ownership/car-owner-manual/manua'
        'ls/iom/leaf/0ze2/e0/2025/operating-tips-for-charge-schedul'
        'e-1.shtml',
  ),
  TimerBrandEntry(
    brand: 'Ohme',
    appliance: TimerMachine.charger,
    model: null,
    kind: TimerKind.endTime,
    manualLanguage: 'en',
    buttonName: 'Ready by',
    sourceUrl: 'https://ohme-ev.com/support/how-do-i-schedule-my-charge',
  ),
  TimerBrandEntry(
    brand: 'Omni-X',
    appliance: TimerMachine.waterHeater,
    model: 'OMNIXHP-180/250/340/420-R290',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Timer',
    clockWindow: true,
    cancel: TimerCancel.holdTimer,
    sourceUrl:
        'https://www.samedayhotwaterservice.com.au/wp-content/uploa'
        'ds/2025/09/Omni-X-Manual-1.21.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Panasonic',
    appliance: TimerMachine.washer,
    model: 'NA-LX127B',
    kind: TimerKind.readyIn,
    manualLanguage: 'ja',
    buttonName: '予約',
    stepMinutes: 60,
    maxHours: 24,
    cancel: TimerCancel.switchOff,
    sourceUrl:
        'https://panasonic.jp/p-db/contents/manualdl/1428446307658.pdf',
  ),
  TimerBrandEntry(
    brand: 'Panasonic',
    appliance: TimerMachine.riceCooker,
    model: 'SR-HX4, SR-HB4',
    kind: TimerKind.endTime,
    manualLanguage: 'ja',
    buttonName: '予約',
    stepMinutes: 10,
    powerCut: TimerPowerCut.clockKeeps,
    sourceUrl:
        'https://panasonic.jp/manualdl/p-db/sr/sr_hx4_hb4.pdf',
  ),
  TimerBrandEntry(
    brand: 'Panasonic',
    appliance: TimerMachine.riceCooker,
    model: 'SR-AFM187',
    kind: TimerKind.endTime,
    manualLanguage: 'en',
    buttonName: 'Timer',
    sourceUrl:
        'https://help.na.panasonic.com/wp-content/uploads/2023/02/S'
        'RAFM187_ENG.pdf',
  ),
  TimerBrandEntry(
    brand: 'Panasonic',
    appliance: TimerMachine.breadMaker,
    model: 'SD-RD250, SD-YD250',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Timer',
    stepMinutes: 10,
    maxHours: 13,
    sourceUrl:
        'https://help.na.panasonic.com/answers/how-to-set-the-timer'
        '-sd-rd250-sd-yd250/',
  ),
  TimerBrandEntry(
    brand: 'Pentair',
    appliance: TimerMachine.poolPump,
    model: 'IntelliFlo VS',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Schedule',
    clockWindow: true,
    sourceUrl:
        'https://a.storyblok.com/f/97589/3f2e019fc3/intelliflo_vari'
        'able_speed_installation_and_users_guide_english.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Peugeot',
    appliance: TimerMachine.car,
    model: 'e-208',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Deferred charging',
    startClock: true,
    flapButton: true,
    sourceUrl:
        'https://public.servicebox.peugeot.com/APddb/modeles/208.p2/eGu'
        'ide_p21_ed01-23/pdfs/9999_9999_494_en-GB.pdf',
  ),
  TimerBrandEntry(
    brand: 'Philco',
    appliance: TimerMachine.washer,
    model: 'PLR12A',
    kind: TimerKind.startIn,
    manualLanguage: 'pt',
    buttonName: 'Adiar início',
    minHours: 3,
    maxHours: 24,
    sourceUrl:
        'https://suporte.britania.com.br/hc/pt-br/article_attachmen'
        'ts/45659900812436',
  ),
  TimerBrandEntry(
    brand: 'Philco',
    appliance: TimerMachine.washer,
    model: 'PLS01, PLS02',
    kind: TimerKind.readyIn,
    manualLanguage: 'pt',
    buttonName: 'Adiar fim',
    minHours: 3,
    maxHours: 24,
    sourceUrl:
        'https://suporte.britania.com.br/hc/pt-br/article_attachmen'
        'ts/45656126919444',
  ),
  TimerBrandEntry(
    brand: 'Pod Point',
    appliance: TimerMachine.charger,
    model: 'Solo',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Manage Schedule',
    startPlusHours: true,
    sourceUrl: 'https://cdn-www.pod-point.com/App-User-Guide-PP-D-MK0019-8.pdf',
  ),
  TimerBrandEntry(
    brand: 'Polestar',
    appliance: TimerMachine.car,
    model: 'Polestar 2',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Set timer',
    clockWindow: true,
    sourceUrl:
        'https://www.polestar.com/au/manual/polestar-2/2026/article/b47'
        'de6d5e2965e30c0a80151789389d2/',
  ),
  TimerBrandEntry(
    brand: 'Renault',
    appliance: TimerMachine.car,
    model: null,
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Delayed charge',
    startClock: true,
    sourceUrl: 'https://www.user-manual.renault.com/sr/node/12988',
  ),
  TimerBrandEntry(
    brand: 'Rinnai',
    appliance: TimerMachine.airco,
    model: 'Hi-Wall',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Timer On',
    halfHoursUpTo: 600,
    maxHours: 24,
    cancel: TimerCancel.pressToZero,
    sourceUrl:
        'https://www.rinnai.com.au/wp-content/uploads/B063803-RA-Hi'
        '-Wall-Wall-Remote-Control-OM-Issue-A-Dec-2016.pdf',
  ),
  TimerBrandEntry(
    brand: 'Samsung',
    appliance: TimerMachine.washer,
    // The page is for Samsung's washing machines and names no model.
    model: null,
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay End',
    stepMinutes: 60,
    minHours: 3,
    // 19 on the British page, 24 on the Australian one
    // (samsung.com/au, how-can-i-use-the-delay-end-function-on-my-
    // washing-machine).
    maxHours: 24,
    maxVaries: true,
    cancel: TimerCancel.switchOff,
    sourceUrl: 'https://www.samsung.com/uk/support/home-appliances/'
        'how-do-i-set-up-the-delay-end-function-on-my-washing-machine/',
  ),
  TimerBrandEntry(
    brand: 'Samsung',
    appliance: TimerMachine.washer,
    model: 'samsung.com/co',
    kind: TimerKind.readyIn,
    manualLanguage: 'es',
    buttonName: 'Final diferido',
    stepMinutes: 60,
    minHours: 1,
    maxHours: 24,
    cancel: TimerCancel.switchOff,
    sourceUrl:
        'https://www.samsung.com/co/support/home-appliances/how-can'
        '-i-use-the-delay-end-function-on-my-washing-machine/',
  ),
  TimerBrandEntry(
    brand: 'Samsung',
    appliance: TimerMachine.dishwasher,
    model: null,
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    stepMinutes: 60,
    maxHours: 24,
    sourceUrl:
        'https://www.samsung.com/uk/support/home-appliances/how-to-use-'
        'delay-start-on-your-samsung-dishwasher/',
  ),
  TimerBrandEntry(
    brand: 'Samsung',
    appliance: TimerMachine.airco,
    model: null,
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Timer',
    maxHours: 24,
    cancel: TimerCancel.pressToZero,
    sourceUrl:
        'https://www.samsung.com/au/support/home-appliances/air-conditi'
        'oner-remote-how-to-use',
  ),
  TimerBrandEntry(
    brand: 'Schneider Electric',
    appliance: TimerMachine.charger,
    model: 'EVlink Home Smart',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Customized Schedule',
    clockWindow: true,
    sourceUrl:
        'https://www.productinfo.schneider-electric.com/wiser_home/evli'
        'nk-home-smart_device-user-guide_wiser_home/English/EVlink%20Ho'
        'me%20Smart_Wiser%20Home_Device%20user%20guide_0000940186.pdf',
  ),
  TimerBrandEntry(
    brand: 'Sharp',
    appliance: TimerMachine.washer,
    model: 'ES-GE7F',
    kind: TimerKind.readyIn,
    manualLanguage: 'ja',
    buttonName: '予約',
    stepMinutes: 60,
    minHours: 1,
    maxHours: 24,
    sourceUrl:
        'https://jp.sharp/support/washer/doc/esge7f_mn.pdf',
  ),
  TimerBrandEntry(
    brand: 'Sharp',
    appliance: TimerMachine.washerDryer,
    model: 'ES-W114',
    kind: TimerKind.endTime,
    manualLanguage: 'ja',
    buttonName: '予約',
    stepMinutes: 10,
    cancel: TimerCancel.switchOff,
    sourceUrl: 'https://jp.sharp/support/washer/doc/esw114_mn.pdf',
  ),
  TimerBrandEntry(
    brand: 'Sharp',
    appliance: TimerMachine.washerDryer,
    model: 'ES-S7G',
    kind: TimerKind.readyIn,
    manualLanguage: 'ja',
    buttonName: '予約',
    stepMinutes: 60,
    minHours: 2,
    maxHours: 24,
    shortStartsNow: true,
    sourceUrl: 'https://jp.sharp/support/washer/doc/ess7g_mn.pdf',
  ),
  TimerBrandEntry(
    brand: 'Sharp',
    appliance: TimerMachine.riceCooker,
    model: 'KS-CF05B',
    kind: TimerKind.endTime,
    manualLanguage: 'ja',
    buttonName: '予約',
    stepMinutes: 10,
    maxHours: 12,
    powerCut: TimerPowerCut.setClock,
    sourceUrl:
        'https://jp.sharp/support/ricecooker/doc/kscf05b.pdf',
  ),
  TimerBrandEntry(
    brand: 'Sharp',
    appliance: TimerMachine.riceCooker,
    model: 'KS-CS05J',
    kind: TimerKind.endTime,
    manualLanguage: 'ja',
    buttonName: '予約',
    stepMinutes: 10,
    shortStartsNow: true,
    sourceUrl:
        'https://jp.sharp/restricted/support/manual/ricecooker/kscs05j_'
        'mn.pdf',
  ),
  TimerBrandEntry(
    brand: 'Siemens',
    appliance: TimerMachine.washer,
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
    appliance: TimerMachine.washer,
    model: 'WD4HU541EU',
    kind: TimerKind.readyIn,
    manualLanguage: 'nl',
    buttonName: 'Klaar in',
    stepMinutes: 30,
    maxHours: 24,
    sourceUrl: 'https://media3.bsh-group.com/Documents/9001495848_C.pdf',
  ),
  TimerBrandEntry(
    brand: 'Siemens',
    appliance: TimerMachine.dryer,
    model: 'WT47W5W0',
    kind: TimerKind.readyIn,
    manualLanguage: 'de',
    buttonName: 'Fertig in',
    stepMinutes: 60,
    maxHours: 24,
    sourceUrl:
        'https://media3.bsh-group.com/Documents/9001324662_A.pdf',
  ),
  TimerBrandEntry(
    brand: 'Siemens',
    appliance: TimerMachine.dryer,
    model: 'WQ45B2B40',
    kind: TimerKind.readyIn,
    manualLanguage: 'de',
    buttonName: 'Fertig in',
    maxHours: 24,
    noTimerPlug: true,
    sourceUrl:
        'https://media3.bsh-group.com/Documents/9001848362_A.pdf',
  ),
  TimerBrandEntry(
    brand: 'Solahart',
    appliance: TimerMachine.waterHeater,
    model: '280HER',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Timer',
    clockWindow: true,
    sourceUrl:
        'https://solahart.com.au/sites/default/files/2026-07/instal'
        'l%20instruct%20-%20Solahart%20heat%20pump%20280HER%20WiFi%'
        '20-%20121933%20Rev-01%20-%202026%20May.pdf',
  ),
  TimerBrandEntry(
    brand: 'SolarEdge',
    appliance: TimerMachine.charger,
    model: 'EV Charger',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Schedule',
    clockWindow: true,
    sourceUrl:
        'https://portal.segen.co.uk/reseller/docs/se-ev-charger-homeown'
        'ers-features-guide-eu.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Speed Queen',
    appliance: TimerMachine.washer,
    model: 'Top Load',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    stepMinutes: 60,
    maxHours: 24,
    powerCut: TimerPowerCut.timerLost,
    sourceUrl: 'https://docs.alliancelaundry.com/tech_pdf/Production/205711en.pdf',
  ),
  TimerBrandEntry(
    brand: 'Teka',
    appliance: TimerMachine.dishwasher,
    model: 'DFI 46700, DFI 46900',
    kind: TimerKind.startIn,
    manualLanguage: 'es',
    buttonName: 'Inicio retardado',
    halfHoursUpTo: 360,
    maxHours: 24,
    sourceUrl:
        'https://www.cemevisa.com/files/importar/ficherosArticulos/MU/M'
        'U0003271E.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Tiger',
    appliance: TimerMachine.riceCooker,
    model: 'JBA-A, JBA-T',
    kind: TimerKind.endTime,
    manualLanguage: 'en',
    buttonName: 'Timer',
    stepMinutes: 10,
    maxHours: 12,
    powerCut: TimerPowerCut.clockKeeps,
    sourceUrl:
        'https://archive.org/download/manualsonline-id-6827b460-c46f-40'
        '10-a839-2d97b115ff3e/6827b460-c46f-4010-a839-2d97b115ff3e.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Tiger',
    appliance: TimerMachine.riceCooker,
    model: 'JKT-BK10, JKT-BK18',
    kind: TimerKind.endTime,
    manualLanguage: 'ja',
    buttonName: '予約',
    powerCut: TimerPowerCut.clockKeeps,
    sourceUrl: 'https://www.tiger.jp/product/uploads/pdf/jkt_bk10_bk18.pdf',
  ),
  TimerBrandEntry(
    brand: 'Toshiba',
    appliance: TimerMachine.washer,
    model: 'TW-T21',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay End',
    minHours: 1,
    maxHours: 24,
    cancel: TimerCancel.pressToZero,
    noTimerPlug: true,
    sourceUrl:
        'https://www.toshiba-lifestyle.com/content/dam/toshiba-aem/my/w'
        'ashing-machine/front-load-washer/tw-t21/T21-User-Manual.pdf',
  ),
  TimerBrandEntry(
    brand: 'Toshiba',
    appliance: TimerMachine.washer,
    model: 'AW-7GM4',
    kind: TimerKind.none,
    manualLanguage: 'ja',
    buttonName: '予約',
    faultModels: 'AW-7GM4, AW-6GA4, AW-5GA4, AW-7GME4, AW-700J4, AW-7GME2, AW-700Z2',
    sourceUrl:
        'https://www.toshiba-lifestyle.com/jp/info/2024/12/05/3099',
  ),
  TimerBrandEntry(
    brand: 'Toshiba',
    appliance: TimerMachine.washer,
    model: 'TWD-BM115GF4S',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay End',
    maxHours: 24,
    cancel: TimerCancel.pressToZero,
    noTimerPlug: true,
    sourceUrl:
        'https://www.toshiba-lifestyle.com/content/dam/toshiba-aem/'
        'sg/laundry/TWD-BM115GF4S%20-%20Product%20Usual%20Manual.pd'
        'f',
  ),
  TimerBrandEntry(
    brand: 'Toshiba',
    appliance: TimerMachine.dishwasher,
    model: 'DW-14F1(S)-MY',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay start',
    stepMinutes: 60,
    maxHours: 24,
    sourceUrl:
        'https://www.toshiba-lifestyle.com/content/dam/toshiba-aem/'
        'my/dishwasher/free-standing-dishwasher/free-standing-14-pl'
        'aces-settings-dishwasher-dw-14f1-s-my/DW-14F1(S)-MY_User%2'
        '0Manual.pdf',
  ),
  TimerBrandEntry(
    brand: 'Toshiba',
    appliance: TimerMachine.dishwasher,
    model: 'DW-15F5(SS)-NZ',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay start',
    stepMinutes: 60,
    maxHours: 24,
    sourceUrl:
        'https://www.toshiba-lifestyle.com/content/dam/toshiba-aem/'
        'nz/store/dishwasher/dw-15f5(ss)-nz/DW-15F5_SS_-NZ_Manual_B'
        'ook.pdf',
  ),
  TimerBrandEntry(
    brand: 'Toshiba',
    appliance: TimerMachine.dishwasher,
    model: 'DW-08T1(S)-MY',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay',
    maxHours: 24,
    sourceUrl:
        'https://www.toshiba-lifestyle.com/content/dam/toshiba-aem/'
        'my/dishwasher/table-top-dishwasher/table-top-8-places-sett'
        'ings-dishwasher-dw-08t1-s-my/DW-08T1(S)-MY)_User%20Manual.'
        'pdf',
  ),
  TimerBrandEntry(
    brand: 'Toshiba',
    appliance: TimerMachine.riceCooker,
    model: 'RC-5ZXT',
    kind: TimerKind.endTime,
    manualLanguage: 'ja',
    buttonName: '予約',
    powerCut: TimerPowerCut.setClock,
    shortStartsNow: true,
    sourceUrl: 'https://m.media-amazon.com/images/I/C1eZ7%2BVt9CL.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Toyota',
    appliance: TimerMachine.car,
    model: 'bZ4X Touring',
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Charging schedule',
    clockWindow: true,
    sourceUrl:
        'https://www.toyota.ca/content/dam/toyota/documents/manuals/en/'
        'OM42K09U/OM42K09U.pdf',
  ),
  TimerBrandEntry(
    brand: 'V-ZUG',
    appliance: TimerMachine.washer,
    model: 'AdoraWaschen V6000',
    kind: TimerKind.endTime,
    manualLanguage: 'de',
    buttonName: 'Startaufschub',
    sourceUrl:
        'https://img.moebelplus.de/pdf/vzug_adora_waschen_aw6t11043_bed'
        'ien.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Vestel',
    appliance: TimerMachine.washer,
    model: 'EKO 7710 CL',
    kind: TimerKind.startIn,
    manualLanguage: 'tr',
    buttonName: 'Gecikmeli Başlatma',
    minHours: 1,
    maxHours: 23,
    sourceUrl:
        'https://static.vestel.com.tr/kullanimkilavuzlari/eko-7710-cl-c'
        'gl.pdf',
  ),
  TimerBrandEntry(
    brand: 'Vestel',
    appliance: TimerMachine.dishwasher,
    model: 'BMI 63122 X WIFI',
    kind: TimerKind.startIn,
    manualLanguage: 'tr',
    buttonName: 'Erteleme',
    minHours: 1,
    maxHours: 24,
    cancel: TimerCancel.pauseThenZero,
    sourceUrl:
        'https://statik.vestel.com.tr/webfiles/20350392_k.pdf',
  ),
  TimerBrandEntry(
    brand: 'Volkswagen',
    appliance: TimerMachine.car,
    model: 'ID.4',
    kind: TimerKind.endTime,
    manualLanguage: 'en',
    buttonName: 'Departure',
    sourceUrl:
        'https://www.vw.com/en/owners-and-services/about-my-vehicle/qui'
        'ck-start-guides.html/__app/2025/id-4-pro/Charging.app',
  ),
  TimerBrandEntry(
    brand: 'Wallbox',
    appliance: TimerMachine.charger,
    model: null,
    kind: TimerKind.none,
    manualLanguage: 'en',
    buttonName: 'Add schedule',
    clockWindow: true,
    unlockFirst: true,
    sourceUrl:
        'https://support.wallbox.com/en/knowledge-base/how-to-create-an'
        'd-manage-scheduled-charging-sessions-with-the-mywallbox-app',
  ),
  TimerBrandEntry(
    brand: 'Westinghouse',
    appliance: TimerMachine.washer,
    model: 'WWF8025DQWA',
    kind: TimerKind.readyIn,
    manualLanguage: 'en',
    buttonName: 'Delay End',
    minHours: 1,
    maxHours: 20,
    cancel: TimerCancel.pauseThenZero,
    noTimerPlug: true,
    sourceUrl: 'https://www.westinghouse.com.au/documenthandler.ashx?file='
        'aHR0cHM6Ly9yZXNvdXJjZS5lbGVjdHJvbHV4LmNvbS5hdS9QdWJsaWMvRmlsZS8_'
        'SWQ9Mzc1MjQ1',
  ),
  TimerBrandEntry(
    brand: 'Whirlpool',
    appliance: TimerMachine.washer,
    model: 'Front Load',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Wash',
    stepMinutes: 60,
    maxHours: 12,
    maxVaries: true,
    sourceUrl:
        'https://producthelp.whirlpool.com/Laundry/Washers/Front_Load_W'
        'ashers/Error_Codes/Other_Error_Codes/1h%2C_2h%2C_3h....up_to_1'
        '2h_-_Front_Load_Washer',
  ),
  TimerBrandEntry(
    brand: 'Whirlpool',
    appliance: TimerMachine.dishwasher,
    model: null,
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    maxHours: 12,
    maxVaries: true,
    extraPressStarts: true,
    sourceUrl:
        'https://producthelp.whirlpool.com/Dishwashers/Product_Info/Dis'
        'hwasher_Product_Assistance/How_to_Set_and_Cancel_a_Delay_Start',
  ),
  TimerBrandEntry(
    brand: 'Whirlpool',
    appliance: TimerMachine.dryer,
    model: 'DFCX80116',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Start delay',
    cancel: TimerCancel.pressToZero,
    noTimerPlug: true,
    sourceUrl:
        'https://whirlpool.com.hk/media/wysiwyg/FINAL_WPL_DFCX80116'
        '_1Aug2019.pdf',
  ),
  TimerBrandEntry(
    brand: 'Zanussi',
    appliance: TimerMachine.washer,
    model: 'ZWF844B4PW',
    kind: TimerKind.startIn,
    manualLanguage: 'en',
    buttonName: 'Delay Start',
    maxHours: 20,
    cancel: TimerCancel.pauseThenZero,
    sourceUrl:
        'https://www.appliancesdirect.co.uk/PDFs/ZWF844B4PW_userman'
        'ual1.PDF',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Zojirushi',
    appliance: TimerMachine.riceCooker,
    model: 'NW-YNC',
    kind: TimerKind.endTime,
    manualLanguage: 'en',
    buttonName: 'Timer',
    shortStartsNow: true,
    sourceUrl:
        'https://www.williams-sonoma.com/netstorage/pdf/Zojirushi_Press'
        'ure_Induction_Heating_Rice_Cooker_and_Warmer_NW-YNC_Manual.pdf',
    sourceIsCopy: true,
  ),
  TimerBrandEntry(
    brand: 'Zojirushi',
    appliance: TimerMachine.riceCooker,
    model: 'NW-JEC18',
    kind: TimerKind.endTime,
    manualLanguage: 'en',
    buttonName: 'Timer',
    shortStartsNow: true,
    sourceUrl:
        'https://content.abt.com/documents/176024/zojirushi-rice-cooker'
        '-NWJEC18-owners-manual.pdf',
    sourceIsCopy: true,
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

/// The kinds of machine in [timerBrandEntries], in enum order.
List<TimerMachine> get timerMachines => [
      for (final m in TimerMachine.values)
        if (timerBrandEntries.any((e) => e.appliance == m)) m,
    ];

/// The entries of [brand], washing machine first.
List<TimerBrandEntry> timerBrandModels(String brand) => [
      for (final e in timerBrandEntries)
        if (e.brand == brand) e,
    ];

/// Other spellings people type for a brand: its short name, or its name in
/// a script of the app's languages.
const _brandAliases = <String, List<String>>{
  'AQUA': ['アクア'],
  'Bosch': ['بوش', 'בוש'],
  'Daikin': ['ダイキン'],
  'Fujitsu': ['富士通'],
  'Hitachi': ['日立'],
  'LG': ['엘지'],
  'Mazda': ['マツダ'],
  'Mitsubishi Electric': ['三菱電機'],
  'myenergi': ['my energy'],
  'Nissan': ['日産'],
  'Panasonic': ['パナソニック'],
  'Samsung': ['سامسونج', 'סמסונג', '삼성'],
  'Sharp': ['シャープ'],
  'Siemens': ['سيمنس', 'סימנס'],
  'Tiger': ['タイガー'],
  'Toshiba': ['東芝', 'توشيبا'],
  'Toyota': ['トヨタ', 'טויוטה'],
  'Volkswagen': ['VW'],
  'Zojirushi': ['象印'],
};

String _searchKey(String s) => foldForSearch(s)
    .replaceAll(RegExp(r"[\s\-_.,/&']"), '');

/// The brands of [timerBrands] that [query] finds: by name, by another
/// spelling or by a model number, whatever the case, accents, spaces and
/// hyphens. Without any such brand, a name one typing mistake away (two in
/// a long name). An empty query finds all.
List<String> timerBrandsFor(String query) {
  final q = _searchKey(query);
  if (q.isEmpty) return timerBrands;
  bool byName(String b) => [b, ...?_brandAliases[b]].map(_searchKey).any(
      (k) => q.length == 1 ? k.startsWith(q) : k.contains(q));
  bool byModel(String b) =>
      q.length >= 3 &&
      timerBrandModels(b)
          .any((e) => e.model != null && _searchKey(e.model!).contains(q));
  final found = [
    for (final b in timerBrands)
      if (byName(b) || byModel(b)) b,
  ];
  if (found.isNotEmpty || q.length < 4) return found;
  final slips = q.length < 8 ? 1 : 2;
  return [
    for (final b in timerBrands)
      if (_slips(q, _searchKey(b)) <= slips) b,
  ];
}

/// Letters missing, extra, wrong or swapped with the next between [a] and
/// [b].
int _slips(String a, String b) {
  final d = [
    for (var i = 0; i <= a.length; i++)
      [for (var j = 0; j <= b.length; j++) i == 0 ? j : (j == 0 ? i : 0)],
  ];
  for (var i = 1; i <= a.length; i++) {
    for (var j = 1; j <= b.length; j++) {
      final same = a[i - 1] == b[j - 1];
      d[i][j] = min(min(d[i - 1][j], d[i][j - 1]) + 1,
          d[i - 1][j - 1] + (same ? 0 : 1));
      if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) {
        d[i][j] = min(d[i][j], d[i - 2][j - 2] + 1);
      }
    }
  }
  return d[a.length][b.length];
}
