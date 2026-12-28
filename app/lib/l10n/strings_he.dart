import '../core/day_plan.dart';
import '../core/place_clock.dart' show clockTexts, ltrIsolate;
import '../core/nudge_budget.dart';
import '../core/explanation.dart';
import '../core/shift_share.dart' show kSchuifKwh;
import '../data/countries.dart';
import '../feedback/feedback_kind.dart';
import '../feedback/morning_why.dart' show DayNote;
import 'plural.dart';
import 'strings.dart';

/// Left-to-right isolate (LRI … PDI) around a run with digits: a time
/// window ("11:00–15:00"), an amount ("€10–70"), a value with a Latin
/// unit ("±3.4 kWh"). Without it the bidi algorithm reverses the en dash
/// range and moves the unit to the wrong side inside a Hebrew sentence.
/// Text without digits (a name, a test marker) stays as it is.
// u2a11y (D55): one shared rule ([ltrIsolate]): a text that only starts
// with an isolate (each time of a range isolated, T3) is wrapped whole.
String _ltr(String s) => ltrIsolate(s);

/// Whole numbers of five digits and more in groups of three ("14,448").
String _thousands(String amount) =>
    amount.replaceAllMapped(RegExp(r'(?<![\d.,])\d{5,}'), (m) {
      final d = m[0]!;
      final out = StringBuffer();
      for (var i = 0; i < d.length; i++) {
        if (i > 0 && (d.length - i) % 3 == 0) out.write(',');
        out.write(d[i]);
      }
      return out.toString();
    });

/// A one-letter prefix (ב, מ, ל) before a word, or with a hyphen before a
/// number or a Latin name: "ב-11:00", "ל-6 שעות", "לשעתיים".
String _pre(String p, String word) =>
    RegExp(r'^[֐-׿]').hasMatch(word) ? '$p$word' : '$p-$word';

/// Hebrew plural by the CLDR rules (plural.dart): [one] 1, [two] 2 (the
/// dual: "יומיים", "שעתיים"), [other] the rest. Without [two], 2 takes
/// [other] ("2 פאנלים").
String _plural(num n,
        {required String one, String? two, required String other}) =>
    plural(AppLanguage.he, n, one: one, two: two, other: other);

String _yamim(int n) =>
    _plural(n, one: 'יום אחד', two: 'יומיים', other: '$n ימים');
String _shaot(int n) => _plural(n, one: 'שעה', two: 'שעתיים', other: '$n שעות');
String _paamim(int n) =>
    _plural(n, one: 'פעם אחת', two: 'פעמיים', other: '$n פעמים');
String _panelim(int n) => _plural(n, one: 'פאנל אחד', other: '$n פאנלים');

/// עברית: natural Israeli app Hebrew, gender-neutral: instructions in the
/// infinitive ("לבחור עיר"), "שלך" and past forms that read the same for
/// everyone, and the dual for days, hours and months (יומיים, שעתיים).
/// "←" in paths (the reading direction).
class StringsHe extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      "יש שמש רק בשעות שבהן האפליקציה לא מתכננת כלום (${_ltr('$van–$tot')}).";
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'כנראה לא יהיה הרבה יותר שמשי ${isToday ? 'בימים הקרובים' : 'אחרי מחר'}.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "דוד: כדאי לחמם אותו בשעות הזולות ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "דוד: כדאי לחמם אותו בשעות הזולות ביותר ($window).";
  @override
  String get boilerZonderPanelen =>
      "דוד: כדאי לחמם אותו בשעות הזולות ביותר.";
  @override
  String get boilerVoetZonderPanelen =>
      "לא לכוון את הדוד מתחת ל-\u206660\u00A0°C\u2069.";
  @override
  String vMeldingVervallen(String tijd) =>
      "זמן ההפעלה השתנה: ההתראה של $tijd בוטלה.";
  @override
  String get pHerinneringMislukt =>
      "לא ניתן היה לקבוע את התזכורת. כדאי לנסות שוב.";
  @override
  String get pHeroAllesGeregeld =>
      "הכול מסודר להיום.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "להזכיר לי מחר ב-$tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "תתקבל התראה מחר ב-$tijd.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: רחוק מדי בשביל הטיימר — לכוון מחר החל מ-$tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "שעת הסיום הזאת כבר עברה היום. יש לבחור שעה מאוחרת יותר.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "עם $scheme החשמל שמייצאים שווה בערך כמו חשמל שמשתמשים בו בבית. התזמון חשוב אז בעיקר בשביל השמש, לא בשביל הכסף. זמני השמש נשארים.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "עם $scheme מקבלים על החשמל שמייצאים תעריף קבוע שגבוה ממחיר החשמל מהרשת. שימוש עצמי לא חוסך אז כסף, עד שההסדר מסתיים.";
  @override
  String get terugleverenLevertNiets =>
      "כאן לא מקבלים כלום על חשמל שמייצאים לרשת. כל קוט״ש שמשתמשים בו בבית חוסך את מלוא המחיר.";
  @override
  String get terugleverenMinder =>
      "כאן מקבלים על חשמל שמייצאים פחות ממה שעולה חשמל מהרשת. לכן משתלם להשתמש בו בבית.";
  @override
  String get terugkoopEigen =>
      "כאן התשלום על חשמל שמוזן לרשת מופיע בחוזה שלך עם הספק. כדאי להזין אותו במחירים ($instellingen ← $stroomEnPrijs), ואז האפליקציה מראה כמה שווה להשתמש בחשמל שלך.";
  @override
  String get regelPiekNetbedrijf =>
      "חלק מדמי הרשת תלוי בכמה חשמל משתמשים בבת אחת. חברת הרשת קובעת איך זה נמדד. הרבה מכשירים גדולים בבת אחת מייקרים אותו בדרך כלל.";
  @override
  String get regelPiekBlokken =>
      "חלק מדמי הרשת תלוי בהספק המוסכם לכל גוש זמן. זהו הממוצע של חמשת רבעי השעה הגבוהים ביותר שלך בכל גוש, הנמדד מאוקטובר עד ספטמבר. מעליו משלמים תוספת על החריגה. הרבה מכשירים גדולים בבת אחת מייקרים אותו. אפשר לבקש ממפעיל הרשת לשנות את ההספק המוסכם.";
  @override
  String get piekNotitieAlgemeen =>
      "אחד אחרי השני, לא ביחד: כך הצריכה הגבוהה ביותר שלך נשארת נמוכה, ואיתה חלק מדמי הרשת.";
  const StringsHe();

  static const _yomLang = [
    'יום שני', 'יום שלישי', 'יום רביעי', 'יום חמישי', 'יום שישי', 'שבת',
    'יום ראשון'
  ];
  static const _chodesh = [
    'ינואר', 'פברואר', 'מרץ', 'אפריל', 'מאי', 'יוני', 'יולי', 'אוגוסט',
    'ספטמבר', 'אוקטובר', 'נובמבר', 'דצמבר'
  ];
  static const _chodeshKatzar = [
    'ינו׳', 'פבר׳', 'מרץ', 'אפר׳', 'מאי', 'יוני', 'יולי', 'אוג׳', 'ספט׳',
    'אוק׳', 'נוב׳', 'דצמ׳'
  ];

  @override
  String wp(int watts) => _ltr('$watts Wp');
  String _kwh(String v) => approxKwh(v);

  @override
  String get zonnig => 'יום שמשי';
  @override
  String get wisselend => 'שמשי חלקית';
  @override
  String get weinigZon => 'מעט שמש';

  @override
  String get vandaag => 'היום';
  @override
  String get morgen => 'מחר';
  @override
  String get besteMoment => 'שמש על הפאנלים שלך';

  @override
  String get deelKnop => 'לשתף עם בני הבית';
  @override
  String get deelOnderwerp => 'תוכנית סולארית מ-SunMoment';
  @override
  String get deelVoet => 'הערכה לפי תחזית מזג האוויר, דרך SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${isToday ? 'היום' : 'מחר'} ${sunny ? 'שמשי' : 'שמשי חלקית'}, '
      'הזמן הכי טוב ${_ltr(window)}.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: להפעיל עכשיו, סיום בסביבות $klaar.'
      : '$naam: התחלה $start, סיום בסביבות $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'היום' : 'מחר'} אין זמן טוב למכשירים גדולים.';
  @override
  String get geenVerwachting =>
      'עדיין אין תחזית ליום הזה. כדאי לבדוק שוב מאוחר יותר.';
  @override
  String get bewaarDeWas => 'אם זה לא יכול לחכות: בעיקר חשמל מהרשת. אם אפשר, כדאי לבחור בתוכנית אקו: היא צורכת פחות חשמל.';

  @override
  String weekdagKort(int weekday) =>
      const ['ב׳', 'ג׳', 'ד׳', 'ה׳', 'ו׳', 'ש׳', 'א׳'][weekday - 1];
  @override
  String weekdagLang(int weekday) => _yomLang[weekday - 1];
  @override
  String get komendeDagen => 'הימים הקרובים';
  @override
  String get besteLabel => 'הכי טוב';
  @override
  String get weekOnzeker => 'ככל שהיום רחוק יותר, התחזית פחות ודאית.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'כדאי לחכות עם הכביסה ${isTomorrow ? 'למחר' : _pre('ל', weekdagLang(weekday))}: '
      'אז תהיה יותר שמש, בסביבות ${_ltr(venster)} '
      '(${onzeker ? 'עדיין לא ודאי' : 'הערכה'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'כנראה לא יהיה הרבה יותר שמשי '
      '${isToday ? 'בימים הקרובים' : 'אחרי מחר'}. אם הכביסה לא יכולה לחכות, '
      'הסיכוי הכי טוב הוא ${isToday ? 'היום' : 'מחר'} בסביבות '
      '${_ltr(venster)} (חלק מהחשמל מהשמש שלך).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'כדאי לחכות עם הכביסה ${_pre('ל', weekdagLang(weekday))}${onzeker ? ' (עדיין לא ודאי)' : ''}';
  @override
  String widgetBesteKans(String venster) =>
      'הסיכוי הכי טוב: ${_ltr(venster)}';
  @override
  String get kanaalWeek => 'יום הכביסה הכי טוב (חורף)';
  @override
  String get kanaalWeekUitleg =>
      'ביום ראשון בערב: יום הכביסה הכי טוב בשבוע, בחצי החשוך של השנה';
  @override
  String weekTitel(int weekday) =>
      'יום הכביסה הכי טוב: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'הכי הרבה שמש בסביבות ${_ltr(venster)}. עדיין לא ודאי: לבדוק באפליקציה באותו בוקר.';
  @override
  String get weerdata =>
      'נתוני מזג אוויר: \u2066Deutscher Wetterdienst (DWD)\u2069, מודל העולם ICON, ברישיון CC BY 4.0, ש-SunMoment הופכת לקובצי מזג אוויר משלה (\u2066Bunny.net\u2069). ב-Android לפעמים כגיבוי דרך Bright Sky. לחלק מהמקומות גם \u2066DMI (HARMONIE DINI)\u2069 ו-\u2066ECMWF (IFS open data)\u2069, ברישיון CC BY 4.0, ובארצות הברית \u2066NOAA (HRRR)\u2069. SunMoment ממירה אותם לאנרגיה סולארית. שנה סולארית אופיינית לכל מקום: PVGIS, © האיחוד האירופי.';
  @override
  String get opnieuw => 'לנסות שוב';
  @override
  String get brandveilig =>
      'לשם הבטיחות, עדיף לא להפעיל מכשירים בזמן השינה או כשלא נמצאים בבית. כדאי להשתמש בטיימר רק אם זה בטוח למכשיר שלך. חשוב שיהיה גלאי עשן תקין.';
  @override
  String get teZonnig => 'אופטימית מדי';
  @override
  String get klopte => 'בערך נכונה';
  @override
  String get teSomber => 'פסימית מדי';
  @override
  String get bedanktKalibratie => 'תודה. התחזית תתעדכן בהתאם.';
  @override
  String get batterijNotitie =>
      'עם סוללה ביתית התזמון פחות חשוב: הסוללה כבר אוגרת את העודף.';
  @override
  String get stekkerbatterijNotitie =>
      'גם עם סוללה לשקע התזמון משתלם: בזמן החימום מכונת הכביסה והמדיח צורכים הרבה יותר ממה שהסוללה נותנת.';
  @override
  String get capaciteitNotitie =>
      'אחד אחרי השני, לא ביחד: כך שיא הצריכה שלך, שלפיו מחושב תעריף ההספק בפלנדריה, נשאר נמוך.';
  @override
  String get piekNotitie =>
      'אחד אחרי השני, לא ביחד: כך השיא הגבוה ביותר שלך בחודש נשאר נמוך.';
  @override
  String verouderdeData(String tijd) =>
      'אין חיבור — זו התחזית האחרונה ($tijd).';
  @override
  String verouderdeVerwachting(String tijd) =>
      'עדיין אין תחזית חדשה — זו התחזית האחרונה ($tijd).';
  @override
  String get taalEnWeergave => 'שפה ותצוגה';
  @override
  String teVeelVoorEenRichting(int max) =>
      'בכיוון אחד יכולים להיות לכל היותר ${panelenAantal(max)}. קודם צריך להוריד פאנלים מחלקי הגג.';
  @override
  String get taalMeertalig => 'שפה / Language';
  @override
  String get waarPanelen => 'איפה הפאנלים שלך?';
  @override
  String get panelenOpDak => 'על הגג';
  @override
  String get panelenDakStekker => 'גג + פאנלים לשקע';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof על הגג + $plug לשקע, $richting';
  @override
  String get dakEnkel => 'גג';
  @override
  String get stekkerDeel => 'פאנלים לשקע';
  @override
  String deel(int n) => 'חלק $n';
  @override
  String get geenAutoBoiler => 'בלי רכב ובלי דוד';
  @override
  String get omvormerVraag => 'ההספק של הממיר';
  @override
  String get omvormerUitleg => 'כמה וואט מותר לפאנלים לשקע שלך לספק? '
      'זה כתוב על הממיר או בחוברת ההוראות.';
  @override
  String get grpApp => 'האפליקציה';
  @override
  String panelenAantal(int n) => _panelim(n);
  @override
  String get timerBereikHint => 'כדאי לבדוק עד איזה מספר הוא מגיע, למשל 24 שע׳.';
  @override
  String get checkGeplandUit =>
      'אין התראת בוקר מתוזמנת: היא כבויה. אפשר להפעיל אותה ב'
      '$instellingen ← $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'אין התראת בוקר מתוזמנת: הטלפון שלך באזור זמן אחר מהפאנלים.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'עדכון אוטומטי אחרון: $tijd. זה לפני יותר מדי זמן: '
      'Android מגביל את האפליקציה.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: כיוונתי טיימר';
  @override
  String get alleenStekker => 'רק פאנלים לשקע';
  @override
  String get stekkerStand => 'איך הם מותקנים?';
  @override
  String get dakRechtop => 'זקוף (90°)';
  @override
  String heroStraks(String naam, String tijd) =>
      'בהמשך: $naam ${_pre('ב', tijd)}';
  @override
  String get heroAllesAan => 'הכול הופעל. השאר יקרה מעצמו.';
  @override
  String get statusStraks => 'בהמשך';
  @override
  String get statusVoorbij => 'כבר עבר';
  @override
  String boilerKlok(String from, String to) =>
      'דוד: לכוון את הטיימר של הדוד ל-${_ltr('$from⁠–⁠$to')}. השעה הזו מתאימה לשבועות הקרובים.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'דוד: לכוון עכשיו את הטיימר של הדוד ל-${_ltr('$from⁠–⁠$to')}.'
      '${clockChanged ? ' השעון זז בשעה.' : ''}';
  @override
  String get boilerKlokIngesteld => 'בוצע';
  @override
  String get boilerKlokSeizoen =>
      'דוד: מעט מדי שמש בשבועות האלה. כדאי לחמם אותו בלילה.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'מספיק שמש היום.' : 'מספיק שמש מחר.';
  @override
  String boilerKlokDeels({required bool today}) =>
      'קצת שמש לדוד ${today ? 'היום' : 'מחר'}: השאר מגיע מהרשת.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      'נשארת מעט שמש לדוד ${today ? 'היום' : 'מחר'}: הוא משתמש בחשמל מהרשת.';
  @override
  String stapVan(int n, int total) => 'שלב $n מתוך $total';
  @override
  String besparingKop(String amount) => 'בערך $amount בשנה';
  @override
  String get besparingModelKort =>
      'מ-2027, אם מכונת הכביסה, המדיח והמייבש פועלים על השמש שלך '
      '(משק בית ממוצע).';
  @override
  String get besparingModelExtra =>
      'עם דוד חשמל או רכב חשמלי זה יכול להגיע ל-'
      '${_ltr('€40⁠–⁠370')} בשנה.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'מכונת הכביסה, המדיח והמייבש יכולים יחד להעביר בערך '
      '${_ltr(kwh)} קוט״ש בשנה לשעות השמש. קוט״ש שצורכים '
      'בעצמך שווה בערך $gap יותר מקוט״ש שמייצאים לרשת.';
  @override
  String get besparingAlgemeenExtra =>
      'עם דוד חשמל או רכב חשמלי זה יכול להיות הרבה יותר.';
  @override
  String get wattPerPaneelKort => 'וואט לפאנל (בהצעת המחיר, למשל 430)';
  @override
  String get codeGekopieerd => 'הקוד הועתק.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "הווידג׳ט הוא חלק מהגרסה המלאה.";
  @override
  String get beurtenVolledig =>
      "ספירת ההפעלות היא חלק מהגרסה המלאה.";
  @override
  String get autoBoilerVolledig =>
      "רכב ודוד הם חלק מהגרסה המלאה.";
  @override
  String proefEinde(String dag, String tijd) =>
      "סוף תקופת הניסיון: $dag, \u2066$tijd\u2069";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. אחר כך ההתראות נפסקות.";
  @override
  String get meldingenVolledig => 'ההתראות הן חלק מהגרסה המלאה.';
  @override
  String panelenNaar(bool north) => north
      ? 'הפאנלים פונים עכשיו צפונה, כמקובל במקום הזה.'
      : 'הפאנלים פונים עכשיו דרומה, כמקובל במקום הזה.';
  @override
  String avondmeldingAan(String hhmm) => 'התראת הערב פועלת עכשיו ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'אתמול ${_pre('ב', tijd)}';

  @override
  String get wasmachine => 'מכונת כביסה';
  @override
  String get vaatwasser => 'מדיח כלים';
  @override
  String get wasdroger => 'מייבש כביסה';

  @override
  String eindtijd(String tijd) => 'לכוון את שעת הסיום ל-$tijd';
  @override
  String startOm(String tijd) => 'הפעלה ${_pre('ב', tijd)}';
  @override
  String get momentVoorbij =>
      'מאוחר מדי לתוכנית מלאה בשמש.';
  @override
  String get zetNuAan => 'להפעיל עכשיו';
  @override
  String get geenApparaten =>
      'אפשר לבחור ב$instellingen ← $grpApparaten אילו מכשירים לתכנן.';
  @override
  String get drogerNaThuiskomst =>
      'את המייבש אנחנו מתכננים רק כשמישהו בבית, ולפי ההגדרות שלך אין אף אחד בבית בחלק השמשי ביותר של היום.';
  @override
  String get alleenAlsThuis =>
      'את המכשירים האלה אנחנו מתכננים רק כשמישהו בבית, ולפי ההגדרות שלך אין אף אחד בבית בחלק השמשי ביותר של היום.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'עדיין רחוק מדי בשביל הטיימר. אפשר לכוון אותו מחר, החל מ-$tijd.'
      : 'עדיין רחוק מדי בשביל הטיימר. אפשר לכוון אותו החל מ-$tijd.';
  @override
  String get timerMorgenochtend =>
      'עדיין רחוק מדי בשביל הטיימר. אפשר לכוון אותו מחר בבוקר.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return _shaot(h);
    // Update 1 (u1money, dim 28): CLDR "one" covers 0.5.
    return switch (h) {
      0 => 'חצי שעה',
      1 => 'שעה וחצי',
      2 => 'שעתיים וחצי',
      _ => '$h.5\u00A0שעות',
    };
  }

  @override
  String urenKort(int h) => '$h\u00A0שע׳';
  @override
  String decimal(double v, {int digits = 1}) => fixedDigits(v, digits);

  @override
  String get welkomTitel => 'הזמן הטוב ביותר למכשירים שלך';
  @override
  String get welkomUitleg =>
      "בבוקר האפליקציה אומרת לך לכמה שעות לכוון את הטיימר. אם יש לך פאנלים סולאריים, ביום שמשי המכשיר פועל אז על השמש שלך: חשמל מהפאנלים שלך. אם יש לך שעות זולות, האפליקציה מראה אותן.";
  @override
  String get welkomAutoBoiler => "זה עובד גם עבור הרכב החשמלי והדוד שלך.";
  @override
  String get besparingModel =>
      'מ-2027, משק בית ממוצע עם פאנלים סולאריים חוסך לפי הערכה '
      '${_ltr('€10⁠–⁠70')} בשנה כשהוא מפעיל את מכונת הכביסה, '
      'המדיח והמייבש על השמש שלו. עם דוד חשמל או רכב חשמלי זה יכול להגיע ל-'
      '${_ltr('€40⁠–⁠370')} בשנה.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'מכונת הכביסה, המדיח והמייבש יכולים יחד להעביר בערך '
      '${_ltr('50⁠–⁠220 kWh')} בשנה לשעות השמש. קוט״ש '
      'שצורכים בעצמך שווה בערך $gap יותר מקוט״ש שמייצאים לרשת. זה בערך '
      '$perYear בשנה. עם דוד חשמל או רכב חשמלי זה יכול להיות הרבה יותר.';
  @override
  String money(Currency cur, String amount) => _ltr(switch (cur) {
    Currency.eur => '€$amount',
    Currency.chf => 'CHF $amount',
    Currency.gbp => '£$amount',
    Currency.dkk => 'DKK $amount',
  });
  @override
  String moneyIso(String iso, String amount) {
    amount = _thousands(amount);
    for (final c in Currency.values) {
      if (c.name.toUpperCase() == iso) return money(c, amount);
    }
    // Israeli prices carry the shekel sign, not the ISO code.
    return _ltr(iso == 'ILS' ? '₪$amount' : '$iso $amount');
  }

  @override
  String get besparingZonderBedrag =>
      'מכונת הכביסה, המדיח והמייבש יכולים יחד להעביר בערך '
      '${_ltr('50⁠–⁠220 kWh')} בשנה לשעות השמש. כמה זה חוסך '
      'תלוי בפער בין מחיר החשמל שלך לבין מה שמקבלים על חשמל שמייצאים לרשת.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'עם $scheme החשמל שמייצאים מקוזז מול מה שלוקחים מהרשת. הפעלה בשמש '
      'חוסכת אז מעט בחשבון, עד שההסדר מסתיים.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'ההסדר הישן ($scheme) עדיין חל עליך?';
  @override
  String get oudeRegelingUitleg => "הוא סגור למערכות חדשות. אם המערכת שלך עדיין נכללת בו, כדאי להפעיל את זה: אז האפליקציה מחשבת לפיו.";
  @override
  String get oudeRegelingAlleenGeld =>
      'מופעל: האפליקציה לא נותנת עוד עצות כספיות, כי בהסדר הזה השעה כמעט לא משנה את החשבון. שעות השמש נשארות.';
  @override
  String get land => 'מדינה';
  @override
  String get plaats => 'עיר';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'הולנד',
    Country.be => 'בלגיה',
    Country.de => 'גרמניה',
    Country.at => 'אוסטריה',
    Country.ch => 'שווייץ',
    Country.li => 'ליכטנשטיין',
    Country.lu => 'לוקסמבורג',
    Country.gb => 'בריטניה',
    Country.fr => 'צרפת',
    Country.dk => 'דנמרק',
    Country.world => 'מדינה אחרת',
  };

  @override
  String get stap1Titel => 'איפה הפאנלים שלך?';
  @override
  String get stap1Uitleg => "בשביל מזג האוויר ומחירי החשמל באזור שלך. בלי כתובת, בלי GPS: עיר קרובה מספיקה.";
  @override
  String get weerdataKort =>
      'מזג אוויר: \u2066DWD (CC BY 4.0)\u2069. SunMoment ממירה את הנתונים לאנרגיה סולארית.';
  @override
  String get opbrengstLink => 'ההערכה נכונה? להזין את הייצור של אתמול';
  @override
  String get ritmeVraag => 'כל כמה זמן לשלוח התראה?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'בערך פעמיים בשבוע',
        NudgeRhythm.some => 'בערך 3 פעמים בשבוע',
        NudgeRhythm.every => 'בכל יום שמשי',
      };
  @override
  String get ritmeUitleg =>
      'האפליקציה בוחרת את הימים השמשיים ביותר מבין הימים הקרובים. התראה אחת לכל המכשירים שלך.';
  @override
  String get meldingSub => 'בימים השמשיים ביותר.';
  @override
  String startRond(String tijd) => 'התחלה בסביבות $tijd';
  @override
  String get thuiskomVraag => 'מתי מישהו חוזר הביתה בדרך כלל?';
  @override
  String get thuiskomWisselt => 'משתנה';
  @override
  String get thuiskomAnderUur => 'שעה אחרת…';
  @override
  String get thuiskomUitleg =>
      'כך הכביסה מוכנה כשחוזרים הביתה, ועדיין בשמש. המייבש פועל רק כשמישהו בבית.';
  @override
  String proefNog(int days) => _plural(days, one: 'ניסיון חינם: נותר יום אחד', other: 'ניסיון חינם: נותרו ${_yamim(days)}');
  @override
  String proefEindigtOm(String tijd) =>
      "ניסיון חינם: מסתיים היום בשעה \u2066$tijd\u2069";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "ניסיון חינם: מסתיים מחר בשעה \u2066$tijd\u2069";
  @override
  String get proefVoorbijTitel => 'תקופת הניסיון החינמית הסתיימה';
  @override
  String koopKnop(String? price) =>
      price == null ? 'רכישה' : 'רכישה ב-${_ltr(price)}';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "כבר קנית? לשחזר את הרכישה.";
  @override
  String get gekocht => 'נרכש. תודה על התמיכה.';
  @override
  String get koopMislukt => 'הרכישה לא הושלמה. כדאי לנסות שוב מאוחר יותר.';
  @override
  String get koopWacht => 'התשלום עדיין בעיבוד. זה יכול לקחת קצת זמן.';
  @override
  String get winkelWeg =>
      'אין גישה ל-Play Store כרגע. כדאי לפתוח את Play Store, לבדוק שמחוברים לחשבון ולנסות שוב.';
  @override
  String get geenAankoop => "לא נמצאה רכישה בחשבון Google הזה. הרכישה נעשתה בחשבון אחר? יש לבחור בחשבון ההוא ב-Play Store ולהקיש שוב.";
  @override
  String get huisTitel => 'בני הבית';
  @override
  String get huisUitleg =>
      'אפשר לקשר את הטלפונים בבית. אז כרטיס השבוע סופר את ההפעלות של כולם בשמש, ורואים מה מישהו אחר כבר הפעיל. הכול מוצפן; אנחנו לא יכולים לקרוא את זה.';
  @override
  String get huisStart => 'להציג את הקוד שלי';
  @override
  String get huisCodeUitleg =>
      'לשלוח את הקוד הזה לטלפון השני ולהזין אותו שם ב„$instellingen”, אחר כך „$grpApp”, אחר כך „$huisTitel”, אחר כך „$huisHebCode”. לא לשתף אותו עם אף אחד אחר: כל מי שיש לו את הקוד רואה את המקום וה$instellingen שלך, ויכול לשנות את מה שמשותף.';
  @override
  String get huisCodeDelen => 'שיתוף הקוד';
  @override
  String get huisHebCode => 'יש לי קוד';
  @override
  String get huisCodeVeld => 'הקוד מבני הבית';
  @override
  String get huisCodeFout =>
      'הקוד הזה לא נכון. יש להקיש על „$huisScan” ולכוון את המצלמה לקוד ה-QR בטלפון השני, או להעתיק את הקוד כולו ולהקיש על „$huisPlakken”.';
  @override
  String get huisCodeEigen =>
      'זה הקוד של הטלפון הזה עצמו. יש להזין את הקוד מהטלפון השני.';
  @override
  String get huisKoppelenMislukt =>
      'החיבור לא הצליח. כדאי לבדוק את החיבור לאינטרנט ולנסות שוב.';
  @override
  String get huisGeenCodeOpKlembord =>
      'אין קוד של בני הבית בלוח. יש להעתיק את הקוד כולו ולהדביק שוב.';
  @override
  String get huisBezigBijwerken =>
      'מתבצע עדכון…';
  @override
  String get huisPlakken => 'הדבקה';
  @override
  String get huisKoppelen => 'לקשר';
  @override
  String get huisWelGekoppeld => 'מקושר.';
  @override
  String get huisOntkoppelen => 'ניתוק';
  @override
  String get huisOntkoppelenVraag =>
      'לנתק? הטלפונים האחרים כבר לא יראו את ההפעלות שלך. מה שכבר הגיע נשאר.';
  @override
  String get huisNietGekoppeld => 'לא מקושר';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: קוד קישור';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'עדיין לא מקושר. כדאי לשתף את הקוד עם הטלפון השני.'
      : _plural(others, one: 'מקושר לטלפון אחד נוסף', other: 'מקושר ל-$others טלפונים נוספים');
  @override
  String huisLaatst(String when) => 'עדכון אחרון: $when';
  @override
  String huisBericht(String code) =>
      'אפשר לקשר את ה-SunMoment שלך לשלי: „$instellingen”, אחר כך „$grpApp”, אחר כך „$huisTitel”, אחר כך „$huisHebCode”. לא לשתף את הקוד הזה עם אף אחד אחר.\n\n$code';
  @override
  String zonweekSamen(int runs) => 'ביחד: ${_paamim(runs)} על השמש השבוע';
  @override
  String get widgetProefVoorbij => 'תקופת הניסיון הסתיימה · לפתוח את SunMoment';
  @override
  String get volledigTitel => 'SunMoment גרסה מלאה';
  @override
  String get eenmalig => 'תשלום חד־פעמי, בלי מנוי.';
  @override
  String get geenPlaatsGevonden =>
      'לא נמצאה עיר. כדאי לנסות עיר גדולה יותר בקרבת מקום.';
  @override
  String get schattingBewolking =>
      'למקור מזג האוויר שלנו אין כאן מדידות של אור שמש. אנחנו מעריכים את השמש לפי כיסוי העננים, ולכן זה פחות מדויק.';
  @override
  String get aantalPanelen => 'מספר הפאנלים';
  @override
  String get richting => 'לאן הפאנלים פונים?';
  @override
  List<String> get compass =>
      const ['צ', 'צ-מז', 'מז', 'ד-מז', 'ד', 'ד-מע', 'מע', 'צ-מע'];
  @override
  List<String> get compassLong => const [
    'צפון',
    'צפון־מזרח',
    'מזרח',
    'דרום־מזרח',
    'דרום',
    'דרום־מערב',
    'מערב',
    'צפון־מערב',
  ];
  @override
  String get tweedeKant => 'לאן הצד השני פונה?';
  @override
  String get meerDakvlakken => 'פאנלים שפונים ליותר מכיוון אחד';
  @override
  String get meerDakvlakkenUitleg =>
      'למשל מזרח ומערב, או גג שטוח וגג משופע.';
  @override
  String dakvlak(int n) => 'חלק גג $n';
  @override
  String get dakvlakToevoegen => 'הוספת חלק';
  @override
  String get dakvlakWeghalen => 'הסרת החלק';
  @override
  String get weergave => 'תצוגה';
  @override
  String get themaSysteem => 'כמו בטלפון';
  @override
  String get themaLicht => 'בהיר';
  @override
  String get themaDonker => 'כהה';
  @override
  String get verdelingVraag => 'כמה פאנלים יש בכל צד?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: ${_panelim(n1)} · $kant2: ${_panelim(n2)}';
  @override
  String get soortDak => 'סוג הגג';
  @override
  String get dakSchuin => 'משופע (${approx('35°')})';
  @override
  String get dakPlat => 'שטוח (${approx('12°')})';
  @override
  String get dakSteil => 'תלול (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'אם ממלאים את זה, האפליקציה מחשבת בצורה מדויקת יותר לפאנלים שלך. כמה קוט״ש הם ייצרו בשנה שעברה? זה מופיע באפליקציה של הממיר.';
  @override
  String get jaarOpbrengstKort => 'הייצור בשנה שעברה (לא חובה)';
  @override
  String get jaarOpbrengstFout => 'להזין מספר שלם, למשל 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'זה מספר חריג עבור הפאנלים האלה. כדאי לבדוק את מספר האפסים.';
  @override
  String get batterijVraag => 'יש לך סוללה לאנרגיה הסולארית?';
  @override
  String get batterijNee => 'לא';
  @override
  String get batterijThuis => 'סוללה ביתית';
  @override
  String get batterijStekker => 'סוללה לשקע';
  @override
  String get batterijStekkerUitleg => 'יש לך את שתיהן? אז יש לבחור בשתיהן.';
  @override
  String get stap3Titel => 'אילו מכשירים יפעלו על השמש?';
  @override
  String get timerVraag => 'איזה טיימר יש במכונת הכביסה שלך?';
  @override
  String get timerVraagVaatwasser => 'איזה טיימר יש במדיח הכלים שלך?';
  @override
  String get zelfdeTimerVaatwasser => 'במדיח יש אותו טיימר כמו במכונת הכביסה';
  @override
  String get timerVraagDroger => 'איזה טיימר יש במייבש שלך?';
  @override
  String get zelfdeTimerDroger => 'במייבש יש אותו טיימר כמו במכונת הכביסה';
  @override
  String get eigenApparaatToevoegen => 'להוסיף מכשיר משלך';
  @override
  String get eigenApparaatAanpassen => 'מכשיר משלך';
  @override
  String get eigenVoorbeelden => 'בחירה מהירה:';
  @override
  String get eigenNaam => 'שם';
  @override
  String get eigenNaamHint => 'למשל מכונת לחם';
  @override
  String get eigenVermogen => 'כמה וואט? זה כתוב על התווית של המכשיר.';
  @override
  String get eigenDuur => 'כמה זמן הוא פועל?';
  @override
  String get eigenPiekDuur => 'כמה זמן נמשך החלק שצורך הכי הרבה חשמל?';
  @override
  String get eigenPiekVraag => 'מתי הוא צורך הכי הרבה חשמל?';
  @override
  String get eigenPiekGelijk => 'בערך אותו דבר כל הזמן';
  @override
  String get eigenPiekBegin => 'בעיקר בהתחלה (חימום)';
  @override
  String get eigenTimerVraag => 'איזה טיימר יש בו?';
  @override
  String get eigenWegVraag => 'הוא יכול לפעול כשאין אף אחד בבית?';
  @override
  String get eigenNietVoor =>
      'לא לתנור חימום, כיריים, סיר טיגון עמוק או מגהץ: אסור שהם יפעלו בלי שמישהו נמצא לידם.';
  @override
  String get weghalen => 'הסרה';
  @override
  String get wijzigingenBewaren => 'לשמור את השינויים?';
  @override
  String get weggooien => 'לבטל שינויים';
  @override
  String get voorbeeldEbike => 'סוללת אופניים';
  @override
  String get voorbeeldOntvochtiger => 'מסיר לחות';
  @override
  String watt(int w) => '${w >= 1000 ? '${w ~/ 1000},${(w % 1000).toString().padLeft(3, '0')}' : w} וואט';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h,
        one: 'שעה אחת', two: 'שעתיים', other: '\u2066$h\u2069 שעות');
    final ms = _plural(m,
        one: 'דקה אחת', two: 'שתי דקות', other: '\u2066$m\u2069 דקות');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs ו$ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m דק׳';
    return m == 0 ? '$h שע׳' : '$h שע׳ $m דק׳';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'סיום בעוד … שע׳';
  @override
  String get timerStartOver => 'התחלה בעוד … שע׳';
  @override
  String get timerEindtijd => clockTexts('שעת סיום (למשל 14:00)');
  @override
  String get timerGeen => 'אין טיימר';
  @override
  String get timerBereik => 'לכמה שעות קדימה אפשר לכוון את הטיימר שלך?';
  @override
  String get thuisVraag =>
      'בדרך כלל יש מישהו בבית במהלך היום כדי להפעיל מכשירים?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'כן: האפליקציה בוחרת לכל מכשיר את השעה השמשית ביותר ביום. מפעילים '
          'אותו ידנית, או משתמשים בטיימר. גם המייבש יכול לפעול ביום.'
      : 'לא: מכוונים טיימר למכונת הכביסה ולמדיח, כך שהם פועלים בשמש '
          'גם כשאין אף אחד בבית. המייבש מחכה עד שמישהו בבית: בטוח יותר להיות שם '
          'כשהוא פועל. עם התראת הערב יודעים כבר בערב הקודם איך לכוון את הטיימר.';
  @override
  String get infoStekkerTitel => 'מה זה פאנלים לשקע?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'פאנלים לשקע (פאנלים למרפסת) הם כמה פאנלים שמחברים בעצמך לשקע בקיר. '
      '${general ? 'כמה וואט מותר, משתנה ממדינה למדינה.' : 'יחד מותר להם לספק עד $watts וואט.'}\n\n'
      'ב„$omvormerVraag” לבחור כמה וואט מותר לפאנלים לשקע שלך לספק. '
      'יש גם פאנלים על הגג? אז זה חל רק על הפאנלים לשקע, לא על הגג.';
  @override
  String get infoBatterijTitel => 'סוללה ביתית או סוללה לשקע?';
  @override
  String get infoBatterij =>
      'סוללה ביתית: סוללה גדולה (לרוב 5 עד 15 קוט״ש) שמתקין מחבר. היא אוגרת '
      'הרבה מהאנרגיה הסולארית שלך במהלך היום.\n\n'
      'סוללה לשקע: סוללה קטנה יותר (לרוב 1 עד 3 קוט״ש) שמחברים בעצמך לשקע '
      'בקיר. היא מספקת בדרך כלל עד 800 וואט. כמה וואט מותר, משתנה ממדינה למדינה.\n\n'
      'אפשר שיהיו לך שתיהן. במקרה כזה יש לבחור בשתיהן.\n\n'
      'מה זה אומר לגבי האפליקציה? עם סוללה ביתית התזמון פחות חשוב: הסוללה '
      'כבר אוגרת את העודף. עם סוללה לשקע בלבד התזמון עדיין משתלם: מכונת '
      'כביסה צורכת בערך 2,000 וואט בזמן החימום, הרבה יותר ממה שהסוללה נותנת.\n\n'
      'הפסקת חשמל? סוללה מזינה את הבית רק אם הותקנה עם חיבור גיבוי. כדאי לשאול את המתקין.';
  @override
  String get infoThuisTitel => 'למה השאלה הזו?';
  @override
  String get infoThuis =>
      'התשובה שלך משנה את התוכנית כך:\n\n'
      '• כן: האפליקציה בוחרת לכל מכשיר את השעה השמשית ביותר. מפעילים אותו '
      'ידנית, או משתמשים בטיימר.\n\n'
      '• לא: מכוונים טיימר למכונת הכביסה ולמדיח, כך שהם פועלים בשמש '
      'גם כשאין אף אחד בבית. את המייבש האפליקציה מתכננת רק לזמן שמישהו בבית: '
      'בטוח יותר להיות שם. עם התראת הערב יודעים כבר בערב הקודם איך לכוון '
      'את הטיימר.\n\n'
      '• במהלך היום גם המקרר, הנתב ומכשירים אחרים משתמשים בחשמל מהשמש. '
      'כך נשאר פחות למכונת הכביסה. '
      'כשמישהו בבית, הצריכה הזאת גבוהה יותר: האפליקציה מניחה כ-400\u00A0וואט, אחרת 250\u00A0וואט. '
      'לכן האפליקציה מתכננת אז קצת יותר בזהירות.';
  @override
  String get auto2Vraag => "האם טוענים בבית גם רכב חשמלי שני?";
  @override
  String get auto2ThuisVraag => "מתי הרכב השני בבית במהלך היום?";
  @override
  String get auto2Uitleg =>
      "הרכב השני מקבל את השמש שנשארת בזמן שהראשון נטען. השעות הזולות וההתראה נשארות לרכב הראשון.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'רכב שני: לכוון את זרם הטעינה ל-${_ltr('$amps\u00A0A')}, מ-$from עד $to. בערך ${_ltr('$kwh\u00A0kWh')} מהגג שלך.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "רכב שני: הוא בכל זאת בבית? אז מ-${_ltr(from)} עד ${_ltr(to)}, ב-${_ltr('$amps\u00A0A')}.";
  @override
  String auto2Niet({required bool today}) => today
      ? "רכב שני: היום נשארת מעט מדי שמש אחרי הרכב הראשון."
      : "רכב שני: מחר תישאר מעט מדי שמש אחרי הרכב הראשון.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'רכב: לכוון את עמדת הטעינה או את אפליקציית הרכב ל-${_ltr('$amps A')} (זרם טעינה), מ-$from עד $to. בערך ${_ltr('$kwh kWh')} מהגג שלך.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler ? 'רכב ודוד' : (car ? 'רכב חשמלי' : 'דוד חשמל');
  @override
  String get autoNiet =>
      'רכב: לא נשארה היום מספיק שמש. אפשר לטעון מתי שנוח.';
  @override
  String get autoVoorbij =>
      'רכב: השמש של היום נגמרה. אפשר לטעון מתי שנוח.';
  @override
  String get boilerVoet =>
      "אין מספיק מים חמים בחורף? כדאי להוסיף טווח שני בלילה. לא לכוון את הדוד מתחת ל-\u206660\u00A0°C\u2069.";
  @override
  String get autoVraag => 'יש לך רכב חשמלי שנטען בבית?';
  @override
  String get autoGeen => 'לא';
  @override
  String get auto1Fase => "כן, בפאזה אחת";
  @override
  String get auto3Fasen => "כן, בשלוש פאזות (3\u00A0פאזות)";
  @override
  String get ampVraag => "באיזה זרם (אמפר) לכל פאזה נטען הרכב? יש לבחור את הערך הנמוך מבין השניים: של הרכב או של עמדת הטעינה.";
  @override
  String get boilerVraag =>
      'יש לך דוד עם טיימר, או משאבת חום עם מכל מים חמים?';
  @override
  String get boilerGeen =>
      "לא, או לא ברור לי";
  @override
  String get boilerElektrisch => 'דוד חשמל';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'דוד שמש עם גוף חימום חשמלי';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "משאבת חום (מים חמים) עם תוכנית זמנים משלה";
  @override
  String get ja => 'כן';
  @override
  String get nee => 'לא';
  @override
  String get meldingKnop => 'לשלוח לי התראה בימים שמשיים';
  @override
  String get zonderMelding => 'להציג את התוכנית שלי';
  @override
  String get verder => 'הבא';
  @override
  String get terug => 'חזרה';
  @override
  String get klaar => 'סיום';

  @override
  String get instellingen => 'הגדרות';
  @override
  String get meldingen => 'התראות';
  @override
  String get ochtendmelding => 'התראת בוקר';
  @override
  String get tijdOchtendmelding => 'שעת התראת הבוקר';
  @override
  String get tijdAvondmelding => 'שעת התראת הערב';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('לבחור שעה החל מ-16:00. ההתראה נעלמת בחצות; אחר כך התוכנית נמצאת באפליקציה.');
  @override
  String get avondmelding => 'התראת ערב: התוכנית למחר';
  @override
  String get privacyBronnen => 'פרטיות ומקורות';
  @override
  String get privacyTekst =>
      'לא צריך חשבון, והאפליקציה לא שולחת לנו שום דבר שאנחנו יכולים לקרוא. רק הודעת משוב שנשלחת על ידך מגיעה אלינו.\n\nבשביל מזג האוויר, הטלפון שלך מבקש תחזית בעצמו (נתונים משירותי מזג אוויר, כמו שירות מזג האוויר הגרמני DWD). התחזית היא למקום שלך, והאפליקציה משלבת אותה עם הפאנלים הסולאריים, הגג והמכשירים שלך. בכל מדינה התחזית מגיעה קודם כול מקובצי מזג האוויר שלנו ב-Bunny.net (חברה אירופית). כדי לשמור על פרטיות המיקום שלך, הטלפון מוריד משם את מזג האוויר של אזור גדול. מתוכו הטלפון עצמו בוחר את התחזית למקום שלך, משבצת של כ-\u206610\u2069 ק״מ. כך אף אחד לא יודע את מקום מגוריך, והתחזית עדיין מקומית. אם קובצי מזג האוויר שלנו לא זמינים, טלפון Android פונה ל-Bright Sky. לשם כך האפליקציה שולחת את המיקום שלך, מעוגל לאזור של כ-\u206610\u2069 ק״מ. כמו בכל בקשה באינטרנט, שירות מזג האוויר שהאפליקציה פונה אליו רואה את כתובת ה-IP שלך.\n\nב-iPhone או ב-iPad האפליקציה מבקשת את מזג האוויר רק מקובצי מזג האוויר שלנו ב-Bunny.net, בכל מדינה.\n\nבלי קישור, כל ההגדרות שלך נשארות בטלפון. אם מקשרים את בני הבית, ההפעלות שלך עוברות מוצפנות דרך הסקריפט הקטן שלנו ב-Bunny.net; אנחנו לא יכולים לקרוא אותן. אם מקשרים את בני הבית, גם הגדרות הבית עוברות מוצפנות (כמו המקום, הגג, המכשירים והחוזה), כדי שבן בית יוכל לאמץ אותן בלחיצת כפתור אחת. אנחנו לא יכולים לקרוא אותן. עובר גם המידע איזה מכשיר סימנת היום בתור כבר בוצע. זה אף פעם לא נחשב כחיסכון.\n\nעם חוזה דינמי הטלפון מוריד גם את קובץ המחירים של אזור המחיר שלך מ-Bunny.net. באוסטרליה (חוץ ממערב אוסטרליה והטריטוריה הצפונית) זה הקובץ של האזור שלך בשוק \u2066NEM\u2069. בדנמרק, אם בוחרים את חברת הרשת, הוא מוריד גם את קובץ התעריפים שלה. המיקום שלך לא נשלח. בכל בקשה, גם ב-Android, השירות רואה את כתובת ה-IP שלך, כמו בכל אתר אינטרנט.';
  @override
  String get privacyTekstKoppelen =>
      "אם חיברת מונה, ממיר או סוללה, הטלפון שלך קורא אותם רק כל עוד האפליקציה פתוחה: בדרך כלל ישירות ב-wifi שלך, ובמותגים מעטים דרך השירות של היצרן, עם מפתח אישי שנוצר שם. המפתח הזה הולך רק ליצרן הזה, לא אלינו. אם חיברת גם את בני הבית, כתובת המכשיר (בלי מפתח) והמדידות שלו עוברות מוצפנות.";
  @override
  String get privacyVerklaring => 'מדיניות הפרטיות המלאה';
  @override
  String get ossLicenties => 'רישיונות קוד פתוח';
  @override
  String get weerdataLicentie => 'רישיון נתוני מזג האוויר (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'ההתראות של SunMoment כבויות. אפשר להפעיל אותן בהגדרות האפליקציה.';

  @override
  String klaarRond(String tijd) => 'סיום בסביבות $tijd, כשחוזרים הביתה';

  @override
  String get gedaan => 'הפעלתי';
  @override
  String get widgetMeerApparaten => 'מכשירים נוספים';
  @override
  String mijlpaal(int n) => 'אבן דרך: ההפעלה ה-$n שלך על השמש.';
  @override
  String zonweek(int n) => n == 0
      ? 'עדיין אין הפעלות על השמש השבוע'
      : '${_paamim(n)} על השמש השבוע';
  @override
  String get huisVol =>
      'משק הבית הזה מלא: יש בו מקום ל-8 טלפונים. טלפונים ישנים שלא נותקו נספרים עוד 90 יום. לא רוצים לחכות? אפשר להקיש על „$huisNieuweCode” ולשלוח את הקוד החדש לבני הבית.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "לא יכולים לשלם כרגע? אפשר להשתמש ב-SunMoment בחינם.";
  @override
  String get gratisVragenTitel =>
      "שימוש ב-SunMoment בחינם";
  @override
  String get gratisVragenUitleg =>
      "לכל אחד מגיע לנצל בחוכמה את השמש שלו או את השעות הזולות, גם כשהכסף קצת חסר לתקופה. כל קוט״ש מהחשמל הסולארי שלך שנצרך בבית לא צריך להגיע מהרשת. לכן אפשר להשתמש ב-SunMoment גם בחינם. מקבלים הכול בטלפון הזה, בלי שאלות.";
  @override
  String get gratisVragenUitleg2 =>
      "המצב השתפר בהמשך? תמיד אפשר לקנות או להשאיר טיפ ($instellingen ← $volledigTitel). כך עוזרים גם לאחרים שלא יכולים לשלם.";
  @override
  String get gratisVragenJa =>
      "שימוש בחינם";
  @override
  String get gratisGekozen =>
      "השימוש שלך ב-SunMoment הוא בחינם. שמחים שהצטרפת אלינו.";
  @override
  String get gratisGekozenKort =>
      "השימוש שלך ב-SunMoment הוא בחינם.";
  @override
  String get tochKopen =>
      "לקנות בכל זאת";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "אפשר לקנות את SunMoment עכשיו?";
  @override
  String get gratisVraagTekst =>
      "השימוש שלך ב-SunMoment הוא בחינם כבר זמן מה. האם התשלום אפשרי עכשיו? רכישה אחת עוזרת לאפליקציה להמשיך, וגם לאנשים שאין להם אפשרות לשלם. אפשר גם להמשיך בחינם; ואז שום דבר לא משתנה.";
  @override
  String get gratisDoorgaan =>
      "המשך בחינם";
  @override
  String get nietMeerVragen =>
      "בלי לשאול שוב";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "מזג אוויר: \u2066KNMI\u2069";
  @override
  String get weerKortKnmiDwd =>
      "מזג אוויר: \u2066KNMI\u2069 ושירות מזג האוויר הגרמני (\u2066DWD\u2069)";
  @override
  String get knmiBron => "מקור: \u2066KNMI\u2069, \u2066CC BY 4.0\u2069, בעיבוד";
  @override
  String bronBewerkt(String bron) =>
      "מקור: \u2066$bron\u2069, בעיבוד";
  @override
  String weerKortVan(String namen) => 'מזג אוויר: $namen';
  @override
  String get dmiBron => "מקור: \u2066DMI\u2069, \u2066CC BY 4.0\u2069, בעיבוד";
  @override
  String get ecmwfBron =>
      'השירות הזה מבוסס על נתונים ומוצרים של \u2066European Centre for Medium-Range Weather Forecasts (ECMWF)\u2069. מקור: \u2066www.ecmwf.int\u2069, ברישיון \u2066CC BY 4.0\u2069, בעיבוד של SunMoment. \u2066ECMWF\u2069 אינו אחראי לטעויות או לחוסרים בנתונים, לזמינותם או לכל נזק שנגרם משימוש בהם.';
  @override
  String get noaaBron => "מקור: \u2066NOAA (HRRR)\u2069, בעיבוד";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "בחירת המותג שלך";
  @override
  String get koppelMerkNietInProef =>
      "המותג הזה לא נכלל בניסיון הזה. האפליקציה לא קוראת אותו. אפשר לנתק אותו כאן.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment כיבתה את המותג הזה זמנית מרחוק. האפליקציה לא קוראת את המכשיר הזה עכשיו. ברגע שהמותג יופעל שוב, הקריאה תימשך מעצמה; אין צורך לעשות דבר.";
  @override
  String get koppelNieuwereVersie =>
      "החיבורים האלה מגיעים מגרסה חדשה יותר של האפליקציה. כדי לשנות אותם, צריך לעדכן את האפליקציה.";
  @override
  String get koppelModbusWaarschuwing =>
      "כדאי לקרוא את זה לפני הפעלת Modbus. ל-Modbus אין סיסמה. כשהוא פעיל, כל מכשיר ברשת הביתית שלך, גם של אורח או מכשיר נגוע, יכול לקרוא את הממיר שלך, ובדגמים רבים גם לשנות הגדרות. כדאי לבחור „קריאה בלבד” אם יש אפשרות כזאת במכשיר. אין לפתוח בנתב פורט למכשיר הזה. אם עמדת טעינה או מערכת לניהול אנרגיה כבר משתמשת ב-Modbus, כדאי לשאול קודם את המתקין. כשלא משתמשים יותר בחיבור, יש לכבות שוב את Modbus: ניתוק ב-SunMoment לא עושה את זה. יש ספק? עדיף להשאיר אותו כבוי; האפליקציה עובדת גם בלי חיבור.";
  @override
  String get koppelModbusZelfAan =>
      "אפעיל את זה בעצמי";
  @override
  String get koppelModbusUit =>
      "כשלא משתמשים בו יותר, יש לכבות שוב את Modbus במכשיר.";
  @override
  String get koppelTesterMededeling =>
      "זו בדיקה של גרסת ניסיון. המותג הזה עוד לא נבדק על מכשיר אמיתי. האפליקציה קוראת רק ערכי מדידה ולא שולחת הגדרות. אם צריך להפעיל משהו במכשיר, כדאי לקרוא קודם את האזהרה בשלב הזה, ולכבות אותו שוב אחרי הבדיקה אם לא רוצים להשאיר אותו. אין לכבות סיסמה לצורך הבדיקה הזאת. אם משהו משתבש או שיש ספק: כדאי להפסיק ולשלוח לנו מייל. ההשתתפות בחינם ומרצון; אפשר להפסיק בכל רגע.";
  @override
  String get koppelVerslagUitleg =>
      "עם „לשלוח דוח בדיקה” שולחים ל-Gala Apps: מותג, דגם, קושחה, פורט וערכי מדידה מעוגלים. בלי כתובת IP ובלי מספר סידורי. אנחנו רואים גם את השם ואת כתובת המייל או המספר שמהם הדוח נשלח. אנחנו משתמשים בזה כדי לשפר את החיבור וכדי לתעד שמותג עובד על מכשיר אמיתי. את ההודעה שלך אנחנו מוחקים לכל המאוחר אחרי 12 חודשים; את הדוח אנחנו שומרים בלי השם והכתובת שלך. השליחה היא מרצון; בשליחה נותנים הסכמה. לביטול או למחיקה: אפשר לשלוח לנו מייל.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "איך היצרן שלך קורא לזה?";
  @override
  String get timerMerkIntro =>
      "מתוך חוברות הוראות שקראנו. מקישים על היצרן.";
  @override
  String timerMerkNaam(String naam) =>
      "בחוברת ההוראות זה נקרא „$naam”.";
  @override
  String timerMerkKies(String keuze) =>
      "בוחרים באפליקציה: „$keuze”.";
  @override
  String get timerMerkStapHalf =>
      "המכונה הזאת מתכווננת בצעדים של חצי שעה.";
  @override
  String get timerMerkStapUur =>
      "המכונה הזאת מתכווננת בצעדים של שעה.";
  @override
  String timerMerkMax(String uren) =>
      "אפשר לכוון עד $uren מראש.";
  @override
  String timerMerkMin(String uren) =>
      "הזמן הקצר ביותר הוא $uren.";
  @override
  String get timerMerkBron =>
      "המידע לקוח מחוברת ההוראות או מדף העזרה של היצרן. דגם אחר עשוי לעבוד אחרת. במקרה כזה כדאי לבדוק בחוברת ההוראות של המכונה.";
  @override
  String get timerHulpMerkNiet =>
      "היצרן שלך לא ברשימה? כל יצרן קורא לזה אחרת. כדאי לבדוק בחוברת ההוראות של המכונה.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "רק כשמישהו בבית";
  @override
  String get thuisAlleenUit =>
      "אפשר להפעיל אותו בטיימר גם כשאין אף אחד בבית.";
  @override
  String get thuisAlleenAan =>
      "אז נתכנן אותו רק כשמישהו בבית. ביום שאין אף אחד בבית, הוא יחכה עד שמישהו יחזור.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: להפעיל ממש לפני שיוצאים. שמש: ${approxPercent(pct)} (אחרי החזרה הביתה ${approxPercent(later)}). רק אם זה בטוח למכשיר הזה.";
  @override
  String zodraThuis(String name) =>
      "$name: להפעיל מיד כשחוזרים הביתה. בכל שעה מאוחרת יותר יש פחות שמש.";
  @override
  String get avondMaaktNietUit =>
      "כשחוזרים הביתה, השמש כמעט נעלמה. אז לא משנה באיזו שעה מפעילים משהו.";
  @override
  String get eerderWegHint =>
      "יוצאים מוקדם יותר? אפשר להקדים את ההתראה.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: היום אין אף אחד בבית בשעות היום."
      : "$names: מחר לא יהיה אף אחד בבית בשעות היום.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "מחר יהיה מישהו בבית וצפויה שמש."
      : "ב${weekdagLang(weekday)} יהיה מישהו בבית וצפויה שמש.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "ב„$tegel” מופיע שבכל ${weekdagLang(weekday)} יש מישהו בבית בשעות היום.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "בסוף השבוע יש מישהו בבית? אפשר להגדיר את זה ב„$tegel”. אז נתכנן גם את מייבש הכביסה בימים האלה."
      : "בסוף השבוע יש מישהו בבית? אפשר להגדיר את זה ב„$tegel”. אז נתכנן בימים האלה גם את מה שמחכה שמישהו יהיה בבית.";
  @override
  String get weekendInstellen => "הגדרת סוף השבוע";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "הסוללה לשקע שלך מלאה בסביבות $tijd. מה שמדליקים אחר כך פועל על שמש שאחרת הייתה הולכת לרשת.";
  @override
  String accuStekkerAanname(String? kw) =>
      "בחירה של האפליקציה: הסוללה לשקע שלך ${kw == null ? '' : 'נטענת ומספקת עד ${_ltr('$kw\u00A0kW')} ו'}נותנת לבית חשמל כשצריך. היא תמיד נותנת אותה כמות? אז הרגע אחרי שהיא מתמלאת חשוב עוד יותר.";
  @override
  String get accuStekkerGrootteVraag =>
      "מה גודל הסוללה לשקע שלך?";
  @override
  String get accuStekkerZonderGrootte =>
      "בלי הגודל האפליקציה לא יכולה לומר מתי היא מלאה. את הגודל אפשר למצוא באפליקציה או במדריך של הסוללה.";
  @override
  String get accuStekkerHint =>
      "יש למלא את הגודל, והאפליקציה תאמר מתי היא מלאה.";
  @override
  String stekkerNietGerekend(String waar) =>
      "החישוב נעשה בלי הסוללה לשקע שלך. לכן אין כאן סכום. אפשר למלא את הגודל שלה ב$waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "עם הסוללה לשקע נחשב לחיסכון: כמה פחות הבית לוקח מהרשת לעומת אותה הפעלה בשעה רגילה (התחלה בין $van ל-$tot). האפליקציה מחשבת את זה לכל חצי שעה, יחד עם הסוללה שלך.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "בימים שמשיים השמש שלך והשעות הזולות מצביעות בדרך כלל על אותו זמן: סביב הצהריים. לכן התוכנית הזו עוזרת גם עם חוזה דינמי.";
  @override
  String voorproefGeld(String money) =>
      "לפי התעריף שלך זה שווה ${approx(money)} בשנה.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "לפי התעריף שלך זה שווה ${approx(money)} בשנה החל מ-$year.";
  @override
  String get voorproefZonderKosten =>
      "יש לך עלות ייצוא? אפשר להזין אותה, והאפליקציה תחשב גם אותה.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'ב-4 מתוך 5 ימים הפאנלים שלך הפיקו לכל היותר ${percent(pct)} יותר או פחות מהצפוי. כך עולה ${_pre('מ', _yamim(dagen))} שהזנת.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'יש אצלך טעינה של רכב חשמלי בבית, או דוד חשמל? הם צורכים הרבה חשמל. אז האפליקציה תגיד לך גם את השעות הזולות ביותר בשבילם.'
      : boiler
      ? 'יש אצלך טעינה של רכב חשמלי בבית, או דוד חשמל? הם צורכים הרבה חשמל. אז האפליקציה מתכננת גם אותם לפי השמש שלך.'
      : 'יש אצלך טעינה של רכב חשמלי בבית? אז האפליקציה תגיד לך גם מתי הכי זול לטעון.';
  @override
  String get grootTijdschakelaar =>
      'מכוונים את השעה פעם אחת. השעה הזו מתאימה לשבועות הקרובים.';
  @override
  String kanAltijdBij(String group) =>
      'תמיד אפשר לשנות ב$instellingen ← $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'רכב: אפשר לטעון מ-$from עד $to, ב-${_ltr('$amps\u00A0A')}.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'היום שלך נטען…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "אפשר למשוך את המסך למטה כדי לנסות שוב.";
  @override
  String get verouderdOnlineVervolg =>
      "אין צורך לעשות דבר: התחזית החדשה תגיע מעצמה. עד אז התוכנית פחות מדויקת.";
  @override
  String get instellingenOnleesbaarTitel =>
      "אי אפשר לקרוא את ההגדרות שלך";
  @override
  String get instellingenOnleesbaarTekst =>
      "האפליקציה לא מצליחה לקרוא את ההגדרות שלך כרגע. כדאי לנסות שוב. זה לא עובד? אפשר להגדיר את האפליקציה מחדש. אפשר גם לשלוח לנו דוח.";
  @override
  String get opnieuwInstellen =>
      "הגדרה מחדש";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'קורסיקה עדיין לא נכללת. הכללים לחשמל שמחזירים לרשת שונים שם מאלה של צרפת היבשתית.';
  @override
  String get tariefBandUitleg =>
      'האפליקציה מחשבת את החיסכון שלך לפי המחיר של השעות הזולות למעלה, לא לפי המחיר הזה.';
  @override
  String get tariefBandLeeg =>
      'אפשר למלא למעלה את המחיר לשעות הזולות ולשעות היקרות.';
  @override
  String get tariefUurUitleg =>
      'כמה משלמים בממוצע לקוט״ש, כולל מסים ומע״מ. כלומר לא רק מה שמתווסף למחיר הבורסה.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "עד $jaar כולל עוד היה לך מונה נטו. מה שעשית אז נספר רק לעלות הייצוא."
      : "עד $jaar כולל עוד היה לך מונה נטו. מה שעשית אז לא נספר בכסף.";
  @override
  String get koopPuntAuto => "טעינת הרכב בשעות הזולות";
  @override
  String get koopPuntKlein => "מתי החשמל הסולארי מספיק לטעינה ולמכשירים קטנים";
  @override
  String get proefNietGestartKort => "תקופת הניסיון החינמית עוד לא התחילה";
  @override
  String get proefWachtGoedkeuring =>
      "תקופת הניסיון החינמית עדיין ממתינה לאישור. זה חשבון של ילד? אז הורה צריך קודם לאשר אותה במכשיר שלו. לא משלמים עליה כלום.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "מחיר הבורסה מתחת לאפס ${isToday ? "היום" : "מחר"} מ-$van עד $tot. ובכל זאת, זמן אחר זול יותר, כי עלויות הרשת גבוהות יותר בשעות האלה.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "מחיר הבורסה מתחת לאפס עכשיו, עד $tot. ובכל זאת, זמן אחר זול יותר, כי עלויות הרשת גבוהות יותר בשעות האלה.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "בגרמניה מחיר הבורסה מתחת לאפס ${isToday ? "היום" : "מחר"} $uren.";
  @override
  String get deMeestalNl => "בהולנד זה בדרך כלל כך גם אז.";
  @override
  String get deMeestalBe => "בבלגיה זה בדרך כלל כך גם אז.";
  @override
  String get deAdviesDynamisch =>
      "עם חוזה דינמי, עדיף אז לא להזרים לרשת. אם צריך, אפשר לכבות את הממיר באפליקציה שלו. כדאי להפעיל מכשירים גדולים בשעות האלה.";
  @override
  String get deAdviesVast =>
      "עם מחיר קבוע או מונה נטו אין צורך לעשות דבר. אפשר פשוט להשתמש בחשמל הסולארי שלך.";
  @override
  String deGoedkoopst(String uren) =>
      "לפי המחיר הגרמני, שלוש השעות הזולות ביותר הן $uren. בדרך כלל הן הזולות ביותר גם אצלך.";
  @override
  String get deBron =>
      "על סמך מחיר הבורסה הגרמני, לא המחיר שלך. מקור: \u2066Energinet (energidataservice.dk)\u2069.";
  @override
  String get deBronEigen =>
      "מקור: מחיר הבורסה הגרמני, \u2066Energinet (energidataservice.dk)\u2069.";
  @override
  String get deKanOokAt =>
      "גם באוסטריה מחיר הבורסה עשוי אז לרדת מתחת לאפס.";
  @override
  String get deKanOokCh =>
      "גם בשווייץ מחיר הבורסה עשוי אז לרדת מתחת לאפס.";
  @override
  String get deKanOokCz =>
      "גם בצ׳כיה מחיר הבורסה עשוי אז לרדת מתחת לאפס.";
  @override
  String get de51Nieuw =>
      "מערכות חדשות יותר עשויות לא לקבל תשלום על חשמל שמוזן לרשת בשעות האלה. כדאי להשתמש אז בחשמל הסולארי שלך או לאגור אותו.";
  @override
  String get de51Mogelijk =>
      "המערכת התחילה לפעול ב-25 בפברואר 2025 או אחריו? אם כן, ייתכן שלא יתקבל תשלום על חשמל שמוזן לרשת בשעות האלה. כדאי להשתמש אז בחשמל הסולארי שלך או לאגור אותו.";
  @override
  String get deNieuwVraag =>
      "המערכת התחילה לפעול ב-25 בפברואר 2025 או אחריו";
  @override
  String get deNieuwUitleg =>
      "אז ייתכן שלא יתקבל תשלום על חשמל שמוזן לרשת בשעות שבהן מחיר הבורסה מתחת לאפס.";
  @override
  String de60Voorstel(String watt) =>
      "הצעה: 60% מההספק, $watt. מערכות חדשות בלי מונה חכם לרוב לא רשאיות להזרים יותר. אפשר לשנות אם אצלך זה אחרת.";
  @override
  String get deVanaf2027Vraag =>
      "המערכת התחילה לפעול ב-1 בינואר 2027 או אחריו";
  @override
  String get deVanaf2027Uitleg =>
      "אז לרוב מותר להזרים עד 50% מההספק במקום 60%.";
  @override
  String de50Voorstel(String watt) =>
      "הצעה: 50% מההספק, $watt. מערכות שהתחילו לפעול משנת 2027 לרוב לא רשאיות להזרים יותר עד שמותקן מונה חכם עם יחידת בקרה. אפשר לשנות אם אצלך זה אחרת.";
  @override
  String de50VoorstelGroot(String watt) =>
      "הצעה: 50% מההספק, $watt. מערכות של \u206620\u00A0kWp\u2069 ומעלה שהתחילו לפעול משנת 2027 לרוב לא רשאיות להזרים יותר, גם עם מונה חכם. אפשר לשנות אם אצלך זה אחרת.";
  @override
  String get netUrenTitel =>
      "שעות רשת זולות (§ 14a, מודול 3)";
  @override
  String get netUrenUitleg =>
      "יש תעריף רשת משתנה לפי שעה מחברת הרשת עבור משאבת חום, עמדת טעינה או סוללה ביתית? אפשר לבחור את חברת הרשת מהרשימה. אם היא לא מופיעה בה, אפשר להזין את השעות הזולות מגיליון המחירים שלה.";
  @override
  String get netUrenOpRekening =>
      'בחשבון החשמל זה מופיע ליד המילה „Netzbetreiber”. זו יכולה להיות חברה אחרת מספק החשמל שלך.';
  @override
  String get netUrenZoek =>
      'חיפוש לפי שם או מקום';
  @override
  String get netUrenOmgeving =>
      'באזור שלך';
  @override
  String get netUrenAlle =>
      'כל חברות הרשת';
  @override
  String netUrenVanafDag(String datum) =>
      "החל מ-$datum תעריף הרשת תלוי בשעה. אז האפליקציה מתכננת בשעות הזולות יותר.";
  @override
  String get netUrenZelf =>
      'השעות של החברה הזו לא נמצאות באפליקציה. אפשר להזין אותן מגיליון המחירים.';
  @override
  String get netUrenToevoegen =>
      "הוספת שעות";
  @override
  String get netUrenGeen =>
      "לא הוזן";
  @override
  String get deAdviesEigenApp =>
      "כדאי לבדוק באפליקציית המחירים; אם המחיר שם שלילי, עדיף לא להזרים לרשת.";
  @override
  String get gbMeterOpGmt => 'המונה שלי נשאר על GMT כל השנה';
  @override
  String get gbWintertijdUren =>
      "יש מונים שנשארים כל השנה על שעון חורף (${_ltr("GMT")}). אז בקיץ השעות הזולות שלך מתחילות שעה אחת מאוחר יותר לפי השעון. כדאי לבדוק בחשבון או לשאול את הספק.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "הסוללה שלך נטענת לאט יותר ממה שהשמש נותנת. כבר מסביבות $tijd חלק מהשמש שלך הולך לרשת: זה רגע טוב למכשירים שלך.";
  @override
  String get warmtepompBoilerSeizoen =>
      "מים חמים: מעט מדי שמש בשבועות האלה. כדאי לתת למשאבת החום לפעול לפי התוכנית שלה.";
  @override
  String get warmtepompBoilerVoet =>
      "יש למשאבת החום תוכנית שמחממת את המים מדי פעם יותר מהרגיל (נגד לגיונלה, חיידק)? כדאי להשאיר אותה פועלת.";
  @override
  String get boilerBalkonDal =>
      "דוד: פאנל המרפסת קטן מדי בשביל הדוד. כדאי לחמם אותו בשעות הזולות.";
  @override
  String get boilerBalkonEenPrijs =>
      "דוד: פאנל המרפסת קטן מדי בשביל הדוד. השעה לא משנה את החשבון.";
  @override
  String get boilerBalkonNacht =>
      "דוד: פאנל המרפסת קטן מדי בשביל הדוד. כדאי לחמם אותו בלילה.";
  @override
  String get uurEenheid => 'שע׳';
  @override
  String get ogMeldingSchatting =>
      "זו הערכה: האפליקציה לא יודעת כמה הסוללה שלך מלאה. כדאי לבדוק כמה היא מלאה ולהזין את זה באפליקציה ($vandaag ← $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'נשאר היום: ${_kwh(kwh)} למכשירים גדולים.'
      : 'נשאר מחר: ${_kwh(kwh)} למכשירים גדולים.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'אם זה לא יכול לחכות: כדאי לעקוב אחרי הסוללה.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'מחר השעה לא משנה';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "הסוללה שלך כמעט לא תקבל שמש מחר.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "כתוב בחוזה „דינמי”, או שהאפליקציה של הספק מציגה מחיר לכל שעה או לכל רבע שעה? אז יש לבחור „$contractUur”.";
  @override
  String get contractUurWel =>
      "האפליקציה מורידה כל יום את המחירים לפי שעה לאזור שלך ואומרת מתי המכשירים פועלים בזול ביותר.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "השעון בטלפון שלך לא מכוון נכון. כדאי להגדיר את השעה כאוטומטית בהגדרות הטלפון, ואז הזמנים באפליקציה יהיו נכונים.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'התראת הערב לא הגיעה ${_paamim(n)} בימים האחרונים. לעיתים קרובות הטלפון עוצר את האפליקציה כדי לחסוך בסוללה.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'עובד כשההתראות מופעלות ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (השעון של המכשיר עוד לא שונה? אז $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'הסבר: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "המספר הזה שייך למקום הקודם שלך ולא נחשב כאן. כשיודעים כמה הפאנלים ייצרו כאן בשנה, אפשר להזין את זה.";
  @override
  String get wegVervangVraag =>
      "כבר תכננת את הנסיעה הזאת. להחליף אותה בחדשה?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "לא ניתן היה להכין את התוכנית שלך כרגע. זה לא קשור לחיבור לאינטרנט. כדאי לנסות שוב.";
  @override
  String get autoNietMorgen =>
      "רכב: מחר לא תהיה מספיק שמש לטעינה. אפשר לטעון מתי שנוח.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "הסוללה שלך: מחר בערב ${approxKwh(kwh)}${ochtend ? ', מספיק עד הבוקר' : tot == null ? '' : ', מספיק עד ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: מחר בערב מהסוללה שלך, מ-$tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'מחר התעריף הנמוך שלך חל כל היום. השעה לא משנה.';
  @override
  String get frSeizoenUren =>
      'בצרפת השעות הזולות שלך עשויות להשתנות בין קיץ לחורף. כדאי לבדוק אותן בחשבון כשהעונה מתחלפת (1 באפריל ו-1 בנובמבר).';
  @override
  String get landVraagPerioden =>
      'האם בחשבון שלך מופיע מחיר שונה לקוט״ש עבור P1, ‏P2 ו-P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'היום $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "תעריף יום ולילה";
  @override
  String get tariefTijdvakken => "תעריף לפי שעות";
  @override
  String get tariefNachtLaag => "תעריף לילה זול במיוחד";
  @override
  String get tariefMiddag => "שעות צהריים זולות";
  @override
  String get tariefNetUren => "תעריף רשת לפי שעה";
  @override
  String get salderenNaam => "מונה נטו";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'מימוש קוד';
  @override
  String get huisTeGroot =>
      'יש יותר מדי לשתף. בני הבית שלך לא רואים כרגע הפעלות חדשות מהטלפון הזה. כדאי לנסות שוב מאוחר יותר.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "בשעה ${_ltr(tijd)} הזנת את מצב הסוללה: כ-${_ltr('$kwh\u00A0kWh')}. מאז האפליקציה מחשבת לפיו.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "בשעה ${_ltr(tijd)} הסוללה המחוברת שלך הראתה כ-${_ltr('$kwh\u00A0kWh')}. מאז האפליקציה מחשבת לפי זה.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "הזמן הטוב ביותר למכשירים שלך: על השמש שלך או בשעות הזולות."
          : zon
              ? "הזמן הטוב ביותר למכשירים שלך: על השמש שלך."
              : "הזמן הטוב ביותר למכשירים שלך: בשעות הזולות.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag כביסה יכולה לקבל ${_kwh(kwhDag)} שמש משלך, ${isToday ? 'היום' : 'מחר'} ${_kwh(kwhNu)}. ${isToday ? 'היום' : 'מחר'} אין רגע שמשי טוב למכשירים שלך, וביום ההוא כנראה יש.";
  @override
  String get regelNaVensterZon =>
      "היא כבר לא נכנסת לחלק השמשי ביותר של היום. אחריו השמש עדיין מכסה חלק גדול מהמחזור; כמה בדיוק, כתוב למעלה.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "מתי להפעיל?";
  @override
  String get inAgendaBestand =>
      "שיתוף כקובץ יומן";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'ההשוואה הזו נוטה מעט לטובת החוזה שלך: האפליקציה שיבצה את ההפעלות האלה דווקא בשעות הזולות שלו.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'השעות הן לפי השעון בבית.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'התנאים או מדיניות הפרטיות השתנו. הם נמצאים תחת $instellingen ← $grpHulp ← $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "לשתף את השעות הזולות (למשל להדפסה)";
  @override
  String get koelkastTitel =>
      "השעות הזולות ל-7 הימים הקרובים";
  @override
  String get koelkastVoet =>
      "השעות הקבועות בחוזה החשמל. דרך SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "המחירים לפי שעה של היום חסרים. כדאי לבדוק את האינטרנט ולנסות שוב.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "קודם לבחור מדינה.";
  @override
  String get adStekkerTelt =>
      "גם פאנלים לשקע נחשבים.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "בשביל מזג האוויר באזור שלך. בלי כתובת, בלי GPS: עיר קרובה מספיקה.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'כשמפעילים מכשיר, אפשר להקיש על „$timer” או על „$aan”. כך זה נספר כאן.';
  @override
  String get dagenWeerLanger =>
      'הימים כבר מתארכים שוב.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "המספר הזה שייך לפאנלים הקודמים שלך ולא נחשב עכשיו. כשיודעים כמה הפאנלים הנוכחיים מייצרים בשנה, אפשר להזין את זה.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "גם הפעלות קודמות מחושבות לפי המחירים של היום. אם המחירים משתנים, גם הסכום הזה משתנה.";
  // GROUP-M end
  // GROUP-L agent (cycle 3, angles 111–120: household and social,
  // 17 November 2026, internal notes).
  @override
  String wachtVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'כדאי לחכות עם המכשירים ${isTomorrow ? 'למחר' : _pre('ל', weekdagLang(weekday))}: '
      'אז תהיה יותר שמש, בסביבות ${_ltr(venster)} '
      '(${onzeker ? 'עדיין לא ודאי' : 'הערכה'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'כנראה לא יהיה הרבה יותר שמשי '
      '${isToday ? 'בימים הקרובים' : 'אחרי מחר'}. אם זה לא יכול לחכות, '
      'הסיכוי הכי טוב הוא ${isToday ? 'היום' : 'מחר'} בסביבות '
      '${_ltr(venster)} (חלק מהחשמל מהשמש שלך).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'כדאי לחכות ${_pre('ל', weekdagLang(weekday))}${onzeker ? ' (עדיין לא ודאי)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'היום הכי טוב למכשירים שלך: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'השמירה לא הצליחה. אולי האחסון בטלפון מלא? יש לפנות קצת מקום ולנסות שוב.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'משעה $van עד $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "תודה. התחזית נשארת כפי שהיא.";
  @override
  String get terugbetaaldBewaard => "ההגדרות והיומן שלך נשמרים.";
  @override
  String allesWissenBewaar(String knop) =>
      "אי אפשר לבטל את זה. רוצה לשמור את הנתונים? קודם צריך להקיש על „$knop”.";
  @override
  String allesWissenHuizen(String namen) =>
      "גם הבתים האחרים יימחקו: $namen.";
  @override
  String get allesWissenHuishouden =>
      "הטלפון הזה גם יוצא ממשק הבית. האחרים שומרים על הנתונים שלהם.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "רוצים להמשיך לקבל התראות? יש להקיש כאן או לפתוח את האפליקציה. אחרת ההתראות ייפסקו מעצמן.";
  @override
  String get laatsteVoorStilLente =>
      "אחר כך תגיע לכל היותר התראה אחת, כשהשמש תחזור באביב.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "הסוללות שלך מלאות ב-${percent(a)} וב-${percent(b)}.";
  @override
  String get kanaalLopend =>
      "הפעלות בתהליך";
  @override
  String get kanaalLopendUitleg =>
      "מתי מכשיר יסיים, בזמן שהוא פועל";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam: סיום בסביבות $tijd";
  @override
  String get snelWanneerKort =>
      "מתי?";
  @override
  String get snelWanneerLang =>
      "מכונת כביסה: מתי?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'הגדרות ← סוללה ← הפעלת אפליקציות ← SunMoment ← לכבות את „ניהול אוטומטי” ולהפעיל את כל המתגים.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'הגדרות ← אפליקציות ← SunMoment ← שימוש בסוללה לאפליקציה ← לבחור „ללא הגבלות”.',
  ];
  @override
  List<String> get hulpRealme => const [
    'הגדרות ← סוללה ← הגדרות חיסכון בחשמל ← ניהול סוללה לאפליקציות ← SunMoment ← להפעיל את „התרת פעילות ברקע”.',
  ];
  @override
  List<String> get hulpVivo => const [
    'ללחוץ לחיצה ארוכה על הסמל של SunMoment ← פרטי האפליקציה ← סוללה ← אופטימיזציה של הסוללה ← לבחור „ללא אופטימיזציה”.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "מה אפשר לעשות";
  @override
  String get eenPrijsVergelijkUitleg =>
      "אפשר להשוות את המחיר שלך להצעה עם שעות זולות, עם המספרים שלך.";
  @override
  String get eenPrijsTipsUitleg =>
      "דרכים לצרוך פחות חשמל, עם המקור.";
  @override
  String get eenPrijsBalkonUitleg =>
      "רק ניסיון: ההגדרות שלך נשארות כמו שהן.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "האפליקציה לא יכולה לקרוא את הקובץ הזה. אפשר לבחור קובץ ש-SunMoment יצר (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "יום ראשון: יום הכביסה הכי טוב השבוע";
  @override
  String get weekKeuzeUitleg =>
      "התראה אחת ביום ראשון בערב, רק כשיום אחד שמשי יותר בבירור.";
  @override
  String get kanaalOverzicht =>
      "סיכומים";
  @override
  String get kanaalOverzichtUitleg =>
      "ביום ראשון בערב יום הכביסה הכי טוב בשבוע, וב-1 לחודש החודש שלך על השמש";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "אתמול: צפוי ${_ltr(verwacht)}, בפועל ${_ltr(echt)}.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "אתמול האפליקציה ציפתה ל-${_ltr(verwacht)}. היא לא יודעת כמה הפאנלים שלך הפיקו בפועל.";
  @override
  String get recordSindsBegin =>
      "לפי התחזית, זה היום הכי שמשי מאז שהתחלת להשתמש באפליקציה.";
  @override
  String recordSinds(String datum) =>
      "לפי התחזית, זה היום הכי שמשי מאז ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "התראה כשהמחיר נמוך";
  @override
  String get prijsMeldingUitleg =>
      "לכל היותר אחת ביום, רק בשעות היום.";
  @override
  String get prijsMeldingNegatief =>
      "מחיר הבורסה מתחת ל-0";
  @override
  String prijsMeldingOnder(String grens) =>
      "המחיר שלך מתחת ל-${_ltr(grens)}";
  @override
  String get prijsMeldingEigenPrijs =>
      "אפשר להזין את המחיר שלך לקוט״ש כדי לבחור גם גבול משלך.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "מחיר הבורסה מתחת ל-0: ${_ltr(venster)}";
  @override
  String get prijsMeldingNegTekst =>
      "כמה משלמים אז תלוי בחוזה שלך.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "מחיר נמוך: ${_ltr(venster)}";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "המחיר שלך אז מתחת ל-${_ltr(grens)} לקוט״ש, עם המסים והתוספת שלך.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "הטלפון שלך לא הצליח לשמור כרגע את המפתח של המונה. אפשר לנסות שוב בעוד רגע.";
  @override
  String get nietBewaard =>
      "הטלפון לא הצליח לשמור את זה כרגע. אפשר לנסות שוב בעוד רגע.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "הסוללה שלך כמעט לא מקבלת שמש היום.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "הצליח: הפאנלים נותנים עכשיו ${_ltr('$kw\u00A0kW')}.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'בדיקה: האם הכללים באפליקציה עדיין נכונים? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "בדיקה: אילו מותגים לחיבור כבויים זמנית? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "הכללים במקום מגוריך";
  @override
  String get regelsUitleg =>
      "אלה הכללים שחלים על המקום שלך. ליד כל כלל רואים את המקור ומתי בדקנו אותו.";
  @override
  String get regelsGeen =>
      "לאפליקציה אין כללים משלה למקום שלך. היא מחשבת לפי מה שמילאת.";
  @override
  String get regelsVerouderd =>
      "חלק מהכללים למקום הזה לא נבדקו הרבה זמן. הם יחזרו אחרי עדכון של האפליקציה.";
  @override
  String get regelBesparing =>
      "כמה חוסך קוט״ש מהשמש שלך";
  @override
  String get regelRegeling =>
      "הסדר להזרמה לרשת";
  @override
  String get regelOudeRegeling =>
      "הסדר ישן להזרמה לרשת";
  @override
  String get regelPiek =>
      "תעריף רשת לפי שיא הצריכה שלך";
  @override
  String get regelSpitsuren =>
      "שעות עומס ברשת";
  @override
  String get regelStekker =>
      "פאנלים סולאריים לשקע";
  @override
  String get regelFeestdagen =>
      "חגים בתעריף נמוך";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "הרשימה של השנה עוד לא פורסמה. עד אז האפליקציה סופרת חג כיום עבודה רגיל.";
  @override
  String regelTarief(String naam) =>
      "תעריף $naam";
  @override
  String regelNagekeken(String datum) =>
      "נבדק ב-$datum";
  @override
  String get regelStatusGeldt =>
      'בתוקף עכשיו';
  @override
  String get regelStatusBesloten =>
      'הוחלט, עוד לא בתוקף';
  @override
  String regelVanaf(String datum) =>
      "בתוקף מ-$datum";
  @override
  String get regelKloptNiet =>
      "זה לא נכון?";
  @override
  String regelFeedback(String id) =>
      "הכלל $id לא נכון.\nמה שונה?\nהמקור הרשמי ידוע לך? אפשר להדביק כאן את הקישור:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "נמדד במונה שלך בשעות המוצעות: $kwh מהשמש שלך.";
  @override
  String get gemetenAlleenOpen =>
      "נמדד רק כשהמסך „היום” היה פתוח. ההערכה למעלה סופרת את כל השעות.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "שבוע עם מעט שמש. כשיגיע יום שמשי, הוא יופיע כאן.";
  @override
  String stekkerMinderDan(int watts) =>
      "כאן הפאנלים לשקע שלך צריכים לספק בסך הכול פחות מ-$watts וואט.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "הטלפון שלך לא הצליח לקרוא כרגע את המפתח של המונה. אפשר לנסות שוב בעוד רגע: החיבור נשאר כמו שהוא.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "כאן אסור לחבר פאנלים לשקע עם תקע. רק חשמלאי מוסמך רשאי לחבר אותם בחיבור קבוע.";
  @override
  String get stekkerRegelsOnbekend =>
      "איננו מכירים את הכללים לפאנלים למרפסת בארץ שלך. כמה וואט מותר, והאם מותר לחבר אותם בעצמך לשקע, משתנה ממדינה למדינה. כדאי לבדוק את הכללים המקומיים לפני החיבור.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "יש סיסמה על ה-Shelly שלך? אז האפליקציה לא יכולה לקרוא אותו כרגע. כדאי להשאיר את הסיסמה פעילה.";
  @override
  String get koppelStapHuawei =>
      "כדאי לבקש מהמתקין להפעיל Modbus TCP בדונגל או בממיר של Huawei. האפליקציה רק קוראת.";
  @override
  String get koppelStapSungrow =>
      "כדאי לבקש מהמתקין להפעיל Modbus TCP ב-Sungrow WiNet-S, או להשתמש ביציאת ה-LAN של הממיר. כאן מקלידים את כתובת ה-IP.";
  @override
  String get koppelStapOpenDtu =>
      "יש להשאיר מופעלת קריאה בלי סיסמה בהגדרות האבטחה של OpenDTU.";
  @override
  String get koppelStapApsystems =>
      "יש להפעיל מצב מקומי באפליקציית AP EasyPower. האפליקציה קוראת דרך פורט 8050.";
  @override
  String get koppelStapMarstek =>
      "יש להפעיל את Open API באפליקציית Marstek. אם זה לא עובד, כדאי לשאול את התמיכה של Marstek. כאן מקלידים את כתובת ה-IP של הסוללה.";
  @override
  String get koppelStapHomey =>
      "יש להפעיל את ה-API המקומי בהגדרות של Energy Dongle באפליקציית Homey. שם מופיעה גם כתובת ה-IP. האפליקציה קוראת רק מונה ללא הצפנה, כמו בהולנד ובבלגיה.";
  @override
  String get koppelStapSparky =>
      "ה-API המקומי פעיל החל מקושחה 95 (Flint: 105). אפשר לבדוק זאת באפליקציית Chargee: Profile → My House → Local API. האפליקציה קוראת רק מונה ללא הצפנה, כמו בהולנד ובבלגיה.";
  @override
  String get koppelStapSmartGateways =>
      "יש לחבר את השער ל-wifi כפי שמתואר במדריך של Smart Gateways. כאן מקלידים את כתובת ה-IP של השער; אפשר למצוא אותה בנתב. האפליקציה קוראת את פורט 82.";
  @override
  String get koppelStapEcoTracker =>
      "כאן מקלידים את כתובת ה-IP של ה-EcoTracker; אפשר למצוא אותה בנתב. אין חיבור? כדאי לבדוק באפליקציית everHome ש-Lokaler HTTP-Server מופעל.";
  @override
  String get aqKoppelStapAdres =>
      "כאן מקלידים את כתובת ה-IP של המכשיר; אפשר למצוא אותה בנתב. האפליקציה רק קוראת.";
  @override
  String get aqKoppelStapGoEController =>
      "באפליקציית go-e מפעילים את ה-HTTP API v2 המקומי של ה-Controller. כאן מקלידים את כתובת ה-IP של ה-Controller. האפליקציה קוראת רק את הרשת ואת הפאנלים.";
  @override
  String get aqKoppelStapSmartEvse =>
      "מקלידים את כתובת ה-IP של ה-SmartEVSE. האפליקציה קוראת את המונה שנקרא בתפריט EV METER; אם הוא מוגדר Disabled, אין הספק לקרוא.";
  @override
  String aqKoppelMenu(String pad) =>
      "בתפריט של היצרן: \u2066$pad\u2069. בשפה אחרת השם יכול להיות שונה.";
  @override
  String get koppelStapEvcc =>
      "יש להקליד כאן את כתובת ה-IP של המכשיר שעליו פועל evcc; אפשר למצוא אותה בנתב. האפליקציה קוראת מ-evcc את הסוללה הביתית, את הפאנלים ואת מה שעמדת הטעינה טוענת עכשיו, פורט 7070. היא לא שולטת בשום דבר. אם ל-evcc יש מונה רשת, האפליקציה קוראת גם את מה שהוא מודד.";
  @override
  String get koppelStapIammeter =>
      "יש לחבר את ה-IAMMETER ל-wifi. כאן מקלידים את כתובת ה-IP שלו; אפשר למצוא אותה בנתב. האפליקציה קוראת רק את ההספק, בלי הענן של IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "ב-IoTaWatt יש לקרוא לסדרה של החיבור לרשת Grid ולסדרה של הפאנלים Solar. יש להפעיל ב-Grid את „Allow negative values”, כדי שהאפליקציה תזהה מתי מזרימים חשמל לרשת. יש סיסמה על ה-IoTaWatt? אז האפליקציה לא יכולה לקרוא אותו בינתיים. כדאי להשאיר את הסיסמה.";
  @override
  String get koppelStapEchonet =>
      "יש להקליד כאן את כתובת ה-IP של בקר ה-HEMS, הסוללה הביתית או הממיר; אפשר למצוא אותה בנתב. האפליקציה שואלת דרך ECHONET Lite מה הפאנלים, הסוללה הביתית והמונה עושים עכשיו. היא לא שולטת בשום דבר.";
  @override
  String get koppelStapAmsReader =>
      "יש לתת ל-AMS reader כתובת קבועה בנתב, וכאן מקלידים את כתובת ה-IP הזו. האפליקציה קוראת את ההספק ישירות מהמכשיר, בלי ענן. סיסמה על המכשיר יכולה להישאר פעילה.";
  @override
  String get koppelShellyKanalen =>
      "לסכום את כל הערוצים";
  @override
  String get koppelShellyKanalenHulp =>
      "ב-Shelly שלך יש כמה ערוצים. הם מודדים יחד את כל הבית? כדאי להפעיל. ערוץ אחד מודד רק את הפאנלים או מכשיר אחד? כדאי להשאיר כבוי.";
  @override
  String get koppelTekenOm =>
      "החלפת פלוס ומינוס";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "הרכישה משויכת לחשבון Apple שלך. בני בית עם חשבון משלהם צריכים לרכוש בעצמם.";
  @override
  String get koopAccountGoogle =>
      "הרכישה משויכת לחשבון Google שלך. בני בית עם חשבון משלהם צריכים לרכוש בעצמם.";
  @override
  String get geldTerugIos =>
      "לא מרוצים? אפשר לבקש מ-Apple החזר כספי: reportaproblem.apple.com";
  @override
  String get widgetProefNietGestart =>
      'תקופת הניסיון עוד לא התחילה · לפתוח את SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'חיבור המונה או הממיר שלך (בטא)';
  @override
  String get koppelProefUitleg =>
      'חדש: האפליקציה רק קוראת, ברשת ה-wifi שלך. דוח בדיקה עוזר לנו.';
  @override
  String get koppelStuurVerslag =>
      'לשלוח דוח בדיקה';
  @override
  String get koppelVerslagVraag =>
      'זה עובד. רוצה לעזור לנו? אפשר לשלוח את דוח הבדיקה הקצר. אין בו כתובת או מספר סידורי.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (הערכה)';
  @override
  String get heleDagUren => 'כל היום';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "החשמל אצלך זול יותר בשעות קבועות. בלי האפליקציה מכשיר פועל לרוב בשעות הזולות האלה. לכן אין כאן סכום. כדאי להזין ב$instellingen ← $stroomEnPrijs את המחירים לקוט״ש של השעות שלך, ואז האפליקציה תחשב את הסכום.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "הפאנלים מכוסים בשלג";
  @override
  String get sneeuwUitleg =>
      "היום האפליקציה לא סומכת על שמש. האפליקציה משאירה את היום הזה בחוץ כשהיא לומדת כמה הפאנלים שלך מייצרים.";
  @override
  String get sneeuwGezet =>
      "הפאנלים מכוסים בשלג: היום האפליקציה לא סומכת על השמש.";
  @override
  String get buurDelen => "לספר לשכן עם פאנלים";
  @override
  String get buurTekst =>
      "SunMoment אומרת מתי הכי כדאי להפעיל את מכונת הכביסה ואת המדיח על החשמל הסולארי שלך.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "עכשיו יש ${_ltr('$kw\u00A0kW')} עודף.";
  @override
  String vorigeWeekOpZon(int n) =>
      "בשבוע שעבר: ${_paamim(n)} על השמש שלך.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "מונה";
  @override
  String get koppelGroepOmvormer =>
      "ממיר";
  @override
  String get koppelGroepBatterij =>
      "סוללה";
  @override
  String get koppelBatterijViaOmvormer =>
      "הסוללה שלך מחוברת לממיר (למשל BYD)? אז כדאי לחבר את הממיר. הוא מראה גם את הסוללה.";
  @override
  String get koppelIpNakijken =>
      "כדאי לבדוק גם שכתובת ה-IP נכונה. אפשר למצוא אותה בנתב או באפליקציה של המכשיר.";
  @override
  String get tKoppelAnderAntwoordt =>
      "לא עונה, למרות שהמכשיר השני שלך עונה. האם הוא דולק, או שהנתב נתן לו כתובת IP אחרת?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "לתשומת לב: לפי השעון של המכשיר עצמו, המדידה הזאת היא מ-$tijd. האם המכשיר עדיין מקבל נתונים, והאם השעון שלו מכוון?";
  @override
  String get koppelPoortDicht =>
      "המכשיר נמצא, אבל לא נותן לאפליקציה להיכנס. כנראה החיבור עדיין כבוי.";
  @override
  String get koppelNacht =>
      "עכשיו חשוך. חלק מהממירים ישנים אז ולא עונים. אפשר לנסות שוב במהלך היום.";
  @override
  String get koppelStapHomeWizardV2 =>
      "למונה P1 עם ה-API החדש (v2). יש להקיש על בדיקה. אחר כך ללחוץ על הכפתור במונה ה-P1 כשהאפליקציה מבקשת.";
  @override
  String get koppelDrukKnop =>
      "עכשיו ללחוץ לחיצה קצרה על הכפתור במונה ה-P1. האפליקציה מחכה.";
  @override
  String get koppelKnopTeLaat =>
      "הכפתור לא נלחץ. אפשר להקיש שוב על בדיקה.";
  @override
  String get koppelCertFout =>
      "המכשיר הזה לא יכול להוכיח שהוא מונה HomeWizard אמיתי. האפליקציה לא מדברת איתו.";
  @override
  String get koppelSleutelWeg =>
      "האפליקציה כבר לא רשאית לקרוא את המונה שלך. יש להקיש על בדיקה וללחוץ שוב על הכפתור.";
  @override
  String get koppelStapKostal =>
      "כדאי לבקש מהמתקין להפעיל Modbus/SunSpec (TCP) בממיר ה-KOSTAL. כאן מקלידים את כתובת ה-IP.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "עוד על הרכישה";
  @override
  String get liveMinderZon =>
      "הפאנלים מפיקים כרגע פחות מהצפוי.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "הממיר שלך מדווח על תקלה. יש לבדוק באפליקציה שלו או להתקשר למתקין.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "מה הייתה עושה סוללה ביתית?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "עם סוללה של $size קוט״ש: בערך ${_ltr(oneOrRange(low, high))} קוט״ש ביום מהסוללה לבית שלך, ב-$n הימים הקרובים.";
  @override
  String get batterijCheckGeen =>
      "בימים הקרובים נשאר מעט מדי שמש כדי לטעון סוללה.";
  @override
  String get batterijCheckUitleg =>
      "הערכה לפי תחזית מזג האוויר והצריכה שהאפליקציה מחשבת איתה (90% שמיש, 89% נצילות). זו לא המלצה לקנות, ואין כאן דבר על זמן החזר.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "לפי קילומטרים";
  @override
  String get autoKmVeld =>
      "קילומטרים בין שתי טעינות";
  @override
  String get autoVerbruikVeld =>
      "צריכת הרכב שלך (קוט״ש ל-100 ק״מ, מופיע במסך הרכב)";
  @override
  String get autoTweeAutos =>
      "שני רכבים על עמדת טעינה אחת? יש לחבר את מה שהם טוענים יחד.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "כך נראה יום (דוגמה)";
  @override
  String get voorbeeldLabel =>
      "דוגמה, לא הבית שלך";
  @override
  String voorbeeldDag(String from, String to) =>
      "יום שמשי. הזמן הכי טוב למכשירים שלך הוא בין $from ל-$to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: להפעיל ב-$at";
  @override
  String get voorbeeldUitleg =>
      "כך נראה מסך היום. אחרי ההגדרה האפליקציה מחשבת לפי המקום, הפאנלים והמכשירים שלך. סכומים מופיעים רק עם הנתונים שלך.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "שקע חכם (Shelly)";
  @override
  String get stekkerUitleg =>
      "אפשר להפעיל מכשיר עם שקע Shelly ברשת ה-wifi שלך. רק כשלוחצים על הכפתור, אף פעם לא מעצמו. לא למייבש. יש להפעיל מכשיר רק כשזה בטוח. עובד רק עם מכשיר שממשיך מעצמו בתוכנית שכבר נבחרה אחרי הפסקת חשמל. כדאי לנסות את זה קודם.";
  @override
  String stekkerAdres(String name) =>
      "כתובת השקע עבור $name";
  @override
  String get stekkerKnop =>
      "הפעלה דרך השקע";
  @override
  String get stekkerFout =>
      "השקע לא הגיב. יש להפעיל את המכשיר ידנית.";
  @override
  String get stekkerWachtwoord =>
      "הסיסמה של השקע (רק אם הוגדרה סיסמה)";
  @override
  String get stekkerFoutWachtwoord =>
      "השקע מבקש סיסמה, או שהסיסמה שגויה. יש להפעיל את המכשיר ידנית.";
  @override
  String get stekkerFoutGeweigerd =>
      "השקע מסרב להידלק: הוא הגן על עצמו (הספק גבוה מדי, התחממות יתר או תקלת מתח). המכשיר לא דולק.";
  @override
  String stekkerTimer(int minutes) =>
      "השקע דולק, אבל טיימר בשקע יכבה אותו מעצמו בעוד $minutes דק׳. אם התוכנית ארוכה יותר, יש לכבות את הטיימר הזה באפליקציית Shelly.";
  @override
  String get stekkerFoutHttps =>
      "השקע הזה מתקשר רק בצורה מאובטחת (HTTPS, כמו שקעי Shelly חדשים). האפליקציה עדיין לא יכולה לעשות זאת ב-iPhone וב-iPad. יש להפעיל את המכשיר ידנית.";
  @override
  String get stekkerFoutAnder =>
      "בכתובת הזו עונה מכשיר אחר מבעבר. שום דבר לא הופעל. אם זה השקע החדש, יש להזין את הכתובת מחדש.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "ממיר SunSpec אחר";
  @override
  String get koppelStapSma =>
      "כדאי לבקש מהמתקין להפעיל Modbus בממיר ה-SMA. אחרי זה האפליקציה קוראת בלי סיסמה. כאן מקלידים את כתובת ה-IP.";
  @override
  String get koppelStapSolarEdge =>
      "כדאי לבקש מהמתקין להפעיל Modbus TCP בממיר ה-SolarEdge; זה עובד רק דרך כבל רשת. רק מכשיר אחד יכול להתחבר בכל פעם. האפליקציה מנסה בעצמה את הפורטים 1502 ו-502.";
  @override
  String get koppelStapSunSpec =>
      "כדאי לבקש מהמתקין להפעיל Modbus TCP ‏(SunSpec), ולומר לו שהאפליקציה רק קוראת.";
  @override
  String get koppelStapVictron =>
      "במסך של Victron GX: \u2066Settings\u2069 ← \u2066Integrations\u2069 ← \u2066Modbus TCP Server\u2069 ← מופעל. אם אפשר, כדאי לבחור קריאה בלבד.";
  @override
  String get koppelStapZendure =>
      "באפליקציית Zendure יש להוסיף HEMS ואז לסגור אותו שוב. כך ה-API המקומי נדלק.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "הצליח: הסוללה שלך מלאה עכשיו ב-${percent(pct)}.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "הסוללה שלך תתמלא בסביבות $tijd; כדאי להפעיל את המכשירים אחרי זה.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "חיבור המונה או הממיר";
  @override
  String get koppelIntro =>
      "יש לך מונה חכם או ממיר ברשת ה-wifi? אז האפליקציה מראה כמה באמת מיוצר עכשיו. קריאה בלבד, רק בבית.";
  @override
  String get koppelZoeken =>
      "מחפשים מונים שמכריזים על עצמם ב-wifi…";
  @override
  String get koppelZoekOpnieuw =>
      "חיפוש מחדש";
  @override
  String get koppelNietsGevonden =>
      "אף מונה לא הכריז על עצמו ב-wifi. רוב המותגים לא עושים זאת: אפשר לבחור את המותג למטה.";
  @override
  String get koppelKiesMerk =>
      "או לבחור את המותג";
  @override
  String get koppelIpAdres =>
      "כתובת IP";
  @override
  String get koppelIpHulp =>
      "היא מופיעה באפליקציה של הנתב או במסך הקטן של המכשיר. היא נראית כמו 192.168.1.23.";
  @override
  String get koppelTest =>
      "בדיקה";
  @override
  String get koppelBewaar =>
      "שמירה";
  @override
  String get koppelOntkoppel =>
      "ניתוק";
  @override
  String koppelLaatstGezien(String tijd) =>
      "נראה לאחרונה $tijd";
  @override
  String get koppelNogNietGezien =>
      "עוד לא נראה";
  @override
  String koppelGeluktTerug(String kw) =>
      "הצליח: המונה אומר שעכשיו מוזרמים ${_ltr('$kw\u00A0kW')} לרשת.";
  @override
  String get koppelStapHomeAssistant =>
      "ב-Home Assistant יש ליצור אסימון גישה לטווח ארוך תחת הפרופיל ← אבטחה ולהדביק אותו למטה. יש להקליד את כתובת ה-IP של ה-Home Assistant (פורט 8123). האפליקציה קוראת את הרשת, הפאנלים והסוללה כפי שלוח האנרגיה מכיר אותם. עדיף ליצור לשם כך משתמש נפרד בלי הרשאות ניהול.";
  @override
  String get koppelStapYouless =>
      "יש להקליד את כתובת ה-IP של ה-YouLess; אפשר למצוא אותה בנתב. האפליקציה קוראת את ההספק מה-YouLess עצמו, בלי ענן. יש עליו סיסמה? אז האפליקציה לא יכולה לקרוא אותו, כי היא לא מתחברת עם סיסמה. כדאי להשאיר את הסיסמה פעילה.";
  @override
  String get koppelStapEsphome =>
      "יש להקליד את כתובת ה-IP של ה-SlimmeLezer או של קורא P1 אחר עם ESPHome. שרת האינטרנט של ESPHome צריך להיות פעיל; ב-SlimmeLezer הוא פעיל כברירת מחדל. האפליקציה קוראת רק את ההספק.";
  @override
  String get koppelStapPowerfox =>
      "יש להקליד את כתובת ה-IP של ה-poweropti, ולמטה את מזהה המכשיר מהמדבקה. החיבור המקומי עובד רק עם שירות powerfox PRO בתשלום וקושחה v2.02.07 ומעלה.";
  @override
  String get koppelStapWattwaechter =>
      "יש להקליד את כתובת ה-IP של ה-WattWächter. אבטחת ה-API מופעלת? אז יש להדביק למטה את אסימון הקריאה מ-Einstellungen → API-Sicherheit. אם הוא לא מראה הספק, יש לשחרר קודם את נעילת קוד ה-PIN של המונה.";
  @override
  String get koppelStapSmaMeter =>
      "יש להקליד את כתובת ה-IP של ה-SMA Energy Meter או ה-Sunny Home Manager. המונה משדר את המדידות שלו לרשת בעצמו; הנתב צריך להעביר multicast.";
  @override
  String get koppelStapFritz =>
      "יש להקליד את כתובת ה-IP של ה-FRITZ!Box (בדרך כלל 192.168.178.1) ומשתמש FRITZ!Box עם הרשאת Smart Home; עדיף ליצור לשם כך משתמש נפרד. האפליקציה קוראת רק את מה שה-FRITZ!Smart Energy 250 מודד.";
  @override
  String get koppelStapTasmota =>
      "יש להקליד את כתובת ה-IP של מכשיר ה-Tasmota. עבור שקע חכם משאירים את השדה ערך ריק. עבור קורא IR על המונה מקלידים את השם מהסקריפט, לדוגמה SML.Power_curr. אם יש סיסמת אינטרנט, יש למלא אותה.";
  @override
  String get koppelStapGoodwe =>
      "מפעילים Modbus TCP באפליקציית SEMS+; הממיר צריך להיות מחובר לאינטרנט. אם זה לא מצליח, אפשר לבקש מהמתקין. כאן מקלידים את כתובת ה-IP של הממיר. האפליקציה רק קוראת.";
  @override
  String get koppelStapAnker =>
      "באפליקציית Anker יש להפעיל Modbus TCP בהגדרות לצד שלישי (Three-Party Control). כאן מקלידים את כתובת ה-IP של ה-Solarbank או ה-Smart Meter. עובד עם Solarbank Max, XE ו-4 E5000 Pro, לא עם Solarbank 1, 2 או 3.";
  @override
  String get koppelStapPeblar =>
      "בדף האינטרנט של ה-Peblar יש ליצור אסימון ל-API המקומי בהגדרות המתקדמות ולהדביק אותו למטה. כאן מקלידים את כתובת ה-IP של עמדת הטעינה. קושחה 1.6 ומעלה.";
  @override
  String get koppelStapGoE =>
      "באפליקציית go-e יש להפעיל את HTTP API v2 המקומי. כאן מקלידים את כתובת ה-IP של עמדת הטעינה. האפליקציה קוראת רק אם הרכב נטען ובאיזו מהירות.";
  @override
  String get koppelStapNrgkick =>
      "באפליקציית NRGkick יש להפעיל את ה-API המקומי. כאן מקלידים את כתובת ה-IP. אם הוגדרו שם משתמש וסיסמה ל-API, יש למלא אותם.";
  @override
  String get koppelStapKebaP30 =>
      "כדאי לבקש מהמתקין להפעיל את ממשק ה-UDP בעזרת מתג DIP מספר DSW1.3 בתוך עמדת הטעינה. כאן מקלידים את כתובת ה-IP. אין להשתמש ב-Modbus באותו זמן.";
  @override
  String get koppelStapKebaP40 =>
      "באפליקציית KEBA eMobility יש להפעיל Modbus TCP. כאן מקלידים את כתובת ה-IP של עמדת הטעינה. אין להשתמש בממשק ה-UDP באותו זמן.";
  @override
  String get koppelStapCfos =>
      "יש להקליד את כתובת ה-IP של ה-cFos Power Brain. אם יש סיסמה לדף האינטרנט, יש למלא שם משתמש וסיסמה.";
  @override
  String get koppelStapWarp =>
      "יש להקליד את כתובת ה-IP של עמדת הטעינה WARP. האפליקציה קוראת את המונה המובנה שלה; WARP בלי מונה לא נותנת הספק.";
  @override
  String get koppelStapSessy =>
      "יש להקליד את כתובת ה-IP של ה-Sessy ואת שם המשתמש והסיסמה שמודפסים על הדונגל. האפליקציה קוראת את הטעינה וההספק של הסוללה.";
  @override
  String get koppelStapSessyP1 =>
      "יש להקליד את כתובת ה-IP של דונגל ה-Sessy P1 ואת שם המשתמש והסיסמה שמודפסים על הדונגל. האפליקציה קוראת כמה נלקח מהרשת וכמה מוזרם אליה.";
  @override
  String get koppelStapFenecon =>
      "יש להקליד את כתובת ה-IP של ה-FEMS. ממשק הקריאה מגיע עם FEMS. סיסמת האורח שונתה? אז יש למלא למטה את החדשה.";
  @override
  String get koppelStapIndevolt =>
      "באפליקציית Indevolt יש להפעיל את הממשק המקומי (HTTP). כאן מקלידים את כתובת ה-IP של הסוללה.";
  @override
  String get koppelStapEcoflow =>
      "יש להפעיל Modbus TCP עבור ה-EcoFlow STREAM, כפי ש-EcoFlow מתארת. כאן מקלידים את כתובת ה-IP של היחידה הראשית במערכת. האפליקציה רק קוראת.";
  @override
  String get koppelStapBluetti =>
      "יש להפעיל Modbus TCP בדף האינטרנט של ה-BLUETTI. כאן מקלידים את כתובת ה-IP. האפליקציה רק קוראת.";
  @override
  String get koppelStapBluettiMeter =>
      "יש להפעיל Modbus TCP בדף האינטרנט של ה-BLUETTI S Meter. כאן מקלידים את כתובת ה-IP. האפליקציה רק קוראת.";
  @override
  String get koppelStapHomevolt =>
      "כדאי לבקש מהתמיכה של Tibber להפעיל את הממשק המקומי של ה-Homevolt. אחר כך מקלידים כאן את כתובת ה-IP ואת הסיסמה של דף האינטרנט של ה-Homevolt.";
  @override
  String get koppelWaaromInstallateur =>
      "למה דרך המתקין?";
  @override
  String get koppelWaaromZo =>
      "למה זה נחוץ?";
  @override
  String get koppelWaaromSma =>
      "ב-SMA ה-Modbus כבוי מהמפעל. אפשר להפעיל אותו רק עם כניסת מתקין, באותו תפריט שבו נמצאות הגדרות הרשת, ש-SMA מגינה עליהן גם בקוד Grid Guard. לכן המתקין עושה את זה. אחר כך האפליקציה קוראת בלי סיסמה.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec נמצא בהגדרות המתקדמות של ה-KOSTAL. הן לא פתוחות לבעלים: כניסה כמתקין דורשת את קוד השירות של המתקין. אחר כך האפליקציה קוראת בלי סיסמה.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP כבוי מהמפעל. מפעילים אותו ב-SolarEdge Go, האפליקציה למתקינים, בתפריט ההפעלה הראשונית של הממיר. לכן מבקשים את זה מהמתקין.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "כדאי לדעת: ממיר SolarEdge מאפשר רק חיבור Modbus אחד בכל פעם, ורק דרך כבל רשת. אם סוללה ביתית, מערכת ניהול אנרגיה, evcc או אפליקציה אחרת כבר משתמשת בחיבור, רק אחד מהשניים יכול להתחבר: האפליקציה או המערכת ההיא. האפליקציה תציג אז שאין גישה לממיר. במקרה כזה עדיף לחבר את המערכת ההיא (האפליקציה קוראת גם evcc ו-Home Assistant) או מונה נפרד, למשל P1 או Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "פורט 502 של Modbus TCP כבוי מהמפעל ב-WiNet-S, ו-Sungrow ממליצה להפעיל רק את מה שצריך. Sungrow לא מציינת אם הבעלים רשאים לעשות זאת בעצמם; המתקין יכול.";
  @override
  String get koppelWaaromGoodwe =>
      "מפעילים את Modbus TCP באפליקציית SEMS+. GoodWe לא מציינת אם זה אפשרי עם חשבון בעלים רגיל. אם זה לא מצליח, המתקין יכול לעשות את זה. האפליקציה רק קוראת.";
  @override
  String get koppelWaaromKebaP30 =>
      "מתג ה-DIP נמצא בתוך עמדת הטעינה. כדי להגיע אליו צריך לפתוח את המעטפת, ומאחוריה יש מתח רשת. זו עבודה לחשמלאי: אין לפתוח את עמדת הטעינה לבד.";
  @override
  String get koppelWaaromHomevolt =>
      "הממשק המקומי של ה-Homevolt כבוי מהמפעל. רק התמיכה של Tibber יכולה להפעיל אותו; קודם הם בודקים אם זה אפשרי בסוללה שלך. אחר כך קובעים לבד סיסמה לדף האינטרנט של ה-Homevolt.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox פותחת את הממשק המקומי של ה-poweropti רק עם שירות PRO בתשלום. בלי PRO האפליקציה לא יכולה לקרוא את ה-poweropti, גם לא עם מזהה המכשיר הנכון.";
  @override
  String get koppelWaaromHomeAssistant =>
      "האפליקציה רק קוראת. עם אסימון של משתמש נפרד בלי הרשאות ניהול, האפליקציה לא מקבלת יותר גישה ממה שצריך. כדי להפסיק, מוחקים את האסימון או את המשתמש ב-Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "מראה לאפליקציה כמה מוזרם עכשיו לרשת או נלקח ממנה.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "מראה לאפליקציה כמה הפאנלים מייצרים עכשיו.";
  @override
  String get koppelGroepBatterijUitleg =>
      "מראה לאפליקציה כמה הסוללה מלאה.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "מראה לאפליקציה אם הרכב נטען עכשיו.";
  @override
  String get koppelZoekMerk =>
      "חיפוש המותג שלך";
  @override
  String get koppelZoekGeen =>
      "לא נמצא מותג.";
  @override
  String get koppelZoekViaHub =>
      "המותג שלך לא ברשימה? אם יש לך evcc או Home Assistant, עדיף לחבר אותם: הם קוראים מותגים רבים אחרים.";
  @override
  String get koppelGHomeWizardVraag =>
      "יש לך מונה HomeWizard או Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "האפליקציה לא יכולה לקרוא מכשירי HomeWizard ישירות. כבר קוראים את ה-HomeWizard ב-Home Assistant או ב-evcc שלך? אז כדאי לחבר אותו: האפליקציה קוראת שם את המונה.";
  @override
  String get koppelGHomeWizardAndere =>
      "או לחבר קורא P1 אחר שהאפליקציה מכירה:";
  @override
  String get koppelKlaarToken =>
      "כדאי להכין: כתובת IP ואסימון.";
  @override
  String get koppelKlaarWachtwoord =>
      "כדאי להכין: כתובת IP וסיסמה.";
  @override
  String get koppelKlaarLogin =>
      "כדאי להכין: כתובת IP, שם משתמש וסיסמה.";
  @override
  String get koppelKlaarApparaatId =>
      "כדאי להכין: כתובת IP ומזהה המכשיר מהמדבקה.";
  @override
  String get koppelVraagModbusAan =>
      "כדאי לשאול את המתקין אם Modbus TCP פועל.";
  @override
  String get koppelSolarEdgeBezet =>
      "מערכת אחרת כבר משתמשת בחיבור ה-Modbus? ה-SolarEdge מאפשר רק חיבור אחד בכל פעם, ורק דרך כבל רשת.";
  @override
  String get koppelStapKostalKsem =>
      "בדף האינטרנט של ה-KOSTAL Smart Energy Meter יש להפעיל ב-Modbus את „TCP Slave” ולשמור את ההגדרות. אם זה לא מצליח, כדאי לשאול את המתקין. כאן מקלידים את כתובת ה-IP של ה-KSEM. האפליקציה רק קוראת. יש להשאיר את ההצפנה (TLS) של Modbus כבויה; האפליקציה קוראת דרך פורט 502.";
  @override
  String get koppelStapNeurio =>
      "יש להקליד את כתובת ה-IP של חיישן ה-Neurio או של ה-Generac PWRview; אפשר למצוא אותה בנתב. האפליקציה קוראת את החיישן ברשת הביתית, בלי חשבון.";
  @override
  String get koppelStapSolakon =>
      "ה-Solakon ONE צריך להיות מחובר לרשת הביתית, עם Modbus TCP מופעל. כאן מקלידים את כתובת ה-IP שלו; אפשר למצוא אותה בנתב. את רשת החשמל האפליקציה רואה רק אם מחובר מונה של Solakon. האפליקציה רק קוראת.";
  @override
  String get koppelStapSunEnergyXt =>
      "באפליקציית SunEnergyXT יש להפעיל את המצב המקומי של הסוללה. כאן מקלידים את כתובת ה-IP של הסוללה; אפשר למצוא אותה באפליקציית SunEnergyXT. האפליקציה רק מאזינה ולא שולחת דבר לסוללה. בדיקה יכולה להימשך עד 11 שניות. כל עוד המצב המקומי פעיל, אפליקציית SunEnergyXT לא יכולה לשלוט בסוללה ושינויי אסטרטגיה דרך הענן חסומים. כדי לבטל זאת יש לכבות שוב את המצב המקומי.";
  @override
  String get koppelLoginFout =>
      "המכשיר לא מקבל את הסיסמה או את האסימון. יש לבדוק אותם, להקליד שוב ולהקיש על בדיקה.";
  @override
  String get koppelFritzGeblokkeerd =>
      "ה-FRITZ!Box חוסם התחברות לזמן מה אחרי סיסמה שגויה. יש לחכות כמה דקות, לבדוק את הסיסמה ולהקיש על בדיקה.";
  @override
  String get koppelFritzStrooilicht =>
      "ה-FRITZ!Smart Energy 250 רואה אור מפוזר. יש לבדוק שהוא יושב ישר ויציב על היציאה האופטית של המונה.";
  @override
  String get koppelFritzGeenWaarden =>
      "ה-FRITZ!Smart Energy 250 לא מקבל כרגע ערכים מהמונה. האם הוא על היציאה האופטית של המונה? אפשר לנסות שוב בעוד דקה.";
  @override
  String get koppelSolakonMeter =>
      "מונה Solakon או צבת זרם מחוברים";
  @override
  String get koppelStekkerVraag =>
      "מה מחובר לשקע הזה? האפליקציה משתמשת בשקע רק לפאנלים במרפסת, אף פעם לא כחיבור שלך לרשת.";
  @override
  String get koppelStekkerBalkon =>
      "פאנלים במרפסת";
  @override
  String get koppelStekkerAnders =>
      "משהו אחר";
  @override
  String get koppelSunEnergyXtLokaal =>
      "כדאי לדעת: כל עוד המצב המקומי מופעל, אי אפשר עוד לשלוט בסוללה דרך אפליקציית SunEnergyXT. כשמכבים שוב את המצב המקומי, אפשר שוב, אבל אז האפליקציה הזו כבר לא יכולה לקרוא את הסוללה.";
  @override
  String get koppelStapMennekes =>
      "כדאי לבקש מהמתקין להפעיל בעמדת הטעינה את שרת ה-Modbus TCP למערכות ניהול אנרגיה. כאן מקלידים את כתובת ה-IP של עמדת הטעינה. עובד עם AMTRON 4You 500 ו-4Business 700. האפליקציה רק קוראת.";
  @override
  String get koppelWaaromMennekes =>
      "לפי המדריך המקוצר של MENNEKES, רק חשמלאי מוסמך רשאי להפעיל את שרת ה-Modbus TCP בעמדת הטעינה. לכן מבקשים זאת מהמתקין.";
  @override
  String get koppelStapSolarAssistant =>
      "ה-API המקומי של SolarAssistant צריך סיסמה מקומית: אפשר להגדיר אותה ב-„Configuration → Configure local access”. כאן מקלידים את כתובת ה-IP של ה-SolarAssistant, ולמטה מדביקים אסימון מה-SolarAssistant. האפליקציה רק קוראת.";
  @override
  String get koppelStapSunStrong =>
      "כאן מקלידים את כתובת ה-IP של ה-PVS5 או ה-PVS6; אפשר למצוא אותה בנתב. למטה מקלידים את המספר הסידורי של ה-PVS; הוא מופיע באפליקציית SunStrong Connect או על המדבקה. נדרשת קושחה 2025.06 ומעלה ב-PVS6, ו-2025.11 ומעלה ב-PVS5. האפליקציה רק קוראת.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong גוזרת את הסיסמה של ה-API המקומי של ה-PVS מהמספר הסידורי. האפליקציה מחשבת אותה בעצמה מהמספר הסידורי ואף פעם לא מציגה אותה. רק הסיסמה הזו נשמרת בטלפון הזה, באחסון המאובטח; המספר הסידורי לא.";
  @override
  String get koppelStapBosch =>
      "עובד עם K 40 RF (MX400) של Bosch, Buderus ו-IVT, קושחה 15.00.01 ומעלה. כאן מקלידים את כתובת ה-IP של השער; אפשר למצוא אותה בנתב. למטה מקלידים את Login ואת Pass מהמדבקה של השער. יש ללחוץ יחד שנייה אחת על הכפתורים WLAN ו-Wireless בשער (הנוריות מהבהבות בכחול) ולהקיש על בדיקה בתוך 5 דקות. האפליקציה רק קוראת.";
  @override
  String get koppelWaaromBosch =>
      "Bosch מבקשת פעם אחת את Login ואת Pass מהמדבקה ולחיצה על הכפתורים: כך מראים שיש גישה לשער. האפליקציה משתמשת בסיסמה מהמדבקה פעם אחת כדי לקבל אסימון, ולא שומרת אותה. רק האסימון נשאר בטלפון הזה, באחסון המאובטח.";
  @override
  String get koppelKlaarSerienummer =>
      "כדאי להכין: כתובת IP ואת המספר הסידורי של ה-PVS.";
  @override
  String get koppelKlaarLabel =>
      "כדאי להכין: כתובת IP ואת Login ו-Pass מהמדבקה של השער. צריך גם ללחוץ על שני כפתורים בשער.";
  @override
  String get koppelSerienummer =>
      "מספר סידורי";
  @override
  String get koppelLabelLogin =>
      "Login (מדבקה)";
  @override
  String get koppelLabelPass =>
      "Pass (מדבקה)";
  @override
  String get koppelDrukKnoppen =>
      "עכשיו ללחוץ יחד שנייה אחת על הכפתורים WLAN ו-Wireless בשער. האפליקציה מחכה.";
  @override
  String get koppelKnoppenTeLaat =>
      "הכפתורים לא נלחצו. אפשר להקיש שוב על בדיקה.";
  @override
  String get koppelCertAnders =>
      "המכשיר הזה מציג תעודה אחרת מאשר בפעם הראשונה. לכן האפליקציה לא מתחברת אליו. המכשיר הוחלף? אפשר לנתק אותו ולחבר אותו מחדש.";
  @override
  String get koppelGroepWarmtepomp =>
      "משאבת חום";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "מראה לאפליקציה כמה משאבת החום צורכת עכשיו וכמה חם הדוד.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "הצליח: משאבת החום צורכת עכשיו ${_ltr('$kw\u00A0kW')}.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "הצליח: המים בדוד חמים עכשיו ${_ltr('$graden\u00A0°C')}.";
  @override
  String get koppelGroepCloud =>
      "דרך האינטרנט, עם מפתח משלך";
  @override
  String get koppelGroepCloudUitleg =>
      "למותגים שהאפליקציה לא יכולה לקרוא ברשת ה-wifi שלך, או כשזה לא מצליח. את המפתח יוצרים בעצמך בחשבון שלך אצל המותג.";
  @override
  String get koppelWerktViaInternet =>
      "עובד דרך האינטרנט: האפליקציה קוראת את השרת של המותג, לא את המכשיר ברשת ה-wifi שלך.";
  @override
  String get koppelStapFoxEss =>
      "נכנסים ל-Fox ESS Cloud. במרכז האישי, בניהול ה-API, יוצרים מפתח API. למטה בוחרים את השרת שאליו נכנסים ומדביקים את המפתח. האפליקציה רק קוראת, לכל היותר פעם בדקה.";
  @override
  String get koppelStapSenec =>
      "נכנסים ל-developer.senec.com עם חשבון ה-SENEC הקיים. שם נרשמים למינוי על מוצר, וכך מקבלים מפתח מינוי. מדביקים אותו למטה. האפליקציה רק קוראת, לכל היותר פעם בדקה.";
  @override
  String get koppelStapVictronVrm =>
      "החיבור ל-GX ברשת ה-wifi לא מצליח, או שאינך בבית? אז יוצרים access token ב-VRM ומדביקים אותו למטה. האפליקציה רק קוראת, לכל היותר פעם בדקה.";
  @override
  String koppelWaaromCloud(String merk) =>
      "הנתונים עוברים מהשרת של ${_ltr(merk)} ישירות לטלפון הזה, עם המפתח שלך. אין באמצע שום שרת שלנו. המפתח נשאר רק בטלפון הזה, באחסון המאובטח שלו. רוצה להפסיק? מנתקים כאן, או מוחקים את המפתח בחשבון שלך אצל ${_ltr(merk)}.";
  @override
  String koppelKlaarCloud(String merk) =>
      "כדאי להכין: מפתח שיוצרים בעצמך בחשבון שלך אצל ${_ltr(merk)}.";
  @override
  String get koppelCloudSleutel =>
      "המפתח שלך";
  @override
  String get koppelKiesInstallatie =>
      "יש לך יותר ממתקן אחד ב-VRM. למטה בוחרים איזה מהם האפליקציה קוראת; הוא נבדק מיד.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "המפתח לא עובד (יותר). יוצרים מפתח חדש בחשבון שלך אצל ${_ltr(merk)}, מדביקים אותו כאן ומקישים על בדיקה.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "${_ltr(nieuw)} יחליף את ${_ltr(oud)}. האפליקציה קוראת מכשיר אחד מכל סוג.";
  @override
  String get koppelAdresKloptNiet =>
      "הכתובת הזו לא נכונה. היא נראית כמו ${_ltr('192.168.1.23')}.";
  @override
  String koppelCloudLeeg(String merk) =>
      "המפתח שלך עובד, אבל בחשבון שלך אצל ${_ltr(merk)} אין מערכת. יוצרים את המפתח בחשבון שהמתקן שלך שייך אליו.";
  @override
  String get koppelFoxServerNakijken =>
      "האם בחרת למעלה את השרת שאליו נכנסים?";
  @override
  String get koppelViaInternetKort =>
      "דרך האינטרנט";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "המפתח נמחק מהטלפון הזה. כדאי למחוק אותו גם בחשבון שלך אצל ${_ltr(merk)}.";
  @override
  String get koppelOntkoppelVraag =>
      "לנתק?";
  @override
  String get koppelOntkoppelUitleg =>
      "האפליקציה מפסיקה לקרוא ומוחקת את המפתח או הסיסמה מהטלפון הזה. אפשר לחבר שוב מאוחר יותר.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "האפליקציה מפסיקה לקרוא. אפשר לחבר שוב מאוחר יותר.";
  @override
  String get koppelToonSleutel =>
      "הצגת הטקסט";
  @override
  String get koppelVerbergSleutel =>
      "הסתרת הטקסט";
  @override
  String get koppelOpslaanVraag =>
      "הבדיקה הצליחה. לשמור את המכשיר הזה לפני שחוזרים?";
  @override
  String koppelGekoppeld(String label) =>
      "חובר: ${_ltr(label)}. האפליקציה מראה עכשיו את המדידות האמיתיות שלך.";
  @override
  String get koppelTestBezig =>
      "בודקים…";
  @override
  String get koppelNietOpIphone =>
      "המותג הזה עדיין לא עובד ב-iPhone. האפליקציה לא קוראת אותו כאן.";
  @override
  String get koppelIntroCloud =>
      "אפשר לחבר מונה, ממיר, סוללה, עמדת טעינה או משאבת חום. אז האפליקציה מראה כמה באמת מיוצר ונצרך עכשיו. האפליקציה רק קוראת: רוב המותגים ברשת ה-wifi שלך, כמה דרך האינטרנט עם מפתח משלך.";
  @override
  String get koppelProefUitlegCloud =>
      "חדש: האפליקציה רק קוראת, ברשת ה-wifi שלך או דרך האינטרנט עם מפתח משלך. דוח בדיקה עוזר לנו.";
  @override
  String get koppelSerienummerKort =>
      "יש להקליד את המספר הסידורי המלא של ה-PVS, כמו על התווית.";
  @override
  String get koppelGekoppeldKort =>
      "מחובר";
  @override
  String koppelGeluktWatt(String w) =>
      "הצליח: המונה מראה עכשיו ${_ltr('$w\u00A0W')}.";
  @override
  String koppelZoekAantal(int n) =>
      "מותגים שנמצאו: ${_ltr('$n')}";
  @override
  String get koppelCloudNietBereikbaar =>
      "השרת של המותג לא עונה כרגע. יש לך אינטרנט? כדאי לנסות שוב בעוד כמה דקות.";
  @override
  String get onlineApparaatCloud =>
      "המכשיר המקושר שלך, דרך השרת של המותג";
  @override
  String get onlineStuurtSleutel =>
      "נשלח: המפתח שלך למותג הזה. חזר: המדידות של המכשיר שלך.";
  @override
  String get eigenPrijsTitel =>
      "מחיר החשמל שלך";
  @override
  String get eigenPrijsNiet =>
      "עם חשבון Tibber שלך";
  @override
  String get eigenPrijsUitleg =>
      "יש לך חוזה דינמי עם Tibber? אז כדאי להתחבר עם חשבון Tibber שלך. האפליקציה תתכנן אז לפי המחיר שלך לכל רבע שעה, הכול כלול. זוהי גרסת בטא, רק בגרסאות בדיקה.";
  @override
  String get eigenPrijsWaarom =>
      "למה?";
  @override
  String get eigenPrijsWaaromTekst =>
      "המחירים עוברים מ-Tibber ישירות לטלפון הזה. אין שום שרת שלנו באמצע. פרטי ההתחברות שלך נשארים מוצפנים בטלפון הזה. רוצה להפסיק? אפשר להקיש כאן על ניתוק: האפליקציה תמחק אז את פרטי ההתחברות ואת המחירים שלך. אם מפעילים את הגיבוי המוצפן של מפתחות החיבור, פרטי ההתחברות נכנסים לגיבוי, מוצפנים בביטוי הסיסמה שלך. את ההרשאה מבטלים לגמרי בחשבון Tibber שלך.";
  @override
  String get eigenPrijsInloggen =>
      "התחברות ל-Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "אחרי ההתחברות מגיעים לדף של SunMoment. יש להעתיק את הכתובת של הדף הזה ולהדביק אותה כאן.";
  @override
  String get eigenPrijsPlakVeld =>
      "הכתובת אחרי ההתחברות";
  @override
  String get eigenPrijsKoppel =>
      "קישור";
  @override
  String get eigenPrijsGekoppeld =>
      "מקושר. האפליקציה מתכננת לפי המחיר שלך.";
  @override
  String get eigenPrijsBron =>
      "מקור: Tibber (החוזה שלך)";
  @override
  String get eigenPrijsOntkoppel =>
      "ניתוק";
  @override
  String get eigenPrijsOpnieuw =>
      "יש להתחבר שוב ל-Tibber כדי להמשיך להשתמש במחיר שלך.";
  @override
  String get eigenPrijsFout =>
      "הקישור לא הצליח. יש להתחבר שוב ולהדביק את הכתובת החדשה.";
  @override
  String get eigenPrijsKiesHuis =>
      "איזה בית?";
  @override
  String get eigenPrijsGeenHuis =>
      "אין אף בית בחשבון Tibber שלך.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "המחיר שלך מתחת לאפס ${isToday ? "היום" : "מחר"} מ-$van עד $tot: אז מקבלים כסף על החשמל שמשתמשים בו. מה שצריך לפעול בכל מקרה, כדאי להפעיל אז.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "המחיר שלך מתחת לאפס עכשיו, עד $tot: מקבלים כסף על החשמל שמשתמשים בו. מה שצריך לפעול בכל מקרה, כדאי להפעיל עכשיו.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "המחירים שלך ידועים עד $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "המחירים שלך להיום ידועים. של מחר מגיעים בדרך כלל במהלך אחר הצהריים.";
  @override
  String get eigenPrijsBekendMorgen =>
      "המחירים שלך להיום ולמחר ידועים.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "עדיין לא הגיעו מחירים מ-Tibber. האפליקציה תנסה שוב מאוחר יותר.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "המחיר שלך ב-Tibber הוא ב-$munt. האפליקציה עדיין לא תומכת במטבע הזה, ולכן היא מתכננת בלי המחיר שלך.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "המחיר שלך ב-Tibber הוא ב-$munt, אבל האפליקציה מחשבת כאן ב-$hier. לכן היא מתכננת בלי המחיר שלך.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "זו לא הכתובת שאחרי ההתחברות. יש להעתיק את כתובת הדף של SunMoment ולהדביק אותה כאן.";
  @override
  String get eigenPrijsGeweigerd =>
      "לא ניתנה הרשאה ל-Tibber. שום דבר לא חובר.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "אין כרגע חיבור ל-Tibber. כדאי לנסות שוב בעוד רגע עם אותה כתובת.";
  @override
  String get eigenPrijsPlakken =>
      "הדבקה";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "לנתק?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "האפליקציה תמחק את פרטי ההתחברות ל-Tibber ואת המחירים שלך מהטלפון הזה. אחר כך היא תתכנן שוב בלי המחיר שלך.";
  @override
  String thuisPrijsNiet(String bron) =>
      "עם המחירים מ-$bron";
  @override
  String thuisPrijsBron(String bron) =>
      "מקור: $bron (אצלך בבית)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "תכנון עם המחירים מ-$bron";
  @override
  String get thuisPrijsVoor =>
      "האפליקציה מתכננת אז עם המחירים האלה, ולא עם המחירים לפי שעה שהיא מביאה בעצמה.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "האפליקציה קוראת את מחירי החשמל שלך ברשת ה-wifi שלך, ישירות מ-$bron. הם נשארים בטלפון הזה. האפליקציה לוקחת את המחיר כמו ש-$bron נותן אותו. המסים והתוספת לא כלולים? אז גם הסכומים באפליקציה הם בלעדיהם.";
  @override
  String thuisPrijsLezen(String bron) =>
      "האפליקציה מבקשת את המחירים מ-$bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "אין מחירים ב-$bron. צריך להגדיר שם קודם את מחיר החשמל שלך.";
  @override
  String thuisPrijsVast(String bron) =>
      "ב-$bron המחיר זהה כל היום. מבחינת המחיר לא משנה מתי מפעילים משהו.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "צריך סיסמה ל-$bron. לכן האפליקציה לא יכולה לקרוא את המחירים.";
  @override
  String thuisPrijsBereik(String bron) =>
      "אין כרגע חיבור ל-$bron. האפליקציה יכולה לקרוא את המחירים רק בבית, ברשת ה-wifi שלך.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "האפליקציה לא מצליחה לקרוא את התשובה מ-$bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "המחירים ב-$bron הם ב-$munt. האפליקציה לא יכולה לתכנן עם המטבע הזה.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "המחירים ב-$bron הם ב-$munt, אבל האפליקציה מחשבת כאן ב-$hier. כדאי לבדוק שהמטבע ב-$bron נכון.";
  @override
  String get thuisPrijsDagNiet =>
      "המחירים ליום הזה עוד לא בטלפון הזה.";
  @override
  String get thuisPrijsOpen =>
      "צריך לפתוח את האפליקציה בבית, ברשת ה-wifi שלך. אז היא מביאה אותם.";
  @override
  String get onlineEigenPrijs =>
      "מחיר החשמל שלך, ב-Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "נשלח: פרטי ההתחברות שלך ל-Tibber. חזר: המחירים שלך.";
  @override
  String get onlineViaInternet =>
      "מכשיר שקישרת דרך האינטרנט עם מפתח משלך כן מופיע ברשימה הזו.";
  @override
  String get koppelGroepLaadpaal =>
      "עמדת טעינה";
  @override
  String koppelGeluktLaden(String kw) =>
      "הצליח: עמדת הטעינה טוענת עכשיו ב-${_ltr('$kw\u00A0kW')}.";
  @override
  String get koppelSleutel =>
      "אסימון";
  @override
  String get koppelSleutelHulp =>
      "נשאר רק בטלפון הזה, באחסון המאובטח שלו.";
  @override
  String get koppelApparaatId =>
      "מזהה מכשיר";
  @override
  String get koppelWachtwoord =>
      "סיסמה";
  @override
  String get koppelWachtwoordAlsAan =>
      "סיסמה (רק אם היא פעילה)";
  @override
  String get koppelGebruiker =>
      "שם משתמש";
  @override
  String get koppelMeetwaarde =>
      "ערך";
  @override
  String get koppelMeetwaardeHulp =>
      "ריק עבור שקע חכם. עבור קורא מונה, לדוגמה SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "יש למלא קודם את המפתח או הסיסמה.";
  @override
  String koppelGeluktAf(String kw) =>
      "הצליח: המונה אומר שעכשיו נלקחים ${_ltr('$kw\u00A0kW')} מהרשת.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "הצליח: הממיר אומר שהפאנלים נותנים עכשיו ${_ltr('$kw\u00A0kW')}.";
  @override
  String get koppelGelukt =>
      "הצליח: המכשיר עונה.";
  @override
  String get koppelStapHomeWizard =>
      "יש להפעיל את ה-API המקומי של מונה ה-P1 באפליקציית HomeWizard.";
  @override
  String get koppelStapFronius =>
      "יש לך Fronius GEN24? יש לפתוח את דף האינטרנט של הממיר, לעבור אל תקשורת ← Solar API ולהפעיל. אם זה לא עובד, כדאי לשאול את המתקין.";
  @override
  String get koppelApiUit =>
      "ה-API המקומי עדיין כבוי.";
  @override
  String get koppelNietBereikbaar =>
      "אין גישה למכשיר. הטלפון מחובר ל-wifi בבית?";
  @override
  String get koppelToestemming =>
      "האם האפליקציה יכולה להשתמש ברשת הביתית? יש להפעיל רשת מקומית בהגדרות ← SunMoment.";
  @override
  String get koppelOnbekend =>
      "המכשיר נותן תשובה שהאפליקציה לא מכירה. המותג שבחרת נכון? אז אפשר לשלוח לנו את דוח הבדיקה שלמטה.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'המכשיר הזה מבקש סיסמה. האפליקציה לא מתחברת עם סיסמה, ולכן לא יכולה לקרוא אותו כרגע.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'המכשיר הזה מבקש סיסמה או אסימון. יש למלא אותם למטה ולהקיש שוב על בדיקה.';
  @override
  String get amKoppelBezet =>
      'המכשיר עונה, אבל אפליקציות אחרות קוראות אותו כרגע. אפשר לנסות שוב בעוד דקה.';
  @override
  String get amKoppelMeterPin =>
      'ה-WattWächter עדיין לא מקבל נתוני הספק מהמונה. האם הוא על היציאה האופטית של המונה? אם עדיין אין כלום, יש קודם לבטל את נעילת קוד ה-PIN של המונה.';
  @override
  String get amKoppelEsphomeNamen =>
      'לקורא ה-ESPHome אין חיישנים בשמות „Power Consumed” ו-„Power Produced”. האפליקציה קוראת רק את השמות האלה, כמו שהם ב-SlimmeLezer.';
  @override
  String get amKoppelLocalNaam =>
      'לא מצליח עם השם? אז יש להקליד את כתובת ה-IP; אפשר למצוא אותה בנתב.';
  @override
  String get amKoppelShellyGeenEm =>
      'ב-Shelly הזה אין מונה אנרגיה שהאפליקציה קוראת. האפליקציה קוראת Shelly EM, 3EM, Pro 3EM, Pro EM או EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'המכשיר עונה, אבל כרגע לא מקבל נתונים מהמונה. האם הוא מחובר כראוי ליציאה של המונה? אפשר לנסות שוב בעוד דקה.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant עונה, אבל לוח האנרגיה עדיין לא מכיר רשת, פאנלים או סוללה. יש להגדיר אותם שם ולהקיש שוב על בדיקה.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'האפליקציה לא מוצאת את הערך הזה במכשיר ה-Tasmota. הוא כן נותן: $paden. יש להקליד אחד מהם בשדה ערך.';
  @override
  String get koppelGeenThuisAdres =>
      "זו לא כתובת ב-wifi שלך. האפליקציה לא שולחת לשם דבר.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "מכשירי חשמל דרך Home Connect (בטא)";
  @override
  String get hcUitleg =>
      "ל-Bosch, Siemens, Neff, Gaggenau ו-Constructa. האפליקציה רואה מתי מכונת הכביסה, המייבש או מדיח הכלים מסיימים.";
  @override
  String get hcWaarom =>
      "ההתחברות נעשית בדף של Home Connect עצמו, בדפדפן. האפליקציה אף פעם לא רואה את הסיסמה. המפתח נשאר בטלפון הזה. רק אם מפעילים את הגיבוי המוצפן של מפתחות המכשירים, הוא נכנס לגיבוי, מוצפן בביטוי הסיסמה שלך. האפליקציה מפעילה משהו רק אחרי הקשה.";
  @override
  String get hcKoppel =>
      "חיבור Home Connect";
  @override
  String get hcCodeUitleg =>
      "יש להתחבר בדף של Home Connect. מבקשים קוד? אז יש להקליד את הקוד הזה:";
  @override
  String get hcOpenPagina =>
      "פתיחת הדף";
  @override
  String get hcKopieerCode =>
      "העתקת הקוד";
  @override
  String get hcWachten =>
      "ממתינים להתחברות…";
  @override
  String get hcVerlopen =>
      "תוקף הקוד פג. אפשר לנסות שוב.";
  @override
  String get hcGeweigerd =>
      "לא ניתנה הסכמה. שום דבר לא חובר.";
  @override
  String get hcGekoppeld =>
      "מחובר ל-Home Connect.";
  @override
  String get hcGeenMachines =>
      "Home Connect לא מציג מכונת כביסה, מייבש או מדיח כלים.";
  @override
  String get hcKiesMachine =>
      "איזו מכונה זו?";
  @override
  String get hcNietGekozen =>
      "עוד לא נבחר. יש להקיש כדי לבחור.";
  @override
  String get hcOntkoppelVraag =>
      "המפתח של Home Connect יימחק מהטלפון הזה. המכונות לא ירגישו בכלום. ההרשאה שניתנה נשארת בתוקף ב-Home Connect עד שמבטלים אותה שם.";
  @override
  String hcKlaarOm(String tijd) =>
      "מסתיים ב-$tijd (לפי המכונה)";
  @override
  String hcStartOm(String tijd) =>
      "מתחיל ב-$tijd (לפי המכונה)";
  @override
  String hcNaAdvies(String duur) =>
      "זה $duur מאוחר יותר מההמלצה.";
  @override
  String hcVoorAdvies(String duur) =>
      "זה $duur מוקדם יותר מההמלצה.";
  @override
  String get hcZoalsAdvies =>
      "בדיוק לפי ההמלצה.";
  @override
  String get hcGeenEindtijd =>
      "למכונה עוד אין שעת סיום.";
  @override
  String hcZetEindtijd(String tijd) =>
      "לכוון את שעת הסיום ל-$tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "לכוון את שעת ההתחלה ל-$tijd";
  @override
  String get hcBevestigTitel =>
      "להגדיר את המכונה?";
  @override
  String hcBevestigEind(String tijd) =>
      "המכונה תתחיל את התוכנית שנבחרה מאוחר יותר ותסיים ב-$tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "מדיח הכלים יתחיל את התוכנית שנבחרה ב-$tijd.";
  @override
  String get hcInstellen =>
      "כיוון";
  @override
  String get hcNietVerbonden =>
      "המכונה לא מחוברת עכשיו ל-Home Connect.";
  @override
  String get hcBedieningUit =>
      "יש להפעיל במכונה שליטה מרחוק.";
  @override
  String get hcStartUit =>
      "יש להפעיל במכונה הפעלה מרחוק. היא נשארת פעילה כ-24\u00A0שעות.";
  @override
  String get hcLokaalBezig =>
      "מישהו משתמש עכשיו בכפתורי המכונה. אפשר לנסות שוב בעוד רגע.";
  @override
  String get hcNietKlaar =>
      "המכונה לא מוכנה להתחיל. יש להדליק אותה ולסגור את הדלת.";
  @override
  String get hcGeenProgramma =>
      "קודם יש לבחור תוכנית במכונה.";
  @override
  String get hcGelukt =>
      "בוצע. המכונה הוגדרה.";
  @override
  String hcFout(String tekst) =>
      "Home Connect מדווח: $tekst";
  @override
  String get hcNietBereikbaar =>
      "אין עכשיו גישה ל-Home Connect. אפשר לנסות שוב מאוחר יותר.";
  @override
  String get hcOpnieuwKoppelen =>
      "החיבור כבר לא עובד. יש לחבר את Home Connect מחדש.";
  @override
  String get hcVernieuw =>
      "קריאה מחדש";
  @override
  String get hcStaatWacht =>
      "המכונה שלך ממתינה עכשיו לשעת ההתחלה.";
  @override
  String get hcStaatDraait =>
      "המכונה שלך פועלת עכשיו.";
  @override
  String get hcGeenStarttijd =>
      "המכונה שלך עדיין לא מדווחת על שעת התחלה. כדאי לבדוק במכונה אם השעה הוגדרה.";
  @override
  String get hcNietInAccount =>
      "המכונה הזו כבר לא נמצאת בחשבון Home Connect שלך.";
  @override
  String hcVoegEerstToe(String machines) =>
      "ב-Home Connect: $machines. כדאי להוסיף אותם קודם למכשירים שלך באפליקציה.";
  @override
  String get hcOpslagSlot =>
      "אי אפשר לקרוא עכשיו את האחסון המאובטח של הטלפון. כדאי לבטל את נעילת הטלפון ולנסות שוב.";
  @override
  String get hcOntkoppelTitel =>
      "לנתק?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: מכונת הכביסה, המייבש או מדיח הכלים (רק בגרסת בדיקה)";
  @override
  String get onlineStuurtHomeConnect =>
      "נשלח: המפתח של Home Connect, והשעה כשמכוונים אותה.";
  @override
  String liveOver(String kw) =>
      "עכשיו יש ${_ltr('$kw\u00A0kW')} עודף: זמן טוב להפעיל משהו.";
  @override
  String liveVanNet(String kw) =>
      "עכשיו נלקחים ${_ltr('$kw\u00A0kW')} מהרשת.";
  @override
  String livePanelen(String kw) =>
      "הפאנלים שלך נותנים עכשיו ${_ltr('$kw\u00A0kW')}.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "הרכב נטען עכשיו ב-${_ltr('$kw\u00A0kW')}.";
  @override
  String liveAutosLaden(String kw) =>
      "הרכבים נטענים עכשיו יחד ב-${_ltr('$kw\u00A0kW')}.";
  @override
  String get liveAutoDuurUur =>
      "הטעינה הזו מגיעה עכשיו מהרשת, בשעה יקרה.";
  @override
  String get liveWachtAlsHetKan =>
      "הפאנלים מפיקים כרגע הרבה פחות מהצפוי. כדאי לחכות אם אפשר.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "נמדד עכשיו: ${_ltr('$kw\u00A0kW')}.";
  @override
  String liveBatterij(int pct) =>
      "הסוללה שלך מלאה ב-${percent(pct)}.";
  @override
  String get liveBatterijVol =>
      "הסוללה מלאה: מה שמפעילים עכשיו מגיע מהשמש.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "גרפים";
  @override
  String get grafiekStroom =>
      "חשמל";
  @override
  String get grafiekGisteren =>
      "אתמול";
  @override
  String get grafiekZon =>
      "שמש, נמדדה";
  @override
  String get grafiekZonVerwacht =>
      "שמש, צפויה";
  @override
  String get grafiekVanNet =>
      "מהרשת";
  @override
  String get grafiekNaarNet =>
      "לרשת";
  @override
  String get grafiekHuis =>
      "בית";
  @override
  String get grafiekHuisUitleg =>
      "הצריכה בבית מחושבת: רשת ועוד שמש ועוד סוללה.";
  @override
  String get grafiekBesteUren =>
      "השעות הטובות ביותר";
  @override
  String get grafiekPrijzen =>
      "מחירי חשמל";
  @override
  String get grafiekPrijsZonderBedrag =>
      "גבוה יותר הוא יקר יותר. סכומים מופיעים אחרי שממלאים מחיר משלך לכל קוט״ש.";
  @override
  String get grafiekPrijsOnderNul =>
      "מתחת לקו המחיר נמוך מאפס.";
  @override
  String get grafiekBatterij =>
      "סוללה";
  @override
  String get grafiekApparaten =>
      "מכשירים";
  @override
  String get grafiekAuto =>
      "טעינת הרכב";
  @override
  String get grafiekWarmtepomp =>
      "משאבת חום";
  @override
  String get grafiekPerDag =>
      "לפי יום";
  @override
  String get grafiek7Dagen =>
      "7 ימים";
  @override
  String get grafiek30Dagen =>
      "30 ימים";
  @override
  String get grafiekAlleenOpen =>
      "נמדד כשהאפליקציה הייתה פתוחה.";
  @override
  String get grafiekGeenMeting =>
      "גרפים של מדידות מופיעים אחרי חיבור מונה, ממיר או סוללה.";
  @override
  String get grafiekNogNiets =>
      "אין עדיין מה להציג.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "שמש: הכי גבוה $kw ב-$tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "מהרשת $vanNet, לרשת $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "סוללה עכשיו $nu, הכי נמוך $laag, הכי גבוה $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: הכי גבוה $kw, היום $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "שמש $zon, מהרשת $vanNet, לרשת $naarNet.";
  @override
  String get grafiekNu =>
      "עכשיו";
  @override
  String get grafiekGoedkoopsteUur =>
      "השעה הזולה ביותר";
  @override
  String get grafiekDeelsGemeten =>
      "נמדד בחלקו";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct בשימוש עצמי";
  @override
  String get grafiekGemiddeldPerDag =>
      "ממוצע ליום";
  @override
  String get grafiekGemiddeld =>
      "ממוצע";
  @override
  String get grafiekSamenVandaag =>
      "סך הכול היום";
  @override
  String get grafiekTotNu =>
      "עד עכשיו";
  @override
  String get grafiekNietGemeten =>
      "לא נמדד";
  @override
  String get grafiekToonTabel =>
      "הצגה כטבלה";
  @override
  String get grafiekVerbergTabel =>
      "הסתרת הטבלה";
  @override
  String get grafiekKTijd =>
      "שעה";
  @override
  String get grafiekKDag =>
      "יום";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "נמדד על ידי $bron ב-$tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "כל עוד יש לך מונה נטו, השעה לא חוסכת כסף."
        : "כל עוד יש לך מונה נטו, צריכה עצמית שווה רק את עלויות הייצוא: ${approx(kosten)} לקוט״ש.";
    if (later == null || vanaf == null) return nu;
    return "$nu החל מ-$vanaf, צריכה עצמית שווה ${approx(later)} לקוט״ש יותר מייצוא לרשת.";
  }
  @override
  String opDag(int weekday) => const ['ביום שני', 'ביום שלישי', 'ביום רביעי', 'ביום חמישי', 'ביום שישי', 'בשבת', 'ביום ראשון'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "הטלפון שלך חוסם התראות של SunMoment.";
  @override
  String get betalingNogVerwerkt => "התשלום שלך עדיין בטיפול. זה יכול לקחת קצת זמן.";
  @override
  String get betalingNogVerwerktVervolg =>
      "אין צורך לשלם שוב. מאוחר יותר, אפשר להקיש על „$opnieuwKijken”.";
  @override
  String get opnieuwKijken => "לבדוק שוב";
  @override
  String get winkelBezig => "מעבד, רגע אחד…";
  @override
  String get terugbetaaldTekst => "הגרסה המלאה כבויה: החנות כבר לא מציגה את הרכישה. זה קורה אחרי החזר כספי, או כשהחנות מחוברת לחשבון אחר.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "היום השעה כבר לא משנה.";
  @override
  String prijsMorgenGoedkoop(String venster) => "זול מחר: ${_ltr(venster)}.";
  @override
  String get geenWeerbericht => "אין תחזית";
  @override
  String get geenWeerberichtTekst => "כשזה יעבוד שוב, אפשר יהיה לראות את הרגע שלך.";
  @override
  String get meldTochThuistijd => "להתריע בכל זאת, לפי השעה בבית";
  @override
  String meldingenTijdThuis(String plaats) => "ההתראות מגיעות לפי שעון $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "ממחר הסוללה שלך בקושי תספיק. עדיף לכבס היום." : "ממחר הסוללה שלך בקושי תספיק.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "החל ממחר: $woord עד ${weekdagLang(weekday)}.";
  @override
  String get zonKomtNietOp => "השמש לא זורחת כאן בימים אלה.";
  @override
  String get gebruikGoedkopeUren => "כדאי להשתמש בשעות הזולות.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "כדאי לחכות למחר." : "כדאי לחכות ל${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "זה חייב להיות היום? ${_ltr(venster)}." : "זה חייב להיות מחר? ${_ltr(venster)}.";
  @override
  String proefEenRegel(int dagen) =>
      "${_yamim(dagen)} חינם, ואחר כך תשלום חד־פעמי אם רוצים.";
  @override
  String get kiesEerstPlaats => "קודם לבחור עיר.";
  @override
  String get kiesPlaatsUitLijst => "יש להקיש על העיר שלך ברשימה.";
  @override
  String get zonVoorbijVandaag => "השמש של היום נגמרה.";
  @override
  String get zonnigsteUrenVoorbij => "השעות השטופות שמש של היום עברו.";
  @override
  String nogGratis(int days) => _plural(days, one: 'עוד יום אחד חינם', other: 'עוד ${_yamim(days)} חינם');
  @override
  String get weerKort => "מזג אוויר: שירות מזג האוויר הגרמני (\u2066DWD\u2069)";
  @override
  String get prijsRedenMinstDuur => "הזמן הזול ביותר שמתאים.";
  @override
  String get jaMeldHetMe => "כן, לעדכן אותי";
  @override
  String get eenPrijsAnders =>
      "חוזה אחר? אפשר לשנות כאן.";
  @override
  String get alElders => "כבר משתמשים ב-SunMoment במקום אחר?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "הכי פחות יקר";
  @override
  String landVraagTarief(String naam, String uren) =>
      "יש לך את התעריף הזה: $naam? זול: ${_ltr(uren)}.";
  @override
  String get landVraagDureUren =>
      "האם החשמל אצלך יקר יותר בשעות קבועות?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "מחר פחות שמש.";
  @override
  String get rekenhulpTitel => "כמה שווה החשמל שלך?";
  @override
  String get rekenhulpUitleg => "יש להזין כמה עולה קוט״ש מהרשת ומה מקבלים על קוט״ש שמוחזר לרשת. כך רואים כמה שווה קוט״ש מהגג שלך.";
  @override
  String get zelfGebruikGeenWinst => "בתעריף שלך, צריכה עצמית לא חוסכת כסף. השעה לא משנה.";
  @override
  String get zonVerkochtPrijsTelt =>
      "כאן החשמל הסולארי שלך שווה יותר כשמזרימים אותו לרשת. לכן המכשירים מתוכננים לשעות הזולות ביותר, לא לשעות השמש.";
  @override
  String get boilerOpPrijs =>
      "דוד: כדאי לחמם אותו בשעות הזולות ביותר, לא בשעות השמש. החשמל הסולארי שלך שווה יותר כשמזרימים אותו לרשת.";
  @override
  String get zonGelijkPrijsTelt =>
      "כאן החשמל הסולארי שלך שווה לפחות אותו דבר כשמזרימים אותו לרשת. לכן המכשירים מתוכננים לשעות הזולות ביותר, לא לשעות השמש.";
  @override
  String get boilerOpPrijsGelijk =>
      "דוד: כדאי לחמם אותו בשעות הזולות ביותר, לא בשעות השמש. החשמל הסולארי שלך שווה לפחות אותו דבר כשמזרימים אותו לרשת.";
  @override
  String get zonAllesVerkocht =>
      "כל החשמל הסולארי שלך נמכר. מה שצורכים בבית מגיע מהרשת. השעה לא משנה לחשבון.";
  @override
  String zonNettoLiever({String? rond}) =>
      "כאן חשמל שמזרימים לרשת שווה יותר ממה שעולה חשמל מהרשת. עדיף להפעיל את המכשירים כשהשמש לא על הפאנלים, למשל אחרי השקיעה${rond == null ? '' : ' (בסביבות $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'עדיף אחרי השקיעה';
  @override
  String autoMorgenZon(String kwh) =>
      "מחר הגג ייתן לרכב בערך ${_ltr('$kwh\u00A0kWh')}. הלילה כדאי לטעון רק את מה שצריך מחר בבוקר.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "אופניים חשמליים", 'laptop' => "מחשב נייד", 'phone' => "טלפון או סוללה ניידת", 'tools' => "סוללות של כלי עבודה", 'mower' => "רובוט כיסוח", _ => id };
  @override
  String get kleineApparatenVraag => "מה נוח לטעון בחשמל סולארי?";
  @override
  String get kleineApparatenUitleg => "מסך היום יראה מתי הפאנלים נותנים מספיק לזה. ההספק של כל מטען הוא הערכה.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('${_ltr('$lo\u2060–\u2060$hi')} וואט');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "מ-${_ltr(van)} עד ${_ltr(tot)} הפאנלים נותנים מספיק עבור: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "ערכת מרפסת";
  @override
  String get salderenKlopt => "נכון";
  @override
  String get salderenAnders => "אצלי זה שונה";
  @override
  String get salderenToch => "רוצים בכל זאת להפעיל על השמש שלך?";
  @override
  String get salderenDagzinAan => "להציג את הרגע הטוב ביותר";
  @override
  String get huisgenootVraag => "לא גרים לבד? אפשר לקשר את מי שגר איתך: כך כולם רואים מה כבר פועל.";
  @override
  String get autoThuisVraag => "מתי הרכב בבית במהלך היום?";
  @override
  String get autoAlleenWeekend => "רק בסוף השבוע";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "מעט שמש היום. כדאי לחכות ל$dag." : "מעט שמש מחר. כדאי לחכות ל$dag.";
  @override
  String batterijNietGerekend(String waar) => "החישוב נעשה בלי סוללה ביתית. יש לך כזו? אפשר להוסיף אותה ב$waar.";
  @override
  String salderenZin(String plaats) =>
      "ב$plaats יש בדרך כלל מונה נטו: מה שמוחזר לרשת מקוזז ממה שנצרך. השעה משנה אז מעט בחשבון.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'מתי לשלוח לך את זה?';
  @override
  String get wanneerOchtend => 'בבוקר';
  @override
  String get wanneerAvond => 'בערב שלפני';
  @override
  String get wanneerMoment => 'כשמגיע הזמן';
  @override
  String get wanneerAllebei => 'בבוקר ובערב שלפני';
  @override
  String get wanneerMomentUitleg => 'ההתראה מגיעה כשצריך להפעיל את המכשיר.';
  @override
  String get kanaalDag => 'התראת היום';
  @override
  String get kanaalDagUitleg => 'הרגע הטוב ביותר למכשירים שלך';
  @override
  String get stilVraag => 'האפליקציה שתקה זמן מה כי לא הסתכלת. לא היית בבית?';
  @override
  String get stilTerug => 'כן, חזרתי';
  @override
  String get stilGeen => 'עדיף בלי התראות';
  @override
  String get ietsAnders => 'משהו אחר?';
  @override
  String get balkonsetTelt => 'גם ערכת מרפסת נחשבת.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'מעט שמש היום. זול: ${_ltr(venster)}.' : 'מעט שמש מחר. זול: ${_ltr(venster)}.';
  @override
  String get proefVoorbijGrijs => 'תקופת הניסיון הסתיימה. היום לא מפספסים כלום: יש מעט שמש.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'שמש ${_ltr(window)}.';
  @override
  String redenWisselend(String window) => 'שמשי חלקית: ${_ltr(window)}.';
  @override
  String meldingLaterStart(String tijd) =>
      'מכוונים מאוחר יותר? לבחור את ההגדרה שבה ההתחלה תהיה בסביבות $tijd.';
  @override
  String laatRondStarten(String tijd) => 'שהתוכנית תתחיל בסביבות $tijd';
  @override
  String get timerWeetNietUitleg =>
      'לא יודעים איזה טיימר יש למכונה? האפליקציה תגיד באיזו שעה להפעיל אותה.';
  @override
  String regelTimerAanname(String uren) =>
      'האפליקציה מניחה טיימר שמגיע עד $uren קדימה.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'עוד';
  @override
  String get grpPlaatsPanelen => 'מקום ופאנלים';
  @override
  String get grpMeldingenThuis => 'התראות ובית';
  @override
  String get tipsTitel => 'טיפים';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'כאן משלמים לך על החשמל הסולארי יותר ממה שעולה חשמל מהרשת. לכן צריכה עצמית לא מכניסה כסף. משום כך האפליקציה לא מציגה סכום.';
  @override
  String get maandBlokken =>
      'כאן המחיר שלך תלוי בכמות החשמל שמשתמשים בה בחודש, לא בשעה.';
  @override
  String get gratisTot24Kwh =>
      'בשעות אלה לכל היותר ${_ltr('24\u00A0kWh')} ביום הם בחינם. מעבר לזה משלמים את התעריף הזול ביותר של השעות האחרות. כדאי לבדוק בחוזה.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "עד $jaar עדיין יש לך מונה נטו. עד אז השעה משנה מעט בחשבון. אחר כך: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "עד $jaar עדיין יש לך מונה נטו. בשדה „$tariefTerugKort” כדאי לכתוב כמה ספק החשמל משלם על כל קוט״ש שמייצאים לרשת. זה נחשב החל מ-$jaar. לא ידוע? אפשר להשאיר את השדה ריק.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} נצרכו";
  @override
  String extraTijdstipKwh(String kwh) =>
      "מתוכם $kwh תוספת בזכות השעה";
  @override
  String waaromGebruikt(String kwh) =>
      "ההפעלה הזו צורכת $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "אם מפעילים עכשיו, הוא יעבוד כולו על השמש."
      : pct >= 50
          ? "אם מפעילים עכשיו, הוא יעבוד ברובו על השמש."
          : "אם מפעילים עכשיו, הוא יעבוד בחלקו על השמש.";
  @override
  String get faqTitel =>
      "שאלות נפוצות";
  @override
  String get faqNietErbij =>
      "השאלה שלך לא כאן? אפשר לשלוח לנו הודעה.";
  @override
  String get faqAlleenEngels =>
      "התשובות האלה זמינות כרגע באנגלית.";
  @override
  String get aannameThuis =>
      "האפליקציה מניחה שיש מישהו בבית במשך היום.";
  @override
  String kloptNietPad(String a, String b) =>
      "לא נכון? אפשר לשנות ב$a ← $b.";
  @override
  String get perWeekAanname =>
      "אלה מספרים מקובלים; לא הזנת אותם בעצמך. לא נכון? מקישים על „$voorstelAanpassen”.";
  @override
  String get perWeekUitleg =>
      "לפי המספרים האלה האפליקציה בוחרת לכל מכשיר את הימים הכי שמשיים בשבוע. התוכנית של היום לא משתנה. קו (–) פירושו: עדיין אין מספר, ולכן אין הצעה שבועית למכשיר הזה.";
  @override
  String get tijdAanpassen =>
      "שינוי השעה";
  @override
  String get anderMoment =>
      "הופעל בשעה אחרת";
  @override
  String get anderMomentUitleg =>
      "בוחרים את השעה. האפליקציה סופרת את השמש של אותו רגע.";
  @override
  String dagMeesteZon(String venster) =>
      "הכי הרבה שמש בסביבות ${_ltr(venster)}.";
  @override
  String get dagPlanKomt =>
      "התוכנית עם השעות מגיעה יום קודם, תחת „$morgen”.";
  @override
  String get zonKaartWaarom =>
      "בלי פאנלים השמש לא משנה דבר בחשבון. האפליקציה לא יודעת אם ירד גשם.";
  @override
  String get plaatsGeenPostcode =>
      "אי אפשר לחפש לפי מיקוד. כותבים את שם היישוב, או שם של יישוב גדול יותר בסביבה.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: על גג שטוח, בהטיה על מסגרת. $dakPlatLiggend: הפאנלים באמת שוכבים שטוח.";
  @override
  String widgetStart(String tijd) =>
      "התחלה $tijd";
  @override
  String get eenHuisgenoot =>
      "מישהו מהבית";
  @override
  String get terugOpDieTelefoon =>
      "אפשר לבטל רק בטלפון ההוא.";
  @override
  String get zelfInvullen =>
      "לא, אמלא בעצמי";
  @override
  String get proefAppleVraagt =>
      "אחר כך Apple מבקשת לאשר רכישה בחינם. לא משלמים דבר.";
  @override
  String proefStartIosLater(int dagen) =>
      "ב-iPhone וב-iPad מתחילים את תקופת הניסיון באופן ידני, בכפתור „${proefStartKnop(dagen)}” תחת $instellingen ← $volledigTitel. אף פעם לא מתבצע חיוב אוטומטי.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "אפשר לכתוב לנו דרך $instellingen ← $grpHulp ← $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "לצפייה בגרסה המלאה";
  @override
  String get typJePlaats =>
      "הקלדת שם העיר";
  @override
  String get geenGpsRegel =>
      "האפליקציה לא מבקשת את המיקום שלך. פשוט כותבים את שם העיר.";
  @override
  String get huisgenootStart =>
      "מישהו מבני הבית כבר משתמש ב-SunMoment? סריקת הקוד או הדבקה שלו";
  @override
  String get huisgenootStartGeen =>
      "הקישור בוצע. ההגדרות של בני הבית עדיין לא הגיעו. אפשר לענות כאן על השאלות.";
  @override
  String get huisgenootStartOffline =>
      "אין אינטרנט. אפשר לנסות שוב מאוחר יותר, או לענות על השאלות כאן.";
  @override
  String herinnerMeOm(String tijd) =>
      "להזכיר לי ב-$tijd";
  @override
  String herinneringGezet(String tijd) =>
      "תתקבל התראה ב-$tijd.";
  @override
  String get gewoneDagLabel =>
      "אין תחזית מזג אוויר: זהו יום רגיל בעונה הזו.";
  @override
  String get verwachtingTeOud =>
      "התחזית האחרונה שלך ישנה משלושה ימים, ולכן היא כבר לא בשימוש.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "טיימר ${_pre('ל', uren)} · סיום בסביבות $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "טיימר ${_pre('ל', uren)} · התחלה בסביבות $tijd";
  @override
  String get andersMenu =>
      "זמן אחר";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "אין התראה היום: זה בסדר. ביום עם מספיק שמש האפליקציה תודיע שוב."
          : "אין התראה היום: זה בסדר. האפליקציה תודיע שוב ביום הראשון עם מספיק שמש. לפי התחזית: $dag.";
  @override
  String get exportWeetJe =>
      "ידוע לך כמה חשמל הזרמת לרשת בשנה שעברה? כך האפליקציה מחשבת מדויק יותר.";
  @override
  String get invullen =>
      "למלא";
  @override
  String get welkomKlein =>
      "בלי חשבון · כמה שאלות קצרות";
  @override
  String get instellingenBewaard =>
      "ההגדרות שלך נשמרו.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "בסביבות השעה הזו יש הרבה שמש על הפאנלים שלך. כך ההפעלה הזו פועלת ${bijnaAlles ? 'כמעט כולה' : 'ברובה'} על החשמל שלך.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "חסר לי (לשים x בין הסוגריים):\n[ ] מחירים לפי שעה במדינה שלי\n[ ] טעינת הסוללה הביתית מהרשת\n[ ] משהו אחר:\n";
  @override
  String get huisNogEenTelefoon =>
      "קישור טלפון נוסף";
  @override
  String get huisWatGedeeld =>
      "מה משותף?";
  @override
  String get huisTelefoonNaam =>
      "מה השם של הטלפון הזה?";
  @override
  String get huisTelefoonNaamUitleg =>
      "רק בני הבית רואים את השם הזה. למשל: אנה.";
  @override
  String huisGekoppeldMet(String namen) =>
      "מקושר עם: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "נשאר לעשות בטלפון הזה";
  @override
  String get nieuweTelefoonUitleg =>
      "כמה דברים לא עוברים עם הקובץ. אפשר לסדר אותם כאן.";
  @override
  String get nieuweTelefoonHuis =>
      "בני הבית היו מקושרים? אם אפשר, קודם מנתקים את הטלפון הישן. אחר כך מקשרים את הטלפון הזה מחדש.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "קישור הטלפון הזה";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "החל מ-${datumKort(eind)} מקבלים פחות על החשמל שמזרימים לרשת. אז האפליקציה הזו עוזרת לך הכי הרבה.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "החשמל ${isToday ? 'היום' : 'מחר'} ${_ltr(venster)} יקר בהרבה מהרגיל.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'היום' : 'מחר'} השעה כמעט לא משנה.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "בין ${_ltr(van)} ל-${_ltr(tot)} הזרמה לרשת עולה לך כסף. כדאי אז לצרוך בעצמך כמה שיותר.";
  @override
  String get uurWilIk =>
      "לספר לנו שרוצים את זה";
  @override
  String get contractCheckAuto =>
      "הרכב לא נכלל בחישוב. אצלך הוא כנראה עושה את ההבדל הגדול ביותר.";
  @override
  String get contractCheckGroot =>
      "הסוללה הביתית ומשאבת החום לא נספרות. התוצאה נוגעת רק למכונת הכביסה, למדיח ולמייבש.";
  @override
  String get tariefStaatOp =>
      "מופיע בחשבון השנתי שלך.";
  @override
  String tariefResultaat(String gap) =>
      "צריכה עצמית שווה עכשיו ${approx(gap)} לקוט״ש יותר מייצוא לרשת.";
  @override
  String get exportPerUur =>
      "מקבלים מחיר אחר בכל שעה על מה שמזרימים לרשת";
  @override
  String get exportPerUurUitleg =>
      "האפליקציה מחשבת אז שעה-שעה לפי מחיר הבורסה. את העמלות או התוספות של הספק שלך האפליקציה לא מכירה: הסכום הוא הערכה. מקבלים מחיר קבוע על מה שמזרימים לרשת? אז כדאי להשאיר את זה כבוי.";
  @override
  String get uurTerugGeenBedrag =>
      "מקבלים מחיר אחר בכל שעה על מה שמזרימים לרשת. האפליקציה יכולה לחשב את הסכום רק להיום, עם המחירים של היום והמחיר שלך לקוט״ש. לכן רואים כאן קוט״ש ולא סכום.";
  @override
  String somUurTerug(String gap) =>
      "מקבלים מחיר אחר בכל שעה על מה שמזרימים לרשת. האפליקציה משווה לשעה רגילה ביום: המחיר שלך בממוצע לאורך היום, פחות מחיר הבורסה בשעות השמש, לפי כמות השמש באותן שעות. היום זה ${_ltr(gap)} לקוט״ש. את עמלות ספק החשמל שלך על הזרמה לרשת האפליקציה לא מכירה.";
  @override
  String get tariefKostenHoe =>
      "איך משלמים את עלויות הייצוא?";
  @override
  String get tariefKostenPerKwh =>
      "לכל קוט״ש";
  @override
  String get tariefKostenVast =>
      "סכום קבוע לחודש או לפי מדרגה";
  @override
  String get tariefKostenVastUitleg =>
      "סכום קבוע האפליקציה לא מחשבת לכל הפעלה: כביסה אחת בשמש לא משנה אותו. אבל הזרמה קטנה יותר יכולה להעביר אותך למדרגה נמוכה יותר.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "השאר (${approxKwh(kwh)}) מגיע מהרשת." : "השאר (${approxKwh(kwh)}): מ-${_ltr(from)} עד ${_ltr(to)}.";
  @override
  String get autoOp1FaseMeer =>
      "בפאזה אחת מגיע יותר מהגג שלך.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "רכב: ${today ? 'היום' : 'מחר'} נשארת מעט שמש. צריך לטעון בכל זאת? הכי הרבה שמש יש מ-$from עד $to.";
  @override
  String get ampMinUitleg =>
      "אי אפשר להוריד את זרם הטעינה? אז לבחור את אותו הזרם שלמעלה.";
  @override
  String get autoDeelsNet =>
      "חלק מגיע מהרשת.";
  @override
  String get autoZelf =>
      "כן, עמדת הטעינה שלי מסדרת את זה בעצמה";
  @override
  String warmtepompProgramma(String from, String to) =>
      "מים חמים: לכוון את תוכנית המים החמים של משאבת החום ל-${_ltr('$from–$to')}.";
  @override
  String get warmtepompTemperatuur =>
      "בחירה של האפליקציה: ביום שיש לו תחזית, הטמפרטורה קובעת. מ-${_ltr('18\u00A0°C')} ומעלה האפליקציה לא מחשבת דבר, בכפור את כל ההספק, ובין לבין חלק ממנו.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "הרכב בכל זאת בבית? אז מ-${_ltr(from)} עד ${_ltr(to)}, ב-${_ltr('$amps\u00A0A')}.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "הסוללה שלך: הערב ${approxKwh(kwh)}${ochtend ? ', מספיק עד הבוקר' : tot == null ? '' : ', מספיק עד ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "הסוללה שלך מלאה בסביבות $tijd. אחר כך השמש שלך הולכת לרשת: זה הרגע הטוב ביותר למכשירים שלך.";
  @override
  String get accuVangtAlles =>
      "הסוללה שלך לא מתמלאת, אז היא קולטת את כל השמש. לכן השעה כמעט לא משנה.";
  @override
  String accuNietVol(String kwh) =>
      "הסוללה שלך לא מתמלאת: השמש שלך מכניסה אליה ${approxKwh(kwh)}. מה שמפעילים ביום מגיע ישר מהגג.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "הרכב והדוד לוקחים קודם ${approxKwh(kwh)} מהשמש. זה לא נכנס לסוללה שלך."
          : car
              ? "הרכב לוקח קודם ${approxKwh(kwh)} מהשמש. זה לא נכנס לסוללה שלך."
              : "הדוד לוקח קודם ${approxKwh(kwh)} מהשמש. זה לא נכנס לסוללה שלך.";
  @override
  String get omvormerGrens =>
      "הממיר שלך מספק לכל היותר";
  @override
  String get omvormerGrensUitleg =>
      "ריק = בלי הגבלה. ההספק כתוב על הממיר או באפליקציה שלו.";
  @override
  String omvormerVeelMeer(String panels) =>
      "זה הרבה יותר מכל הפאנלים שלך יחד (${_ltr(panels)}). המספר נכון? שגיאת הקלדה משפיעה על כל תחזית.";
  @override
  String omvormerVeelMinder(String panels) =>
      "זה הרבה פחות מכל הפאנלים שלך יחד (${_ltr(panels)}). המספר נכון? האפליקציה לא תחשב יותר מזה גם ביום שמשי.";
  @override
  String get basisVerbruik =>
      "הבית שלך צורך תמיד בערך";
  @override
  String leegIsAanname(String v) =>
      "ריק = ${_ltr(v)} (בחירה של האפליקציה).";
  @override
  String get avondVerbruik =>
      "הבית שלך צורך בערב בערך";
  @override
  String get boilerVermogen =>
      "ההספק של הדוד שלך";
  @override
  String get ogWegVerbruik =>
      "כשאני לא בבית, ליום";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "בין $van ל-$tot ערכת המרפסת שלך מספקת ${approx(watt)} יותר ממה שהבית צורך. רגע טוב לטעינה או למכשיר עד $watt.";
  @override
  String get balkonAllesZelf =>
      "מה שערכת המרפסת נותנת היום, הבית כבר צורך בעצמו (מקרר, נתב). אין צורך לתכנן שום דבר.";
  @override
  String get aannamesTitel =>
      "עם מה האפליקציה מחשבת?";
  @override
  String get aannameEigen =>
      "בחירה של האפליקציה";
  @override
  String get aannameZelf =>
      "מולא";
  @override
  String aannameHuis(String thuis, String weg) =>
      "הבית שלך בלי מכשירים: $thuis כשמישהו בבית, $weg כשאין אף אחד ובלילה.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "ממיר: לא הוזנה הגבלה. האפליקציה מחשבת לפי ההספק של הפאנלים שלך." : "ממיר: לכל היותר ${_ltr('$kw kW')}.";
  @override
  String aannameVerlies(int pct) =>
      "מהחשמל של הפאנלים שלך ${percent(pct)} הולך לאיבוד בכבלים, בממיר ובלכלוך על הפאנלים. זה ערך ברירת המחדל של PVGIS (הנציבות האירופית).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "דוד: ${_ltr('$kw kW')}, $duur ביום.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "ערכת מרפסת: לא הוזן הספק. האפליקציה מחשבת לפי $watt. זו המגבלה לערכות מרפסת, לא ההספק של הערכה שלך."
          : "ערכת מרפסת: לכל היותר $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "כאן מותר לפאנלים לשקע שלך לספק בסך הכול עד $watts וואט.";
  @override
  String get stekkerRegelsVerschilt =>
      "כמה וואט מותר, והאם מותר לחבר אותם בעצמך, משתנה ממדינה למדינה.";
  @override
  String get stekkerRegelsKnop =>
      "לצפייה בכללים במקום מגוריך";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "ערכת מרפסת: לא הוזן הספק. האפליקציה מחשבת לפי $watt${usual ? ', הגודל הרגיל' : ''}. כמה וואט מותר, משתנה ממדינה למדינה.";
  @override
  String get aannameBron =>
      "מספר עם מקור";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "בבית במהלך היום: ${overdag == null ? 'משתנה לפי היום' : overdag ? 'כן' : 'לא'}.${terug == null ? '' : " חזרה הביתה בסביבות ${_ltr(terug)}."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "האפליקציה סופרת הפעלה אחת של מדיח הכלים כבערך ${_ltr('$kwh\u00A0kWh')}.";
  @override
  String kwhDroger(String kwh) =>
      "האפליקציה סופרת הפעלה אחת של מייבש הכביסה כבערך ${_ltr('$kwh\u00A0kWh')}.";
  @override
  String get linkNietOpen =>
      "הקישור לא נפתח. הכתובת נמצאת עכשיו בלוח.";
  @override
  String get controleTitel =>
      "כך בודקים לבד";
  @override
  String get controleOpbrengst =>
      "תפוקת היום: להשוות לאפליקציה של הממיר.";
  @override
  String get controleNet =>
      "פחות הזרמה לרשת: להסתכל על קריאת המונה.";
  @override
  String get controleBesparing =>
      "חיסכון: זו הערכה. אי אפשר למדוד אותו.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'מה שמשנים כאן נשמר מייד.';
  @override
  String get planVerandertVraag =>
      'התוכנית שלך תשתנה. להמשיך?';
  @override
  String get doorgaanKnop =>
      'המשך';
  @override
  String gewijzigd(String wat) =>
      'שונה: $wat';
  @override
  String get ongedaanGemaakt =>
      'הפעולה בוטלה.';
  @override
  String get paneelMinder =>
      'פאנל אחד פחות';
  @override
  String get paneelMeer =>
      'פאנל אחד נוסף';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: פעם אחת פחות בשבוע';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: פעם אחת יותר בשבוע';
  @override
  String get anderDakVraag =>
      'גם גג אחר?';
  @override
  String get anderDakJa =>
      'כן, גג אחר';
  @override
  String get zelfdePanelen =>
      'לא, אותם פאנלים';
  @override
  String get vorigeInstellingenTerug =>
      'החזרת ההגדרות הקודמות';
  @override
  String get vorigeInstellingenUitleg =>
      'ההגדרות שהיו לפני ההעתקה יחזרו. אפשר לעשות זאת במשך 24 שעות.';
  @override
  String get terugzetten =>
      'החזרה';
  @override
  String get allesWissen =>
      'מחיקת הכול והתחלה מחדש';
  @override
  String get nietAllesGewist =>
      'לא ניתן היה למחוק הכול. יש לנסות שוב.';
  @override
  String get allesWissenUitleg =>
      'ההגדרות והחיסכון שלך בטלפון הזה יימחקו. הרכישה שלך נשארת.';
  @override
  String get wissenKnop =>
      'מחיקה';
  @override
  String get nlVoorlichting =>
      'גוף הולנדי למידע לצרכנים';
  @override
  String get woordenlijstTitel =>
      'מילון מונחים';
  @override
  String get paarDagenWeg =>
      'לא אהיה בבית כמה ימים…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('מונה נטו',
            'חשמל שמזרימים לרשת מקוזז מול חשמל שלוקחים ממנה.'),
        ('עלויות ייצוא',
            'מה שספק החשמל גובה על חשמל שמזרימים לרשת.'),
        ('Wp ו-kWp',
            'וואט שיא: ההספק שפאנל נותן בבדיקה תקנית בשמש חזקה (\u20661,000\u00A0W/m²\u2069, \u206625\u00A0°C\u2069). בחוץ זה בדרך כלל קצת פחות, וביום קר ובהיר לפעמים יותר. \u20661 kWp\u2069 הוא \u20661,000 Wp\u2069.'),
        ('ממיר (אינוורטר)',
            'המכשיר שממיר את הזרם הישר מהפאנלים לזרם חילופין שאפשר להשתמש בו בבית.'),
        ('תעריף הספק',
            'משלמים גם על הצריכה הגבוהה ביותר ברגע אחד, לא רק על הסך הכול.'),
        ('חוזה דינמי',
            'מחיר החשמל משתנה בכל שעה או רבע שעה, יחד עם המחיר בשוק החשמל.'),
        ('תשלום על ייצוא',
            'מה שמקבלים על כל קוט״ש שמזרימים לרשת.'),
        ('הפעלה',
            'פעם אחת שמכשיר עובד, למשל כביסה אחת.'),
        ('השמש שלך',
            'חשמל מהפאנלים שלך שמשתמשים בו מיד בבית.'),
        ('מחיר הבורסה',
            'מחיר החשמל בבורסת החשמל, בלי מסים ובלי העלויות של ספק החשמל.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'השמש חזרה';
  @override
  String get meldingenUit => 'ההתראות כבויות';
  @override
  String get hulpTandwiel =>
      '„הגדרות” כאן הן ההגדרות של הטלפון (גלגל השיניים), לא ההגדרות של SunMoment.';
  @override
  String get hulpLaatZien =>
      'לא מצליחים? אפשר להראות את המסך הזה למי שעוזר לך.';
  @override
  String get hulpAndereTelefoons => 'טלפונים אחרים';
  @override
  String get testNietGezien => 'לא ראית אותה?';
  @override
  String get watTeldeMee => 'מה נספר';
  @override
  String get weggehaald => 'הוסר';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} ${balkon ? 'מפאנלי המרפסת שלך' : 'מהגג שלך'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} נוספים ${balkon ? 'מפאנלי המרפסת שלך' : 'מהגג שלך'} בזכות השעה הזו";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "ההפעלה הזו מקבלת ${approxKwh(kwh)} ${balkon ? 'מפאנלי המרפסת שלך' : 'מהגג שלך'}: ${approxPercent(pct)} ממה שהיא צורכת.";
  @override
  String waaromTijdstip(String kwh) =>
      "ההפרש, ${approxKwh(kwh)}, הוא תוספת בזכות השעה. זה נחשב לחיסכון.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "ההפעלות האלה משתמשות ב${approxKwh(kwh)} מתוך ${withKwh(over)} שנשארים.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "צפוי ${isToday ? 'היום' : 'מחר'}: ${approxKwh(kwh)} מפאנלי המרפסת שלך";
  @override
  String get batterijNietOplost =>
      "מה שהסוללה לא פותרת: כשהיא מלאה, השאר הולך לרשת. ביום אפור היא לא מתמלאת; אז השמש הישירה היא שקובעת. והפעלה כבדה בערב מרוקנת אותה לפני הלילה.";
  @override
  String get batterijNetLaden =>
      "האפליקציה עדיין לא מחשבת טעינה מהרשת.";
  @override
  String get batterijNetLadenStand =>
      "הסוללה נטענת מהרשת בלילה? אז כדאי להזין בבוקר כמה היא מלאה, ב„$accuStandVraag”.";
  @override
  String get accuBruikbaarHulp =>
      "באפליקציה של הסוללה זה נקרא לרוב רזרבה. רזרבה של ${percent(10)}? כדאי לבחור ${percent(90)}. הגודל הוא כבר החלק השמיש? כדאי לבחור ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "עוד על הסוללה";
  @override
  String get onlineThuisnetwerk =>
      "האפליקציה קוראת את המכשירים המקושרים ברשת הביתית שלך, כל עוד האפליקציה פתוחה. זה לא עובר דרך האינטרנט, ולכן זה לא מופיע ברשימה הזו.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "סוללה" : "סוללה ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "ריקה";
  @override
  String ogTegelLaagst(int pct) =>
      "הכי נמוך ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "בסביבות $tijd";
  @override
  String ogRendement(int pct) =>
      "ממה שנכנס לסוללה חוזרים בערך ${percent(pct)}. המספר הוא של יצרן אחד של סוללות ליתיום (Tesla Powerwall 3, דף נתונים 2023).";
  @override
  String ogRendementLood(int pct) =>
      "ממה שנכנס לסוללת עופרת חוזרים בערך ${percent(pct)}. המספר לקוח ממחקר שנעשה עבור משרד האנרגיה של ארה״ב (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "בחירה של האפליקציה: בלי שמש הבית משתמש ב-${_ltr('$avondKw\u00A0kW')} בערב וב-${_ltr('$nachtKw\u00A0kW')} בלילה.${warmtepompKw == null ? '' : " משאבת החום שלך נספרת גם אחרי השקיעה: בערך ${_ltr('$warmtepompKw\u00A0kW')}."}";
  @override
  String accuBesparing(String van, String tot) =>
      "עם הסוללה הביתית נחשב לחיסכון: כמה פחות הבית לוקח מהרשת לעומת אותה הפעלה בשעה רגילה (התחלה בין $van ל-$tot). האפליקציה מחשבת את זה לכל חצי שעה, יחד עם הסוללה שלך.";
  @override
  String get geldBatterijOnbekend =>
      "יש לך סוללה ביתית, אבל האפליקציה לא יודעת מה הגודל שלה. לכן אין כאן סכום. אפשר להזין את הגודל ב$instellingen ← $grpPlaatsPanelen ← $grpDak; אז האפליקציה תחשב עם הסוללה שלך.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "אין צורך";
  @override
  String timerZetVanaf(String tijd) =>
      "אפשר לכוון את הטיימר החל מ-$tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "עכשיו לא צריך לעשות כלום. ב-$tijd תגיע התראה.";
  @override
  String get landGewijzigdPrijzen =>
      "המדינה שונתה. המחירים שלך נמחקו.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'התרגום הזה עוד לא נבדק. יש טעות? אפשר לדווח לנו.';
  @override
  String get nogNietNagekeken => 'עוד לא נבדק';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "כולל הכול, התשלום אז הוא בממוצע $prijs לקוט״ש.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "כולל הכול, אז מקבלים כסף: בממוצע $prijs לקוט״ש.";
  @override
  String get autoNaApparaten =>
      "כדאי להתחיל לטעון כשהמכשירים האחרים סיימו, לא באותו זמן.";
  @override
  String get uurprijsGeenBedrag =>
      "עם מחירים לפי שעה, קוט״ש שווה משהו אחר בכל שעה. האפליקציה עדיין לא מכירה את המחירים האלה לאזור שלך. לכן מוצגים קוט״ש ולא סכום.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "המחיר שלך במהלך ההפעלה, כולל הכול: בממוצע $prijs לקוט״ש. בזמן רגיל (${_ltr('$van–$tot')}) באותו יום: בממוצע $gewoon.";
  @override
  String get tipEigenDroger =>
      "מחושב לפי המייבש שלך (אפשר לראות ב$instellingen ← $grpApparaten).";
  @override
  String get uurGeenZon =>
      "עם פאנלים האפליקציה מתכננת לפי השמש שלך: בשעות שמש החשמל שלך הוא הזול ביותר. בימים אפורים כדאי לבדוק באפליקציה של ספק החשמל.";
  @override
  String get uurGeenLeverancier =>
      "את השעות הזולות כדאי לבדוק באפליקציה של ספק החשמל.";
  @override
  String get uurKiesZelf =>
      "לבחור בעצמי את השעות הזולות";
  @override
  String get salderenGestoptTitel =>
      "הסדר המונה נטו הסתיים";
  @override
  String get salderenGestoptTekst =>
      "חשמל סולארי שמשתמשים בו בבית שווה עכשיו יותר מחשמל שמוכרים לרשת. כדאי להזין את התשלום החדש ואת עלות הייצוא לקוט״ש, ואז הסכום יהיה נכון.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "ימים בתקופת הניסיון שבהם הייתה לאפליקציה תוכנית בשבילך: $dagen. עוד לא סימנת שום הפעלה. לכן לא נספר חיסכון.";
  @override
  String get nooitVanzelf =>
      "לא צריך לעשות דבר. אף פעם לא מתבצע חיוב אוטומטי.";
  @override
  String get koopGratisDal =>
      "נשאר בחינם: השעות הזולות של היום.";
  @override
  String koopVia(String winkel) =>
      "תשלום פעם אחת דרך $winkel, בלי חידוש אוטומטי.";
  @override
  String get proefWinkelWeg =>
      "ה-App Store לא עונה כרגע. לכן תקופת הניסיון עוד לא יכולה להתחיל. כדאי לבדוק שיש אינטרנט ושנכנסת לחשבון ב-App Store.";
  @override
  String get herstelNogNiets =>
      "עדיין לא נמצאה רכישה. כדאי לנסות שוב בעוד דקה. כדאי גם לבדוק שנכנסת עם החשבון שבו בוצעה הרכישה.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "אילו מכשירים, ואיזה טיימר?";
  @override
  String get toonMijnPlan =>
      "להציג את התוכנית שלי";
  @override
  String get timerKlaarOverUitleg =>
      "בוחרים בעוד כמה שעות התוכנית מסתיימת.";
  @override
  String get timerStartOverUitleg =>
      "בוחרים בעוד כמה שעות התוכנית מתחילה (השהיית התחלה).";
  @override
  String get timerEindtijdUitleg =>
      "בוחרים שעה שבה התוכנית מסתיימת.";
  @override
  String get timerGeenUitleg =>
      "מפעילים את המכונה לבד. האפליקציה אומרת מתי.";
  @override
  String get timerHulpKnop =>
      "איך רואים את זה במכשיר שלי?";
  @override
  String get timerHulpTitel =>
      "איך מכוונים את הטיימר?";
  @override
  List<String> get timerHulpStappen => [
        "ממלאים את המכונה ובוחרים תוכנית.",
        "לוחצים על הכפתור עם השעון הקטן, עד שהמספר מתאים למה שהאפליקציה אומרת.",
        "לוחצים על התחלה. המכונה מחכה ומתחילה לבד. אחר כך מקישים באפליקציה על „$timerGezet”.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "איך מזהים: אי אפשר לבחור זמן קצר יותר מזמן התוכנית. אם בוחרים 3 שעות, היא מסתיימת בעוד 3 שעות.";
  @override
  String get timerHerkenStartOver =>
      "איך מזהים: אפשר לבחור זמן קצר יותר מזמן התוכנית, למשל שעה אחת? אז יש לך את הטיימר הזה. אם בוחרים 3 שעות, היא מתחילה בעוד 3 שעות.";
  @override
  String get timerHulpMerk =>
      "כל יצרן קורא לזה אחרת: השהיית התחלה, שעת סיום, סיום בעוד. לא בטוחים? כדאי לבדוק בחוברת ההוראות של המכונה.";
  @override
  String get zoLaten =>
      "להשאיר כך";
  @override
  String get geenMeldingen =>
      "לא, בלי התראות";
  @override
  String get meldingenLaterAan =>
      "תמיד אפשר להפעיל ב$instellingen ← $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "רוצים לקבל על זה התראה בבוקר?";
  @override
  String get plaatsTypHint =>
      "להקליד את האותיות הראשונות";
  @override
  String get plaatsNietGevonden =>
      "היישוב שלך לא ברשימה? כדאי לבחור את העיר הגדולה הקרובה ביותר. זה מדויק מספיק.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: הערב לא צריך לעשות כלום. לכוון את הטיימר מחר בבוקר.';
  @override
  String get testMeldingKnop => 'שליחת התראת ניסיון';
  @override
  String testMeldingTitel(String titel) => 'דוגמה: $titel';
  @override
  String get testMeldingUitleg =>
      'זו התראת בדיקה: כך תיראה התראת הבוקר שלך.';
  @override
  String get testMeldingGestuurd =>
      'התראת הניסיון נשלחה. לא רואים אותה? אפשר לבדוק ב„$hulpMelding”.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'לא ניתן היה לשלוח את התראת הניסיון.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "בבית ומחוץ לו";
  @override
  String get stilleUrenTitel =>
      "לא לתכנן בזמן השינה";
  @override
  String stilleUrenTijden(String from, String to) =>
      "מ-$from עד $to.";
  @override
  String get thuisKortIemand =>
      "מישהו בבית ביום";
  @override
  String get thuisKortWeg =>
      "אין אף אחד בבית ביום";
  @override
  String thuisKortVanaf(String tijd) =>
      "בבית מ-$tijd";
  @override
  String get thuisKortPerDag =>
      "לפי יום בשבוע";
  @override
  String get stilleUrenAanKort =>
      "לא בזמן שינה";
  @override
  String wegKort(String datum) =>
      "לא בבית עד $datum כולל";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · ייצוא $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · ייצוא $back · עלות $cost";
  @override
  String warmtepompKort(String kw) =>
      "משאבת חום: ${_ltr('$kw\u00A0kW')}";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "בדנמרק האפליקציה מוסיפה בעצמה את תעריף הרשת של חברת הרשת שלך לכל שעה. אין להזין אותו כאן.";
  @override
  String get allInNettariefKies =>
      "בדנמרק האפליקציה מוסיפה את תעריף הרשת של חברת הרשת שלך לכל שעה. קודם יש לבחור את חברת הרשת ב$instellingen ← $stroomEnPrijs. עד אז לא יוצגו סכומים.";
  @override
  String get meldingOplossen =>
      "לתקן";
  @override
  String get batterijVooraf =>
      "הטלפון שלך מגביל את השימוש בסוללה של האפליקציה. התראה עלולה אז להגיע באיחור או לא להגיע בכלל. כדאי להגדיר את השימוש בסוללה של האפליקציה ל„ללא הגבלות”.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "אפשר להתחיל את תקופת הניסיון גם מאוחר יותר, כשהשמש תחזור.${zon ? ' עד אז הרגע השמשי ביותר של היום נשאר בחינם.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "בתקופת הניסיון שלך (${_yamim(dagen)}) עוד לא נספרה אף הפעלה ואף טיפ: הייתה מעט שמש.";
  @override
  String proefNietsGeteld(int dagen) =>
      "בתקופת הניסיון שלך (${_yamim(dagen)}) עוד לא נספרה אף הפעלה ואף טיפ.";
  @override
  String get thuisWisselt =>
      "משתנה מיום ליום";
  @override
  String get thuisWisseltDagen =>
      "יש להקיש על הימים שבהם מישהו בבית במשך היום.";
  @override
  String get thuisWisseltMeer =>
      "שעה משלך לכל יום בוחרים ב$instellingen ← $grpMeldingenThuis ← $grpThuisWeg.";
  @override
  String get hintNacht =>
      "עדיף לא בלילה?";
  @override
  String get nieuwTijden =>
      "האפליקציה בוחרת עכשיו את שעות ההתחלה בדיוק רב יותר. לכן הן יכולות להיות שונות מהרגיל.";
  @override
  String get nieuwOverdagWeg =>
      "אין אף אחד בבית במשך היום? האפליקציה אומרת עכשיו מה כדאי לעשות לפני היציאה ומה כשחוזרים הביתה.";
  @override
  String get nieuwAutoZon =>
      "הרכב מקבל עכשיו לעיתים קרובות יותר שעת טעינה מהשמש של הבית.";
  @override
  String get nieuwLangApparaat =>
      "משאבת בריכה, או מכשיר אחר שפועל שעות, מקבלים עכשיו את השעות הכי שטופות שמש.";
  @override
  String get nieuwTimerStap =>
      "הטיימר מתקדם בצעדים של 2 או 3 שעות? אפשר עכשיו לציין את זה במכשירים. כך העצה מתאימה לטיימר.";
  @override
  String get nieuwKoppelenZon =>
      "חדש: אפשר לחבר מונה, ממיר או סוללה ביתית, בדרך כלל ברשת ה-wifi של הבית. כך האפליקציה מראה כמה הפאנלים באמת נותנים עכשיו ומה נשאר עודף.";
  @override
  String get nieuwKoppelenAccu =>
      "חדש: אפשר לחבר ממיר או סוללה, בדרך כלל ברשת ה-wifi של הבית. כך האפליקציה מראה כמה הסוללה באמת מלאה עכשיו ומה הפאנלים נותנים.";
  @override
  String get nieuwKoppelenMeter =>
      "חדש: אפשר לחבר מונה חכם ברשת ה-wifi של הבית. כך האפליקציה מראה כמה הבית לוקח עכשיו מהרשת. קריאה בלבד, רק בבית.";
  @override
  String get nieuwGrafieken =>
      "חדש תחת „$meerKnop”: $grafiekTitel. שם רואים מה המכשירים המחוברים מדדו, גם לפי יום.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "חדש תחת „$meerKnop”: $grafiekTitel. שם רואים את מחירי החשמל של היום, ושל מחר ברגע שהם ידועים.";
  @override
  String get nieuwHuisgenoten =>
      "חיבור בני הבית נעשה עכשיו בהזמנה שעובדת 10 דקות. טלפון שכבר מחובר מאשר את החדש. אחר כך משתפים גם את המכשירים המחוברים ואת מה שהם מודדים.";
  @override
  String get nieuwSleutels =>
      "חדש: מפתחות המכשירים יכולים להיכנס לגיבוי, מוצפנים עם משפט סיסמה שרק לך ידוע. כך לא צריך לחבר מחדש את המכשירים בטלפון חדש.";
  @override
  String get nieuwJapan =>
      "חדש ביפן: האפליקציה מכירה עכשיו את מחירי החשמל של JEPX לאזור שלך. המחיר משתנה כל שעה? אז כדאי לבחור „$contractUur”.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "מה גודל הסוללה הביתית שלך?";
  @override
  String get accuWeetNiet =>
      "לא ידוע לי";
  @override
  String get accuZonderGrootte =>
      "בלי הגודל האפליקציה לא מעריכה את הערב. את הגודל אפשר למצוא באפליקציה או במדריך של הסוללה.";
  @override
  String get accuHint =>
      "יש למלא את הגודל, והאפליקציה תעריך את הערב.";
  @override
  String get accuBruikbaar =>
      "חלק שמיש";
  @override
  String get accuRendement => "נצילות טעינה ופריקה (מדף הנתונים)";
  @override
  String get accuVermogen =>
      "טעינה ופריקה, עד";
  @override
  String accuStandaard(String v) =>
      "לא ידוע? אפשר להשאיר כך: האפליקציה מחשבת אז עם $v.";
  @override
  String get accuStandVraag =>
      "כמה היא מלאה עכשיו?";
  @override
  String accuStand(int pct, String tijd) =>
      "מצב: ${percent(pct)} (ב-$tijd). האפליקציה מחשבת משם.";
  @override
  String get accuUitlegTitel =>
      "כך האפליקציה מעריכה את הסוללה שלך";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "האפליקציה מחשבת לכל חצי שעה בנפרד.\n\nהסוללה נטענת רק משמש שהבית והמכשירים המתוכננים לא משתמשים בה, ולא מהר יותר ממה שהגדרת. בלי שמש היא נותנת חשמל לבית: בערב ${_ltr('$avondKw\u00A0kW')}, בלילה ${_ltr('$nachtKw\u00A0kW')} (בחירה של האפליקציה). ממה שנכנס, חוזר בערך ${percent(rt)}. המספר הזה הוא של יצרן אחד (Tesla Powerwall 3, דף נתונים 2023); בסוללה שלך זה יכול להיות אחרת. אם האפליקציה לא יודעת כמה היא מלאה, היא לוקחת את ההערכה של אתמול, ואחרת: ריקה בחצות. הכול הערכה.";
  @override
  String accuTot(String tijd) =>
      "מספיק עד בערך $tijd.";
  @override
  String get accuTotOchtend =>
      "מספיק עד הבוקר.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: הערב מהסוללה שלך, מ-$tijd";
  @override
  String accuAuto(String kwh) =>
      "הערכה: כ-${_ltr('$kwh\u00A0kWh')} מהסוללה שלך. מה שהרכב לוקח, הבית כבר לא מקבל בלילה.";
  @override
  String accuWhyStartStand(String kwh) =>
      "בחצות היו בה כ-${_ltr('$kwh\u00A0kWh')}: לפי המצב שמסרת.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "בחצות היו בה כ-${_ltr('$kwh\u00A0kWh')}: ההערכה של אתמול.";
  @override
  String get accuWhyStartLeeg =>
      "אנחנו לא יודעים כמה היא הייתה מלאה, ולכן מניחים שבחצות היא הייתה ריקה.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "הסוללה שלך: ${_ltr('$kwh\u00A0kWh')}, ${percent(pct)} שמיש, טעינה ופריקה עד ${_ltr('$kw\u00A0kW')}.";
  @override
  String accuWhyLaden(String kwh) =>
      "היום השמש טוענת אותה בכ-${_ltr('$kwh\u00A0kWh')}.";
  @override
  String accuWhyHuis(String kwh) =>
      "אחרי השקיעה הבית משתמש ממנה בכ-${_ltr('$kwh\u00A0kWh')} (מקרר, תאורה).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: כ-${_ltr('$kwh\u00A0kWh')} מהסוללה שלך.";
  @override
  String accuOverzicht(String kwh) =>
      "מהסוללה למכשירים שלך: כ-${_ltr('$kwh\u00A0kWh')} של שמש עצמית (הערכה).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'מחוץ לתוכנית ולהתראות של היום.';
  @override
  String get alGedaanUitleg =>
      'לא נספר כחיסכון.';
  @override
  String get alGedaan =>
      'כבר בוצע';
  @override
  String get alGedaanNietGeteld =>
      'כבר בוצע. לא נספר כחיסכון.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: לא נכנס היום. ביקשת לא לתכנן דבר בין $van ל-$tot.'
          : '$naam: לא נכנס מחר. ביקשת לא לתכנן דבר בין $van ל-$tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: היום אין אף אחד בבית שיפעיל את המכשיר.'
          : '$naam: מחר לא יהיה אף אחד בבית שיפעיל את המכשיר.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: היום לא נכנס בשעות הזולות במהלך היום. אפשר להפעיל מתי שנוח."
          : "$naam: מחר לא נכנס בשעות הזולות במהלך היום. אפשר להפעיל מתי שנוח.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday ? '$naam: היום אין זמן מחוץ לשעות היקרות.' : '$naam: מחר אין זמן מחוץ לשעות היקרות.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'ב-3 פאזות נשארת היום מעט מדי שמש: צריך לפחות ${_ltr(kw)}.'
          : 'ב-3 פאזות תישאר מחר מעט מדי שמש: צריך לפחות ${_ltr(kw)}.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'בפאזה אחת אפשר מ-$van עד $tot, אם עמדת הטעינה או הרכב תומכים בזה.';
  @override
  String widgetKlaar(String tijd) =>
      'סיום $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: זה מה שזה יכול לחסוך. כמה זה חוסך לך יופיע תחת „$overzichtTitel” אחרי כמה שבועות.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'תקופת הניסיון התחילה';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'עכשיו האפליקציה באמת יכולה לעזור, ולכן תקופת הניסיון החינמית בת ${_yamim(dagen)} מתחילה היום. רק רצית לנסות? אפשר להחזיר את ההגדרות ($pad) למצבן הקודם תוך ${_yamim(proberen)}, ותקופת הניסיון הזו לא תיספר. אפשר לעשות זאת פעם אחת.';
  @override
  String avondNachtStil(String van, String tot) =>
      '„$stilleUrenTitel” פועל (${_ltr('$van\u2060–\u2060$tot')}). לכן ההתראה הזו לא מגיעה: האפליקציה לא מתכננת אז כלום בלילה.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      '„$stilleUrenTitel” פועל (${_ltr('$van\u2060–\u2060$tot')}). ההתראה הזו מגיעה רק על לילה זול מחוץ לשעות האלה.';
  @override
  String get stilleUrenAuto => 'לא חל על הרכב: הוא נטען בשקט.';
  @override
  String get autoBoilerWarmtepompTitel => 'רכב, דוד ומשאבת חום';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'היום משאבת החום משתמשת בעצמה בשמש (${approx(_ltr('$kw\u00A0kW'))}). נשאר מעט מדי למכשירים.'
          : 'מחר משאבת החום תשתמש בעצמה בשמש (${approx(_ltr('$kw\u00A0kW'))}). נשאר מעט מדי למכשירים.')
      : 'משאבת החום משתמשת ביום ב${approx(_ltr('$kw\u00A0kW'))} מהשמש. השעות מביאות זאת בחשבון.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "לא עודכן: עכשיו פעיל בית אחר.";
  @override
  String huisKoppelingHuis(String naam) =>
      "הקישור הזה שייך ל„$naam”. האפליקציה משתפת הפעלות והגדרות רק כשהבית הזה פעיל.";
  @override
  String get huisAlleenZon =>
      "רק הפעלות על שמש נספרות. גם בני הבית רואים „כבר בוצע”, רק להיום. „לא היום” נשאר שלך. הם רואים גם מתי הפעלת מכשיר.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "לקחת הגדרות מטלפון $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "לקחת הגדרות מטלפון: $name";
  @override
  String get huisgenootVeranderd =>
      "מישהו מבני הבית שינה משהו. לקחת את זה?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'מוגדר אחרת בטלפון הזה: $wat. לקיחת השינוי תחליף גם את זה.';
  @override
  String get huisgenootBekijken =>
      "הצגה";
  @override
  String get pauzeSamenTitel =>
      "הפסקה";
  @override
  String get pauzeSamenUitleg =>
      "בלי התראות לזמן מה. לא בבית? אז גם בלי תוכנית ובלי ווידג׳ט. בערב האחרון תגיע בכל זאת ההתראה על היום שאחרי.";
  @override
  String get pauzeOokPlan =>
      "גם בלי תוכנית ובלי ווידג׳ט (אני לא בבית)";
  @override
  String get huisToevoegenNog =>
      "הוספת בית נוסף";
  @override
  String get jeGegevens =>
      "טלפון חדש";
  @override
  String titelMetHuis(String titel, String huis) =>
      "$titel · ${isolateOwnName(huis, rtl: true)}";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'כללי החישוב פתוחים לכולם';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "בתים";
  @override
  String get huisToevoegen =>
      "הוספת בית שני";
  @override
  String get huisToevoegenUitleg =>
      "למשל בית נופש. לכל בית יש מיקום, פאנלים, מכשירים ויומן משלו.";
  @override
  String get huisToevoegenKnop =>
      "הוספה";
  @override
  String get huisNaamDit =>
      "שם הבית הזה";
  @override
  String get huisNaamNieuw =>
      "שם הבית החדש";
  @override
  String get huisNaamThuis =>
      "בית";
  @override
  String get huisNaamVakantie =>
      "בית נופש";
  @override
  String get huisNieuwStart =>
      "הבית החדש מתחיל עם אותן הגדרות, בלי יומן. אחר כך יש לבחור בהגדרות ($grpPlaatsPanelen) את המיקום והפאנלים של הבית הזה.";
  @override
  String huisWisselMislukt(String name) =>
      "המעבר לא הצליח. הבית בשימוש נשאר $name. כדאי לנסות שוב מאוחר יותר.";
  @override
  String huisWisselVraag(String name) =>
      "לעבור אל $name? האפליקציה תתחיל מחדש עם ההגדרות והיומן של הבית הזה.";
  @override
  String get huisWisselen =>
      "מעבר";
  @override
  String get huisInGebruik =>
      "בשימוש";
  @override
  String get huisHernoemen =>
      "שינוי שם";
  @override
  String get huisVerwijderen =>
      "הסרת הבית";
  @override
  String huisVerwijderVraag(String name) =>
      "להסיר את $name? ההגדרות והיומן של הבית הזה יימחקו. אי אפשר לבטל.";
  @override
  String huisOpties(String naam) =>
      "אפשרויות עבור $naam";
  @override
  String get huisAppBreed =>
      "השפה, ההתראות והרכישה שלך חלים על כל הבתים. בני הבית שייכים לבית אחד. קובץ לטלפון חדש מכיל את כל הבתים.";
  @override
  String batterijAvond(String kwh) =>
      "הערכה: אחרי השקיעה הסוללה תיתן כ-${_ltr('$kwh\u00A0kWh')} לערב.";
  @override
  String get batterijWhyTitel =>
      "כך אנחנו מעריכים את הסוללה";
  @override
  String get batterijWhyRendement =>
      "מהשמש שנכנסת, חוזרים כ-89%: חלק הולך לאיבוד בטעינה וחלק בפריקה. המספר הוא של יצרן אחד (Tesla Powerwall 3, דף נתונים 2023). הסוללה שלך עשויה להיות שונה.";
  @override
  String get batterijWhyOnzeker =>
      "זו הערכה: השמש, הצריכה האמיתית ומצב הסוללה עשויים להיות שונים.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "משאבת בריכה";
  @override
  String get ogGeneratorKnop =>
      "גנרטור";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "אפעיל את הגנרטור למשך $duur ($kw קילוואט).";
  @override
  String get ogGeneratorUren =>
      "כמה זמן?";
  @override
  String get ogGeneratorKw =>
      "כמה קילוואט נכנסים לסוללה?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "נספר באותו יום כ-${_ltr('+$kwh')}\u00A0קוט״ש, ברגע שבו הסוללה הכי ריקה. אלה המספרים שלך.";
  @override
  String ogGenerator(String kwh) =>
      "גנרטור: ${_ltr('+$kwh')}\u00A0קוט״ש";
  @override
  String get ogInProcent =>
      "באחוזים";
  @override
  String get ogInVolt =>
      "בוולט";
  @override
  String get ogVoltUitleg =>
      "מודדים את המתח אחרי שהסוללה לא נטענה ולא סיפקה זרם במשך 6 שעות. למשל מוקדם בבוקר, לפני שהשמש מגיעה לפאנלים, כשכמה שיותר מכשירים כבויים. תחת עומס הסוללה נראית ריקה יותר ממה שהיא. הטבלה של Trojan, לסוללות עופרת־חומצה רטובות ב-\u206625\u00A0°C\u2069. בסוללות AGM או ג׳ל זו הערכה.";
  @override
  String get inAgenda =>
      "הוספה ליומן";
  @override
  String agendaTitel(String apparaat) =>
      "להפעיל: $apparaat";
  @override
  String get agendaMislukt =>
      "לא נמצא יומן בטלפון הזה.";
  @override
  String get csvKnop =>
      "יומן הפעלות כגיליון (CSV)";
  @override
  String get fooiUitleg =>
      "טיפ עוזר לשלם על השרתים של מזג האוויר, מחירי החשמל והשיתוף עם בני הבית, ועל עלויות הפיתוח עצמו, כמו GitHub. כך SunMoment נשארת בלי פרסומות ובלי חשבון, ובחינם למי שלא יכול לשלם. הטיפ הוא מרצון: לא מקבלים עליו שום דבר נוסף.";
  @override
  String fooiKnop(String prijs) =>
      "טיפ ${_ltr(prijs)}";
  @override
  String get fooiDank =>
      "תודה על הטיפ.";
  @override
  String get fooiMinder =>
      "אחד פחות";
  @override
  String get fooiMeer =>
      "אחד יותר";
  @override
  String get fooiAantal =>
      "מספר הטיפים";
  @override
  String get fooiAantalInPlay =>
      "יותר מאחד? את המספר בוחרים במסך התשלום של Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "המחיר שלך לקוט״ש";
  @override
  String get allInUitleg =>
      "במחירים שעתיים משלמים יותר ממחיר הבורסה. להזין מה מתווסף לכל קוט״ש, כפי שכתוב בחשבון או בחוזה: מסים והתוספת של ספק החשמל, שניהם בלי מע״מ. אז רואים כמה כסף עולה כל הפעלה. בלי המספרים האלה רואים רק זול ויקר. כדי למחוק את המחיר יש לרוקן את השדות.";
  @override
  String get allInBelasting =>
      "מסים לקוט״ש (בלי מע״מ)";
  @override
  String get allInOpslag =>
      "התוספת של ספק החשמל לקוט״ש (בלי מע״מ)";
  @override
  String get allInBtw =>
      "מע״מ";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "דוגמה: במחיר בורסה של ${_ltr(beurs)} לקוט״ש משלמים ${_ltr(prijs)} לקוט״ש.";
  @override
  String beurtKost(String bedrag) =>
      "${_ltr(bedrag)} לפי המחיר שלך";
  @override
  String get vergelijkFormule =>
      "לחשב ממוצע לפי המחיר שלך";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "ממוצע של ${_shaot(uren)} שהאפליקציה מכירה, וכל שעה נספרת באותו משקל. החשבון השנתי מדויק יותר: הוא מביא בחשבון מתי באמת השתמשת בחשמל.";
  @override
  String get voorproefTitel =>
      "הזרמה לרשת בשנה";
  @override
  String get voorproefVeld =>
      "קוט״ש שהוזרמו לרשת בשנה שעברה (מהחשבון השנתי)";
  @override
  String voorproefTekst(String kwh) =>
      "מזרימים לרשת ${approxKwh(kwh)} בשנה.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "עם ${_paamim(n)} בשבוע על השמש שלך, יוזרמו לרשת ${approxKwh(kwh)} פחות בשנה. זו הערכה.";
  @override
  String get voorproefStaffels =>
      "יש ספקים שגובים עלויות ייצוא במדרגות: מעל כמות מסוימת של קוט״ש משלמים סכום גבוה יותר. ספק החשמל שלך יוכל לומר איך זה אצלך.";
  @override
  String balkonTitel(int watt) =>
      "כמה ייתנו \u2066$watt W\u2069 במרפסת שלי?";
  @override
  String get balkonUitleg =>
      "רק ניסיון: ההגדרות לא משתנות. האפליקציה מחשבת עם פאנלים סולאריים רגילים של \u2066430\u00A0Wp\u2069 כל אחד. כדאי לבחור למטה את עוצמת הערכה.";
  @override
  String get balkonRechtop =>
      "זקוף (על מעקה המרפסת)";
  @override
  String get balkonSchuin =>
      "משופע (על הרצפה או על גג שטוח)";
  @override
  String balkonJaar(String kwh) =>
      "בשנה רגילה ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "היום, עם מזג האוויר הנוכחי: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "זה מה שהפאנלים מייצרים. החיסכון הוא רק על מה שהבית צורך באותו רגע; השאר עובר לעיתים קרובות לרשת בלי תשלום.";
  @override
  String get balkonNietOpgeslagen =>
      "זו הערכה בקוט״ש. שום דבר לא נשמר. האפליקציה מחשבת מרפסת בלי צל. אם יש צל, יוצא פחות.";
  @override
  String get stroomkaartTitel =>
      "מחיר לפי שעה";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "מחיר לפי שעה. זול: $goedkoop. יקר: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "לפי המחיר שלך: מ${approx(laag)} עד ${approx(hoog)} לקוט״ש.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "בבית לפי יום";
  @override
  String get weekroosterUitleg =>
      "למשל בבית ביום שני ובעבודה ביום רביעי. המייבש ומכשירים בלי טיימר יחכו אז עד שמישהו יהיה בבית.";
  @override
  String get weekroosterThuis =>
      "בבית";
  @override
  String get weekroosterWegWisselt =>
      "לא בבית, השעה משתנה";
  @override
  String weekroosterWegTot(String tijd) =>
      "לא בבית, בבית מ-$tijd";
  @override
  String get weekroosterGelijk =>
      "אותו דבר כל יום";
  @override
  String get huisInstellingenOvernemen =>
      "לקחת הגדרות מבני הבית";
  @override
  String get huisInstellingenVraag =>
      "לקחת את ההגדרות מבני הבית?";
  @override
  String get huisInstellingenUitleg =>
      "המקום, הגג, המכשירים, הטיימרים, החוזה והמחירים, חברת הרשת והרכב יהיו כמו בטלפון השני. ההתראות, השפה, „$grpThuisWeg”, הרכישה והקישור נשארים שלך.";
  @override
  String get huisInstellingenKnop =>
      "לקחת";
  @override
  String get huisInstellingenKlaar =>
      "ההגדרות נלקחו";
  @override
  String get huisInstellingenFout =>
      "זה לא הצליח. כדאי לנסות שוב מאוחר יותר.";
  @override
  String get huisInstellingenDelen =>
      "בני הבית מקבלים גם את המקום, הגג, המכשירים, הטיימרים, החוזה, המחירים והרכב שלך, מוצפנים, כדי שיוכלו לקחת אותם. זה אף פעם לא קורה מעצמו. הם רואים גם את שם הטלפון הזה.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "שיתוף ההגדרות שלי עם בני הבית";
  // a25fix7 (l10n-5): the maqaf only before a digit ("מ-22 בינו׳");
  // before a weekday word "מיום ו׳ 22 בינו׳".
  @override
  String wegVanTot(String van, String tot) =>
      "לא בבית ${RegExp(r'^[0-9]').hasMatch(van) ? 'מ-$van' : 'מיום $van'} עד $tot כולל";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "לא בבית עד $tot כולל. עד אז בלי תוכנית ובלי התראות.${offGrid ? " האפליקציה עוקבת רק אחרי הסוללה." : ""}";
  @override
  String get wegTerug =>
      "חזרתי";
  @override
  String get wegWidget =>
      "לא בבית";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "מחר לא בבית";
  @override
  String get dakPlatLiggend =>
      'שטוחים לגמרי (${approx(_ltr('0–5°'))})';
  @override
  String get dakOostWest =>
      'גג שטוח עם מזרח ומערב? אפשר לחלק אותו לשני חלקים';
  @override
  String get warmtepompVraag =>
      'משאבת חום לחימום';
  @override
  String warmtepompKw(String kw) =>
      'ביום בחורף ${approx(_ltr('$kw\u00A0kW'))}';
  @override
  String get warmtepompInfo =>
      'זו הערכה. בחורף משאבת חום צורכת חשמל גם ביום. החשמל הזה הולך קודם למשאבה, ולכן נשאר פחות שמש למכשירים שלך. בימים מתונים יותר האפליקציה מחשבת פחות, ובימים חמים כלום. אולי האפליקציה של משאבת החום שלך מראה כמה היא צורכת ביום. לא לכלול כאן מים חמים. על זה האפליקציה שואלת אצל הדוד.';
  @override
  String prijsVannachtTitel(String venster) =>
      'זול יותר הלילה: ${_ltr(venster)}';
  @override
  String get avondmeldingNacht =>
      'התראת ערב: לילה זול';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "מה האפליקציה שולחת";
  @override
  String get privacyKopWeer =>
      "מזג אוויר";
  @override
  String get privacyKopHuisgenoten =>
      "בני הבית";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "בלי חשבון. האפליקציה לא שולחת לנו שום דבר שאנחנו יכולים לקרוא.",
        "רק הודעת משוב שנשלחת על ידך מגיעה אלינו.",
        "כל ההגדרות שלך נשארות בטלפון, אלא אם מקשרים את בני הבית. עם חוזה דינמי הטלפון מוריד גם את קובץ המחירים של אזור המחיר שלך מ-Bunny.net.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "הטלפון שלך מבקש את התחזית בעצמו (נתונים משירותי מזג אוויר, כמו שירות מזג האוויר הגרמני DWD). כמו בכל בקשה באינטרנט, מקור מזג האוויר רואה את כתובת ה-IP שלך.",
        "התחזית שלך מותאמת למקום שלך. הטלפון מוריד את מזג האוויר של אזור גדול מקובצי מזג האוויר שלנו ב-Bunny.net, ובוחר ממנו בעצמו את המקום שלך. כך אף אחד לא יודע את מקום מגוריך. כמו בכל בקשה באינטרנט, Bunny.net רואה את כתובת ה-IP שלך, אבל לא את המקום שלך ולא את ההגדרות שלך.",
        "Bright Sky משמש רק כגיבוי: אם קובצי מזג האוויר שלנו לא זמינים, טלפון Android מבקש את מזג האוויר מ-Bright Sky. אז Bright Sky מקבל את המיקום שלך, מעוגל לאזור של כ-\u206610\u2069 ק״מ. לא ב-iPhone וב-iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "רק אם מקשרים את בני הבית.",
        "אז רשימת ההפעלות שלך (איזה מכשיר הופעל ומתי) והגדרות הבית (מקום, גג, מכשירים, חוזה) עוברות מוצפנות דרך הסקריפט הקטן שלנו ב-Bunny.net. עובר גם המידע איזה מכשיר סימנת היום בתור כבר בוצע. זה אף פעם לא נחשב כחיסכון.",
        "אנחנו לא יכולים לקרוא אותן. בן בית מאמץ את ההגדרות שלך רק בלחיצת כפתור, אף פעם לא אוטומטית.",
      ];
  @override
  String get privacyAllesLezen =>
      "לקריאת הכול";
  @override
  String get beloftesKop =>
      "הבטחות שאפשר לבדוק";
  @override
  String get belofteAccount =>
      "בלי חשבון";
  @override
  String get belofteAccountCheck =>
      "לא פותחים אצלנו חשבון ואף פעם לא מתחברים אלינו.";
  @override
  String get belofteTracking =>
      "בלי מעקב";
  @override
  String belofteTrackingCheck(String online) =>
      "במסך „$online” רואים את הבקשות האחרונות של האפליקציה ולאן הן הלכו.";
  @override
  String get belofteData =>
      "המידע שלך שייך לך";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: כל המידע שלך בקובץ אחד.";
  @override
  String get belofteSom =>
      "לכל חיסכון יש חישוב";
  @override
  String get belofteSomCheck =>
      "אפשר להקיש על (i) ליד חיסכון.";
  @override
  String get belofteOnafhankelijk =>
      "עצמאית";
  @override
  String get belofteOnafhankelijkCheck =>
      "אין הסכמים עם חברות אנרגיה. בלי פרסומות, בלי מנוי.";
  @override
  String get helpVerbeterenTitel =>
      "לעזור לשפר את SunMoment";
  @override
  String get helpVerbeterenKort =>
      "שליחת כמה מספרים, שאפשר לקרוא לפני השליחה";
  @override
  String get helpVerbeterenUitleg =>
      "ב-SunMoment אין תוכנת מעקב. רוצה לעזור? אפשר לשלוח את המספרים האלה. הם מוצגים למטה בדיוק כפי שייכנסו למייל. שום דבר לא נשלח אוטומטית: המייל נשלח רק על ידך, ואפשר למחוק ממנו כל דבר לפני השליחה.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'כ־';
  @override
  String percent(Object n) => _ltr('$n%');
  @override
  String withKwh(Object n) => _ltr('$n\u00A0kWh');
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "הכול בחינם בשבילך";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "אין לך פאנלים סולאריים, והמחיר שלך זהה כל היום. לכן שום דבר לא נעול: הכול באפליקציה נשאר בחינם. אם יתווספו פאנלים, שעות זולות או מחירים לפי שעה, אפשר להתחיל כאן בעצמך את תקופת הניסיון החינמית של ${_yamim(dagen)}."
      : "אין לך פאנלים סולאריים, והמחיר שלך זהה כל היום. לכן שום דבר לא נעול: הכול באפליקציה נשאר בחינם. אם יתווספו פאנלים, שעות זולות או מחירים לפי שעה, אז תתחיל תקופת הניסיון החינמית של ${_yamim(dagen)}.";
  @override
  String get koopMens =>
      "הרכישה שלך מממנת את תחזיות מזג האוויר ושומרת על האפליקציה בלי פרסומות ובלי חשבון SunMoment.";
  @override
  String get vergelijkEenUitleg =>
      "המחיר שלך זהה כל היום. האם חוזה עם שעות זולות יחסוך לך כסף? אפשר להזין את המחירים של הצעה שמצאת בעצמך.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "המחיר שלך עכשיו: ${_ltr(prijs)} לקוט״ש.";
  @override
  String get vergelijkGoedkoop =>
      "מחיר בשעות הזולות, הכול כלול";
  @override
  String get vergelijkDuur =>
      "מחיר בשעות היקרות, הכול כלול";
  @override
  String get vergelijkEigenPrijsNodig =>
      "יש להזין קודם את המחיר שלך לקוט״ש. אז האפליקציה תוכל להשוות.";
  @override
  String get vergelijkEenAltijd =>
      "במחירים האלה המחיר שלך תמיד נמוך יותר.";
  @override
  String get vergelijkUrenAltijd =>
      "במחירים האלה חוזה עם שעות זולות תמיד זול יותר. גם המחיר שלו בשעות היקרות נמוך מהמחיר שלך.";
  @override
  String vergelijkDrempel(int procent) =>
      "שעות זולות חוסכות כסף רק אם יותר מ-${percent(procent)} מהחשמל שלך נצרך בשעות הזולות.";
  @override
  String get vergelijkUurUitleg =>
      "יש לך חוזה עם מחירים לפי שעה. כדאי להשוות את מה ששילמת בממוצע למחיר קבוע אחד.";
  @override
  String get vergelijkGemiddeld =>
      "שולם בממוצע לקוט״ש, הכול כלול (מהחשבון שלך)";
  @override
  String get vergelijkVast =>
      "מחיר קבוע להשוואה, הכול כלול";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "עם מחירים לפי שעה שילמת בערך ${_ltr(verschil)} פחות לקוט״ש מאשר במחיר הקבוע הזה.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "המחיר הקבוע הזה נמוך בערך ב-${_ltr(verschil)} לקוט״ש ממה ששילמת עם מחירים לפי שעה.";
  @override
  String get vergelijkGelijk =>
      "במחירים האלה זה עולה בערך אותו דבר.";
  @override
  String get vergelijkZonderPrijzen =>
      "יש למלא את שני המחירים למעלה, ואז האפליקציה משווה.";
  @override
  String get vergelijkGrens =>
      "כאן נספר רק המחיר לקוט״ש. תשלומים חודשיים קבועים והנחות לא נכללים; כדאי להשוות אותם בעצמך. האפליקציה לא מזכירה ספקים.";
  @override
  String get prijzenVeranderdTitel =>
      "המחירים שלך השתנו?";
  @override
  String get prijzenVeranderdTekst =>
      "מחירים יכולים להשתנות, למשל בשנה חדשה או עם חוזה חדש. כדאי להציץ בחשבון האחרון שלך. עם המחירים הנכונים, הסכומים באפליקציה נכונים.";
  @override
  String get prijzenNakijken =>
      "לבדוק מחירים";
  @override
  String get prijzenKloppen =>
      "עדיין נכון";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "הכללים והסכומים של המדינה שלך נבדקו לאחרונה ב-${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'חשמל ומחיר';
  @override
  String get zonnepanelenGeen =>
      'פאנלים סולאריים: אין';
  @override
  String get geenAuto =>
      'אין רכב';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'רכב: פאזה אחת, ${_ltr('$amps\u00A0A')}', other: 'רכב: $phases פאזות, ${_ltr('$amps\u00A0A')}');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => 'שני רכבים';
  @override
  String get kwhPerBeurtVraag =>
      'כמה חשמל צורכת הפעלה אחת?';
  @override
  String kwhStandaard(String v) =>
      'לא יודעים? אפשר להשאיר $v.';
  @override
  String get drogerSoortVraag =>
      'איזה סוג מייבש יש לך?';
  @override
  String get drogerCondens =>
      'מייבש עיבוי או מייבש עם צינור פליטה';
  @override
  String get drogerWarmtepomp =>
      'מייבש עם משאבת חום';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'מייבש עם משאבת חום צורך הרבה פחות חשמל. אנחנו מחשבים בערך $kwh להפעלה. זו הערכה: אם המספר המדויק ידוע לך, אפשר לשנות אותו למטה.';
  @override
  String get stilleUrenUitleg =>
      'האפליקציה לא מתכננת שום הפעלה בשעות האלה, גם אם החשמל אז הכי זול. שימושי אם יש לך שכנים.';
  @override
  String get stilleUrenVan =>
      'מ-';
  @override
  String get wakkerUrenTitel =>
      'באילו שעות ערים?';
  @override
  String get stilleUren2Titel =>
      'גם זמן מנוחה במהלך היום';
  @override
  String get stilleUrenTot =>
      'עד';
  @override
  String get resetTitel =>
      'הגדרה אחת אופסה';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'בהפעלה האפליקציה לא הצליחה לקרוא הגדרה אחת. היא חזרה למצב ההתחלתי. כדאי לבדוק בהגדרות שהכול נכון.' : 'בהפעלה האפליקציה לא הצליחה לקרוא הגדרה אחת ב„$groep”. היא חזרה למצב ההתחלתי. כדאי לבדוק שם בהגדרות שהכול נכון.';
  // r4-c
  @override
  String get crashKaartTitel => 'משהו השתבש';
  @override
  String get crashKaartTekst =>
      'רוצה לשלוח דוח? קודם רואים מה יש בו. שום דבר לא נשלח מעצמו.';
  @override
  String get crashKaartKnop => 'הצגת הדוח';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'לא היום';
  @override
  String get vandaagNietAlle => 'הכול: לא היום';
  @override
  String get alGedaanNietOpZon => 'כבר בוצע (לא על חשמל מהשמש)';
  @override
  String get alGedaanTeltNiet => 'כבר בוצע, לא על חשמל מהשמש. לא נספר כחיסכון.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: לא היום או כבר בוצע';
  @override
  String drogerMorgen(String tijd) => 'מחר ב-$tijd המייבש כן נכנס לשעות השמש.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'בחורף: ביום ראשון בערב, יום הכביסה הטוב ביותר בשבוע, אם יש כזה. וביום שמשי התראה בבוקר.';
  @override
  String get meldingAvondSub =>
      'בערב שלפני יום שמשי: מה להכין למחר.';
  @override
  String meldingGemist(int n) =>
      'התראת הבוקר לא הגיעה ${_paamim(n)} בימים האחרונים. לעיתים קרובות הטלפון עוצר את האפליקציה כדי לחסוך בסוללה.';
  @override
  String get balkUitlegKnop => 'מה המשמעות של הפסים?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'שמש וטמפרטורה';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'היום הכי הרבה שמש בין $from ל-$to.'
          : 'מחר הכי הרבה שמש בין $from ל-$to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'היום מעט שמש.' : 'מחר מעט שמש.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'עד \u2066$graden\u00A0°${fahrenheit ? 'F' : 'C'}\u2069.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'עד \u2066$graden\u00A0°${fahrenheit ? 'F' : 'C'}\u2069';
  @override
  String get wasBuiten =>
      'תולים כביסה בחוץ? שמש וחום עוזרים. האפליקציה לא יודעת אם ירד גשם.';
  @override
  String somInJaar(int jaar, String som) => 'בשנת $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'הנתונים שלך בקובץ אחד';
  @override
  String get verhuisUitleg =>
      'אפשר לשמור את ההגדרות והיומן בקובץ אחד. שולחים אותו לעצמך, למשל במייל או לענן. אחר כך פותחים אותו כאן בטלפון החדש. הקובץ הוא גם עותק של הנתונים שלך שאפשר לקרוא.\n\nבקובץ מופיע מקום המגורים שלך, לכן כדאי לשתף אותו רק עם עצמך. המפתח של משק הבית לא נמצא בו: צריך לקשר את הטלפון החדש מחדש. את הרכישה מחזירים עם „$herstelKnop” תחת $instellingen ← $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'יצירה ושיתוף של קובץ';
  @override
  String get verhuisOpenen =>
      'פתיחת קובץ';
  @override
  String get verhuisVervangVraag =>
      'להעביר את הנתונים לכאן?';
  @override
  String get verhuisOverzetten =>
      'העברה';
  @override
  String get verhuisKlaar =>
      'זהו: הנתונים שלך נמצאים עכשיו בטלפון הזה.';
  @override
  String get verhuisFoutGeenBestand =>
      'זה לא קובץ של SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'הקובץ הזה מגרסה חדשה יותר של SunMoment. צריך לעדכן קודם את האפליקציה.';
  @override
  String get verhuisFoutKapot =>
      'הקובץ הזה פגום. אפשר לבחור קובץ אחר של SunMoment, למשל גיבוי ישן יותר, או ליצור קובץ חדש.';
  @override
  String get verhuisGeenDeelscherm =>
      'שיתוף לא עובד בטלפון הזה.';
  @override
  String get verhuisHuizenOntbreken =>
      "לתשומת לב: בקובץ הזה יש רק את הבית שבשימוש.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: הנתונים שלי';
  @override
  String get verhuisNotitie =>
      'ההגדרות והיומן שלך מ-SunMoment. פותחים את SunMoment בטלפון החדש ומקישים במסך הראשון על „$alElders ← $verhuisStart”. או מאוחר יותר: $instellingen ← $grpApp ← $jeGegevens. מופיע בו מקום המגורים שלך: כדאי לשתף אותו רק עם עצמך.';
  @override
  String get verhuisStart =>
      'טלפון חדש או גיבוי? משחזרים את הנתונים';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'יש צל על פאנל המרפסת?'
      : 'יש צל על הגג?';
  @override
  String get schaduwUitleg =>
      'יש עץ או בית מול השמש? בוחרים עד איזו שעה או מאיזו שעה הפאנלים בצל. בשעות האלה האפליקציה מחשבת רק את האור מהשמיים, לא את השמש עצמה. הצל זז עם עונות השנה, אז זו הערכה.';
  @override
  String get schaduwTot =>
      'צל עד בערך';
  @override
  String get schaduwVanaf =>
      'צל בערך מהשעה';
  @override
  String get schaduwGeen =>
      'אין';
  @override
  String ampSpoken(int amps) => '$amps אמפר';
  @override
  String kwhSpoken(int kwh) => '$kwh קילוואט־שעה';
  @override
  String get autoKlaarVraag =>
      'עד איזו שעה הרכב צריך להיות טעון?';
  @override
  String get autoKwhVraag =>
      'כמה בדרך כלל טוענים?';
  @override
  String get autoKwhUitleg =>
      'בערך כמה קוט״ש טעינה רגילה מוסיפה לסוללה. רכבים ועמדות טעינה רבים מציגים זאת אחרי הטעינה. אם לא יודעים, האפליקציה מציינת את כל פרק הזמן הזול.';
  @override
  String get autoKwhWeetNiet =>
      'לא ידוע לי';
  @override
  String get autoKwhAnders =>
      "כמות אחרת";
  @override
  String get autoZelfZetten =>
      'האפליקציה לא מתחילה את הטעינה בעצמה. מגדירים את השעה הזו באפליקציה של הרכב או בעמדת הטעינה.';
  @override
  String get autoTijdMaaktNietUit =>
      "רכב: המחירים כמעט לא משתנים משעה לשעה. השעה (כמעט) לא משנה את החשבון.";
  @override
  String get autoPrijzenNogNiet =>
      "רכב: מחירי השעות עד השעה שבה הרכב צריך להיות מלא עוד לא פורסמו. בדרך כלל הם מתפרסמים במהלך אחר הצהריים או הערב.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'ההגדרות והיומן בטלפון הזה יוחלפו באלה שבקובץ.'
      : 'ההגדרות והיומן בטלפון הזה יוחלפו באלה שבקובץ מ-${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'בני הבית שלך ישימו לב לזה: ההפעלות מהטלפון הזה יוחלפו.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "רק הבית $naam יוחלף. שאר הבתים נשארים כמו שהם.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "שאר הבתים מהקובץ לא נוספים: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "שאר הבתים מהקובץ נוספים: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'רכב: לטעון מ-$from עד $to. אז החשמל הכי זול.'
          : 'רכב: לטעון מ-$from עד $to (${_ltr('$kwh\u00A0kWh')}). אז החשמל הכי זול.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'רכב: עד $to החשמל זול באותה מידה בכל שעה. אפשר לטעון מתי שנוח.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'רכב: לטעון מ-$from עד $to (${_ltr('$kwh\u00A0kWh')}). השעות הזולות לבדן לא מספיקות לזה.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'רכב: עד $to אין מספיק זמן ל-${_ltr('$kwh\u00A0kWh')}. לטעון מ-$from עד $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'בזמן הזה נכנסים בערך $fits\u00A0קוט״ש. רוצים יותר? תחת $waar אפשר לקבוע שעה מאוחרת יותר שבה הרכב צריך להיות טעון.';
  // top10-c
  @override
  String get feedbackZin =>
      'המשפט הזה שגוי';
  @override
  String get feedbackZinUitleg =>
      'יש באפליקציה משפט שגוי או מוזר? אפשר להעתיק אותו למטה ולכתוב איך הוא טוב יותר. השפה שלך ושמות המסכים האחרונים נשלחים יחד איתו; אפשר לראות אותם למטה.';
  @override
  String get feedbackZinSjabloon =>
      'המשפט באפליקציה:\n\nכך עדיף:\n';
  @override
  String get maandDelenTip =>
      'שיתוף כתמונה';
  @override
  String get deelPlaatjeUitleg =>
      'זו התמונה שתשותף. אין בה שם ולא עיר.';
  @override
  String get deelOpPlay =>
      'SunMoment ב-Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment ב-App Store';
  @override
  String get weerdataKortZonder =>
      'מזג אוויר: \u2066DWD (CC BY 4.0)\u2069.';
  @override
  String ogKrapVanaf(int weekday) =>
      '${_pre('מ', weekdagLang(weekday))} הסוללה שלך בקושי תספיק.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      '${_pre('מ', weekdagLang(weekday))} הסוללה שלך בקושי תספיק. עדיף לכבס ${_pre('ב', weekdagLang(dag))}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'קוט״ש עולה אז $at, ובזמן רגיל $normal. זה לא זול יותר, ולכן האפליקציה לא סופרת כאן חיסכון.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'חורף: מעט שמש';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'פאנלי המרפסת שלך מקבלים מעט שמש בערך עד ${maandNaam(maand)}. ביום שמשי הזמן הטוב ביותר עדיין יופיע כאן.'
      : 'הפאנלים שלך מקבלים מעט שמש בערך עד ${maandNaam(maand)}. ביום שמשי הזמן הטוב ביותר עדיין יופיע כאן.';
  @override
  String netTip(String van, String tot) =>
      "טוב לרשת החשמל: בין $van ל-$tot כדאי להשתמש בכמה שפחות חשמל. תאורה, טלוויזיה ומחשב נייד אינם בעיה.";
  @override
  String get netTipBron =>
      'מקור: ממשלת הולנד (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'נפתח בדפדפן';
  @override
  String get nieuwTitel =>
      'מה חדש';
  @override
  String get nieuwTekst =>
      "עכשיו אפשר לחבר את המונה, הממיר או הסוללה הביתית, בדרך כלל ברשת ה-wifi של הבית. כך רואים מה באמת קורה עכשיו, גם בגרפים תחת „$meerKnop”.";
  @override
  String get onlineTitel =>
      'מה האפליקציה עשתה ברשת?';
  @override
  String get onlineUitleg =>
      '\u206650\u2069 הפעמים האחרונות שהאפליקציה הורידה או שלחה משהו דרך האינטרנט. הרשימה נשארת בטלפון שלך. מופיע „נכשל”? זה רגיל אם לא היה אינטרנט לזמן קצר. האפליקציה תנסה שוב מאוחר יותר. ‏Bunny.net ו-Bright Sky הם השרתים שמהם האפליקציה מורידה את מזג האוויר והמחירים. לא ברשימה הזאת: רכישות, טיפים ודירוגים. את אלה הטלפון מטפל בעצמו דרך Google Play או App Store.';
  @override
  String get onlineLeeg =>
      'עדיין כלום.';
  @override
  String get onlineWissen =>
      "ניקוי הרשימה";
  @override
  String get onlineVaakGelezen =>
      "מה שהאפליקציה קוראת ברשת בכל דקה, כמו מכשיר דרך האינטרנט, מופיע כאן רק ב-10 הפעמים האחרונות.";
  @override
  String get onlineWeerBestanden =>
      'מזג אוויר (קובצי מזג אוויר משלנו, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'מזג אוויר (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'מחירי חשמל (Bunny.net)';
  @override
  String get onlineNettarief =>
      'תעריף רשת (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'נשלח: אזור גדול סביב היישוב (בערך בגודל של מדינה). לא מקום המגורים.';
  @override
  String get onlineStuurtPlaats =>
      'נשלח: היישוב, מעוגל לכ-\u206610 ק״מ\u2069, והתאריך';
  @override
  String get onlineStuurtZone =>
      'נשלח: אזור המחיר שלך והתאריך';
  @override
  String get onlineStuurtNetbedrijf =>
      'נשלח: חברת הרשת שלך';
  @override
  String get onlineStuurtNiets =>
      'נשלח: שום דבר עליך';
  @override
  String get onlineStuurtHuis =>
      'נשלח: קוד אקראי של משק הבית וקוד אקראי של המכשיר הזה (לא מספר הטלפון שלך), ומספר ביקורת. השאר מוצפן.';
  @override
  String get onlineGelukt =>
      'הצליח';
  @override
  String get onlineNietNieuw =>
      'הצליח, אין חדש';
  @override
  String get onlineMislukt =>
      'נכשל';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'עלות ייצוא לקוט״ש';
  @override
  String get tariefKostenVraag =>
      'כמה משלמים על כל קוט״ש שמייצאים לרשת? אם לא משלמים כלום, אפשר להשאיר ריק.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'זה יותר ממחיר החשמל שלך. הכוונה ל-$amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'כל עוד יש לך מונה נטו, כל קוט״ש של צריכה עצמית חוסך את עלות הייצוא: בערך $cost.';
  @override
  String get tariefSaldeertVraag =>
      'כל עוד יש לך מונה נטו, התזמון חוסך מעט. משלמים עלויות ייצוא? אפשר להזין אותן ב„מחיר החשמל שלך”.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'לפי התעריף שלך, כל קוט״ש של צריכה עצמית חוסך עכשיו $now (עלות ייצוא), ומ-$fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'לפי התעריף שלך: קניית חשמל עולה $prijs לקוט״ש, החזרה לרשת מכניסה $terug ועולה $kosten. כל קוט״ש של צריכה עצמית חוסך אפוא $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'כל עוד יש לך מונה נטו, מה שמייצאים מקוזז מול מה שצורכים מהרשת. אבל עלויות ייצוא משלמים על כל מה שמייצאים. כל קוט״ש של צריכה עצמית חוסך אפוא $kosten.';
  @override
  String get bronTerugleverkosten =>
      'עלויות ייצוא: הסכום שהוזן אצלך, מהחשבון השנתי או מהמחירון.';
  @override
  String get waarom =>
      'למה?';
  @override
  String get waaromMoment =>
      'למה הזמן הזה?';
  @override
  String waaromVan(String naam) =>
      '$naam: למה הזמן הזה?';
  @override
  String get zoRekenenWe =>
      'כך אנחנו מחשבים';
  @override
  String get bronnenKop =>
      'מקורות';
  @override
  String get weerBronHint => 'מציג את מקור נתוני מזג האוויר';
  @override
  String get alleBronnen =>
      'כל המקורות';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      "בזמן רגיל (התחלה בין $van ל-$tot) זה בממוצע ${_kwh(kwh)} (${approxPercent(pct)}).";
  @override
  String get regelBesteStart =>
      'האפליקציה משווה שעות התחלה במרווחים של חצי שעה ובוחרת את השעה שבה השמש מכסה הכי טוב את ההפעלות.';
  @override
  String get regelNaWas =>
      'המייבש מתחיל רק אחרי שמכונת הכביסה סיימה.';
  @override
  String regelNaVenster(int pct, int min) =>
      "היא כבר לא נכנסת לחלק השמשי ביותר של היום. אחריו השמש עדיין מכסה ${approxPercent(pct)}; מ-${percent(min)} האפליקציה מתכננת אותה בכל זאת.";
  @override
  String get regelNaElkaar =>
      'שני מכשירים אף פעם לא מחממים יחד: הבא מתחיל אחרי שהקודם סיים לחמם.';
  @override
  String regelTimerPast(String uren) =>
      'הטיימר שלך מגיע לכל היותר $uren קדימה; הזמן הזה בתוך הטווח.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'הטיימר שלך מגיע לכל היותר $uren קדימה. לכן מכוונים אותו מ-$tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'אמרת שביום יש מישהו בבית.'
      : 'אמרת שביום אין אף אחד בבית. אז הטיימר מתחיל את ההפעלה, והמייבש פועל רק כשמישהו בבית.';
  @override
  String regelThuiskomst(String tijd) =>
      'חוזרים הביתה בסביבות $tijd: ההפעלה בדיוק מסתיימת אז.';
  @override
  String get regelOffGrid =>
      'מנותק מהרשת: האפליקציה מתכננת רק מה שהסוללה והממיר שלך עומדים בו.';
  @override
  String waaromSchatting(String tijd) =>
      'הערכה מתחזית מזג האוויר של $tijd. ככל שרחוק יותר, פחות בטוח.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      "בזמן הטוב ביותר הפאנלים שלך נותנים רק ${_kwh(kwh)} יותר שמש משלך מאשר בזמן רגיל. מתחת ל-${_ltr('$grens\u00A0kWh')} האפליקציה לא נותנת שעה.";
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag כביסה יכולה לקבל ${_kwh(kwhDag)} שמש משלך, ${isToday ? 'היום' : 'מחר'} ${_kwh(kwhNu)}. האפליקציה אומרת „לחכות” רק אם יום מאוחר יותר נותן לפחות ${_ltr('$grens\u00A0kWh')} יותר.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'לפי התעריף שלך: קניית חשמל עולה $prijs לקוט״ש, החזרה לרשת מכניסה $terug. כל קוט״ש של צריכה עצמית חוסך אפוא $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'לא הזנת תעריף משלך. האפליקציה מחשבת לפי ההערכה למדינה שלך: כל קוט״ש של צריכה עצמית חוסך ${_ltr(bereik)}. אנחנו לוקחים את הקצה הנמוך: $laag.';
  @override
  String get bronSchatting =>
      'הערכה למדינה שלך: מחקר של SunMoment על מחירי חשמל ותשלום על החזרה לרשת (אוקטובר–נובמבר 2026).';
  @override
  String get somNietGeteld =>
      'לא נספר: שאר צריכת החשמל שלך, ומה שסוללה ביתית עושה.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'נספרות רק הפעלות שסימנת ב„$aan” או ב„$timer”.';
  @override
  String somBeurten(int n, String kwh) => _plural(n, one: 'הפעלה אחת: בסך הכול ${_kwh(kwh)} שמש נוספת משלך.', other: '$n הפעלות: בסך הכול ${_kwh(kwh)} שמש נוספת משלך.');
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'זמן רגיל (${_ltr('$van–$tot')}): בממוצע $prijs לקוט״ש.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'ההרגל שלך (${_ltr(uren)}): בממוצע $prijs לקוט״ש.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam בזמן המתוכנן: בממוצע $prijs לקוט״ש.';
  @override
  String get somPrijzenEigen =>
      'מחירים: אלה שהזנת.';
  @override
  String somPrijzenVast(String bron) =>
      'מחירים: המחירים הקבועים של השעות האלה ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "היום" : "מחר"} מ-$van עד $tot המחיר עשוי להיות שלילי. זו הערכה, ולכן זה לא בטוח. מה שצריך לפעול בכל מקרה, כדאי להפעיל אז.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "המחיר עשוי להיות שלילי עכשיו, עד $tot. זו הערכה, ולכן זה לא בטוח. מה שצריך לפעול בכל מקרה, כדאי להפעיל עכשיו.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "בין ${_ltr(van)} ל-${_ltr(tot)} המחיר עשוי להיות שלילי: הזרמה לרשת עלולה אז לעלות לך כסף. כדאי אז לצרוך בעצמך כמה שיותר.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'מחיר משוער במהלך ההפעלה: בממוצע $prijs לקוט״ש, כנראה בין $lo ל-$hi. בזמן רגיל (${_ltr('$van–$tot')}) באותו יום: בממוצע $gewoon. זו הערכה, לא מחיר הבורסה.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'מחיר הבורסה במהלך ההפעלה: בממוצע $prijs לקוט״ש. בזמן רגיל (${_ltr('$van–$tot')}) באותו יום: בממוצע $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'כולל תעריף הרשת של חברת הרשת שלך, בלי מסים ובלי התוספת של ספק החשמל.'
      : 'בלי מסים, דמי רשת והתוספת של ספק החשמל.';
  @override
  String regelWakker(String van, String tot) =>
      'מה שמפעילים ביד, ואת המייבש, האפליקציה מתכננת רק בין $van ל-$tot.';
  @override
  String get regelGoedkoopst =>
      'האפליקציה בוחרת את הזמן הזול ביותר שעוד אפשרי.';
  @override
  String get somGoedkoopBeurt =>
      'בכל הפעלה מסתכלים על הפרש המחיר: מחיר ההשוואה פחות המחיר באותו רגע. ההפרש הזה כפול הקוט״ש של ההפעלה הוא החיסכון שלך. מחשבים לפי המחירים שלך מהרגע שסימנת.';
  @override
  String get somTip =>
      'לכל טיפ: הקוט״ש מהמקור × המחיר שלך.';
  @override
  String somMetUren(String som) =>
      'עם השעות הזולות שלך: $som';
  @override
  String somMetEenPrijs(String som) =>
      'עם מחיר אחד: $som';
  @override
  String somOpZon(String som) =>
      'על השמש שלך: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'שעות זולות וטיפים: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'שמש: ${_kwh(zon)}. צריכה קבועה: ${_kwh(vast)}. הפעלות מתוכננות: ${_kwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'סוללה: ${_kwh(begin)} בתחילת היום, ${_kwh(eind)} בסופו.';
  @override
  String ogSomKrap(String reserve) =>
      '„בקושי תספיק” פירושו: בסוף היום הסוללה מתחת לרזרבה (${_kwh(reserve)}), או מתרוקנת. את הרזרבה הזו האפליקציה עצמה משאירה.';
  @override
  String get taalLandWijzig => 'שינוי';
  @override
  String get beveiligingMail =>
      'בעיית אבטחה? אפשר לשלוח לנו מייל.';
  @override
  String get meldingAanzetten => 'הפעלה';
  @override
  String get urenOntbreken =>
      'יש לבחור אילו שעות זולות יותר. עד אז האפליקציה מחשבת עם מחיר אחד.';
  @override
  String urenVerlopen(String naam) =>
      'האפליקציה לא בטוחה שהשעות שלך ($naam) עדיין נכונות. אפשר לעדכן את האפליקציה או להזין לבד את השעות הזולות. עד אז האפליקציה מחשבת עם מחיר אחד.';
  @override
  String get urenKiezen =>
      'לבחור את השעות הזולות';
  @override
  String get uurprijzenNogNiet =>
      "המחירים לפי שעה ליום הזה עוד לא הגיעו. המחירים של מחר מגיעים בדרך כלל במהלך אחר הצהריים או הערב.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "אין חיבור, ולכן המחירים לפי שעה ליום הזה לא הגיעו.";
  @override
  String dektMetZon(int pct) => "השמש מכסה ${approxPercent(pct)}.";
  @override
  String dektKort(int pct) => "שמש ${approxPercent(pct)}";
  @override
  String morgenTijd(String tijd) => 'מחר $tijd';
  @override
  String startMorgenRond(String tijd) => 'התחלה מחר בסביבות $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'חברת הרשת שלך נמצאת במזרח דנמרק (DK2), והמקום שלך במערב דנמרק (DK1). האפליקציה משתמשת במחירים של חברת הרשת שלך.'
      : 'חברת הרשת שלך נמצאת במערב דנמרק (DK1), והמקום שלך במזרח דנמרק (DK2). האפליקציה משתמשת במחירים של חברת הרשת שלך.';
  @override
  String get teWeinigZonKort =>
      'הפאנלים מייצרים מעט מדי חשמל למכשירים.';
  @override
  String get huisOnder16 =>
      'מתחת לגיל 16? קודם לשאול הורה.';
  @override
  String get huisQrUitleg =>
      'יושבים זה ליד זה? אפשר לסרוק את הקוד הזה בטלפון השני: „$huisHebCode”, ואז „$huisScan”.';
  @override
  String get huisQrLabel =>
      'הקוד כקוד QR. סורקים אותו בטלפון השני';
  @override
  String get huisScan =>
      'סריקת הקוד';
  @override
  String get huisScanUitleg =>
      'יש לכוון את המצלמה לקוד ה-QR בטלפון השני.';
  @override
  String get huisGeenCamera =>
      'המצלמה לא עובדת כאן. אפשר להדביק או להקליד את הקוד.';
  @override
  String get kwhWatIs =>
      'מה זה kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh היא כמות של חשמל. האפליקציה סופרת כביסה אחת כבערך ${_ltr('$wasKwh\u00A0kWh')}.';
  @override
  String get zonBalkUitleg =>
      'ככל שהפס ארוך יותר, יש יותר שמש באותו יום.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'הפאנלים מייצרים ${isToday ? 'היום' : 'מחר'} מעט מדי חשמל למכשירים. אפשר להפעיל אותם מתי שנוח.';
  @override
  String get zonVergelijk =>
      clockTexts('בהשוואה לשעה רגילה בין 07:00 ל-22:00: רק החשמל הנוסף מהשמש שלך נחשב לחיסכון.');
  @override
  String get checkMeldingKlaar => 'ההתראה הבאה מתוזמנת';
  @override
  String get checkMeldingGeen =>
      'אין כרגע התראה מתוזמנת. זה רגיל כשלא מתקרב זמן טוב, או כשזה לא אחד מימי ההתראה שלך.';
  @override
  String get checkGeplandGeenPanelen =>
      'אין התראת בוקר מתוזמנת. זה רגיל כשלא נשאר היום זמן זול, או כשהיום הוא לא אחד מימי ההתראה שלך.';
  @override
  String proefStartKort(int dagen) =>
      "הניסיון מתחיל כשלוחצים על הכפתור ונמשך ${_yamim(dagen)}.";
  @override
  String get plaatsVraag =>
      'איפה הבית?';
  @override
  String get apparatenVraag =>
      'באילו מכשירים משתמשים בבית?';
  @override
  String get meldingGoedkoop =>
      'לשלוח לי התראה על השעות הזולות';
  @override
  String get ogOpHetNet =>
      'מחובר לרשת החשמל';
  @override
  String get koopGeeftJe =>
      'רכישה חד־פעמית נותנת:';
  @override
  String get netbedrijfGeen =>
      'לא נמצאה חברת רשת בשם הזה.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'בהשוואה להרגל שלך: המחיר הממוצע בין ${_ltr(uren)} באותו יום.';
  @override
  String planScheeltGewoonte(String money) =>
      'בהשוואה להרגל שלך, התוכנית הזו חוסכת לך בערך $money';
  @override
  String get netbedrijfVraag =>
      'חברת הרשת שלך';
  @override
  String get netbedrijfHint =>
      'השם מופיע בחשבון.';
  @override
  String get netbedrijfZoek =>
      'חיפוש';
  @override
  String get netbedrijfNietGeladen =>
      'לא ניתן לטעון את הרשימה. כדאי לבדוק את החיבור לאינטרנט ולנסות שוב.';
  @override
  String get contractCheckTitel =>
      'החוזה שלך מתאים לך?';
  @override
  String get contractCheckKanNiet =>
      'החוזה שלך מתאים לך? עבור החוזה הזה האפליקציה עדיין לא יכולה לחשב את זה.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'הפעלות בחודש שעבר: $beurten. בחוזה שלך עם השעות הזולות הן עלו בערך $eigen, במחיר אחד בערך $een.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'הפעלות מאז $sinds: $beurten. בשעות הזולות שלך הן עלו בערך $eigen, במחיר אחד בערך $een.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'הפעלות בחודש שעבר: $beurten מתוך $nodig. בדיקת החוזה מופיעה מ-$nodig הפעלות.';
  @override
  String get contractCheckPast =>
      'למכשירים האלה, החוזה שלך מתאים.';
  @override
  String get contractCheckNiet =>
      'למכשירים האלה, מחיר אחד היה זול יותר.';
  @override
  String get contractCheckScope =>
      'רק למכונת הכביסה, למדיח הכלים ולמייבש. שאר החשמל שלך לא נספר.';
  @override
  String get prijsEenVergelijk =>
      'מחיר אחד כל היום (להשוואה)';
  @override
  String get nuGoedkoopSchakelaar =>
      'התראה כשזה נהיה זול';
  @override
  String get nuGoedkoopUitleg =>
      'כשהשעות הזולות מתחילות ועוד לא סימנת שהמכשיר פועל.';
  @override
  String get nuGoedkoopTitel =>
      'זול עכשיו';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'זמן טוב להפעיל: $apparaten. זול עד $tot.';
  @override
  String proefStartTitel(int dagen) =>
      "לנסות את SunMoment בחינם ${_pre('ל', _yamim(dagen))}";
  @override
  String proefStartUitleg(int dagen) =>
      "הניסיון מתחיל כשלוחצים על הכפתור ונמשך ${_yamim(dagen)}. אחר כך נשאר בחינם רק הרגע השמשי ביותר של היום.";
  @override
  String get proefStartDicht =>
      'אחרי תקופת הניסיון, האפשרויות האלה נעולות עד לרכישה:';
  @override
  String proefStartPrijs(String prijs) =>
      'הגרסה המלאה עולה $prijs בתשלום חד־פעמי. בלי מנוי.';
  @override
  String proefStartKnop(int dagen) =>
      "להתחיל ${_yamim(dagen)} בחינם";
  @override
  String proefGestart(int dagen) =>
      "הניסיון התחיל: הכול פתוח ${_pre('ל', _yamim(dagen))}.";
  @override
  String proefUitlegVast(int dagen) =>
      "הניסיון נמשך ${_yamim(dagen)} מהיום שבו הוא התחיל.";
  @override
  String get winkelWegIos =>
      'אין גישה ל-App Store כרגע. כדאי לפתוח את App Store, לבדוק שמחוברים לחשבון ולנסות שוב.';
  @override
  String get geenAankoopIos =>
      'לא נמצאה רכישה בחשבון Apple הזה.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'עדכון אוטומטי אחרון: $tijd. כדאי לפתוח את SunMoment מדי פעם, כדי שההתראות יישארו נכונות.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'ההתראה של $tijd עוד לא הגיעה.';
  @override
  String get hulpIntroIos =>
      'כך ההתראות שלך ממשיכות להגיע:';
  @override
  List<String> get hulpStappenIos => const [
        'לפתוח את SunMoment מדי פעם. אז האפליקציה מכינה את ההתראות לימים הבאים.',
        'לבדוק שההתראות פועלות: הגדרות ← עדכונים ← SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'להפעיל עדכון יישומים ברקע: הגדרות ← כללי ← עדכון יישומים ברקע ← SunMoment. מצב צריכת חשמל נמוכה עוצר אותו זמנית.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'לגעת נגיעה ארוכה במקום ריק במסך הבית. אחר כך להוסיף את הווידג׳ט של SunMoment.';
  @override
  String get vooruitTitel =>
      'אולי תהיה שמש היום';
  @override
  String get vooruitTekst =>
      'תחזית מזג האוויר ישנה. לפתוח את SunMoment כדי לראות את התוכנית של היום.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'בתקופת הניסיון: ${[
        if (beurten > 0) _plural(beurten, one: 'הפעלה אחת', other: '$beurten הפעלות'),
        if (tips > 0) _plural(tips, one: 'טיפ אחד', other: '${beurten > 0 ? '-' : ''}$tips טיפים'),
      ].join(' ו')}, ${_kwh(kwh)} נצרכו${geld == null ? '' : '. זה חסך בערך $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'עוד בערך ${_plural(beurten, one: 'הפעלה אחת', other: '$beurten הפעלות')}, ו-$prijs יחזרו.';
  @override
  String proefAlTerug(String prijs) =>
      'לפי ההערכה, זה כבר יותר מ-$prijs, המחיר של SunMoment.';
  @override
  String get terugverdiendTitel =>
      'SunMoment כבר החזיר את עצמו (הערכה)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'מאז שהתחלת, זה חסך לך בערך $bespaard. SunMoment עלה $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'כך זה עובד: האפליקציה בוחרת את הימים השמשיים ביותר, בערך 2 או 3 בשבוע, ${timer ? 'ואומרת לכמה שעות לכוון את הטיימר' : 'ואומרת באיזו שעה להפעיל את המכשיר'}. יום אפור? אז היא אומרת אם כדאי לחכות.${knop ? ' ${timer ? 'אחרי הכיוון מקישים' : 'אחרי ההפעלה מקישים'} על „${timer ? timerGezet : gedaan}”; אין צורך לזכור שום דבר נוסף.' : ''}'
      : 'כך זה עובד: בכל יום רואים מה אפשר לעשות היום כדי לחסוך. כשעושים את זה, יש להקיש על הכפתור: כך האפליקציה סופרת כמה חסכת.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'זול יותר היום' : 'זול יותר מחר'}: ${_ltr(venster)}';
  @override
  String get widgetTijdMaaktNietUit => 'השעה לא משנה';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'סוללה הערב ${approxPercent(pct)}' : 'סוללה מחר בערב ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'במחיר החשמל שלך השעה לא משנה. לכן האפליקציה לא שולחת התראות.';
  @override
  String get ritmeElkeDag => 'כל יום';
  @override
  String get panelenOngeveer => 'בערך כמה פאנלים?';
  @override
  String panelenGeschat(String panelen) =>
      'האפליקציה תחשב אז לפי $panelen. התוכנית היא הערכה.';
  @override
  String get meerDetails => 'פרטים נוספים';
  @override
  String get meesteZon => 'הכי הרבה שמש';
  @override
  String get panelenVraag =>
      'יש לך פאנלים סולאריים?';
  @override
  String get contractVraag =>
      'איך משלמים על החשמל?';
  @override
  String get contractEen =>
      'אותו מחיר כל היום';
  @override
  String get contractVast =>
      'זול יותר בשעות קבועות';
  @override
  String get contractUur =>
      "מחיר אחר בכל שעה או רבע שעה";
  @override
  String get contractHint =>
      'כדאי להסתכל בחשבון. שני מחירים שונים או יותר לקוט״ש: זול יותר בשעות קבועות. מחיר אחד, או אותו מחיר פעמיים: אותו מחיר כל היום.';
  @override
  String get contractDk =>
      clockTexts('כמעט כל חברת רשת גובה יותר בין 17:00 ל-21:00. האפליקציה מתחשבת בזה.');
  @override
  String get contractUurGeen =>
      "האפליקציה לא יכולה להציג מחירים לפי שעה לאזור שלך. אפשר לראות אותם באפליקציה של ספק החשמל.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "בינתיים האפליקציה כבר לא מציגה כאן מחירים לפי שעה: אסור לנו יותר להשתמש במחירים האלה. אפשר לראות אותם באפליקציה של ספק החשמל.";
  @override
  String get welkeUren =>
      'אילו שעות זולות יותר?';
  @override
  String get eigenUren =>
      'השעות שלי';
  @override
  String get goedkoopVan =>
      'זול מ־';
  @override
  String get goedkoopTot =>
      'עד';
  @override
  String get weekendGoedkoop =>
      'זול כל סוף השבוע';
  @override
  String get extraBlok =>
      'עוד טווח זול';
  @override
  String get weekendEigenUren =>
      'שעות זולות אחרות בסוף השבוע';
  @override
  String get seizoenEigenUren =>
      'שעות זולות אחרות בקיץ או בחורף';
  @override
  String get seizoenUitleg =>
      'יש לבחור את החודשים עם שעות אחרות. בשאר החודשים חלות השעות שלמעלה.';
  @override
  String get seizoenMaanden =>
      'באילו חודשים?';
  @override
  String get seizoenGeenMaand =>
      'יש לבחור לפחות חודש אחד. בלי חודש השעות האלה לא חלות אף פעם.';
  @override
  String get seizoenWeekendVoorrang =>
      'בסוף השבוע חל מה שנבחר לסוף השבוע, גם בחודשים האלה.';
  @override
  String get nlVoorstel =>
      'כך זה בדרך כלל. בחלק מהאזורים זה שונה: כדאי לבדוק בחוזה.';
  @override
  String get prijzenVraag =>
      'כמה עולה קוט״ש? אפשר להשאיר ריק.';
  @override
  String get bandLaag =>
      'חינם או זול מאוד';
  @override
  String get bandDal =>
      'שעות זולות';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "חלק מהתוכנית פועל בשעות הזולות ($tijd).";
  @override
  String get bandMidden =>
      'שעות רגילות';
  @override
  String get bandPiek =>
      'שעות יקרות';
  @override
  String get prijsPerKwh =>
      'מחיר לקוט״ש';
  @override
  String get geenGoedkoopMoment =>
      'היום כבר אין זמן זול שמתאים.';
  @override
  String get heleDagGoedkoop =>
      'היום התעריף הנמוך שלך חל כל היום. השעה לא משנה.';
  @override
  String get eenPrijs =>
      'המחיר זהה כל היום. לכן השעה לא משנה.';
  @override
  String get prijsUitnodiging =>
      'כדאי להזין את המחירים כדי לראות כמה זה חוסך.';
  @override
  String get prijzenInvullen =>
      'הזנת מחירים';
  @override
  String get goedkoopTitel =>
      'שעות זולות וטיפים';
  @override
  String get goedkoopUitleg =>
      clockTexts('בהשוואה למחיר הממוצע בין 07:00 ל-22:00 באותו יום.');
  @override
  String get tipKop =>
      'טיפ';
  @override
  String get tipWas30 =>
      'לכבס ב-${_ltr('30\u00A0°C')} במקום ${_ltr('40\u00A0°C')}. כך המכונה צורכת רק שליש עד חצי מהחשמל.';
  @override
  String get tipWasEco =>
      'לבחור בתוכנית eco 40-60. היא צורכת בממוצע 25% פחות חשמל מתוכנית כותנה.';
  @override
  String get tipWasVol =>
      'לכבס תמיד עם תוף מלא.';
  @override
  String get tipVaatEco =>
      'להפעיל את המדיח בתוכנית eco. זה חוסך יותר מ-25% חשמל.';
  @override
  String get tipVaatVol =>
      'להפעיל את המדיח רק כשהוא מלא לגמרי. כך הוא פועל לעיתים רחוקות יותר: תמיד מלא במקום מלא בשלושה רבעים חוסך כמעט 20% חשמל.';
  @override
  String get tipVoorspoelen =>
      'לא לשטוף את הכלים מראש במים חמים.';
  @override
  String get tipLijn =>
      'היום שמשי. כדאי לתלות את הכביסה בחוץ במקום במייבש.';
  @override
  String get tipWarmtepomp =>
      'מייבש עם משאבת חום צורך כ-70% פחות חשמל ממייבש רגיל.';
  @override
  String get doeIk =>
      'אני עושה את זה';
  @override
  String get nietVoorMij =>
      'לא בשבילי';
  @override
  String get tipGeteld =>
      'נספר';
  @override
  String contractHintLand(String naam) =>
      'בחשבון זה נקרא: $naam.';
  @override
  String bron(String b) =>
      'מקור: $b';
  @override
  String dalKwh(String kwh) =>
      '${_kwh(kwh)} בשעות הזולות';
  @override
  String tipScheelt(String x) =>
      'חוסך בערך $x בכל פעם.';
  @override
  String goedkoopWeek(int n) =>
      'השבוע ${_paamim(n)} בשעות הזולות';
  @override
  String tipsAantal(int n) =>
      'טיפים שבוצעו: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'זול: ${_ltr(uren)}${weekend ? ', כל סוף השבוע' : ''}${zondag ? ', כל יום ראשון' : ''}${feestdagen ? ' ובחגים' : ''}';
  @override
  String get huisNieuweCode =>
      'יצירת קוד קישור חדש';
  @override
  String get huisNieuweCodeVraag =>
      'כדאי לעשות זאת אם הקוד נמצא אצל מישהו שלא אמור לראות את ההפעלות שלך, למשל בטלפון ישן. אחר כך הטלפון הזה משתמש רק בקוד החדש. כדאי לבקש משאר בני הבית להזין את הקוד החדש פעם אחת בקרוב: עד אז מי שיש לו את הקוד הישן עדיין רואה את מה שהם משתפים.';
  @override
  String get huisNieuweCodeKnop =>
      'יצירת קוד חדש';
  @override
  String get huisNieuweCodeGemaakt =>
      'נוצר קוד חדש. אפשר לשלוח אותו לשאר בני הבית.';
  @override
  String get huisVerhuisd =>
      'מישהו מבני הבית יצר קוד חדש. צריך לבקש את הקוד החדש ולהזין אותו למטה.';
  @override
  String get huisOpnieuwKoppelen =>
      'אחרי שחזור מגיבוי הטלפון הזה כבר לא מקושר. צריך לקשר אותו מחדש.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'ההתראה מתוזמנת ל-$tijd.',
        DayNote.sent => 'ההתראה נשלחה ב-$tijd.',
        DayNote.heldBack => 'ההתראה של $tijd עוד לא הגיעה: Android מעכב אותה.',
        DayNote.off => 'אין התראה: התראת הבוקר כבויה.',
        DayNote.quiet => 'אין התראה: ההתראות מושהות.',
        DayNote.noForecast => 'אין התראה: עדיין לא הייתה תחזית.',
        DayNote.trialOver => 'אין התראה: תקופת הניסיון הסתיימה.',
        DayNote.trialNotStarted => 'אין התראה: תקופת הניסיון עוד לא התחילה.',
        DayNote.otherZone => 'אין התראה: הטלפון היה באזור זמן אחר.',
        DayNote.noGoodMoment => 'אין התראה: אין רגע טוב עם שמש.',
        DayNote.rhythm => 'אין התראה: זה לא אחד הימים הכי שמשיים שלך.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'אין התראה: אותה שמש כמו בימים הקודמים, שעליהם כבר נשלחה התראה.',
        DayNote.notRun => 'אין התראה: לאפליקציה לא הייתה הזדמנות לתכנן.',
      };
  @override
  String get meldingPerDag => 'לפי יום';
  @override
  String get checkAllesGoed => 'בטלפון הזה הכול מוכן להתראה.';
  @override
  String get fixMeldingen => 'הפעלת התראות';
  @override
  String get fixBatterij => 'פתיחת הגדרת הסוללה';
  @override
  String fixUitleg(String merk) => 'עזרה עבור $merk';
  @override
  String zonKwh(String kwh) => '${_kwh(kwh)} מהשמש שלך';
  @override
  String planScheelt(String money) => 'התוכנית הזו חוסכת לך בערך $money';
  @override
  String get overzichtTitel =>
      "החיסכון שלך";
  @override
  String get dezeWeek => 'השבוע';
  @override
  String get dezeMaand => 'החודש';
  @override
  String get sindsBegin => 'מאז ההתחלה';
  @override
  String waardVanaf(String money, int year) =>
      'כשהמונה נטו יסתיים ($year), אותה כמות של שמש משלך תהיה שווה בערך $money. מה שעושים עד אז עדיין נכלל במונה נטו.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'הערכה: כמה כל הפעלה צורכת בערך. כסף: החשמל הנוסף מהשמש שלך, כפול כמה קוט״ש ממנו שווה יותר מקוט״ש שמוחזר לרשת.'
      : 'הערכה: כמה כל הפעלה צורכת בערך.';
  @override
  String get overzichtSamen =>
      'השבוע והחודש כוללים את כל משק הבית. מאז ההתחלה: רק ההפעלות שלך.';
  @override
  String get voorwaarden => 'תנאים';
  @override
  String get koopGeldTerug =>
      "לא מרוצים? עד 14 יום אחרי הקנייה אפשר לקבל את הכסף בחזרה.";
  @override
  String get ogVraag =>
      "אין חיבור לרשת החשמל (בית, בקתה, סירה, קרוואן)";
  @override
  String get ogVraagUitleg =>
      'לבקתה, סירה, קרוואן או בית עם פאנלים וסוללה בלבד. האפליקציה סופרת אז בקוט״ש ובסוללה, לא בכסף.';
  @override
  String get ogTitel => 'אוף־גריד וסוללה';
  @override
  String ogKort(String kwh, int pct) =>
      'סוללה ${_ltr('$kwh\u00A0kWh')}, ${percent(pct)} שמישים';
  @override
  String get ogBatterijKwh => 'מה גודל הסוללה שלך?';
  @override
  String get ogBatterijKwhHint =>
      'וולט × אמפר־שעה ÷ 1000. למשל: ${_ltr('12\u00A0V × 200\u00A0Ah = 2.4 kWh')}.';
  @override
  String get ogSoort => 'סוג הסוללה';
  @override
  String get ogLithium => 'ליתיום (LiFePO4)';
  @override
  String get ogLood => 'עופרת־חומצה, AGM או ג׳ל';
  @override
  String ogBruikbaar(int pct) => 'שימוש של עד ${percent(pct)} מהסוללה';
  @override
  String get ogBruikbaarUitleg =>
      'סוללת עופרת נשחקת הרבה יותר מהר אם מרוקנים אותה מתחת לחצי. היא נשחקת גם אם היא לא מתמלאת עד הסוף במשך זמן רב. לכן כדאי לטעון אותה מדי פעם עד הסוף.';
  @override
  String get ogVerbruik => 'צריכה יומית בלי מכשירים גדולים';
  @override
  String get ogVerbruikUitleg =>
      'מקרר, תאורה, משאבה, טעינה והממיר עצמו. לא מכונת הכביסה: אותה האפליקציה מתכננת.';
  @override
  String get ogSchatten => 'עזרה בהערכה';
  @override
  String ogApparaat(int n) => 'מכשיר $n';
  @override
  String get ogWatt => 'וואט';
  @override
  String get ogUren => 'שעות ביום';
  @override
  String ogSchatting(String kwh) => 'יחד ${_kwh(kwh)} ליום';
  @override
  String get ogOmvormer => 'כמה וואט הממיר שלך יכול לספק?';
  @override
  String get ogOmvormerUitleg =>
      'זה כתוב על לוחית הנתונים. אפשר להשאיר ריק אם לא ידוע.';
  @override
  String get ogWaarschuw => 'להזהיר אותי בערב שלפני יום עם מעט חשמל';
  @override
  String get ogKaartTitel => 'הסוללה שלך';
  @override
  String ogNu(int pct) => 'עכשיו ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'הערב ${approxPercent(pct)}' : 'מחר בערב ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      'נשאר ${isToday ? 'היום' : 'מחר'}: ${_kwh(kwh)} לכביסה.';
  @override
  String ogGenoeg({required bool isToday}) =>
      'מספיק ${isToday ? 'היום' : 'מחר'} לצריכה היומית, נשאר מעט למכשירים גדולים.';
  @override
  String ogTekort({required bool isToday}) =>
      'חסר ${isToday ? 'היום' : 'מחר'}: כדאי לחסוך, או לתכנן את הגנרטור.';
  @override
  String ogGrijsVanaf(int weekday) =>
      '${_pre('מ', weekdagLang(weekday))} יהיה מעט חשמל. עדיף לכבס קודם.';
  @override
  String get ogGeschat =>
      'הערכה: האפליקציה לא יודעת כמה הסוללה שלך מלאה.';
  @override
  String get ogStandKnop => 'כמה היא מלאה עכשיו?';
  @override
  String get ogStandVraag => 'כמה הסוללה שלך מלאה עכשיו?';
  @override
  String get ogStandUitleg => 'אפשר לבדוק בצג הסוללה או בממיר.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      '${isToday ? 'היום' : 'מחר'} לא נכנס בסוללה: $names.';
  @override
  String ogTeZwaar(String names) => 'חזק מדי בשביל הממיר שלך: $names.';
  @override
  String get ogKoudeWas =>
      "כביסה קרה לא מחממת את המים וצריכה הרבה פחות חשמל.";
  @override
  String get ogMeldingTitel => 'מחר יהיה מעט חשמל';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'הסוללה שלך כנראה תתרוקן מחר בסביבות $tijd. כדאי לחסוך, או לתכנן את הגנרטור.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) => empty
      ? 'הסוללה שלך כנראה תתרוקן מחר. כדאי לחסוך, או לתכנן את הגנרטור.'
      : 'הסוללה שלך תרד מחר ל${approxPercent(pct)}. כדאי לחסוך.';
  @override
  String get prijsKop => 'חוזה דינמי';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'הזמן הזול ביותר${nacht ? ' (הלילה)' : ''}: ${_ltr(venster)} ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'החשמל יקר ${isToday ? 'היום' : 'מחר'} ${_ltr(venster)}.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "מחיר הבורסה מתחת לאפס ${isToday ? "היום" : "מחר"} מ-$van עד $tot. אז החשמל הכי זול ביום. מה שצריך לפעול בכל מקרה, כדאי להפעיל אז.";
  @override
  String prijsNegatiefNu(String tot) =>
      "מחיר הבורסה מתחת לאפס עכשיו, עד $tot. עכשיו החשמל הכי זול ביום. מה שצריך לפעול בכל מקרה, כדאי להפעיל עכשיו.";
  @override
  String get prijsBron =>
      'מחירי בורסה (חוזה דינמי): \u2066Energinet (www.energidataservice.dk), CC BY 4.0\u2069. האפליקציה מדרגת אותם לפי יום.';
  @override
  String get schattingLabel =>
      "הערכה";
  @override
  String get schattingLabelUitleg =>
      "הערכה, לא מחיר הבורסה. יש להקיש להסבר.";
  @override
  String get schattingUitlegTitel =>
      "כך אנחנו מכינים את ההערכה הזאת";
  @override
  String get schattingKopEigen =>
      "חישוב משלנו";
  @override
  String get schattingKopHoe =>
      "איך אנחנו מחשבים";
  @override
  String get schattingKopGoed =>
      "כמה טובה ההערכה?";
  @override
  String get schattingKopBronnen =>
      "מקורות";
  @override
  String get schattingKopNiet =>
      "במה אנחנו לא משתמשים";
  @override
  String get schattingEigen =>
      "המחירים לפי שעה באפליקציה הם הערכה ש-SunMoment מכינה בעצמה. זה לא מחיר הבורסה האמיתי, והמחיר האמיתי יכול להיות שונה. לכן בהערכה לא מוצג סכום של כמה עולה לך קוט״ש.";
  @override
  String get schattingMethodeNu =>
      "בורסת החשמל מפרסמת כל יום את המחירים לפי שעה של מחר. לאפליקציה אין את המחירים האלה למדינה שלך, ולכן אנחנו מחשבים אותם בעצמנו. אנחנו מתחילים ממחירי הבורסה של מדינות שכנות, כפי ש-Energinet מפרסמת אותם ברישיון פתוח, ומתקנים אותם לפי תחזיות של רוח, שמש וצריכת חשמל בגרמניה ובדנמרק.";
  @override
  String get schattingMethodeVooruit =>
      "לימים שעדיין אין להם מחיר, אנחנו מחשבים מראש. אנחנו מסתכלים רק על המחירים האמיתיים של הימים האחרונים באזור הזה, ועל היום והשעה. כאן אנחנו לא משתמשים בתחזיות מזג אוויר. ככל שהיום רחוק יותר, ההערכה פחות בטוחה.";
  @override
  String schattingFout(String cent) =>
      "בממוצע ההערכה הייתה רחוקה מהמחיר האמיתי בכ-$cent סנט לקוט״ש.";
  @override
  String schattingTop3(int n) =>
      "אם מסתכלים על 3 השעות הזולות ביותר ביום, ההערכה צדקה בממוצע ב-$n מתוך 10.";
  @override
  String schattingBand(int n) =>
      "לפעמים מוצג טווח: „כנראה בין … ל־…”. ב-$n מתוך 10 מקרים המחיר האמיתי היה בתוך הטווח הזה.";
  @override
  String get schattingNietTeMeten =>
      "אנחנו לא יכולים למדוד את זה למדינה שלך עצמה, כי אין לנו את המחיר האמיתי. לכן אנחנו מודדים באזורים דומים שבהם אנחנו יודעים את המחיר האמיתי. במדינה שלך ההערכה יכולה להיות רחוקה יותר.";
  @override
  String get schattingAchterafGemeten =>
      "אנחנו מודדים את זה בהשוואה של ההערכה למחיר האמיתי בדיעבד.";
  @override
  String schattingGemetenOp(String waar) =>
      "נמדד ב: $waar.";
  @override
  String get schattingZekerHoog =>
      "רמת ודאות: גבוהה.";
  @override
  String get schattingZekerMiddel =>
      "רמת ודאות: בינונית. כדאי להשתמש בהערכה ככיוון, לא כהבטחה.";
  @override
  String get schattingZekerLaag =>
      "רמת ודאות: נמוכה. כדאי להשתמש בהערכה רק ככיוון גס.";
  @override
  String schattingBijgewerkt(String datum) =>
      "המספרים האלה עודכנו ב-$datum.";
  @override
  String get schattingBronnenUitleg =>
      "ההערכה היא עבודה שלנו, מנתונים פתוחים. עיבדנו את הנתונים האלה. יוצרי הנתונים לא הכינו את ההערכה ולא אישרו אותה.";
  @override
  String get schattingNiet =>
      "שום דבר עליך לא נשלח: האפליקציה מורידה רק את הקובץ של אזור המחיר שלך, והוא זהה לכל מי שגר שם. כמו בכל בקשה, השרת רואה את כתובת ה-IP שלך (פרטים בהצהרת הפרטיות). אנחנו לא משתמשים בנתונים בתשלום מבורסת החשמל, רק בנתונים פתוחים עם רישיון או עם אישור בכתב.";
  @override
  String get schattingTwijfel =>
      "במקרה של ספק, אפשר לבדוק באפליקציה של ספק החשמל שלך: שם מופיע המחיר האמיתי שלך.";
  @override
  String get schattingWebsite =>
      "הסבר נוסף באתר שלנו";
  @override
  String get schattingNietBeschikbaar =>
      "כרגע אין הערכה של המחיר לפי שעה לאזור שלך. האפליקציה לא משתמשת אז במחירים לפי שעה.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "באזורים שדומים לשלך, ההערכה הייתה רחוקה בממוצע מהמחיר האמיתי בבורסה בכ-$cent סנט לקוט״ש.";
  @override
  String schattingTop3Vooruit(int n) =>
      "קשה לדעת כמה ימים מראש אילו שעות בדיוק יהיו הזולות ביותר. מתוך 3 השעות הזולות ביותר ביום, ההערכה צדקה בממוצע רק ב-$n מתוך 10, בערך באותה תדירות כמו כשפשוט מסתכלים על השבוע הקודם. ההערכה אומרת בעיקר אם יום יהיה זול או יקר.";
  @override
  String get schattingAchtervoegsel =>
      " (הערכה)";
  @override
  String get uurprijzenNzOpDeDag =>
      "בניו זילנד המחירים לפי שעה מגיעים רק ביום עצמו, בדרך כלל במהלך הבוקר.";
  @override
  String get prijsBronNz =>
      "מחירים לפי שעה בניו זילנד: תחזית של Electricity Authority, CC BY 4.0. האפליקציה מדרגת אותם לפי יום.";
  @override
  String prijsBronPse(String dag) =>
      "מחירים לפי שעה בפולין: RCE של PSE S.A.‏ (raporty.pse.pl), נכון לתאריך $dag. האפליקציה עיבדה את הנתונים ומדרגת אותם לפי יום.";
  @override
  String get prijsOntarioRpp =>
      "רוב משקי הבית באונטריו משלמים תעריף קבוע לפי שעות היום. יש לבחור בזה רק אם מחיר החשמל שלך משתנה כל שעה יחד עם השוק.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'צפוי להיות זול${nacht ? ' (הלילה)' : ''}: ${_ltr(venster)} ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "מחיר הסיטונאי הצפוי מתחת לאפס ${isToday ? "היום" : "מחר"} מ-$van עד $tot. אז החשמל כנראה הכי זול ביום. מה שצריך לפעול בכל מקרה, כדאי להפעיל אז.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "מחיר הסיטונאי הצפוי מתחת לאפס עכשיו, עד $tot. עכשיו החשמל כנראה הכי זול ביום. מה שצריך לפעול בכל מקרה, כדאי להפעיל עכשיו.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'מחיר הסיטונאי הצפוי במהלך ההפעלה: בממוצע $prijs לקוט״ש. בזמן רגיל (${_ltr('$van–$tot')}) באותו יום: בממוצע $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "מחיר הסיטונאי הצפוי מתחת ל-0: ${_ltr(venster)}";
  @override
  String get prijsBronIeso =>
      "מחירים לפי שעה באונטריו: IESO. © Independent Electricity System Operator; התנאים באתר www.ieso.ca. האפליקציה מדרגת אותם לפי יום.";
  @override
  String get prijsSchattingBron =>
      'מחירים שעתיים משוערים: הערכה שלנו, לא מחיר הבורסה. מבוססת על מחירי הבורסה של מדינות שכנות (מקור: Energinet, www.energidataservice.dk) ועל תחזיות גרמניות (מקור: Bundesnetzagentur | SMARD.de), CC BY 4.0, מעובד. המחיר האמיתי עשוי להיות שונה.';
  @override
  String get prijsBronAemo =>
      'מחירי בורסה (חוזה דינמי) באוסטרליה. מקור: \u2066AEMO\u2069. האפליקציה מדרגת אותם לפי יום.';
  @override
  String tariefBedoelJe(String amount) =>
      'זה יותר מדי לקוט״ש אחד. הכוונה ל-$amount?';
  @override
  String get tariefTitel => 'מחיר החשמל שלך';
  @override
  String get tariefPrijsKort => 'מחיר חשמל לקוט״ש';
  @override
  String get tariefPrijsVraag =>
      'כמה משלמים לקוט״ש? כולל מסים ומע״מ. זה כתוב בחשבון.';
  @override
  String get tariefTerugKort => 'תשלום על ייצוא לקוט״ש';
  @override
  String get tariefTerugVraag =>
      'כמה מקבלים על כל קוט״ש שמייצאים? אם לא מקבלים כלום, להזין 0.';
  @override
  String get tariefSaldeerVraag =>
      'יש לי מונה נטו / המונה שלי מסתובב אחורה';
  @override
  String get tariefSaldeerUitleg =>
      'מה שמייצאים מקוזז מול מה שלוקחים מהרשת.';
  @override
  String get tariefSaldeerTot => 'עד סוף איזו שנה?';
  @override
  String get tariefWeetNiet => 'לא ידוע לי';
  @override
  String get btwFout =>
      "יש להזין אחוז בין 0 ל-50, למשל 18 או 9.5.";
  @override
  String get tariefFout => 'להזין סכום לקוט״ש, עם פסיק או נקודה.';
  @override
  String tariefSchatting(String gap) =>
      'הערכה למדינה שלך: קוט״ש של צריכה עצמית שווה בערך $gap יותר מקוט״ש שמייצאים.';
  @override
  String get balkonVergoedingEigenTarief =>
      'מקבלים בכל זאת תשלום על החשמל שמייצאים? אז כדאי להזין את התעריף שלך.';
  @override
  String get tariefUitnodiging =>
      'כדאי להזין את מחיר החשמל שלך כדי לראות מה זה מניב.';
  @override
  String get tariefInvullen => 'להזין מחיר חשמל';
  @override
  String get metJouwTarief => 'לפי התעריף שלך';
  @override
  String get tariefSaldeert =>
      'כל עוד יש לך מונה נטו, התזמון חוסך מעט בחשבון.';
  @override
  String get tariefGeenVerschil =>
      'לפי התעריף שלך, לצרוך חשמל בעצמך לא שווה יותר מלייצא אותו. התזמון חוסך אז מעט.';
  @override
  String maandBespaard(String money) => 'זה חסך לך בערך $money';
  @override
  String get tariefWissen => 'ניקוי';
  @override
  String maandNaam(int month) => _chodesh[month - 1];
  @override
  String maandTitel(int month) => '${maandNaam(month)} על השמש שלך';
  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'ביחד: ' : ''}${_paamim(runs)} על השמש, '
      '${_plural(days, one: 'ביום אחד', other: _pre('ב', _yamim(days)))}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'בערך ${_ltr('$kwh\u00A0kWh')} נוצלו בזמן טוב (הערכה)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'ביחד: ' : ''}${_paamim(runs)} על השמש השבוע, '
      '${_plural(days, one: 'ביום אחד', other: _pre('ב', _yamim(days)))}';
  @override
  String get kaartSluiten => 'סגירה';
  @override
  String datumKort(DateTime d) => '${d.day} ב${_chodeshKatzar[d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday)}, ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 ימים';
  @override
  String get pauzeWeek => 'שבוע';
  @override
  String get pauze2Weken => 'שבועיים';
  @override
  String get pauzeDatum => 'בחירת תאריך…';
  @override
  String pauzeTot(String datum) => 'מושהה עד $datum כולל';
  @override
  String pauzeKort(String datum) => 'מושהה עד $datum כולל';
  @override
  String pauzeVandaag(String datum) => 'ההתראות מושהות עד $datum כולל';
  @override
  String pauzeCheck(String datum) => 'ההתראות שלך מושהות עד $datum כולל.';
  @override
  String get pauzeWeerAan => 'להפעיל שוב';
  @override
  String get snelMorgenKort => 'מחר';
  @override
  String get snelMorgenLang => 'התוכנית למחר';
  @override
  String get snelDelenKort => 'שיתוף';
  @override
  String get snelDelenLang => 'שיתוף התוכנית';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'לפאנלי המרפסת שלך לא הייתה כל כך הרבה שמש מאז ${d.day} ב${maandNaam(d.month)}.'
      : 'לגג שלך לא הייתה כל כך הרבה שמש מאז ${d.day} ב${maandNaam(d.month)}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? _plural(maanden,
          one: 'לפאנלי המרפסת שלך לא הייתה כל כך הרבה שמש בחודש האחרון.',
          two: 'לפאנלי המרפסת שלך לא הייתה כל כך הרבה שמש בחודשיים האחרונים.',
          other: 'לפאנלי המרפסת שלך לא הייתה כל כך הרבה שמש ב-$maanden החודשים האחרונים.')
      : _plural(maanden,
      one: 'לגג שלך לא הייתה כל כך הרבה שמש בחודש האחרון.',
      two: 'לגג שלך לא הייתה כל כך הרבה שמש בחודשיים האחרונים.',
      other: 'לגג שלך לא הייתה כל כך הרבה שמש ב-$maanden החודשים האחרונים.');
  @override
  String get perWeekKop => 'בשבוע';
  @override
  String get perWeekGeleerd => 'בתדירות הזו הפעלת אותם.';
  @override
  String get kloptGisteren => 'התחזית של אתמול הייתה נכונה?';
  @override
  String get weetJePrecies => 'יודעים את המספר המדויק? להזין קוט״ש';
  @override
  String get nietPerWeek => 'אף פעם';
  @override
  String zetTimerOp(String uren) => 'לכוון את הטיימר ${_pre('ל', uren)}';
  @override
  String klaarRondZin(String tijd) => 'סיום בסביבות $tijd.';
  @override
  String startZelfRond(String tijd) => 'התחלה אוטומטית בסביבות $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'לכוון את ${_plural(n, one: 'הטיימר', other: 'הטיימרים')} '
      '${vanaf == null ? 'מחר בבוקר' : 'מחר, החל מ-$vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'התוכנית שלך ${isToday ? 'להיום' : 'למחר'}';
  @override
  String get kiesEerstTimer => 'קודם לבחור את הטיימר';
  @override
  String voorstelLabel(String namen) => 'מוצע: $namen';
  @override
  String opbrengstNogDagen(int n) => _plural(n, one: 'נשמר. עוד יום אחד והתחזית תתאים את עצמה לפאנלים שלך.', other: 'נשמר. עוד ${_yamim(n)} והתחזית תתאים את עצמה לפאנלים שלך.');
  @override
  String get opbrengstLeert => 'נשמר. התחזית מתאימה את עצמה לפאנלים שלך.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'האפליקציה מצפה עכשיו ל-${percent(pct)} ${lager ? 'פחות' : 'יותר'}. היא למדה את זה ${dagen < 3 ? 'מ${_yamim(dagen)}' : 'מ-${_yamim(dagen)}'} שהזנת.';
  // begin il
  @override
  String get ilTitel =>
      'למידה מהממיר שלך';
  @override
  String get ilUitleg =>
      'בערב האפליקציה קוראת כמה חשמל הפאנלים שלך הפיקו באותו יום. כך התחזית מתאימה יותר ויותר לגג שלך. המכשיר צריך למדוד את כל הפאנלים שלך.';
  @override
  String get ilWacht =>
      'עוד לא נמדד יום שלם. כדאי לפתוח את האפליקציה שני ערבים ברצף, אחרי השקיעה ובבית.';
  @override
  String ilControle(int n) =>
      'ימים שנמדדו: $n מתוך 5. אחר כך האפליקציה לומדת מהם.';
  @override
  String ilAnders(String paneel) =>
      'המדידה רחוקה מאוד ממה שהאפליקציה מצפה לו. לכן האפליקציה לא לומדת ממנה. האם המכשיר מודד את כל הפאנלים שלך? האם הפרטים שלך תחת „$paneel” נכונים?';
  @override
  String ilLeert(int n) =>
      'האפליקציה לומדת מהפאנלים שלך. ימים שנמדדו: $n.';
  @override
  String get ilWeg =>
      'הימים שנמדדו נמחקו. מה שהזנת בעצמך נשאר.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'האפליקציה מצפה עכשיו ל-${percent(pct)} ${lager ? 'פחות' : 'יותר'}. היא למדה את זה מהייצור שנמדד אצלך.';
  @override
  String get ilFactorGoed =>
      'התחזית תואמת לייצור שנמדד אצלך.';
  @override
  String ilMarge(int pct) =>
      'ב-4 מתוך 5 ימים הפאנלים שלך הפיקו לכל היותר ${percent(pct)} יותר או פחות מהצפוי.';
  @override
  String ilWaakhond(String titel) =>
      'האם „$titel” פועל? אז נספר גם מה שהאפליקציה מודדת בעצמה. מה שהזנת בעצמך קודם.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'התחזית תואמת למה שהזנת (${_yamim(dagen)}).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'כדאי לנצל את ${isToday ? 'היום' : 'מחר'}: אחריו כנראה '
      '${switch (n) { 2 => 'יומיים', 3 => 'שלושה ימים', _ => 'כמה ימים' }} עם הרבה פחות שמש.';
  @override
  String get grijsNa => ' אחר כך פחות שמש.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'בשבוע: $lijst.${geleerd ? ' בתדירות הזו הפעלת אותם.' : ''}';
  @override
  String get voorstelAanpassen => 'עריכה';
  @override
  String get hoeVaakPerWeek => 'כמה פעמים בשבוע כל מכשיר פועל?';
  @override
  String get geenVoorstel => 'אין הצעה';
  @override
  String heroTimerNu(String namen) => 'לכוון טיימר עכשיו: $namen';
  @override
  String heroAanNu(String namen) => 'להפעיל עכשיו: $namen';
  @override
  String get statusTimerNu => 'לכוון טיימר עכשיו';
  @override
  String get statusAanNu => 'להפעיל עכשיו';
  @override
  String get timerGezet => 'כיוונתי טיימר';
  @override
  String timerGezetRond(String tijd) =>
      'הטיימר כוון · התחלה בסביבות $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => 'הטיימר של $apparaat כוון';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'צפוי ${isToday ? 'היום' : 'מחר'}: ${_kwh(kwh)} מהגג שלך';
  @override
  String get koopGratis => 'נשאר בחינם: הרגע השמשי ביותר של היום.';
  @override
  String get koopOok => 'רכישה חד־פעמית מוסיפה גם:';
  @override
  List<String> get koopPunten => const [
        'התוכנית שלך עם הגדרות הטיימר',
        'התראות',
        'מחר והימים הקרובים',
        'הווידג׳ט',
        'רכב ודוד',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat: הפעלתי';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '$apparaat: כיוון הטיימר נרשם.'
          : '$apparaat: ההפעלה נרשמה.';
  @override
  String aangezetOm(String tijd) => 'הופעל ${_pre('ב', tijd)}';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => 'ההפעלה של $apparaat סומנה';
  @override
  String get opbrengstFout => 'להזין מספר, למשל 12.5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "אתמול האפליקציה ציפתה ל-${_ltr(verwacht)}.";
  @override
  String get opbrengstTeHoog =>
      "זה יותר ממה שהפאנלים יכולים לתת ביום אחד. כתוב ${_ltr('Wh')}? אז צריך לחלק ב-${_ltr('1000')}.";
  @override
  String andereTijdzone(String plaats) =>
      'השעות לפי השעון של $plaats. ההתראות מושהות כל עוד הטלפון באזור זמן אחר.';
  @override
  String zonweekBespaard(String money) => 'נחסך מאז ההתחלה: בערך $money';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'מ-$year זה יחסוך לך בערך $money';
  @override
  String get waakhond => 'שומר הייצור';
  @override
  String get waakhondUnknown =>
      'עדיין אין מספיק נתונים. כדאי להזין מדי פעם את הייצור היומי, והאפליקציה תשים לב אם הפאנלים מספקים את מה שהם אמורים.';
  @override
  String waakhondHealthy(int pct) =>
      'הפאנלים שלך מספקים בערך ${percent(pct)} ממה שהאפליקציה מצפה. נראה תקין.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'הפאנלים שלך מספקים בערך ${percent(pct)} ממה שהאפליקציה מצפה: קצת פחות מהרגיל. כדאי לשים לב (צל, לכלוך?).';
  @override
  String waakhondCheck(int pct) =>
      'כבר זמן מה הפאנלים שלך מספקים רק בערך ${percent(pct)} ממה שהאפליקציה מצפה. כדאי לבדוק את המערכת: להסתכל באפליקציה של הממיר ולהתקשר למתקין כל עוד האחריות בתוקף.';
  @override
  String get voerOpbrengstIn => 'להזין את הייצור של אתמול';
  @override
  String get opbrengstVraag => 'כמה קוט״ש הראתה אפליקציית הממיר לאתמול?';
  @override
  String get opbrengstVeld => 'הייצור של אתמול';
  @override
  String get waakhondUitlegTitel => 'מה השומר עושה?';
  @override
  String get waakhondUitleg =>
      'כל יום האפליקציה מחשבת כמה חשמל הפאנלים שלך אמורים לייצר.\n\nמדי פעם אפשר להזין מה שאפליקציית הממיר מראה. השומר משווה אז בין שני המספרים. רק ימים עם מספיק שמש נספרים.\n\nאחרי שהזנת לפחות 5 ימים כאלה, השומר משווה את הממוצע של הימים האחרונים שהזנת (20 לכל היותר) למה שהיה צפוי. התוצאה מופיעה כאן במסך „היום”. אם היא נמוכה מדי באופן ברור, ייתכן שמשהו לא בסדר: ממיר שנופל שוב ושוב, פאנל פגום, לכלוך או צל חדש.\n\nהאפליקציה משתמשת במה שהזנת גם כדי לכוונן את התחזית. לימים האחרונים יש המשקל הגדול ביותר.\n\nאם לא מזינים כלום, השומר לא עושה כלום.';
  @override
  String get begrepen => 'הבנתי';
  @override
  String get opslaan => 'שמירה';
  @override
  String get annuleren => 'ביטול';
  @override
  String get opbrengstBedankt => 'נשמר. השומר על זה.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'היום' : 'מחר';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day בערך ${percent(pct)} פחות בגלל החום על פאנלי המרפסת (הערכה).'
          : '$day בערך ${percent(pct)} פחות בגלל החום על הגג (הערכה).',
      ExplanationKind.heavyClouds =>
        'עננים כבדים $day: הפאנלים מספקים מעט.',
      ExplanationKind.mixedClouds =>
        '$day כנראה מעונן חלקית: השמש באה והולכת.',
      ExplanationKind.evenGrey =>
        '$day כנראה אפור אחיד (ערפל או שכבת עננים דקה): הפאנלים מפיקים פחות כל היום.',
      ExplanationKind.clearCool =>
        'בהיר וקריר מספיק — תנאים מעולים לפאנלים שלך.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: שמיים בהירים, אבל בעונה הזו השמש נמוכה מדי בשביל פאנלי המרפסת שלך.'
          : '$day: שמיים בהירים, אבל בעונה הזו השמש נמוכה מדי בשביל הגג שלך.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'היום שמשי' : 'שמשי חלקית'}: ${_ltr(window)}';
  @override
  String get tikVoorPlan => ' להקיש לתוכנית המלאה.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'מחר שמשי' : 'מחר שמשי חלקית'}: ${_ltr(window)}';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: לכוון הערב את הטיימר ${_pre('ל', uren)}. כך הסיום יהיה מחר בסביבות $tijd.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: לכוון הערב את הטיימר ${_pre('ל', uren)}. כך ההתחלה תהיה מחר בסביבות $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: לכוון הערב את שעת הסיום ל-$tijd.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: להפעיל מחר ${_pre('ב', tijd)}.';
  @override
  String avondTeVer(String name) =>
      '$name: רחוק מדי בשביל הטיימר — לכוון מחר בבוקר.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: רחוק מדי בשביל הטיימר — לכוון החל מ-$tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'מעט שמש היום' : 'מעט שמש מחר';
  @override
  String get widgetOud => 'לפתוח את SunMoment לתוכנית חדשה';
  @override
  String widgetBijgewerkt(String tijd) => 'עודכן $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'עודכן ${opDag(weekday)} בשעה \u2066$tijd\u2069';
  @override
  String get widgetPinTitel => 'להוסיף את SunMoment למסך הבית';
  @override
  String get widgetPinUitleg => 'לראות את התוכנית של היום בלי לפתוח את האפליקציה.';
  @override
  String get widgetPinKnop => 'הוספת ווידג׳ט';
  @override
  String get nietNu => 'לא עכשיו';

  @override
  String get feedbackTitel => 'משוב ועזרה';
  @override
  String get feedbackRij => 'שליחת הודעה אלינו';
  @override
  String feedbackNaar(String email) => 'כתובת המייל שלנו: $email';
  @override
  String get feedbackUitleg =>
      'משהו לא בסדר, או שיש רעיון? ההודעה נשלחת דרך אפליקציית המייל או ההודעות שלך. אפשר לכתוב בעברית.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'משהו לא תקין',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'רעיון',
    FeedbackKind.melding => 'ההתראה לא מגיעה',
    FeedbackKind.anders => 'משהו אחר',
  };
  @override
  String get feedbackBericht => 'ההודעה שלך';
  @override
  String get feedbackTechInfo => 'לצרף מידע טכני';
  @override
  String get feedbackTechUitleg =>
      'עוזר לתקן בעיות. בלי שם ובלי כתובת, אבל עם המקום וההגדרות שלך: למטה רואים בדיוק מה מצורף. אפליקציית הדואר שולחת בכל זאת את כתובת הדוא״ל שלך.';
  @override
  String get feedbackVersturen => 'שליחה';
  @override
  String get feedbackKopieer => 'העתקה';
  @override
  String get feedbackGekopieerd => 'הועתק. אפשר להדביק במייל או בהודעה.';
  @override
  String get feedbackGeenApp =>
      'לא נמצאה אפליקציה לשליחה. הטקסט הועתק; אפשר להדביק אותו במייל או בהודעה.';
  @override
  String get feedbackGeenAppVraag =>
      'לא נמצאה אפליקציה לשליחה. להעתיק את הטקסט כדי להדביק אותו בעצמך במייל או בהודעה?';
  @override
  String get techInfoKop => 'מידע טכני (אפשר למחוק)';
  @override
  String get beoordeel => 'לדרג את SunMoment';
  @override
  String get checkTitel => 'בדיקת התראות';
  @override
  String checkToestemming(bool ok) => ok
      ? 'ההתראות של SunMoment פועלות'
      : 'ההתראות של SunMoment כבויות';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'הקטגוריה „$naam” פועלת'
      : 'הקטגוריה „$naam” כבויה ב-Android';
  @override
  String get checkBatterijOfStop =>
      "חיסכון בסוללה עלול לחסום את ההתראה. או שעצרת בכוח את SunMoment בהגדרות הטלפון? אז ההתראות המתוכננות נמחקות עד שפותחים שוב את האפליקציה.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'סוללה: ללא הגבלה'
      : 'חיסכון בסוללה עלול לחסום את ההתראה';
  @override
  String checkGepland(bool ok) => ok
      ? 'התראת הבוקר הבאה מתוזמנת'
      : 'אין התראת בוקר מתוזמנת. זה רגיל כשיש מעט שמש, או כשזה לא אחד הימים השמשיים ביותר שלך.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'האפליקציה עוד לא התעדכנה מעצמה. זה קורה תוך יום.'
      : 'עדכון אוטומטי אחרון: $tijd';
  @override
  String get openAppInstellingen => 'לפתוח את הגדרות האפליקציה';

  @override
  String weetjesTitel(Country c) => 'טוב לדעת';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('להפעיל מכשירים אחד אחרי השני', 'מכונות כביסה ומדיחים צורכים הכי הרבה חשמל בזמן החימום. אחד אחרי השני, יותר מזה נכנס בחשמל הסולארי שלך.');
  static const _weetje2 = ('סוללה ביתית: קודם לחשב', 'לסוללה לוקח לרוב שנים רבות להחזיר את עצמה. כדאי לחשב לפי הצריכה שלך.');
  static const _weetje3 = ('להפעיל את המייבש רק כשמישהו בבית', 'מומחי בטיחות ממליצים לא להפעיל את המייבש כשאין אף אחד בבית. כדאי להתקין גלאי עשן בחדר שבו הוא נמצא.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'המונה נטו מסתיים בבת אחת ב-1 בינואר 2027',
        'אין הפסקה הדרגתית. מאותו יום, חשמל לצריכה עצמית שווה הרבה יותר מחשמל שמחזירים לרשת.',
      ),
      (
        'חוזה קבוע בדרך כלל לא שומר על המונה נטו',
        'מ-2027 משלמים מס אנרגיה ומע״מ על כל החשמל מהרשת, גם עם חוזה קבוע. רק אם החוזה שלך מבטיח במפורש מונה נטו, זה אולי שונה. כדאי לקרוא אותו.',
      ),
      (
        'מ-2027: צריכה עצמית שווה בערך \u2066€0.22⁠–⁠0.30\u2069 לקוט״ש',
        'החזרה לרשת כמעט לא מניבה נטו ברוב החוזים הקבועים: 0 עד 3 סנט לקוט״ש.',
      ),
      (
        'לא לכבות את הפאנלים',
        'עם חוזה קבוע זה לא משתלם. רק עם חוזה דינמי, במחירים שליליים, זה יכול להיות הגיוני.',
      ),
      (
        'סוללה ביתית בדרך כלל (עדיין) לא משתלמת',
        'היא מחזיקה לרוב בערך 10 שנים, אבל ההחזר יכול לקחת 15 שנה ויותר. אין סבסוד.',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'הרשת עמוסה ביותר בין \u206616:00⁠–⁠21:00\u2069',
        'הממשלה מבקשת להשתמש בפחות חשמל בשעות האלה. תאורה, מחשב נייד, טלוויזיה ובישול אינם בעיה.',
      ),
      (
        'פאנלים על הגג: בדרך כלל בלי היתר',
        'הפאנלים צריכים להיות באותו שיפוע כמו הגג. לפעמים בכל זאת צריך היתר, למשל אם התוכנית המקומית לא מאפשרת. הרשות המקומית יודעת.',
      ),
      (
        'לרשום את הפאנלים הסולאריים',
        'זו חובה לפי חוק, והרישום נעשה ב-energieleveren.nl. חברת הרשת צריכה את המידע הזה.',
      ),
      (
        'לרשום גם את הסוללה הביתית',
        'הסוללה מחוברת לרשת והספקה \u20660.8\u00A0kW\u2069 או יותר? אז לרשום אותה בעצמך ב-energieleveren.nl.',
      ),
      (
        'פאנלים סולאריים על הבית: 0% מע״מ',
        'גם על ההתקנה אין מע״מ. פאנלים עם כמה תפקידים, כמו פאנלי PVT, קולטי שמש או פאנלים בחלונות, הם עם 21% מע״מ.',
      ),
      (
        'מע״מ על חשמל שמוחזר לרשת: בדרך כלל אין מה לעשות',
        'מי שמחזיר חשמל לרשת נחשב רשמית עוסק לצורכי מע״מ. בלי מספר מע״מ ועם פאנלים של עד \u206615,000\u2069 ואט שיא, אין צורך לעשות דבר.',
      ),
      (
        'מאי הוא החודש הכי שמשי',
        'במאי השמש זורחת בהולנד בממוצע 223 שעות, יותר מבכל חודש אחר.',
      ),
      (
        'בדצמבר פי עשרה פחות שמש מאשר ביוני',
        'לאורך יום שלם, קרינת השמש בדצמבר היא רק עשירית מזו של יוני. לכן בחורף הפאנלים מייצרים הרבה פחות חשמל.',
      ),
      (
        'בחוף המערבי יש הכי הרבה שמש',
        'גם באיי ואדן המערביים. כשהרוח נושבת מהים, מי הים הקרים גורמים לפחות ענני ערימה.',
      ),
      (
        'בקיץ השמש הכי חזקה בסביבות אחת וחצי',
        'לא בשעה שתים עשרה: בהולנד בקיץ השמש הכי גבוהה בסביבות אחת וחצי. אז היא הכי חזקה.',
      ),
      (
        'ב-2025 היה מחיר החשמל שלילי במשך 581 שעות',
        'זה היה בבורסת החשמל, כ-7% מהשנה. הסיבה: יותר חשמל סולארי ורוח מהנדרש, בימים של שמש ורוח באביב ובקיץ.',
      ),
      (
        'מדיח כלים: לבחור בתוכנית eco',
        'היא ארוכה יותר, אבל צורכת יותר מ-25% פחות חשמל מהתוכנית הרגילה. להפעיל תמיד מלא במקום שלושה רבעים חוסך עוד כמעט 20%.',
      ),
    ],
    Country.be => const [
      (
        'החזרה לרשת מניבה מעט',
        'מקבלים רק כמה סנטים לכל קוט״ש שמכניסים לרשת. חשמל מהרשת עולה בקלות 25 סנט ויותר. שימוש בחשמל הסולארי שלך חוסך הכי הרבה.',
      ),
      (
        'תעריף הספק: להימנע משיאים גדולים',
        'בכל חודש מפעיל הרשת מודד את רבע השעה שבה לוקחים הכי הרבה חשמל מהרשת. משלמים לפי הממוצע של שיאי החודשים האלה על פני 12 חודשים, לפחות \u20662.5 kW\u2069. להפעיל מכשירים אחד אחרי השני, לא ביחד.',
      ),
      (
        'שעות רשת זולות מ-11:00 עד 17:00',
        'מאז 2026 בתעריף יום/לילה יש שעות זולות כל יום מ-11:00 עד 17:00, נוסף על הלילה. זה מתאים לשעות השמש.',
      ),
      (
        'מערכות ישנות: מונה שמסתובב אחורה עד 2030',
        'מערכות של עד \u206610 kW\u2069 מלפני 2024 שומרות על זה עד סוף 2030, גם עם מונה דיגיטלי. בשבילן התזמון מניב מעט עכשיו. למערכות חדשות או גדולות יותר אין את זה.',
      ),
      (
        'פאנלים לשקע: להישאר מתחת ל-800 וואט',
        'מתחת ל-800 וואט ועם מונה דיגיטלי לא צריך להירשם. עם מונה ישן חייבים להודיע ל-Fluvius תוך 30 יום.',
      ),
      (
        'לבדוק את הצריכה ב-Mijn Fluvius',
        'עם מונה דיגיטלי רואים שם, לפי רבע שעה, מה לוקחים מהרשת ומה מחזירים אליה.',
      ),
      (
        'בריסל: תעריפי רשת חדשים ב-2028 וב-2030',
        'מ-1 בינואר 2028 חלק מדמי הרשת תלוי בהספק שעומד לרשות הבית, לא בשעה שבה צורכים חשמל. מ-1 בינואר 2030 יש שלושה גושים: שיא \u206617:00\u2060–\u206022:00\u2069, יום \u206607:00\u2060–\u206017:00\u2069, לילה \u206622:00\u2060–\u206007:00\u2069.',
      ),
      (
        'תעריף הלילה הבלעדי מסתיים ב-1 בינואר 2028',
        'אז מסתיים לגמרי תעריף הלילה הבלעדי לדוד חשמל או לחימום אגירה, וגם האות שמפעיל אותם. עד אז הרשת מפעילה דוד כזה: הוא לא צריך טיימר.',
      ),
      _weetje2,
      (
        'להפעיל את המייבש כשנמצאים בבית',
        'כך ממליצים כבאי האש. חשוב שיהיה גלאי עשן תקין.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'החודש השמשי ביותר הוא יולי, לא יוני',
        'ביוני הימים הכי ארוכים, אבל ביולי השמש זורחת בממוצע הכי הרבה. כך מודד המכון המטאורולוגי הבלגי (KMI) באוקל.',
      ),
      (
        'חוזה דינמי: מחיר לכל רבע שעה',
        'בחוזה דינמי מחיר החשמל משתנה כל רבע שעה. המחירים של מחר ידועים יום מראש. צריך מונה דיגיטלי.',
      ),
      (
        'דוד עם משאבת חום: מים חמים מהשמש',
        'דוד עם משאבת חום צורך הרבה פחות חשמל מדוד חשמלי רגיל. כדאי שיחמם את המים כשהפאנלים מייצרים חשמל, בסביבות הצהריים.',
      ),
      (
        'מה שמכניסים לרשת לא נספר בשיא שלך',
        'בתעריף ההספק נספר רק החשמל שלוקחים מהרשת. גם אם הפאנלים מכניסים הרבה חשמל לרשת, השיא שלך לא עולה.',
      ),
      (
        'דמי רשת ב-2027: כ-498\u00A0€ בשנה',
        'ב-2027 משק בית ממוצע בפלנדריה משלם כ-498\u00A0€ דמי רשת על חשמל, כולל מע״מ. זה 35\u00A0€ יותר מב-2026.',
      ),
      (
        'מונה דיגיטלי לכולם עד יולי 2029',
        'לכל המאוחר עד 1\u00A0ביולי 2029 צריך להחליף בפלנדריה את כל המונים הישנים במונה דיגיטלי.',
      ),
      (
        'ה-Stroomvoorspeller מראה שמש ורוח באזור שלך',
        'האתר של ממשלת פלנדריה מעריך כל שעה כמה חשמל מגיע משמש ורוח, גם לפי עירייה. יש בו גם תחזית למחר.',
      ),
      (
        'Tarif Impact: שלושה מחירים ביום',
        'עם מונה דיגיטלי אפשר לבקש מהספק את tarif Impact. הרשת זולה אז ביותר ב-\u206601:00\u2060–\u206007:00\u2069 וב-\u206611:00\u2060–\u206017:00\u2069, ויקרה ביותר ב-\u206617:00\u2060–\u206022:00\u2069.',
      ),
      (
        'גם בסוף השבוע יש שעות יקרות',
        'מאז 2026 סוף השבוע כבר לא כולו זול בתעריף יום/לילה. גם בשבת ובראשון החשמל יקר יותר ב-\u206607:00\u2060–\u206011:00\u2069 וב-\u206617:00\u2060–\u206022:00\u2069.',
      ),
      (
        'מונה דיגיטלי: בחינם, לכולם עד סוף 2029',
        'החלפת מונה ישן במונה דיגיטלי היא בחינם. עד 31\u00A0בדצמבר 2029 כל המונים בוולוניה אמורים להיות דיגיטליים.',
      ),
      (
        'בריסל: מונה חכם לפי בקשה, בלי תוספת תשלום',
        'כל משק בית בבריסל יכול לבקש מ-Sibelga להתקין מונה חכם בלי תוספת תשלום. משלמים רק על חיבור חדש או מונה נוסף.',
      ),
      (
        'בריסל: כל סוף השבוע בתעריף נמוך',
        'עם מונה יום/לילה בבריסל משלמים את התעריף הנמוך בלילה, בכל סוף השבוע ובחגים רשמיים. התעריף הגבוה חל רק בימי עבודה, במשך היום.',
      ),
    ],
    Country.de => const [
      (
        'שימוש בחשמל שלך מניב הכי הרבה',
        'מערכות קטנות חדשות מקבלות בערך 7.7 סנט לכל קוט״ש שנשלח לרשת (2026). חשמל מהרשת עולה בממוצע בערך 37 סנט. לכן כל קוט״ש של צריכה עצמית שווה הרבה יותר.',
      ),
      (
        'חוק שיא השמש: לצרוך חשמל בצהריים',
        'מאז 25 בפברואר 2025 מערכות חדשות בלי מונה חכם רשאיות לשלוח לרשת לכל היותר 60% מהספק השיא שלהן. עם מונה חכם אין תשלום כשמחירי הבורסה שליליים.',
      ),
      (
        'פאנלים למרפסת: חשמל שמחזירים כמעט לא מניב',
        'במערכות מרפסת מותר ממיר עד 800 וואט ופאנלים עד 2,000 וואט. צריך לרשום אותן ב-Marktstammdatenregister. על חשמל שהולך לרשת כמעט אף פעם לא משלמים.',
      ),
      _weetje1,
      (
        'סוללה ביתית: קודם לחשב',
        'סוללה לא משתלמת בכל בית. זה תלוי במחיר החשמל, בתשלום על החזרה ובכמה חשמל צורכים בערב.',
      ),
      (
        'להפעיל את המייבש רק כשמישהו בבית',
        'Stiftung Warentest ממליצה לא להפעיל את המייבש בלי השגחה, למשל כשלא בבית. כדאי להתקין גלאי עשן בחדר שבו הוא נמצא.',
      ),
      (
        'עמדת טעינה או משאבת חום: הרשת רשאית להגביל',
        'מפעיל הרשת רשאי להוריד את ההספק של עמדות טעינה, משאבות חום וסוללות ביתיות חדשות, אבל אף פעם לא לכבות אותם. דמי רשת זולים יותר לפי שעה אפשריים רק עם אחד מהמכשירים האלה. הם חלים אז על כל החשמל שעובר באותו מונה.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'אין מע״מ על פאנלים סולאריים וסוללה',
        'על פאנלים סולאריים על הבית או לידו לא משלמים מע״מ. זה חל גם על הממיר, ההתקנה וסוללה ביתית.',
      ),
      (
        'שוכרים או בעלי דירה: מותר לבקש פאנלים למרפסת',
        'משכיר חייב באופן עקרוני להתיר פאנלים למרפסת; מראה שונה לבדו אינו סיבה לסרב, קבע בית המשפט הפדרלי לצדק. בדירה בבעלותך גם שאר הבעלים חייבים להתיר, אך הם מחליטים איך.',
      ),
      (
        'אין מס הכנסה על החשמל הסולארי שלך',
        'מה שמכניסים פאנלים עד 30 kWp על בית צמוד קרקע פטור ממס הכנסה. זה חל גם על התשלום עבור חשמל ששולחים לרשת.',
      ),
      (
        'כל ספק חייב להציע תעריף דינמי',
        'מאז 2025 כל ספק חשמל חייב להציע תעריף דינמי. לשם כך צריך מונה חכם. מותר לבקש אותו בעצמך; תשלום חד־פעמי עד 100 אירו נחשב סביר.',
      ),
      (
        'מחיר הבורסה משתנה כל רבע שעה',
        'מאז אוקטובר 2025 בורסת החשמל קובעת מחיר לכל רבע שעה. הצעות ליום הבא צריכות להגיע עד 12:00, כך שאחר הצהריים מחירי מחר כבר ידועים.',
      ),
      (
        '573 שעות עם מחיר שלילי',
        'ב-2025 מחיר החשמל בבורסה היה שלילי במשך 573 שעות, יותר מב-2024 (457 שעות). עם תעריף דינמי אלה השעות הזולות ביותר לכביסה.',
      ),
      (
        'הרבה פחות שמש בחורף',
        'ביוני וביולי נופלים בממוצע יותר מ-160 קוט״ש של אור שמש בחודש על כל מטר רבוע, ובדצמבר פחות מ-20 קוט״ש. לכן הפאנלים שלך מייצרים בחורף הרבה פחות.',
      ),
      (
        'ימים קרים ושטופי שמש טובים לפאנלים',
        'פאנלים סולאריים עובדים ביעילות רבה יותר כשקר. יום בהיר וקר נותן לכן די הרבה חשמל.',
      ),
      (
        'כביסה קצרה לא חוסכת חשמל',
        'תוכנית קצרה חוסכת זמן, לא אנרגיה. הטמפרטורה חשובה הרבה יותר מהמשך. לכביסה רגילה כדאי לבחור בתוכנית Eco.',
      ),
      (
        'מדיח כלים: לא לשטוף קודם',
        'מדיח מלא בתוכנית Eco צורך פחות משטיפה ביד. לא לשטוף את הכלים קודם, ובטח לא במים חמים.',
      ),
      (
        '2025: שנת שיא לחשמל סולארי',
        'ב-2025 הגיעו 16% מהחשמל שיוצר בגרמניה מפאנלים סולאריים: 70.1 מיליארד קוט״ש. זה הכי הרבה בשנה שלמה מאז תחילת הספירה ב-2018.',
      ),
      (
        'לשתף את החשמל הסולארי שלך',
        'מאז 1 ביוני 2026 מפעיל הרשת חייב לאפשר לשתף חשמל מהמערכת שלך עם אחרים באזור הרשת שלו (energy sharing). את שאר החשמל הם עדיין קונים מספק.',
      ),
    ],
    Country.at => const [
      (
        'שימוש עצמי שווה בדרך כלל יותר',
        'ספקים רבים משלמים רק בערך \u20662⁠–⁠6\u2069 סנט לכל קוט״ש שמחזירים (2026). OeMAG משלמת את מחיר השוק, שנקבע מחדש בכל חודש. חשמל מהרשת עולה הרבה יותר.',
      ),
      (
        'מערכות חדשות: מותר להגביל החזרה ל-\u206670%\u2069',
        'במערכות חדשות או מורחבות מפעיל הרשת רשאי להגביל את ההחזרה לרשת ל-\u206670%\u2069 מהספק הפאנלים. בית מחזיר כך רק כ-\u20662%\u2069 פחות בשנה. בצהרי יום שמשי כדאי להשתמש יותר בעצמך.',
      ),
      _weetje1,
      (
        'סוללה ביתית: קודם לחשב',
        'לסוללה לוקח לרוב שנים רבות להחזיר את עצמה. חלק מהמחוזות נותנים סבסוד, למשל בורגנלנד. כדאי לחשב לפי הצריכה שלך.',
      ),
      _weetje3,
      (
        'קיץ: רשת זולה יותר מ-10:00 עד 16:00',
        'מ-1 באפריל עד 30 בספטמבר דמי הרשת לכל קוט״ש נמוכים ב-\u206620%\u2069 בכל יום מ-10:00 עד 16:00 ב-2026. חלון הזמן הזה חוזר גם ב-2027. צריך מונה חכם שמודד את הצריכה בכל רבע שעה.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'לשתף חשמל סולארי בלי להקים עמותה',
        'לפי חוק החשמל החדש (ElWG) אפשר לשתף חשמל סולארי גם בחוזה ישיר בין אנשים (P2P). כבר לא צריך להקים עמותה. את המחיר קובעים בהסכמה, ואפשר גם בחינם.',
      ),
      (
        'קהילת אנרגיה: פחות היטלים על חשמל משותף',
        'בקהילת אנרגיה מתחדשת (EEG) לא משלמים מס חשמל ולא תרומה לאנרגיה מתחדשת על חשמל משותף. באזור המקומי או האזורי גם תעריף הרשת נמוך יותר.',
      ),
      (
        'שיא קצר בהדלקה לא נחשב מעצמו',
        'במחיר החדש לשיא הגבוה ביותר שלך נחשב הממוצע של רבע שעה שלמה. כמה דקות של הספק גבוה כשמדליקים מכשיר לא הופכות מעצמן את רבע השעה ליקרה.',
      ),
      (
        'מאוקטובר 2027: רשת זולה יותר בלילות החורף',
        'מ-1 באוקטובר עד 31 במרץ תעריף הרשת יהיה נמוך יותר בכל לילה מ-23:00 עד 05:00, לראשונה באוקטובר 2027. מפעיל הרשת צריך להיות מסוגל לקרוא את המונה החכם שלך כל רבע שעה.',
      ),
      (
        'מדידה כל רבע שעה: לרוב מפעילים אותה לבד',
        'לתעריף הרשת הזול יותר בקיץ צריך מונה חכם שמודד כל רבע שעה. בדרך כלל אפשר להפעיל את זה לבד בפורטל הלקוחות.',
      ),
      (
        'חוזה דינמי לא מתאים לכולם',
        'בחוזה דינמי המחיר משתנה כל שעה ואפילו כל רבע שעה, ואת המחירים יודעים רק יום לפני. אם משתמשים בחשמל בעיקר מוקדם בבוקר ובערב, לפי המשרד תעריף קבוע כנראה עדיף.',
      ),
      (
        'תעריף סוציאלי: 6 סנט לקוט״ש של אנרגיה',
        'אם יש לך פטור מאגרת ORF (לא בתור סטודנט), התשלום על האנרגיה הוא רק 6 סנט לקוט״ש, עד 2,900 קוט״ש בשנה. רשת, מסים והיטלים נוספים על זה.',
      ),
      (
        'משאבת חום: עד 5,000 אירו סבסוד ב-2027',
        'אם מחליפים חימום בנפט, גז, פחם או תנורי אגירה חשמליים במשאבת חום, מקבלים ב-2027 עד 5,000 אירו, כל עוד יש תקציב. להגיש בקשה לפני שמזמינים משהו: עבודה שנעשתה קודם לא נחשבת.',
      ),
      (
        'השמש שונה מאוד בין אזורים',
        'ב-Neusiedl am See השמש זורחת בממוצע כ-2,100 שעות בשנה, וב-Krimml רק כ-1,360 שעות. כמה חשמל סולארי מייצרים תלוי מאוד במקום המגורים.',
      ),
      (
        'כ-11 GW של פאנלים סולאריים',
        'בסוף 2025 היו באוסטריה כ-11 GW של פאנלים סולאריים. רק ב-2025 נוספו כ-1.8 GW.',
      ),
      (
        'יותר מכוניות חשמליות מבנזין ודיזל יחד',
        'באוקטובר 2026 נרשמו באוסטריה 8,434 מכוניות חשמליות חדשות. זה החודש השני ברציפות שהיו יותר ממכוניות בנזין ודיזל חדשות יחד.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'פאנלים לשקע: פחות מ-800 וואט',
        'מתחת ל-800 וואט לא צריך חוזה גישה לרשת. צריך להודיע למפעיל הרשת שבועיים לפני ההפעלה.',
      ),
      (
        'מ-2027: רבע השעה הגבוה ביותר שלך ייכנס לחשבון',
        'מ-2027 מפעיל הרשת מחייב גם לפי רבע השעה הגבוה ביותר שלך בחודש. מועד ההתחלה משתנה בין אזורי הרשת. לכל המאוחר ב-1 ביולי 2028 זה חל על כולם. כדאי להפעיל מכשירים גדולים אחד אחרי השני: כך השיא נשאר נמוך.',
      ),
    ],
    Country.ch => const [
      (
        'שימוש בחשמל שלך שווה בערך \u206615⁠–⁠20 Rp\u2069 לקוט״ש יותר מייצוא לרשת',
        'ב-2026 חשמל מהרשת עולה בערך \u206627.7 Rp\u2069 לקוט״ש (חציון). חשמל סולארי שמייצאים מניב \u20666⁠–⁠13 Rp\u2069, לפי ספק החשמל שלך.',
      ),
      (
        'שימוש בחשמל שלך מניב הכי הרבה',
        'מ-1 בינואר 2027 חשמל מהרשת עולה בערך \u206626.5 Rp\u2069 לקוט״ש (חציון). חשמל שמייצאים מניב הרבה פחות, ולכן צריכה עצמית חוסכת הכי הרבה.',
      ),
      (
        "הרבה מפעילי רשת: החזרה של \u206670%\u2069 לכל היותר",
        "הרבה מפעילי רשת (כמו CKW ו-WWZ) מתירים למערכות חדשות, ולמערכות עם ממיר חדש, להחזיר לרשת לכל היותר \u206670%\u2069 מהספק הפאנלים. מאז 1 בינואר 2026 החוק מתיר להם לקצץ כך לכל היותר \u20663%\u2069 מהייצור השנתי. בצהרי יום שמשי כדאי להשתמש יותר בעצמך.",
      ),
      (
        'מ-2027 התשלום על ייצוא עשוי ללכת לפי מחיר השוק',
        'מ-1 בינואר 2027 ספק החשמל רשאי לשלם את המחיר ברגע הייצוא. בצהריים שמשיים המחיר הזה נמוך לעיתים קרובות. למערכות קטנות נשאר מינימום חוקי.',
      ),
      (
        'לבדוק את תעריף הלילה והצהריים',
        'חברות חשמל רבות מבטלות את תעריף הלילה הזול. חלקן מוזילות במקום זאת את הצהריים. כדאי לעיין בגיליון התעריפים לפני שמפעילים מכונות בלילה.',
      ),
      (
        'פאנלים לשקע: עד 600 וואט',
        'מערכות סולאריות קטנות לשקע מותרות עד 600 וואט. צריך להודיע למפעיל הרשת לפני ההפעלה.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "לשתף חשמל סולארי עם שכנים: דמי רשת נמוכים ב-\u206640%\u2069",
        "מאז 1 בינואר 2026 אפשר להקים עם שכנים באותו אזור רשת קהילת חשמל מקומית (LEG). על החשמל הסולארי המשותף משלמים תעריף רשת נמוך ב-\u206640%\u2069, או ב-\u206620%\u2069 אם החשמל צריך לעבור דרך שנאי.",
      ),
      (
        "מערכות קטנות: לפחות \u20666 Rp\u2069 לקוט״ש",
        "מערכות מתחת ל-\u206630 kW\u2069 מקבלות לפי החוק לפחות \u20666 Rp\u2069 לקוט״ש על חשמל סולארי שמייצאים. אם מחיר השוק נמוך יותר, מפעיל הרשת משלם את ההפרש בכל רבעון.",
      ),
      (
        "פאנלים תלולים מקבלים בונוס",
        "הפאנלים שלך נטויים לפחות \u206675\u2069 מעלות, למשל על חזית? אז Pronovo מוסיפה בונוס לסבסוד החד־פעמי: \u2066400 CHF\u2069 לכל kW אם הם משולבים בחזית, ו-\u2066200 CHF\u2069 לכל kW אם הם מותקנים עליה.",
      ),
      (
        "סבסוד חד־פעמי מ-\u20662 kW\u2069",
        "הסבסוד החד־פעמי של Pronovo ניתן רק למערכות של לפחות \u20662 kW\u2069 במקום קבוע. פאנל קטן לשקע לא זכאי לו.",
      ),
      (
        "2027: אנרגיה ורשת עולות כמעט אותו דבר",
        "ב-2027 משק בית טיפוסי משלם בערך \u206611.35 Rp\u2069 לקוט״ש על האנרגיה עצמה ו-\u206610.94 Rp\u2069 על הרשת (חציון). התעריף של היישוב שלך נמצא ב-strompreis.elcom.admin.ch.",
      ),
      (
        "תעריפי רשת דינמיים מותרים עכשיו",
        "מאז 2026 מפעיל הרשת רשאי לגבות תעריף רשת דינמי שמתגמל צריכה כשהרשת שקטה. אם זה התעריף הרגיל שלו, הוא חייב להציע גם תעריף בלי חלק דינמי.",
      ),
      (
        "מכונת כביסה: בערך \u206610%\u2069 מהחשמל שלך",
        "מכונת כביסה צורכת בממוצע בערך \u206610%\u2069 מהחשמל של משק בית. כדאי לבחור בתוכנית החיסכון ב-\u206620\u2060–\u206030\u2069 מעלות: היא ארוכה יותר, אבל התוכנית הקצרה צורכת הרבה יותר חשמל ומים.",
      ),
      (
        "מדיח כלים עדיף על שטיפה ביד",
        "מדיח כלים מודרני צורך לאותם כלים חצי מהמים ורבע פחות חשמל משטיפה ביד. להפעיל אותו רק כשהוא מלא, ולא לשטוף את הכלים מראש.",
      ),
      (
        "חשמל סולארי מכסה כמעט \u206614%\u2069 מהצריכה",
        "ב-2025 ייצרו הפאנלים הסולאריים בשווייץ \u20667948 GWh\u2069. זה \u206613.7%\u2069 מכל החשמל שהמדינה צרכה באותה שנה.",
      ),
      (
        "באפריל חשמל סולארי היה שווה רק \u20662.3 Rp\u2069",
        "באפריל 2026 חשמל סולארי היה שווה בשוק בממוצע רק \u20662.3 Rp\u2069 לקוט״ש (בלי מע״מ). חשמל מהרשת עולה פי עשרה ויותר. לכן באביב שימוש עצמי משתלם עוד יותר.",
      ),
      (
        "לבדוק כמה שמש מקבל הגג שלך",
        "ב-sonnendach.ch הממשלה הפדרלית מראה לכל גג כמה חשמל וחום הוא יכול להפיק. יש גם גרסה לחזיתות.",
      ),
      (
        "מכונית עומדת 23 שעות ביום",
        "לפי EnergieSchweiz, מכונית פרטית עומדת בממוצע 23 שעות ביום. לכן יש לרוב זמן לטעון רכב חשמלי כשהשמש זורחת.",
      ),
    ],
    Country.li => const [
      (
        'לברר כמה מקבלים על חשמל שמייצאים',
        'כדאי להשוות את מה שמקבלים על חשמל שמייצאים למחיר החשמל שלך. אם חשמל מהרשת יקר יותר, צריכה עצמית חוסכת הכי הרבה.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        'מ-2027: רבע השעה הגבוה ביותר שלך נספר',
        'מ-1 בינואר 2027 ב-Liechtensteinische Kraftwerke (LKW) משלמים גם על רבע השעה בחודש שבו משתמשים בהכי הרבה חשמל בבת אחת: \u20662.10 CHF\u2069 לכל kW. מ-17:00 עד 22:00 כל קוט״ש עולה \u20662.10 Rp\u2069 יותר. להפעיל מכשירים אחד אחרי השני.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'ייצוא לרשת: מחיר הבורסה של כל רבע שעה',
        'בתגמול לפי מחיר שוק של LKW, החשמל שמייצאים לרשת מקבל את מחיר הבורסה של כל רבע שעה, אבל אף פעם לא פחות מאפס. באחר צהריים שמשיים המחיר נמוך לעיתים קרובות: אז הכי משתלם להשתמש בחשמל בעצמך.',
      ),
      (
        '303 שעות עם מחיר מתחת לאפס',
        'ב-2025 המחיר בבורסת החשמל היה מתחת לאפס במשך 303 שעות. עם כל כך הרבה פאנלים סולאריים זה קורה יותר ויותר. הנמוך ביותר היה ב-11 במאי בין 13:00 ל-14:00.',
      ),
      (
        'הרשת זולה יותר בקיץ',
        'ב-2027 הרשת של LKW עולה \u20666.70 Rp\u2069 לקוט״ש מ-1 באפריל עד 30 בספטמבר. מאוקטובר עד מרץ זה \u20668.80 Rp\u2069 לקוט״ש (בלי מע״מ).',
      ),
      (
        'LKWfree: מ-2027 מחיר לכל רבע שעה',
        'מ-2027 התעריף הדינמי LKWfree עוקב אחרי מחיר הבורסה של כל רבע שעה, ועוד \u20661.40 Rp\u2069 לקוט״ש. את המחירים של מחר רואים יום מראש.',
      ),
      (
        'תעריף אחר? רק ב-1 בינואר או ב-1 ביולי',
        'ב-LKW אפשר להחליף תעריף רק ב-1 בינואר או ב-1 ביולי. להודיע חודשיים מראש: ל-1 ביולי עד סוף אפריל לכל המאוחר.',
      ),
      (
        'פאנלים סולאריים: \u2066650 CHF\u2069 לכל kWp מהמדינה',
        'על גג קיים המדינה נותנת \u2066650 CHF\u2069 לכל kWp, כלומר \u20666500 CHF\u2069 עבור \u206610 kWp\u2069. הרשות המקומית מוסיפה בדרך כלל עד אותו סכום. כדאי לשאול ברשות המקומית.',
      ),
      (
        'סבסוד? קודם האישור, אחר כך מתחילים',
        'מתחילים בפאנלים סולאריים או במשאבת חום רק אחרי שהסבסוד אושר. מי שמתחיל קודם מאבד את הזכות לסבסוד.',
      ),
      (
        'דוד עם משאבת חום: סבסוד של \u2066750 CHF\u2069',
        'עבור דוד מים עם משאבת חום המדינה נותנת \u2066750 CHF\u2069. מסובסד דוד אחד לכל דירה.',
      ),
      (
        'אחד מכל שלושה בניינים מייצר חשמל סולארי',
        'בסוף 2025 פעלו בליכטנשטיין 3852 מערכות סולאריות, יחד \u206687.1 MWp\u2069. כך בערך שליש מכל הבניינים מייצר חשמל סולארי משלו.',
      ),
      (
        'לכבס ב-20 מעלות',
        'כביסה לא מלוכלכת מאוד יוצאת נקייה ב-20 מעלות, אומרת LKW. זה חוסך עד 70% אנרגיה לעומת כביסה ב-60 מעלות.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'פאנלים לשקע: עד 600 וואט',
        'מערכות סולאריות קטנות לשקע מותרות עד 600 וואט. צריך לרשום את המערכת אצל LKW, והיא מתאימה את המונה בחינם.',
      ),
    ],
    Country.lu => const [
      (
        'לייצא או לצרוך בעצמך?',
        'כדאי לבדוק כמה מקבלים על חשמל שמייצאים ולהשוות למחיר החשמל שלך. אם חשמל מהרשת יקר יותר, צריכה עצמית מניבה הכי הרבה.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'תשלום קבוע למערכות שמתחילות ב-2027',
        'אם מערכת של עד 10 kWp מתחילה להזרים חשמל לרשת ב-2027, התשלום הקבוע הוא 0.1293 אירו לקוט״ש. במערכות של 10 עד 30 kWp הוא 0.1215 אירו.',
      ),
      (
        'Klimabonus או תשלום קבוע',
        'מי שמקבל Klimabonus על פאנלים סולאריים חדשים מוותר על תשלום קבוע על החשמל שמוזרם לרשת. את העודף עדיין אפשר למכור במחיר השוק.',
      ),
      (
        'Klimabonus ישר מהחשבונית',
        'מ-1 בינואר 2027 אפשר לנכות את ה-Klimabonus לפאנלים סולאריים חדשים, עם סוללה או בלי, ישר מהחשבונית. החברה חייבת להעביר את כל הסכום כהנחה.',
      ),
      (
        'סוללה ביתית: עד 2,250 אירו Klimabonus',
        'על סוללה ביתית ליד הפאנלים הסולאריים מקבלים Klimabonus. הסוללה צריכה להיות לפחות 2 קוט״ש; מ-9 קוט״ש מקבלים את המקסימום, 2,250 אירו.',
      ),
      (
        'משאבת חום: Klimabonus גבוה יותר עד סוף יוני 2027',
        'מי שמזמין משאבת חום לבית קיים עד 30 ביוני 2027 מקבל Klimabonus גבוה יותר. החשבונית צריכה אז לצאת עד 31 בדצמבר 2028.',
      ),
      (
        'המונה החכם מודד כל רבע שעה',
        'מונה Smarty של Creos שומר את צריכת החשמל כל רבע שעה. יש בו שקע למסך נפרד או למערכת בית חכם.',
      ),
      (
        'יולי: פי שישה שמש מדצמבר',
        'לפי MeteoLux, ביולי השמש זורחת בממוצע בערך פי שישה זמן מאשר בדצמבר. לכן בחורף הפאנלים מייצרים הרבה פחות.',
      ),
      (
        'השמש היא מקור החשמל הגדול ביותר',
        'ב-2025, 34% מהחשמל שיוצר בלוקסמבורג הגיע מהשמש. לראשונה עקפה אנרגיית השמש את אנרגיית הרוח.',
      ),
      (
        'מערכת ישנה? מעבר חינם לצריכה עצמית',
        'המערכת הישנה מזרימה את כל החשמל לרשת? אפשר לעבור לשימוש עצמי בלי עלות נוספת. לשם כך פונים למפעיל הרשת.',
      ),
      (
        'מייבש: לבחור ״יבש לגיהוץ״',
        'התוכנית ״יבש לגיהוץ״ צורכת פחות אנרגיה מ״יבש לארון״. עוד יותר חסכוני: לייבש את הכביסה בחוץ ולסחוט אותה היטב קודם.',
      ),
      (
        'סבסוד מחיר החשמל גם ב-2027',
        'הממשלה הסכימה להמשיך לשלם ב-2027 ארבעה סנט לקוט״ש (כולל מע״מ) ממחיר החשמל. זה חל על משקי בית שצורכים פחות מ-25,000 קוט״ש בשנה.',
      ),
      (
        'עלויות רשת: כדאי לשים לב להספק',
        'מאז 1 בינואר 2025 לכל משק בית יש הספק ייחוס. אם משתמשים ביותר חשמל בו-זמנית, החלק העודף עולה יותר לקוט״ש. לרוב משקי הבית ההבדל כרגע קטן. עוזר להפעיל מכשירים אחד אחרי השני.',
      ),
    ],
    Country.gb => const [
      (
        'החשמל הסולארי שלך שווה יותר מייצוא',
        'כל יחידה (קוט״ש) של צריכה עצמית חוסכת בערך 33 פני לפי תקרת המחיר של ינואר⁠–⁠מרץ 2027. רוב תעריפי הייצוא משלמים בין 3 ל-15 פני ליחידה.',
      ),
      (
        'לבדוק כמה משלם תעריף הייצוא שלך',
        'ספקים גדולים חייבים לשלם יותר מ-0 פני לכל יחידה שמייצאים. חלקם משלמים רק בערך 3 פני; תעריפים ללקוחות שלהם עצמם משלמים לרוב 12 עד 15 פני. ספק הייצוא לא חייב להיות ספק החשמל שלך.',
      ),
      (
        'Feed-in Tariff ישן? כל יחידה שצורכים חשובה',
        'עם Feed-in Tariff ישן ובלי מונה ייצוא, הייצוא שלך נספר בדרך כלל כמחצית ממה שהפאנלים מייצרים. צריכה גדולה יותר בבית לא מקטינה את התשלום הזה.',
      ),
      (
        'פאנלים לשקע מותרים מאז 27 באוגוסט 2026',
        'באנגליה, בסקוטלנד ובוויילס אפשר להשתמש בערכת שקע מאושרת אחת עד 800 וואט לכל בית. כדאי לקנות ערכה שלמה. בצפון אירלנד זה עדיין לא מותר.',
      ),
      (
        'אין מע״מ על חשמל עד 31 במרץ 2027',
        'אין מע״מ על חשמל ביתי מ-1 באוקטובר 2026 עד 31 במרץ 2027. גם על פאנלים סולאריים וסוללות שמתקין מרכיב יש עד אז 0% מע״מ.',
      ),
      (
        'צפון אירלנד: צריכה עצמית מניבה הכי הרבה',
        'Power NI גובה מאז יולי 2026 בערך 34 פני ליחידה כולל מע״מ. על ייצוא היא משלמת 11.88 פני ליחידה מ-1 באוקטובר 2026 עד 30 בספטמבר 2027, פעם בשנה.',
      ),
      (
        'רכב חשמלי: עמדת הטעינה עשויה להתחיל מאוחר יותר',
        'עמדות טעינה ביתיות חדשות מכוונות מראש להימנע מהשעות העמוסות בימי חול. אפשר לשנות את זה. הן גם עשויות להתחיל עד חצי שעה אחרי השעה שנקבעה. לכן הטעינה עשויה להתחיל אחרי השעה שמוצגת.',
      ),
      (
        'להפעיל את המייבש רק כשמישהו בבית',
        'הכבאים בקורנוול ממליצים לא להשאיר אף פעם מכונת כביסה או מייבש פועלים בלילה או בלי השגחה. הכבאים בלונדון ממליצים לנקות את מסנן המייבש אחרי כל הפעלה.',
      ),
      (
        'מייבש עם משאבת חום? לבדוק אם יש קריאה להחזרה',
        'מכבי האש של לונדון מבקשים להפסיק להשתמש בחלק ממייבשי הכביסה עם משאבת חום של Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona ו-Montpellier. כדאי לבדוק את המייבש שלך ולהזמין תיקון.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: השעות הזולות הן בדרך כלל בלילה',
        'עם Economy 7 יש שבע שעות זולות יותר בכל לילה, בדרך כלל מ-00:00 עד 07:00. השעות המדויקות תלויות בספק ובמונה. כדאי לבדוק בחשבון.',
      ),
      (
        'החשמל הכי יקר בשעות הערב המוקדמות',
        'בשוק הסיטונאי החשמל בדרך כלל הכי יקר בשיא הערב והכי זול בלילה. Ofgem מציינת את 16:00 עד 19:00 כשיא הערב.',
      ),
      (
        'לקבל תשלום על פחות חשמל בשעות עומס',
        'בשירות Demand Flexibility Service של NESO, שמפעילה את מערכת החשמל, הספק יכול לתגמל אותך על צריכה קטנה יותר בשעות עומס. צריך מונה חכם. דילוג לא עולה כלום.',
      ),
      (
        'כמה נקי החשמל שלך? לראות ימים קדימה',
        'NESO חוזה לכל אזור בבריטניה כמה נקי החשמל, יותר מארבעה ימים קדימה, באתר carbonintensity.org.uk. כדאי להפעיל מכשירים כשהחשמל הכי נקי.',
      ),
      (
        'השהיית הפעלה: לכל היותר יום אחד קדימה',
        'לפי החוק, את השהיית ההפעלה של מכונת כביסה, מכונת כביסה-מייבש או מדיח כלים חדשים אי אפשר לכוון ליותר מיום אחד קדימה. לכן אפשר לכוון אותה לכל המוקדם יום לפני השעות השמשיות.',
      ),
      (
        'פאנל לשקע באנגליה: לא על עץ',
        'בלי היתר בנייה, ערכה סולארית לשקע באנגליה לא מותרת על קיר, מרפסת, גדר או שער מעץ, וגם לא על חיפוי עץ. כדאי לבחור מקום שאינו מעץ.',
      ),
      (
        'אין מס הכנסה על חשמל סולארי שמוכרים',
        'על חשמל שמוכרים מפאנלים בבית לא משלמים מס הכנסה. התנאי: לא מתכננים לייצר הרבה יותר חשמל ממה שהבית צורך.',
      ),
      (
        'שטלנד: מאי שמשי יותר מיוני',
        'בלרוויק שבשטלנד השמש זורחת במאי בממוצע כ-192 שעות, יותר מביוני (148 שעות). בדצמבר רק כ-21 שעות.',
      ),
      (
        'צפון אירלנד: Economy 7 זז עם השעון',
        'ב-Power NI שבע השעות הזולות הן 01:00 עד 08:00 בשעון חורף ו-02:00 עד 09:00 בשעון קיץ. הן זזות כשמשנים את השעון.',
      ),
      (
        'צפון אירלנד: מאי הוא החודש השמשי ביותר',
        'בצפון אירלנד השמש זורחת הכי הרבה במאי והכי מעט בדצמבר. ביולי ובאוגוסט יש לעיתים קרובות פחות שמש מהצפוי, עם יותר עננים ורוח מערבית.',
      ),
    ],
    Country.fr => const [
      (
        'החשמל הסולארי שלך שווה בערך \u2066€0.19\u2069 לקוט״ש',
        'חשמל מהרשת עולה בערך \u2066€0.20\u2069 לקוט״ש (tarif Bleu Base מאז 1 באוגוסט 2026). מערכות חדשות (מ-5 ביוני 2026) מקבלות רק \u2066€0.011\u2069 לכל קוט״ש שנשלח לרשת.',
      ),
      (
        'אין יותר מענק סולארי למערכות חדשות',
        'מאז 5 ביוני 2026 מערכות חדשות כבר לא מקבלות את „prime à l’autoconsommation”, והתשלום על ייצוא ירד ל-\u2066€0.011\u2069 לקוט״ש. חוזים ישנים יותר שומרים על התעריף שלהם 20 שנה.',
      ),
      (
        'השעות הזולות עוברות לאחר הצהריים',
        'Enedis מעבירה חלק מ-„heures creuses” לאחר הצהריים, לפי עונת השנה. כדאי לבדוק את החשבון: ייתכן שהשעות שלך השתנו.',
      ),
      (
        'ערכה סולארית לשקע: קודם להודיע ל-Enedis',
        'ערכה סולארית „חבר והפעל” חייבת דיווח ל-Enedis עם הסכם CACSI החינמי. על חשמל שהיא שולחת לרשת לא משלמים. לכן כדאי להפעיל את המכונות כשהערכה מייצרת.',
      ),
      (
        'Tempo: לשמור את השמש לימים האדומים',
        'באפשרות Tempo, חשמל בשעות השיא ב-22 הימים האדומים עולה יותר מ-\u2066€0.70\u2069 לקוט״ש. ביום אדום כדאי להפעיל את המכונות על השמש, או לחכות ליום כחול.',
      ),
      (
        'להפעיל את המייבש רק כשנמצאים בבית',
        'כבאי ממליץ לא להפעיל את המייבש כשלא בבית או בזמן שינה. לנקות את מסנן המוך אחרי כל שימוש. בכל בית צריך גלאי עשן.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'פאנלים על הגג? קודם לעירייה',
        'להתקנת פאנלים סולאריים על גג מגישים קודם „déclaration préalable” ל-mairie. כשהתיק שלם, לעירייה יש חודש אחד להשיב. אם אין תשובה בזמן, בדרך כלל זה אישור.',
      ),
      (
        'מע״מ 5.5% על מערכות סולאריות קטנות',
        'פאנלים עד 9 kW על בית מגורים חייבים במע״מ 5.5% במקום 20%. המתקין צריך הסמכה, והחשמל צריך להיצרך במקום. סוללה ביתית לא כלולה.',
      ),
      (
        'עד 3 kWp: אין מס על חשמל שנמכר',
        'כסף על חשמל ממערכת עד 3 kWp פטור ממס הכנסה ומהיטלים סוציאליים. זה חל על מכירת הכול או רק העודף, אם המערכת לא משמשת לעסק.',
      ),
      (
        'Tempo: הצבע של מחר ב-10:30',
        'RTE מפרסמת כל יום ב-10:30 את צבע ה-Tempo של היום הבא. כך אפשר לדעת בזמן אם עדיף להפעיל את מכונת הכביסה היום או מחר.',
      ),
      (
        '24 ו-31 בדצמבר אף פעם לא אדומים',
        'מאז 1 בנובמבר 2026, 24 ו-31 בדצמבר כבר לא יכולים להיות ימי Tempo אדומים. הם עדיין יכולים להיות כחולים או לבנים.',
      ),
      (
        'תמיד לפחות 5 שעות זולות בלילה',
        'גם עם שעות זולות אחר הצהריים, נשארות לך בלילה לפחות 5 שעות זולות ברצף, בין 23:00 ל-07:00.',
      ),
      (
        'דוד עם טיימר? לכוון אותו בעצמך',
        'דוד שמחובר למונה עובר לבד לשעות הזולות החדשות. אם יש לך טיימר ידני, לא לשכוח לשנות אותו כשהשעות שלך משתנות.',
      ),
      (
        'התעריף המפוקח משתנה בפברואר ובאוגוסט',
        'ה-tarif Bleu משתנה פעמיים בשנה, בפברואר ובאוגוסט. כדאי לבדוק אז אם הזזת הצריכה עדיין חוסכת אותו דבר.',
      ),
      (
        'בצהריים החשמל עולה לפעמים פחות מכלום',
        'ב-2025 מחיר הסיטונאי היה שלילי במשך 513 שעות, בעיקר בצהריים מאפריל עד אוגוסט. עם מחיר קבוע לא רואים את זה בחשבון.',
      ),
      (
        'בדרום יש כמעט פי שניים שמש',
        'בברסט וברואן יש כ-1,500 שעות שמש בשנה, במרסיי כ-2,800. ככל שגרים דרומה יותר, הפאנלים מייצרים יותר חשמל.',
      ),
      (
        'EcoWatt: תחזית מזג האוויר של החשמל',
        'EcoWatt של RTE ו-ADEME מראה כמה עמוסה הרשת. ירוק: אין התראה. כתום: הרשת מתוחה. אדום: מתוחה מאוד, ובלי פחות צריכה יהיו הפסקות.',
      ),
      (
        'סוללה ביתית: בצרפת היא משתלמת לעיתים רחוקות',
        'לפי photovoltaique.info, סוללה לחשמל הסולארי שלך משתלמת בצרפת לעיתים רחוקות, כי היא יקרה. עדיף להפעיל את המכשירים כשהשמש זורחת.',
      ),
    ],
    Country.dk => const [
      (
        'שימוש בחשמל הסולארי שלך עדיין עדיף על מכירה',
        'על עודפים משלמים לפי מחיר השוק השעתי, לעיתים קרובות רק בערך \u206620 øre\u2069 לקוט״ש בצהריים באביב. קניית חשמל עולה הרבה יותר, כי מתווספים תעריפי רשת ומע״מ.',
      ),
      (
        'להימנע מ-\u206617:00⁠–⁠21:00\u2069 בחורף',
        'מ-1 באוקטובר עד 31 במרץ רוב חברות הרשת גובות את התעריף הגבוה ביותר שלהן מ-17:00 עד 21:00. ב-Radius זה בערך \u2066100 øre\u2069 לקוט״ש בחורף 2026\u2060–\u206027, לעומת בערך \u206611 øre\u2069 בלילה.',
      ),
      (
        'מס החשמל כמעט אפס ב-2026 וב-2027',
        'ה-Elafgift הוא בערך \u20661 øre\u2069 לקוט״ש מ-1 בינואר 2026 עד 31 בדצמבר 2027. קודם הוא היה בערך \u206690 øre\u2069. החשמל זול יותר, ולכן העברת צריכה לשמש חוסכת קצת פחות.',
      ),
      (
        'פאנלים למרפסת: לא לשקע רגיל',
        'בדנמרק אסור לחבר פאנלים סולאריים דרך תקע ושקע רגילים. פאנלים למרפסת מותרים רק כשחשמלאי מוסמך מחבר אותם כמו מערכת רגילה.',
      ),
      (
        'מייבש: גלאי עשן ומסנן נקי',
        'לפי Bolius, גלאי עשן תקין יכול להציל חיים בשריפה: לבדוק אותו באופן קבוע. לנקות את מסנן המוך של המייבש אחרי כל הפעלה.',
      ),
      (
        'תעריף הרשת משתנה במהלך היום',
        'לפי Forbrugerrådet Tænk, תעריף הרשת משתנה במהלך היום, במחיר קבוע או משתנה. בחורף הוא בדרך כלל הגבוה ביותר מ-17:00 עד 21:00. להעביר את מה שאפשר לשעות הזולות ביותר.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'לא לכבות את המקפיא בשעות היקרות',
        'סוכנות האנרגיה הדנית אומרת: לא לכבות את המקפיא כדי לחסוך כמה כתרים. האוכל נשמר פחות טוב, ואחר כך המקפיא צורך יותר חשמל כדי להתקרר שוב.',
      ),
      (
        'תוכנית eco ארוכה חוסכת יותר',
        'לפי Sparenergi, תוכנית קצרה במדיח צורכת לעיתים קרובות יותר אנרגיה מתוכנית eco ארוכה. כדאי לבחור eco ולתת לה לרוץ בנחת כשהשמש זורחת.',
      ),
      (
        'התחלה דחויה כמעט לא עולה כלום',
        'לפי Sparenergi, מכונת כביסה שמחכה לשעת ההתחלה צורכת רק כמה וואט. להתחיל מאוחר יותר משתלם גם במחיר קבוע לקוט״ש: הובלת החשמל זולה יותר בלילה.',
      ),
      (
        'הכי הרבה שמש סביב הקטגט ובבורנהולם',
        'בדנמרק השמש זורחת בממוצע כ-\u20661,669\u2069 שעות בשנה (\u20661991–2020\u2069). באזור הקטגט ובבורנהולם יש הכי הרבה שמש, ובמרכז יוטלנד הכי מעט.',
      ),
      (
        'ביוני פי חמישה שמש מבדצמבר',
        'בדרך כלל השמש זורחת ביוני כ-227 שעות ובדצמבר רק כ-43 שעות (\u2066DMI, 1991–2020\u2069). לכן בחורף הפאנלים מייצרים הרבה פחות חשמל.',
      ),
      (
        'פאנלים עובדים גם בלי שמש נראית',
        'דנמרק אינה המדינה עם הכי הרבה שעות שמש. ובכל זאת אנרגיה סולארית עובדת שם טוב, לפי Energistyrelsen: השמש לא חייבת להיראות כדי שהפאנלים ייצרו חשמל.',
      ),
      (
        'חוות הרוח הימית הראשונה בעולם',
        'חוות הרוח הימית הראשונה בעולם היא דנית: Vindeby מול חופי Lolland, משנת 1991. היום יותר מ-\u206640%\u2069 מהחשמל הדני מגיע מטורבינות רוח.',
      ),
      (
        'כ-\u2066175,000\u2069 מערכות סולאריות',
        'ב-30 בספטמבר 2026 היו בדנמרק \u2066175,455\u2069 מערכות סולאריות מחוברות לרשת, יחד כ-\u20665,468 MW\u2069.',
      ),
      (
        'אחת מכל ארבע מכוניות חשמלית',
        'בסוף אוקטובר 2026 היו בדנמרק \u2066741,200\u2069 מכוניות חשמליות: \u206624.9%\u2069 מכל המכוניות הפרטיות. כמעט 9 מכל 10 שייכות למשקי בית.',
      ),
      (
        'טעינת רכב משקע: לכל היותר \u20666 A\u2069',
        'לפי Sikkerhedsstyrelsen, שקע דני רגיל עומד לאורך זמן רק ב-\u20666 A\u2069. עדיף: מעגל טעינה עם מפסק פחת משלו, שמתקין חשמלאי מורשה (Bolius).',
      ),
      (
        'ניכוי מס על התקנת פאנלים או משאבת חום',
        'שכר העבודה להתקנת פאנלים סולאריים (גם עם סוללה) או משאבת חום נכלל ב-håndværkerfradrag: עד \u20669,200 kr.\u2069 לאדם ב-2027 (\u20669,000 kr.\u2069 ב-2026). חומרים לא נכללים, ולא לשלם במזומן.',
      ),
      (
        'מכירת חשמל סולארי: פטור ממס עד \u20667,000 kr.\u2069',
        'חשמל לצריכה עצמית פטור ממס. אם מוכרים ביותר מ-\u20667,000 kr.\u2069 בשנה, בדרך כלל \u206660%\u2069 מהחלק שמעל נחשבים הכנסה (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'שימוש בחשמל הסולארי שלך משתלם לרוב יותר',
        'כדאי לבדוק כמה מקבלים על חשמל שמחזירים לרשת, וכמה משלמים על חשמל מהרשת. הקנייה יקרה יותר? אז כדאי לצרוך את החשמל שלך כשהשמש זורחת.',
      ),
      (
        'הכללים משתנים ממדינה למדינה',
        'מונה נטו, תשלום על החזרה, פאנלים לשקע ותעריפי רשת משתנים לפי מדינה ולפעמים לפי אזור. כדאי לשאול את חברת הרשת או את ספק החשמל מה חל עליך.',
      ),
      (
        'פאנלים לשקע: קודם לבדוק את הכללים',
        'בחלק מהמדינות מותר לחבר פאנלים קטנים לשקע. באחרות רק חשמלאי רשאי לחבר אותם.',
      ),
      (
        'מייבש: רק כשנמצאים בבית',
        'להפעיל את המייבש רק כשנמצאים בבית וערים. לנקות את מסנן המוך אחרי כל שימוש. חשוב שיהיה גלאי עשן תקין.',
      ),
      (
        'התחזית עשויה להיות פחות מדויקת כאן',
        'כאן התחזית מגיעה ממודל מזג אוויר, לא ממדידות בקרבת מקום. ענן יכול להגיע מוקדם או מאוחר יותר ממה שהמודל מראה. כדאי להסתכל גם על השמיים.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'חצי הכדור הדרומי: קיץ בסביבות דצמבר',
        'גרים מדרום לקו המשווה? שם הקיץ מגיע בסביבות דצמבר והחורף בסביבות יוני. החודשים השמשיים ביותר נופלים שם סביב תחילת השנה.',
      ),
      (
        'בינואר כדור הארץ הכי קרוב לשמש',
        'ובכל זאת בצפון זה חורף. העונות נובעות מהנטייה של כדור הארץ, לא מהמרחק מהשמש.',
      ),
      (
        'צהרי השמש זזים במהלך השנה',
        'הרגע שבו השמש הכי גבוהה נקרא צהרי השמש. הוא זז במהלך השנה, ולכן לא נופל כל יום באותה שעה בשעון.',
      ),
      (
        'פאנלים סולאריים אוהבים קור',
        'תאים סולאריים עובדים בדרך כלל הכי טוב בטמפרטורות נמוכות. יום שמשי וקריר טוב אז לפאנלים שלך.',
      ),
      (
        'כביסה: רוב האנרגיה מחממת מים',
        'כ-90% מהאנרגיה של מכונת כביסה הולכים לחימום מים. כביסה קרה יותר צורכת הרבה פחות חשמל.',
      ),
      (
        'מדיח כלים: מלא ובלי שטיפה מראש',
        'מדיח כלים צורך בערך אותו חשמל ומים כשהוא חצי מלא או מלא. שטיפה מראש מוסיפה מים ואנרגיה: מספיק לגרד את השאריות.',
      ),
      (
        'מייבש עם משאבת חום: הרבה פחות חשמל',
        'מייבש כביסה עם משאבת חום צורך בערך 70% פחות אנרגיה ממייבש רגיל.',
      ),
      (
        'התא הסולארי המעשי הראשון הוא משנת 1954',
        'חוקרים ב-Bell Telephone בארצות הברית יצרו ב-1954 את התא הסולארי הראשון שהיה שימושי באמת. הפאנלים שלך ממשיכים אותו.',
      ),
      (
        'ב-2025 השמש עקפה את הרוח',
        'ב-2025 פאנלים סולאריים ייצרו לראשונה בעולם יותר חשמל מטורבינות רוח: 2,778 TWh, 30% יותר מב-2024.',
      ),
      (
        'כמעט בכל מקום 3 עד 5 קוט״ש ביום',
        '93% מהאנשים גרים במדינה שבה 1 kWp של פאנלים נותן בממוצע 3 עד 5 קוט״ש ביום. במדינות שמשיות התפוקה משתנה לרוב מעט במהלך השנה.',
      ),
      (
        'ספרד: כל סוף השבוע הוא שעות זולות',
        'בתעריף הספרדי 2.0TD, שבת, ראשון וחגים לאומיים בתאריך קבוע הם שעות זולות כל היום. בימי חול החשמל הכי יקר בין 10:00 ל-14:00 ובין 18:00 ל-22:00 (סאוטה ומלייה: שעה אחר כך).',
      ),
      (
        'אונטריו: חשמל זול מאוד בלילה',
        'בתעריף Ultra-Low Overnight באונטריו (קנדה) החשמל עולה 3.7 סנט לקוט״ש כל לילה בין 23:00 ל-07:00. בימי חול בין 16:00 ל-21:00 הוא עולה 37.7 סנט. המחירים בסנטים קנדיים, כפי שקבעה ה-OEB מ-1 בנובמבר 2026.',
      ),
      (
        'ארצות הברית: נגמר זיכוי המס לפאנלים',
        'בארצות הברית זיכוי המס הפדרלי של 30% לא חל על פאנלים סולאריים או סוללות ביתיות שהופעלו אחרי 31 בדצמבר 2025.',
      ),
      (
        'ליקוי חמה מלא ב-2 באוגוסט 2027',
        'ב-2 באוגוסט 2027 השמש תוסתר לגמרי עד 6 דקות ו-23 שניות, בין השאר במרוקו, בספרד, במצרים ובסעודיה. הפאנלים שלך ייצרו אז לזמן מה הרבה פחות.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'ההתראה לא מגיעה?';
  @override
  String get hulpIntro =>
      'Android מגביל אפליקציות שלא נפתחו זמן מה. '
      'כך ההתראות שלך ממשיכות להגיע:';
  @override
  String get hulpAlleTelefoons => 'כל הטלפונים';
  @override
  List<String> get hulpAlleStappen => const [
    'לפתוח את SunMoment מדי פעם — כך האפליקציה נשארת „פעילה” בשביל Android.',
    'הגדרות ← אפליקציות ← SunMoment ← סוללה ← לבחור „ללא הגבלות”, או לכבות את „השהיית האפליקציה אם מזמן לא נפתחה”.',
    'לבדוק שההתראות פועלות: הגדרות ← אפליקציות ← SunMoment ← התראות.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'הגדרות ← סוללה ← מגבלות שימוש ברקע ← להסיר את SunMoment מ„אפליקציות במצב שינה” ומ„אפליקציות בשינה עמוקה”.',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'הגדרות ← אפליקציות ← SunMoment ← חיסכון בסוללה ← „ללא הגבלות”.',
    'להפעיל „הפעלה אוטומטית” ל-SunMoment.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'הגדרות ← סוללה ← מתקדם ← לכבות את האופטימיזציה ל-SunMoment.',
    'להפעיל „הפעלה אוטומטית” ל-SunMoment.',
  ];
  @override
  String get hulpSlot =>
      'עדיין אין התראה? אז לפתוח את האפליקציה: תמיד רואים בה את התוכנית העדכנית.';
  @override
  String get grpPlaats => 'מיקום';
  @override
  String get grpDak => "פאנלים וסוללה";
  @override
  String get grpApparaten => 'מכשירים';
  @override
  String get grpHulp => 'עזרה ומידע';
  @override
  String get gekochtKort => 'נרכש';
  @override
  String get gratisHierKort => 'בחינם בטלפון הזה';
  @override
  String get gratisHier =>
      'Google Play לא יכולה למכור את האפליקציה הזו בטלפון שלך, ולכן הכול כאן בחינם.';
  @override
  String get geenApparatenKort => 'עדיין אין מכשירים';
  @override
  String dakKort(int n, String richting) => '${panelenAantal(n)}, $richting';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'כבויות'
          : [
              if (ochtend != null) 'בוקר $ochtend',
              if (avond != null) 'ערב $avond',
            ].join(' · ');
  @override
  String get nuLabel => 'עכשיו';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'שמשי',
        DayVerdict.wisselend => 'שמשי חלקית',
        DayVerdict.weinigZon => 'מעט שמש',
      };
  @override
  String get programmaDuurVraag =>
      'כמה זמן נמשכת התוכנית שבדרך כלל בוחרים? (מופיע בתצוגה)';
  @override
  String get programmaDuurEco =>
      'תוכנית eco נמשכת לעיתים קרובות 3 עד 4\u00A0שעות.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      'לא נשאר זמן שמשי ${isToday ? 'היום' : 'מחר'} בשביל: $names.';
  @override
  String get timerStapVraag => "באילו צעדים הטיימר מתקדם?";
  @override
  String timerStapHint(String uur) =>
      "קודם חצאי שעות ואחר כך שעות שלמות? אז בוחרים „$uur”.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "מעל $grens הטיימר של המכונה הזאת מתקדם בשעות שלמות. בצעדים בוחרים „$uur”.";
  @override
  String timerMerkStapVan(String uren) =>
      "הטיימר של המכונה הזאת מתכוונן בצעדים של $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "המקסימום משתנה לפי הדגם.";
  @override
  String get timerLetOpKop =>
      "המכונה עושה משהו אחר?";
  @override
  String get timerLetOpStart =>
      "הספירה לאחור לא מתחילה? כדאי לבדוק שהדלת סגורה היטב ושלחצתם על התחלה.";
  @override
  String get timerLetOpMeteen =>
      "היא מתחילה מיד? אז הזמן שנבחר קצר מהתוכנית. בוחרים זמן ארוך יותר.";
  @override
  String get timerLetOpUit =>
      "כיביתם אותה או שהייתה הפסקת חשמל? הטיימר נמחק בדרך כלל. מכוונים אותו שוב.";
  @override
  String get timerLetOpSlot =>
      "הכפתורים לא מגיבים? אולי נעילת הילדים פועלת. לרוב מבטלים אותה בלחיצה של כמה שניות על הכפתור עם המנעול.";
  @override
  String get timerLetOpWasmiddel =>
      "הכביסה צריכה לחכות הרבה זמן? עדיף אבקה ולא נוזל כביסה.";
  @override
  String get accuVeilig =>
      "טוענים סוללה של אופניים, קורקינט או קטנוע רק כשנמצאים בבית וערים. כשהיא מלאה, מנתקים מהשקע.";
  @override
  String get voorbeeldAirco =>
      "מזגן נייד";
  @override
  String get voorbeeldBroodbakmachine =>
      "אופה לחם";
  @override
  String get voorbeeldStep =>
      "קורקינט חשמלי";
  @override
  String get voorbeeldScooter =>
      "קטנוע חשמלי";
  @override
  String get voorbeeldSlowcooker =>
      "סיר בישול איטי";
  @override
  String get voorbeeldWasDroog =>
      "מכונת כביסה-ייבוש";
  @override
  String get timerMerkStopUit =>
      "רוצים לבטל? מכבים את המכונה.";
  @override
  String get timerMerkStopNul =>
      "רוצים לבטל? לוחצים על כפתור הטיימר עד שלא מוצג זמן.";
  @override
  String get timerMerkStopPauze =>
      "רוצים לבטל? לוחצים קודם על התחלה/השהיה ואז מאפסים את הזמן.";
  @override
  String get timerMerkStopStart =>
      "רוצים לבטל? לוחצים לחיצה ארוכה של כמה שניות על כפתור ההתחלה.";
  @override
  String get timerMerkStopTimer =>
      "רוצים לבטל? לוחצים לחיצה ארוכה של כמה שניות על כפתור הטיימר.";
  @override
  String get timerMerkStopProgramma =>
      "רוצים לבטל? בוחרים תוכנית אחרת.";
  @override
  String get timerMerkStopMeteen =>
      "אם לוחצים אחר כך עוד פעם על כפתור הטיימר, התוכנית מתחילה מיד.";
  @override
  String get timerMerkStroomWeg =>
      "הייתה הפסקת חשמל או שהתקע נותק? הטיימר נמחק. מכוונים אותו שוב.";
  @override
  String get timerMerkStroomKlok =>
      "הייתה הפסקת חשמל? מכוונים שוב את השעון ואת הטיימר.";
  @override
  String get timerMerkStroomBlijft =>
      "השעון ממשיך לפעול גם בהפסקת חשמל.";
  @override
  String get timerMerkGeenSchakelaar =>
      "לא מחברים טיימר לשקע או מתג אחר בין השקע למכונה הזאת. הוראות השימוש אוסרות זאת.";
  @override
  String get timerMerkTeKort =>
      "הזמן קצר מהתוכנית? אז היא מתחילה מיד.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: לא נכנס לשעות השמש כשצעד הטיימר הוא $stap. אפשר להפעיל ידנית בשעה $tijd.";
  @override
  String get timerMerkVensterStart =>
      "בוחרים בשעון רק שעת התחלה. מעתיקים אותה מהאפליקציה.";
  @override
  String get timerMerkVensterUren =>
      "בוחרים בשעון שעת התחלה ואחר כך מספר שעות. סופרים את השעות מההתחלה עד הסיום באפליקציה.";
  @override
  String get timerMerkStopKnop =>
      "רוצים לבטל? לוחצים שוב על כפתור הטיימר.";
  @override
  String get timerMerkSlotOpen =>
      "עמדת הטעינה נעולה? אז הטעינה לא מתחילה. קודם פותחים את הנעילה.";
  @override
  String get timerMerkLaadklep =>
      "מחברים את הכבל ונועלים את הרכב. אחר כך לוחצים תוך דקה על הכפתור שבמכסה הטעינה. רק אז הרכב ממתין.";
  @override
  String get timerMerkVenster =>
      "בוחרים בשעון שעת התחלה ושעת סיום. מעתיקים אותן מהאפליקציה.";
  @override
  String get timerLetOpSchakelklok =>
      "לא מחברים מכונת כביסה, מייבש או מדיח לטיימר לשקע או לשקע חכם. יצרנים רבים אוסרים זאת. משתמשים בטיימר של המכונה עצמה.";
  @override
  String timerMerkFout(String modellen) =>
      "יש לך $modellen, מייצור אוגוסט עד נובמבר 2024? בגלל תקלה היא עלולה להתחיל מיד. היצרן מתקן אותה בחינם.";
  @override
  String get timerMerkStap10 =>
      "המכונה הזאת מתכווננת בצעדים של עשר דקות.";
  @override
  String get timerMerkEenSchema =>
      "גם לעמדת הטעינה יש לוח זמנים? מפעילים רק אחד מהם, אחרת ייתכן שהרכב לא ייטען.";
  @override
  String get apparaatRijstkoker =>
      "סיר לאורז";
  @override
  String get apparaatAirco =>
      "מזגן";
  @override
  String get timerMerkAlle =>
      "הכול";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0שע׳';
    return h == 0 ? '½\u00A0שע׳' : '${_ltr('$h½')}\u00A0שע׳';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days, one: 'ניסיון: נותר יום אחד', other: 'ניסיון: נותרו ${_yamim(days)}')
      : 'תקופת הניסיון החינמית כמעט נגמרת';
  @override
  String get ongedaanMaken => 'ביטול';
  @override
  String get apparatenKiezen => 'בחירת מכשירים';
  @override
  String get kiesMinstensEen => 'צריך לבחור לפחות מכשיר אחד.';
  @override
  String get apparaatWeg => 'המכשיר הוסר.';
  @override
  String get naamNodig => 'קודם להזין שם';
  @override
  String get prijzenWissen => 'מחיקת המחירים';
  @override
  String get ogBatterijPerDag => 'הסוללה לפי ימים';
  @override
  String get nachtMagWel => 'בלילה זה בסדר';
  @override
  String get faqNietGevonden => 'לא נמצאה שאלה.';
  @override
  String get faqZoeken => 'חיפוש בשאלות';
  @override
  String get accuInvullen => 'להזין את הסוללה הביתית';
  @override
  String get feedbackEerstBericht => 'קודם לכתוב את ההודעה';
  @override
  String get widgetHandmatig =>
      'לא עובד? ללחוץ לחיצה ארוכה על מסך הבית ולבחור ווידג׳טים ← SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'לא לפני $tijd: התראת הערב עוסקת במחר.';
  @override
  String get huisNietBijgewerkt => 'עדיין לא עודכן. כדאי לנסות שוב מאוחר יותר.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'אין חיבור לאינטרנט. נתוני בני הבית יעודכנו ברגע שהחיבור יחזור.';
  @override
  String get aiSyncHalf =>
      'מה שעשו שאר בני הבית הגיע. מה שהטלפון הזה עשה יישלח בפעם הבאה.';
  @override
  String get aiWachttijdVoorbij =>
      'זמן ההמתנה הסתיים. אפשר לנסות שוב עכשיו.';
  @override
  String get aiNieuweCodeLater =>
      'הטלפונים האחרים יידעו על כך ברגע שהחיבור יחזור.';
  @override
  String get huisNuBijwerken => 'לעדכן עכשיו';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'גיבוי אוטומטי';
  @override
  String get backupUitleg =>
      'האפליקציה שומרת בעצמה עותק של הנתונים שלך בתיקייה שבחרת, למשל מסמכים או כרטיס ה-SD. זה קורה כשפותחים את האפליקציה: פעם בשבוע, ואחרי שינוי לכל היותר פעם ביום. 2 העותקים החדשים ביותר נשמרים. לפני שפותחים קובץ, האפליקציה שומרת שם גם עותק. הוא נשאר שם עד שמוחקים אותו. לא צריך חשבון, והאפליקציה לא שולחת לנו דבר. התיקייה נמצאת רק בטלפון הזה? אז העותק אובד אם הטלפון אובד או מתקלקל. לכן עדיף לבחור בכרטיס ה-SD, או להעביר מדי פעם את הקבצים למקום אחר.';
  @override
  String backupMap(String map) => 'תיקייה: $map';
  @override
  String backupLaatste(String datum) => 'גיבוי אחרון: $datum';
  @override
  String get backupNogGeen =>
      'עדיין אין גיבוי.';
  @override
  String get backupNu =>
      'גיבוי עכשיו';
  @override
  String get backupAndereMap =>
      'בחירת תיקייה אחרת';
  @override
  String get backupGeenToegang =>
      'לאפליקציה אין יותר גישה לתיקייה. יש לבחור את התיקייה מחדש.';
  @override
  String get backupMislukt =>
      'הגיבוי האחרון לא הצליח. האפליקציה תנסה שוב מאוחר יותר.';
  @override
  String get backupNietNodig =>
      "לא נוצר עכשיו גיבוי חדש. הגיבוי האחרון עדיין בתיקייה.";
  @override
  String get backupNuNiet =>
      "לא נוצר גיבוי כרגע. כדאי לנסות שוב מאוחר יותר.";
  @override
  String get backupTerugzetten =>
      'לשחזור, יש להקיש על „$verhuisOpenen” ולבחור את הקובץ החדש ביותר בתיקייה.';
  @override
  String get backupIphone =>
      'ב-iPhone או ב-iPad הנתונים שלך נמצאים בגיבוי של המכשיר עצמו (iCloud או המחשב), אם הוא מופעל.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "היום דווקא יש מישהו בבית"
      : "מחר דווקא יהיה מישהו בבית";
  @override
  String nogEenWas(String van, String tot) =>
      "יש עוד כביסה? הפעלה בין $van לבין $tot, וגם היא תעבוד ברובה על השמש.";
  @override
  String nogTeKomen(String kwh) => "עוד צפוי היום: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "גם טוב: הפעלה ${_pre('ב', tijd)}";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'תרגום טוב יותר? אפשר לספר לנו';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "קוט״ש של צריכה עצמית שווה בערך $bedrag יותר מקוט״ש שמייצאים לרשת.";
  @override
  String get regelWaardeSchatting =>
      "זו הערכה זהירה. חישבנו אותה בעצמנו לפי המקור שלמטה.";
  @override
  String regelTotEnMet(String datum) =>
      "בתוקף עד $datum (כולל)";
  @override
  String get regelAlleenOnderzoek =>
      "לא נמצא מקור רשמי. זה מבוסס על המחקר שלנו.";
  @override
  String get regelSalderenUitleg =>
      "מותר לקזז את החשמל שמייצאים לרשת מהחשמל שלוקחים מהרשת.";
  @override
  String get regelIedereenSaldeert =>
      "כאן לכל מי שיש פאנלים סולאריים יש מונה נטו.";
  @override
  String get regelPiekKwartier =>
      "חלק מדמי הרשת תלוי ברבע השעה עם הצריכה הגבוהה ביותר בחודש. הרבה מכשירים גדולים בבת אחת מייקרים אותו.";
  @override
  String get regelPiekVermogen =>
      "צורכים בבת אחת יותר חשמל מהספק הייחוס של הבית? אז החלק העודף עולה יותר לקוט״ש. לרוב משקי הבית זה משנה כרגע מעט.";
  @override
  String regelStekkerTot(int watts) =>
      "ערכת פאנלים לשקע רשאית לספק בסך הכול עד $watts וואט.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "רק למי שעדיין יש את ההסדר הישן: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "אין יותר מונה נטו";
  @override
  String get regelFeitSalderen =>
      "אין יותר מונה נטו. משלמים מס אנרגיה ומע״מ על כל החשמל שלוקחים מהרשת. החשמל שמייצאים לרשת כבר לא מקוזז ממנו.";
  @override
  String get regelFeitMinimumTitel =>
      "תשלום מינימלי על חשמל שמייצאים לרשת";
  @override
  String get regelFeitMinimum =>
      "ספק אחד גם לקנייה וגם לייצוא לרשת, וחיבור ביתי רגיל? אז מקבלים על החשמל שמייצאים לפחות חצי מהמחיר שסוכם על החשמל (בלי מס אנרגיה ומע״מ). הכלל הזה חל בשנים 2027, 2028 ו-2029.";
  @override
  String get regelFeitKostenTitel =>
      "עלויות ייצוא";
  @override
  String get regelFeitKosten =>
      "ספק החשמל גובה תשלום על חשמל שמייצאים לרשת? מ-2027 העלויות האלה מופיעות בחשבון לפי קוט״ש. בחוזה כתוב איך ספק החשמל מחשב אותן.";
  @override
  String get regelFeitBatterijTitel =>
      "מס אנרגיה כפול עם סוללה ביתית";
  @override
  String get regelFeitBatterij =>
      "יש לך סוללה ביתית? מ-2027 ספק החשמל יכול למנוע תשלום כפול של מס אנרגיה על חשמל שאוגרים ומחזירים לרשת. הוא לא חייב לעשות זאת. כדאי לשאול את ספק החשמל.";
  @override
  String get regelFeitTijdTitel =>
      "תוכנית עם מחירים לפי שעה";
  @override
  String get regelFeitTijd =>
      "ספקים גדולים חייבים להציע לך תוכנית שהמחיר בה משתנה לפי שעות היום, אם יש לך מונה חכם. אפשר לבקש אותה מהספק שלך.";
  @override
  String get regelFeitOverschotTitel =>
      "קיזוז העודף בכל חודש";
  @override
  String get regelFeitOverschot =>
      "בקיזוז הפשוט, החשמל שמוזרם לרשת מקוזז בכל חודש ולעולם אינו שווה יותר מהחשמל שנלקח מהרשת באותו חודש. מה שנשאר אובד.";
  @override
  String get regelFeitNegatiefTitel =>
      "אין תשלום במחירים שליליים";
  @override
  String get regelFeitNegatief =>
      "ייתכן שפאנלים סולאריים חדשים יותר לא יקבלו תשלום על חשמל שמוזן לרשת כל עוד מחיר הבורסה מתחת לאפס. כדאי אז להשתמש בחשמל הסולארי שלך, למשל למכונת הכביסה.";
  @override
  String get regelFeitExportgrensTitel =>
      "לכל היותר 60% לרשת";
  @override
  String get regelFeitExportgrens =>
      "עד שמותקן מונה חכם, פאנלים שפעלו לפני 2027 עם תעריף הזנה עשויים להיות מוגבלים להזנה של 60% מההספק שלהם. מה שמעבר לזה הולך לאיבוד: בצהריים שטופי שמש כדאי להשתמש בו בעצמך, למשל לרכב, לדוד המים או לסוללה הביתית.";
  @override
  String get regelFeitExportHelftTitel =>
      "פאנלים משנת 2027: הזרמה של עד 50%";
  @override
  String get regelFeitExportHelft =>
      "פאנלים שמתחילים לפעול בשנת 2027 או אחריה עשויים להיות מוגבלים להזנה של 50% מההספק שלהם עד שמותקן מונה חכם עם יחידת בקרה. מ-\u206620\u00A0kWp\u2069 המגבלה עשויה להישאר גם אחר כך. עד \u20662\u00A0kWp\u2069 המגבלה הזאת לא חלה. בצהריים שטופי שמש כדאי להשתמש בשאר בעצמך.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "תעריף רשת לפי שעה";
  @override
  String get regelFeitNettariefTijd =>
      "עם משאבת חום, עמדת טעינה או סוללה ביתית שחברת הרשת רשאית לשלוט בהן (§ 14a) ומונה חכם, אפשר לבחור תעריף רשת שמשתנה לפי שעות היום. חברת הרשת קובעת את השעות כל שנה.";
  @override
  String get regelFeitExportVastTitel =>
      "תשע שנים קצת יותר על הזנה לרשת";
  @override
  String get regelFeitExportVast =>
      "לקוחות PG&E ו-SCE שמגישים בקשה לחיבור פאנלים חדשים לפני סוף 2027 מקבלים במשך תשע שנים זיכוי מעט גבוה יותר על החשמל שהם מזינים לרשת.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "בעיה עם ספק החשמל?";
  @override
  String regelFeitHulp(String naam) =>
      "קודם מתלוננים אצל החברה. אין פתרון? $naam עוזרים לך בחינם.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "המענק לסוללה ביתית הולך וקטן";
  @override
  String get regelFeitAccusubsidie =>
      "המענק של הממשלה לסוללה ביתית יורד בשלבים. קובע היום שבו הסוללה מותקנת, לא יום ההזמנה.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "אין מס על חשמל שמזרימים לרשת";
  @override
  String get regelFeitBelastingvrij =>
      "אין מס הכנסה על מה שמקבלים עבור חשמל שמזרימים מהבית לרשת, עד תקרה שנתית.";
  @override
  String get regelFeitKortingWegTitel =>
      "אין יותר הטבת מס על הזרמה לרשת";
  @override
  String get regelFeitKortingWeg =>
      "על חשמל שהוזרם לרשת מאז 2026 אין יותר הטבת מס. לכן כדאי יותר מבעבר להשתמש בעצמך בחשמל הסולארי שלך.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "המחיר הקבוע נגמר אחרי 10 שנים";
  @override
  String get regelFeitTienJaarPrijs =>
      "מקבלים מחיר קבוע על החשמל הסולארי במשך 10 שנים. אחר כך כדאי לבחור קונה חדש או להשתמש ביותר חשמל בבית. בלי חוזה חדש לא מקבלים כלום.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "ההסדר הישן נמשך 10 שנים";
  @override
  String get regelFeitTienJaarOud =>
      "עדיין בהסדר הישן, שבו חשמל שהוזרם לרשת יורד מהצריכה שלך? הוא נגמר 10 שנים אחרי הפעלת הפאנלים. כדאי לברר את התאריך. אחריו עדיף להשתמש בחשמל הסולארי בבית.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "מענק לפאנלים סולאריים בבית";
  @override
  String get regelFeitSubsidiePanelen =>
      "אפשר לקבל מענק ממשלתי לפאנלים סולאריים על הבית. מגישים בקשה באתר הרשמי PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "עכשיו בלי מע״מ על פאנלים וסוללות";
  @override
  String get regelFeitGeenBtw =>
      "מתקינים פאנלים סולאריים או סוללה ביתית? עכשיו אין מע״מ. אחר כך הוא יהיה 5%. בקנייה בלי התקנה כן משלמים מע״מ.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "תוספת על הזרמה בשעות עומס";
  @override
  String get regelFeitPiekVergoeding =>
      "חברות הרשת חייבות לשלם על חשמל שבתים מזרימים בשעות עומס. כדאי לשאול את ספק החשמל אילו שעות אלה וכמה מקבלים.";
  @override
  String get regelFeitUurprijsTitel =>
      "לבחור מחיר לפי שעה";
  @override
  String get regelFeitUurprijs =>
      "עדיין מקבלים מחיר חודשי על חשמל שמזרימים לרשת? אפשר לבקש מספק החשמל מחיר לפי שעה. אז אפשר לקבל בחזרה חלק גדול יותר מהיתרה. אי אפשר לחזור למחיר חודשי.";
  @override
  String get regelFeitAftrekTitel =>
      "הטבת מס על פאנלים מ-2026";
  @override
  String get regelFeitAftrek =>
      "התקנת פאנלים סולאריים בבית ושילמת עליהם ב-2026? אפשר לקזז חלק ממס ההכנסה. רושמים את זה בדוח על 2026 ושומרים את החשבוניות.";
  @override
  String get regelFeitDelenTitel =>
      "לחלוק חשמל סולארי";
  @override
  String get regelFeitDelen =>
      "חשמל סולארי שלא משתמשים בו אפשר לחלוק דרך הרשת עם כתובות אחרות, למשל משפחה או שכנים. קודם צריך להירשם. הכללים מופיעים במקור.";
  @override
  String get regelFeitVerlooptTitel =>
      "לזיכוי שלך יש תוקף";
  @override
  String regelFeitVerloopt(int maanden) =>
      "זיכוי על חשמל שהוזרם לרשת תקף $maanden חודשים. אחר כך הוא כבר לא יורד מהחשבון. כדאי להשתמש בו בזמן.";
  @override
  String get regelFeitAnderHuisTitel =>
      "להשתמש בזיכוי לבית אחר";
  @override
  String get regelFeitAnderHuis =>
      "נשאר זיכוי על חשמל שהוזרם לרשת? אפשר להשתמש בו גם לבית אחר על שמך, אצל אותה חברת רשת או אותו ספק. כדאי לשאול.";
  @override
  String get regelFeitPerMaandTitel =>
      "קיזוז חודש בחודשו";
  @override
  String get regelFeitPerMaand =>
      "חשמל שמזרימים לרשת מקוזז רק מול חשמל שלוקחים מהרשת באותו חודש. לכן בחודשים שטופי שמש כדאי להשתמש כמה שיותר בבית.";
  @override
  String get regelFeitAanmeldenTitel =>
      "לרשום את הפאנלים הסולאריים";
  @override
  String get regelFeitAanmelden =>
      "פאנלים סולאריים שמחוברים לרשת חייבים ברישום אצל Eskom או אצל הרשות המקומית. החשמל מגיע ישירות מ-Eskom? אז הרישום חינם בינתיים למערכות עד 50 kVA.";
  @override
  String get regelFeitContractTitel =>
      "רוצים כסף על החשמל? צריך חוזה";
  @override
  String get regelFeitContract =>
      "מקבלים כסף על חשמל שמזרימים לרשת רק עם חוזה מול קונה. בלי חוזה החשמל עובר לרשת בחינם.";
  @override
  String get regelFeitHelftTitel =>
      "למכור עד חצי";
  @override
  String get regelFeitHelft =>
      "בדרך כלל אפשר למכור לרשת עד חצי מהחשמל של הגג. משק בית לא צריך לרשום עסק בשביל זה.";
  @override
  String get regelFeitKortingOverTitel =>
      "נשאר זיכוי מס משנים קודמות?";
  @override
  String get regelFeitKortingOver =>
      "אין יותר זיכוי מס פדרלי על פאנלים שהותקנו אחרי 2025. נשאר חלק מזיכוי קודם? אפשר להעביר אותו לדוח הבא.";
  @override
  String get regelFeitOudeDatumTitel =>
      "ההסדר הישן נגמר בתאריך קבוע";
  @override
  String get regelFeitOudeDatum =>
      "עדיין בהסדר הישן, שבו חשמל שהוזרם לרשת יורד מהצריכה שלך? הוא נגמר לכולם בתאריך שמופיע כאן. אחריו עדיף להשתמש בחשמל הסולארי בבית.";
  @override
  String get regelFeitMeldNaTitel =>
      "פאנלים סולאריים חדשים? צריך לרשום אותם";
  @override
  String regelFeitMeldNa(String naam) =>
      "צריך לרשום פאנלים סולאריים חדשים: $naam. רישום בתוך ארבעה שבועות מההפעלה הוא בזמן.";
  @override
  String get regelNetbeheerderDno =>
      "אצל חברת הרשת באזור שלך (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "קודם רושמים, אחר כך מפעילים";
  @override
  String regelFeitMeldVoor(String naam) =>
      "צריך לרשום פאנלים סולאריים לפני שהם מתחילים לייצר חשמל: $naam. לרוב חברת ההתקנה עושה זאת. כדאי לשאול.";
  @override
  String get regelFeitNulBtwTitel =>
      "אין מע״מ על פאנלים סולאריים בבית";
  @override
  String get regelFeitNulBtw =>
      "מתקינים פאנלים סולאריים על הבית? לא משלמים מע״מ על הפאנלים ועל ההתקנה.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "מערכת קטנה? אין מס הכנסה";
  @override
  String get regelFeitKleinBelastingvrij =>
      "נמכר חשמל מפאנלים סולאריים שעל הבית שלך? במערכת קטנה לא משלמים על זה מס הכנסה. במקור כתוב עד איזה גודל זה נכון.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "התשלום נמשך 20 שנה";
  @override
  String get regelFeitTwintigJaar =>
      "התשלום לפי חוק עבור חשמל שהוזרם לרשת נמשך 20 שנה. כדאי לברר מתי הוא נגמר אצלך. כך אפשר לבחור משהו חדש בזמן.";
  @override
  String get regelFeitUurMarktTitel =>
      "התשלום לפי המחיר באותו רגע";
  @override
  String get regelFeitUurMarkt =>
      "אין הסכם אחר עם חברת הרשת? אז התשלום עבור חשמל שהוזרם לרשת הוא לפי מחיר השוק באותו רגע. בשעות שמש הוא יכול להיות נמוך. למערכות קטנות נשאר תשלום מינימלי.";
  @override
  String get regelFeitOpAfstandTitel =>
      "הפחתה מרחוק של פאנלים בחירום";
  @override
  String get regelFeitOpAfstand =>
      "חייבת להיות אפשרות להפחית או לכבות מרחוק פאנלים סולאריים חדשים. זה קורה רק בחירום ברשת החשמל, כמוצא אחרון. לפעמים זה חל רק מגודל מסוים.";
  @override
  String get regelFeitStopcontactTitel =>
      "חשמל סולארי בהפסקת חשמל";
  @override
  String get regelFeitStopcontact =>
      "יש הפסקת חשמל? להרבה מערכות סולאריות יש מצב חירום עם שקע משלו. כדאי לברר כבר עכשיו איפה השקע ואיך מפעילים את מצב החירום.";
  @override
  String get regelFeitSteunTitel =>
      "תמיכה בפאנלים סולאריים בבית";
  @override
  String regelFeitSteun(String naam) =>
      "יש תמיכה בפאנלים סולאריים על הבית: $naam. כדאי לבדוק במקור אם אפשר לקבל אותה, לפני שמזמינים משהו.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'תצוגה פשוטה';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'מציגה רק מה צריך לעשות עכשיו, באותיות גדולות.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'יותר ניגודיות';
  @override
  String get meerContrastUitleg =>
      'טקסט כהה יותר וקצוות ברורים יותר, גם אם הטלפון לא מבקש זאת.';
  @override
  String get planAlleTijden =>
      'כל השעות וסימון';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'שעת התחלה, כפתור הפעלה ולמה', other: '\u200F$n מכשירים · שעות התחלה, כפתורי הפעלה ולמה');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)}, ${d.day} ב${maandNaam(d.month)}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'עדיין לא ידוע איך משלמים אצלך על החשמל. לכן האפליקציה עוד לא נותנת שעה. כדאי לבדוק בחשבון: אם יש בו שני מחירים שונים לקוט״ש, יש לך שעות זולות.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'זה נכון? על מצבר כתוב לרוב Ah. ${_ltr('$ah\u00A0Ah')} במתח ${_ltr('$volt\u00A0V')} הם ${_ltr('$kwh\u00A0kWh')}.';
  @override
  String get hintNachtGb =>
      'הכבאים בקורנוול ממליצים לא להפעיל מכונת כביסה או מייבש בלילה. עדיף לא בלילה?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'רכב: לטעון מ-$from עד $to בזרם של ${_ltr('$amps\u00A0A')} לכל פאזה. טעינה איטית שומרת על שיא החודש שלך נמוך.';
  @override
  String get ampMinVraag =>
      "מהו זרם הטעינה הנמוך ביותר של הרכב שלך?";
  @override
  String get autoTraagVerlies =>
      'טעינה איטית מאבדת מעט יותר חשמל במטען של הרכב.';
  @override
  String get frTempoNoot =>
      'Tempo: האפליקציה עוד לא יודעת מה צבע היום. היא מחשבת כל יום כיום כחול. בימים אדומים השעות היקרות עולות הרבה יותר.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'קודם לבחור תשובה.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'פאנלים: $dak, $wp לפאנל'
      '${hoek == null ? '' : ', שיפוע $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} השעות השתנו.'
      '${clockChanged ? ' השעון זז בשעה.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'ערים שנמצאו: $n';
  @override
  String plaatsGekozen(String naam) => 'נבחרה: $naam';
  @override
  String get verhuisdZelfdePlaats => 'עברת דירה באותה עיר?';
  @override
  String get helpGetallenFout =>
      'האפליקציה לא יכולה לקרוא את המספרים כרגע. כדאי לנסות שוב. לא מצליחים? אפשר פשוט לשלוח לנו הודעה רגילה.';
  @override
  String get checkGetallenFout => 'האפליקציה לא יכולה לקרוא את המספרים כרגע. כדאי לנסות שוב.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "השעות לפי שעון $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "בשביל מחירי החשמל והשעות הזולות באזור שלך, וגם בשביל מזג האוויר. בלי כתובת, בלי GPS: עיר קרובה מספיקה.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'ימים שטופי שמש: כל יום בין $van ל-$tot. נודיע לך אם זה ישתנה.';
  @override
  String get nieuweTelefoonBackup =>
      'הגיבוי האוטומטי כבוי בטלפון הזה.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "במשך ${_yamim(dagen)} הכול פתוח. אחר כך הרגע השמשי ביותר של היום נשאר בחינם; על השאר משלמים פעם אחת, אם רוצים.";
  @override
  String get welkomAuto =>
      "זה עובד גם עבור הרכב החשמלי שלך.";
  @override
  String get boilerKlokSeizoenDal =>
      "דוד: מעט מדי שמש בשבועות האלה. כדאי לחמם אותו בשעות הזולות.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "דוד: מעט מדי שמש בשבועות האלה. השעה לא משנה את החשבון.";
  @override
  String get boilerVoetDal =>
      "אין מספיק מים חמים בחורף? כדאי להוסיף טווח שני בשעות הזולות. לא לכוון את הדוד מתחת ל-\u206660\u00A0°C\u2069.";
  @override
  String get boilerVoetEenPrijs =>
      "אין מספיק מים חמים בחורף? כדאי להוסיף טווח שני. לא לכוון את הדוד מתחת ל-\u206660\u00A0°C\u2069.";
  @override
  String get anderBalkonVraag =>
      "גם מרפסת אחרת?";
  @override
  String get anderBalkonJa =>
      "כן, מקום אחר";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "המקום החדש: $name. ערכת המרפסת מותקנת עכשיו אחרת? אז האפליקציה מוחקת את ההצללה, את ההספק של הממיר ואת התפוקה של השנה שעברה. גם מה שהאפליקציה למדה על ערכת המרפסת נמחק. היומן והחיסכון נשארים."
      : "המקום החדש: $name. גג אחר או פאנלים אחרים? אז האפליקציה מוחקת את ההצללה, את ההספק של הממיר ואת התפוקה של השנה שעברה. גם מה שהאפליקציה למדה על הפאנלים נמחק. היומן והחיסכון נשארים.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'פחות מ-${_ltr('$watts\u00A0W')}';
  @override
  String get onleesbaarBackupTekst => 'יש לך גיבוי? אז אפשר לשחזר אותו.';
  @override
  String get onleesbaarBackupKnop => 'שחזור הגיבוי';
  @override
  String allesWissenBackupMap(String map) =>
      'הגיבויים שלך בתיקייה „$map” נשארים שם. אפשר למחוק אותם בעצמך.';
  @override
  String get toegankelijkheid => 'נגישות';
  @override
  String huisVerhuisdDoor(String naam) =>
      'הטלפון „$naam” יצר קוד חדש. צריך לבקש את הקוד החדש ולהזין אותו למטה.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'מישהו מבני הבית יצר קוד חדש. צריך לבקש את הקוד החדש ולהזין אותו.'
      : 'הטלפון „$naam” יצר קוד חדש. צריך לבקש את הקוד החדש ולהזין אותו.';
  @override
  String get huisNieuweCodeTitel => 'קוד קישור חדש';
  @override
  String get huisCodeInvullen => 'הזנת קוד';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'לא להציג שוב';
  @override
  String get tegelLabel => 'מתי להפעיל?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'ליד המכשיר';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam: התחלה בסביבות $aan, סיום בסביבות $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'ביחס לעונה, זה יום טוב.';
  @override
  String get maandZonMinder =>
      'הייתה פחות שמש מהרגיל לעונה הזו. זה בגלל מזג האוויר, לא בגללך.';
  @override
  String get maandZonMeer =>
      'הייתה יותר שמש מהרגיל לעונה הזו.';
  @override
  String get maandZonGewoon =>
      'הייתה שמש בערך כרגיל לעונה הזו.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "השעה כמעט לא משנה: הפעלה בין $van לבין $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: השעה כמעט לא משנה, הפעלה בין $van לבין $tot";
  @override
  String get heelGoedMoment => "רגע טוב מאוד";
  @override
  String get goedMoment => "רגע טוב";
  @override
  String get prijsVastZonSchatting =>
      "המחירים של מחר כבר ידועים. כמה שמש תהיה, זו עדיין הערכה.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'גיבוי אחרון: ${datumEind(datum)} נבדק: אפשר לקרוא את הקובץ.';
  @override
  String get backupNietLeesbaar =>
      'לא ניתן היה לקרוא בחזרה את הגיבוי החדש כמו שצריך. הגיבויים הקודמים נשארים. האפליקציה תנסה שוב מאוחר יותר.';
  @override
  String verhuisInhoud(int beurten) =>
      'רשומות ביומן של הקובץ הזה: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'כל מה שהאפליקציה בדקה';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'עדיין לא התקבלה תחזית.'
      : 'התחזית התקבלה לאחרונה: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'האפליקציה מניחה:';
  @override
  String aannameChipHoek(int hoek) =>
      'שיפוע $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt לפאנל';
  @override
  String get aannameChipsKlopt =>
      'נכון';
  @override
  String get aannameChipsHint =>
      'אפשר להקיש כדי לשנות זאת בהגדרות.';
  @override
  String get snelVragen =>
      'עכשיו או אחר כך?';
  @override
  String get snelVragenUitleg =>
      'כמה שמש מקבלים אם מתחילים בזמן אחר.';
  @override
  String snelGepland(String tijd, int pct) =>
      'מתחילים ב-$tijd, כמתוכנן? אז ${approxPercent(pct)} מהחשמל מגיע מהשמש שלך.';
  @override
  String snelNu(int pct) =>
      'מתחילים עכשיו? אז זה ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'עדיף מאוחר יותר? אז מתחילים לכל המאוחר ב-$tijd. זה כמעט טוב באותה מידה.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'זה חייב להיות תוך $duur? אז מתחילים ב-$tijd. כך ${approxPercent(pct)} מגיע מהשמש שלך.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      "תחזית חדשה: ההפעלה עכשיו ${_pre('ב', nu)} (קודם $was)";

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "ליקוי חמה $venster: כאן הירח מסתיר עד כ-${percent(procent)} מהשמש. הפאנלים מייצרים אז פחות חשמל.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'שעות מיוחדות היום';
  @override
  String get specialTitel =>
      'שעות מיוחדות, רק היום';
  @override
  String get specialUitleg =>
      'קיבלת הודעה מספק החשמל או מחברת הרשת על היום? אפשר להזין כאן את השעות. האפליקציה מתכננת היום סביבן. מחר הן נעלמות.';
  @override
  String get specialLieverNiet =>
      'עדיף לא להשתמש בחשמל אז';
  @override
  String get specialJuist =>
      'דווקא להשתמש בחשמל אז (בחינם או זול במיוחד)';
  @override
  String get specialVan =>
      'מאיזו שעה?';
  @override
  String get specialTot =>
      'עד איזו שעה?';
  @override
  String get specialFout =>
      'שעת הסיום חייבת להיות אחרי שעת ההתחלה.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'ביקשת לא להשתמש בחשמל היום מ-$from עד $to. האפליקציה לא מתכננת אז כלום.'
      : 'ציינת שהחשמל היום בחינם או זול במיוחד מ-$from עד $to. האפליקציה בוחרת בשעות האלה כשאפשר.';
  @override
  String get prijsVanafKnop =>
      'מחיר חדש מתאריך מסוים';
  @override
  String get prijsVanafUitleg =>
      'למשל חוזה חדש מ-1 בינואר. היום הזה יכול להיות גם בעבר. עד אותו יום האפליקציה מחשבת לפי המחיר של עכשיו, ואחר כך לפי החדש. מה שחסכת בשנים קודמות נשאר מחושב לפי המחיר הישן. אבל מה שחסכת באותה שנה לפני אותו יום מחושב אז לפי המחיר החדש.';
  @override
  String get prijsVanafDag =>
      'מתאריך';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'מ-$datum: $bedragen';
  @override
  String margeRand(int min) =>
      'האפליקציה שומרת מרחק של $min דקות מתחילת השעות הזולות ומסופן, אם התוכנית עדיין נכנסת. השעון במונה שלך עשוי לסטות מעט. $min הדקות האלה הן בחירה של האפליקציה עצמה.';
  @override
  String margeRandPastNiet(int min) =>
      'עם מרחק של $min דקות מתחילת השעות הזולות או מסופן, התוכנית הזו לא נכנסת. לכן היא קרובה לקצה. כדאי להקפיד על השעה הזו בדיוק.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "יש עץ או בית מול השמש? בוחרים עד איזו שעה או מאיזו שעה הפאנלים בצל. בשעות האלה האפליקציה מחשבת רק את האור מהשמיים, לא את השמש עצמה. האפליקציה זוכרת את היום שבו בחרת. בחודשים אחרים השמש נמצאת במקום אחר, ואז האפליקציה מחשבת את השעה בעצמה. עץ שמשיר את העלים שלו לא מתנהג לפי זה.";
  @override
  String get terugleverGrens =>
      "הממיר שלך רשאי להזרים לרשת לכל היותר";
  @override
  String get terugleverGrensUitleg =>
      "ריק = אין מגבלה. חברת הרשת או המתקין יודעים. האפליקציה משתמשת בזה רק לשעת הטעינה של הסוללה.";
  @override
  String accuLaadPas(String tijd) =>
      "כדאי שהסוללה תתחיל להיטען היום רק בסביבות $tijd. כך יישאר בה מקום כשיהיה לך יותר חשמל מהשמש ממה שמותר לייצא לרשת. לא כל אפליקציית סוללה יכולה לקבוע שעת התחלה.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "כדאי שהסוללה תתחיל להיטען מחר רק בסביבות $tijd. כך יישאר בה מקום כשיהיה לך יותר חשמל מהשמש ממה שמותר לייצא לרשת. לא כל אפליקציית סוללה יכולה לקבוע שעת התחלה.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "אם השמש תגיע כצפוי, כך נשמרים כ-\u2066$kwh\u00A0קוט״ש\u2069 של שמש שאחרת היו הולכים לאיבוד מעל מגבלת ההזנה לרשת, \u2066$watt\u00A0ואט\u2069.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "ל-SunMoment עדיין אין הרשאה להשתמש במצלמה. אפשר להפעיל את המצלמה בהגדרות הטלפון. או להדביק או להקליד את הקוד.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "בגרמניה ובלוקסמבורג משלמים גם דמי רשת לקוט״ש (Netzentgelt). הם מופיעים בחשבון. יש להוסיף אותם ל„$allInBelasting”.";
  @override
  String get allInEnerginet =>
      "האפליקציה לא מוסיפה את תעריף הרשת ואת תעריף המערכת של Energinet. הם מופיעים בנפרד בחשבון. יש להוסיף אותם ל„$allInBelasting”.";
  @override
  String get contractNorgespris =>
      "יש לך Norgespris? אז יש לבחור „$contractEen”. עם Norgespris מחיר החשמל זהה בכל שעה.";
  @override
  String get tariefPrijzenGelijk =>
      "המחירים שלך זהים. אז השעה לא משנה לחשבון. עדיף לבחור „$contractEen”.";
  @override
  String get blokGelijk =>
      'ההתחלה והסוף זהים. יש לבחור שעת סיום אחרת.';
  @override
  String get alNetUrenAlEr =>
      "השעות האלה כבר ברשימה.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "עוגל לרבעי שעה שלמים: $uren.";
  @override
  String get blokHalf =>
      'יש לבחור גם שעת התחלה וגם שעת סיום. אחרת הבלוק הזה לא נספר.';
  @override
  String get prijsAndereOok =>
      'כדאי להזין גם את המחיר השני.';
  @override
  String contractLiepKop(String datum) =>
      "החוזה היה בתוקף עד \u2066$datum\u2069. האם השעות הזולות והמחיר עדיין נכונים?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "עם המחירים לפי שעה שהאפליקציה מכירה עכשיו, התשלום היה בערך ${_ltr(verschil)} פחות לקוט״ש מאשר במחיר הקבוע הזה. יום או יומיים אומרים מעט על שנה שלמה.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "עם המחירים לפי שעה שהאפליקציה מכירה עכשיו, המחיר הקבוע הזה היה נמוך בערך ב-${_ltr(verschil)} לקוט״ש. יום או יומיים אומרים מעט על שנה שלמה.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'מכוונים מאוחר יותר? ההגדרה הנכונה תופיע אז באפליקציה.';
  @override
  String get gisterenAlGezet => 'הטיימר כבר כוון אמש? אפשר להשאיר אותו כך.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'מכוונים מאוחר יותר? יש לבחור את ההגדרה שבה הוא יסיים בסביבות $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: שהתוכנית תתחיל מחר בסביבות $tijd.';
  @override
  String get prijsVanafKosten =>
      'גם עלות הייצוא משתנה? יש לעדכן אותה באותו יום.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'השעה משנה מעט בחשבון';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'משאבת החום משתמשת בעצמה בשמש. נשאר מעט מדי למכשירים.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "אין";
  @override
  String stroomkaartGoedkoop(String tijden) => "זול: \u2066$tijden\u2069";
  @override
  String get stroomkaartTikHint => "אפשר להקיש על שעה לפרטים נוספים.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "נשאר בחינם: השעות הזולות של היום, ושל מחר ברגע שהמחירים ידועים.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag הפעלה של מכשיר יכולה לקבל ${_kwh(kwhDag)} שמש משלך, ${isToday ? 'היום' : 'מחר'} ${_kwh(kwhNu)}. האפליקציה אומרת „לחכות” רק אם יום מאוחר יותר נותן לפחות ${_ltr('$grens\u00A0kWh')} יותר.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag הפעלה של מכשיר יכולה לקבל ${_kwh(kwhDag)} שמש משלך, ${isToday ? 'היום' : 'מחר'} ${_kwh(kwhNu)}. ${isToday ? 'היום' : 'מחר'} אין רגע שמשי טוב למכשירים שלך, וביום ההוא כנראה יש.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "אותם פאנלים? אז האפליקציה מוחקת את ההצללה ואת מה שלמדה על הפאנלים. הפאנלים${batterij ? ' והסוללה' : ''} נשארים.";
  @override
  String get verhuisKoppelVraag =>
      "המכשירים המחוברים עוברים איתך?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "מחוברים: $namen.\n\nאם הם עוברים איתך, כדאי להשאיר את החיבורים. הם נשארים מאחור? אז האפליקציה מפסיקה לקרוא אותם ומוחקת את המפתחות והסיסמאות שלהם מהטלפון הזה. רק חלק עובר? אפשר להשאיר עכשיו ולנתק את השאר תחת „$plek”.";
  @override
  String get verhuisKoppelHoud => "להשאיר את החיבורים";
  @override
  String get verhuisKoppelWeg => "למחוק את החיבורים";
  @override
  String verhuisOokGewist(String namen) => 'נמחק גם: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'עם „$ja” נמחק גם: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "יש להזין מספר בין $van ל-$tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "גם מחירי החשמל שהזנת והתשובות שלך על החוזה נמחקים.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "הטיימר הזה לא מגיע רחוק יותר ממשך התוכנית. אז האפליקציה נותנת שעה להפעיל את המכשיר בעצמך.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "הגדרת את האפליקציה מחדש? אז יש לבחור את „$bestand”. יש בו את הנתונים שלך מקודם.";
  @override
  String get backupTelefoonKwijt =>
      "התיקייה בטלפון הזה? אז העותק ייעלם אם הטלפון יאבד או יישבר. לכן כדאי לשמור מדי פעם את הקובץ גם במקום אחר.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "קודם האפליקציה שומרת עותק של הנתונים הנוכחיים בתיקיית הגיבוי. בשם של העותק מופיע „voor-overzetten”.";
  @override
  String get verhuisKopieMislukt =>
      "יצירת העותק לא הצליחה. שום דבר לא השתנה. כדי להעביר את הנתונים בכל זאת, צריך קודם לכבות את הגיבוי האוטומטי.";
  @override
  String get backupVoorOverzetten =>
      "כדי לחזור למצב שלפני העברת קובץ, צריך לבחור את הקובץ שבשמו מופיע „voor-overzetten”.";
  @override
  String get backupGemaakt => "הגיבוי נוצר.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "יש לך מונה דיגיטלי והפאנלים לשקע שלך מספקים פחות מ-$watts וואט? אז אין צורך לרשום אותם. בכל מקרה אחר, יש לרשום אותם אצל מפעיל הרשת.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "לא מצאנו כאן מגבלה רשמית. האפליקציה מחשבת עם ערכות של עד $watts וואט.";
  @override
  String get regelStekkerMelden =>
      "יש לדווח על הערכה למפעיל רשת החשמל.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "מתחת ל-$watts וואט ועם מונה דיגיטלי אין צורך לדווח על הערכה. מ-$watts וואט ומעלה, או עם מונה ישן, יש לדווח עליה למפעיל רשת החשמל.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "כדאי לבדוק גם אם השעות הזולות באמת זולות יותר. אצל ספקים רבים המחיר זהה.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "תעריף רשת מעל הספק הייחוס שלך";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "עברת דירה. ייתכן שחברת הרשת שלך השתנתה.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "מה שקובע הוא איך הרכב נטען, לא החיבור של הבית. אם זה לא ידוע, יש לבחור פאזה אחת.";
  @override
  String get ampUitleg =>
      "הנתון מופיע באפליקציה או על תווית הנתונים של עמדת הטעינה. אם הרכב עצמו נטען בזרם נמוך יותר, יש לבחור את מה שהרכב מקבל.";
  @override
  String autoGemeten(String kw) =>
      "נמדד בעמדת הטעינה שלך: ${_ltr('$kw\u00A0kW')}.";
  @override
  String get autoGemetenOvernemen =>
      "להשתמש בזה";
  @override
  String get autoZelfUitleg =>
      "האפליקציה לא תציג אז זמני טעינה לרכב.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "אז לכוון את זרם הטעינה ל-${_ltr('$amps\u00A0A')}.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "האפליקציה מחשבת בינתיים עם פאזה אחת וזרם טעינה של ${_ltr('$amps\u00A0A')}. יש לך 3 פאזות או זרם אחר? אז כדאי לשנות את זה ב$where."
      : "האפליקציה מחשבת בינתיים עם פאזה אחת וזרם טעינה של ${_ltr('$amps\u00A0A')}. הטעינה בזרם אחר? אפשר לשנות את זה כאן: $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'מקרר: קוט״ש בשנה (על תווית האנרגיה)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "זה נכון? על מצבר כתוב לרוב Ah. ${_ltr('$ah\u00A0Ah')} הם ${withKwh(kwh12)} במתח ${_ltr('12\u00A0V')}, ${withKwh(kwh24)} במתח ${_ltr('24\u00A0V')} או ${withKwh(kwh48)} במתח ${_ltr('48\u00A0V')}.";
  @override
  String get ogOnderweg =>
      "בדרכים? אז יש לבחור ב$instellingen ← $grpPlaatsPanelen ← $grpPlaats את המקום שבו נמצאים עכשיו. כדאי לבדוק גם שכיוון הפאנלים עדיין נכון.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} ליום";
  @override
  String aannameOgVerbruik(String kwh) =>
      "צריכה קבועה ליום, בלי מכשירים גדולים: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "הסוללה יורדת מתחת ל-${percent(pct)} מהחלק השמיש? אז האפליקציה אומרת שביום הזה יש מעט חשמל. זו הרזרבה שלך, למקרה שתחזית מזג האוויר טועה.";
  @override
  String get aannameOgStart =>
      "האפליקציה לא יודעת כמה הסוללה מלאה? אז היא מחשבת כאילו החלק השמיש מלא למחצה.";
  @override
  String aannameOgWeg(String kwh) =>
      "לא בבית? אז האפליקציה מחשבת ${withKwh(kwh)} ליום. אם לא ממלאים כלום, זה רבע מהצריכה הקבועה.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "המחיר בשעות הזולות גבוה מהמחיר בשעות היקרות. זה נכון?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'טיפ נספר ברגע שמקישים על „$doeIk”.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "אין לך פאנלים סולאריים, והאפליקציה לא יכולה להציג את המחירים שלך לפי שעה. כל עוד זה המצב, הכול באפליקציה נשאר בחינם.";
  @override
  String get gratisVoorJouProefAl =>
      "אין לך פאנלים סולאריים, והמחיר שלך זהה כל היום. לכן שום דבר לא נעול: הכול באפליקציה נשאר בחינם. אם יתווספו פאנלים, שעות זולות או מחירים לפי שעה, לא תתחיל תקופת ניסיון חינמית חדשה. תקופת הניסיון הקודמת שלך ממשיכה לחול.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "הקובץ הזה גדול מדי. קובץ של SunMoment קטן בהרבה. אפשר לבחור את הקובץ שנוצר בטלפון הישן.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'מקומות: GeoNames (CC BY 4.0). עקומות צריכת החשמל של מכשירים: REFIT, University of Strathclyde (CC BY 4.0). שנת שמש לכל מקום: PVGIS, © האיחוד האירופי. האפליקציה עיבדה את הנתונים האלה.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "ריק = אין מגבלה. חברת הרשת או המתקין יודעים. האפליקציה תעדיף אז לשים מכשירים שצורכים הרבה בשעות שבהן הפאנלים מספקים יותר מהמגבלה.";
  @override
  String get eigenGrens =>
      "ההספק המרבי של החיבור שלך";
  @override
  String get eigenGrensUitleg =>
      "ריק = אין מגבלה. למשל המפסק הראשי או ההספק בחוזה שלך. האפליקציה מזהירה כשהמכשירים בתוכנית שלך יחד עוברים את המגבלה. רק הרכב מקבל אז שעה אחרת או זרם טעינה נמוך יותר, וכל השאר נשאר. ב-kW: \u20663 × 25\u00A0A\u2069 הם בערך \u206617\u00A0kW\u2069, \u20661 × 40\u00A0A\u2069 בערך \u20669\u00A0kW\u2069.";
  @override
  String get eigenGrensIt =>
      "באיטליה לרוב הבתים יש \u20663\u00A0kW\u2069; המונה מאפשר לפחות \u206610%\u2069 יותר, כלומר כ-\u20663.3\u00A0kW\u2069.";
  @override
  String eigenGrensNotitie(String kw) =>
      "אחד אחרי השני, לא יחד: כך קל יותר להישאר מתחת למגבלה של $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "בסביבות $tijd התוכנית שלך צורכת יחד בערך $kw. זה יותר מהמגבלה שלך של $grens. כדאי להפעיל מכשיר אחד מאוחר יותר.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "יחד: $lijst. האפליקציה מוסיפה הערכה של שאר הצריכה בבית.";
  @override
  String get eigenGrensDeAuto => "הרכב";
  @override
  String get eigenGrensDeBoiler => "הדוד";
  @override
  String eigenGrensAuto(String pad) =>
      "הרכב נטען אז? אפשר לבחור זרם טעינה נמוך יותר ($pad) או לטעון מאוחר יותר.";
  @override
  String get klaarVoor =>
      "מוכן לפני";
  @override
  String get klaarVoorUitleg =>
      "צריך לסיים בזמן? אז האפליקציה בוחרת את הרגע הטוב ביותר שמסתיים לפני כן.";
  @override
  String get klaarVoorGeen =>
      "אין שעה קבועה";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam (שעת סיום $tijd): בערך $kwh פחות שמש משלך מאשר ברגע הטוב ביותר.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam (שעת סיום $tijd): היום אין לזה מספיק שמש.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "מחר השמש לא תמלא את הסוללה שלך. רוצה לטעון אותה הלילה בשעות הזולות (${_ltr('$van–$tot')})? אז מספיקים בערך ${_ltr('$lo–$hi\u00A0kWh')}. הערכה בלבד: האפליקציה לא מחוברת לסוללה שלך, לא יודעת את המצב האמיתי ולא שולטת בשום דבר.";
  @override
  String get accuNetDynamisch =>
      "עם מחירים שמשתנים כל שעה האפליקציה לא מייעצת על טעינת הסוללה מהרשת הלילה: היא צריכה שעות זולות קבועות.";
  @override
  String get accuNetNiet =>
      "מחר השמש ממלאת את הסוללה שלך. טעינה מהרשת הלילה לא נחוצה אז. הערכה בלבד: האפליקציה לא מחוברת לסוללה שלך, לא יודעת את המצב האמיתי ולא שולטת בשום דבר.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "מחר השמש לא תמלא את הסוללה שלך. רוצה לטעון אותה הלילה בשעות הזולות (${_ltr('$van–$tot')})? אז מספיקים בערך ${_ltr('$lo–$hi\u00A0kWh')}. הערכה לפי המצב הנוכחי של הסוללה המחוברת שלך. האפליקציה לא שולטת בשום דבר.";
  @override
  String get accuNetNietGemeten =>
      "מחר השמש ממלאת את הסוללה שלך. טעינה מהרשת הלילה לא נחוצה אז. הערכה לפי המצב הנוכחי של הסוללה המחוברת שלך. האפליקציה לא שולטת בשום דבר.";
  @override
  String get accuZonderPanelen =>
      "בלי פאנלים, הסוללה נטענת רק מהרשת.";
  @override
  String accuNetPct(String lo, String hi) =>
      "זה בערך $lo עד $hi% מהסוללה שלך.";
  @override
  String get accuNetPiek =>
      "כדאי לטעון לאט, בפיזור על פני השעות האלה, לא בהספק מלא: כך הטעינה לא יוצרת שיא חודשי חדש.";
  @override
  String get accuNetGrens =>
      "כדאי לטעון לאט, בפיזור על פני השעות האלה, לא בהספק מלא: כך הבית, יחד עם הרכב ומכשירים אחרים, נשאר בקלות רבה יותר מתחת לגבול שלך.";
  @override
  String get vergelijkMetPanelen =>
      "עם פאנלים, החישוב הזה עוסק רק בחשמל שנלקח מהרשת.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "כאן הקיזוז נעשה לפי פרקי זמן: חשמל סולארי שמייצאים ביום נחשב בדרך כלל פחות כשצורכים חשמל בערב. לכן משתלם להשתמש בו בבית ביום.";
  @override
  String get regelPiekPerDag =>
      "חלק מדמי הרשת תלוי ברבע השעה עם הצריכה הגבוהה ביותר בכל יום. שיאי היום האלה מצטברים לאורך כל החשבון. הרבה מכשירים גדולים בבת אחת מייקרים אותו.";
  @override
  String get regelPiekAfschakelen =>
      "יש לך הספק מוסכם בחוזה. אם משתמשים ביותר בבת אחת, המונה מנתק את החשמל וצריך להחזיר אותו. הרבה מכשירים גדולים בבת אחת עלולים לגרום לכך.";
  @override
  String get piekNotitieAfschakelen =>
      "אחד אחרי השני, לא בבת אחת: כך נשארים מתחת להספק המוסכם והמונה לא ינתק את החשמל.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "החוזה בתוקף עד";
  @override
  String get contractTotUitleg =>
      "רוצים להזין את תאריך הסיום? כשישה שבועות לפני כן יופיע כרטיס רגוע אחד לבדיקת החוזה.";
  @override
  String get nietIngevuld =>
      "לא מולא";
  @override
  String contractEindeKop(String datum) =>
      "החוזה בתוקף עד $datum. זמן טוב לבדוק בנחת:";
  @override
  String get contractKijkUren =>
      "האם יש בו שעות זולות, ואילו";
  @override
  String get contractKijkTerug =>
      "כמה עולה או מכניס החשמל שמייצאים";
  @override
  String get contractKijkSoort =>
      "מחיר קבוע או מחיר לפי שעה";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "להשוות ייצוא";
  @override
  String get terugVergelijkUitleg =>
      "כמה ייצוא חשמל יכניס בהצעה אחרת? אפשר להזין את הסכומים של הצעה שנמצאה.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "התשלום על ייצוא כרגע: ${_ltr(vergoeding)} לקוט״ש.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "עלות הייצוא כרגע: ${_ltr(kosten)} לקוט״ש.";
  @override
  String get terugVergelijkJouwVast =>
      "עלות הייצוא בשנה (סכום קבוע או לפי מדרגה)";
  @override
  String get terugVergelijkVergoeding =>
      "תשלום על ייצוא בהצעה, לקוט״ש";
  @override
  String get terugVergelijkKosten =>
      "עלות ייצוא בהצעה, לקוט״ש (אם אין, להשאיר ריק)";
  @override
  String get terugVergelijkVast =>
      "עלות ייצוא בהצעה לשנה, סכום קבוע או לפי מדרגה (אם אין, להשאיר ריק)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "בייצוא כמו בשנה שעברה (${withKwh(kwh)}), ההצעה הזו מכניסה ${approx(bedrag)} יותר בשנה. זו הערכה.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "בייצוא כמו בשנה שעברה (${withKwh(kwh)}), החוזה הנוכחי מכניס ${approx(bedrag)} יותר בשנה. זו הערכה.";
  @override
  String get terugVergelijkNodig =>
      "יש להזין את התשלום על ייצוא בהצעה ואת הייצוא של השנה שעברה. אז האפליקציה משווה.";
  @override
  String get terugVergelijkEigenNodig =>
      "יש להזין קודם את התשלום על ייצוא בחוזה הנוכחי. אז האפליקציה תוכל להשוות.";
  @override
  String get terugVergelijkGrens =>
      "כך מחשבים: הקוט״ש של השנה שעברה כפול התשלום פחות העלות לקוט״ש, פחות העלות לשנה. עלויות אחרות והנחות לא נכללות.";
  @override
  String get terugVergelijkUurprijs =>
      "על מה שמזרימים לרשת מקבלים את המחיר של כל שעה. לכן האפליקציה לא יכולה להשוות את זה לתשלום קבוע.";
  @override
  String get slimStekkerKopieer =>
      "העתקת שעות לשקע חכם";
  @override
  String get slimStekkerUitleg =>
      "טקסט רגיל לאפליקציה של השקע או של הרכב. שום דבר לא מחובר ולא נשלח.";
  @override
  String slimStekkerAuto(String venster) =>
      "טעינת הרכב: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "הועתק. אפשר להדביק באפליקציה של השקע או של הרכב.";
  @override
  String get machineNotitie =>
      "הערה ליד המכשיר";
  @override
  String get machineNotitieUitleg =>
      "שורה אחת שרואים ליד המכשיר, למשל: לבחור בתוכנית Eco 40.";
  @override
  String get systeemTitel =>
      "המערכת שלך";
  @override
  String get systeemUitleg =>
      "לשימוש בהמשך: מי התקין ועד מתי בתוקף האחריות. אפשר להשאיר הכול ריק. זה נשמר בגיבוי.";
  @override
  String get systeemInstallateur =>
      "מתקין";
  @override
  String get systeemGeplaatst =>
      "הותקן בתאריך";
  @override
  String get systeemGarantie =>
      "אחריות עד";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "מצב: ${percent(pct)} ($moment). האפליקציה מחשבת משם.";
  @override
  String get boilerOpwarmUren =>
      'זמן חימום (ממים קרים)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "מקור: \u2066MeteoSwiss\u2069 (\u2066ICON-CH\u2069), \u2066CC BY 4.0\u2069, בעיבוד";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "גנרטור: ${isToday ? 'היום' : 'מחר'} לא צריך. השמש ממלאת את הסוללה בכל מקרה.";
  @override
  String ogWeerVoor(String plaats) =>
      "מזג האוויר הוא של $plaats. במקום אחר? אפשר לבחור את המקום ($instellingen ← $grpPlaatsPanelen ← $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "יותר מ-$max? יש לבחור $max. ב$pad מוסיפים את השאר כמשטח גג שני.";
  @override
  String get aannamePanelenGeschat =>
      "מספר הפאנלים הוא הערכה: בזמן ההגדרה הוא עוד לא היה ידוע.";
  @override
  String get accuStandHuisUitleg =>
      "אפשר לבדוק באפליקציה של הסוללה או הממיר ולהזין את האחוז שמופיע שם.";
  @override
  String get allInZonderNettarief =>
      "לזה מתווסף תעריף הרשת של חברת הרשת. האפליקציה מחשבת אותו.";
  @override
  String frAchtUren(String duur) =>
      "בצרפת, למונה עם שעות זולות יש 8 שעות זולות ביום. הוזנו $duur. אולי חסר טווח, למשל אחר הצהריים?";
  @override
  String totaalBeurten(int runs) =>
      '${_paamim(runs)} על השמש';
  @override
  String get hetHelePlan =>
      "התוכנית כולה";
  @override
  String get gebruiktAanname =>
      "זו הפעלה רגילה: האפליקציה מניחה את הצריכה הזו.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: לפי האפליקציה תוכנית נמשכת $duur.";
  @override
  String get timerAndersKop =>
      "לא בדיוק מתאים?";
  @override
  String timerAndersUitleg(String geen) =>
      "המכשיר מאפשר רק שעת התחלה, למשל התחלה ב-10:00? אז יש לבחור ב„$geen” ולכוון את השעה ידנית. האפליקציה מתכננת אז רק בימים שמישהו בבית. הטיימר לא יורד עד כמה שהאפליקציה אומרת? אז מפעילים את המכשיר באותו רגע.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "הסוללה לשקע שלך לא מתמלאת: השמש שלך מכניסה אליה ${approxKwh(kwh)}. מה שמפעילים ביום מגיע ישר מהפאנלים.";
  @override
  String kaartSluitenVan(String titel) =>
      "סגירה: $titel";
  @override
  String geteldAls(String bedrag) =>
      "נספר כ-$bedrag לקוט״ש.";
  @override
  String get ogGeneratorOok =>
      "טוענים מחשמל חוף או בזמן נסיעה? אפשר להזין כאן את השעות ואת ה-kW.";
  @override
  String get ecoDuurtLanger =>
      "אבל זה לוקח יותר זמן.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam (שעת סיום $tijd): זה יקר יותר מהרגע הזול ביותר.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam (שעת סיום $tijd): זה לא נכנס. בלי שעת הסיום הזו היה רגע מתאים.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'לא עודכן: הבית של הקישור הזה נמחק, ולכן האפליקציה כבר לא משתפת דבר. כדי לשתף שוב, יש להקיש על „$huisOntkoppelen”. אחר כך יש לבקש את הקוד שבטלפון השני ולהקיש על „$huisHebCode”.';
  @override
  String get uitnodigingUitleg =>
      'אפשר לשלוח את הקוד הזה לטלפון החדש או לסרוק בו את קוד ה-QR. הטלפון ההוא יציג מספר; יש להקיש כאן על אותו מספר. רק אז הוא מקושר.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'בתוקף עד $tijd, לטלפון אחד.';
  @override
  String get uitnodigingGeldig =>
      'הקוד עובד פעם אחת, למשך 10 דקות.';
  @override
  String get uitnodigingMaken =>
      'ההזמנה נוצרת…';
  @override
  String get uitnodigingGeenVerbinding =>
      'אין קשר לשרת הקישור. אפשר לנסות שוב.';
  @override
  String uitnodigingVerzoek(String naam) =>
      'בקשת קישור מ-$naam. איזה מספר מופיע בטלפון ההוא?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'בקשת קישור מטלפון. איזה מספר מופיע בטלפון ההוא?';
  @override
  String get uitnodigingWeigerKnop =>
      'לא מוכר, לדחות';
  @override
  String get uitnodigingGeweigerd =>
      'נדחה. שום דבר לא שותף.';
  @override
  String get uitnodigingKlaar =>
      'מקושר. הנתונים של הבית משותפים עכשיו.';
  @override
  String get uitnodigingMislukt =>
      'הקישור לא הצליח. שום דבר לא שותף; צריך ליצור קוד חדש.';
  @override
  String get uitnodigingFoutGetal =>
      'המספר לא היה נכון. שום דבר לא שותף; צריך ליצור קוד חדש.';
  @override
  String get uitnodigingTeVeel =>
      'הקוד הזה שימש שני טלפונים. ליתר ביטחון הוא נעצר; שום דבר לא שותף.';
  @override
  String get uitnodigingVerlopen =>
      'תוקף הקוד הזה פג. שום דבר לא שותף.';
  @override
  String get uitnodigingNieuw =>
      'יצירת קוד חדש';
  @override
  String get uitnodigingGetalTitel =>
      'יש להקיש על המספר הזה בטלפון שכבר מקושר';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'יש להקיש על המספר $getal בטלפון שכבר מקושר.';
  @override
  String get uitnodigingWachten =>
      'ממתינים לטלפון השני…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'ממתינים ל-$naam…';
  @override
  String get uitnodigingAfgelopen =>
      'הקוד הזה כבר לא עובד. צריך לבקש קוד חדש.';
  @override
  String get hOntkoppeld =>
      'הניתוק בוצע. הטלפון הזה כבר לא משתף דבר.';
  @override
  String get hOntkoppeldLater =>
      'הניתוק בוצע. השרת יעודכן ברגע שהחיבור יחזור.';
  @override
  String get hTeVaakGeprobeerd =>
      'יותר מדי ניסיונות קישור מהרשת הזו בשעה האחרונה. כדאי לנסות שוב בעוד שעה.';
  @override
  String hTeVaakOver(int m) =>
      'יותר מדי ניסיונות קישור מהרשת הזו בשעה האחרונה. כדאי לנסות שוב בעוד ${_plural(m, one: 'דקה אחת', two: 'שתי דקות', other: '\u2066$m\u2069 דקות')}.';
  @override
  String get hScanGeenCode =>
      'קוד ה-QR הזה אינו קוד קישור. יש לכוון את המצלמה לקוד ה-QR בטלפון השני.';
  @override
  String get hNogSteedsOnleesbaar =>
      'עדיין לא ניתן לקרוא. אפשר לשחזר את הגיבוי או להגדיר את האפליקציה מחדש.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "לקחת גם את מפתחות המכשירים (מוצפנים)";
  @override
  String get backupSleutelsUitleg =>
      "כך לא צריך לחבר מחדש את המכשירים בטלפון חדש. המפתחות נכנסים לקובץ מוצפנים, עם משפט סיסמה שרק לך ידוע.";
  @override
  String get backupSleutelsKies =>
      "בחירת משפט סיסמה";
  @override
  String get backupSleutelsWaarschuwing =>
      "צריך לפחות 10 תווים. בלי משפט הסיסמה הזה אי אפשר להחזיר את המפתחות. לא נוכל לעזור בזה. כדאי לרשום אותו במקום בטוח.";
  @override
  String get backupSleutelsVeld =>
      "משפט סיסמה";
  @override
  String get backupSleutelsNogEens =>
      "משפט הסיסמה שוב";
  @override
  String get backupSleutelsTeKort =>
      "צריך לפחות 10 תווים.";
  @override
  String get backupSleutelsNietGelijk =>
      "שני משפטי הסיסמה לא זהים.";
  @override
  String get backupSleutelsAan =>
      "הפעלה";
  @override
  String get backupSleutelsTerugVraag =>
      "להחזיר את מפתחות המכשירים?";
  @override
  String get backupSleutelsTerugUitleg =>
      "בקובץ הזה נמצאים מפתחות המכשירים, מוצפנים. אפשר להקליד את משפט הסיסמה כדי להחזיר אותם. מדלגים על זה? אז מחברים את המכשירים מחדש.";
  @override
  String get backupSleutelsFout =>
      "משפט הסיסמה הזה לא נכון. אפשר לנסות שוב.";
  @override
  String get backupSleutelsOverslaan =>
      "דילוג";
  @override
  String get backupSleutelsKlaar =>
      "מפתחות המכשירים הוחזרו.";
  @override
  String get backupSleutelsMislukt =>
      "ההחזרה לא הצליחה. צריך לחבר את המכשירים מחדש.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "צריך להתחבר מחדש לחיבורים האלה: $namen.";
  @override
  String get huisCodeLabel =>
      'קוד קישור. אפשר להעתיק או לשתף.';
  @override
  String get backupSleutelsNietMee =>
      "הפעם לא היה אפשר להכניס את מפתחות המכשירים לקובץ. אפשר לנסות שוב מאוחר יותר.";
  @override
  String get backupMetSleutels =>
      "כולל מפתחות המכשירים, מוצפנים.";
  @override
  String get backupZonderSleutels =>
      "בלי מפתחות המכשירים. כדאי ליצור גיבוי חדש.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "צריך יותר תווים שונים.";
  @override
  String get backupSleutelsToon =>
      "הצגת משפט הסיסמה";
  @override
  String get backupSleutelsVerberg =>
      "הסתרת משפט הסיסמה";
  @override
  String get backupSleutelsOokHier =>
      "לקחת אותם גם בטלפון הזה";
  @override
  String backupSleutelsDatum(String datum) =>
      "הקובץ הזה מתאריך ${datumEind(datum)} יש להשתמש במשפט הסיסמה שהיה אז.";
  @override
  String get backupSleutelsInloggen =>
      "ייתכן שחלק מהחיבורים יבקשו בכל זאת להתחבר מחדש.";
  @override
  String get backupSleutelsUitMelding =>
      "גיבויים חדשים כבר לא כוללים את מפתחות המכשירים. קבצים ישנים יותר עדיין כוללים אותם, מוצפנים.";
  @override
  String get backupSleutelsVoorstel =>
      "בשדות למטה כבר מחכה לך משפט סיסמה חזק: חמש מילים באנגלית שנבחרו באקראי. כדאי לרשום אותו או לשמור אותו במנהל הסיסמאות. אפשר גם להקליד משפט משלך.";
  @override
  String get backupSleutelsAndere =>
      "משפט סיסמה אחר";
  @override
  String get backupSleutelsGekopieerd =>
      "משפט הסיסמה הועתק. כדאי לשמור אותו במקום בטוח.";
  @override
  String get backupSleutelsTeZwak =>
      "קל מדי לנחש את משפט הסיסמה הזה. אפשר להאריך אותו במילים שאין ביניהן קשר, או להשתמש במשפט המוצע.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "תוקף רשימת הכללים שבוטלו פג ב-$datum. האפליקציה עדיין משתמשת בה, אבל לא הצליחה לקבל רשימה חדשה יותר.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "להתחבר מחדש";
  @override
  String get verhuisSleutelsInBestand =>
      "בקובץ הזה נמצאים מפתחות המכשירים, מוצפנים. כדאי להחזיק את משפט הסיסמה בהישג יד.";
  @override
  String get nieuweTelefoonSleutels =>
      "החזרת מפתחות המכשירים";
  @override
  String get huisMetingenDelenAan =>
      "שיתוף המדידות שלי עם בני הבית";
  @override
  String get uitnodigingGastMislukt =>
      "הטלפון הזה לא הצליח לשמור את הקישור. צריך לבקש קוד חדש.";
  @override
  String get uitnodigingWachtOvername =>
      "ממתינים שהטלפון השני יקבל אותו…";
  @override
  String get uitnodigingNietOvergenomen =>
      "הטלפון השני לא קיבל אותו. צריך ליצור קוד חדש.";
  @override
  String get uitnodigingGeenGetal =>
      "לא רואים מספר בטלפון החדש? אז יש להקיש על „$uitnodigingWeigerKnop”.";
  @override
  String get uitnodigingBlijvenProberen =>
      "אין חיבור. ממשיכים לנסות.";
  @override
  String get huisUitlegPrijs =>
      "אפשר לקשר את הטלפונים בבית. אז רואים מה מישהו אחר כבר הפעיל. הכול מוצפן; אנחנו לא יכולים לקרוא את זה.";
  @override
  String get huisAlleenZonPrijs =>
      "בני הבית רואים מה הפעלת היום או אתמול ומתי, וגם „$alGedaan”. מה שחסכת נספר רק בטלפון שלך. „$vandaagNiet” נשאר שלך.";
  @override
  String get uitnodigingNieuweApp =>
      "עדיין אין SunMoment בטלפון? יש להתקין את האפליקציה, להקיש על „$alElders” במסך הראשון ולהדביק את הקוד.";
  @override
  String get uitnodigingEerstApp =>
      "בטלפון השני עדיין אין SunMoment? קודם יש להתקין בו את האפליקציה. הקוד עובד רק 10 דקות.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "בסך הכול כ-${_ltr('$totaal kWp')} ($wp לכל פאנל)";
  @override
  String get iOntkoppelenMislukt =>
      "הניתוק לא הצליח. יש לנסות שוב.";
  @override
  String get iOostEnWest =>
      "מזרח ומערב";
  @override
  String iRichtingGeschat(String richting) =>
      "עד שיתברר, האפליקציה מחשבת לפי הצד השמשי ביותר: $richting.";
  @override
  String get iKwpWeetIk =>
      "ההספק הכולל ידוע לי (${_ltr('kWp')})";
  @override
  String get iKwpVeld =>
      "הספק כולל";
  @override
  String get iKwpUitleg =>
      "מופיע בהצעת המחיר או באפליקציה של הממיר. האפליקציה מחשבת את מספר הפאנלים.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: אם חייבים, עדיף ${_pre('ב', tijd)}";
  @override
  String get lVoorDeZon =>
      "לפני שעות השמש, כדי שהשמש תישאר למייבש הכביסה.";
  @override
  String get bwZonEnPrijs =>
      "נבחר לפי השמש ומחיר החשמל יחד.";
  @override
  String get sJaarBedragFout =>
      "להזין סכום לשנה, עם פסיק או נקודה.";
  @override
  String get sGetalGroterDanNul =>
      "להזין מספר גדול מ-0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "בלי שמש הבית משתמש ב-${_ltr('$avondKw\u00A0kW')} בערב (המספר שלך) וב-${_ltr('$nachtKw\u00A0kW')} בלילה (בחירה של האפליקציה).${warmtepompKw == null ? '' : " משאבת החום שלך נספרת גם אחרי השקיעה: בערך ${_ltr('$warmtepompKw\u00A0kW')}."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "לפי מה שמילאת, חוזרים ${percent(pct)} ממה שנכנס. לפי זה האפליקציה מחשבת.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "סוללה $nu במדידה האחרונה ($tijd), הכי נמוך $laag, הכי גבוה $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "נמדד כשהאפליקציה הייתה פתוחה, כאן או בטלפון של מישהו מבני הבית.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'הופעל ${_pre('ב', aan)} · סיום בסביבות $klaar';
  @override
  String akAanKlaar(String aan) =>
      'הופעל ${_pre('ב', aan)} · הסתיים';
  @override
  String get akAllesKlaar =>
      'הכול הסתיים.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment היא אפליקציה עצמאית של Gala Apps. היצרנים שמוזכרים כאן לא יצרו, לא בדקו ולא אישרו את האפליקציה, ואינם נותנים עזרה בה. שמות המותגים שייכים לבעליהם ומופיעים כאן רק כדי לומר איזה מכשיר אפשר לקרוא.";
  @override
  String get koppelAlleenEigen =>
      "יש לחבר רק מכשיר ששייך לך או שמותר לך לנהל. אם הוא של בעל הדירה או של מישהו אחר, כדאי לשאול קודם. אין לעקוף אף פעם סיסמה או אבטחה אחרת.";
  @override
  String get koppelGevorderden =>
      "למשתמשים מתקדמים";
  @override
  String get koppelGevorderdenUitleg =>
      "המכשירים האלה נקראים דרך Modbus או ממשק אחר בלי סיסמה. את הממשק מפעילים לבד או בעזרת המתקין. כדאי לקרוא קודם את האזהרה.";
  @override
  String get koppelOpenWaarschuwing =>
      "כדאי לקרוא את זה לפני הפעלת הממשק הזה. אין לו סיסמה. כשהוא פעיל, כל מכשיר ברשת הביתית שלך, גם של אורח או מכשיר נגוע, יכול לקרוא את המכשיר שלך, ולפעמים גם לשלוט בו. אין לפתוח בנתב פורט למכשיר הזה. כשלא משתמשים יותר בחיבור, יש לכבות שוב את הממשק: ניתוק ב-SunMoment לא עושה את זה. יש ספק? עדיף להשאיר אותו כבוי; האפליקציה עובדת גם בלי חיבור.";
  @override
  String get koppelOpenUit =>
      "כשלא משתמשים בו יותר, יש לכבות שוב את הממשק במכשיר.";
  @override
  String get koppelNieuwLabel =>
      "החיבור חדש ועוד נבדק מעט. הבדיקה מראה מיד אם הוא עובד אצלך.";
  @override
  String get koppelNieuwUitleg =>
      "החיבור הזה נבנה לפי התיעוד של היצרן, אבל עוד לא אושר בדוח בדיקה ממכשיר אמיתי; הבדיקה למטה מראה מיד אם הוא עובד אצלך.";
  @override
  String get koppelGarantieAlgemeen =>
      "האפליקציה רק קוראת מדידות ולא שולחת הגדרות למכשיר. האחריות היא של היצרן; במקרה של ספק כדאי לבדוק את תנאי האחריות.";
  @override
  String get koppelGarantieMaker =>
      "האפליקציה רק קוראת; במקרה של ספק כדאי לבדוק את תנאי האחריות.";
  @override
  String get koppelGarantieBosch =>
      "האפליקציה יוצרת פעם אחת מפתח גישה בשער ולא שולחת הגדרות אחרות. ניתוק לא מסיר את המפתח הזה מהשער. במקרה של ספק כדאי לבדוק את תנאי האחריות.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL כותבת שכל שימוש לא נכון מסיים את האחריות.";
  @override
  String get koppelGarantieAnker =>
      "Anker כותבת ששימוש לא נכון עלול לפגוע באחריות או לגרום נזק למכשיר.";
  @override
  String get koppelGarantieVictron =>
      "Victron מספקת את Modbus TCP כמות שהוא, בחינם וללא אחריות.";
  @override
  String get koppelGarantieFritz =>
      "AVM לא נותנת אחריות על הממשק הזה ועשויה לשנות אותו בלי הודעה מראש.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong כותבת שהשימוש בממשק הזה הוא על אחריותך ושהיא לא לוקחת עליו שום אחריות.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber כותבת שהיא לא מבטיחה יציבות, תמיכה או תאימות לחיבורים עצמאיים כמו זה.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU כותב שהשימוש בממשק הזה הוא על אחריותך ושהוא עשוי להשתנות.";
  @override
  String get vKoppelDruk =>
      "המכשיר עונה, אבל כרגע לא נותן נתונים. אולי הוא רק עולה. אפשר לנסות שוב בעוד דקה.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "השרת של ${_ltr(merk)} מבקש מהאפליקציה להמתין. אפשר לנסות שוב בעוד רבע שעה.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "השרת של ${_ltr(merk)} מחזיר שגיאה כרגע. אין מה לעשות מהצד שלך. אפשר לנסות שוב מאוחר יותר.";
  @override
  String get vKoppelKaartOnbekend =>
      "המכשיר נותן תשובה שהאפליקציה לא מכירה. אפשר להקיש כאן כדי לבדוק אותו שוב.";
  @override
  String get vKoppelEcoflowHoofd =>
      "זו לא היחידה הראשית במערכת EcoFlow שלך. יש להקליד את כתובת ה-IP של היחידה הראשית.";
  @override
  String get vKoppelFritzGeenMeter =>
      "ה-FRITZ!Box שלך עונה, אבל כרגע לא רואה FRITZ!Smart Energy 250. האם הוא דולק ורשום ב-FRITZ!Box?";
  @override
  String get vKoppelGeenVerseMeting =>
      "המכשיר עונה, אבל אין לו כרגע מדידה עדכנית. כדאי לבדוק באפליקציה של המכשיר אם הוא עדיין מודד.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "ימים שנספרו: $n מתוך $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "הפאנלים שלך מספקים בערך ${percent(pct)} ממה שהאפליקציה מצפה. זה גבוה במיוחד. האם מספר הפאנלים וההספק לכל פאנל נכונים?";
  @override
  String get vWaakhondGrens =>
      "הוזנה מגבלה לכמות החשמל שמותר להזרים לרשת. בימים שטופי שמש המגבלה הזאת יכולה להאט את הפאנלים. במקרה כזה תפוקה נמוכה יותר היא רגילה.";
  @override
  String get vCsvLeeg =>
      "אין עדיין הפעלות ביומן שלך, ולכן אין עדיין מה לשתף.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'לפי חודש';
  @override
  String get perMaandTelefoon =>
      'אלה ההפעלות של הטלפון הזה.';
  @override
  String perMaandEerder(String sinds) =>
      'האפליקציה כבר לא יודעת מאיזה חודש ההפעלות הישנות יותר. הן כן נספרות ב„$sinds”.';
  @override
  String eersteBeurt(String maand) =>
      'הפעלה ראשונה: $maand';
  @override
  String get balkonOvernemen =>
      'יש לי הערכה הזאת';
  @override
  String get balkonOvernemenUitleg =>
      'אז האפליקציה מתכננת את המכשירים לפי השמש של הערכה הזאת.';
  @override
  String klokVerzetOp(String datum) =>
      'השעון זז בשעה בתאריך $datum. כדאי להסתכל כאן שוב אז: השעה יכולה להיות אחרת.';
  @override
  String meldTijdTip(String tijd) =>
      'בדרך כלל המכשירים מופעלים בסביבות $tijd. ההתראה יכולה להגיע רגע לפני.';
  @override
  String meldTijdZet(String tijd) =>
      'להעביר את ההתראה לשעה $tijd';
  @override
  String get nachtMeten =>
      'לחשב לפי מונה החשמל';
  @override
  String get nachtMetenUitleg =>
      'כדאי לקרוא את המונה לפני השינה ואחרי הקימה, עם הספרות אחרי הנקודה. בשעות האלה לא להפעיל מכונת כביסה או מדיח ולא לטעון רכב. מופיעים שני מספרים? יש לחבר אותם.';
  @override
  String get nachtStandAvond =>
      'קריאה לפני השינה';
  @override
  String get nachtStandOchtend =>
      'קריאה אחרי הקימה';
  @override
  String get nachtUren =>
      'שעות ביניהן';
  @override
  String nachtUitkomst(String watt) =>
      'הבית משתמש אז בערך $watt.';
  @override
  String get nachtKanNiet =>
      'זה לא יכול להיות נכון. כדאי לבדוק שוב את הקריאות ואת השעות.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "לכן ההתחלה תהיה בסביבות $echt ולא בזמן הטוב ביותר, בסביבות $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "אם מכוונים את הטיימר ב-$tijd, ההתחלה תהיה בזמן הטוב ביותר.";
  @override
  String aiMorgenAan(String tijd) =>
      'להפעיל מחר ${_pre('ב', tijd)}.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'אין היום זמן מתאים בשביל: $namen.' : 'אין מחר זמן מתאים בשביל: $namen.'} ביקשת לא לתכנן דבר בין $van ל-$tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: היום מהסוללה שלך, מ-$tijd" : "$name: מחר מהסוללה שלך, מ-$tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "עכשיו יש ${_ltr('$kw\u00A0kW')} עודף, מספיק ל: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "המחירים לפי שעה כאן הם תחזית (עדכון אחרון: $tijd). אין כרגע תחזית חדשה יותר, ולכן המחירים עשויים להיות שונים.";
  @override
  String backupLogBestand(String bestand) =>
      "חסרות רשומות ישנות יותר? אז יש לבחור את „$bestand”. הקובץ הזה מלפני שהיומן נפגם.";
  @override
  String get logBeschadigd =>
      "חלק מהיומן שלך נפגם ולא היה אפשר לקרוא אותו. לכן ייתכן שחסרות כאן רשומות ישנות יותר. מעכשיו האפליקציה ממשיכה לספור כרגיל.";
  @override
  String get opbrengstTitelDag =>
      "להזין את הייצור של הפאנלים";
  @override
  String get opbrengstVraagDag =>
      "כמה קוט״ש מראה אפליקציית הממיר ליום הזה?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "באותו יום האפליקציה ציפתה ל-${_ltr(verwacht)}. זה הבדל גדול. המספר והיום נכונים? אם כן, יש להקיש שוב על „$knop”.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "האפליקציה מצפה עכשיו ל-${_ltr(percent(pct))} פחות. זה נובע מהתשובות שלך על „$vraag”."
      : "האפליקציה מצפה עכשיו ל-${_ltr(percent(pct))} יותר. זה נובע מהתשובות שלך על „$vraag”.";
  @override
  String get tipLijnLijst =>
      "ביום חם ושטוף שמש כדאי לתלות את הכביסה בחוץ במקום להשתמש במייבש.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "בשעות שנמדדו האפליקציה ציפתה ל-${_ltr(kwh)} של שמש.";
  @override
  String csvBereik(int dagen) =>
      "הקובץ כולל את ההפעלות שלך מ-$dagen הימים האחרונים.";
  @override
  String bespaardBekend(String bedrag) =>
      "חיסכון בהפעלות שהמחיר שלהן ידוע: ${_ltr(bedrag)}.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'שעות קבועות בלי חשמל';
  @override
  String get stroomuitvalHint =>
      'החשמל מנותק לפי לוח זמנים? אפשר להזין את השעות.';
  @override
  String get stroomuitvalUitleg =>
      'החשמל בבית מנותק לפי לוח זמנים? אפשר להזין כאן את השעות האלה. האפליקציה לא מתכננת בהן כלום, וגם לא ברבע השעה שלפניהן ואחריהן. לוח הזמנים משתנה? צריך לעדכן אותו כאן, כי האפליקציה לא מושכת אותו בעצמה.';
  @override
  String get stroomuitvalDagen =>
      'באילו ימים?';
  @override
  String get stroomuitvalNacht =>
      'זה נמשך אחרי חצות? יש לבחור את היום שבו זה מתחיל.';
  @override
  String get stroomuitvalGeenDag =>
      'יש לבחור לפחות יום אחד.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: החשמל נופל לפני ההתחלה. הגדרת הטיימר עלולה להימחק. עדיף לכוון אותו רק אחרי $tijd.';
  @override
  String uitvalZon(String uren) =>
      'לפי לוח הזמנים אין חשמל בשעות השמש ($uren). לכן האפליקציה לא מתכננת אז כלום.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'אין היום זמן מתאים ל: $namen. האפליקציה לא מתכננת כלום בשעות בלי חשמל ($uren).'
          : 'אין מחר זמן מתאים ל: $namen. האפליקציה לא מתכננת כלום בשעות בלי חשמל ($uren).';
  @override
  String uitvalUren(String uren) =>
      'אין חשמל לפי לוח הזמנים: $uren.';
}
