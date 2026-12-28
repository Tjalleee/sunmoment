import '../core/day_plan.dart';
import '../core/nudge_budget.dart';
import '../core/explanation.dart';
import '../core/shift_share.dart' show kSchuifKwh;
import '../data/countries.dart';
import '../feedback/feedback_kind.dart';
import '../feedback/morning_why.dart' show DayNote;
import '../core/place_clock.dart' show clockTexts, ltrIsolate;
import 'plural.dart';
import 'strings.dart';

/// Left-to-right isolate (LRI … PDI) around a run with digits: a time
/// window ("11:00–15:00"), an amount ("10–70 €"), a value with a Latin
/// unit ("±3.4 kWh"). Without it the bidi algorithm reverses the en dash
/// range and moves the unit to the wrong side inside an Arabic sentence.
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

/// Arabic plural by the CLDR rules (plural.dart), all six forms: [zero]
/// 0; [one] 1 and [two] 2 as whole phrases ("يوم واحد", "يومان"); [few]
/// 3–10, 103–110 … take the plural ("5 أيام"); [many] 11–99, 111–199 …
/// the singular accusative ("21 يومًا"); [other] 100–102, 200 … the
/// singular ("100 يوم").
String _plural(int n,
        {required String zero,
        required String one,
        required String two,
        required String few,
        required String many,
        required String other}) =>
    plural(AppLanguage.ar, n,
        zero: zero, one: one, two: two, few: few, many: many, other: other);

/// [gen]: after a preposition ("في يومين"), the dual in -ين.
String _ayyam(int n, {bool gen = false}) => _plural(n,
    zero: '$n يوم',
    one: 'يوم واحد',
    two: gen ? 'يومين' : 'يومان',
    few: '$n أيام',
    many: '$n يومًا',
    other: '$n يوم');
String _alwah(int n) => _plural(n,
    zero: '$n لوح',
    one: 'لوح واحد',
    two: 'لوحان',
    few: '$n ألواح',
    many: '$n لوحًا',
    other: '$n لوح');
String _hawatif(int n) => _plural(n,
    zero: '$n هاتف آخر',
    one: 'هاتف واحد آخر',
    two: 'هاتفين آخرين',
    few: '$n هواتف أخرى',
    many: '$n هاتفًا آخر',
    other: '$n هاتف آخر');
String _marrat(int n) => _plural(n,
    zero: '$n مرة',
    one: 'مرة واحدة',
    two: 'مرتين',
    few: '$n مرات',
    many: '$n مرة',
    other: '$n مرة');
String _saat(int n) => _plural(n,
    zero: '$n ساعة',
    one: 'ساعة واحدة',
    two: 'ساعتين',
    few: '$n ساعات',
    many: '$n ساعة',
    other: '$n ساعة');

/// العربية: Modern Standard Arabic as in mainstream app UIs, addressing
/// the user in the masculine singular (the usual default), with "تم …"
/// for what is done. Western digits, the Arabic comma "،" and question
/// mark "؟", and "←" in paths (the reading direction).
class StringsAr extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      "لا توجد شمس إلا في الساعات التي لا يخطط فيها التطبيق لأي شيء (${_ltr('$van–$tot')}).";
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'على الأرجح لن يصبح الجو أكثر إشراقًا بوضوح ${isToday ? 'في الأيام القادمة' : 'بعد الغد'}.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "سخان الماء: دعه يسخّن في ساعاتك الرخيصة ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "سخان الماء: دعه يسخّن في أرخص الساعات ($window).";
  @override
  String get boilerZonderPanelen =>
      "سخان الماء: دعه يسخّن في أرخص الساعات.";
  @override
  String get boilerVoetZonderPanelen =>
      "لا تضبط سخان الماء على أقل من \u206660\u00A0°C\u2069.";
  @override
  String vMeldingVervallen(String tijd) =>
      "تغيّر وقت البدء: أُلغي الإشعار المحدد الساعة $tijd.";
  @override
  String get pHerinneringMislukt =>
      "تعذّر ضبط التذكير. حاول مرة أخرى.";
  @override
  String get pHeroAllesGeregeld =>
      "كل شيء جاهز لليوم.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "ذكّرني غدًا الساعة $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "سيصلك إشعار غدًا الساعة $tijd.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: الموعد أبعد مما يصل إليه المؤقت. اضبطه غدًا ابتداءً من $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "وقت الانتهاء هذا مضى اليوم بالفعل. اختر وقتًا لاحقًا.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "مع $scheme تساوي الكهرباء التي تصدّرها تقريبًا قيمة الكهرباء التي تستخدمها بنفسك. التوقيت يهمّ حينها للشمس أساسًا، لا لمالك. تبقى أوقات الشمس كما هي.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "مع $scheme تحصل مقابل الكهرباء التي تصدّرها على سعر ثابت أعلى من سعر كهرباء الشبكة. استخدامها بنفسك لا يوفّر حينها مالًا، إلى أن ينتهي هذا النظام.";
  @override
  String get terugleverenLevertNiets =>
      "هنا لا تحصل على شيء مقابل الكهرباء التي تصدّرها. كل كيلوواط ساعة تستخدمه بنفسك يوفّر السعر الكامل.";
  @override
  String get terugleverenMinder =>
      "هنا تحصل مقابل الكهرباء التي تصدّرها على أقل مما تكلّفه كهرباء الشبكة. لذلك استخدامها بنفسك مُجدٍ.";
  @override
  String get terugkoopEigen =>
      "هنا يرد مقابل الكهرباء التي تضخها إلى الشبكة في عقدك الخاص مع المورّد. أدخله مع أسعارك ($instellingen ← $stroomEnPrijs)، وسيُظهر التطبيق قيمة استخدام كهربائك بنفسك.";
  @override
  String get regelPiekNetbedrijf =>
      "جزء من رسوم الشبكة يعتمد على كمية الكهرباء التي تستخدمها في الوقت نفسه. شركة الشبكة تقرّر كيف تُقاس. تشغيل أجهزة كبيرة كثيرة معًا يرفعه عادةً.";
  @override
  String get regelPiekBlokken =>
      "جزء من رسوم الشبكة يعتمد على القدرة المتفق عليها لكل فترة زمنية. وهي متوسط أعلى خمسة أرباع ساعة لديك في كل فترة، تُقاس من أكتوبر إلى سبتمبر. وإذا تجاوزتها تدفع مبلغًا إضافيًا عن الزيادة. تشغيل أجهزة كبيرة كثيرة معًا يرفعه. يمكنك أن تطلب من مشغّل الشبكة تغيير القدرة المتفق عليها.";
  @override
  String get piekNotitieAlgemeen =>
      "واحدًا تلو الآخر، لا معًا: هكذا يبقى أعلى استهلاك لك منخفضًا، ومعه جزء من رسوم الشبكة.";
  const StringsAr();

  static const _ayyamAsbu = [
    'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'
  ];
  static const _shuhur = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس',
    'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
  ];

  @override
  String get listSeparator => '، ';

  @override
  String wp(int watts) => _ltr('$watts Wp');
  String _kwh(String v) => approxKwh(v);

  @override
  String get zonnig => 'يوم مشمس';
  @override
  String get wisselend => 'مشمس جزئيًا';
  @override
  String get weinigZon => 'شمس قليلة';

  @override
  String get vandaag => 'اليوم';
  @override
  String get morgen => 'غدًا';
  @override
  String get besteMoment => 'الشمس على ألواحك';

  @override
  String get deelKnop => 'شارك مع أهل البيت';
  @override
  String get deelOnderwerp => 'خطة الشمس من SunMoment';
  @override
  String get deelVoet => 'تقدير مبني على توقعات الطقس، عبر SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${sunny ? 'مشمس' : 'مشمس جزئيًا'} ${isToday ? 'اليوم' : 'غدًا'}، '
      'أفضل وقت ${_ltr(window)}.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: التشغيل الآن، الانتهاء نحو $klaar.'
      : '$naam: البدء $start، الانتهاء نحو $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      'لا يوجد وقت مناسب للأجهزة الكبيرة ${isToday ? 'اليوم' : 'غدًا'}.';
  @override
  String get geenVerwachting =>
      'لا توجد توقعات لهذا اليوم بعد. تحقق لاحقًا.';
  @override
  String get bewaarDeWas => 'إن لم يحتمل الأمر الانتظار، فستأتي الكهرباء في الغالب من الشبكة. اختر برنامج إيكو إن أمكن: فهو يستهلك كهرباء أقل.';

  @override
  String weekdagKort(int weekday) => const [
        'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت', 'أحد'
      ][weekday - 1];
  @override
  String weekdagLang(int weekday) => _ayyamAsbu[weekday - 1];
  @override
  String get komendeDagen => 'الأيام القادمة';
  @override
  String get besteLabel => 'الأفضل';
  @override
  String get weekOnzeker => 'كلما ابتعد اليوم، قلّ اليقين.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'أجّل الغسيل إلى ${isTomorrow ? 'الغد' : 'يوم ${weekdagLang(weekday)}'}: '
      'شمس أكثر حينها، نحو ${_ltr(venster)} '
      '(${onzeker ? 'غير مؤكد بعد' : 'تقدير'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'على الأرجح لن يصبح الجو أكثر إشراقًا بوضوح '
      '${isToday ? 'في الأيام القادمة' : 'بعد الغد'}. إن لم يحتمل الغسيل '
      'الانتظار، فأفضل فرصة لك ${isToday ? 'اليوم' : 'غدًا'} نحو '
      '${_ltr(venster)} (جزئيًا من طاقتك الشمسية).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'أجّل الغسيل إلى يوم ${weekdagLang(weekday)}${onzeker ? ' (غير مؤكد بعد)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'أفضل فرصة: ${_ltr(venster)}';
  @override
  String get kanaalWeek => 'أفضل يوم للغسيل (الشتاء)';
  @override
  String get kanaalWeekUitleg =>
      'مساء الأحد: أفضل يوم للغسيل في الأسبوع، في النصف المظلم من السنة';
  @override
  String weekTitel(int weekday) =>
      'أفضل يوم للغسيل: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'أكبر قدر من الشمس نحو ${_ltr(venster)}. غير مؤكد بعد: افتح التطبيق صباح ذلك اليوم.';
  @override
  String get weerdata =>
      'بيانات الطقس: \u2066Deutscher Wetterdienst (DWD)\u2069، نموذج ICON العالمي، بترخيص CC BY 4.0، يحوّلها SunMoment إلى ملفات طقس خاصة به (\u2066Bunny.net\u2069). على Android أحيانًا كاحتياط عبر Bright Sky. ولبعض الأماكن أيضًا \u2066DMI (HARMONIE DINI)\u2069 و\u2066ECMWF (IFS open data)\u2069، بترخيص CC BY 4.0، وفي الولايات المتحدة \u2066NOAA (HRRR)\u2069. يحوّلها SunMoment إلى طاقة شمسية. السنة الشمسية النموذجية لكل مكان: PVGIS، © الاتحاد الأوروبي.';
  @override
  String get opnieuw => 'حاول مرة أخرى';
  @override
  String get brandveilig =>
      'من أجل السلامة، يُفضَّل ألا تشغّل الأجهزة وأنت نائم أو خارج البيت. لا تستخدم المؤقت إلا إذا كان ذلك آمنًا لجهازك. تأكد من وجود كاشف دخان يعمل.';
  @override
  String get teZonnig => 'متفائلة أكثر من اللازم';
  @override
  String get klopte => 'صحيحة تقريبًا';
  @override
  String get teSomber => 'متشائمة أكثر من اللازم';
  @override
  String get bedanktKalibratie => 'شكرًا. ستتكيف التوقعات.';
  @override
  String get batterijNotitie =>
      'مع بطارية منزلية يقلّ أثر التوقيت: بطاريتك تخزّن الفائض أصلًا.';
  @override
  String get stekkerbatterijNotitie =>
      'مع بطارية المقبس يظل التوقيت مفيدًا: أثناء التسخين تسحب الغسالة وغسالة الصحون أكثر بكثير مما تعطيه البطارية.';
  @override
  String get capaciteitNotitie =>
      'واحدًا تلو الآخر، لا معًا: هكذا تبقى ذروة استهلاكك (تعرفة القدرة في فلاندرز) منخفضة.';
  @override
  String get piekNotitie =>
      'واحدًا تلو الآخر، لا معًا: هكذا تبقى أعلى ذروة لك في الشهر منخفضة.';
  @override
  String verouderdeData(String tijd) =>
      'لا يوجد اتصال — هذه التوقعات من $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'لا توجد توقعات جديدة بعد — هذه التوقعات من $tijd.';
  @override
  String get taalEnWeergave => 'اللغة والمظهر';
  @override
  String teVeelVoorEenRichting(int max) =>
      'الحد الأقصى للاتجاه الواحد: ${panelenAantal(max)}. أزل ألواحًا من أجزاء السطح أولًا.';
  @override
  String get taalMeertalig => 'اللغة / Language';
  @override
  String get waarPanelen => 'أين ألواحك؟';
  @override
  String get panelenOpDak => 'على السطح';
  @override
  String get panelenDakStekker => 'السطح + ألواح المقبس';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof على السطح + $plug بالمقبس، $richting';
  @override
  String get dakEnkel => 'السطح';
  @override
  String get stekkerDeel => 'ألواح المقبس';
  @override
  String deel(int n) => 'الجزء $n';
  @override
  String get geenAutoBoiler => 'لا سيارة ولا سخان ماء';
  @override
  String get omvormerVraag => 'قدرة العاكس (الإنفرتر)';
  @override
  String get omvormerUitleg => 'كم واط يُسمح لمجموعتك أن تعطي؟ '
      'تجد ذلك على العاكس أو في دليل الاستخدام.';
  @override
  String get grpApp => 'التطبيق';
  @override
  String panelenAantal(int n) => _alwah(n);
  @override
  String get timerBereikHint => 'انظر إلى أي رقم يصل، مثلًا 24 س.';
  @override
  String get checkGeplandUit =>
      'لا يوجد إشعار صباحي مجدول: إنه متوقف. فعّله من '
      '$instellingen ← $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'لا يوجد إشعار صباحي مجدول: هاتفك في منطقة زمنية غير منطقة ألواحك.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'آخر تحديث تلقائي: $tijd، وقد مضى على ذلك وقت طويل جدًا: '
      'نظام Android يمنع التطبيق من العمل في الخلفية.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: تم ضبط المؤقت';
  @override
  String get alleenStekker => 'ألواح المقبس فقط';
  @override
  String get stekkerStand => 'كيف ثُبّتت؟';
  @override
  String get dakRechtop => 'عمودية (${_ltr('90°')})';
  @override
  String heroStraks(String naam, String tijd) =>
      'لاحقًا: $naam الساعة $tijd';
  @override
  String get heroAllesAan => 'تم تشغيل الكل. الباقي يجري تلقائيًا.';
  @override
  String get statusStraks => 'لاحقًا';
  @override
  String get statusVoorbij => 'فات الموعد';
  @override
  String boilerKlok(String from, String to) =>
      'سخان الماء: اضبط مؤقته على ${_ltr('$from⁠–⁠$to')}. هذا الوقت يناسب الأسابيع القادمة.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'سخان الماء: اضبط مؤقته الآن على ${_ltr('$from⁠–⁠$to')}.'
      '${clockChanged ? ' تغيّر التوقيت بمقدار ساعة.' : ''}';
  @override
  String get boilerKlokIngesteld => 'تم';
  @override
  String get boilerKlokSeizoen =>
      'سخان الماء: الشمس قليلة جدًا في هذه الأسابيع. دعه يسخّن ليلًا.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'شمس كافية اليوم.' : 'شمس كافية غدًا.';
  @override
  String boilerKlokDeels({required bool today}) =>
      'بعض الشمس للسخان ${today ? 'اليوم' : 'غدًا'}: الباقي من الشبكة.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      'يبقى قليل من الشمس للسخان ${today ? 'اليوم' : 'غدًا'}: يستخدم كهرباء الشبكة.';
  @override
  String stapVan(int n, int total) => 'الخطوة $n من $total';
  @override
  String besparingKop(String amount) => 'نحو $amount في السنة';
  @override
  String get besparingModelKort =>
      'من 2027، إذا عملت الغسالة وغسالة الصحون والمجفف على طاقتك '
      'الشمسية (أسرة متوسطة).';
  @override
  String get besparingModelExtra =>
      'مع سخان ماء كهربائي أو سيارة كهربائية قد يصل إلى '
      '${_ltr('40⁠–⁠370 €')} في السنة.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'يمكن للغسالة وغسالة الصحون والمجفف معًا نقل نحو '
      '${_ltr('$kwh kWh')} في السنة إلى الساعات المشمسة. '
      'وكل kWh تستخدمه بنفسك يساوي نحو $gap أكثر من الذي تصدّره.';
  @override
  String get besparingAlgemeenExtra =>
      'مع سخان ماء كهربائي أو سيارة كهربائية قد يكون أكثر بكثير.';
  @override
  String get wattPerPaneelKort => 'واط لكل لوح (في عرض السعر، مثلًا 430)';
  @override
  String get codeGekopieerd => 'تم نسخ الرمز.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "الأداة جزء من النسخة الكاملة.";
  @override
  String get beurtenVolledig =>
      "عدّ مرات التشغيل جزء من النسخة الكاملة.";
  @override
  String get autoBoilerVolledig =>
      "السيارة وسخان الماء جزء من النسخة الكاملة.";
  @override
  String proefEinde(String dag, String tijd) =>
      "نهاية الفترة التجريبية: $dag، \u2066$tijd\u2069";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. بعد ذلك تتوقف الإشعارات.";
  @override
  String get meldingenVolledig => 'الإشعارات جزء من النسخة الكاملة.';
  @override
  String panelenNaar(bool north) => north
      ? 'الألواح الآن متجهة إلى الشمال، كما هو معتاد في هذا المكان.'
      : 'الألواح الآن متجهة إلى الجنوب، كما هو معتاد في هذا المكان.';
  @override
  String avondmeldingAan(String hhmm) => 'الإشعار المسائي مفعّل الآن ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'أمس الساعة $tijd';

  @override
  String get wasmachine => 'غسالة الملابس';
  @override
  String get vaatwasser => 'غسالة الصحون';
  @override
  String get wasdroger => 'مجفف الملابس';

  @override
  String eindtijd(String tijd) => 'اضبط وقت الانتهاء على $tijd';
  @override
  String startOm(String tijd) => 'التشغيل الساعة $tijd';
  @override
  String get momentVoorbij =>
      'فات أوان التشغيل الكامل بالشمس.';
  @override
  String get zetNuAan => 'شغّل الآن';
  @override
  String get geenApparaten => 'اختر في $instellingen ← $grpApparaten الأجهزة التي تريد تخطيطها.';
  @override
  String get drogerNaThuiskomst =>
      'لا نخطط للمجفف إلا عند وجود أحد في البيت، وحسب إعداداتك لا يكون أحد في البيت خلال أكثر أوقات النهار شمسًا.';
  @override
  String get alleenAlsThuis =>
      'لا نخطط لهذه الأجهزة إلا عند وجود أحد في البيت، وحسب إعداداتك لا يكون أحد في البيت خلال أكثر أوقات النهار شمسًا.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'الموعد ما زال أبعد مما يصل إليه مؤقتك. اضبطه غدًا ابتداءً من $tijd.'
      : 'الموعد ما زال أبعد مما يصل إليه مؤقتك. اضبطه ابتداءً من $tijd.';
  @override
  String get timerMorgenochtend =>
      'الموعد ما زال أبعد مما يصل إليه مؤقتك. اضبطه صباح الغد.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return _saat(h);
    // R11B (review 11, #18): a half hour in words, not "2.5 ساعة".
    if (h == 0) return 'نصف ساعة';
    if (h == 1) return 'ساعة ونصف';
    return '${_saat(h)}\u00A0ونصف';
  }

  @override
  String urenKort(int h) => '$h\u00A0س';
  @override
  String decimal(double v, {int digits = 1}) => fixedDigits(v, digits);

  @override
  String get welkomTitel => 'أفضل وقت لتشغيل أجهزتك';
  @override
  String get welkomUitleg =>
      "يخبرك التطبيق صباحًا بعدد الساعات التي تضبط عليها المؤقت. إن كانت لديك ألواح شمسية، يعمل جهازك في اليوم المشمس بشمسك أنت، أي بكهرباء ألواحك. وإن كانت لديك ساعات رخيصة، يدلّك التطبيق عليها.";
  @override
  String get welkomAutoBoiler => "وينطبق ذلك أيضًا على سيارتك الكهربائية وسخان الماء.";
  @override
  String get besparingModel =>
      'من 2027، توفّر الأسرة المتوسطة التي لديها ألواح شمسية ما يُقدَّر بنحو '
      '${_ltr('10⁠–⁠70 €')} في السنة بتشغيل غسالة الملابس '
      'وغسالة الصحون والمجفف على طاقتها الشمسية. ومع سخان ماء كهربائي أو '
      'سيارة كهربائية قد يصل إلى ${_ltr('40⁠–⁠370 €')} في السنة.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'يمكن للغسالة وغسالة الصحون والمجفف معًا نقل نحو '
      '${_ltr('50⁠–⁠220 kWh')} في السنة إلى الساعات المشمسة. '
      'الكيلوواط ساعة الذي تستخدمه بنفسك يساوي نحو $gap أكثر من الذي تصدّره. '
      'هذا نحو $perYear في السنة. ومع سخان ماء كهربائي أو سيارة كهربائية قد '
      'يكون أكثر بكثير.';
  @override
  String money(Currency cur, String amount) => _ltr(switch (cur) {
    Currency.eur => '$amount €',
    Currency.chf => '$amount CHF',
    Currency.gbp => '$amount £',
    Currency.dkk => '$amount DKK',
  });
  @override
  String moneyIso(String iso, String amount) {
    amount = _thousands(amount);
    for (final c in Currency.values) {
      if (c.name.toUpperCase() == iso) return money(c, amount);
    }
    return _ltr('$amount $iso');
  }

  @override
  String get besparingZonderBedrag =>
      'يمكن للغسالة وغسالة الصحون والمجفف معًا نقل نحو '
      '${_ltr('50⁠–⁠220 kWh')} في السنة إلى الساعات المشمسة. '
      'ما يوفّره ذلك يعتمد على الفرق بين سعر الكهرباء لديك وما تحصل عليه مقابل '
      'الكهرباء المصدَّرة.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'مع $scheme تُقاص الكهرباء التي تصدّرها مقابل ما تأخذه من الشبكة. '
      'التشغيل بالشمس يوفّر حينها القليل في فاتورتك، إلى أن ينتهي هذا النظام.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'هل ما زلت على النظام القديم ($scheme)؟';
  @override
  String get oudeRegelingUitleg => "إنه مغلق أمام الأنظمة الجديدة. فعّل هذا إذا كان نظامك لا يزال مشمولًا به: عندها يحسب التطبيق على أساسه.";
  @override
  String get oudeRegelingAlleenGeld =>
      'مفعّل: لا يقدّم التطبيق نصائح مالية بعد الآن، لأن الوقت لا يغيّر فاتورتك كثيرًا مع هذا النظام. تبقى ساعات الشمس.';
  @override
  String get land => 'البلد';
  @override
  String get plaats => 'المدينة';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'هولندا',
    Country.be => 'بلجيكا',
    Country.de => 'ألمانيا',
    Country.at => 'النمسا',
    Country.ch => 'سويسرا',
    Country.li => 'ليختنشتاين',
    Country.lu => 'لوكسمبورغ',
    Country.gb => 'المملكة المتحدة',
    Country.fr => 'فرنسا',
    Country.dk => 'الدنمارك',
    Country.world => 'بلد آخر',
  };

  @override
  String get stap1Titel => 'أين ألواحك؟';
  @override
  String get stap1Uitleg => "للطقس ولأسعار الكهرباء في منطقتك. بلا عنوان وبلا GPS: مدينة قريبة تكفي.";
  @override
  String get weerdataKort =>
      'الطقس: \u2066DWD (CC BY 4.0)\u2069، يحوّله SunMoment إلى طاقة شمسية.';
  @override
  String get opbrengstLink => 'هل التقدير صحيح؟ أدخل إنتاج الأمس';
  @override
  String get ritmeVraag => 'كم مرة تريد إشعارًا؟';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'نحو مرتين في الأسبوع',
        NudgeRhythm.some => 'نحو 3 مرات في الأسبوع',
        NudgeRhythm.every => 'كل يوم مشمس',
      };
  @override
  String get ritmeUitleg =>
      'يختار التطبيق أكثر الأيام القادمة شمسًا. إشعار واحد يشمل كل أجهزتك.';
  @override
  String get meldingSub => 'في أكثر الأيام شمسًا.';
  @override
  String startRond(String tijd) => 'البدء نحو $tijd';
  @override
  String get thuiskomVraag => 'متى يعود أحد إلى البيت عادةً؟';
  @override
  String get thuiskomWisselt => 'يختلف';
  @override
  String get thuiskomAnderUur => 'وقت آخر…';
  @override
  String get thuiskomUitleg =>
      'هكذا ينتهي الغسيل عند عودتك، وما زالت الشمس مشرقة. لا يعمل المجفف إلا عند وجود أحد في البيت.';
  @override
  String proefNog(int days) => 'الفترة التجريبية: يتبقى ${_ayyam(days)}';
  @override
  String proefEindigtOm(String tijd) =>
      "الفترة التجريبية: تنتهي اليوم الساعة \u2066$tijd\u2069";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "الفترة التجريبية: تنتهي غدًا الساعة \u2066$tijd\u2069";
  @override
  String get proefVoorbijTitel => 'انتهت فترتك التجريبية';
  @override
  String koopKnop(String? price) => price == null ? 'شراء' : 'شراء مقابل $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "اشتريت من قبل؟ استعِد مشترياتك.";
  @override
  String get gekocht => 'تم الشراء. شكرًا على دعمك.';
  @override
  String get koopMislukt => 'لم تتم عملية الشراء. حاول مرة أخرى لاحقًا.';
  @override
  String get koopWacht => 'ما زالت دفعتك قيد المعالجة. قد يستغرق ذلك بعض الوقت.';
  @override
  String get winkelWeg =>
      'لا يمكن الوصول إلى Play Store الآن. افتح Play Store وتأكد أنك سجّلت الدخول، ثم حاول مرة أخرى.';
  @override
  String get geenAankoop => "لم يُعثر على أي عملية شراء في حساب Google هذا. هل اشتريت بحساب آخر؟ اختر ذلك الحساب في Play Store واضغط مرة أخرى.";
  @override
  String get huisTitel => 'أهل البيت';
  @override
  String get huisUitleg =>
      'اربط الهواتف في بيتك. عندها تحسب بطاقة الأسبوع تشغيلات الجميع بالشمس، وترى ما شغّله غيرك. كل شيء مشفّر؛ لا يمكننا قراءته.';
  @override
  String get huisStart => 'اعرض رمزي';
  @override
  String get huisCodeUitleg =>
      'أرسل هذا الرمز إلى الهاتف الآخر وأدخله هناك من الإعدادات، ثم التطبيق، ثم أهل البيت، ثم لديّ رمز. لا تشاركه مع أي أحد آخر: كل من لديه الرمز يرى مكانك وإعداداتك، ويمكنه تغيير ما تشاركونه.';
  @override
  String get huisCodeDelen => 'مشاركة الرمز';
  @override
  String get huisHebCode => 'لديّ رمز';
  @override
  String get huisCodeVeld => 'الرمز من أهل بيتك';
  @override
  String get huisCodeFout =>
      'هذا الرمز غير صحيح. اضغط على «$huisScan» ووجّه الكاميرا إلى رمز QR على الهاتف الآخر، أو انسخ الرمز كاملًا واضغط على «$huisPlakken».';
  @override
  String get huisCodeEigen =>
      'هذا رمز هذا الهاتف نفسه. أدخل رمز الهاتف الآخر.';
  @override
  String get huisKoppelenMislukt =>
      'لم ينجح الربط. تحقق من الاتصال بالإنترنت وحاول مرة أخرى.';
  @override
  String get huisGeenCodeOpKlembord =>
      'لا يوجد رمز من أهل البيت في الحافظة. انسخ الرمز كاملًا ثم الصقه مرة أخرى.';
  @override
  String get huisBezigBijwerken =>
      'جارٍ التحديث…';
  @override
  String get huisPlakken => 'لصق';
  @override
  String get huisKoppelen => 'ربط';
  @override
  String get huisWelGekoppeld => 'تم الربط.';
  @override
  String get huisOntkoppelen => 'إلغاء الربط';
  @override
  String get huisOntkoppelenVraag =>
      'إلغاء الربط؟ لن ترى الهواتف الأخرى تشغيلاتك بعد الآن. ما وصل من قبل يبقى.';
  @override
  String get huisNietGekoppeld => 'غير مرتبط';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: رمز الربط';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'غير مرتبط بعد. شارك الرمز مع الهاتف الآخر.'
      : 'مرتبط مع ${_hawatif(others)}';
  @override
  String huisLaatst(String when) => 'آخر تحديث: $when';
  @override
  String huisBericht(String code) =>
      'اربط SunMoment لديك بتطبيقي: الإعدادات، ثم التطبيق، ثم أهل البيت، ثم لديّ رمز. لا تشارك هذا الرمز مع أي أحد آخر.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      'معًا: ${_marrat(runs)} على الطاقة الشمسية هذا الأسبوع';
  @override
  String get widgetProefVoorbij => 'انتهت الفترة التجريبية · افتح SunMoment';
  @override
  String get volledigTitel => 'SunMoment النسخة الكاملة';
  @override
  String get eenmalig => 'دفعة واحدة، بلا اشتراك.';
  @override
  String get geenPlaatsGevonden =>
      'لم يُعثر على مدينة. جرّب مدينة أكبر قريبة.';
  @override
  String get schattingBewolking =>
      'مصدر الطقس لدينا لا يقيس ضوء الشمس هنا. نقدّر الشمس من الغطاء السحابي، لذا فهذا أقل دقة.';
  @override
  String get aantalPanelen => 'عدد الألواح';
  @override
  String get richting => 'إلى أين تتجه الألواح؟';
  @override
  List<String> get compass =>
      const ['ش', 'ش ق', 'ق', 'ج ق', 'ج', 'ج غ', 'غ', 'ش غ'];
  @override
  List<String> get compassLong => const [
    'شمال',
    'شمال شرق',
    'شرق',
    'جنوب شرق',
    'جنوب',
    'جنوب غرب',
    'غرب',
    'شمال غرب',
  ];
  @override
  String get tweedeKant => 'إلى أين يتجه الجانب الثاني؟';
  @override
  String get meerDakvlakken => 'ألواح متجهة إلى أكثر من اتجاه';
  @override
  String get meerDakvlakkenUitleg =>
      'مثلًا شرق وغرب، أو سطح مستوٍ وآخر مائل.';
  @override
  String dakvlak(int n) => 'جزء السطح $n';
  @override
  String get dakvlakToevoegen => 'إضافة جزء';
  @override
  String get dakvlakWeghalen => 'إزالة الجزء';
  @override
  String get weergave => 'المظهر';
  @override
  String get themaSysteem => 'مثل هاتفك';
  @override
  String get themaLicht => 'فاتح';
  @override
  String get themaDonker => 'داكن';
  @override
  String get verdelingVraag => 'كم لوحًا على كل جانب؟';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: ${_alwah(n1)} · $kant2: ${_alwah(n2)}';
  @override
  String get soortDak => 'نوع السطح';
  @override
  String get dakSchuin => 'مائل (${approx(_ltr('35°'))})';
  @override
  String get dakPlat => 'مستوٍ (${approx(_ltr('12°'))})';
  @override
  String get dakSteil => 'شديد الميل (${approx(_ltr('45°'))})';
  @override
  String get jaarOpbrengst =>
      'إذا أدخلته، يحسب التطبيق بدقة أكبر لألواحك. كم كيلوواط ساعة أنتجت في العام الماضي؟ تجده في تطبيق العاكس.';
  @override
  String get jaarOpbrengstKort => 'إنتاج العام الماضي (اختياري)';
  @override
  String get jaarOpbrengstFout => 'أدخل رقمًا بلا كسور، مثلًا 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'هذا رقم غير معتاد لهذه الألواح. تحقّق من عدد الأصفار.';
  @override
  String get batterijVraag => 'هل لديك بطارية لطاقتك الشمسية؟';
  @override
  String get batterijNee => 'لا';
  @override
  String get batterijThuis => 'بطارية منزلية';
  @override
  String get batterijStekker => 'بطارية المقبس';
  @override
  String get batterijStekkerUitleg => 'لديك الاثنتان؟ اخترهما معًا.';
  @override
  String get stap3Titel => 'أي الأجهزة تعمل على الطاقة الشمسية؟';
  @override
  String get timerVraag => 'ما نوع المؤقت في غسالة الملابس لديك؟';
  @override
  String get timerVraagVaatwasser => 'ما نوع المؤقت في غسالة الصحون لديك؟';
  @override
  String get zelfdeTimerVaatwasser => 'غسالة الصحون لها مؤقت الغسالة نفسه';
  @override
  String get timerVraagDroger => 'ما نوع المؤقت في المجفف لديك؟';
  @override
  String get zelfdeTimerDroger => 'المجفف له مؤقت الغسالة نفسه';
  @override
  String get eigenApparaatToevoegen => 'أضف جهازك الخاص';
  @override
  String get eigenApparaatAanpassen => 'جهازك الخاص';
  @override
  String get eigenVoorbeelden => 'اختيار سريع:';
  @override
  String get eigenNaam => 'الاسم';
  @override
  String get eigenNaamHint => 'مثلًا آلة الخبز';
  @override
  String get eigenVermogen => 'كم واط؟ انظر إلى الملصق على الجهاز.';
  @override
  String get eigenDuur => 'كم من الوقت يعمل؟';
  @override
  String get eigenPiekDuur => 'كم يستمر الجزء الأكثر استهلاكًا؟';
  @override
  String get eigenPiekVraag => 'متى يستهلك أكبر قدر من الكهرباء؟';
  @override
  String get eigenPiekGelijk => 'تقريبًا بالقدر نفسه طوال الوقت';
  @override
  String get eigenPiekBegin => 'في البداية غالبًا (التسخين)';
  @override
  String get eigenTimerVraag => 'ما نوع المؤقت فيه؟';
  @override
  String get eigenWegVraag => 'هل يمكن أن يعمل ولا أحد في البيت؟';
  @override
  String get eigenNietVoor =>
      'ليس للمدفأة أو الموقد أو المقلاة العميقة أو المكواة: يجب ألا تعمل دون وجود أحد.';
  @override
  String get weghalen => 'إزالة';
  @override
  String get wijzigingenBewaren => 'هل تريد الاحتفاظ بالتغييرات؟';
  @override
  String get weggooien => 'تجاهل';
  @override
  String get voorbeeldEbike => 'بطارية الدراجة';
  @override
  String get voorbeeldOntvochtiger => 'مزيل الرطوبة';
  @override
  String watt(int w) => '${w >= 1000 ? '${w ~/ 1000},${(w % 1000).toString().padLeft(3, '0')}' : w} واط';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h,
        zero: '\u2066$h\u2069 ساعة',
        one: 'ساعة واحدة',
        two: 'ساعتان',
        few: '\u2066$h\u2069 ساعات',
        many: '\u2066$h\u2069 ساعة',
        other: '\u2066$h\u2069 ساعة');
    final ms = _plural(m,
        zero: '\u2066$m\u2069 دقيقة',
        one: 'دقيقة واحدة',
        two: 'دقيقتان',
        few: '\u2066$m\u2069 دقائق',
        many: '\u2066$m\u2069 دقيقة',
        other: '\u2066$m\u2069 دقيقة');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs و$ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m د';
    return m == 0 ? '$h س' : '$h س $m د';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'الانتهاء بعد … س';
  @override
  String get timerStartOver => 'البدء بعد … س';
  @override
  String get timerEindtijd => clockTexts('وقت الانتهاء (مثلًا الانتهاء الساعة 14:00)');
  @override
  String get timerGeen => 'لا مؤقت';
  @override
  String get timerBereik => 'إلى أي مدى يمكن أن يصل مؤقتك؟';
  @override
  String get thuisVraag =>
      'هل يكون أحد في البيت عادةً خلال النهار لتشغيل الأجهزة؟';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'نعم: يختار التطبيق أكثر أوقات النهار شمسًا لكل جهاز. تشغّله بنفسك '
          'أو تستخدم المؤقت. ويمكن للمجفف أيضًا أن يعمل في النهار.'
      : 'لا: تحصل الغسالة وغسالة الصحون على ضبط للمؤقت، فتعملان بالشمس وأنت '
          'خارج البيت. ينتظر المجفف حتى تكون في البيت: الأكثر أمانًا أن تكون '
          'موجودًا أثناء عمله. ومع الإشعار المسائي تعرف من المساء السابق كيف '
          'تضبط المؤقت.';
  @override
  String get infoStekkerTitel => 'ما ألواح المقبس الشمسية؟';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'ألواح المقبس (ألواح الشرفة) هي بضعة ألواح توصلها بنفسك بمقبس في الجدار. '
      '${general ? 'عدد الواطات المسموح به يختلف من بلد إلى آخر.' : 'يُسمح لها معًا أن تعطي $watts واط على الأكثر.'}\n\n'
      'في «$omvormerVraag» اختر كم واط يُسمح لمجموعتك أن تعطي. '
      'لديك ألواح على السطح أيضًا؟ إذن ينطبق ذلك على ألواح المقبس فقط، '
      'لا على سطحك.';
  @override
  String get infoBatterijTitel => 'بطارية منزلية أم بطارية مقبس؟';
  @override
  String get infoBatterij =>
      'البطارية المنزلية: بطارية كبيرة (غالبًا من 5 إلى 15 كيلوواط ساعة) يركّبها '
      'فنّي. تخزّن الكثير من طاقتك الشمسية في النهار.\n\n'
      'بطارية المقبس: بطارية أصغر (غالبًا من 1 إلى 3 كيلوواط ساعة) توصلها بنفسك '
      'بمقبس في الجدار. تعطي عادةً 800 واط على الأكثر. عدد الواطات المسموح به يختلف من بلد إلى آخر.\n\n'
      'يمكن أن يكون لديك الاثنتان. اختر الاثنتين إذن.\n\n'
      'ماذا يعني هذا للتطبيق؟ مع بطارية منزلية يقلّ أثر التوقيت: البطارية '
      'تخزّن الفائض أصلًا. مع بطارية مقبس فقط يظل التوقيت مفيدًا: تسحب '
      'الغسالة نحو 2,000 واط أثناء التسخين، أي أكثر بكثير مما تعطيه البطارية.\n\n'
      'انقطاع الكهرباء؟ لا تُبقي البطارية منزلك مضاءً إلا إذا رُكّبت بوصلة احتياطية. اسأل المُركِّب.';
  @override
  String get infoThuisTitel => 'لماذا هذا السؤال؟';
  @override
  String get infoThuis =>
      'إجابتك تغيّر الخطة هكذا:\n\n'
      '• نعم: يختار التطبيق أكثر الأوقات شمسًا لكل جهاز. تشغّله بنفسك، أو '
      'تستخدم المؤقت.\n\n'
      '• لا: تحصل الغسالة وغسالة الصحون على ضبط للمؤقت، فتعملان بالشمس وأنت '
      'خارج البيت. لا يخطط التطبيق للمجفف إلا عندما تكون في البيت: الأكثر '
      'أمانًا أن تكون موجودًا. ومع الإشعار المسائي تعرف من المساء السابق كيف '
      'تضبط المؤقت.\n\n'
      '• في النهار تستخدم ثلاجتك والراوتر والأجهزة الأخرى كهرباء الشمس أيضًا. '
      'فيبقى أقل للغسالة. '
      'مع وجود أحد في البيت يكون هذا الاستهلاك أعلى: يحسب التطبيق نحو 400\u00A0واط، وإلا 250\u00A0واط. '
      'لذلك يخطط التطبيق عندها بحذر أكبر قليلًا.';
  @override
  String get auto2Vraag => "هل تشحن في البيت سيارة كهربائية ثانية أيضًا؟";
  @override
  String get auto2ThuisVraag => "متى تكون السيارة الثانية في البيت نهارًا؟";
  @override
  String get auto2Uitleg =>
      "تحصل السيارة الثانية على الشمس المتبقية أثناء شحن الأولى. الساعات الرخيصة والإشعار يبقيان للسيارة الأولى.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'السيارة الثانية: اضبط تيار الشحن على ${_ltr('$amps\u00A0A')}، من $from إلى $to. نحو ${_ltr('$kwh\u00A0kWh')} من سطحك.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "السيارة الثانية: هل ستكون في البيت رغم ذلك؟ فاشحنها من ${_ltr(from)} إلى ${_ltr(to)} على ${_ltr('$amps\u00A0A')}.";
  @override
  String auto2Niet({required bool today}) => today
      ? "السيارة الثانية: اليوم تبقى شمس قليلة جدًا بعد السيارة الأولى."
      : "السيارة الثانية: غدًا ستبقى شمس قليلة جدًا بعد السيارة الأولى.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'السيارة: اضبط الشاحن أو تطبيق السيارة على ${_ltr('$amps A')} (تيار الشحن)، من $from إلى $to. نحو ${_ltr('$kwh kWh')} من سطحك.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler
          ? 'السيارة وسخان الماء'
          : (car ? 'السيارة الكهربائية' : 'سخان الماء');
  @override
  String get autoNiet =>
      'السيارة: لم تبقَ شمس كافية اليوم. اشحنها متى ناسبك.';
  @override
  String get autoVoorbij =>
      'السيارة: انتهت شمس اليوم. اشحنها متى ناسبك.';
  @override
  String get boilerVoet =>
      "الماء الساخن لا يكفي في الشتاء؟ أضف فترة ثانية في الليل. لا تضبط سخان الماء على أقل من \u206660 °C\u2069.";
  @override
  String get autoVraag => 'هل تشحن سيارة كهربائية في البيت؟';
  @override
  String get autoGeen => 'لا';
  @override
  String get auto1Fase => "نعم، بطور واحد (1\u00A0طور)";
  @override
  String get auto3Fasen => "نعم، بثلاثة أطوار (3\u00A0أطوار)";
  @override
  String get ampVraag =>
      "بكم أمبير لكل طور تُشحن سيارتك؟ اختر الأقل بين السيارة والشاحن.";
  @override
  String get boilerVraag =>
      'هل لديك سخان ماء بمؤقت، أو مضخة حرارية لها خزان ماء ساخن؟';
  @override
  String get boilerGeen =>
      "لا، أو لا أعرف";
  @override
  String get boilerElektrisch => 'سخان ماء كهربائي';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'سخان ماء شمسي مع سخان كهربائي احتياطي';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "مضخة حرارية (ماء ساخن) ببرنامج توقيت خاص بها";
  @override
  String get ja => 'نعم';
  @override
  String get nee => 'لا';
  @override
  String get meldingKnop => 'أرسل لي إشعارًا في الأيام المشمسة';
  @override
  String get zonderMelding => 'اعرض خطتي';
  @override
  String get verder => 'التالي';
  @override
  String get terug => 'رجوع';
  @override
  String get klaar => 'تم';

  @override
  String get instellingen => 'الإعدادات';
  @override
  String get meldingen => 'الإشعارات';
  @override
  String get ochtendmelding => 'الإشعار الصباحي';
  @override
  String get tijdOchtendmelding => 'وقت الإشعار الصباحي';
  @override
  String get tijdAvondmelding => 'وقت الإشعار المسائي';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('اختر وقتًا من 16:00 فصاعدًا. يختفي الإشعار عند منتصف الليل، وتجد الخطة بعدها في التطبيق.');
  @override
  String get avondmelding => 'الإشعار المسائي: خطة الغد';
  @override
  String get privacyBronnen => 'الخصوصية والمصادر';
  @override
  String get privacyTekst =>
      'لا تحتاج إلى حساب. التطبيق لا يرسل إلينا أي بيانات عنك نستطيع قراءتها. لا نستطيع أن نقرأ إلا رسالة ملاحظات ترسلها بنفسك.\n\nللطقس يطلب هاتفك التوقعات بنفسه (بيانات من هيئات أرصاد جوية، منها هيئة الأرصاد الألمانية DWD). والتوقعات خاصة بمكانك أنت، ويجمعها التطبيق مع ألواحك الشمسية وسطحك وأجهزتك. في كل بلد يطلبها التطبيق أولًا من ملفات الطقس الخاصة بنا لدى Bunny.net (شركة أوروبية). وللحفاظ على خصوصية موقعك، ينزّل هاتفك من هناك طقس منطقة كبيرة. ومنها يختار هاتفك بنفسه التوقعات لمكانك أنت، مربعًا يبلغ نحو \u206610\u2069 كم. وهكذا لا يحصل أحد على مكانك الدقيق، وتبقى التوقعات محلية. إذا تعذّرت ملفات الطقس الخاصة بنا، يطلبها هاتف Android من Bright Sky، ويرسل حينها موقعك مقرّبًا إلى منطقة تبلغ نحو \u206610\u2069 كم. وكما في أي طلب عبر الإنترنت، ترى خدمة الطقس التي يسألها التطبيق عنوان IP الخاص بك.\n\nعلى iPhone أو iPad يطلب التطبيق الطقس من ملفات الطقس الخاصة بنا لدى Bunny.net فقط، في كل بلد.\n\nمن دون ربط تبقى كل إعداداتك على هاتفك. إذا ربطت أهل بيتك، تمر تشغيلاتك الخاصة مشفّرة عبر برنامجنا الصغير لدى Bunny.net؛ لا يمكننا قراءتها. إذا ربطت أهل بيتك، تُرسَل أيضًا إعدادات بيتك مشفّرةً (مثل مكانك وسطحك وأجهزتك وعقدك)، ليتمكن أحد أهل البيت من أخذها بضغطة زر واحدة. لا يمكننا قراءتها. ويمر معها أيضًا أي جهاز علّمته اليوم بأنه تم بالفعل. لا يُحسب ذلك توفيرًا أبدًا.\n\nمع عقد ديناميكي يجلب هاتفك أيضًا ملف أسعار منطقتك السعرية من Bunny.net. وفي أستراليا (عدا أستراليا الغربية والإقليم الشمالي) هو ملف منطقتك في سوق الكهرباء الوطني. وفي الدنمارك، إذا اخترت شركة الشبكة، يجلب أيضًا ملف تعريفتها. لا تُرسل مدينتك. في كل طلب، حتى على Android، ترى الخدمة عنوان IP الخاص بك، كما في أي موقع ويب.';
  @override
  String get privacyTekstKoppelen =>
      "إذا ربطت عدّادًا أو عاكسًا أو بطارية، يقرؤه هاتفك فقط ما دام التطبيق مفتوحًا: عادةً مباشرةً في شبكة الواي فاي الخاصة بك، وفي بضع علامات تجارية عبر خدمة الشركة المصنّعة، بمفتاح تنشئه أنت هناك. يذهب هذا المفتاح إلى تلك الشركة فقط، لا إلينا. إذا ربطت أهل بيتك أيضًا، ينتقل عنوان الجهاز (بدون مفتاح) وقياساته مشفّرة.";
  @override
  String get privacyVerklaring => 'سياسة الخصوصية الكاملة';
  @override
  String get ossLicenties => 'تراخيص المصادر المفتوحة';
  @override
  String get weerdataLicentie => 'ترخيص بيانات الطقس (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'الإشعارات متوقفة لـ SunMoment. فعّلها من إعدادات التطبيق.';

  @override
  String klaarRond(String tijd) => 'الانتهاء نحو $tijd، عند عودتك إلى البيت';

  @override
  String get gedaan => 'تم التشغيل';
  @override
  String get widgetMeerApparaten => 'أجهزة أخرى';
  @override
  String mijlpaal(int n) =>
      'إنجاز: تشغيلك رقم $n على طاقتك الشمسية.';
  @override
  String zonweek(int n) => n == 0
      ? 'لا تشغيل على الطاقة الشمسية بعد هذا الأسبوع'
      : '${_marrat(n)} على الطاقة الشمسية هذا الأسبوع';
  @override
  String get huisVol =>
      'هذا البيت ممتلئ: يتسع لـ 8 هواتف. الهواتف القديمة التي لم يُلغَ ربطها تبقى محسوبة 90 يومًا. لا تريد الانتظار؟ اضغط على «$huisNieuweCode» وأرسل الرمز الجديد إلى أهل بيتك.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "لا تستطيع الدفع الآن؟ استخدم SunMoment مجانًا.";
  @override
  String get gratisVragenTitel =>
      "استخدام SunMoment مجانًا";
  @override
  String get gratisVragenUitleg =>
      "يستحق الجميع أن يستفيدوا بذكاء من شمسهم أو من الساعات الرخيصة، حتى عندما يكون المال قليلًا لفترة. كل kWh من كهرباء سطحك الشمسية تستهلكه بنفسك لا تحتاج إلى أخذه من الشبكة. لذلك يمكنك أيضًا استخدام SunMoment مجانًا. تحصل على كل شيء على هذا الهاتف، دون أسئلة.";
  @override
  String get gratisVragenUitleg2 =>
      "تحسّنت الأحوال لاحقًا؟ يمكنك دائمًا الشراء أو ترك إكرامية ($instellingen ← $volledigTitel). وبذلك تساعد أيضًا غيرك ممن لا يستطيعون الدفع.";
  @override
  String get gratisVragenJa =>
      "استخدام مجاني";
  @override
  String get gratisGekozen =>
      "أنت تستخدم SunMoment مجانًا. يسعدنا أنك معنا.";
  @override
  String get gratisGekozenKort =>
      "أنت تستخدم SunMoment مجانًا.";
  @override
  String get tochKopen =>
      "الشراء على أي حال";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "هل يمكنك شراء SunMoment الآن؟";
  @override
  String get gratisVraagTekst =>
      "أنت تستخدم SunMoment مجانًا منذ فترة. هل يمكنك الدفع الآن؟ بعملية شراء واحدة تساعد التطبيق على الاستمرار، وتساعد من لا يستطيعون الدفع. يمكنك أيضًا الاستمرار مجانًا؛ وعندها لا يتغير شيء.";
  @override
  String get gratisDoorgaan =>
      "المتابعة مجانًا";
  @override
  String get nietMeerVragen =>
      "لا تسأل مرة أخرى";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "الطقس: \u2066KNMI\u2069";
  @override
  String get weerKortKnmiDwd =>
      "الطقس: \u2066KNMI\u2069 وهيئة الأرصاد الألمانية (\u2066DWD\u2069)";
  @override
  String get knmiBron => "المصدر: \u2066KNMI\u2069، \u2066CC BY 4.0\u2069، مع تعديل";
  @override
  String bronBewerkt(String bron) =>
      "المصدر: \u2066$bron\u2069، مع تعديل";
  @override
  String weerKortVan(String namen) => 'الطقس: $namen';
  @override
  String get dmiBron => "المصدر: \u2066DMI\u2069، \u2066CC BY 4.0\u2069، مع تعديل";
  @override
  String get ecmwfBron =>
      'تعتمد هذه الخدمة على بيانات ومنتجات \u2066European Centre for Medium-Range Weather Forecasts (ECMWF)\u2069. المصدر: \u2066www.ecmwf.int\u2069، بترخيص \u2066CC BY 4.0\u2069، مع تعديل من SunMoment. لا يتحمل \u2066ECMWF\u2069 أي مسؤولية عن أخطاء البيانات أو نقصها أو توفرها، ولا عن أي ضرر ينتج عن استخدامها.';
  @override
  String get noaaBron => "المصدر: \u2066NOAA (HRRR)\u2069، مع تعديل";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "اختر علامتك التجارية";
  @override
  String get koppelMerkNietInProef =>
      "هذه العلامة التجارية ليست ضمن هذه النسخة التجريبية. التطبيق لا يقرأها. ألغِ ربطها هنا.";
  @override
  String get koppelMerkTijdelijkUit =>
      "أوقف SunMoment هذه العلامة التجارية مؤقتًا عن بُعد. التطبيق لا يقرأ هذا الجهاز الآن. حين تُفعَّل العلامة من جديد، تستمر القراءة تلقائيًا؛ لا تحتاج إلى فعل شيء.";
  @override
  String get koppelNieuwereVersie =>
      "هذه الروابط من نسخة أحدث من التطبيق. حدّث التطبيق لتغييرها.";
  @override
  String get koppelModbusWaarschuwing =>
      "اقرأ هذا قبل تشغيل Modbus. ليس لـ Modbus كلمة مرور. ما دام مفعّلًا، يستطيع أي جهاز في شبكتك المنزلية، حتى جهاز ضيف أو جهاز مصاب، قراءة العاكس لديك، وفي كثير من الطرازات تغيير إعداداته أيضًا. اختر «القراءة فقط» إن كان جهازك يتيح ذلك. لا تفتح في الراوتر أي منفذ إلى هذا الجهاز. إذا كان شاحن سيارة أو نظام لإدارة الطاقة يستخدم Modbus بالفعل، فاسأل المركّب أولًا. أوقف Modbus مجددًا عندما لا تعود تستخدم الربط: إلغاء الربط في SunMoment لا يفعل ذلك. هل أنت متردد؟ اتركه متوقفًا؛ التطبيق يعمل أيضًا دون ربط.";
  @override
  String get koppelModbusZelfAan =>
      "سأشغّله بنفسي";
  @override
  String get koppelModbusUit =>
      "أوقف Modbus مجددًا على جهازك عندما لا تعود تستخدمه.";
  @override
  String get koppelTesterMededeling =>
      "أنت تختبر نسخة تجريبية. لم تُختبر هذه العلامة التجارية بعد على جهاز حقيقي. التطبيق يقرأ القيم المقيسة فقط ولا يرسل أي إعدادات. إذا كان عليك تشغيل شيء على جهازك، فاقرأ أولًا التحذير عند تلك الخطوة، وأوقفه مجددًا بعد الاختبار إن لم ترد إبقاءه. لا تعطّل أي كلمة مرور أبدًا من أجل هذا الاختبار. إذا حدث خطأ أو كنت مترددًا: توقف وراسلنا بالبريد الإلكتروني. المشاركة مجانية وطوعية؛ ويمكنك التوقف في أي وقت.";
  @override
  String get koppelVerslagUitleg =>
      "بزر «أرسل تقرير الاختبار» ترسل إلى Gala Apps: العلامة التجارية والطراز والبرنامج الثابت والمنفذ والقيم المقيسة مقرّبة. لا عنوان IP ولا رقم تسلسلي. نرى أيضًا الاسم وعنوان البريد الإلكتروني أو الرقم الذي ترسله منه. نستخدمه لتحسين الربط ولتسجيل أن علامة تجارية تعمل على جهاز حقيقي. نحذف رسالتك بعد 12 شهرًا على الأكثر، ونحتفظ بالتقرير دون اسمك وعنوانك. الإرسال طوعي، وبالإرسال تعطي موافقتك. للسحب أو الحذف: راسلنا بالبريد الإلكتروني.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "ماذا تسميه علامتك التجارية؟";
  @override
  String get timerMerkIntro =>
      "من أدلة استخدام قرأناها. اضغط على علامتك التجارية.";
  @override
  String timerMerkNaam(String naam) =>
      "في الدليل يُسمّى «$naam».";
  @override
  String timerMerkKies(String keuze) =>
      "اختر في التطبيق: «$keuze».";
  @override
  String get timerMerkStapHalf =>
      "يُضبط هذا الجهاز بخطوات من نصف ساعة.";
  @override
  String get timerMerkStapUur =>
      "يُضبط هذا الجهاز بخطوات من ساعة واحدة.";
  @override
  String timerMerkMax(String uren) =>
      "يمكنك الضبط حتى $uren مسبقًا.";
  @override
  String timerMerkMin(String uren) =>
      "أقصر مدة هي $uren.";
  @override
  String get timerMerkBron =>
      "هذا مأخوذ من دليل العلامة التجارية أو من صفحة المساعدة الخاصة بها. قد يعمل طراز آخر بشكل مختلف. عندها انظر في دليل جهازك.";
  @override
  String get timerHulpMerkNiet =>
      "علامتك التجارية غير موجودة؟ كل علامة تجارية تسميه باسم مختلف. انظر في دليل جهازك.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "فقط عندما يكون أحد في البيت";
  @override
  String get thuisAlleenUit =>
      "يمكن أن يعمل بالمؤقت وأنت خارج البيت.";
  @override
  String get thuisAlleenAan =>
      "عندها نخطط له فقط عندما يكون أحد في البيت. في يوم تكون فيه خارج البيت، ينتظر حتى تعود.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: شغّل الجهاز قبل خروجك مباشرة. الشمس: ${approxPercent(pct)} (بعد عودتك ${approxPercent(later)}). فقط إذا كان ذلك آمنًا لهذا الجهاز.";
  @override
  String zodraThuis(String name) =>
      "$name: شغّل الجهاز فور عودتك إلى البيت. كل ساعة تأخير تعني شمسًا أقل.";
  @override
  String get avondMaaktNietUit =>
      "عندما تعود إلى البيت تكون الشمس قد غابت تقريبًا. عندها لا يهم في أي ساعة تشغّل شيئًا.";
  @override
  String get eerderWegHint =>
      "هل تخرج أبكر من ذلك؟ اجعل الإشعار يأتي أبكر.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: اليوم لا أحد في البيت خلال النهار."
      : "$names: غدًا لا أحد في البيت خلال النهار.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "غدًا سيكون أحد في البيت والشمس متوقعة."
      : "يوم ${weekdagLang(weekday)} سيكون أحد في البيت والشمس متوقعة.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "في «$tegel» مذكور أن أحدًا يكون في البيت خلال النهار أيام ${weekdagLang(weekday)}.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "هل أنت في البيت في عطلة نهاية الأسبوع؟ اضبط ذلك في «$tegel». عندها نخطط لمجفف الملابس أيضًا في تلك الأيام."
      : "هل أنت في البيت في عطلة نهاية الأسبوع؟ اضبط ذلك في «$tegel». عندها نخطط في تلك الأيام أيضًا لما ينتظر وجود أحد في البيت.";
  @override
  String get weekendInstellen => "ضبط عطلة نهاية الأسبوع";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "تمتلئ بطارية المقبس لديك نحو الساعة $tijd. ما تشغّله بعد ذلك يعمل بشمس كانت ستذهب إلى الشبكة لولا ذلك.";
  @override
  String accuStekkerAanname(String? kw) =>
      "اختيار التطبيق: بطارية المقبس لديك ${kw == null ? '' : 'تشحن وتفرّغ حتى ${_ltr('$kw\u00A0kW')} و'}تعطي منزلك الكهرباء عند الحاجة. هل تعطي دائمًا القدر نفسه؟ عندها يصبح الوقت بعد امتلائها أهم.";
  @override
  String get accuStekkerGrootteVraag =>
      "ما حجم بطارية المقبس لديك؟";
  @override
  String get accuStekkerZonderGrootte =>
      "من دون الحجم لا يستطيع التطبيق أن يقول متى تمتلئ. تجد الحجم في تطبيق البطارية أو دليلها.";
  @override
  String get accuStekkerHint =>
      "أدخل الحجم، وسيقول لك التطبيق متى تمتلئ.";
  @override
  String stekkerNietGerekend(String waar) =>
      "محسوب بدون بطارية المقبس لديك. لذلك لا يظهر هنا مبلغ. أدخل حجمها في $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "مع بطارية المقبس يُحسب توفيرًا: ما يأخذه منزلك من الشبكة أقل مما لو كان التشغيل في وقت عادي (بدء بين $van و$tot). يحسب التطبيق ذلك لكل نصف ساعة على حدة، مع بطاريتك.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "في الأيام المشمسة تشير شمسك والساعات الرخيصة عادةً إلى الوقت نفسه: نحو الظهر. لذلك تساعدك هذه الخطة أيضًا مع عقد بسعر يتغيّر كل ساعة.";
  @override
  String voorproefGeld(String money) =>
      "بتعرفتك تساوي هذه الكمية ${approx(money)} سنويًا.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "بتعرفتك تساوي هذه الكمية ${approx(money)} سنويًا ابتداءً من $year.";
  @override
  String get voorproefZonderKosten =>
      "هل تدفع رسوم التصدير؟ أدخلها ليحتسبها التطبيق.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'في 4 من كل 5 أيام، أنتجت ألواحك أكثر أو أقل من المتوقع بنسبة ${percent(pct)} على الأكثر. يظهر ذلك من ${_ayyam(dagen, gen: true)} أدخلتها.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'هل تشحن سيارة كهربائية في البيت، أو لديك سخان ماء؟ كلاهما يستهلك الكثير من الكهرباء. عندها يخبرك التطبيق أيضًا بأرخص الساعات لهما.'
      : boiler
      ? 'هل تشحن سيارة كهربائية في البيت، أو لديك سخان ماء؟ تستهلك الكثير من الكهرباء. عندها يخطط التطبيق لها أيضًا حسب شمسك.'
      : 'هل تشحن سيارة كهربائية في البيت؟ عندها يخبرك التطبيق أيضًا متى يكون الشحن أرخص.';
  @override
  String get grootTijdschakelaar =>
      'تضبط الوقت مرة واحدة. هذا الوقت يناسب الأسابيع القادمة.';
  @override
  String kanAltijdBij(String group) =>
      'يمكنك تغييره دائمًا من $instellingen ← $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'السيارة: يمكنك الشحن من $from إلى $to، على ${_ltr('$amps\u00A0A')}.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'جارٍ تحميل يومك…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "اسحب الشاشة إلى الأسفل لتحاول مرة أخرى.";
  @override
  String get verouderdOnlineVervolg =>
      "لا داعي لأن تفعل شيئًا: التوقعات الجديدة ستصل من تلقاء نفسها، وحتى ذلك الحين تبقى الخطة أقل دقة.";
  @override
  String get instellingenOnleesbaarTitel =>
      "تعذّرت قراءة إعداداتك";
  @override
  String get instellingenOnleesbaarTekst =>
      "لا يستطيع التطبيق قراءة إعداداتك الآن. حاول مرة أخرى، وإن لم ينجح ذلك فأعِد ضبط التطبيق من جديد. ويمكنك أيضًا إرسال تقرير إلينا.";
  @override
  String get opnieuwInstellen =>
      "الضبط من جديد";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'كورسيكا غير مشمولة بعد. فقواعد الكهرباء التي تعيدها إلى الشبكة هناك تختلف عن قواعد البر الفرنسي.';
  @override
  String get tariefBandUitleg =>
      'يحسب التطبيق توفيرك بسعرك للساعات الرخيصة في الأعلى، لا بهذا السعر.';
  @override
  String get tariefBandLeeg =>
      'أدخل في الأعلى سعرك للساعات الرخيصة والغالية.';
  @override
  String get tariefUurUitleg =>
      'ما تدفعه في المتوسط لكل كيلوواط ساعة، مع الضرائب وضريبة القيمة المضافة. أي ليس فقط ما يُضاف فوق سعر سوق الكهرباء.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "حتى سنة $jaar ضمنًا كان لديك صافي القياس. ما فعلته آنذاك يُحتسب فقط لرسوم التصدير."
      : "حتى سنة $jaar ضمنًا كان لديك صافي القياس. ما فعلته آنذاك لا يُحتسب مالًا.";
  @override
  String get koopPuntAuto => "شحن السيارة في الساعات الرخيصة";
  @override
  String get koopPuntKlein => "متى تكفي كهرباؤك الشمسية للشحن والأجهزة الصغيرة";
  @override
  String get proefNietGestartKort => "لم تبدأ الفترة التجريبية بعد";
  @override
  String get proefWachtGoedkeuring =>
      "ما زالت الفترة التجريبية تنتظر الموافقة. هل هذا حساب طفل؟ عندها يجب أن يوافق أحد الوالدين أولًا على جهازه الخاص. لن تدفع شيئًا مقابلها.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "سعر سوق الكهرباء سالب ${isToday ? "اليوم" : "غدًا"} من ${_ltr(van)} إلى ${_ltr(tot)}. ومع ذلك، هناك وقت آخر أرخص، لأن رسوم الشبكة أعلى في تلك الساعات.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "سعر سوق الكهرباء سالب الآن، حتى ${_ltr(tot)}. ومع ذلك، هناك وقت آخر أرخص، لأن رسوم الشبكة أعلى في تلك الساعات.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "في ألمانيا يكون سعر سوق الكهرباء سالبًا ${isToday ? "اليوم" : "غدًا"} $uren.";
  @override
  String get deMeestalNl => "وفي هولندا يكون كذلك عادةً في ذلك الوقت.";
  @override
  String get deMeestalBe => "وفي بلجيكا يكون كذلك عادةً في ذلك الوقت.";
  @override
  String get deAdviesDynamisch =>
      "مع عقدك الديناميكي، الأفضل حينها ألا تصدّر الكهرباء إلى الشبكة. وعند الحاجة، أطفئ العاكس من تطبيقه. وشغّل الأجهزة الكبيرة في تلك الساعات.";
  @override
  String get deAdviesVast =>
      "مع سعر ثابت أو صافي القياس لا تحتاج إلى فعل شيء. استخدم كهرباءك الشمسية فحسب.";
  @override
  String deGoedkoopst(String uren) =>
      "حسب السعر الألماني، أرخص ثلاث ساعات هي $uren. وهي عادةً الأرخص لديك أيضًا.";
  @override
  String get deBron =>
      "بناءً على سعر سوق الكهرباء الألماني، لا على سعرك أنت. المصدر: \u2066Energinet (energidataservice.dk)\u2069.";
  @override
  String get deBronEigen =>
      "المصدر: سعر سوق الكهرباء الألماني، \u2066Energinet (energidataservice.dk)\u2069.";
  @override
  String get deKanOokAt =>
      "وفي النمسا قد يصبح سعر سوق الكهرباء سالبًا أيضًا في ذلك الوقت.";
  @override
  String get deKanOokCh =>
      "وفي سويسرا قد يصبح سعر سوق الكهرباء سالبًا أيضًا في ذلك الوقت.";
  @override
  String get deKanOokCz =>
      "وفي التشيك قد يصبح سعر سوق الكهرباء سالبًا أيضًا في ذلك الوقت.";
  @override
  String get de51Nieuw =>
      "قد لا تحصل الأنظمة الأحدث على مقابل للكهرباء التي تُضخ إلى الشبكة في هذه الساعات. استخدم كهرباءك الشمسية أو خزّنها حينها.";
  @override
  String get de51Mogelijk =>
      "هل بدأ نظامك العمل في 25 فبراير 2025 أو بعده؟ عندها قد لا تحصل على مقابل للكهرباء التي تضخها إلى الشبكة في هذه الساعات. استخدم كهرباءك الشمسية أو خزّنها حينها.";
  @override
  String get deNieuwVraag =>
      "بدأ النظام العمل في 25 فبراير 2025 أو بعده";
  @override
  String get deNieuwUitleg =>
      "عندها قد لا تحصل على مقابل للكهرباء التي تضخها إلى الشبكة في الساعات التي يكون فيها سعر سوق الكهرباء سالبًا.";
  @override
  String de60Voorstel(String watt) =>
      "اقتراح: 60% من القدرة، $watt. غالبًا لا يُسمح للأنظمة الجديدة بلا عداد ذكي بضخ أكثر من ذلك. غيّره إن كان الأمر مختلفًا لديك.";
  @override
  String get deVanaf2027Vraag =>
      "بدأ النظام العمل في 1 يناير 2027 أو بعده";
  @override
  String get deVanaf2027Uitleg =>
      "عندها غالبًا لا يُسمح بضخ أكثر من 50% من القدرة بدلًا من 60%.";
  @override
  String de50Voorstel(String watt) =>
      "اقتراح: 50% من القدرة، $watt. غالبًا لا يُسمح للأنظمة التي تبدأ العمل من 2027 بضخ أكثر من ذلك إلى أن يُركَّب عداد ذكي مع وحدة تحكم. غيّره إن كان الأمر مختلفًا لديك.";
  @override
  String de50VoorstelGroot(String watt) =>
      "اقتراح: 50% من القدرة، $watt. غالبًا لا يُسمح للأنظمة بقدرة \u206620\u00A0kWp\u2069 أو أكثر التي تبدأ العمل من 2027 بضخ أكثر من ذلك، حتى مع عداد ذكي. غيّره إن كان الأمر مختلفًا لديك.";
  @override
  String get netUrenTitel =>
      "ساعات الشبكة الرخيصة (§ 14a، الوحدة 3)";
  @override
  String get netUrenUitleg =>
      "هل لديك لدى شركة الشبكة تعرفة شبكة تتغير حسب الوقت لمضخة الحرارة أو الشاحن أو البطارية المنزلية؟ اختر شركة الشبكة لديك من القائمة. إن لم تكن فيها، فأدخل الساعات الرخيصة من جدول أسعارها.";
  @override
  String get netUrenOpRekening =>
      'ابحث في فاتورة الكهرباء عن كلمة «Netzbetreiber». قد تكون شركة أخرى غير شركة تزويدك بالكهرباء.';
  @override
  String get netUrenZoek =>
      'البحث بالاسم أو المكان';
  @override
  String get netUrenOmgeving =>
      'في منطقتك';
  @override
  String get netUrenAlle =>
      'كل شركات الشبكة';
  @override
  String netUrenVanafDag(String datum) =>
      "ابتداءً من $datum تتغير رسوم الشبكة حسب الوقت. عندها يخطط التطبيق في الساعات الأرخص.";
  @override
  String get netUrenZelf =>
      'ساعات هذه الشركة غير موجودة في التطبيق. أدخلها بنفسك من جدول الأسعار.';
  @override
  String get netUrenToevoegen =>
      "إضافة ساعات";
  @override
  String get netUrenGeen =>
      "غير مُدخل";
  @override
  String get deAdviesEigenApp =>
      "انظر في تطبيق الأسعار الخاص بك؛ وإذا كان السعر فيه سالبًا، فالأفضل ألا تصدّر الكهرباء إلى الشبكة.";
  @override
  String get gbMeterOpGmt => 'عدادي يبقى على توقيت GMT طوال السنة';
  @override
  String get gbWintertijdUren =>
      "بعض العدادات تبقى على التوقيت الشتوي (${_ltr("GMT")}) طوال السنة. عندها تبدأ ساعاتك الرخيصة في الصيف متأخرة ساعة على الساعة. راجع فاتورتك أو اسأل مورّد الكهرباء.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "تشحن بطاريتك أبطأ مما تعطيه شمسك. من نحو الساعة $tijd يذهب جزء من شمسك إلى الشبكة: وقت جيد لأجهزتك.";
  @override
  String get warmtepompBoilerSeizoen =>
      "الماء الساخن: الشمس قليلة جدًا في هذه الأسابيع. دع مضختك الحرارية تتبع برنامجها الخاص.";
  @override
  String get warmtepompBoilerVoet =>
      "هل لمضختك الحرارية برنامج يجعل الماء ساخنًا جدًا من وقت لآخر (ضد الليجيونيلا، وهي بكتيريا)؟ اتركه مفعّلًا.";
  @override
  String get boilerBalkonDal =>
      "سخان الماء: لوحك الشمسي على الشرفة صغير جدًا على سخان الماء. دعه يسخّن في ساعاتك الرخيصة.";
  @override
  String get boilerBalkonEenPrijs =>
      "سخان الماء: لوحك الشمسي على الشرفة صغير جدًا على سخان الماء. الوقت لا يغيّر فاتورتك.";
  @override
  String get boilerBalkonNacht =>
      "سخان الماء: لوحك الشمسي على الشرفة صغير جدًا على سخان الماء. دعه يسخّن ليلًا.";
  @override
  String get uurEenheid => 'س';
  @override
  String get ogMeldingSchatting =>
      "هذا تقدير: التطبيق لا يعرف نسبة امتلاء بطاريتك. انظر إلى نسبة امتلائها وأدخلها في التطبيق ($vandaag ← $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'الفائض اليوم: ${_kwh(kwh)} للأجهزة الكبيرة.'
      : 'الفائض غدًا: ${_kwh(kwh)} للأجهزة الكبيرة.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'إن لم يحتمل الانتظار: الأفضل مراقبة البطارية.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'غدًا الوقت لا يهم';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "لن تحصل بطاريتك غدًا على شمس تُذكر.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "هل يرد في عقدك لفظ «ديناميكي»، أو يعرض تطبيق مورّدك سعرًا لكل ساعة أو لكل ربع ساعة؟ فاختر «$contractUur».";
  @override
  String get contractUurWel =>
      "يجلب التطبيق كل يوم أسعار الساعات لمنطقتك ويقول لك متى تعمل أجهزتك بأرخص سعر.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "ساعة هاتفك غير مضبوطة. اضبط الوقت على التلقائي في إعدادات الهاتف، وعندها ستكون الأوقات في التطبيق صحيحة.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'لم يصل الإشعار المسائي ${_marrat(n)} في الأيام الأخيرة. غالبًا يوقف الهاتف التطبيق لتوفير البطارية.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'يعمل عندما تكون الإشعارات مفعّلة ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (أو $oud إن لم تُغيَّر ساعة الجهاز بعد)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'شرح: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "هذا الرقم يخص مكانك السابق ولا يُحتسب هنا. عندما تعرف كم أنتجت ألواحك هنا في سنة، أدخله.";
  @override
  String get wegVervangVraag =>
      "لقد خطّطت لهذه الرحلة من قبل. هل تريد استبدالها بالرحلة الجديدة؟";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "تعذّر إعداد خطتك الآن. السبب ليس اتصالك بالإنترنت. حاول مرة أخرى.";
  @override
  String get autoNietMorgen =>
      "السيارة: لن تكون هناك شمس كافية للشحن غدًا. اشحنها متى ناسبك.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "بطاريتك: مساء الغد ${approxKwh(kwh)}${ochtend ? '، تكفي حتى الصباح' : tot == null ? '' : '، تكفي حتى ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: مساء الغد من بطاريتك، ابتداءً من $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'غدًا تسري تعرفتك المنخفضة طوال اليوم. الوقت لا يهم.';
  @override
  String get frSeizoenUren =>
      'في فرنسا قد تختلف ساعاتك الرخيصة بين الصيف والشتاء. راجعها في فاتورتك عند تغيّر الموسم (1 أبريل و1 نوفمبر).';
  @override
  String get landVraagPerioden =>
      'هل تُظهر فاتورتك سعرًا مختلفًا للكيلوواط ساعة في P1 وP2 وP3؟';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'اليوم $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "تعرفة الليل والنهار";
  @override
  String get tariefTijdvakken => "تعرفة حسب وقت الاستخدام";
  @override
  String get tariefNachtLaag => "تعرفة ليلية منخفضة جدًا";
  @override
  String get tariefMiddag => "ساعات رخيصة وقت الظهيرة";
  @override
  String get tariefNetUren => "رسوم الشبكة حسب الوقت";
  @override
  String get salderenNaam => "صافي القياس";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'استرداد رمز';
  @override
  String get huisTeGroot =>
      'حجم البيانات المراد مشاركتها كبير جدًا. لن يرى أهل بيتك التشغيلات الجديدة من هذا الهاتف في الوقت الحالي. حاول مرة أخرى لاحقًا.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "في الساعة ${_ltr(tijd)} أدخلت المستوى: نحو ${_ltr('$kwh\u00A0kWh')}. منذ ذلك الوقت يحسب التطبيق على أساسه.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "في الساعة ${_ltr(tijd)} أظهرت بطاريتك المربوطة نحو ${_ltr('$kwh\u00A0kWh')}. منذ ذلك الوقت يحسب التطبيق على أساسه.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "أفضل وقت لتشغيل أجهزتك: بشمسك أنت أو في الساعات الرخيصة."
          : zon
              ? "أفضل وقت لتشغيل أجهزتك: بشمسك أنت."
              : "أفضل وقت لتشغيل أجهزتك: في الساعات الرخيصة.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag قد تحصل الغسلة على ${_kwh(kwhDag)} من شمسك، مقابل ${_kwh(kwhNu)} ${isToday ? 'اليوم' : 'غدًا'}. ${isToday ? 'اليوم' : 'غدًا'} لا يوجد وقت مشمس مناسب لأجهزتك، أما ذلك اليوم فعلى الأرجح يوجد.";
  @override
  String get regelNaVensterZon =>
      "لم يعد التشغيل يتّسع في أكثر أوقات اليوم شمسًا. بعدها تظل الشمس تغطي جزءًا كبيرًا منه؛ والمقدار مذكور في الأعلى.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "متى أشغّل الجهاز؟";
  @override
  String get inAgendaBestand =>
      "مشاركة كملف تقويم";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'هذه المقارنة في صالح عقدك قليلًا: فقد وضع التطبيق هذه التشغيلات في ساعاته الرخيصة تحديدًا.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'الأوقات بتوقيت البيت.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'تغيّرت الشروط أو سياسة الخصوصية. تجدها في $instellingen ← $grpHulp ← $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "شارك ساعاتك الرخيصة (للطباعة مثلًا)";
  @override
  String get koelkastTitel =>
      "الساعات الرخيصة للأيام السبعة القادمة";
  @override
  String get koelkastVoet =>
      "الساعات الثابتة في عقد الكهرباء. عبر SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "أسعار الساعات لليوم غير متوفرة. تحقق من الإنترنت وحاول مرة أخرى.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "اختر بلدك أولًا.";
  @override
  String get adStekkerTelt =>
      "ألواح المقبس تُحسب أيضًا.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "للطقس في منطقتك. بلا عنوان وبلا GPS: مدينة قريبة تكفي.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'تشغّل جهازًا؟ اضغط على «$timer» أو «$aan». عندها يُحسب هنا.';
  @override
  String get dagenWeerLanger =>
      'بدأت الأيام تطول من جديد.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "هذا الرقم يخص ألواحك السابقة ولا يُحتسب الآن. عندما تعرف كم تنتج ألواحك الحالية في سنة، أدخله.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "تُحسب التشغيلات السابقة أيضًا بأسعارك الحالية. إذا تغيّرت أسعارك، يتغيّر هذا المبلغ معها.";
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
      'أجّل تشغيل أجهزتك إلى ${isTomorrow ? 'الغد' : 'يوم ${weekdagLang(weekday)}'}: '
      'شمس أكثر حينها، نحو ${_ltr(venster)} '
      '(${onzeker ? 'غير مؤكد بعد' : 'تقدير'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'على الأرجح لن يصبح الجو أكثر إشراقًا بوضوح '
      '${isToday ? 'في الأيام القادمة' : 'بعد الغد'}. إن لم يحتمل الأمر '
      'الانتظار، فأفضل فرصة لك ${isToday ? 'اليوم' : 'غدًا'} نحو '
      '${_ltr(venster)} (جزئيًا من طاقتك الشمسية).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'انتظر حتى يوم ${weekdagLang(weekday)}${onzeker ? ' (غير مؤكد بعد)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'أفضل يوم لأجهزتك: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'تعذّر الحفظ. هل ذاكرة هاتفك ممتلئة؟ أفرغ بعض المساحة وحاول مرة أخرى.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'من $van إلى $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "شكرًا. تبقى التوقعات كما هي.";
  @override
  String get terugbetaaldBewaard => "تبقى إعداداتك وسجلّك محفوظة.";
  @override
  String allesWissenBewaar(String knop) =>
      "لا يمكن التراجع عن ذلك. هل تريد الاحتفاظ ببياناتك؟ اضغط أولًا على «$knop».";
  @override
  String allesWissenHuizen(String namen) =>
      "ستُحذف أيضًا بيوتك الأخرى: $namen.";
  @override
  String get allesWissenHuishouden =>
      "يخرج هذا الهاتف أيضًا من بيتك. يحتفظ الآخرون ببياناتهم.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "هل تريد الاستمرار في تلقي الإشعارات؟ اضغط على هذا الإشعار أو افتح التطبيق، وإلا فستتوقف الإشعارات تلقائيًا.";
  @override
  String get laatsteVoorStilLente =>
      "بعد ذلك يصلك إشعار واحد على الأكثر، عندما تعود الشمس في الربيع.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "بطارياتك ممتلئة بنسبة ${percent(a)} و${percent(b)}.";
  @override
  String get kanaalLopend =>
      "تشغيلات جارية";
  @override
  String get kanaalLopendUitleg =>
      "متى ينتهي الجهاز أثناء تشغيله";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam: الانتهاء نحو $tijd";
  @override
  String get snelWanneerKort =>
      "متى؟";
  @override
  String get snelWanneerLang =>
      "متى أشغّل غسالة الملابس؟";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'الإعدادات ← البطارية ← تشغيل التطبيقات ← SunMoment ← أوقف «الإدارة التلقائية» وفعّل كل المفاتيح.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'الإعدادات ← التطبيقات ← SunMoment ← استخدام التطبيق للبطارية ← اختر «الاستخدام غير المحدّد بقيود».',
  ];
  @override
  List<String> get hulpRealme => const [
    'الإعدادات ← البطارية ← إعدادات توفير الطاقة ← إدارة بطارية التطبيقات ← SunMoment ← فعّل «السماح بالنشاط في الخلفية».',
  ];
  @override
  List<String> get hulpVivo => const [
    'اضغط مطولًا على أيقونة SunMoment ← معلومات التطبيق ← البطارية ← تحسين البطارية ← اختر «غير محسَّن».',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "ما يمكنك فعله";
  @override
  String get eenPrijsVergelijkUitleg =>
      "قارن سعرك بعرض فيه ساعات رخيصة، بأرقامك أنت.";
  @override
  String get eenPrijsTipsUitleg =>
      "طرق لاستهلاك كهرباء أقل، مع المصدر.";
  @override
  String get eenPrijsBalkonUitleg =>
      "مجرد تجربة: تبقى إعداداتك كما هي.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "لا يستطيع التطبيق قراءة هذا الملف. اختر ملفًا أنشأه SunMoment (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "الأحد: أفضل يوم للغسيل هذا الأسبوع";
  @override
  String get weekKeuzeUitleg =>
      "إشعار واحد مساء الأحد، فقط عندما يكون يوم ما أكثر شمسًا بوضوح.";
  @override
  String get kanaalOverzicht =>
      "ملخصات";
  @override
  String get kanaalOverzichtUitleg =>
      "مساء الأحد أفضل يوم للغسيل في الأسبوع، وفي اليوم الأول من الشهر شهرك على الطاقة الشمسية";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "أمس: المتوقع ${_ltr(verwacht)}، الفعلي ${_ltr(echt)}.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "توقع التطبيق أمس ${_ltr(verwacht)}. لا يعرف التطبيق كم أنتجت ألواحك فعلًا.";
  @override
  String get recordSindsBegin =>
      "حسب التوقعات، أكثر الأيام شمسًا منذ أن بدأت استخدام التطبيق.";
  @override
  String recordSinds(String datum) =>
      "حسب التوقعات، أكثر الأيام شمسًا منذ ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "إشعار عندما يكون السعر منخفضًا";
  @override
  String get prijsMeldingUitleg =>
      "إشعار واحد في اليوم على الأكثر، نهارًا فقط.";
  @override
  String get prijsMeldingNegatief =>
      "سعر سوق الكهرباء سالب";
  @override
  String prijsMeldingOnder(String grens) =>
      "سعرك أقل من ${_ltr(grens)}";
  @override
  String get prijsMeldingEigenPrijs =>
      "أدخل سعرك الخاص لكل kWh لتختار حدك الخاص أيضًا.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "سعر سوق الكهرباء سالب: ${_ltr(venster)}";
  @override
  String get prijsMeldingNegTekst =>
      "ما تدفعه حينها يعتمد على عقدك.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "سعر منخفض: ${_ltr(venster)}";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "سعرك حينها أقل من ${_ltr(grens)} لكل kWh، مع ضرائبك وهامشك.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "لم يتمكن هاتفك من حفظ مفتاح العدّاد الآن. حاول مرة أخرى بعد قليل.";
  @override
  String get nietBewaard =>
      "لم يتمكن هاتفك من حفظ هذا الآن. حاول مرة أخرى بعد قليل.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "بطاريتك لا تكاد تحصل على شمس اليوم.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "تم: ألواحك تعطي الآن ${_ltr('$kw\u00A0kW')}.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'تحقّق: هل ما زالت قواعد التطبيق صحيحة؟ (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "تحقّق: ما العلامات التجارية للربط المتوقفة مؤقتًا؟ (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "القواعد حيث تعيش";
  @override
  String get regelsUitleg =>
      "هذه هي القواعد التي تسري على مكانك. ترى عند كل قاعدة مصدرها ومتى راجعناها.";
  @override
  String get regelsGeen =>
      "ليس للتطبيق قواعد خاصة بمكانك. يحسب بما تُدخله أنت.";
  @override
  String get regelsVerouderd =>
      "بعض القواعد الخاصة بمكانك لم تُراجَع منذ مدة طويلة. ستعود بعد تحديث التطبيق.";
  @override
  String get regelBesparing =>
      "ما توفّره كيلوواط ساعة من شمسك";
  @override
  String get regelRegeling =>
      "نظام التصدير إلى الشبكة";
  @override
  String get regelOudeRegeling =>
      "نظام قديم للتصدير إلى الشبكة";
  @override
  String get regelPiek =>
      "رسوم الشبكة على أعلى استهلاك لك";
  @override
  String get regelSpitsuren =>
      "ساعات الذروة في الشبكة";
  @override
  String get regelStekker =>
      "ألواح المقبس";
  @override
  String get regelFeestdagen =>
      "العطل الرسمية بالتعرفة المنخفضة";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "لم تُنشر قائمة هذا العام بعد. حتى ذلك الحين يَعُدّ التطبيق العطلة الرسمية يوم عمل عاديًا.";
  @override
  String regelTarief(String naam) =>
      "التعرفة $naam";
  @override
  String regelNagekeken(String datum) =>
      "رُوجعت في $datum";
  @override
  String get regelStatusGeldt =>
      'سارية الآن';
  @override
  String get regelStatusBesloten =>
      'تقرّرت، ولم تسرِ بعد';
  @override
  String regelVanaf(String datum) =>
      "تسري من $datum";
  @override
  String get regelKloptNiet =>
      "هل هذا غير صحيح؟";
  @override
  String regelFeedback(String id) =>
      "القاعدة $id غير صحيحة.\nما المختلف؟\nهل تعرف المصدر الرسمي؟ ضع الرابط هنا:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "قاسه عدّادك في الساعات المقترحة: $kwh من شمسك.";
  @override
  String get gemetenAlleenOpen =>
      "قيس فقط أثناء فتح شاشة اليوم. التقدير أعلاه يحسب كل الساعات.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "مضى أسبوع والشمس قليلة. وحين يأتي يوم مشمس، ستراه هنا.";
  @override
  String stekkerMinderDan(int watts) =>
      "هنا يجب أن تعطي مجموعتك أقل من $watts واط إجمالًا.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "لم يتمكن هاتفك من قراءة مفتاح العدّاد الآن. حاول مرة أخرى بعد قليل: يبقى الربط كما هو.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "هنا لا يُسمح بتوصيل الألواح بمقبس الكهرباء بقابس. يحق لكهربائي مرخّص فقط توصيلها توصيلًا ثابتًا.";
  @override
  String get stekkerRegelsOnbekend =>
      "لا نعرف قواعد ألواح الشرفة في بلدك. كم واط يُسمح به، وهل يجوز توصيلها بالمقبس بنفسك، يختلف من بلد إلى آخر. تحقّق من القواعد المحلية قبل التوصيل.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "هل جهاز Shelly محمي بكلمة مرور؟ في هذه الحالة لا يستطيع التطبيق قراءته حاليًا. أبقِ كلمة المرور مفعّلة.";
  @override
  String get koppelStapHuawei =>
      "اطلب من المركِّب تشغيل Modbus TCP في عاكس Huawei أو الدونغل. التطبيق يقرأ فقط.";
  @override
  String get koppelStapSungrow =>
      "اطلب من المركِّب تشغيل Modbus TCP في Sungrow WiNet-S، أو استخدم منفذ LAN في العاكس. اكتب هنا عنوان IP.";
  @override
  String get koppelStapOpenDtu =>
      "اترك القراءة بدون كلمة مرور مفعّلة في إعدادات الأمان في OpenDTU.";
  @override
  String get koppelStapApsystems =>
      "شغّل الوضع المحلي في تطبيق AP EasyPower. يقرأ التطبيق عبر المنفذ 8050.";
  @override
  String get koppelStapMarstek =>
      "شغّل Open API في تطبيق Marstek. إن لم ينجح ذلك فاسأل دعم Marstek. اكتب هنا عنوان IP للبطارية.";
  @override
  String get koppelStapHomey =>
      "شغّل الواجهة المحلية API في إعدادات Energy Dongle في تطبيق Homey. يظهر هناك أيضًا عنوان IP. يقرأ التطبيق فقط عدادًا بلا تشفير، كما في هولندا وبلجيكا.";
  @override
  String get koppelStapSparky =>
      "الواجهة المحلية API مفعّلة بدءًا من البرنامج الثابت 95 (Flint: 105). يمكنك التحقق في تطبيق Chargee: Profile → My House → Local API. يقرأ التطبيق فقط عدادًا بلا تشفير، كما في هولندا وبلجيكا.";
  @override
  String get koppelStapSmartGateways =>
      "وصّل البوابة بشبكة الواي فاي لديك كما يوضح دليل Smart Gateways. اكتب هنا عنوان IP الخاص بالبوابة؛ تجده في جهاز الراوتر. يقرأ التطبيق المنفذ 82.";
  @override
  String get koppelStapEcoTracker =>
      "اكتب هنا عنوان IP الخاص بجهاز EcoTracker؛ تجده في جهاز الراوتر. لا يوجد اتصال؟ تحقّق في تطبيق everHome من أن Lokaler HTTP-Server مفعّل.";
  @override
  String get aqKoppelStapAdres =>
      "اكتب هنا عنوان IP لهذا الجهاز؛ تجده في جهاز الراوتر. التطبيق يقرأ فقط.";
  @override
  String get aqKoppelStapGoEController =>
      "في تطبيق go-e، شغّل واجهة HTTP API v2 المحلية لجهاز Controller. اكتب هنا عنوان IP لجهاز Controller. يقرأ التطبيق الشبكة والألواح فقط.";
  @override
  String get aqKoppelStapSmartEvse =>
      "اكتب عنوان IP لجهاز SmartEVSE. يقرأ التطبيق العدّاد المسمّى EV METER في القائمة؛ إذا كان على Disabled فلا توجد قدرة لقراءتها.";
  @override
  String aqKoppelMenu(String pad) =>
      "في قائمة الشركة المصنّعة: \u2066$pad\u2069. قد يختلف الاسم بلغة أخرى.";
  @override
  String get koppelStapEvcc =>
      "اكتب هنا عنوان IP للجهاز الذي يعمل عليه evcc؛ ستجده في الراوتر. يقرأ التطبيق من evcc بطارية منزلك وألواحك وما يشحنه شاحنك الآن، المنفذ 7070. ولا يتحكم في أي شيء. وإذا كان لدى evcc عدّاد للشبكة، فالتطبيق يقرأ أيضًا ما يقيسه.";
  @override
  String get koppelStapIammeter =>
      "وصّل جهاز IAMMETER بشبكة الواي فاي لديك. اكتب هنا عنوان IP الخاص به؛ تجده في الراوتر. يقرأ التطبيق القدرة فقط، دون سحابة IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "في IoTaWatt، سمِّ سلسلة توصيلك بالشبكة Grid وسلسلة ألواحك Solar. فعّل «Allow negative values» لـ Grid، ليرى التطبيق متى تضخ الكهرباء إلى الشبكة. هل على جهاز IoTaWatt كلمة مرور؟ إذن لا يستطيع التطبيق قراءته حاليًا. أبقِ كلمة المرور.";
  @override
  String get koppelStapEchonet =>
      "اكتب هنا عنوان IP لوحدة التحكم HEMS أو بطارية منزلك أو العاكس؛ ستجده في الراوتر. يسأل التطبيق عبر ECHONET Lite عمّا تفعله الآن ألواحك وبطارية منزلك وعدادك. ولا يتحكم في أي شيء.";
  @override
  String get koppelStapAmsReader =>
      "أعطِ جهاز AMS reader عنوانًا ثابتًا في الراوتر، واكتب عنوان IP هذا هنا. يقرأ التطبيق القدرة من الجهاز مباشرة، دون سحابة. يمكن أن تبقى كلمة المرور على الجهاز مفعّلة.";
  @override
  String get koppelShellyKanalen =>
      "جمع كل القنوات";
  @override
  String get koppelShellyKanalenHulp =>
      "جهاز Shelly لديك فيه أكثر من قناة. هل تقيس معًا البيت كله؟ شغّل هذا الخيار. هل تقيس إحدى القنوات الألواح أو جهازًا واحدًا فقط؟ اتركه مغلقًا.";
  @override
  String get koppelTekenOm =>
      "تبديل الموجب والسالب";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "الشراء مرتبط بحساب Apple الخاص بك. من يسكن معك ولديه حساب خاص به يشتري بنفسه.";
  @override
  String get koopAccountGoogle =>
      "الشراء مرتبط بحساب Google الخاص بك. من يسكن معك ولديه حساب خاص به يشتري بنفسه.";
  @override
  String get geldTerugIos =>
      "غير راضٍ؟ يمكنك أن تطلب استرداد مالك من Apple: reportaproblem.apple.com";
  @override
  String get widgetProefNietGestart =>
      'لم تبدأ الفترة التجريبية بعد · افتح SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'اربط عدّادك أو العاكس (تجريبي)';
  @override
  String get koppelProefUitleg =>
      'جديد: التطبيق يقرأ فقط، داخل شبكة الواي فاي الخاصة بك. تقرير الاختبار يساعدنا.';
  @override
  String get koppelStuurVerslag =>
      'أرسل تقرير الاختبار';
  @override
  String get koppelVerslagVraag =>
      'نجح الأمر. هل تريد مساعدتنا؟ أرسل تقرير الاختبار القصير. لا يحتوي على عنوان أو رقم تسلسلي.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (تقديري)';
  @override
  String get heleDagUren => 'طوال اليوم';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "الكهرباء لديك أرخص في ساعات ثابتة. ومن دون التطبيق يعمل الجهاز غالبًا في تلك الساعات الرخيصة. لذلك لا يظهر هنا مبلغ. أدخل في $instellingen ← $stroomEnPrijs أسعار الكيلوواط ساعة لساعاتك، وعندها يحسب التطبيق المبلغ.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "الألواح تحت الثلج";
  @override
  String get sneeuwUitleg =>
      "اليوم لا يعتمد التطبيق على الشمس. ويستبعد التطبيق هذا اليوم عندما يتعلّم كم تنتج ألواحك.";
  @override
  String get sneeuwGezet =>
      "الألواح تحت الثلج: اليوم لا يعتمد التطبيق على الشمس.";
  @override
  String get buurDelen => "أخبر جارًا لديه ألواح";
  @override
  String get buurTekst =>
      "يخبرك SunMoment متى يُفضَّل تشغيل الغسالة وغسالة الصحون بكهرباء ألواحك الشمسية.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "الآن فائض ${_ltr('$kw\u00A0kW')}.";
  @override
  String vorigeWeekOpZon(int n) =>
      "الأسبوع الماضي: ${_plural(n, zero: '$n مرة', one: 'مرة واحدة', two: 'مرتين', few: '$n مرات', many: '$n مرة', other: '$n مرة')} على شمسك.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "العداد";
  @override
  String get koppelGroepOmvormer =>
      "العاكس";
  @override
  String get koppelGroepBatterij =>
      "البطارية";
  @override
  String get koppelBatterijViaOmvormer =>
      "هل بطاريتك موصولة بالعاكس (مثل BYD)؟ فاربط العاكس، لأنه يعرض بيانات البطارية أيضًا.";
  @override
  String get koppelIpNakijken =>
      "تحقّق أيضًا من صحة عنوان IP. تجده في جهاز الراوتر أو في تطبيق الجهاز.";
  @override
  String get tKoppelAnderAntwoordt =>
      "لا يجيب، مع أن جهازك الآخر يجيب. هل هو قيد التشغيل، أم أعطاه الراوتر عنوان IP آخر؟";
  @override
  String tKoppelMetingVan(String tijd) =>
      "انتبه: بحسب ساعة الجهاز نفسه، هذه القراءة من $tijd. هل ما زال الجهاز يتلقى البيانات، وهل ساعته مضبوطة؟";
  @override
  String get koppelPoortDicht =>
      "الجهاز موجود، لكنه لا يسمح للتطبيق بالدخول. على الأرجح ما زال الربط مطفأً.";
  @override
  String get koppelNacht =>
      "الجو مظلم الآن. بعض العاكسات تنام حينها ولا تجيب. حاول مرة أخرى في النهار.";
  @override
  String get koppelStapHomeWizardV2 =>
      "لعداد P1 بواجهة API الجديدة (v2). اضغط على اختبار. ثم اضغط زر عداد P1 عندما يطلب التطبيق ذلك.";
  @override
  String get koppelDrukKnop =>
      "اضغط الآن ضغطة قصيرة على زر عداد P1. التطبيق ينتظر.";
  @override
  String get koppelKnopTeLaat =>
      "لم يُضغط الزر. اضغط على اختبار مرة أخرى.";
  @override
  String get koppelCertFout =>
      "لا يستطيع هذا الجهاز إثبات أنه عداد HomeWizard حقيقي. التطبيق لا يتواصل معه.";
  @override
  String get koppelSleutelWeg =>
      "لم يعد مسموحًا للتطبيق بقراءة عدادك. اضغط على اختبار ثم اضغط الزر مرة أخرى.";
  @override
  String get koppelStapKostal =>
      "اطلب من المركِّب تشغيل Modbus/SunSpec (TCP) في عاكس KOSTAL. اكتب هنا عنوان IP.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "المزيد عن الشراء";
  @override
  String get liveMinderZon =>
      "الألواح تنتج الآن أقل من المتوقع.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "العاكس لديك يبلّغ عن عطل. انظر في تطبيقه الخاص أو اتصل بالفني الذي ركّبه.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "ماذا ستفعل بطارية منزلية؟";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "مع بطارية سعتها $size كيلوواط ساعة: نحو ${_ltr(oneOrRange(low, high))} كيلوواط ساعة يوميًا من البطارية لبيتك خلال الأيام الـ$n القادمة.";
  @override
  String get batterijCheckGeen =>
      "في الأيام القادمة يبقى القليل جدًا من الشمس لشحن بطارية.";
  @override
  String get batterijCheckUitleg =>
      "تقدير من توقعات الطقس والاستهلاك الذي يحسب به التطبيق (90٪ قابلة للاستخدام، كفاءة 89٪). ليس نصيحة بالشراء، ولا يقول شيئًا عن مدة استرداد التكلفة.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "من الكيلومترات";
  @override
  String get autoKmVeld =>
      "الكيلومترات بين شحنتين";
  @override
  String get autoVerbruikVeld =>
      "استهلاك سيارتك (كيلوواط ساعة لكل 100 كم، يظهر على شاشة السيارة)";
  @override
  String get autoTweeAutos =>
      "سيارتان على شاحن واحد؟ اجمع ما تشحنانه معًا.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "هكذا يبدو اليوم (مثال)";
  @override
  String get voorbeeldLabel =>
      "مثال، وليس بيتك";
  @override
  String voorbeeldDag(String from, String to) =>
      "يوم مشمس. أفضل وقت لأجهزتك بين $from و$to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: شغّلها الساعة $at";
  @override
  String get voorbeeldUitleg =>
      "هكذا تبدو شاشة اليوم. بعد الإعداد يحسب التطبيق بمكانك وألواحك وأجهزتك. لا تظهر المبالغ إلا ببياناتك أنت.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "قابس ذكي (Shelly)";
  @override
  String get stekkerUitleg =>
      "شغّل جهازًا بقابس Shelly على شبكة الواي فاي الخاصة بك. فقط عندما تضغط الزر، وليس من تلقاء نفسه أبدًا. ليس للمجفف. لا تشغّل جهازًا إلا إذا كان ذلك آمنًا. يعمل فقط مع جهاز يكمل البرنامج الذي اخترته بنفسه بعد انقطاع الكهرباء. جرّب ذلك أولًا.";
  @override
  String stekkerAdres(String name) =>
      "عنوان القابس لـ$name";
  @override
  String get stekkerKnop =>
      "شغّل عبر القابس";
  @override
  String get stekkerFout =>
      "لم يستجب القابس. شغّل الجهاز بنفسك.";
  @override
  String get stekkerWachtwoord =>
      "كلمة مرور القابس (فقط إذا عيّنت واحدة)";
  @override
  String get stekkerFoutWachtwoord =>
      "القابس يطلب كلمة مرور، أو كلمة المرور خاطئة. شغّل الجهاز بنفسك.";
  @override
  String get stekkerFoutGeweigerd =>
      "القابس يرفض التشغيل: لقد حمى نفسه (قدرة زائدة أو حرارة زائدة أو خلل في الجهد). الجهاز ليس قيد التشغيل.";
  @override
  String stekkerTimer(int minutes) =>
      "القابس يعمل، لكن مؤقّتًا في القابس سيطفئه تلقائيًا بعد $minutes دقيقة. إذا كان برنامجك يستغرق وقتًا أطول، فأوقف هذا المؤقّت في تطبيق Shelly.";
  @override
  String get stekkerFoutHttps =>
      "هذا القابس يتواصل بشكل آمن فقط (HTTPS، مثل أجهزة Shelly الجديدة). لا يستطيع التطبيق ذلك بعد على iPhone وiPad. شغّل الجهاز بنفسك.";
  @override
  String get stekkerFoutAnder =>
      "يجيب على هذا العنوان جهاز مختلف عن السابق. لم يتم تشغيل أي شيء. إذا كان هذا قابسك الجديد، فأدخل العنوان مرة أخرى.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "عاكس SunSpec آخر";
  @override
  String get koppelStapSma =>
      "اطلب من المركِّب تشغيل Modbus في عاكس SMA. بعد ذلك يقرأ التطبيق بدون كلمة مرور. اكتب هنا عنوان IP.";
  @override
  String get koppelStapSolarEdge =>
      "اطلب من المركِّب تشغيل Modbus TCP في عاكس SolarEdge؛ هذا يعمل فقط عبر كابل شبكة. يمكن لجهاز واحد فقط أن يتصل في كل مرة. يجرّب التطبيق المنفذين 1502 و502 بنفسه.";
  @override
  String get koppelStapSunSpec =>
      "اطلب من المركِّب تشغيل Modbus TCP ‏(SunSpec). قل له إن التطبيق يقرأ فقط.";
  @override
  String get koppelStapVictron =>
      "على شاشة Victron GX: \u2066Settings\u2069 ← \u2066Integrations\u2069 ← \u2066Modbus TCP Server\u2069 ← تشغيل. اختر القراءة فقط إن أمكنك ذلك.";
  @override
  String get koppelStapZendure =>
      "في تطبيق Zendure أضف HEMS ثم أغلقه مرة أخرى. بذلك تعمل الواجهة المحلية (API).";
  @override
  String koppelGeluktBatterij(int pct) =>
      "تم: بطاريتك ممتلئة الآن بنسبة ${percent(pct)}.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "ستمتلئ بطاريتك نحو $tijd؛ شغّل أجهزتك بعد ذلك.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "اربط عدّادك أو العاكس";
  @override
  String get koppelIntro =>
      "هل في شبكة الواي فاي عندك عدّاد ذكي أو عاكس؟ عندها يعرض التطبيق ما تنتجه فعلًا الآن. قراءة فقط، وفي البيت فقط.";
  @override
  String get koppelZoeken =>
      "جارٍ البحث عن عدّادات تُعلن عن نفسها في الواي فاي…";
  @override
  String get koppelZoekOpnieuw =>
      "ابحث مرة أخرى";
  @override
  String get koppelNietsGevonden =>
      "لم يُعلن أي عدّاد عن نفسه في الواي فاي. معظم العلامات لا تفعل ذلك: اختر العلامة التجارية أدناه.";
  @override
  String get koppelKiesMerk =>
      "أو اختر العلامة التجارية";
  @override
  String get koppelIpAdres =>
      "عنوان IP";
  @override
  String get koppelIpHulp =>
      "تجده في تطبيق الراوتر أو على الشاشة الصغيرة للجهاز. يبدو مثل 192.168.1.23.";
  @override
  String get koppelTest =>
      "اختبار";
  @override
  String get koppelBewaar =>
      "حفظ";
  @override
  String get koppelOntkoppel =>
      "إلغاء الربط";
  @override
  String koppelLaatstGezien(String tijd) =>
      "آخر ظهور $tijd";
  @override
  String get koppelNogNietGezien =>
      "لم يظهر بعد";
  @override
  String koppelGeluktTerug(String kw) =>
      "تم: يقول عدّادك إنك تُصدّر الآن ${_ltr('$kw\u00A0kW')} إلى الشبكة.";
  @override
  String get koppelStapHomeAssistant =>
      "في Home Assistant، أنشئ رمز وصول طويل الأمد من ملفك الشخصي ← الأمان والصقه أدناه. اكتب عنوان IP لـ Home Assistant لديك (المنفذ 8123). يقرأ التطبيق الشبكة والألواح والبطارية كما تعرفها لوحة الطاقة لديك. والأفضل أن تنشئ لذلك مستخدمًا منفصلًا بدون صلاحيات إدارية.";
  @override
  String get koppelStapYouless =>
      "اكتب عنوان IP لجهاز YouLess؛ ستجده في الراوتر. يقرأ التطبيق القدرة من YouLess نفسه، بدون سحابة. هل عليه كلمة مرور؟ إذن لا يستطيع التطبيق قراءته، لأنه لا يسجّل الدخول. اترك كلمة المرور مفعّلة.";
  @override
  String get koppelStapEsphome =>
      "اكتب عنوان IP لجهاز SlimmeLezer أو قارئ P1 آخر يعمل بـ ESPHome. يجب أن يكون خادم الويب في ESPHome مفعّلًا؛ وهو مفعّل افتراضيًا في SlimmeLezer. يقرأ التطبيق القدرة فقط.";
  @override
  String get koppelStapPowerfox =>
      "اكتب عنوان IP لجهاز poweropti، وأدناه معرّف الجهاز المكتوب على الملصق. الربط المحلي يعمل فقط مع خدمة powerfox PRO المدفوعة والبرنامج الثابت v2.02.07 أو أحدث.";
  @override
  String get koppelStapWattwaechter =>
      "اكتب عنوان IP لجهاز WattWächter. هل فعّلت أمان API؟ إذن الصق أدناه رمز القراءة من Einstellungen → API-Sicherheit. إن لم يُظهر أي قدرة، فافتح أولًا قفل رمز PIN لعدّادك.";
  @override
  String get koppelStapSmaMeter =>
      "اكتب عنوان IP لجهاز SMA Energy Meter أو Sunny Home Manager. يرسل العدّاد قراءاته بنفسه إلى شبكتك؛ ويجب أن يسمح الراوتر بمرور multicast.";
  @override
  String get koppelStapFritz =>
      "اكتب عنوان IP لجهاز FRITZ!Box (عادةً 192.168.178.1) ومستخدم FRITZ!Box لديه صلاحية Smart Home؛ والأفضل أن تنشئ لذلك مستخدمًا منفصلًا. يقرأ التطبيق فقط ما يقيسه FRITZ!Smart Energy 250.";
  @override
  String get koppelStapTasmota =>
      "اكتب عنوان IP لجهاز Tasmota. للمقبس الذكي اترك حقل القيمة فارغًا. ولقارئ الأشعة تحت الحمراء على العدّاد اكتب الاسم من السكربت، مثلًا SML.Power_curr. إن كانت هناك كلمة مرور للويب فأدخلها.";
  @override
  String get koppelStapGoodwe =>
      "شغّل Modbus TCP بنفسك في تطبيق SEMS+؛ يجب أن يكون العاكس متصلاً بالإنترنت. إذا لم ينجح ذلك، فاطلبه من المركِّب. اكتب هنا عنوان IP للعاكس. التطبيق يقرأ فقط.";
  @override
  String get koppelStapAnker =>
      "في تطبيق Anker، شغّل Modbus TCP في إعدادات الأطراف الثالثة (Three-Party Control). اكتب هنا عنوان IP لجهاز Solarbank أو Smart Meter. يعمل مع Solarbank Max وXE و4 E5000 Pro، ولا يعمل مع Solarbank 1 أو 2 أو 3.";
  @override
  String get koppelStapPeblar =>
      "في صفحة الويب لجهاز Peblar، أنشئ رمز وصول لواجهة API المحلية في الإعدادات المتقدمة والصقه أدناه. اكتب هنا عنوان IP للشاحن. البرنامج الثابت 1.6 أو أحدث.";
  @override
  String get koppelStapGoE =>
      "في تطبيق go-e، شغّل واجهة HTTP API v2 المحلية. اكتب هنا عنوان IP لشاحنك. يقرأ التطبيق فقط هل تشحن السيارة وبأي سرعة.";
  @override
  String get koppelStapNrgkick =>
      "في تطبيق NRGkick، شغّل واجهة API المحلية. اكتب هنا عنوان IP. إن كنت قد ضبطت اسم مستخدم وكلمة مرور للواجهة فأدخلهما.";
  @override
  String get koppelStapKebaP30 =>
      "اطلب من المركِّب تشغيل واجهة UDP بمفتاح DIP رقم DSW1.3 داخل الشاحن. اكتب هنا عنوان IP. لا تستخدم Modbus في الوقت نفسه.";
  @override
  String get koppelStapKebaP40 =>
      "في تطبيق KEBA eMobility، شغّل Modbus TCP. اكتب هنا عنوان IP لشاحنك. لا تستخدم واجهة UDP في الوقت نفسه.";
  @override
  String get koppelStapCfos =>
      "اكتب عنوان IP لجهاز cFos Power Brain. إن كانت لصفحة الويب كلمة مرور، فأدخل اسم المستخدم وكلمة المرور.";
  @override
  String get koppelStapWarp =>
      "اكتب عنوان IP لشاحن WARP. يقرأ التطبيق عدّاده المدمج؛ وشاحن WARP بدون عدّاد لا يعطي قدرة.";
  @override
  String get koppelStapSessy =>
      "اكتب عنوان IP لجهاز Sessy واسم المستخدم وكلمة المرور المطبوعين على الدونغل. يقرأ التطبيق شحنة البطارية وقدرتها.";
  @override
  String get koppelStapSessyP1 =>
      "اكتب عنوان IP لدونغل Sessy P1 واسم المستخدم وكلمة المرور المطبوعين على الدونغل. يقرأ التطبيق ما تأخذه من الشبكة وما تُصدّره إليها.";
  @override
  String get koppelStapFenecon =>
      "اكتب عنوان IP لنظام FEMS. واجهة القراءة تأتي مع FEMS. هل غيّرت كلمة مرور الضيف؟ إذن أدخل الجديدة أدناه.";
  @override
  String get koppelStapIndevolt =>
      "في تطبيق Indevolt، شغّل الواجهة المحلية (HTTP). اكتب هنا عنوان IP لبطاريتك.";
  @override
  String get koppelStapEcoflow =>
      "شغّل Modbus TCP لنظام EcoFlow STREAM، كما تشرح EcoFlow. اكتب هنا عنوان IP للوحدة الرئيسية في نظامك. التطبيق يقرأ فقط.";
  @override
  String get koppelStapBluetti =>
      "شغّل Modbus TCP في صفحة الويب لجهاز BLUETTI. اكتب هنا عنوان IP. التطبيق يقرأ فقط.";
  @override
  String get koppelStapBluettiMeter =>
      "شغّل Modbus TCP في صفحة الويب لجهاز BLUETTI S Meter. اكتب هنا عنوان IP. التطبيق يقرأ فقط.";
  @override
  String get koppelStapHomevolt =>
      "اطلب من دعم Tibber تشغيل الواجهة المحلية لجهاز Homevolt. ثم اكتب هنا عنوان IP وكلمة مرور صفحة الويب لجهاز Homevolt.";
  @override
  String get koppelWaaromInstallateur =>
      "لماذا عن طريق المركِّب؟";
  @override
  String get koppelWaaromZo =>
      "لماذا هذا ضروري؟";
  @override
  String get koppelWaaromSma =>
      "يأتي Modbus في أجهزة SMA مطفأً من المصنع. لا يمكن تشغيله إلا بتسجيل دخول المركِّب، في القائمة نفسها التي فيها إعدادات الشبكة، وتحميها SMA أيضًا برمز Grid Guard. لذلك يقوم المركِّب بذلك. بعدها يقرأ التطبيق بدون كلمة مرور.";
  @override
  String get koppelWaaromKostal =>
      "يوجد Modbus/SunSpec في الإعدادات المتقدمة لجهاز KOSTAL. هذه الإعدادات غير مفتوحة للمالك: تسجيل الدخول كمركِّب يحتاج رمز الخدمة الخاص بالمركِّب. بعدها يقرأ التطبيق بدون كلمة مرور.";
  @override
  String get koppelWaaromSolarEdge =>
      "يأتي Modbus TCP مطفأً من المصنع. يُشغَّل في SolarEdge Go، تطبيق المركِّبين، في قائمة تشغيل العاكس لأول مرة. لذلك تطلبه من المركِّب.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "من المفيد أن تعرف: عاكس SolarEdge يقبل اتصال Modbus واحدًا فقط في كل مرة، وعبر كابل شبكة فقط. إذا كانت بطارية منزلية أو مدير طاقة أو evcc أو تطبيق آخر يستخدم هذا الاتصال، فلا يمكن أن يتصل إلا واحد منهما: التطبيق أو ذلك النظام. عندها يقول التطبيق إنه لا يستطيع الوصول إلى العاكس. في هذه الحالة الأفضل أن تربط ذلك النظام (يقرأ التطبيق أيضًا evcc وHome Assistant) أو عدادًا منفصلًا، مثل P1 أو Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "المنفذ 502 الخاص بـ Modbus TCP مطفأ من المصنع في WiNet-S، وتنصح Sungrow بتشغيل ما يلزم فقط. لا تذكر Sungrow إن كان يحق للمالك فعل ذلك بنفسه؛ أما المركِّب فيستطيع.";
  @override
  String get koppelWaaromGoodwe =>
      "يُشغَّل Modbus TCP في تطبيق SEMS+. لا تذكر GoodWe إن كان ذلك ممكنًا بحساب مالك عادي. إن لم تنجح، يستطيع المركِّب فعله. التطبيق يقرأ فقط.";
  @override
  String get koppelWaaromKebaP30 =>
      "مفتاح DIP موجود داخل الشاحن. للوصول إليه يجب فتح الغلاف، وخلفه جهد الشبكة الكهربائية. هذا عمل لكهربائي مختص: لا تفتح الشاحن بنفسك.";
  @override
  String get koppelWaaromHomevolt =>
      "الواجهة المحلية لجهاز Homevolt مطفأة من المصنع. دعم Tibber وحده يستطيع تشغيلها؛ ويتحقق أولًا إن كان ذلك ممكنًا لبطاريتك. بعدها تختار أنت كلمة مرور لصفحة الويب الخاصة بجهاز Homevolt.";
  @override
  String get koppelWaaromPowerfox =>
      "لا تفتح powerfox الواجهة المحلية لجهاز poweropti إلا مع خدمة PRO المدفوعة. بدون PRO لا يستطيع التطبيق قراءة poweropti، حتى مع معرّف الجهاز الصحيح.";
  @override
  String get koppelWaaromHomeAssistant =>
      "التطبيق يقرأ فقط. برمز وصول من مستخدم منفصل بدون صلاحيات إدارية، لا يحصل التطبيق على وصول أكثر مما يحتاج. إن أردت التوقف، احذف رمز الوصول هذا أو ذلك المستخدم في Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "يخبر التطبيق بما تصدّره إلى الشبكة أو تأخذه منها الآن.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "يخبر التطبيق بما تنتجه ألواحك الآن.";
  @override
  String get koppelGroepBatterijUitleg =>
      "يخبر التطبيق بمدى امتلاء بطاريتك.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "يخبر التطبيق إن كانت سيارتك تشحن الآن.";
  @override
  String get koppelZoekMerk =>
      "ابحث عن علامتك التجارية";
  @override
  String get koppelZoekGeen =>
      "لم يتم العثور على علامة تجارية.";
  @override
  String get koppelZoekViaHub =>
      "علامتك التجارية غير موجودة؟ إن كنت تستخدم evcc أو Home Assistant فاربطه بدلًا من ذلك: فهما يقرآن علامات تجارية كثيرة أخرى.";
  @override
  String get koppelGHomeWizardVraag =>
      "هل لديك عدّاد HomeWizard أو Energy Socket؟";
  @override
  String get koppelGHomeWizardUitleg =>
      "لا يستطيع التطبيق قراءة أجهزة HomeWizard مباشرةً. هل تقرأ جهاز HomeWizard بالفعل في Home Assistant أو evcc الخاص بك؟ إذن اربطه: فالتطبيق يقرأ عدّادك من هناك.";
  @override
  String get koppelGHomeWizardAndere =>
      "أو اربط قارئ P1 آخر يعرفه التطبيق:";
  @override
  String get koppelKlaarToken =>
      "جهّز: عنوان IP ورمز وصول.";
  @override
  String get koppelKlaarWachtwoord =>
      "جهّز: عنوان IP وكلمة المرور.";
  @override
  String get koppelKlaarLogin =>
      "جهّز: عنوان IP واسم المستخدم وكلمة المرور.";
  @override
  String get koppelKlaarApparaatId =>
      "جهّز: عنوان IP ومعرّف الجهاز المكتوب على الملصق.";
  @override
  String get koppelVraagModbusAan =>
      "اسأل المركِّب إن كان Modbus TCP مشغَّلًا.";
  @override
  String get koppelSolarEdgeBezet =>
      "هل يستخدم نظام آخر اتصال Modbus بالفعل؟ جهاز SolarEdge يقبل اتصالًا واحدًا فقط في كل مرة، وعبر كابل شبكة فقط.";
  @override
  String get koppelStapKostalKsem =>
      "في صفحة الويب لجهاز KOSTAL Smart Energy Meter، فعّل «TCP Slave» لـ Modbus واحفظ الإعدادات. إن لم تنجح، اسأل المركِّب. اكتب هنا عنوان IP لجهاز KSEM. التطبيق يقرأ فقط. اترك تشفير Modbus (TLS) متوقفًا؛ يقرأ التطبيق عبر المنفذ 502.";
  @override
  String get koppelStapNeurio =>
      "اكتب عنوان IP لحساس Neurio أو جهاز Generac PWRview؛ ستجده في الراوتر. يقرأ التطبيق الحساس داخل شبكتك، بدون حساب.";
  @override
  String get koppelStapSolakon =>
      "يجب أن يكون Solakon ONE في شبكتك، مع تشغيل Modbus TCP. اكتب هنا عنوان IP له؛ ستجده في الراوتر. لا يرى التطبيق الشبكة الكهربائية إلا إذا كان عدّاد من Solakon موصولًا. التطبيق يقرأ فقط.";
  @override
  String get koppelStapSunEnergyXt =>
      "في تطبيق SunEnergyXT، شغّل الوضع المحلي لبطاريتك. اكتب هنا عنوان IP لبطاريتك؛ ستجده في تطبيق SunEnergyXT. التطبيق يستمع فقط ولا يرسل شيئًا إلى البطارية. قد يستغرق الاختبار حتى 11 ثانية. ما دام الوضع المحلي مشغّلًا، لا يستطيع تطبيق SunEnergyXT التحكم في البطارية، وتُحظر تغييرات الاستراتيجية عبر السحابة. لإلغاء ذلك، أوقف الوضع المحلي مرة أخرى.";
  @override
  String get koppelLoginFout =>
      "الجهاز لا يقبل كلمة المرور أو الرمز. تحقّق منها واكتبها مرة أخرى ثم اضغط على اختبار.";
  @override
  String get koppelFritzGeblokkeerd =>
      "يحظر FRITZ!Box تسجيل الدخول لبعض الوقت بعد كلمة مرور خاطئة. انتظر بضع دقائق، وتحقّق من كلمة المرور ثم اضغط على اختبار.";
  @override
  String get koppelFritzStrooilicht =>
      "يرى FRITZ!Smart Energy 250 ضوءًا شاردًا. تحقّق من أنه مثبّت باستقامة وبإحكام على المنفذ البصري للعدّاد.";
  @override
  String get koppelFritzGeenWaarden =>
      "لا يتلقى FRITZ!Smart Energy 250 الآن أي قيم من عدّادك. هل هو على المنفذ البصري للعدّاد؟ حاول مرة أخرى بعد دقيقة.";
  @override
  String get koppelSolakonMeter =>
      "عدّاد Solakon أو مِلقط تيار موصول";
  @override
  String get koppelStekkerVraag =>
      "ما الموصول بهذا المقبس؟ يستخدم التطبيق المقبس فقط للوحات الشمسية على الشرفة، ولا يعدّه أبدًا وصلتك بالشبكة.";
  @override
  String get koppelStekkerBalkon =>
      "لوحات شمسية على الشرفة";
  @override
  String get koppelStekkerAnders =>
      "شيء آخر";
  @override
  String get koppelSunEnergyXtLokaal =>
      "من المفيد أن تعرف: ما دام الوضع المحلي مشغّلًا، لن تستطيع التحكم في البطارية من تطبيق SunEnergyXT. إذا أوقفت الوضع المحلي مرة أخرى، تستطيع ذلك من جديد، لكن عندها لا يستطيع هذا التطبيق قراءة البطارية.";
  @override
  String get koppelStapMennekes =>
      "اطلب من المركِّب تشغيل خادم Modbus TCP لأنظمة إدارة الطاقة في شاحنك. اكتب هنا عنوان IP لشاحنك. يعمل مع AMTRON 4You 500 و4Business 700. التطبيق يقرأ فقط.";
  @override
  String get koppelWaaromMennekes =>
      "حسب الدليل المختصر من MENNEKES، لا يجوز تشغيل خادم Modbus TCP في الشاحن إلا لكهربائي مختص. لهذا تطلب ذلك من المركِّب.";
  @override
  String get koppelStapSolarAssistant =>
      "تحتاج واجهة API المحلية في SolarAssistant إلى كلمة مرور محلية: عيّنها في «Configuration → Configure local access». اكتب هنا عنوان IP لجهاز SolarAssistant والصق أدناه رمز وصول من جهاز SolarAssistant. التطبيق يقرأ فقط.";
  @override
  String get koppelStapSunStrong =>
      "اكتب هنا عنوان IP لجهاز PVS5 أو PVS6؛ ستجده في الراوتر. اكتب أدناه الرقم التسلسلي لجهاز PVS؛ تجده في تطبيق SunStrong Connect أو على الملصق. يلزم برنامج ثابت 2025.06 أو أحدث في PVS6، و2025.11 أو أحدث في PVS5. التطبيق يقرأ فقط.";
  @override
  String get koppelWaaromSunStrong =>
      "تشتق SunStrong كلمة مرور واجهة API المحلية لجهاز PVS من رقمه التسلسلي. يحسبها التطبيق بنفسه من الرقم التسلسلي ولا يعرضها أبدًا. تبقى كلمة المرور هذه فقط على هذا الهاتف، في مخزنه الآمن؛ أما الرقم التسلسلي فلا.";
  @override
  String get koppelStapBosch =>
      "يعمل مع K 40 RF (MX400) من Bosch وBuderus وIVT، برنامج ثابت 15.00.01 أو أحدث. اكتب هنا عنوان IP للبوابة؛ ستجده في الراوتر. اكتب أدناه Login وPass من ملصق البوابة. اضغط معًا لمدة ثانية واحدة على زرّي WLAN وWireless في البوابة (تومض الأضواء بالأزرق) ثم اضغط على اختبار خلال 5 دقائق. التطبيق يقرأ فقط.";
  @override
  String get koppelWaaromBosch =>
      "تطلب Bosch مرة واحدة Login وPass من الملصق وضغطة على الزرين: هكذا تُظهر أنك تصل إلى البوابة. يستخدم التطبيق كلمة مرور الملصق مرة واحدة للحصول على رمز وصول ولا يحفظها. يبقى رمز الوصول فقط على هذا الهاتف، في مخزنه الآمن.";
  @override
  String get koppelKlaarSerienummer =>
      "جهّز: عنوان IP والرقم التسلسلي لجهاز PVS.";
  @override
  String get koppelKlaarLabel =>
      "جهّز: عنوان IP وLogin وPass من ملصق البوابة. ستضغط أيضًا على زرين في البوابة.";
  @override
  String get koppelSerienummer =>
      "الرقم التسلسلي";
  @override
  String get koppelLabelLogin =>
      "Login (الملصق)";
  @override
  String get koppelLabelPass =>
      "Pass (الملصق)";
  @override
  String get koppelDrukKnoppen =>
      "اضغط الآن معًا لمدة ثانية واحدة على زرّي WLAN وWireless في البوابة. التطبيق ينتظر.";
  @override
  String get koppelKnoppenTeLaat =>
      "لم يُضغط الزران. اضغط على اختبار مرة أخرى.";
  @override
  String get koppelCertAnders =>
      "يعرض هذا الجهاز شهادة مختلفة عن المرة الأولى. لذلك لا يتصل به التطبيق. هل استبدلت الجهاز؟ ألغِ الربط ثم اربطه من جديد.";
  @override
  String get koppelGroepWarmtepomp =>
      "المضخة الحرارية";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "يخبر التطبيق بما تستهلكه مضختك الحرارية الآن وبمدى سخونة سخان الماء.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "تم: تستهلك مضختك الحرارية الآن ${_ltr('$kw\u00A0kW')}.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "تم: حرارة الماء في سخان الماء الآن ${_ltr('$graden\u00A0°C')}.";
  @override
  String get koppelGroepCloud =>
      "عبر الإنترنت، بمفتاحك الخاص";
  @override
  String get koppelGroepCloudUitleg =>
      "للعلامات التي لا يستطيع التطبيق قراءتها في شبكة الواي فاي لديك، أو عندما لا ينجح ذلك. تنشئ المفتاح بنفسك في حسابك لدى العلامة.";
  @override
  String get koppelWerktViaInternet =>
      "يعمل عبر الإنترنت: يقرأ التطبيق خادم العلامة، لا الجهاز في شبكة الواي فاي لديك.";
  @override
  String get koppelStapFoxEss =>
      "سجّل الدخول إلى Fox ESS Cloud. في مركزك الشخصي، ضمن إدارة API، أنشئ مفتاح API. اختر أدناه الخادم الذي تسجّل الدخول إليه والصق المفتاح. التطبيق يقرأ فقط، مرة واحدة في الدقيقة على الأكثر.";
  @override
  String get koppelStapSenec =>
      "سجّل الدخول إلى developer.senec.com بحسابك في SENEC. اشترك هناك في منتج؛ فتحصل على مفتاح اشتراك. الصقه أدناه. التطبيق يقرأ فقط، مرة واحدة في الدقيقة على الأكثر.";
  @override
  String get koppelStapVictronVrm =>
      "ألا ينجح الربط مع جهاز GX في شبكة الواي فاي، أو لست في البيت؟ أنشئ إذن access token في VRM والصقه أدناه. التطبيق يقرأ فقط، مرة واحدة في الدقيقة على الأكثر.";
  @override
  String koppelWaaromCloud(String merk) =>
      "تنتقل البيانات من خادم ${_ltr(merk)} مباشرة إلى هذا الهاتف، بمفتاحك الخاص. لا يوجد أي خادم لنا في الوسط. يبقى المفتاح على هذا الهاتف فقط، في مخزنه الآمن. أتريد التوقف؟ ألغِ الربط هنا، أو احذف المفتاح في حسابك لدى ${_ltr(merk)}.";
  @override
  String koppelKlaarCloud(String merk) =>
      "جهّز: مفتاحًا تنشئه بنفسك في حسابك لدى ${_ltr(merk)}.";
  @override
  String get koppelCloudSleutel =>
      "مفتاحك الخاص";
  @override
  String get koppelKiesInstallatie =>
      "لديك أكثر من منشأة في VRM. اختر أدناه أيها يقرأ التطبيق؛ وسيُختبر فورًا.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "المفتاح لا يعمل (لم يعد يعمل). أنشئ مفتاحًا جديدًا في حسابك لدى ${_ltr(merk)}، والصقه هنا واضغط «اختبار».";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "سيحلّ ${_ltr(nieuw)} محلّ ${_ltr(oud)}. يقرأ التطبيق جهازًا واحدًا من كل نوع.";
  @override
  String get koppelAdresKloptNiet =>
      "هذا العنوان غير صحيح. شكله مثل ${_ltr('192.168.1.23')}.";
  @override
  String koppelCloudLeeg(String merk) =>
      "مفتاحك يعمل، لكن لا يوجد نظام في حسابك لدى ${_ltr(merk)}. أنشئ المفتاح في الحساب الذي تتبع له منشأتك.";
  @override
  String get koppelFoxServerNakijken =>
      "هل اخترت في الأعلى الخادم الذي تسجّل الدخول إليه؟";
  @override
  String get koppelViaInternetKort =>
      "عبر الإنترنت";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "حُذف المفتاح من هذا الهاتف. احذفه أيضًا من حسابك لدى ${_ltr(merk)}.";
  @override
  String get koppelOntkoppelVraag =>
      "إلغاء الربط؟";
  @override
  String get koppelOntkoppelUitleg =>
      "يتوقف التطبيق عن القراءة ويحذف المفتاح أو كلمة المرور من هذا الهاتف. يمكنك الربط مرة أخرى لاحقًا.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "يتوقف التطبيق عن القراءة. يمكنك الربط مرة أخرى لاحقًا.";
  @override
  String get koppelToonSleutel =>
      "إظهار النص";
  @override
  String get koppelVerbergSleutel =>
      "إخفاء النص";
  @override
  String get koppelOpslaanVraag =>
      "نجح الاختبار. هل تريد حفظ هذا الجهاز قبل الرجوع؟";
  @override
  String koppelGekoppeld(String label) =>
      "تم الربط: ${_ltr(label)}. يعرض التطبيق الآن قياساتك الحقيقية.";
  @override
  String get koppelTestBezig =>
      "جارٍ الاختبار…";
  @override
  String get koppelNietOpIphone =>
      "هذه العلامة لا تعمل على iPhone بعد. لا يقرؤها التطبيق هنا.";
  @override
  String get koppelIntroCloud =>
      "اربط عدّادك أو عاكسك أو بطاريتك أو شاحن سيارتك أو مضخة الحرارة. عندها يعرض التطبيق ما تنتجه وتستهلكه فعلًا الآن. التطبيق يقرأ فقط: معظم العلامات داخل الواي فاي عندك، وبعضها عبر الإنترنت بمفتاحك الخاص.";
  @override
  String get koppelProefUitlegCloud =>
      "جديد: التطبيق يقرأ فقط، داخل شبكة الواي فاي الخاصة بك أو عبر الإنترنت بمفتاحك الخاص. تقرير الاختبار يساعدنا.";
  @override
  String get koppelSerienummerKort =>
      "اكتب الرقم التسلسلي الكامل لجهاز PVS كما على الملصق.";
  @override
  String get koppelGekoppeldKort =>
      "مربوط";
  @override
  String koppelGeluktWatt(String w) =>
      "تم: يعرض عدّادك الآن ${_ltr('$w\u00A0W')}.";
  @override
  String koppelZoekAantal(int n) =>
      "العلامات التي وُجدت: ${_ltr('$n')}";
  @override
  String get koppelCloudNietBereikbaar =>
      "خادم العلامة لا يردّ الآن. هل لديك إنترنت؟ حاول مرة أخرى بعد بضع دقائق.";
  @override
  String get onlineApparaatCloud =>
      "جهازك المرتبط، عبر خادم العلامة";
  @override
  String get onlineStuurtSleutel =>
      "أُرسل: مفتاحك الخاص لتلك العلامة. عاد: قياسات جهازك.";
  @override
  String get eigenPrijsTitel =>
      "سعر الكهرباء الخاص بك";
  @override
  String get eigenPrijsNiet =>
      "بحسابك الخاص في Tibber";
  @override
  String get eigenPrijsUitleg =>
      "هل لديك عقد ديناميكي مع Tibber؟ سجّل الدخول إذن بحسابك الخاص في Tibber. يخطط التطبيق عندها بسعرك الخاص لكل ربع ساعة، شاملًا كل شيء. هذه نسخة تجريبية، في نسخ الاختبار فقط.";
  @override
  String get eigenPrijsWaarom =>
      "لماذا؟";
  @override
  String get eigenPrijsWaaromTekst =>
      "تنتقل الأسعار من Tibber مباشرة إلى هذا الهاتف. لا يوجد أي خادم لنا بينهما. تبقى بيانات تسجيل دخولك مشفّرة على هذا الهاتف. تريد التوقف؟ اضغط هنا على قطع الاتصال: يحذف التطبيق عندها بيانات تسجيل دخولك وأسعارك. إذا شغّلت النسخ الاحتياطي المشفّر لمفاتيح الربط، تدخل بيانات تسجيل دخولك النسخة الاحتياطية مشفّرة بعبارة المرور الخاصة بك. لسحب إذنك بالكامل، افعل ذلك في حسابك على Tibber.";
  @override
  String get eigenPrijsInloggen =>
      "تسجيل الدخول إلى Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "بعد تسجيل الدخول تصل إلى صفحة من SunMoment. انسخ عنوان تلك الصفحة والصقه هنا.";
  @override
  String get eigenPrijsPlakVeld =>
      "العنوان بعد تسجيل الدخول";
  @override
  String get eigenPrijsKoppel =>
      "ربط";
  @override
  String get eigenPrijsGekoppeld =>
      "تم الربط. يخطط التطبيق بسعرك الخاص.";
  @override
  String get eigenPrijsBron =>
      "المصدر: Tibber (عقدك الخاص)";
  @override
  String get eigenPrijsOntkoppel =>
      "قطع الاتصال";
  @override
  String get eigenPrijsOpnieuw =>
      "سجّل الدخول إلى Tibber مجددًا لتواصل استخدام سعرك الخاص.";
  @override
  String get eigenPrijsFout =>
      "لم ينجح الربط. سجّل الدخول مجددًا والصق العنوان الجديد.";
  @override
  String get eigenPrijsKiesHuis =>
      "أي منزل؟";
  @override
  String get eigenPrijsGeenHuis =>
      "لا يوجد أي منزل في حسابك على Tibber.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "سعرك الخاص سالب ${isToday ? "اليوم" : "غدًا"} من ${_ltr(van)} إلى ${_ltr(tot)}: تحصل حينها على مال مقابل الكهرباء التي تستخدمها. ما يجب تشغيله على أي حال، شغّله حينها.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "سعرك الخاص سالب الآن، حتى ${_ltr(tot)}: تحصل على مال مقابل الكهرباء التي تستخدمها. ما يجب تشغيله على أي حال، شغّله الآن.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "أسعارك معروفة حتى $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "أسعارك لليوم معروفة. أسعار الغد تصل عادةً خلال فترة بعد الظهر.";
  @override
  String get eigenPrijsBekendMorgen =>
      "أسعارك لليوم والغد معروفة.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "لم تصل أي أسعار من Tibber بعد. سيحاول التطبيق مرة أخرى لاحقًا.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "سعرك على Tibber بعملة $munt. لا يدعم التطبيق هذه العملة بعد، لذا يخطط دون سعرك الخاص.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "سعرك على Tibber بعملة $munt، لكن التطبيق يحسب هنا بعملة $hier. لذا يخطط دون سعرك الخاص.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "هذا ليس العنوان الذي يظهر بعد تسجيل الدخول. انسخ عنوان صفحة SunMoment والصقه هنا.";
  @override
  String get eigenPrijsGeweigerd =>
      "لم تمنح Tibber الإذن. لم يُربط شيء.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "لا يمكن الوصول إلى Tibber الآن. حاول مرة أخرى بعد قليل بالعنوان نفسه.";
  @override
  String get eigenPrijsPlakken =>
      "لصق";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "قطع الاتصال؟";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "يحذف التطبيق بيانات تسجيل دخولك إلى Tibber وأسعارك من هذا الهاتف. بعد ذلك يخطط مجددًا دون سعرك الخاص.";
  @override
  String thuisPrijsNiet(String bron) =>
      "بالأسعار من $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "المصدر: $bron (في بيتك)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "خطّط بالأسعار من $bron";
  @override
  String get thuisPrijsVoor =>
      "يخطط التطبيق عندها بهذه الأسعار، لا بأسعار الساعات التي يجلبها بنفسه.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "يقرأ التطبيق أسعار الكهرباء لديك في شبكة الواي فاي الخاصة بك، مباشرةً من $bron. تبقى على هذا الهاتف. يأخذ التطبيق السعر كما يعطيه $bron. هل الضرائب والهامش غير مشمولة؟ إذن لا تشملها المبالغ في التطبيق أيضًا.";
  @override
  String thuisPrijsLezen(String bron) =>
      "يطلب التطبيق الأسعار من $bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "لا يعطي $bron أسعارًا. اضبط هناك أولًا سعر الكهرباء لديك.";
  @override
  String thuisPrijsVast(String bron) =>
      "السعر في $bron هو نفسه طوال اليوم. لذا لا يهم من ناحية السعر متى تشغّل شيئًا.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "يطلب $bron كلمة مرور. لذلك لا يستطيع التطبيق قراءة الأسعار.";
  @override
  String thuisPrijsBereik(String bron) =>
      "لا يمكن الوصول إلى $bron الآن. لا يستطيع التطبيق قراءة الأسعار إلا في البيت، على شبكة الواي فاي الخاصة بك.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "لا يستطيع التطبيق قراءة الرد من $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "يعطي $bron الأسعار بعملة $munt. لا يستطيع التطبيق التخطيط بهذه العملة.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "يعطي $bron الأسعار بعملة $munt، لكن التطبيق يحسب هنا بعملة $hier. تحقق من أن العملة في $bron صحيحة.";
  @override
  String get thuisPrijsDagNiet =>
      "أسعار هذا اليوم ليست على هذا الهاتف بعد.";
  @override
  String get thuisPrijsOpen =>
      "افتح التطبيق في البيت، على شبكة الواي فاي الخاصة بك. عندها يجلبها.";
  @override
  String get onlineEigenPrijs =>
      "سعر الكهرباء الخاص بك، لدى Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "أُرسل: بيانات تسجيل دخولك إلى Tibber. عاد: أسعارك الخاصة.";
  @override
  String get onlineViaInternet =>
      "الجهاز الذي ربطته عبر الإنترنت بمفتاحك الخاص يظهر في هذه القائمة.";
  @override
  String get koppelGroepLaadpaal =>
      "شاحن السيارة";
  @override
  String koppelGeluktLaden(String kw) =>
      "تم: شاحنك يشحن الآن بقدرة ${_ltr('$kw\u00A0kW')}.";
  @override
  String get koppelSleutel =>
      "رمز الوصول";
  @override
  String get koppelSleutelHulp =>
      "يبقى على هذا الهاتف فقط، في مخزنه الآمن.";
  @override
  String get koppelApparaatId =>
      "معرّف الجهاز";
  @override
  String get koppelWachtwoord =>
      "كلمة المرور";
  @override
  String get koppelWachtwoordAlsAan =>
      "كلمة المرور (فقط إن كانت مفعّلة)";
  @override
  String get koppelGebruiker =>
      "اسم المستخدم";
  @override
  String get koppelMeetwaarde =>
      "القيمة";
  @override
  String get koppelMeetwaardeHulp =>
      "فارغ للمقبس الذكي. لقارئ العدّاد مثلًا SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "أدخل المفتاح أو كلمة المرور أولًا.";
  @override
  String koppelGeluktAf(String kw) =>
      "تم: يقول عدّادك إنك تأخذ الآن ${_ltr('$kw\u00A0kW')} من الشبكة.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "تم: يقول العاكس إن ألواحك تعطي الآن ${_ltr('$kw\u00A0kW')}.";
  @override
  String get koppelGelukt =>
      "تم: الجهاز يستجيب.";
  @override
  String get koppelStapHomeWizard =>
      "شغّل الواجهة البرمجية المحلية (API) لعدّاد P1 في تطبيق HomeWizard.";
  @override
  String get koppelStapFronius =>
      "عندك Fronius GEN24؟ افتح صفحة الويب للعاكس، واذهب إلى الاتصال ← Solar API وشغّلها. إن لم ينجح ذلك فاسأل المركِّب.";
  @override
  String get koppelApiUit =>
      "الواجهة البرمجية المحلية ما زالت متوقفة.";
  @override
  String get koppelNietBereikbaar =>
      "لا يمكن الوصول إليه. هل أنت في البيت على شبكة الواي فاي؟";
  @override
  String get koppelToestemming =>
      "هل يُسمح للتطبيق باستخدام شبكة بيتك؟ شغّل الشبكة المحلية في الإعدادات ← SunMoment.";
  @override
  String get koppelOnbekend =>
      "يعطي هذا الجهاز ردًّا لا يعرفه التطبيق. هل العلامة التجارية التي اخترتها صحيحة؟ إذن أرسل إلينا تقرير الاختبار أدناه.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'يطلب هذا الجهاز كلمة مرور. التطبيق لا يسجّل الدخول، لذلك لا يستطيع قراءته حاليًا.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'يطلب هذا الجهاز كلمة مرور أو رمزًا. أدخله في الأسفل ثم اضغط على اختبار مرة أخرى.';
  @override
  String get amKoppelBezet =>
      'الجهاز يستجيب، لكن تطبيقات أخرى تقرؤه الآن. حاول مرة أخرى بعد دقيقة.';
  @override
  String get amKoppelMeterPin =>
      'لا يتلقى WattWächter بعد قيمة القدرة من عدّادك. هل هو على المنفذ البصري للعدّاد؟ إن لم يُعطِ شيئًا بعد، فافتح أولًا رمز PIN لعدّادك.';
  @override
  String get amKoppelEsphomeNamen =>
      'لا يحتوي قارئ ESPHome لديك على مستشعرات باسم «Power Consumed» و«Power Produced». يقرأ التطبيق هذين الاسمين فقط، كما هما في SlimmeLezer.';
  @override
  String get amKoppelLocalNaam =>
      'ألا ينجح الاسم؟ اكتب إذن عنوان IP؛ تجده في الراوتر لديك.';
  @override
  String get amKoppelShellyGeenEm =>
      'لا يحتوي جهاز Shelly هذا على عدّاد طاقة يقرؤه التطبيق. يقرأ التطبيق Shelly EM أو 3EM أو Pro 3EM أو Pro EM أو EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'الجهاز يستجيب، لكنه لا يتلقى الآن بيانات من عدّادك. هل هو موصول جيدًا بمنفذ العدّاد؟ حاول مرة أخرى بعد دقيقة.';
  @override
  String get amKoppelHaGeenSensoren =>
      'يستجيب Home Assistant، لكن لوحة الطاقة لديك لا تعرف بعد الشبكة أو الألواح أو البطارية. اضبطها هناك ثم اضغط على اختبار مرة أخرى.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'لا يجد التطبيق هذه القيمة في جهاز Tasmota لديك. لكنه يعطي: $paden. اكتب واحدة منها في حقل القيمة.';
  @override
  String get koppelGeenThuisAdres =>
      "هذا ليس عنوانًا في شبكة الواي فاي الخاصة بك. لا يرسل التطبيق شيئًا إليه.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "الأجهزة المنزلية عبر Home Connect (تجريبي)";
  @override
  String get hcUitleg =>
      "لأجهزة Bosch وSiemens وNeff وGaggenau وConstructa. يرى التطبيق متى تنتهي غسالتك أو مجففك أو غسالة الصحون.";
  @override
  String get hcWaarom =>
      "تسجّل الدخول في صفحة Home Connect نفسها، في متصفحك. لا يرى التطبيق كلمة مرورك أبدًا. يبقى المفتاح على هذا الهاتف. فقط إذا شغّلت النسخ الاحتياطي المشفّر لمفاتيح الأجهزة، يدخل النسخة الاحتياطية مشفّرًا بعبارة المرور الخاصة بك. لا يشغّل التطبيق شيئًا إلا عندما تنقر أنت.";
  @override
  String get hcKoppel =>
      "اربط Home Connect";
  @override
  String get hcCodeUitleg =>
      "سجّل الدخول في صفحة Home Connect. هل تطلب رمزًا؟ اكتب إذن هذا الرمز:";
  @override
  String get hcOpenPagina =>
      "افتح الصفحة";
  @override
  String get hcKopieerCode =>
      "انسخ الرمز";
  @override
  String get hcWachten =>
      "بانتظار تسجيل دخولك…";
  @override
  String get hcVerlopen =>
      "انتهت صلاحية الرمز. حاول مرة أخرى.";
  @override
  String get hcGeweigerd =>
      "لم تعطِ الإذن. لم يُربط شيء.";
  @override
  String get hcGekoppeld =>
      "تم الربط مع Home Connect.";
  @override
  String get hcGeenMachines =>
      "لا يعرض Home Connect أي غسالة أو مجفف أو غسالة صحون.";
  @override
  String get hcKiesMachine =>
      "أي جهاز هذا؟";
  @override
  String get hcNietGekozen =>
      "لم يُختر بعد. اضغط للاختيار.";
  @override
  String get hcOntkoppelVraag =>
      "يُحذف مفتاح Home Connect من هذا الهاتف. لن تلاحظ أجهزتك شيئًا. يبقى الإذن الذي منحته قائمًا لدى Home Connect إلى أن تسحبه هناك.";
  @override
  String hcKlaarOm(String tijd) =>
      "ينتهي عند $tijd (حسب جهازك)";
  @override
  String hcStartOm(String tijd) =>
      "يبدأ عند $tijd (حسب جهازك)";
  @override
  String hcNaAdvies(String duur) =>
      "هذا متأخر عن وقت النصيحة بـ $duur.";
  @override
  String hcVoorAdvies(String duur) =>
      "هذا أبكر من وقت النصيحة بـ $duur.";
  @override
  String get hcZoalsAdvies =>
      "هذا هو وقت النصيحة تمامًا.";
  @override
  String get hcGeenEindtijd =>
      "ليس لجهازك وقت انتهاء بعد.";
  @override
  String hcZetEindtijd(String tijd) =>
      "اضبط وقت الانتهاء على $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "اضبط وقت البدء على $tijd";
  @override
  String get hcBevestigTitel =>
      "ضبط الجهاز؟";
  @override
  String hcBevestigEind(String tijd) =>
      "يبدأ جهازك البرنامج المختار لاحقًا وينتهي عند $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "تبدأ غسالة الصحون البرنامج المختار عند $tijd.";
  @override
  String get hcInstellen =>
      "اضبط";
  @override
  String get hcNietVerbonden =>
      "جهازك غير متصل بـ Home Connect الآن.";
  @override
  String get hcBedieningUit =>
      "شغّل التحكم عن بُعد على الجهاز.";
  @override
  String get hcStartUit =>
      "شغّل البدء عن بُعد على الجهاز. يبقى مفعّلًا نحو 24\u00A0ساعة.";
  @override
  String get hcLokaalBezig =>
      "هناك من يستخدم أزرار الجهاز الآن. حاول بعد قليل.";
  @override
  String get hcNietKlaar =>
      "جهازك ليس جاهزًا للبدء. شغّله وأغلق الباب.";
  @override
  String get hcGeenProgramma =>
      "اختر أولًا برنامجًا على الجهاز.";
  @override
  String get hcGelukt =>
      "تم. جهازك مضبوط.";
  @override
  String hcFout(String tekst) =>
      "يُبلغ Home Connect: $tekst";
  @override
  String get hcNietBereikbaar =>
      "لا يمكن الوصول إلى Home Connect الآن. حاول لاحقًا.";
  @override
  String get hcOpnieuwKoppelen =>
      "الربط لم يعد يعمل. اربط Home Connect من جديد.";
  @override
  String get hcVernieuw =>
      "اقرأ مرة أخرى";
  @override
  String get hcStaatWacht =>
      "جهازك ينتظر الآن وقت البدء.";
  @override
  String get hcStaatDraait =>
      "جهازك يعمل الآن.";
  @override
  String get hcGeenStarttijd =>
      "لا يُظهر جهازك وقت بدء بعد. تحقّق على الجهاز من ضبط الوقت.";
  @override
  String get hcNietInAccount =>
      "لم يعد هذا الجهاز موجودًا في حسابك على Home Connect.";
  @override
  String hcVoegEerstToe(String machines) =>
      "في Home Connect: $machines. أضفها أولًا إلى أجهزتك في التطبيق.";
  @override
  String get hcOpslagSlot =>
      "لا يمكن قراءة التخزين الآمن في هاتفك الآن. افتح قفل هاتفك وحاول مرة أخرى.";
  @override
  String get hcOntkoppelTitel =>
      "إلغاء الربط؟";
  @override
  String get onlineHomeConnect =>
      "Home Connect: غسالتك أو مجففك أو غسالة الصحون (النسخة التجريبية فقط)";
  @override
  String get onlineStuurtHomeConnect =>
      "أُرسل: مفتاحك في Home Connect، والوقت عندما تضبطه.";
  @override
  String liveOver(String kw) =>
      "الآن فائض ${_ltr('$kw\u00A0kW')}: وقت مناسب لتشغيل شيء ما.";
  @override
  String liveVanNet(String kw) =>
      "تأخذ الآن ${_ltr('$kw\u00A0kW')} من الشبكة.";
  @override
  String livePanelen(String kw) =>
      "ألواحك تعطي الآن ${_ltr('$kw\u00A0kW')}.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "سيارتك تُشحن الآن بقدرة ${_ltr('$kw\u00A0kW')}.";
  @override
  String liveAutosLaden(String kw) =>
      "سياراتك تُشحن الآن معًا بقدرة ${_ltr('$kw\u00A0kW')}.";
  @override
  String get liveAutoDuurUur =>
      "هذا الشحن يأتي الآن من الشبكة، في ساعة غالية.";
  @override
  String get liveWachtAlsHetKan =>
      "الألواح تنتج الآن أقل بكثير من المتوقع. انتظر إن أمكن.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "المقيس الآن: ${_ltr('$kw\u00A0kW')}.";
  @override
  String liveBatterij(int pct) =>
      "بطاريتك ممتلئة بنسبة ${percent(pct)}.";
  @override
  String get liveBatterijVol =>
      "البطارية ممتلئة: ما تشغّله الآن يأتي من الشمس.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "الرسوم البيانية";
  @override
  String get grafiekStroom =>
      "الكهرباء";
  @override
  String get grafiekGisteren =>
      "أمس";
  @override
  String get grafiekZon =>
      "الشمس، مقاسة";
  @override
  String get grafiekZonVerwacht =>
      "الشمس، متوقعة";
  @override
  String get grafiekVanNet =>
      "من الشبكة";
  @override
  String get grafiekNaarNet =>
      "إلى الشبكة";
  @override
  String get grafiekHuis =>
      "المنزل";
  @override
  String get grafiekHuisUitleg =>
      "استهلاك المنزل محسوب: الشبكة زائد الشمس زائد البطارية.";
  @override
  String get grafiekBesteUren =>
      "أفضل الساعات";
  @override
  String get grafiekPrijzen =>
      "أسعار الكهرباء";
  @override
  String get grafiekPrijsZonderBedrag =>
      "الأعلى أغلى. ترى المبالغ عندما تُدخل سعرك الخاص لكل kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "تحت الخط يكون السعر أقل من صفر.";
  @override
  String get grafiekBatterij =>
      "البطارية";
  @override
  String get grafiekApparaten =>
      "الأجهزة";
  @override
  String get grafiekAuto =>
      "شحن السيارة";
  @override
  String get grafiekWarmtepomp =>
      "المضخة الحرارية";
  @override
  String get grafiekPerDag =>
      "لكل يوم";
  @override
  String get grafiek7Dagen =>
      "7 أيام";
  @override
  String get grafiek30Dagen =>
      "30 يومًا";
  @override
  String get grafiekAlleenOpen =>
      "قيس بينما كان التطبيق مفتوحًا.";
  @override
  String get grafiekGeenMeting =>
      "تظهر الرسوم المقاسة بمجرد ربط عداد أو عاكس أو بطارية.";
  @override
  String get grafiekNogNiets =>
      "لا يوجد شيء لعرضه بعد.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "الشمس: الأعلى $kw عند $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "من الشبكة $vanNet، إلى الشبكة $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "البطارية الآن $nu، الأدنى $laag، الأعلى $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: الأعلى $kw، اليوم $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "الشمس $zon، من الشبكة $vanNet، إلى الشبكة $naarNet.";
  @override
  String get grafiekNu =>
      "الآن";
  @override
  String get grafiekGoedkoopsteUur =>
      "أرخص ساعة";
  @override
  String get grafiekDeelsGemeten =>
      "مقاسة جزئيًا";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct استهلاك ذاتي";
  @override
  String get grafiekGemiddeldPerDag =>
      "المتوسط اليومي";
  @override
  String get grafiekGemiddeld =>
      "المتوسط";
  @override
  String get grafiekSamenVandaag =>
      "المجموع اليوم";
  @override
  String get grafiekTotNu =>
      "حتى الآن";
  @override
  String get grafiekNietGemeten =>
      "لم يُقَس";
  @override
  String get grafiekToonTabel =>
      "اعرض كجدول";
  @override
  String get grafiekVerbergTabel =>
      "أخفِ الجدول";
  @override
  String get grafiekKTijd =>
      "الوقت";
  @override
  String get grafiekKDag =>
      "اليوم";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "قاسه $bron عند $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "ما دام صافي القياس ساريًا، لا يوفّر التوقيت أي مال."
        : "ما دام صافي القياس ساريًا، لا يساوي الاستهلاك الذاتي إلا رسوم التصدير: ${approx(kosten)} لكل kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu ابتداءً من $vanaf، يساوي الاستهلاك الذاتي ${approx(later)} لكل kWh أكثر من التصدير إلى الشبكة.";
  }
  @override
  String opDag(int weekday) => const ['يوم الاثنين', 'يوم الثلاثاء', 'يوم الأربعاء', 'يوم الخميس', 'يوم الجمعة', 'يوم السبت', 'يوم الأحد'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "هاتفك يحظر إشعارات SunMoment.";
  @override
  String get betalingNogVerwerkt => "ما زالت دفعتك قيد المعالجة. قد يستغرق ذلك بعض الوقت.";
  @override
  String get betalingNogVerwerktVervolg =>
      "لا تحتاج إلى الدفع مرة أخرى. لاحقًا، اضغط على «$opnieuwKijken».";
  @override
  String get opnieuwKijken => "تحقّق مرة أخرى";
  @override
  String get winkelBezig => "جارٍ التنفيذ، لحظة من فضلك…";
  @override
  String get terugbetaaldTekst => "النسخة الكاملة متوقفة: لم يعد المتجر يعرض عملية الشراء. يحدث هذا بعد رد المبلغ، أو عندما يكون المتجر مسجلًا بحساب آخر.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "اليوم لم يعد الوقت مهمًا.";
  @override
  String prijsMorgenGoedkoop(String venster) => "رخيص غدًا: ${_ltr(venster)}.";
  @override
  String get geenWeerbericht => "لا توجد توقعات للطقس";
  @override
  String get geenWeerberichtTekst => "عندما يعمل مجددًا، سترى وقتك المناسب.";
  @override
  String get meldTochThuistijd => "أرسل الإشعارات رغم ذلك بتوقيت البيت";
  @override
  String meldingenTijdThuis(String plaats) => "تصل الإشعارات بتوقيت $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "من الغد قد لا تكفي البطارية. الأفضل أن تغسل اليوم." : "من الغد قد لا تكفي البطارية.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "اعتبارًا من الغد: $woord حتى ${weekdagLang(weekday)}.";
  @override
  String get zonKomtNietOp => "الشمس لا تشرق هنا في هذه الأيام.";
  @override
  String get gebruikGoedkopeUren => "يُفضَّل استخدام الساعات الرخيصة.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "انتظر حتى الغد." : "انتظر حتى ${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "لا بد أن يكون اليوم؟ ${_ltr(venster)}." : "لا بد أن يكون غدًا؟ ${_ltr(venster)}.";
  @override
  String proefEenRegel(int dagen) =>
      "${_ayyam(dagen)} مجانًا، ثم دفعة واحدة إن أردت.";
  @override
  String get kiesEerstPlaats => "اختر مدينتك أولًا.";
  @override
  String get kiesPlaatsUitLijst => "اضغط على مدينتك في القائمة.";
  @override
  String get zonVoorbijVandaag => "انتهت شمس اليوم.";
  @override
  String get zonnigsteUrenVoorbij => "انتهت أكثر ساعات اليوم شمسًا.";
  @override
  String nogGratis(int days) => "يتبقى ${_ayyam(days)} مجانًا";
  @override
  String get weerKort => "الطقس: هيئة الأرصاد الألمانية (\u2066DWD\u2069)";
  @override
  String get prijsRedenMinstDuur => "أرخص وقت مناسب.";
  @override
  String get jaMeldHetMe => "نعم، أعلمني";
  @override
  String get eenPrijsAnders =>
      "عقد آخر؟ غيّره هنا.";
  @override
  String get alElders => "تستخدم SunMoment في مكان آخر؟";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "الأقل تكلفة";
  @override
  String landVraagTarief(String naam, String uren) =>
      "هل لديك هذه التعرفة: $naam؟ الأرخص: ${_ltr(uren)}.";
  @override
  String get landVraagDureUren =>
      "هل الكهرباء أغلى عندك في ساعات محددة؟";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "شمس أقل غدًا.";
  @override
  String get rekenhulpTitel => "كم تساوي كهرباؤك الخاصة؟";
  @override
  String get rekenhulpUitleg => "أدخل سعر كيلوواط ساعة من الشبكة وما تحصل عليه مقابل كيلوواط ساعة تصدّره. عندها ترى قيمة كيلوواط ساعة من سطحك.";
  @override
  String get zelfGebruikGeenWinst => "مع تعرفتك، لا يوفّر استخدام كهربائك بنفسك أي مال. الوقت لا يهم.";
  @override
  String get zonVerkochtPrijsTelt =>
      "هنا تربح كهرباؤك الشمسية أكثر عندما تُرسلها إلى الشبكة. لذلك نضع أجهزتك في أرخص الساعات، لا في وقت الشمس.";
  @override
  String get boilerOpPrijs =>
      "سخان الماء: دعه يسخّن في أرخص الساعات، لا في وقت الشمس. كهرباؤك الشمسية تربح أكثر عندما تُرسلها إلى الشبكة.";
  @override
  String get zonGelijkPrijsTelt =>
      "هنا تربح كهرباؤك الشمسية على الأقل القدر نفسه عندما تُرسلها إلى الشبكة. لذلك نضع أجهزتك في أرخص الساعات، لا في وقت الشمس.";
  @override
  String get boilerOpPrijsGelijk =>
      "سخان الماء: دعه يسخّن في أرخص الساعات، لا في وقت الشمس. كهرباؤك الشمسية تربح على الأقل القدر نفسه عندما تُرسلها إلى الشبكة.";
  @override
  String get zonAllesVerkocht =>
      "تُباع كل كهربائك الشمسية. ما تستخدمه في البيت يأتي من الشبكة. الوقت لا يهم لفاتورتك.";
  @override
  String zonNettoLiever({String? rond}) =>
      "هنا تربح الكهرباء التي ترسلها إلى الشبكة أكثر مما تكلّفه كهرباء الشبكة. الأفضل أن تشغّل أجهزتك عندما لا تكون الشمس على ألواحك، مثلًا بعد غروب الشمس${rond == null ? '' : ' (نحو $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'الأفضل بعد غروب الشمس';
  @override
  String autoMorgenZon(String kwh) =>
      "غدًا يعطي سطحك السيارة نحو ${_ltr('$kwh\u00A0kWh')}. الليلة اشحن فقط ما تحتاجه صباح الغد.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "دراجة كهربائية", 'laptop' => "حاسوب محمول", 'phone' => "هاتف أو بطارية متنقلة", 'tools' => "بطاريات العدد", 'mower' => "جزازة عشب آلية", _ => id };
  @override
  String get kleineApparatenVraag => "ما الذي تحب شحنه بالكهرباء الشمسية؟";
  @override
  String get kleineApparatenUitleg => "ستعرض شاشة اليوم متى تعطي ألواحك ما يكفي لذلك. قدرة كل شاحن تقدير.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('${_ltr('$lo\u2060–\u2060$hi')} واط');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "من ${_ltr(van)} إلى ${_ltr(tot)} تعطي ألواحك ما يكفي لـ: ${namen.join('، ')}.";
  @override
  String get balkonsetKnop => "ألواح الشرفة";
  @override
  String get salderenKlopt => "صحيح";
  @override
  String get salderenAnders => "الأمر مختلف عندي";
  @override
  String get salderenToch => "هل تريد مع ذلك التشغيل على شمسك؟";
  @override
  String get salderenDagzinAan => "اعرض أفضل وقت";
  @override
  String get huisgenootVraag => "لا تعيش وحدك؟ اربط من يسكن معك: فيرى كلٌّ منكما ما يعمل الآن.";
  @override
  String get autoThuisVraag => "متى تكون السيارة في البيت نهارًا؟";
  @override
  String get autoAlleenWeekend => "في عطلة نهاية الأسبوع فقط";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "شمس قليلة اليوم. انتظر حتى $dag." : "شمس قليلة غدًا. انتظر حتى $dag.";
  @override
  String batterijNietGerekend(String waar) => "محسوب بدون بطارية منزلية. لديك واحدة؟ أضفها في $waar.";
  @override
  String salderenZin(String plaats) =>
      "في $plaats يكون لديك عادةً صافي القياس: ما تصدّره يُخصم مما تستهلكه. عندها لا يغيّر الوقت كثيرًا في فاتورتك.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'متى تريد أن تعرف؟';
  @override
  String get wanneerOchtend => 'في الصباح';
  @override
  String get wanneerAvond => 'في المساء السابق';
  @override
  String get wanneerMoment => 'عندما يحين الوقت';
  @override
  String get wanneerAllebei => 'في الصباح وفي المساء السابق';
  @override
  String get wanneerMomentUitleg => 'يصل الإشعار عندما يجب تشغيل الجهاز.';
  @override
  String get kanaalDag => 'الإشعار اليومي';
  @override
  String get kanaalDagUitleg => 'أفضل وقت لأجهزتك';
  @override
  String get stilVraag => 'هدأ التطبيق فترةً لأنك لم تفتحه منذ مدة. هل كنت غائبًا؟';
  @override
  String get stilTerug => 'نعم، عدت';
  @override
  String get stilGeen => 'لا أريد إشعارات';
  @override
  String get ietsAnders => 'شيء آخر؟';
  @override
  String get balkonsetTelt => 'ألواح الشرفة تُحسب أيضًا.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'الشمس قليلة اليوم. الكهرباء رخيصة: ${_ltr(venster)}.' : 'الشمس قليلة غدًا. الكهرباء رخيصة: ${_ltr(venster)}.';
  @override
  String get proefVoorbijGrijs => 'انتهت فترتك التجريبية. اليوم لا يفوتك شيء: الشمس قليلة.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'الشمس ${_ltr(window)}.';
  @override
  String redenWisselend(String window) => 'مشمس جزئيًا: ${_ltr(window)}.';
  @override
  String meldingLaterStart(String tijd) =>
      'ستضبطه لاحقًا؟ اختر الإعداد الذي يجعله يبدأ نحو $tijd.';
  @override
  String laatRondStarten(String tijd) => 'اجعل البرنامج يبدأ نحو $tijd';
  @override
  String get timerWeetNietUitleg =>
      'إن لم تكن تعرف نوع المؤقت في جهازك، فسيخبرك التطبيق بموعد تشغيله.';
  @override
  String regelTimerAanname(String uren) =>
      'يفترض التطبيق مؤقتًا يصل إلى $uren كحد أقصى.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'المزيد';
  @override
  String get grpPlaatsPanelen => 'المكان والألواح';
  @override
  String get grpMeldingenThuis => 'الإشعارات والبيت';
  @override
  String get tipsTitel => 'نصائح';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'هنا تحصل مقابل كهربائك الشمسية على أكثر مما تكلّفه كهرباء الشبكة. لذلك لا يعود عليك استخدامها بنفسك بأي مال. ولهذا لا يعرض التطبيق مبلغًا.';
  @override
  String get maandBlokken =>
      'هنا يعتمد سعرك على كمية الكهرباء التي تستخدمها في الشهر، لا على الساعة.';
  @override
  String get gratisTot24Kwh =>
      'في هذه الساعات، المجاني هو ${_ltr('24\u00A0kWh')} في اليوم على الأكثر. وما يزيد على ذلك تدفع عنه أرخص سعر في الساعات الأخرى. راجع عقدك.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "ما زال لديك صافي القياس حتى $jaar. حتى ذلك الحين لا يغيّر التوقيت فاتورتك كثيرًا. بعد ذلك: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "ما زال لديك صافي القياس حتى $jaar. اكتب في خانة «$tariefTerugKort» ما يدفعه مورّدك لكل كيلوواط ساعة تصدّره إلى الشبكة. يُحتسب ذلك ابتداءً من $jaar. لا تعرف؟ اترك الخانة فارغة.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} مستهلَكة";
  @override
  String extraTijdstipKwh(String kwh) =>
      "منها $kwh إضافية بفضل التوقيت";
  @override
  String waaromGebruikt(String kwh) =>
      "يستهلك هذا التشغيل $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "إذا شغّلته الآن فسيعمل بالكامل على الشمس."
      : pct >= 50
          ? "إذا شغّلته الآن فسيعمل في معظمه على الشمس."
          : "إذا شغّلته الآن فسيعمل جزئيًا على الشمس.";
  @override
  String get faqTitel =>
      "الأسئلة الشائعة";
  @override
  String get faqNietErbij =>
      "سؤالك غير موجود؟ أرسل إلينا رسالة.";
  @override
  String get faqAlleenEngels =>
      "هذه الإجابات متاحة بالإنجليزية حاليًا.";
  @override
  String get aannameThuis =>
      "يفترض التطبيق أن أحدًا في البيت خلال النهار.";
  @override
  String kloptNietPad(String a, String b) =>
      "غير صحيح؟ غيّره من $a ← $b.";
  @override
  String get perWeekAanname =>
      "هذه أعداد معتادة لم تُدخلها بنفسك. غير صحيحة؟ اضغط على «$voorstelAanpassen».";
  @override
  String get perWeekUitleg =>
      "بهذه الأعداد يختار التطبيق لكل جهاز أكثر أيام الأسبوع شمسًا. خطة اليوم لا تتغير. الشرطة (–) تعني: لا يوجد عدد بعد، ولذلك لا اقتراح أسبوعي لهذا الجهاز.";
  @override
  String get tijdAanpassen =>
      "تغيير الوقت";
  @override
  String get anderMoment =>
      "شُغّل في وقت آخر";
  @override
  String get anderMomentUitleg =>
      "اختر الوقت. يحسب التطبيق شمس تلك اللحظة.";
  @override
  String dagMeesteZon(String venster) =>
      "أكثر شمس قرابة ${_ltr(venster)}.";
  @override
  String get dagPlanKomt =>
      "تأتي الخطة مع الأوقات في اليوم السابق، ضمن «$morgen».";
  @override
  String get zonKaartWaarom =>
      "من دون ألواح لا تغيّر الشمس شيئًا في فاتورتك. لا يعرف التطبيق إن كانت ستمطر.";
  @override
  String get plaatsGeenPostcode =>
      "لا يمكن البحث بالرمز البريدي. اكتب اسم بلدتك أو اسم بلدة أكبر قريبة.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: على سطح مستوٍ، مائلة على هيكل. $dakPlatLiggend: الألواح مسطّحة تمامًا فعلًا.";
  @override
  String widgetStart(String tijd) =>
      "البدء $tijd";
  @override
  String get eenHuisgenoot =>
      "أحد أهل البيت";
  @override
  String get terugOpDieTelefoon =>
      "لا يمكن التراجع إلا من ذلك الهاتف.";
  @override
  String get zelfInvullen =>
      "لا، سأملأ البيانات بنفسي";
  @override
  String get proefAppleVraagt =>
      "بعد ذلك تطلب منك Apple تأكيد عملية شراء مجانية. لن تدفع شيئًا.";
  @override
  String proefStartIosLater(int dagen) =>
      "على iPhone وiPad تبدأ الفترة التجريبية بنفسك، بزر «${proefStartKnop(dagen)}» في $instellingen ← $volledigTitel. لا يُدفع أي شيء تلقائيًا أبدًا.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "راسلنا من $instellingen ← $grpHulp ← $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "اعرض النسخة الكاملة";
  @override
  String get typJePlaats =>
      "اكتب اسم مدينتك";
  @override
  String get geenGpsRegel =>
      "لا يطلب التطبيق موقعك. اكتب اسم مدينتك فقط.";
  @override
  String get huisgenootStart =>
      "هل يستخدم أحد أهل بيتك SunMoment بالفعل؟ امسح الرمز أو الصقه";
  @override
  String get huisgenootStartGeen =>
      "تم الربط. إعدادات أهل بيتك لم تصل بعد. أجب عن الأسئلة هنا.";
  @override
  String get huisgenootStartOffline =>
      "لا يوجد إنترنت. حاول مرة أخرى لاحقًا، أو أجب عن الأسئلة بنفسك.";
  @override
  String herinnerMeOm(String tijd) =>
      "ذكّرني الساعة $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "سيصلك إشعار الساعة $tijd.";
  @override
  String get gewoneDagLabel =>
      "لا توجد توقعات للطقس: هذا يوم عادي في هذا الوقت من السنة.";
  @override
  String get verwachtingTeOud =>
      "آخر توقعات لديك أقدم من ثلاثة أيام، لذلك لم تعد مستخدمة.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "المؤقت على $uren · الانتهاء نحو $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "المؤقت على $uren · البدء نحو $tijd";
  @override
  String get andersMenu =>
      "وقت آخر";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "لا إشعار اليوم: هذا صحيح. في يوم فيه شمس كافية سيخبرك التطبيق من جديد."
          : "لا إشعار اليوم: هذا صحيح. سيخبرك التطبيق من جديد في أول يوم فيه شمس كافية. المتوقع: $dag.";
  @override
  String get exportWeetJe =>
      "هل تعرف كم من الكهرباء أعدتَ إلى الشبكة في العام الماضي؟ عندها يحسب التطبيق بدقة أكبر.";
  @override
  String get invullen =>
      "أدخِل";
  @override
  String get welkomKlein =>
      "بلا حساب · بضعة أسئلة قصيرة";
  @override
  String get instellingenBewaard =>
      "إعداداتك محفوظة.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "في نحو هذا الوقت تسطع شمس كثيرة على ألواحك. عندها يعمل هذا التشغيل ${bijnaAlles ? 'كله تقريبًا' : 'في معظمه'} على كهربائك.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "ينقصني (ضع x بين القوسين):\n[ ] أسعار الساعة في بلدي\n[ ] شحن بطارية المنزل من الشبكة\n[ ] شيء آخر:\n";
  @override
  String get huisNogEenTelefoon =>
      "ربط هاتف آخر";
  @override
  String get huisWatGedeeld =>
      "ما الذي تتم مشاركته؟";
  @override
  String get huisTelefoonNaam =>
      "ما اسم هذا الهاتف؟";
  @override
  String get huisTelefoonNaamUitleg =>
      "أهل بيتك فقط يرون هذا الاسم. مثلًا: آنا.";
  @override
  String huisGekoppeldMet(String namen) =>
      "مرتبط بـ: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "ما زال عليك فعله على هذا الهاتف";
  @override
  String get nieuweTelefoonUitleg =>
      "بعض الأشياء لا تنتقل مع الملف. رتّبها هنا.";
  @override
  String get nieuweTelefoonHuis =>
      "هل كان أهل بيتك مرتبطين؟ ألغِ ربط هاتفك القديم أولًا إن كان ذلك ممكنًا. ثم اربط هذا الهاتف من جديد.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "ربط هذا الهاتف";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "ابتداءً من ${datumKort(eind)} تحصل على مبلغ أقل مقابل الكهرباء التي تصدّرها إلى الشبكة. عندها يفيدك هذا التطبيق أكثر ما يكون.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "الكهرباء ${isToday ? 'اليوم' : 'غدًا'} ${_ltr(venster)} أغلى بكثير من المعتاد.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'اليوم' : 'غدًا'} لا يُحدث التوقيت فرقًا يُذكر.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "بين ${_ltr(van)} و${_ltr(tot)} يكلّفك تصدير الكهرباء إلى الشبكة مالًا. استخدم حينها أكبر قدر ممكن بنفسك.";
  @override
  String get uurWilIk =>
      "أخبرنا أنك تريد هذا";
  @override
  String get contractCheckAuto =>
      "السيارة غير محسوبة هنا. وهي على الأرجح صاحبة الفرق الأكبر عندك.";
  @override
  String get contractCheckGroot =>
      "البطارية المنزلية والمضخة الحرارية لا تُحسبان هنا. الحكم يخص الغسالة وغسالة الصحون والمجفف فقط.";
  @override
  String get tariefStaatOp =>
      "تجده في كشف حسابك السنوي.";
  @override
  String tariefResultaat(String gap) =>
      "استخدام الكهرباء بنفسك يساوي الآن ${approx(gap)} لكل kWh أكثر من تصديرها إلى الشبكة.";
  @override
  String get exportPerUur =>
      "أحصل على سعر مختلف كل ساعة مقابل ما أصدّره إلى الشبكة";
  @override
  String get exportPerUurUitleg =>
      "يحسب التطبيق عندها ساعةً بساعة بسعر سوق الكهرباء. لا يعرف التطبيق رسوم مورّدك أو زياداته: المبلغ تقدير. هل تحصل على سعر ثابت مقابل ما تصدّره إلى الشبكة؟ إذن اترك هذا مطفأً.";
  @override
  String get uurTerugGeenBedrag =>
      "تحصل على سعر مختلف كل ساعة مقابل ما تصدّره إلى الشبكة. لا يستطيع التطبيق حساب المبلغ إلا لليوم، بأسعار اليوم وسعرك الخاص لكل kWh. لذلك ترى هنا kWh وليس مبلغًا.";
  @override
  String somUurTerug(String gap) =>
      "تحصل على سعر مختلف كل ساعة مقابل ما تصدّره إلى الشبكة. يقارن التطبيق بوقت عادي من اليوم: سعرك الخاص في المتوسط خلال اليوم ناقص سعر سوق الكهرباء في الساعات المشمسة، موزونًا بقدر الشمس حينها. اليوم يساوي ذلك ${_ltr(gap)} لكل kWh. لا يعرف التطبيق رسوم التصدير لدى مورّدك.";
  @override
  String get tariefKostenHoe =>
      "كيف تدفع رسوم التصدير؟";
  @override
  String get tariefKostenPerKwh =>
      "لكل kWh";
  @override
  String get tariefKostenVast =>
      "مبلغ ثابت شهريًا أو حسب الشريحة";
  @override
  String get tariefKostenVastUitleg =>
      "المبلغ الثابت لا يحسبه التطبيق لكل تشغيل: غسلة واحدة بالشمس لا تغيّره. لكن تصدير كمية أقل قد ينقلك إلى شريحة أدنى.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "الباقي (${approxKwh(kwh)}) يأتي من الشبكة." : "الباقي (${approxKwh(kwh)}): من ${_ltr(from)} إلى ${_ltr(to)}.";
  @override
  String get autoOp1FaseMeer =>
      "على طور واحد يأتي قدر أكبر من سطحك.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "السيارة: يتبقى ${today ? 'اليوم' : 'غدًا'} قليل من الشمس. هل الشحن ضروري رغم ذلك؟ أكثر الساعات شمسًا من $from إلى $to.";
  @override
  String get ampMinUitleg =>
      "ألا يمكن خفض تيار الشحن؟ اختر إذن نفس القيمة أعلاه.";
  @override
  String get autoDeelsNet =>
      "جزء منها يأتي من الشبكة.";
  @override
  String get autoZelf =>
      "نعم، شاحني ينظّم ذلك بنفسه";
  @override
  String warmtepompProgramma(String from, String to) =>
      "الماء الساخن: اضبط برنامج الماء الساخن في مضختك الحرارية على ${_ltr('$from–$to')}.";
  @override
  String get warmtepompTemperatuur =>
      "اختيار التطبيق: في يوم له توقعات جوية تُحتسب درجة الحرارة. من ${_ltr('18\u00A0°C')} فما فوق لا يحسب التطبيق شيئًا، وعند الصقيع يحسب القدرة كاملة، وبينهما جزءًا منها.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "هل ستكون السيارة في البيت رغم ذلك؟ فاشحنها من ${_ltr(from)} إلى ${_ltr(to)} على ${_ltr('$amps\u00A0A')}.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "بطاريتك: هذا المساء ${approxKwh(kwh)}${ochtend ? '، تكفي حتى الصباح' : tot == null ? '' : '، تكفي حتى ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "تمتلئ بطاريتك نحو الساعة $tijd. بعد ذلك تذهب شمسك إلى الشبكة: هذا أفضل وقت لأجهزتك.";
  @override
  String get accuVangtAlles =>
      "بطاريتك لا تمتلئ وتستوعب كل شيء. عندها لا يهم التوقيت كثيرًا.";
  @override
  String accuNietVol(String kwh) =>
      "بطاريتك لا تمتلئ: تضع شمسك فيها ${approxKwh(kwh)}. ما تشغّله نهارًا يأتي مباشرة من سطحك.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "سيارتك وسخّان الماء يأخذان أولًا ${approxKwh(kwh)} من الشمس. هذه لا تدخل بطاريتك."
          : car
              ? "سيارتك تأخذ أولًا ${approxKwh(kwh)} من الشمس. هذه لا تدخل بطاريتك."
              : "سخّان الماء يأخذ أولًا ${approxKwh(kwh)} من الشمس. هذه لا تدخل بطاريتك.";
  @override
  String get omvormerGrens =>
      "أقصى ما يعطيه العاكس لديك";
  @override
  String get omvormerGrensUitleg =>
      "فارغ = بلا حد. القدرة مكتوبة على العاكس أو في تطبيقه.";
  @override
  String omvormerVeelMeer(String panels) =>
      "هذا أكثر بكثير من مجموع ألواحك (${_ltr(panels)}). هل الرقم صحيح؟ خطأ الكتابة يؤثر في كل توقع.";
  @override
  String omvormerVeelMinder(String panels) =>
      "هذا أقل بكثير من مجموع ألواحك (${_ltr(panels)}). هل الرقم صحيح؟ عندها لا يحسب التطبيق أكثر من ذلك حتى في يوم مشمس.";
  @override
  String get basisVerbruik =>
      "يستخدم منزلك دائمًا نحو";
  @override
  String leegIsAanname(String v) =>
      "فارغ = ${_ltr(v)} (اختيار التطبيق).";
  @override
  String get avondVerbruik =>
      "يستخدم منزلك مساءً نحو";
  @override
  String get boilerVermogen =>
      "قدرة سخّان الماء لديك";
  @override
  String get ogWegVerbruik =>
      "عندما أكون غائبًا، في اليوم";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "بين $van و$tot تعطي مجموعتك ${approx(watt)} أكثر مما يستخدمه منزلك. وقت مناسب للشحن أو تشغيل جهاز حتى $watt.";
  @override
  String get balkonAllesZelf =>
      "ما تعطيه مجموعتك اليوم يستخدمه منزلك بنفسه (الثلاجة، الراوتر). لا تحتاج إلى تخطيط أي شيء لذلك.";
  @override
  String get aannamesTitel =>
      "بماذا يحسب التطبيق؟";
  @override
  String get aannameEigen =>
      "اختيار التطبيق";
  @override
  String get aannameZelf =>
      "مُدخَل";
  @override
  String aannameHuis(String thuis, String weg) =>
      "منزلك من دون الأجهزة: $thuis عندما يكون أحد في البيت، و$weg عندما لا يكون أحد وفي الليل.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "العاكس: لم يُدخل حد. يحسب التطبيق بقدرة ألواحك." : "العاكس: بحد أقصى ${_ltr('$kw kW')}.";
  @override
  String aannameVerlies(int pct) =>
      "من كهرباء ألواحك يضيع ${percent(pct)} في الكابلات والعاكس والأوساخ على الألواح. هذه القيمة القياسية لـ PVGIS (المفوضية الأوروبية).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "سخّان الماء: ${_ltr('$kw kW')}، $duur في اليوم.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "ألواح الشرفة: لم تُدخل قدرة. يحسب التطبيق بـ $watt. هذا هو الحد لألواح الشرفة، وليس قدرة مجموعتك."
          : "ألواح الشرفة: بحد أقصى $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "هنا يُسمح لمجموعتك أن تعطي $watts واط على الأكثر إجمالًا.";
  @override
  String get stekkerRegelsVerschilt =>
      "كم واط يُسمح به، وهل يجوز لك توصيلها بنفسك، يختلف من بلد إلى آخر.";
  @override
  String get stekkerRegelsKnop =>
      "اطّلع على القواعد حيث تعيش";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "ألواح الشرفة: لم تُدخل قدرة. يحسب التطبيق بـ $watt${usual ? '، وهو الحجم المعتاد' : ''}. عدد الواطات المسموح به يختلف من بلد إلى آخر.";
  @override
  String get aannameBron =>
      "رقم له مصدر";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "في المنزل نهارًا: ${overdag == null ? 'يختلف حسب اليوم' : overdag ? 'نعم' : 'لا'}.${terug == null ? '' : " العودة إلى المنزل نحو ${_ltr(terug)}."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "يحسب التطبيق تشغيلة واحدة لغسالة الصحون بنحو ${_ltr('$kwh\u00A0kWh')}.";
  @override
  String kwhDroger(String kwh) =>
      "يحسب التطبيق تشغيلة واحدة للمجفف بنحو ${_ltr('$kwh\u00A0kWh')}.";
  @override
  String get linkNietOpen =>
      "لم يُفتح الرابط. العنوان الآن في الحافظة.";
  @override
  String get controleTitel =>
      "كيف تتحقق بنفسك";
  @override
  String get controleOpbrengst =>
      "إنتاج اليوم: قارنه بتطبيق العاكس لديك.";
  @override
  String get controleNet =>
      "تصدير أقل إلى الشبكة: انظر إلى قراءة عدّادك.";
  @override
  String get controleBesparing =>
      "التوفير: هذا تقدير. لا يمكن قياسه.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'ما تغيّره هنا يُحفظ فورًا.';
  @override
  String get planVerandertVraag =>
      'ستتغيّر خطتك. هل تريد المتابعة؟';
  @override
  String get doorgaanKnop =>
      'متابعة';
  @override
  String gewijzigd(String wat) =>
      'تم التغيير: $wat';
  @override
  String get ongedaanGemaakt =>
      'تم التراجع.';
  @override
  String get paneelMinder =>
      'لوح واحد أقل';
  @override
  String get paneelMeer =>
      'لوح واحد إضافي';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: مرة أقل في الأسبوع';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: مرة إضافية في الأسبوع';
  @override
  String get anderDakVraag =>
      'هل السطح مختلف أيضًا؟';
  @override
  String get anderDakJa =>
      'نعم، سطح آخر';
  @override
  String get zelfdePanelen =>
      'لا، الألواح نفسها';
  @override
  String get vorigeInstellingenTerug =>
      'استرجاع الإعدادات السابقة';
  @override
  String get vorigeInstellingenUitleg =>
      'تسترجع الإعدادات التي كانت قبل النقل. هذا ممكن خلال 24 ساعة.';
  @override
  String get terugzetten =>
      'استرجاع';
  @override
  String get allesWissen =>
      'مسح كل شيء والبدء من جديد';
  @override
  String get nietAllesGewist =>
      'تعذّر مسح كل شيء. حاول مرة أخرى.';
  @override
  String get allesWissenUitleg =>
      'ستُحذف إعداداتك وتوفيرك من هذا الهاتف. عملية الشراء تبقى.';
  @override
  String get wissenKnop =>
      'مسح';
  @override
  String get nlVoorlichting =>
      'جهة هولندية لتوعية المستهلكين';
  @override
  String get woordenlijstTitel =>
      'قائمة المصطلحات';
  @override
  String get paarDagenWeg =>
      'سأغيب بضعة أيام…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('صافي القياس',
            'الكهرباء التي تصدّرها إلى الشبكة تُخصم من الكهرباء التي تأخذها منها.'),
        ('رسوم التصدير',
            'ما يأخذه المورّد مقابل الكهرباء التي تصدّرها إلى الشبكة.'),
        ('Wp و kWp',
            'واط الذروة: ما يعطيه اللوح الشمسي في اختبار قياسي تحت شمس قوية (\u20661000\u00A0W/m²\u2069، \u206625\u00A0°C\u2069). في الخارج يكون عادةً أقل قليلًا، وفي يوم بارد وصافٍ قد يكون أكثر. \u20661 kWp\u2069 يساوي \u20661000 Wp\u2069.'),
        ('العاكس (الإنفرتر)',
            'الجهاز الذي يجعل كهرباء الألواح صالحة لبيتك.'),
        ('تعرفة القدرة',
            'تدفع أيضًا مقابل أعلى استهلاك لك في لحظة واحدة، وليس مقابل المجموع فقط.'),
        ('عقد ديناميكي',
            'سعر كهربائك يتغيّر كل ساعة أو كل ربع ساعة مع سعر سوق الكهرباء.'),
        ('مقابل التصدير',
            'ما تحصل عليه مقابل كل kWh تصدّره إلى الشبكة.'),
        ('التشغيل',
            'مرة واحدة يعمل فيها الجهاز، مثل غسلة واحدة.'),
        ('شمسك',
            'كهرباء ألواحك التي تستخدمها فورًا في البيت.'),
        ('سعر السوق',
            'سعر الكهرباء في سوق الكهرباء، بلا ضرائب وبلا تكاليف المورّد.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'عادت الشمس';
  @override
  String get meldingenUit => 'الإشعارات متوقفة';
  @override
  String get hulpTandwiel =>
      'المقصود هنا بـ«الإعدادات» إعدادات هاتفك (رمز الترس)، لا إعدادات SunMoment.';
  @override
  String get hulpLaatZien => 'لم ينجح الأمر؟ اعرض هذه الشاشة على شخص يساعدك.';
  @override
  String get hulpAndereTelefoons => 'هواتف أخرى';
  @override
  String get testNietGezien => 'لم تره؟';
  @override
  String get watTeldeMee => 'ما الذي احتُسب';
  @override
  String get weggehaald => 'تمت الإزالة';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} من ${balkon ? 'ألواح شرفتك' : 'سطحك'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} إضافية من ${balkon ? 'ألواح شرفتك' : 'سطحك'} بفضل هذا التوقيت";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "يحصل هذا التشغيل على ${approxKwh(kwh)} من ${balkon ? 'ألواح شرفتك' : 'سطحك'}: ${approxPercent(pct)} مما يستهلكه.";
  @override
  String waaromTijdstip(String kwh) =>
      "الفرق، ${approxKwh(kwh)}، إضافي بفضل التوقيت. وهذا يُحسب توفيرًا.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "تستخدم هذه التشغيلات ${approxKwh(kwh)} من أصل ${withKwh(over)} الفائضة.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "المتوقع ${isToday ? 'اليوم' : 'غدًا'}: ${approxKwh(kwh)} من ألواح شرفتك";
  @override
  String get batterijNietOplost =>
      "ما لا تحلّه بطاريتك: إذا امتلأت ذهب الباقي إلى الشبكة. وفي يوم غائم لا تمتلئ، وعندها تُحسب الشمس المباشرة. وتشغيل ثقيل في المساء يفرغها قبل الليل.";
  @override
  String get batterijNetLaden =>
      "التطبيق لا يحسب بعد الشحن من الشبكة.";
  @override
  String get batterijNetLadenStand =>
      "هل تُشحن من الشبكة ليلًا؟ إذن أدخِل في الصباح نسبة امتلائها، عند «$accuStandVraag».";
  @override
  String get accuBruikbaarHulp =>
      "في تطبيق بطاريتك يُسمّى هذا غالبًا الاحتياطي. الاحتياطي ${percent(10)}؟ اختر ${percent(90)}. هل الحجم هو الجزء القابل للاستخدام أصلًا؟ اختر ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "المزيد عن بطاريتك";
  @override
  String get onlineThuisnetwerk =>
      "يقرأ التطبيق أجهزتك المرتبطة داخل شبكتك المنزلية، ما دام التطبيق مفتوحًا. هذا لا يمر عبر الإنترنت، لذلك لا يظهر في هذه القائمة.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "بطارية" : "بطارية ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "فارغة";
  @override
  String ogTegelLaagst(int pct) =>
      "الأدنى ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "نحو $tijd";
  @override
  String ogRendement(int pct) =>
      "مما يدخل بطاريتك يعود نحو ${percent(pct)}. هذا الرقم من شركة واحدة تصنع بطاريات الليثيوم (Tesla Powerwall 3، ورقة البيانات 2023).";
  @override
  String ogRendementLood(int pct) =>
      "مما يدخل بطارية الرصاص الحمضية يعود نحو ${percent(pct)}. هذا الرقم من دراسة أُعدّت لوزارة الطاقة الأمريكية (PNNL، 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "اختيار التطبيق: من دون شمس يستخدم منزلك ${_ltr('$avondKw\u00A0kW')} مساءً و${_ltr('$nachtKw\u00A0kW')} ليلًا.${warmtepompKw == null ? '' : " مضختك الحرارية تُحسب أيضًا بعد غياب الشمس: نحو ${_ltr('$warmtepompKw\u00A0kW')}."}";
  @override
  String accuBesparing(String van, String tot) =>
      "مع بطاريتك المنزلية يُحسب توفيرًا: ما يأخذه منزلك من الشبكة أقل مما لو كان التشغيل في وقت عادي (بدء بين $van و$tot). يحسب التطبيق ذلك لكل نصف ساعة على حدة، مع بطاريتك.";
  @override
  String get geldBatterijOnbekend =>
      "لديك بطارية منزلية، لكن التطبيق لا يعرف حجمها. لذلك لا يظهر هنا مبلغ. أدخل الحجم في $instellingen ← $grpPlaatsPanelen ← $grpDak، وعندها يحسب التطبيق مع بطاريتك.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "لا حاجة";
  @override
  String timerZetVanaf(String tijd) =>
      "اضبط المؤقت ابتداءً من $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "لا شيء عليك فعله الآن. سيصلك إشعار في $tijd.";
  @override
  String get landGewijzigdPrijzen =>
      "تم تغيير البلد. مُسحت أسعارك.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'هذه الترجمة لم تُراجَع بعد. هل رأيت خطأ؟ أخبرنا.';
  @override
  String get nogNietNagekeken => 'لم تُراجَع بعد';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "مع كل الرسوم تدفع حينها في المتوسط $prijs لكل kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "مع كل الرسوم تحصل حينها على مال: في المتوسط $prijs لكل kWh.";
  @override
  String get autoNaApparaten =>
      "ابدأ الشحن بعد أن تنتهي أجهزتك الأخرى، لا في الوقت نفسه.";
  @override
  String get uurprijsGeenBedrag =>
      "مع الأسعار بالساعة تختلف قيمة kWh كل ساعة. التطبيق لا يعرف هذه الأسعار بعد لمنطقتك. لذلك ترى kWh وليس مبلغًا.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "سعرك أثناء التشغيل، مع كل الرسوم: في المتوسط $prijs لكل kWh. في وقت عادي (${_ltr('$van–$tot')}) ذلك اليوم: في المتوسط $gewoon.";
  @override
  String get tipEigenDroger =>
      "محسوب بمجففك أنت (انظر $instellingen ← $grpApparaten).";
  @override
  String get uurGeenZon =>
      "مع الألواح يخطط التطبيق على شمسك أنت: في الساعات المشمسة كهرباؤك هي الأرخص. في الأيام الغائمة انظر في تطبيق مورّد الكهرباء.";
  @override
  String get uurGeenLeverancier =>
      "لمعرفة الساعات الرخيصة انظر في تطبيق مورّد الكهرباء.";
  @override
  String get uurKiesZelf =>
      "اختر ساعاتك الرخيصة بنفسك";
  @override
  String get salderenGestoptTitel =>
      "انتهى صافي القياس";
  @override
  String get salderenGestoptTekst =>
      "كهرباء الشمس التي تستخدمها في البيت صارت الآن أعلى قيمة من الكهرباء التي تصدّرها. أدخل المقابل الجديد ورسوم التصدير لكل kWh ليكون المبلغ صحيحًا.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "أيام الفترة التجريبية التي كان للتطبيق فيها خطة لك: $dagen. لم تسجّل أي تشغيل بعد. لذلك لم يُحسب أي توفير.";
  @override
  String get nooitVanzelf =>
      "لا تحتاج إلى فعل أي شيء. لا يُدفع أي مبلغ تلقائيًا أبدًا.";
  @override
  String get koopGratisDal =>
      "تبقى مجانية: الساعات الرخيصة اليوم.";
  @override
  String koopVia(String winkel) =>
      "تدفع مرة واحدة فقط عبر $winkel. لا شيء يتجدد تلقائيًا.";
  @override
  String get proefWinkelWeg =>
      "لا يستجيب App Store الآن. لذلك لا يمكن بدء الفترة التجريبية بعد. تأكد من اتصالك بالإنترنت ومن تسجيل دخولك إلى App Store.";
  @override
  String get herstelNogNiets =>
      "لم يُعثر على عملية شراء بعد. حاول مرة أخرى بعد دقيقة. تأكد أيضًا من تسجيل دخولك بالحساب الذي اشتريت به.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "أي الأجهزة، وأي مؤقت؟";
  @override
  String get toonMijnPlan =>
      "اعرض خطتي";
  @override
  String get timerKlaarOverUitleg =>
      "تختار بعد كم ساعة ينتهي البرنامج.";
  @override
  String get timerStartOverUitleg =>
      "تختار بعد كم ساعة يبدأ البرنامج (تأخير البدء).";
  @override
  String get timerEindtijdUitleg =>
      "تختار الوقت الذي ينتهي فيه البرنامج.";
  @override
  String get timerGeenUitleg =>
      "تشغّل الجهاز بنفسك. التطبيق يخبرك متى.";
  @override
  String get timerHulpKnop =>
      "كيف أعرف ذلك من جهازي؟";
  @override
  String get timerHulpTitel =>
      "كيف أضبط المؤقت؟";
  @override
  List<String> get timerHulpStappen => [
        "املأ الجهاز واختر البرنامج.",
        "اضغط على الزر الذي عليه ساعة صغيرة حتى يطابق الرقم ما يقوله التطبيق.",
        "اضغط على زر البدء. ينتظر الجهاز ثم يبدأ من تلقاء نفسه. بعد ذلك اضغط في التطبيق على «$timerGezet».",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "كيف تعرفه: لا يمكنك اختيار وقت أقصر من مدة البرنامج. إذا اخترت 3 ساعات فسينتهي بعد 3 ساعات.";
  @override
  String get timerHerkenStartOver =>
      "كيف تعرفه: هل يمكنك اختيار وقت أقصر من مدة البرنامج، مثل ساعة واحدة؟ إذن لديك هذا المؤقت. إذا اخترت 3 ساعات فسيبدأ بعد 3 ساعات.";
  @override
  String get timerHulpMerk =>
      "كل علامة تجارية تسميه باسم مختلف: تأخير البدء، وقت الانتهاء، الانتهاء بعد. غير متأكد؟ انظر في دليل جهازك.";
  @override
  String get zoLaten =>
      "اتركه كما هو";
  @override
  String get geenMeldingen =>
      "لا، بدون إشعارات";
  @override
  String get meldingenLaterAan =>
      "يمكنك تشغيلها دائمًا من $instellingen ← $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "هل تريد إشعارًا بهذا في الصباح؟";
  @override
  String get plaatsTypHint =>
      "اكتب الحروف الأولى";
  @override
  String get plaatsNietGevonden =>
      "قريتك ليست في القائمة؟ اختر أقرب مدينة أكبر. هذا دقيق بما يكفي.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: لا شيء مطلوب الليلة. اضبط المؤقت صباح الغد.';
  @override
  String get testMeldingKnop => 'إرسال إشعار تجريبي';
  @override
  String testMeldingTitel(String titel) => 'مثال: $titel';
  @override
  String get testMeldingUitleg =>
      'هذا إشعار تجريبي: هكذا يبدو إشعارك الصباحي.';
  @override
  String get testMeldingGestuurd =>
      'تم إرسال الإشعار التجريبي. لا تراه؟ انظر «$hulpMelding».';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'تعذّر إرسال الإشعار التجريبي.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "في البيت وخارجه";
  @override
  String get stilleUrenTitel =>
      "لا تخطيط أثناء نومك";
  @override
  String stilleUrenTijden(String from, String to) =>
      "من $from إلى $to.";
  @override
  String get thuisKortIemand =>
      "يوجد أحد في البيت نهارًا";
  @override
  String get thuisKortWeg =>
      "لا أحد في البيت نهارًا";
  @override
  String thuisKortVanaf(String tijd) =>
      "في البيت من $tijd";
  @override
  String get thuisKortPerDag =>
      "يختلف حسب يوم الأسبوع";
  @override
  String get stilleUrenAanKort =>
      "ليس أثناء النوم";
  @override
  String wegKort(String datum) =>
      "غائب حتى $datum ضمنًا";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · التصدير $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · التصدير $back · الرسوم $cost";
  @override
  String warmtepompKort(String kw) =>
      "مضخة حرارية: ${_ltr('$kw\u00A0kW')}";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "في الدنمارك يضيف التطبيق بنفسه تعرفة الشبكة لشركة الشبكة لديك لكل ساعة. لا تُدخلها هنا.";
  @override
  String get allInNettariefKies =>
      "في الدنمارك يضيف التطبيق تعرفة الشبكة لشركة الشبكة لديك لكل ساعة. اختر أولًا شركة الشبكة في $instellingen ← $stroomEnPrijs. حتى ذلك الحين لن ترى أي مبالغ.";
  @override
  String get meldingOplossen =>
      "إصلاح";
  @override
  String get batterijVooraf =>
      "يقيّد هاتفك استخدام البطارية لهذا التطبيق. قد يصل الإشعار عندها متأخرًا أو لا يصل أبدًا. اضبط استخدام البطارية للتطبيق على «الاستخدام غير المحدّد بقيود».";
  @override
  String proefLaterStarten({required bool zon}) =>
      "يمكنك أيضًا بدء الفترة التجريبية لاحقًا، عندما تعود الشمس.${zon ? ' وحتى ذلك الحين تبقى أكثر لحظات اليوم شمسًا مجانية.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "في فترتك التجريبية (${_ayyam(dagen)}) لم يُحتسب بعد أي تشغيل أو نصيحة: كانت الشمس قليلة.";
  @override
  String proefNietsGeteld(int dagen) =>
      "في فترتك التجريبية (${_ayyam(dagen)}) لم يُحتسب بعد أي تشغيل أو نصيحة.";
  @override
  String get thuisWisselt =>
      "يختلف من يوم لآخر";
  @override
  String get thuisWisseltDagen =>
      "اضغط على الأيام التي يكون فيها أحد في البيت نهارًا.";
  @override
  String get thuisWisseltMeer =>
      "يمكنك اختيار وقت خاص لكل يوم في $instellingen ← $grpMeldingenThuis ← $grpThuisWeg.";
  @override
  String get hintNacht =>
      "تفضّل ألّا يكون ليلًا؟";
  @override
  String get nieuwTijden =>
      "يختار التطبيق الآن أوقات البدء بدقة أكبر. لذلك قد تختلف عمّا اعتدت عليه.";
  @override
  String get nieuwOverdagWeg =>
      "لا أحد في البيت نهارًا؟ يخبرك التطبيق الآن بأفضل ما تفعله قبل الخروج وعند العودة إلى البيت.";
  @override
  String get nieuwAutoZon =>
      "تحصل سيارتك الآن أكثر من قبل على وقت شحن من شمسك.";
  @override
  String get nieuwLangApparaat =>
      "مضخة المسبح، أو أي جهاز آخر يعمل لساعات، يحصل الآن على أكثر الساعات شمسًا.";
  @override
  String get nieuwTimerStap =>
      "هل يتحرك مؤقتك بخطوات من 2 أو 3 ساعات؟ يمكنك الآن تحديد ذلك عند أجهزتك. عندها تناسب النصيحة مؤقتك.";
  @override
  String get nieuwKoppelenZon =>
      "جديد: اربط عدّادك أو العاكس أو بطارية المنزل، عادةً عبر الواي فاي في بيتك. عندها يعرض التطبيق ما تعطيه ألواحك فعلًا الآن وما يفيض منها.";
  @override
  String get nieuwKoppelenAccu =>
      "جديد: اربط العاكس أو البطارية، عادةً عبر الواي فاي في بيتك. عندها يعرض التطبيق كم امتلأت بطاريتك فعلًا الآن وما تعطيه ألواحك.";
  @override
  String get nieuwKoppelenMeter =>
      "جديد: اربط عدّادك الذكي عبر الواي فاي في بيتك. عندها يعرض التطبيق ما يأخذه بيتك الآن من الشبكة. قراءة فقط، وفي البيت فقط.";
  @override
  String get nieuwGrafieken =>
      "جديد تحت «$meerKnop»: $grafiekTitel. هناك ترى ما قاسته أجهزتك المربوطة، ولكل يوم أيضًا.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "جديد تحت «$meerKnop»: $grafiekTitel. هناك ترى أسعار الكهرباء لليوم، وأسعار الغد حين تُعرف.";
  @override
  String get nieuwHuisgenoten =>
      "يرتبط أهل البيت الآن بدعوة تعمل 10 دقائق. هاتف مربوط من قبل يوافق على الهاتف الجديد. بعدها تتشاركون أيضًا الأجهزة المربوطة وما تقيسه.";
  @override
  String get nieuwSleutels =>
      "جديد: يمكن أن تدخل مفاتيح أجهزتك في نسختك الاحتياطية، مشفّرة بعبارة مرور لا يعرفها أحد غيرك. عندها لا تحتاج إلى ربط أجهزتك من جديد على هاتف جديد.";
  @override
  String get nieuwJapan =>
      "جديد في اليابان: يعرف التطبيق الآن أسعار الكهرباء من JEPX لمنطقتك. هل يتغير سعرك كل ساعة؟ اختر إذن «$contractUur».";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "ما حجم بطارية منزلك؟";
  @override
  String get accuWeetNiet =>
      "لا أعرف";
  @override
  String get accuZonderGrootte =>
      "من دون الحجم لا يقدّر التطبيق المساء. تجد الحجم في تطبيق البطارية أو دليلها.";
  @override
  String get accuHint =>
      "أدخل الحجم، وسيقدّر التطبيق المساء.";
  @override
  String get accuBruikbaar =>
      "الجزء القابل للاستخدام";
  @override
  String get accuRendement => "الكفاءة ذهابًا وإيابًا (من ورقة البيانات)";
  @override
  String get accuVermogen =>
      "الشحن والتفريغ، حتى";
  @override
  String accuStandaard(String v) =>
      "لا تعرف؟ اتركه كما هو: يحسب التطبيق عندها بـ $v.";
  @override
  String get accuStandVraag =>
      "ما نسبة امتلائها الآن؟";
  @override
  String accuStand(int pct, String tijd) =>
      "المستوى: ${percent(pct)} (عند $tijd). يحسب التطبيق من هناك.";
  @override
  String get accuUitlegTitel =>
      "هكذا يقدّر التطبيق بطاريتك";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "يحسب التطبيق لكل نصف ساعة على حدة.\n\nتُشحن بطاريتك فقط بالشمس التي لا يستخدمها منزلك والأجهزة المخطط لها، ولا أسرع مما ضبطت. ومن دون شمس تعطي منزلك الكهرباء: مساءً ${_ltr('$avondKw\u00A0kW')}، وليلًا ${_ltr('$nachtKw\u00A0kW')} (اختيار التطبيق). مما يدخل إليها يعود نحو ${percent(rt)}. هذا الرقم من مصنّع واحد (Tesla Powerwall 3، نشرة البيانات 2023)؛ قد يختلف في بطاريتك. إن لم يعرف التطبيق نسبة امتلائها، يأخذ تقدير الأمس، وإلا: فارغة عند منتصف الليل. كل هذا تقدير.";
  @override
  String accuTot(String tijd) =>
      "تكفي حتى نحو $tijd.";
  @override
  String get accuTotOchtend =>
      "تكفي حتى الصباح.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: هذا المساء من بطاريتك، ابتداءً من $tijd";
  @override
  String accuAuto(String kwh) =>
      "تقدير: نحو ${_ltr('$kwh\u00A0kWh')} من بطاريتك. ما تأخذه السيارة لا يحصل عليه منزلك ليلًا.";
  @override
  String accuWhyStartStand(String kwh) =>
      "عند منتصف الليل كان فيها نحو ${_ltr('$kwh\u00A0kWh')}: من المستوى الذي أدخلته.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "عند منتصف الليل كان فيها نحو ${_ltr('$kwh\u00A0kWh')}: تقدير الأمس.";
  @override
  String get accuWhyStartLeeg =>
      "لا نعرف نسبة امتلائها: نفترض أنها كانت فارغة عند منتصف الليل.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "بطاريتك: ${_ltr('$kwh\u00A0kWh')}، ${percent(pct)} قابلة للاستخدام، الشحن والتفريغ حتى ${_ltr('$kw\u00A0kW')}.";
  @override
  String accuWhyLaden(String kwh) =>
      "تشحنها الشمس اليوم بنحو ${_ltr('$kwh\u00A0kWh')}.";
  @override
  String accuWhyHuis(String kwh) =>
      "بعد غروب الشمس يستخدم منزلك منها نحو ${_ltr('$kwh\u00A0kWh')} (الثلاجة، الإضاءة).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: نحو ${_ltr('$kwh\u00A0kWh')} من بطاريتك.";
  @override
  String accuOverzicht(String kwh) =>
      "من بطاريتك لأجهزتك: نحو ${_ltr('$kwh\u00A0kWh')} من شمسك (تقدير).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'يبقى خارج خطة اليوم وإشعاراتها.';
  @override
  String get alGedaanUitleg =>
      'لا يُحسب توفيرًا.';
  @override
  String get alGedaan =>
      'تم بالفعل';
  @override
  String get alGedaanNietGeteld =>
      'تم بالفعل. لا يُحسب توفيرًا.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: لا يتسع اليوم. لا تريد التخطيط لأي شيء بين $van و$tot.'
          : '$naam: لا يتسع غدًا. لا تريد التخطيط لأي شيء بين $van و$tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday ? '$naam: لا أحد في البيت اليوم لتشغيل الجهاز.' : '$naam: لن يكون أحد في البيت غدًا لتشغيل الجهاز.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: لا يتّسع له اليوم في الساعات الرخيصة نهارًا. شغّله متى ناسبك."
          : "$naam: لن يتّسع له غدًا في الساعات الرخيصة نهارًا. شغّله متى ناسبك.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: لا وقت اليوم خارج الساعات الغالية.'
          : '$naam: لا وقت غدًا خارج الساعات الغالية.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'على 3 أطوار يتبقى اليوم القليل جدًا من الشمس: يلزم ${_ltr(kw)} على الأقل.'
          : 'على 3 أطوار سيتبقى غدًا القليل جدًا من الشمس: يلزم ${_ltr(kw)} على الأقل.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'على طور واحد يمكن الشحن من $van إلى $tot، إن كان الشاحن أو السيارة يسمح بذلك.';
  @override
  String widgetKlaar(String tijd) =>
      'الانتهاء $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: هذا ما يمكن أن يوفّره. ما يوفّره لك تراه في «$overzichtTitel» بعد بضعة أسابيع.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'بدأت فترتك التجريبية';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'يمكن للتطبيق الآن أن يساعدك فعلًا. لذلك تبدأ اليوم فترتك التجريبية المجانية لمدة ${_ayyam(dagen, gen: true)}. هل كانت مجرد تجربة؟ أعد إعداداتك ($pad) كما كانت خلال ${_ayyam(proberen, gen: true)}، فلا تُحسب هذه الفترة التجريبية. يمكن ذلك مرة واحدة.';
  @override
  String avondNachtStil(String van, String tot) =>
      '«$stilleUrenTitel» مفعّل (${_ltr('$van\u2060–\u2060$tot')}). لذلك لا يصل هذا الإشعار: لا يخطط التطبيق حينها لشيء في الليل.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      '«$stilleUrenTitel» مفعّل (${_ltr('$van\u2060–\u2060$tot')}). يصل هذا الإشعار فقط لليلة رخيصة خارج هذه الساعات.';
  @override
  String get stilleUrenAuto => 'لا ينطبق على السيارة: فهي تشحن بهدوء.';
  @override
  String get autoBoilerWarmtepompTitel => 'السيارة وسخان الماء والمضخة الحرارية';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'مضختك الحرارية تستخدم الشمس بنفسها اليوم (${approx(_ltr('$kw\u00A0kW'))}). يبقى القليل جدًا لأجهزتك.'
          : 'مضختك الحرارية ستستخدم الشمس بنفسها غدًا (${approx(_ltr('$kw\u00A0kW'))}). يبقى القليل جدًا لأجهزتك.')
      : 'مضختك الحرارية تستخدم نهارًا ${approx(_ltr('$kw\u00A0kW'))} من الشمس. الأوقات تأخذ ذلك في الحسبان.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "لم يُحدَّث: يُستخدم الآن بيت آخر.";
  @override
  String huisKoppelingHuis(String naam) =>
      "هذا الربط خاص بـ«$naam». لا يشارك التطبيق التشغيلات والإعدادات إلا ما دام هذا البيت مستخدمًا.";
  @override
  String get huisAlleenZon =>
      "لا تُحسب إلا التشغيلات على الشمس. يرى أهل البيت أيضًا «تم بالفعل»، لليوم فقط. أما «ليس اليوم» فيبقى لك وحدك. ويرون أيضًا متى شغّلت جهازًا.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "أخذ الإعدادات من الهاتف $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "أخذ الإعدادات من الهاتف: $name";
  @override
  String get huisgenootVeranderd =>
      "غيّر أحد أهل البيت شيئًا. هل تريد أخذه أيضًا؟";
  @override
  String huisgenootEigenAnders(String wat) =>
      'مضبوط بشكل مختلف على هذا الهاتف: $wat. الأخذ يستبدل هذا أيضًا.';
  @override
  String get huisgenootBekijken =>
      "عرض";
  @override
  String get pauzeSamenTitel =>
      "إيقاف مؤقت";
  @override
  String get pauzeSamenUitleg =>
      "لا إشعارات لفترة. هل أنت غائب عن البيت؟ عندها تتوقف الخطة والأداة أيضًا، لكن في المساء الأخير يصلك إشعار اليوم التالي.";
  @override
  String get pauzeOokPlan =>
      "ولا خطة ولا أداة أيضًا (أنا خارج البيت)";
  @override
  String get huisToevoegenNog =>
      "إضافة بيت آخر";
  @override
  String get jeGegevens =>
      "هاتف جديد";
  @override
  String titelMetHuis(String titel, String huis) =>
      "$titel · ${isolateOwnName(huis, rtl: true)}";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'قواعد الحساب منشورة للجميع';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "البيوت";
  @override
  String get huisToevoegen =>
      "إضافة بيت ثانٍ";
  @override
  String get huisToevoegenUitleg =>
      "مثلًا بيت العطلات. لكل بيت مكانه وألواحه وأجهزته وسجله.";
  @override
  String get huisToevoegenKnop =>
      "إضافة";
  @override
  String get huisNaamDit =>
      "اسم هذا البيت";
  @override
  String get huisNaamNieuw =>
      "اسم البيت الجديد";
  @override
  String get huisNaamThuis =>
      "البيت";
  @override
  String get huisNaamVakantie =>
      "بيت العطلات";
  @override
  String get huisNieuwStart =>
      "يبدأ البيت الجديد بالإعدادات نفسها، بلا سجل. بعد ذلك اختر في الإعدادات ($grpPlaatsPanelen) مكان هذا البيت وألواحه.";
  @override
  String huisWisselMislukt(String name) =>
      "لم ينجح التبديل. ما زلت في $name. حاول مرة أخرى لاحقًا.";
  @override
  String huisWisselVraag(String name) =>
      "الانتقال إلى $name؟ سيبدأ التطبيق من جديد بإعدادات ذلك البيت وسجله.";
  @override
  String get huisWisselen =>
      "انتقال";
  @override
  String get huisInGebruik =>
      "قيد الاستخدام";
  @override
  String get huisHernoemen =>
      "إعادة التسمية";
  @override
  String get huisVerwijderen =>
      "إزالة البيت";
  @override
  String huisVerwijderVraag(String name) =>
      "إزالة $name؟ ستُحذف إعدادات ذلك البيت وسجله. لا يمكن التراجع.";
  @override
  String huisOpties(String naam) =>
      "خيارات $naam";
  @override
  String get huisAppBreed =>
      "اللغة والإشعارات وشراؤك تسري على كل البيوت. أهل البيت مرتبطون ببيت واحد. ملف الهاتف الجديد يحتوي على كل البيوت.";
  @override
  String batterijAvond(String kwh) =>
      "تقدير: بعد غياب الشمس تعطي بطاريتك نحو ${_ltr('$kwh\u00A0kWh')} للمساء.";
  @override
  String get batterijWhyTitel =>
      "هكذا نقدّر بطاريتك";
  @override
  String get batterijWhyRendement =>
      "مما تُدخله الشمس، يعود نحو \u206689%\u2069: يضيع جزء عند الشحن وجزء عند التفريغ. هذا الرقم من شركة مصنّعة واحدة (Tesla Powerwall 3، ورقة البيانات 2023). قد تختلف بطاريتك.";
  @override
  String get batterijWhyOnzeker =>
      "هذا تقدير: الشمس واستهلاكك الفعلي ومستوى البطارية قد تختلف.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "مضخة المسبح";
  @override
  String get ogGeneratorKnop =>
      "المولّد";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "سأشغّل المولّد لمدة $duur ($kw كيلوواط).";
  @override
  String get ogGeneratorUren =>
      "لكم من الوقت؟";
  @override
  String get ogGeneratorKw =>
      "كم كيلوواط يدخل البطارية؟";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "يُحسب في ذلك اليوم ${_ltr('+$kwh')} كيلوواط ساعة، في اللحظة التي تكون فيها البطارية في أدنى مستوى. هذه أرقامك أنت.";
  @override
  String ogGenerator(String kwh) =>
      "المولّد: ${_ltr('+$kwh')} كيلوواط ساعة";
  @override
  String get ogInProcent =>
      "بالنسبة المئوية";
  @override
  String get ogInVolt =>
      "بالفولت";
  @override
  String get ogVoltUitleg =>
      "قِس الجهد بعد أن تبقى البطارية 6 ساعات دون شحن أو تفريغ. مثلًا في الصباح الباكر، قبل أن تصل الشمس إلى الألواح، مع إطفاء أكبر عدد ممكن من الأجهزة. تحت الحمل تبدو البطارية أفرغ مما هي عليه. الجدول من Trojan لبطاريات الرصاص الحمضية السائلة عند \u206625\u00A0°C\u2069. لبطاريات AGM أو الجل هو تقدير.";
  @override
  String get inAgenda =>
      "إضافة إلى التقويم";
  @override
  String agendaTitel(String apparaat) =>
      "شغّل: $apparaat";
  @override
  String get agendaMislukt =>
      "لم يُعثر على تقويم في هذا الهاتف.";
  @override
  String get csvKnop =>
      "السجل كجدول بيانات (CSV)";
  @override
  String get fooiUitleg =>
      "تساعد الإكرامية في دفع تكاليف الخوادم الخاصة بالطقس وأسعار الكهرباء والمشاركة مع من يسكنون معك، وتكاليف التطوير نفسه مثل GitHub. هكذا يبقى SunMoment بلا إعلانات وبلا حساب، ومجانيًا لمن لا يستطيع الدفع. الإكرامية اختيارية: لا تحصل مقابلها على أي شيء إضافي.";
  @override
  String fooiKnop(String prijs) =>
      "إكرامية $prijs";
  @override
  String get fooiDank =>
      "شكرًا على الإكرامية.";
  @override
  String get fooiMinder =>
      "واحد أقل";
  @override
  String get fooiMeer =>
      "واحد أكثر";
  @override
  String get fooiAantal =>
      "عدد الإكراميات";
  @override
  String get fooiAantalInPlay =>
      "أكثر من واحد؟ اختر العدد في شاشة الدفع في Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "سعرك الخاص لكل kWh";
  @override
  String get allInUitleg =>
      "مع الأسعار بالساعة تدفع أكثر من سعر سوق الكهرباء. أدخل ما يُضاف لكل kWh كما هو في فاتورتك أو عقدك: الضرائب وهامش المورّد، وكلاهما دون ضريبة القيمة المضافة. عندها ترى تكلفة كل تشغيل بالسنتات. دون هذه الأرقام ترى فقط الرخيص والغالي. أفرغ الحقول لحذف سعرك.";
  @override
  String get allInBelasting =>
      "الضرائب لكل kWh (دون ضريبة القيمة المضافة)";
  @override
  String get allInOpslag =>
      "هامش المورّد لكل kWh (دون ضريبة القيمة المضافة)";
  @override
  String get allInBtw =>
      "ضريبة القيمة المضافة";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "مثال: عند سعر في سوق الكهرباء قدره ${_ltr(beurs)} لكل kWh تدفع ${_ltr(prijs)} لكل kWh.";
  @override
  String beurtKost(String bedrag) =>
      "${_ltr(bedrag)} بسعرك";
  @override
  String get vergelijkFormule =>
      "احسب المتوسط بسعرك الخاص";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "متوسط ${_saat(uren)} يعرفها التطبيق، وكل ساعة لها الوزن نفسه. فاتورتك السنوية أدق: فهي تحسب متى استخدمت الكهرباء فعلًا.";
  @override
  String get voorproefTitel =>
      "التصدير إلى الشبكة سنويًا";
  @override
  String get voorproefVeld =>
      "kWh المصدّرة العام الماضي (من فاتورتك السنوية)";
  @override
  String voorproefTekst(String kwh) =>
      "تصدّر إلى الشبكة ${approxKwh(kwh)} سنويًا.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "مع ${_marrat(n)} أسبوعيًا على طاقتك الشمسية، يذهب إلى الشبكة ${approxKwh(kwh)} أقل سنويًا. هذا تقدير.";
  @override
  String get voorproefStaffels =>
      "بعض المورّدين يحتسبون تكاليف التصدير على شرائح: فوق عدد معيّن من kWh تدفع مبلغًا أعلى. يمكن لمورّدك أن يخبرك كيف يسري ذلك عليك.";
  @override
  String balkonTitel(int watt) =>
      "ماذا تعطي \u2066$watt W\u2069 على شرفتي؟";
  @override
  String get balkonUitleg =>
      "مجرد تجربة: إعداداتك لا تتغير. يحسب التطبيق بألواح شمسية عادية قوة كل منها \u2066430\u00A0Wp\u2069. اختر أدناه قوة مجموعتك.";
  @override
  String get balkonRechtop =>
      "عموديًا (على درابزين الشرفة)";
  @override
  String get balkonSchuin =>
      "مائلًا (على الأرض أو على سطح مستوٍ)";
  @override
  String balkonJaar(String kwh) =>
      "في سنة عادية ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "اليوم، مع الطقس الحالي: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "هذا ما تنتجه الألواح. توفّر فقط على ما يستخدمه منزلك في تلك اللحظة؛ والباقي يذهب غالبًا إلى الشبكة دون تعويض.";
  @override
  String get balkonNietOpgeslagen =>
      "هذا تقدير بوحدة kWh. لم يُحفظ شيء. يحسب التطبيق لشرفة بلا ظل. إذا وقع ظل عليها، فالناتج أقل.";
  @override
  String get stroomkaartTitel =>
      "السعر لكل ساعة";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "السعر لكل ساعة. رخيص: $goedkoop. غالٍ: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "بسعرك: من ${approx(laag)} إلى ${approx(hoog)} لكل kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "في البيت حسب اليوم";
  @override
  String get weekroosterUitleg =>
      "مثلًا في البيت يوم الاثنين وفي العمل يوم الأربعاء. عندها ينتظر المجفف والأجهزة التي بلا مؤقت حتى يكون أحد في البيت.";
  @override
  String get weekroosterThuis =>
      "في البيت";
  @override
  String get weekroosterWegWisselt =>
      "خارج البيت، الوقت يختلف";
  @override
  String weekroosterWegTot(String tijd) =>
      "خارج البيت، في البيت من $tijd";
  @override
  String get weekroosterGelijk =>
      "كل يوم مثل الآخر";
  @override
  String get huisInstellingenOvernemen =>
      "أخذ الإعدادات من أهل البيت";
  @override
  String get huisInstellingenVraag =>
      "هل تريد أخذ إعدادات أهل بيتك؟";
  @override
  String get huisInstellingenUitleg =>
      "يصبح مكانك وسطحك وأجهزتك ومؤقتاتك وعقدك وأسعارك وشركة الشبكة والسيارة كما في الهاتف الآخر. تبقى إشعاراتك ولغتك و«$grpThuisWeg» وشراؤك والربط لك.";
  @override
  String get huisInstellingenKnop =>
      "أخذ الإعدادات";
  @override
  String get huisInstellingenKlaar =>
      "تم أخذ الإعدادات";
  @override
  String get huisInstellingenFout =>
      "لم ينجح ذلك. حاول مرة أخرى لاحقًا.";
  @override
  String get huisInstellingenDelen =>
      "يحصل أهل بيتك أيضًا على مكانك وسطحك وأجهزتك ومؤقتاتك وعقدك وأسعارك وسيارتك، مشفّرة، ليأخذوها إن أرادوا. لا يحدث ذلك من تلقاء نفسه أبدًا. يرون أيضًا اسم هذا الهاتف.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "مشاركة إعداداتي مع أهل البيت";
  @override
  String wegVanTot(String van, String tot) =>
      "خارج البيت من $van حتى $tot ضمنًا";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "أنت خارج البيت حتى $tot ضمنًا. لا خطة ولا إشعارات حتى ذلك الحين.${offGrid ? " يتابع التطبيق البطارية فقط." : ""}";
  @override
  String get wegTerug =>
      "عدتُ";
  @override
  String get wegWidget =>
      "أنت خارج البيت";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "ستكون خارج البيت غدًا";
  @override
  String get dakPlatLiggend =>
      'مسطّحة تمامًا (${approx(_ltr('0–5°'))})';
  @override
  String get dakOostWest =>
      'سطح مستوٍ نحو الشرق والغرب؟ اجعله جزأين';
  @override
  String get warmtepompVraag =>
      'مضخة حرارية للتدفئة';
  @override
  String warmtepompKw(String kw) =>
      'نهارًا في الشتاء ${approx(_ltr('$kw\u00A0kW'))}';
  @override
  String get warmtepompInfo =>
      'هذا تقدير. في الشتاء تستهلك المضخة الحرارية الكهرباء في النهار أيضًا. تذهب هذه الكهرباء أولًا إلى المضخة، فيبقى قدر أقل من الشمس لأجهزتك. في الأيام الأدفأ يحسب التطبيق قدرًا أقل من استهلاك المضخة، وفي الأيام الدافئة لا يحسب شيئًا. ربما يُظهر تطبيق مضختك الحرارية كم تستهلك في النهار. لا تحسب الماء الساخن هنا. يسأل التطبيق عنه عند سخان الماء.';
  @override
  String prijsVannachtTitel(String venster) =>
      'أرخص الليلة: ${_ltr(venster)}';
  @override
  String get avondmeldingNacht =>
      'الإشعار المسائي: ليلة أرخص';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "ما يرسله التطبيق";
  @override
  String get privacyKopWeer =>
      "الطقس";
  @override
  String get privacyKopHuisgenoten =>
      "أهل البيت";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "بلا حساب. التطبيق لا يرسل إلينا شيئًا نستطيع قراءته.",
        "لا تصلنا إلا رسالة ملاحظات ترسلها بنفسك.",
        "تبقى كل إعداداتك على هاتفك، إلا إذا ربطت أهل بيتك. مع عقد ديناميكي يجلب هاتفك أيضًا ملف أسعار منطقتك السعرية من Bunny.net.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "يطلب هاتفك التوقعات بنفسه (بيانات من هيئات أرصاد جوية، منها هيئة الأرصاد الألمانية DWD). وكما في أي طلب عبر الإنترنت، يرى مصدر الطقس عنوان IP الخاص بك.",
        "توقعاتك مُعدّة لمكانك أنت. ينزّل هاتفك منطقة كبيرة من ملفات الطقس الخاصة بنا لدى Bunny.net، ثم يختار منها مكانك بنفسه. وهكذا لا يعرف أحد أين تسكن. وكما في أي طلب عبر الإنترنت، ترى Bunny.net عنوان IP الخاص بك، لكنها لا ترى مكانك ولا إعداداتك.",
        "Bright Sky احتياطي فقط: إذا تعذّرت ملفات الطقس الخاصة بنا، يطلب هاتف Android الطقس من Bright Sky. ويحصل Bright Sky حينها على موقعك مقرّبًا إلى منطقة تبلغ نحو \u206610\u2069 كم. ليس على iPhone وiPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "فقط إذا ربطت أهل بيتك.",
        "عندها تمر قائمتك بالأجهزة التي شغّلتها ومتى، وإعدادات بيتك (المكان والسطح والأجهزة والعقد)، مشفّرةً عبر برنامجنا الصغير لدى Bunny.net. ويمر معها أيضًا أي جهاز علّمته اليوم بأنه تم بالفعل. لا يُحسب ذلك توفيرًا أبدًا.",
        "لا يمكننا قراءتها. لا يأخذ أحد أهل البيت إعداداتك إلا بضغطة زر منه، ولا يحدث ذلك تلقائيًا أبدًا.",
      ];
  @override
  String get privacyAllesLezen =>
      "اقرأ الكل";
  @override
  String get beloftesKop =>
      "وعود يمكنك التحقق منها";
  @override
  String get belofteAccount =>
      "بلا حساب";
  @override
  String get belofteAccountCheck =>
      "لا تنشئ حسابًا لدينا ولا تسجّل الدخول إلينا.";
  @override
  String get belofteTracking =>
      "بلا تتبّع";
  @override
  String belofteTrackingCheck(String online) =>
      "في «$online» ترى أحدث طلبات التطبيق وإلى أين ذهبت.";
  @override
  String get belofteData =>
      "بياناتك ملكك";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: كل بياناتك في ملف واحد.";
  @override
  String get belofteSom =>
      "لكل توفير حساب";
  @override
  String get belofteSomCheck =>
      "اضغط على (i) بجانب التوفير.";
  @override
  String get belofteOnafhankelijk =>
      "مستقل";
  @override
  String get belofteOnafhankelijkCheck =>
      "لا اتفاقات مع شركات الطاقة. لا إعلانات، لا اشتراك.";
  @override
  String get helpVerbeterenTitel =>
      "ساعد في تحسين SunMoment";
  @override
  String get helpVerbeterenKort =>
      "أرسل بضعة أرقام تقرؤها أولًا بنفسك";
  @override
  String get helpVerbeterenUitleg =>
      "لا يحتوي SunMoment على أي برنامج تتبّع. هل تريد المساعدة؟ فأرسل هذه الأرقام. تراها أدناه تمامًا كما ستظهر في الرسالة. لا يُرسَل شيء تلقائيًا: أنت من يرسل الرسالة، ويمكنك حذف أي جزء منها قبل ذلك.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'نحو\u00A0';
  @override
  String percent(Object n) => _ltr('$n%');
  @override
  String withKwh(Object n) => _ltr('$n\u00A0kWh');
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "كل شيء مجاني لك";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "ليست لديك ألواح شمسية وتدفع السعر نفسه طوال اليوم. إذن لا يوجد ما يحتاج إلى فتح: كل ما في التطبيق يبقى مجانيًا. إذا أضفت ألواحًا أو ساعات رخيصة أو أسعارًا بالساعة، يمكنك أن تبدأ بنفسك من هنا الفترة التجريبية المجانية لمدة ${_ayyam(dagen, gen: true)}."
      : "ليست لديك ألواح شمسية وتدفع السعر نفسه طوال اليوم. إذن لا يوجد ما يحتاج إلى فتح: كل ما في التطبيق يبقى مجانيًا. إذا أضفت ألواحًا أو ساعات رخيصة أو أسعارًا بالساعة، تبدأ عندها الفترة التجريبية المجانية لمدة ${_ayyam(dagen, gen: true)}.";
  @override
  String get koopMens =>
      "شراؤك يغطي تكاليف توقعات الطقس، ويُبقي التطبيق بلا إعلانات وبلا حساب في SunMoment.";
  @override
  String get vergelijkEenUitleg =>
      "تدفع السعر نفسه طوال اليوم. هل يوفّر لك عقد بساعات رخيصة المال؟ أدخل أسعار عرض وجدته بنفسك.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "سعرك الآن: ${_ltr(prijs)} لكل كيلوواط ساعة.";
  @override
  String get vergelijkGoedkoop =>
      "السعر في الساعات الرخيصة، شاملًا كل شيء";
  @override
  String get vergelijkDuur =>
      "السعر في الساعات الغالية، شاملًا كل شيء";
  @override
  String get vergelijkEigenPrijsNodig =>
      "أدخل أولًا سعرك لكل كيلوواط ساعة. عندها يستطيع التطبيق المقارنة.";
  @override
  String get vergelijkEenAltijd =>
      "بهذه الأسعار يكون سعرك أقل دائمًا.";
  @override
  String get vergelijkUrenAltijd =>
      "بهذه الأسعار يكون العقد ذو الساعات الرخيصة أرخص دائمًا. حتى سعره في الساعات الغالية أقل من سعرك.";
  @override
  String vergelijkDrempel(int procent) =>
      "لا توفّر الساعات الرخيصة المال إلا إذا استخدمت أكثر من ${percent(procent)} من كهربائك في الساعات الرخيصة.";
  @override
  String get vergelijkUurUitleg =>
      "لديك عقد بأسعار بالساعة. قارن ما دفعته في المتوسط بسعر ثابت واحد.";
  @override
  String get vergelijkGemiddeld =>
      "المدفوع في المتوسط لكل كيلوواط ساعة، شاملًا كل شيء (من فاتورتك)";
  @override
  String get vergelijkVast =>
      "سعر ثابت للمقارنة، شاملًا كل شيء";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "مع الأسعار بالساعة دفعت نحو ${_ltr(verschil)} أقل لكل كيلوواط ساعة من هذا السعر الثابت.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "هذا السعر الثابت أقل بنحو ${_ltr(verschil)} لكل كيلوواط ساعة مما دفعته مع الأسعار بالساعة.";
  @override
  String get vergelijkGelijk =>
      "بهذه الأسعار تكون الكلفة متقاربة.";
  @override
  String get vergelijkZonderPrijzen =>
      "املأ السعرين أعلاه، وعندها يقارن التطبيق.";
  @override
  String get vergelijkGrens =>
      "لا يُحسب هنا إلا السعر لكل كيلوواط ساعة. الرسوم الشهرية الثابتة والخصومات غير محسوبة؛ قارنها بنفسك. لا يذكر التطبيق أي مورّد.";
  @override
  String get prijzenVeranderdTitel =>
      "هل تغيّرت أسعارك؟";
  @override
  String get prijzenVeranderdTekst =>
      "قد تتغيّر الأسعار، مثلًا مع سنة جديدة أو عقد جديد. ألقِ نظرة على آخر فاتورة. مع الأسعار الصحيحة تكون المبالغ في التطبيق صحيحة.";
  @override
  String get prijzenNakijken =>
      "راجِع الأسعار";
  @override
  String get prijzenKloppen =>
      "ما زالت صحيحة";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "آخر مراجعة لقواعد بلدك ومبالغه: ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'الكهرباء والسعر';
  @override
  String get zonnepanelenGeen =>
      'ألواح شمسية: لا يوجد';
  @override
  String get geenAuto =>
      'لا سيارة';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, zero: 'السيارة: $phases طور، ${_ltr('$amps\u00A0A')}', one: 'السيارة: طور واحد، ${_ltr('$amps\u00A0A')}', two: 'السيارة: طوران، ${_ltr('$amps\u00A0A')}', few: 'السيارة: $phases أطوار، ${_ltr('$amps\u00A0A')}', many: 'السيارة: $phases طورًا، ${_ltr('$amps\u00A0A')}', other: 'السيارة: $phases طور، ${_ltr('$amps\u00A0A')}');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => 'سيارتان';
  @override
  String get kwhPerBeurtVraag =>
      'كم من الكهرباء يستهلك التشغيل الواحد؟';
  @override
  String kwhStandaard(String v) =>
      'لا تعرف؟ اتركها على $v.';
  @override
  String get drogerSoortVraag =>
      'ما نوع المجفف لديك؟';
  @override
  String get drogerCondens =>
      'مجفف بالتكثيف أو بالتهوية';
  @override
  String get drogerWarmtepomp =>
      'مجفف بمضخة حرارية';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'المجفف بمضخة حرارية يستهلك كهرباء أقل بكثير. نحسب نحو $kwh لكل تشغيل. هذا تقدير: إن كنت تعرف الرقم الدقيق فغيّره أدناه.';
  @override
  String get stilleUrenUitleg =>
      'لا يخطط التطبيق أي تشغيل في هذه الساعات، حتى لو كانت الكهرباء أرخص حينها. مفيد إن كان لديك جيران.';
  @override
  String get stilleUrenVan =>
      'من';
  @override
  String get wakkerUrenTitel =>
      'متى تكون مستيقظًا؟';
  @override
  String get stilleUren2Titel =>
      'وقت راحة في النهار أيضًا';
  @override
  String get stilleUrenTot =>
      'إلى';
  @override
  String get resetTitel =>
      'أُعيد ضبط إعداد واحد';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'عند التشغيل لم يستطع التطبيق قراءة إعداد واحد. عاد كما كان في البداية. تحقّق في الإعدادات من أن كل شيء صحيح.' : 'عند التشغيل لم يستطع التطبيق قراءة إعداد واحد في «$groep». عاد كما كان في البداية. تحقّق هناك في الإعدادات من أن كل شيء صحيح.';
  // r4-c
  @override
  String get crashKaartTitel => 'حدث خطأ ما';
  @override
  String get crashKaartTekst =>
      'هل تريد إرسال تقرير؟ سترى أولًا ما فيه. لا يُرسَل شيء من تلقاء نفسه.';
  @override
  String get crashKaartKnop => 'عرض التقرير';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'ليس اليوم';
  @override
  String get vandaagNietAlle => 'الكل: ليس اليوم';
  @override
  String get alGedaanNietOpZon => 'تم بالفعل (ليس بكهرباء الشمس)';
  @override
  String get alGedaanTeltNiet => 'تم بالفعل، ليس بكهرباء الشمس. لا يُحسب توفيرًا.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu، $naam: ليس اليوم أو تم بالفعل';
  @override
  String drogerMorgen(String tijd) => 'غدًا في $tijd يتسع وقت الشمس للمجفف.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'في الشتاء: مساء الأحد أفضل يوم للغسيل في الأسبوع، إن وُجد. وفي يوم مشمس إشعار في الصباح.';
  @override
  String get meldingAvondSub =>
      'في المساء السابق ليوم مشمس: ما تجهّزه للغد.';
  @override
  String meldingGemist(int n) =>
      'لم يصل الإشعار الصباحي ${_marrat(n)} في الأيام الأخيرة. غالبًا يوقف الهاتف التطبيق لتوفير البطارية.';
  @override
  String get balkUitlegKnop => 'ماذا تعني الأشرطة؟';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'الشمس ودرجة الحرارة';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'اليوم أكثر شمس بين $from و$to.'
          : 'غدًا أكثر شمس بين $from و$to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'شمس قليلة اليوم.' : 'شمس قليلة غدًا.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'حتى \u2066$graden\u00A0°${fahrenheit ? 'F' : 'C'}\u2069.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'حتى \u2066$graden\u00A0°${fahrenheit ? 'F' : 'C'}\u2069';
  @override
  String get wasBuiten =>
      'هل تنشر الغسيل في الخارج؟ الشمس والدفء يساعدان. لا يعرف التطبيق إن كانت ستمطر.';
  @override
  String somInJaar(int jaar, String som) => 'في عام $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'بياناتك في ملف واحد';
  @override
  String get verhuisUitleg =>
      'اجمع إعداداتك وسجلّك في ملف واحد. أرسله إلى نفسك، مثلًا بالبريد الإلكتروني أو إلى السحابة. ثم افتحه هنا على هاتفك الجديد. الملف أيضًا نسخة من بياناتك يمكنك قراءتها.\n\nفي الملف مكان سكنك، فلا تشاركه إلا مع نفسك. مفتاح بيتك ليس فيه: اربط الهاتف الجديد من جديد. تستعيد شراءك بزر «$herstelKnop» في $instellingen ← $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'إنشاء الملف ومشاركته';
  @override
  String get verhuisOpenen =>
      'فتح ملف';
  @override
  String get verhuisVervangVraag =>
      'نقل البيانات إلى هنا؟';
  @override
  String get verhuisOverzetten =>
      'نقل';
  @override
  String get verhuisKlaar =>
      'تم: بياناتك الآن على هذا الهاتف.';
  @override
  String get verhuisFoutGeenBestand =>
      'هذا ليس ملفًا من SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'هذا الملف من إصدار أحدث من SunMoment. حدّث التطبيق أولًا.';
  @override
  String get verhuisFoutKapot =>
      'هذا الملف تالف. اختر ملفًا آخر من SunMoment، مثل نسخة احتياطية أقدم، أو أنشئ ملفًا جديدًا.';
  @override
  String get verhuisGeenDeelscherm =>
      'المشاركة لا تعمل على هذا الهاتف.';
  @override
  String get verhuisHuizenOntbreken =>
      "تنبيه: هذا الملف فيه البيت قيد الاستخدام فقط.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: بياناتي';
  @override
  String get verhuisNotitie =>
      'إعداداتك وسجلّك من SunMoment. افتح SunMoment على هاتفك الجديد واضغط في الشاشة الأولى على «$alElders ← $verhuisStart». أو لاحقًا: $instellingen ← $grpApp ← $jeGegevens. فيه مكان سكنك: لا تشاركه إلا مع نفسك.';
  @override
  String get verhuisStart =>
      'هاتف جديد أو نسخة احتياطية؟ استرجع بياناتك';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'هل على لوح الشرفة ظل؟'
      : 'هل على سطحك ظل؟';
  @override
  String get schaduwUitleg =>
      'هل أمام الشمس شجرة أو بيت؟ اختر حتى أي ساعة أو من أي ساعة تكون ألواحك في الظل. في تلك الساعات يحسب التطبيق ضوء السماء فقط، لا الشمس نفسها. الظل يتغير مع الفصول، لذلك هذا تقدير.';
  @override
  String get schaduwTot =>
      'ظل حتى نحو';
  @override
  String get schaduwVanaf =>
      'ظل من نحو';
  @override
  String get schaduwGeen =>
      'لا يوجد';
  @override
  String ampSpoken(int amps) => '$amps أمبير';
  @override
  String kwhSpoken(int kwh) => '$kwh كيلوواط ساعة';
  @override
  String get autoKlaarVraag =>
      'في أي ساعة يجب أن تكون السيارة مشحونة؟';
  @override
  String get autoKwhVraag =>
      'كم تشحن عادةً؟';
  @override
  String get autoKwhUitleg =>
      'تقريبًا كم كيلوواط ساعة تضيف الشحنة المعتادة إلى البطارية. كثير من السيارات وأجهزة الشحن تعرض ذلك بعد الشحن. إن لم تكن تعرف، يذكر التطبيق الفترة الرخيصة كلها.';
  @override
  String get autoKwhWeetNiet =>
      'لا أعرف';
  @override
  String get autoKwhAnders =>
      "كمية أخرى";
  @override
  String get autoZelfZetten =>
      'التطبيق لا يبدأ الشحن بنفسه. اضبط هذا الوقت في تطبيق سيارتك أو على الشاحن.';
  @override
  String get autoTijdMaaktNietUit =>
      "السيارة: الأسعار لا تكاد تختلف من ساعة إلى أخرى. الوقت لا يكاد يغيّر فاتورتك.";
  @override
  String get autoPrijzenNogNiet =>
      "السيارة: أسعار الساعات حتى الساعة التي يجب أن تكون فيها السيارة مشحونة لم تصدر بعد. تصدر عادةً خلال فترة بعد الظهر أو المساء.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'ستُستبدل الإعدادات والسجل على هذا الهاتف بما في الملف.'
      : 'ستُستبدل الإعدادات والسجل على هذا الهاتف بما في الملف المؤرخ ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'سيلاحظ أهل بيتك ذلك: ستُستبدل تشغيلات هذا الهاتف.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "يُستبدل البيت $naam فقط. تبقى بيوتك الأخرى كما هي.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "لا تُضاف البيوت الأخرى من الملف: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "تُضاف البيوت الأخرى من الملف: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'السيارة: اشحن من $from إلى $to. الكهرباء عندها أرخص.'
          : 'السيارة: اشحن من $from إلى $to (${_ltr('$kwh\u00A0kWh')}). الكهرباء عندها أرخص.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'السيارة: الكهرباء رخيصة بالقدر نفسه في كل ساعة حتى $to. اشحن متى يناسبك.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'السيارة: اشحن من $from إلى $to (${_ltr('$kwh\u00A0kWh')}). الساعات الرخيصة وحدها لا تكفي لذلك.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'السيارة: حتى $to لا يكفي الوقت لشحن ${_ltr('$kwh\u00A0kWh')}. اشحن من $from إلى $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'يتسع هذا الوقت لنحو $fits\u00A0كيلوواط ساعة. هل تريد أكثر؟ في $waar، اجعل وقت امتلاء السيارة أبعد.';
  // top10-c
  @override
  String get feedbackZin =>
      'هذه الجملة خاطئة';
  @override
  String get feedbackZinUitleg =>
      'هل في التطبيق جملة خاطئة أو غريبة؟ انسخها في الأسفل واكتب كيف تكون أفضل. ترسل معها لغتك وأسماء آخر الشاشات التي فتحتها؛ تراها في الأسفل.';
  @override
  String get feedbackZinSjabloon =>
      'الجملة في التطبيق:\n\nالأفضل هكذا:\n';
  @override
  String get maandDelenTip =>
      'مشاركة كصورة';
  @override
  String get deelPlaatjeUitleg =>
      'هذه هي الصورة التي ستشاركها. لا يظهر عليها اسم ولا مدينة.';
  @override
  String get deelOpPlay =>
      'SunMoment على Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment على App Store';
  @override
  String get weerdataKortZonder =>
      'الطقس: \u2066DWD (CC BY 4.0)\u2069.';
  @override
  String ogKrapVanaf(int weekday) =>
      'من يوم ${weekdagLang(weekday)} قد لا تكفي بطاريتك.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'من يوم ${weekdagLang(weekday)} قد لا تكفي بطاريتك. الأفضل أن تغسل يوم ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'سعر الكيلوواط ساعة حينها $at، وفي وقت عادي $normal. هذا ليس أرخص، لذلك لا يحسب التطبيق هنا أي توفير.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'الشتاء: شمس قليلة';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'تحصل ألواح شرفتك على شمس قليلة حتى ${maandNaam(maand)} تقريبًا. في يوم مشمس سترى هنا أفضل وقت كالمعتاد.'
      : 'تحصل ألواحك على شمس قليلة حتى ${maandNaam(maand)} تقريبًا. في يوم مشمس سترى هنا أفضل وقت كالمعتاد.';
  @override
  String netTip(String van, String tot) =>
      "أفضل للشبكة: بين $van و$tot استخدم أقل ما يمكن من الكهرباء. الإضاءة والتلفاز والحاسوب المحمول لا مشكلة فيها.";
  @override
  String get netTipBron =>
      'المصدر: الحكومة الهولندية (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'يفتح في المتصفح';
  @override
  String get nieuwTitel =>
      'ما الجديد';
  @override
  String get nieuwTekst =>
      "يمكنك الآن ربط عدّادك أو العاكس أو بطارية المنزل، عادةً عبر الواي فاي في بيتك. عندها ترى ما يحدث فعلًا الآن، وأيضًا في رسوم بيانية تحت «$meerKnop».";
  @override
  String get onlineTitel =>
      'ماذا فعل التطبيق على الإنترنت؟';
  @override
  String get onlineUitleg =>
      'آخر \u206650\u2069 مرة جلب فيها التطبيق شيئًا من الإنترنت أو أرسل شيئًا. تبقى هذه القائمة على هاتفك. هل ظهرت كلمة «فشل»؟ هذا طبيعي إذا انقطع عنك الإنترنت قليلًا. سيحاول التطبيق مرة أخرى لاحقًا. ‏Bunny.net وBright Sky هما الخوادم التي يجلب منها التطبيق الطقس والأسعار. ليست في هذه القائمة: الشراء والإكرامية والتقييم. يتولّاها هاتفك بنفسه عبر Google Play أو App Store.';
  @override
  String get onlineLeeg =>
      'لا شيء بعد.';
  @override
  String get onlineWissen =>
      "مسح القائمة";
  @override
  String get onlineVaakGelezen =>
      "ما يقرؤه التطبيق على الإنترنت كل دقيقة، مثل جهاز عبر الإنترنت، يظهر هنا آخر 10 مرات فقط.";
  @override
  String get onlineWeerBestanden =>
      'الطقس (ملفات طقس خاصة بنا، Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'الطقس (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'أسعار الكهرباء (Bunny.net)';
  @override
  String get onlineNettarief =>
      'تعرفة الشبكة (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'أُرسل: منطقة كبيرة حول بلدتك (بحجم بلد تقريبًا). ليس مكان سكنك.';
  @override
  String get onlineStuurtPlaats =>
      'أُرسل: بلدتك مقرّبة إلى نحو \u206610 كم\u2069، والتاريخ';
  @override
  String get onlineStuurtZone =>
      'أُرسل: منطقة السعر والتاريخ';
  @override
  String get onlineStuurtNetbedrijf =>
      'أُرسل: شركة الشبكة الخاصة بك';
  @override
  String get onlineStuurtNiets =>
      'أُرسل: لا شيء عنك';
  @override
  String get onlineStuurtHuis =>
      'أُرسل: رمز عشوائي لبيتك وآخر لهذا الهاتف (ليس رقم هاتفك)، ورقم تحقق. الباقي مشفّر.';
  @override
  String get onlineGelukt =>
      'تم';
  @override
  String get onlineNietNieuw =>
      'تم، لا جديد';
  @override
  String get onlineMislukt =>
      'فشل';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'رسوم التصدير لكل kWh';
  @override
  String get tariefKostenVraag =>
      'كم تدفع عن كل kWh تصدّره إلى الشبكة؟ إن كنت لا تدفع شيئًا، فاترك الحقل فارغًا.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'هذا أكثر من سعر الكهرباء لديك. هل تقصد $amount؟';
  @override
  String tariefSaldeertKosten(String cost) =>
      'ما دام لديك صافي القياس، فكل kWh تستعمله بنفسك يوفّر رسوم التصدير: نحو $cost.';
  @override
  String get tariefSaldeertVraag =>
      'ما دام لديك صافي القياس، فالتوقيت يوفّر القليل. هل تدفع رسوم تصدير؟ أدخلها في «سعر الكهرباء لديك».';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'بتعرفتك، كل kWh تستعمله بنفسك يوفّر الآن $now (رسوم التصدير)، ومن $fromYear يوفّر $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'بتعرفتك: شراء الكهرباء يكلف $prijs لكل kWh، والتصدير للشبكة يعطي $terug ويكلف $kosten. فكل kWh تستعمله بنفسك يوفّر $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'ما دام لديك صافي القياس، يُخصم ما تصدّره مما تأخذه من الشبكة. لكنك تدفع رسوم التصدير على كل ما تصدّره. فكل kWh تستعمله بنفسك يوفّر $kosten.';
  @override
  String get bronTerugleverkosten =>
      'رسوم التصدير: المبلغ الذي أدخلته بنفسك، من كشف الحساب السنوي أو قائمة الأسعار.';
  @override
  String get waarom =>
      'لماذا؟';
  @override
  String get waaromMoment =>
      'لماذا هذا الوقت؟';
  @override
  String waaromVan(String naam) =>
      '$naam: لماذا هذا الوقت؟';
  @override
  String get zoRekenenWe =>
      'هكذا نحسب';
  @override
  String get bronnenKop =>
      'المصادر';
  @override
  String get weerBronHint => 'يعرض مصدر الطقس';
  @override
  String get alleBronnen =>
      'كل المصادر';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      "في وقت عادي (بدء بين $van و$tot) يكون ذلك في المتوسط ${_kwh(kwh)} (${approxPercent(pct)}).";
  @override
  String get regelBesteStart =>
      'يقارن التطبيق أوقات البدء بفاصل نصف ساعة ويختار الوقت الذي تغطي فيه الشمس التشغيلات أكثر.';
  @override
  String get regelNaWas =>
      'لا يبدأ المجفف إلا بعد انتهاء الغسالة.';
  @override
  String regelNaVenster(int pct, int min) =>
      "لم يعد التشغيل يتّسع في أكثر أوقات اليوم شمسًا. بعدها تغطي الشمس ${approxPercent(pct)}؛ ومن ${percent(min)} يخطّط له التطبيق مع ذلك.";
  @override
  String get regelNaElkaar =>
      'لا يسخّن جهازان في الوقت نفسه أبدًا: يبدأ التالي بعد انتهاء تسخين السابق.';
  @override
  String regelTimerPast(String uren) =>
      'يصل مؤقّتك إلى $uren كحد أقصى؛ وهذا الوقت ضمنها.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'يصل مؤقّتك إلى $uren كحد أقصى. لذلك تضبطه ابتداءً من $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'قلت إن هناك من يكون في البيت نهارًا.'
      : 'قلت إنه لا أحد في البيت نهارًا. عندها يبدأ المؤقّت التشغيل، ولا يعمل المجفف إلا حين يكون أحد في البيت.';
  @override
  String regelThuiskomst(String tijd) =>
      'تصل إلى البيت نحو $tijd: عندها يكون التشغيل قد انتهى للتو.';
  @override
  String get regelOffGrid =>
      'خارج الشبكة: يخطّط التطبيق فقط لما تتحمله بطاريتك والعاكس.';
  @override
  String waaromSchatting(String tijd) =>
      'تقدير من توقعات الطقس الصادرة $tijd. كلما ابتعد الوقت قلّ اليقين.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      "في أفضل وقت تعطي ألواحك ${_kwh(kwh)} فقط من الشمس أكثر مما في وقت عادي. تحت ${_ltr('$grens\u00A0kWh')} لا يذكر التطبيق وقتًا.";
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag قد تحصل الغسلة على ${_kwh(kwhDag)} من شمسك، و${isToday ? 'اليوم' : 'غدًا'} ${_kwh(kwhNu)}. لا يقول التطبيق «أجّل» إلا إذا أعطى يوم لاحق ${_ltr('$grens\u00A0kWh')} أكثر على الأقل.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'بتعرفتك: شراء الكهرباء يكلف $prijs لكل kWh، والتصدير للشبكة يعطي $terug. فكل kWh تستعمله بنفسك يوفّر $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'لم تُدخل تعرفتك. يحسب التطبيق بتقدير بلدك: كل kWh تستعمله بنفسك يوفّر ${_ltr(bereik)}. نأخذ الحد الأدنى: $laag.';
  @override
  String get bronSchatting =>
      'تقدير بلدك: بحث SunMoment الخاص عن أسعار الكهرباء ومقابل التصدير إلى الشبكة (أكتوبر ونوفمبر 2026).';
  @override
  String get somNietGeteld =>
      'لا يُحسب: باقي استهلاكك للكهرباء، ولا ما تفعله بطارية منزلية.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'لا تُحسب إلا التشغيلات التي علّمتها بـ«$aan» أو «$timer».';
  @override
  String somBeurten(int n, String kwh) =>
      "${_plural(n, zero: '$n تشغيل', one: 'تشغيل واحد', two: 'تشغيلان', few: '$n تشغيلات', many: '$n تشغيلًا', other: '$n تشغيل')}: المجموع ${_kwh(kwh)} إضافية من شمسك.";
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'الوقت العادي (${_ltr('$van–$tot')}): في المتوسط $prijs لكل kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'عادتك (${_ltr(uren)}): في المتوسط $prijs لكل kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam في الوقت المخطط: في المتوسط $prijs لكل kWh.';
  @override
  String get somPrijzenEigen =>
      'الأسعار: التي أدخلتها بنفسك.';
  @override
  String somPrijzenVast(String bron) =>
      'الأسعار: الأسعار الثابتة لهذه الساعات ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "قد يكون السعر سالبًا ${isToday ? "اليوم" : "غدًا"} من ${_ltr(van)} إلى ${_ltr(tot)}. هذا تقدير، لذلك ليس مؤكدًا. ما يجب تشغيله على أي حال، شغّله حينها.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "قد يكون السعر سالبًا الآن، حتى ${_ltr(tot)}. هذا تقدير، لذلك ليس مؤكدًا. ما يجب تشغيله على أي حال، شغّله الآن.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "بين ${_ltr(van)} و${_ltr(tot)} قد يكون السعر سالبًا: قد يكلّفك تصدير الكهرباء إلى الشبكة مالًا حينها. استخدم حينها أكبر قدر ممكن بنفسك.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'السعر المقدَّر أثناء التشغيل: في المتوسط $prijs لكل kWh، على الأرجح بين $lo و$hi. في وقت عادي (${_ltr('$van–$tot')}) ذلك اليوم: في المتوسط $gewoon. هذا تقدير، وليس سعر سوق الكهرباء.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'سعر سوق الكهرباء أثناء التشغيل: في المتوسط $prijs لكل kWh. في وقت عادي (${_ltr('$van–$tot')}) ذلك اليوم: في المتوسط $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'مع تعرفة الشبكة لشركة الشبكة لديك، بدون الضرائب وهامش المورّد.'
      : 'بدون الضرائب ورسوم الشبكة وهامش المورّد.';
  @override
  String regelWakker(String van, String tot) =>
      'ما تشغّله بيدك، والمجفف، لا يخطّط لهما التطبيق إلا بين $van و$tot.';
  @override
  String get regelGoedkoopst =>
      'يختار التطبيق أرخص وقت ما زال ممكنًا.';
  @override
  String get somGoedkoopBeurt =>
      'لكل تشغيل ننظر إلى فرق السعر: سعر المقارنة ناقص السعر في ذلك الوقت. هذا الفرق مضروبًا في kWh التشغيل هو توفيرك. نحسب بأسعارك أنت وقت التعليم.';
  @override
  String get somTip =>
      'لكل نصيحة: الـkWh من المصدر × سعرك.';
  @override
  String somMetUren(String som) =>
      'بساعاتك الرخيصة: $som';
  @override
  String somMetEenPrijs(String som) =>
      'بسعر واحد: $som';
  @override
  String somOpZon(String som) =>
      'على شمسك: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'الساعات الرخيصة والنصائح: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'الشمس: ${_kwh(zon)}. الاستهلاك الثابت: ${_kwh(vast)}. التشغيلات المخططة: ${_kwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'البطارية: ${_kwh(begin)} في بداية اليوم، ${_kwh(eind)} في نهايته.';
  @override
  String ogSomKrap(String reserve) =>
      '«قد لا تكفي» يعني: تكون البطارية في آخر اليوم تحت الاحتياط (${_kwh(reserve)}) أو تفرغ. هذا الاحتياط يبقيه التطبيق نفسه.';
  @override
  String get taalLandWijzig => 'تغيير';
  @override
  String get beveiligingMail =>
      'مشكلة أمنية؟ راسلنا بالبريد الإلكتروني.';
  @override
  String get meldingAanzetten => 'تشغيل';
  @override
  String get urenOntbreken =>
      'اختر الساعات الرخيصة. حتى ذلك الحين يحسب التطبيق بسعر واحد.';
  @override
  String urenVerlopen(String naam) =>
      'التطبيق غير متأكد من أن ساعاتك ($naam) ما زالت صحيحة. حدّث التطبيق أو أدخل ساعاتك الرخيصة بنفسك. حتى ذلك الحين يحسب التطبيق بسعر واحد.';
  @override
  String get urenKiezen =>
      'اختر ساعاتك الرخيصة';
  @override
  String get uurprijzenNogNiet =>
      "لم تصل أسعار الساعات لهذا اليوم بعد. أسعار الغد تصل عادةً خلال فترة بعد الظهر أو المساء.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "لا يوجد اتصال، لذلك لم تصل أسعار الساعات لهذا اليوم.";
  @override
  String dektMetZon(int pct) => "تغطي الشمس ${approxPercent(pct)}.";
  @override
  String dektKort(int pct) => "شمس ${approxPercent(pct)}";
  @override
  String morgenTijd(String tijd) => 'غدًا $tijd';
  @override
  String startMorgenRond(String tijd) => 'البدء غدًا نحو $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'شركة الشبكة لديك في شرق الدنمارك (DK2)، ومكانك في غربها (DK1). يستخدم التطبيق أسعار شركة الشبكة لديك.'
      : 'شركة الشبكة لديك في غرب الدنمارك (DK1)، ومكانك في شرقها (DK2). يستخدم التطبيق أسعار شركة الشبكة لديك.';
  @override
  String get teWeinigZonKort =>
      'ألواحك الشمسية لا تنتج ما يكفي لأجهزتك.';
  @override
  String get huisOnder16 =>
      'هل عمرك أقل من 16 عامًا؟ اسأل أحد والديك أولًا.';
  @override
  String get huisQrUitleg =>
      'هل أنتما بجانب بعضكما؟ امسح هذا الرمز بالهاتف الآخر: لديّ رمز، ثم امسح الرمز.';
  @override
  String get huisQrLabel =>
      'الرمز على شكل رمز QR. امسحه بالهاتف الآخر';
  @override
  String get huisScan =>
      'امسح الرمز';
  @override
  String get huisScanUitleg =>
      'وجّه الكاميرا إلى رمز QR على الهاتف الآخر.';
  @override
  String get huisGeenCamera =>
      'الكاميرا لا تعمل هنا. الصق الرمز أو اكتبه.';
  @override
  String get kwhWatIs =>
      'ما هو kWh؟';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh هي كمية من الكهرباء. يحسب التطبيق الغسلة الواحدة بنحو ${_ltr('$wasKwh\u00A0kWh')}.';
  @override
  String get zonBalkUitleg =>
      'كلما طال الشريط، زادت الشمس في ذلك اليوم.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'ألواحك الشمسية تنتج ${isToday ? 'اليوم' : 'غدًا'} كهرباء قليلة جدًا لأجهزتك. شغّلها متى ناسبك.';
  @override
  String get zonVergelijk =>
      clockTexts('مقارنة بوقت عادي بين 07:00 و22:00: لا يُحسب توفيرًا إلا الكهرباء الإضافية من شمسك.');
  @override
  String get checkMeldingKlaar => 'الإشعار التالي مجدول';
  @override
  String get checkMeldingGeen =>
      'لا يوجد إشعار مجدول الآن. هذا طبيعي إذا لم يكن هناك وقت مناسب قريب، أو حين لا يكون اليوم من أيام إشعاراتك.';
  @override
  String get checkGeplandGeenPanelen =>
      'لا يوجد إشعار صباحي مجدول. هذا طبيعي إذا لم يبقَ اليوم وقت رخيص، أو حين لا يكون اليوم من أيام إشعاراتك.';
  @override
  String proefStartKort(int dagen) =>
      "تبدأ الفترة التجريبية عندما تضغط على الزر وتستمر ${_ayyam(dagen, gen: true)}.";
  @override
  String get plaatsVraag =>
      'أين تسكن؟';
  @override
  String get apparatenVraag =>
      'ما الأجهزة التي تستخدمها؟';
  @override
  String get meldingGoedkoop =>
      'أرسل لي إشعارًا بالساعات الرخيصة';
  @override
  String get ogOpHetNet =>
      'متصل بالشبكة';
  @override
  String get koopGeeftJe =>
      'اشترِ مرة واحدة واحصل على:';
  @override
  String get netbedrijfGeen =>
      'لا توجد شركة شبكة بهذا الاسم.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'مقارنة بعادتك: متوسط السعر من ${_ltr(uren)} في ذلك اليوم.';
  @override
  String planScheeltGewoonte(String money) =>
      'مقارنة بعادتك، توفّر لك هذه الخطة نحو $money';
  @override
  String get netbedrijfVraag =>
      'شركة الشبكة لديك';
  @override
  String get netbedrijfHint =>
      'الاسم مكتوب على فاتورتك.';
  @override
  String get netbedrijfZoek =>
      'بحث';
  @override
  String get netbedrijfNietGeladen =>
      'تعذّر تحميل القائمة. تحقق من اتصالك بالإنترنت وحاول مرة أخرى.';
  @override
  String get contractCheckTitel =>
      'هل يناسبك عقدك؟';
  @override
  String get contractCheckKanNiet =>
      'هل يناسبك عقدك؟ لا يستطيع التطبيق حساب ذلك لهذا العقد بعد.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'عدد التشغيلات في الشهر الماضي: $beurten. بعقدك ذي الساعات الرخيصة كلّفت نحو $eigen، وبسعر واحد نحو $een.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'عدد التشغيلات منذ $sinds: $beurten. في ساعاتك الرخيصة كلّفت نحو $eigen، وبسعر واحد نحو $een.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'عدد التشغيلات في الشهر الماضي: $beurten من $nodig. يظهر فحص العقد بعد $nodig تشغيلات.';
  @override
  String get contractCheckPast =>
      'لهذه الأجهزة، عقدك يناسبك.';
  @override
  String get contractCheckNiet =>
      'لهذه الأجهزة، كان السعر الواحد سيكون أرخص.';
  @override
  String get contractCheckScope =>
      'فقط للغسالة وغسالة الصحون ومجفف الملابس. باقي كهربائك لا يُحسب.';
  @override
  String get prijsEenVergelijk =>
      'سعر واحد طوال اليوم (للمقارنة)';
  @override
  String get nuGoedkoopSchakelaar =>
      'إشعار عندما يصبح رخيصًا';
  @override
  String get nuGoedkoopUitleg =>
      'عندما تبدأ الساعات الرخيصة ولم تسجّل بعد أن جهازك يعمل.';
  @override
  String get nuGoedkoopTitel =>
      'رخيص الآن';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'وقت مناسب لـ: $apparaten. رخيص حتى $tot.';
  @override
  String proefStartTitel(int dagen) =>
      "جرّب SunMoment مجانًا لمدة ${_ayyam(dagen, gen: true)}";
  @override
  String proefStartUitleg(int dagen) =>
      "تبدأ الفترة التجريبية عندما تضغط على الزر وتستمر ${_ayyam(dagen, gen: true)}. بعدها يبقى مجانيًا فقط أكثر لحظات اليوم شمسًا.";
  @override
  String get proefStartDicht =>
      'بعد الفترة التجريبية يُقفل ما يلي إلى أن تشتري:';
  @override
  String proefStartPrijs(String prijs) =>
      'النسخة الكاملة تكلّف $prijs مرة واحدة. بلا اشتراك.';
  @override
  String proefStartKnop(int dagen) =>
      "جرّب مجانًا لمدة ${_ayyam(dagen, gen: true)}";
  @override
  String proefGestart(int dagen) =>
      "بدأت فترتك التجريبية: كل شيء مفتوح لمدة ${_ayyam(dagen, gen: true)}.";
  @override
  String proefUitlegVast(int dagen) =>
      "تستمر الفترة التجريبية ${_ayyam(dagen, gen: true)} من اليوم الذي بدأتها فيه.";
  @override
  String get winkelWegIos =>
      'لا يمكن الوصول إلى App Store الآن. افتح App Store وتأكد أنك سجّلت الدخول، ثم حاول مرة أخرى.';
  @override
  String get geenAankoopIos =>
      'لم يُعثر على أي عملية شراء في حساب Apple هذا.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'آخر تحديث تلقائي: $tijd. افتح SunMoment من حين لآخر لتبقى إشعاراتك صحيحة.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'إشعار الساعة $tijd لم يصل بعد.';
  @override
  String get hulpIntroIos =>
      'هكذا تستمر إشعاراتك في الوصول:';
  @override
  List<String> get hulpStappenIos => const [
        'افتح SunMoment من حين لآخر. عندها يجهّز التطبيق إشعارات الأيام القادمة.',
        'تحقق من أن الإشعارات مفعّلة: الإعدادات ← الإشعارات ← SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'شغّل تحديث التطبيقات في الخلفية: الإعدادات ← عام ← تحديث التطبيقات في الخلفية ← SunMoment. وضع الطاقة المنخفضة يوقفه مؤقتًا.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'المس مكانًا فارغًا في الشاشة الرئيسية مطولًا. ثم أضف أداة SunMoment.';
  @override
  String get vooruitTitel =>
      'ربما شمس اليوم';
  @override
  String get vooruitTekst =>
      'توقعات الطقس قديمة. افتح SunMoment لترى خطة اليوم.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'في فترتك التجريبية: ${[
        if (beurten > 0) _plural(beurten, zero: '$beurten تشغيل', one: 'تشغيل واحد', two: 'تشغيلان', few: '$beurten تشغيلات', many: '$beurten تشغيلًا', other: '$beurten تشغيل'),
        if (tips > 0) _plural(tips, zero: '$tips نصيحة', one: 'نصيحة واحدة', two: 'نصيحتان', few: '$tips نصائح', many: '$tips نصيحة', other: '$tips نصيحة'),
      ].join(' و')}، ${_kwh(kwh)} مستهلَكة${geld == null ? '' : '. وفّر لك ذلك نحو $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'بقي نحو ${_plural(beurten, zero: '$beurten تشغيل', one: 'تشغيل واحد', two: 'تشغيلين', few: '$beurten تشغيلات', many: '$beurten تشغيلًا', other: '$beurten تشغيل')} وتسترد $prijs.';
  @override
  String proefAlTerug(String prijs) =>
      'هذا، حسب التقدير، أكثر بالفعل من سعر SunMoment البالغ $prijs.';
  @override
  String get terugverdiendTitel =>
      'استردّ SunMoment ثمنه (تقديرًا)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'منذ أن بدأت، وفّر لك نحو $bespaard. كان سعر SunMoment ‏$prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'هكذا يعمل: يختار التطبيق أكثر الأيام شمسًا، نحو يومين أو ثلاثة في الأسبوع، ${timer ? 'ويقول لك على كم ساعة تضبط المؤقت' : 'ويقول لك متى تشغّل جهازك'}. يوم غائم؟ عندها يقول لك هل يستحق الانتظار.${knop ? ' اضغط «${timer ? timerGezet : gedaan}» عندما تفعل ذلك؛ لا تحتاج إلى تذكّر شيء آخر.' : ''}'
      : 'هكذا يعمل: كل يوم ترى ما يمكنك فعله اليوم للتوفير. اضغط على الزر عندما تفعل ذلك: هكذا يحسب التطبيق ما توفّره.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'الكهرباء رخيصة اليوم' : 'الكهرباء رخيصة غدًا'}: ${_ltr(venster)}';
  @override
  String get widgetTijdMaaktNietUit => 'الوقت لا يهم';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'البطارية الليلة ${approxPercent(pct)}' : 'البطارية مساء الغد ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'مع سعر الكهرباء لديك، الوقت لا يهم. لذلك لا يرسل التطبيق إشعارات.';
  @override
  String get ritmeElkeDag => 'كل يوم';
  @override
  String get panelenOngeveer => 'كم لوحًا تقريبًا؟';
  @override
  String panelenGeschat(String panelen) =>
      'عندها يحسب التطبيق بهذا العدد: $panelen. الخطة تقديرية.';
  @override
  String get meerDetails => 'تفاصيل أكثر';
  @override
  String get meesteZon => 'أكثر شمس';
  @override
  String get panelenVraag =>
      'هل لديك ألواح شمسية؟';
  @override
  String get contractVraag =>
      'كيف تدفع ثمن الكهرباء؟';
  @override
  String get contractEen =>
      'السعر نفسه طوال اليوم';
  @override
  String get contractVast =>
      'أرخص في ساعات محددة';
  @override
  String get contractUur =>
      "سعر مختلف كل ساعة أو كل ربع ساعة";
  @override
  String get contractHint =>
      'انظر إلى فاتورتك. سعران مختلفان أو أكثر لكل kWh: أرخص في ساعات محددة. سعر واحد، أو السعر نفسه مرتين: السعر نفسه طوال اليوم.';
  @override
  String get contractDk =>
      clockTexts('تقريبًا كل شركة شبكة تأخذ أكثر من 17:00 إلى 21:00. التطبيق يأخذ ذلك في الحسبان.');
  @override
  String get contractUurGeen =>
      "لا يستطيع التطبيق عرض الأسعار بالساعة لمنطقتك. اطّلع عليها في تطبيق مورّد الكهرباء لديك.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "لم يعد التطبيق يعرض الأسعار بالساعة هنا في الوقت الحالي: لم يعد مسموحًا لنا باستخدام هذه الأسعار. اطّلع عليها في تطبيق مورّد الكهرباء لديك.";
  @override
  String get welkeUren =>
      'ما الساعات الرخيصة؟';
  @override
  String get eigenUren =>
      'ساعاتي الخاصة';
  @override
  String get goedkoopVan =>
      'رخيص من';
  @override
  String get goedkoopTot =>
      'إلى';
  @override
  String get weekendGoedkoop =>
      'رخيص طوال عطلة نهاية الأسبوع';
  @override
  String get extraBlok =>
      'فترة رخيصة أخرى';
  @override
  String get weekendEigenUren =>
      'ساعات رخيصة أخرى في عطلة نهاية الأسبوع';
  @override
  String get seizoenEigenUren =>
      'ساعات رخيصة أخرى في الصيف أو الشتاء';
  @override
  String get seizoenUitleg =>
      'اختر الأشهر ذات الساعات الأخرى. في باقي الأشهر تسري الساعات أعلاه.';
  @override
  String get seizoenMaanden =>
      'في أي أشهر؟';
  @override
  String get seizoenGeenMaand =>
      'اختر شهرًا واحدًا على الأقل. بدون شهر لا تسري هذه الساعات أبدًا.';
  @override
  String get seizoenWeekendVoorrang =>
      'في عطلة نهاية الأسبوع يسري ما اخترته لعطلة نهاية الأسبوع، في هذه الأشهر أيضًا.';
  @override
  String get nlVoorstel =>
      'هكذا يكون غالبًا. في بعض المناطق يختلف: انظر في عقدك.';
  @override
  String get prijzenVraag =>
      'كم تكلف الـ kWh؟ يمكنك تركه فارغًا.';
  @override
  String get bandLaag =>
      'مجاني أو رخيص جدًا';
  @override
  String get bandDal =>
      'ساعات رخيصة';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "يعمل جزء من البرنامج في الساعات الرخيصة ($tijd).";
  @override
  String get bandMidden =>
      'ساعات عادية';
  @override
  String get bandPiek =>
      'ساعات غالية';
  @override
  String get prijsPerKwh =>
      'السعر لكل kWh';
  @override
  String get geenGoedkoopMoment =>
      'لم يعد اليوم وقت رخيص مناسب.';
  @override
  String get heleDagGoedkoop =>
      'اليوم تسري تعرفتك المنخفضة طوال اليوم. الوقت لا يهم.';
  @override
  String get eenPrijs =>
      'تدفع السعر نفسه طوال اليوم. لذلك الوقت لا يهم.';
  @override
  String get prijsUitnodiging =>
      'أدخل أسعارك لترى كم توفّر.';
  @override
  String get prijzenInvullen =>
      'إدخال الأسعار';
  @override
  String get goedkoopTitel =>
      'الساعات الرخيصة والنصائح';
  @override
  String get goedkoopUitleg =>
      clockTexts('مقارنة بمتوسط السعر من 07:00 إلى 22:00 في ذلك اليوم.');
  @override
  String get tipKop =>
      'نصيحة';
  @override
  String get tipWas30 =>
      'اغسل على ${_ltr('30 °C')} بدلًا من ${_ltr('40 °C')}. هكذا تستهلك الغسالة ثلث الكهرباء إلى نصفها فقط.';
  @override
  String get tipWasEco =>
      'اختر برنامج eco 40-60. يستهلك في المتوسط كهرباء أقل بنسبة 25% من برنامج القطن.';
  @override
  String get tipWasVol =>
      'اغسل دائمًا بحمولة كاملة.';
  @override
  String get tipVaatEco =>
      'شغّل غسالة الصحون على eco. هذا يوفر أكثر من 25% من الكهرباء.';
  @override
  String get tipVaatVol =>
      'شغّل غسالة الصحون فقط عندما تمتلئ تمامًا. عندها تعمل مرات أقل: تشغيلها ممتلئة دائمًا بدلًا من ثلاثة أرباعها يوفر قرابة 20% من الكهرباء.';
  @override
  String get tipVoorspoelen =>
      'لا تشطف الصحون مسبقًا بالماء الساخن.';
  @override
  String get tipLijn =>
      'الجو مشمس اليوم. انشر الغسيل في الخارج بدلًا من المجفف.';
  @override
  String get tipWarmtepomp =>
      'مجفف المضخة الحرارية يستهلك كهرباء أقل بنحو 70% من المجفف العادي.';
  @override
  String get doeIk =>
      'أفعل ذلك';
  @override
  String get nietVoorMij =>
      'لا يناسبني';
  @override
  String get tipGeteld =>
      'تم الاحتساب';
  @override
  String contractHintLand(String naam) =>
      'اسمه في الفاتورة: $naam.';
  @override
  String bron(String b) =>
      'المصدر: $b';
  @override
  String dalKwh(String kwh) =>
      '${_kwh(kwh)} في الساعات الرخيصة';
  @override
  String tipScheelt(String x) =>
      'يوفر نحو $x في كل مرة.';
  @override
  String goedkoopWeek(int n) =>
      'هذا الأسبوع ${_marrat(n)} في الساعات الرخيصة';
  @override
  String tipsAantal(int n) =>
      'النصائح المنفذة: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'رخيص: ${_ltr(uren)}${weekend ? '، طوال عطلة نهاية الأسبوع' : ''}${zondag ? '، طوال يوم الأحد' : ''}${feestdagen ? ' وفي العطل الرسمية' : ''}';
  @override
  String get huisNieuweCode =>
      'إنشاء رمز ربط جديد';
  @override
  String get huisNieuweCodeVraag =>
      'افعل هذا إذا كان الرمز عند شخص لا ينبغي أن يرى تشغيلاتك، مثلًا على هاتف قديم. بعد ذلك يستخدم هذا الهاتف الرمز الجديد فقط. اطلب من باقي أهل البيت إدخال الرمز الجديد مرة واحدة قريبًا: حتى ذلك الحين يستطيع من لديه الرمز القديم أن يرى ما يشاركونه.';
  @override
  String get huisNieuweCodeKnop =>
      'إنشاء رمز جديد';
  @override
  String get huisNieuweCodeGemaakt =>
      'تم إنشاء رمز جديد. أرسله إلى باقي أهل البيت.';
  @override
  String get huisVerhuisd =>
      'أنشأ أحد أهل بيتك رمزًا جديدًا. اطلب الرمز الجديد وأدخله أدناه.';
  @override
  String get huisOpnieuwKoppelen =>
      'بعد استعادة نسخة احتياطية لم يعد هذا الهاتف مرتبطًا. اربطه من جديد.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'الإشعار مجدول الساعة $tijd.',
        DayNote.sent => 'أُرسل الإشعار الساعة $tijd.',
        DayNote.heldBack => 'إشعار الساعة $tijd لم يصل بعد: أندرويد يؤخره.',
        DayNote.off => 'لا إشعار: الإشعار الصباحي متوقف.',
        DayNote.quiet => 'لا إشعار: الإشعارات متوقفة مؤقتًا.',
        DayNote.noForecast => 'لا إشعار: لم تكن هناك توقعات طقس بعد.',
        DayNote.trialOver => 'لا إشعار: انتهت الفترة التجريبية.',
        DayNote.trialNotStarted => 'لا إشعار: لم تبدأ الفترة التجريبية بعد.',
        DayNote.otherZone => 'لا إشعار: كان هاتفك في منطقة زمنية أخرى.',
        DayNote.noGoodMoment => 'لا إشعار: لا توجد لحظة جيدة مع الشمس.',
        DayNote.rhythm => 'لا إشعار: ليس من أكثر أيامك شمسًا.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'لا إشعار: الشمس نفسها كما في الأيام السابقة، وقد وصلك إشعار حينها.',
        DayNote.notRun => 'لا إشعار: لم يتمكن التطبيق من التخطيط.',
      };
  @override
  String get meldingPerDag => 'حسب اليوم';
  @override
  String get checkAllesGoed => 'كل شيء جاهز للإشعار على هذا الهاتف.';
  @override
  String get fixMeldingen => 'تشغيل الإشعارات';
  @override
  String get fixBatterij => 'فتح إعداد البطارية';
  @override
  String fixUitleg(String merk) => 'مساعدة لـ $merk';
  @override
  String zonKwh(String kwh) => '${_kwh(kwh)} من طاقتك الشمسية';
  @override
  String planScheelt(String money) => 'توفّر لك هذه الخطة نحو $money';
  @override
  String get overzichtTitel =>
      "ما وفّرتَه";
  @override
  String get dezeWeek => 'هذا الأسبوع';
  @override
  String get dezeMaand => 'هذا الشهر';
  @override
  String get sindsBegin => 'منذ بدايتك';
  @override
  String waardVanaf(String money, int year) =>
      'عندما ينتهي صافي القياس ($year)، تصبح قيمة الكمية نفسها من شمسك نحو $money. ما تفعله قبل ذلك يُحتسب ضمن صافي القياس.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'تقدير: ما يستهلكه كل تشغيل تقريبًا. المال: الكهرباء الإضافية من شمسك، مضروبةً في كم تزيد قيمة الكيلوواط ساعة منها عن المُصدَّرة للشبكة.'
      : 'تقدير: ما يستهلكه كل تشغيل تقريبًا.';
  @override
  String get overzichtSamen =>
      'الأسبوع والشهر يشملان أهل البيت. منذ بدايتك: تشغيلاتك أنت فقط.';
  @override
  String get voorwaarden => 'الشروط';
  @override
  String get koopGeldTerug =>
      "غير راضٍ؟ يمكنك استرداد مالك خلال 14 يومًا من الشراء.";
  @override
  String get ogVraag =>
      "لا توجد وصلة بشبكة الكهرباء (منزل، كوخ، قارب، عربة تخييم)";
  @override
  String get ogVraagUitleg =>
      'لكوخ أو قارب أو عربة تخييم أو بيت فيه ألواح وبطارية فقط. يحسب التطبيق عندها بالكيلوواط ساعة والبطارية، لا بالمال.';
  @override
  String get ogTitel =>
      'خارج الشبكة والبطارية';
  @override
  String ogKort(String kwh, int pct) =>
      'البطارية ${_ltr('$kwh\u00A0kWh')}، القابل للاستخدام ${percent(pct)}';
  @override
  String get ogBatterijKwh =>
      'ما حجم بطاريتك؟';
  @override
  String get ogBatterijKwhHint =>
      'الفولت × Ah ÷ 1000. مثلًا ${_ltr('12\u00A0V × 200\u00A0Ah = 2.4 kWh')}.';
  @override
  String get ogSoort =>
      'نوع البطارية';
  @override
  String get ogLithium =>
      'ليثيوم (LiFePO4)';
  @override
  String get ogLood =>
      'رصاص حمضي أو AGM أو جل';
  @override
  String ogBruikbaar(int pct) =>
      'تستخدم ${percent(pct)} من البطارية على الأكثر';
  @override
  String get ogBruikbaarUitleg =>
      'يقصر عمر بطارية الرصاص كثيرًا إذا فرّغتها أكثر من النصف. وتبلى أيضًا إذا بقيت مدة طويلة دون أن تمتلئ تمامًا. اشحنها إذن حتى تمتلئ من حين لآخر.';
  @override
  String get ogVerbruik =>
      'الاستهلاك اليومي دون الأجهزة الكبيرة';
  @override
  String get ogVerbruikUitleg =>
      'الثلاجة والأضواء والمضخة والشحن والعاكس نفسه. ليس الغسالة: التطبيق يخطط لها.';
  @override
  String get ogSchatten =>
      'ساعدني في التقدير';
  @override
  String ogApparaat(int n) =>
      'الجهاز $n';
  @override
  String get ogWatt =>
      'واط';
  @override
  String get ogUren =>
      'ساعات في اليوم';
  @override
  String ogSchatting(String kwh) =>
      'المجموع ${_kwh(kwh)} في اليوم';
  @override
  String get ogOmvormer =>
      'كم واط يستطيع العاكس أن يعطي؟';
  @override
  String get ogOmvormerUitleg =>
      'مكتوب على لوحة البيانات. اتركه فارغًا إن لم تكن تعرف.';
  @override
  String get ogWaarschuw =>
      'نبّهني في المساء السابق إذا كانت البطارية قد لا تكفي';
  @override
  String get ogKaartTitel =>
      'بطاريتك';
  @override
  String ogNu(int pct) =>
      'الآن ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'الليلة ${approxPercent(pct)}' : 'مساء الغد ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'الفائض اليوم: ${_kwh(kwh)} للغسيل.' : 'الفائض غدًا: ${_kwh(kwh)} للغسيل.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'اليوم يكفي للاستهلاك الثابت، ويبقى قليل للأجهزة الكبيرة.' : 'غدًا يكفي للاستهلاك الثابت، ويبقى قليل للأجهزة الكبيرة.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'نقص اليوم: اقتصد في الاستهلاك أو خطط لتشغيل المولّد.' : 'نقص غدًا: اقتصد في الاستهلاك أو خطط لتشغيل المولّد.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'قد لا تكفي البطارية من يوم ${weekdagLang(weekday)}. الأفضل أن تغسل قبل ذلك.';
  @override
  String get ogGeschat =>
      'تقدير: التطبيق لا يعرف نسبة امتلاء بطاريتك.';
  @override
  String get ogStandKnop =>
      'ما نسبة امتلائها الآن؟';
  @override
  String get ogStandVraag =>
      'ما نسبة امتلاء بطاريتك الآن؟';
  @override
  String get ogStandUitleg =>
      'انظر إلى شاشة البطارية أو العاكس.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'لا يتسع اليوم في بطاريتك: $names.' : 'لا يتسع غدًا في بطاريتك: $names.';
  @override
  String ogTeZwaar(String names) =>
      'أقوى من قدرة العاكس: $names.';
  @override
  String get ogKoudeWas =>
      "الغسيل بالماء البارد لا يسخّن الماء ويحتاج إلى كهرباء أقل بكثير.";
  @override
  String get ogMeldingTitel =>
      'غدًا قد لا تكفي البطارية';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'ستفرغ بطاريتك غدًا على الأرجح نحو $tijd. اقتصد في الاستهلاك أو خطط لتشغيل المولّد.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'ستفرغ بطاريتك غدًا على الأرجح. اقتصد في الاستهلاك أو خطط لتشغيل المولّد.' : 'تنخفض بطاريتك غدًا إلى ${approxPercent(pct)}. اقتصد في الاستهلاك.';
  @override
  String get prijsKop => 'عقد ديناميكي';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'أرخص وقت${nacht ? ' (الليلة)' : ''}: ${_ltr(venster)} ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'الكهرباء غالية ${isToday ? 'اليوم' : 'غدًا'} ${_ltr(venster)}.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "سعر سوق الكهرباء سالب ${isToday ? "اليوم" : "غدًا"} من ${_ltr(van)} إلى ${_ltr(tot)}. الكهرباء حينها هي الأرخص في اليوم. ما يجب تشغيله على أي حال، شغّله حينها.";
  @override
  String prijsNegatiefNu(String tot) =>
      "سعر سوق الكهرباء سالب الآن، حتى ${_ltr(tot)}. الكهرباء الآن هي الأرخص في اليوم. ما يجب تشغيله على أي حال، شغّله الآن.";
  @override
  String get prijsBron =>
      'أسعار سوق الكهرباء (العقد الديناميكي): ${_ltr('Energinet (www.energidataservice.dk), CC BY 4.0')}. يرتّبها التطبيق لكل يوم.';
  @override
  String get schattingLabel =>
      "تقدير";
  @override
  String get schattingLabelUitleg =>
      "تقدير، وليس سعر سوق الكهرباء. اضغط لترى الشرح.";
  @override
  String get schattingUitlegTitel =>
      "هكذا نصنع هذا التقدير";
  @override
  String get schattingKopEigen =>
      "حساب خاص بنا";
  @override
  String get schattingKopHoe =>
      "كيف نحسب";
  @override
  String get schattingKopGoed =>
      "ما مدى جودة التقدير؟";
  @override
  String get schattingKopBronnen =>
      "المصادر";
  @override
  String get schattingKopNiet =>
      "ما لا نستخدمه";
  @override
  String get schattingEigen =>
      "الأسعار بالساعة في التطبيق تقدير تصنعه SunMoment بنفسها. ليست سعر سوق الكهرباء الحقيقي، وقد يختلف السعر الحقيقي. لذلك لا ترى مع التقدير مبلغًا لما تكلفك الكيلوواط ساعة.";
  @override
  String get schattingMethodeNu =>
      "تنشر بورصة الكهرباء كل يوم الأسعار بالساعة ليوم الغد. لا يملك التطبيق هذه الأسعار لبلدك، لذلك نحسبها بأنفسنا. نبدأ من أسعار السوق في البلدان المجاورة كما تنشرها Energinet بترخيص مفتوح، ونعدّلها بتوقعات الرياح والشمس واستهلاك الكهرباء في ألمانيا والدنمارك.";
  @override
  String get schattingMethodeVooruit =>
      "للأيام التي ليس لها سعر بعد، نحسب مسبقًا. ننظر فقط إلى الأسعار الحقيقية للأيام الأخيرة في تلك المنطقة، وإلى اليوم والساعة. لا نستخدم هنا توقعات الطقس. كلما كان اليوم أبعد، كان التقدير أقل يقينًا.";
  @override
  String schattingFout(String cent) =>
      "في المتوسط ابتعد التقدير عن السعر الحقيقي بنحو $cent سنت لكل كيلوواط ساعة.";
  @override
  String schattingTop3(int n) =>
      "إذا نظرت إلى أرخص 3 ساعات في اليوم، أصاب التقدير منها في المتوسط $n من كل 10.";
  @override
  String schattingBand(int n) =>
      "أحيانًا ترى نطاقًا: «على الأرجح بين … و…». في $n من كل 10 حالات كان السعر الحقيقي داخل هذا النطاق.";
  @override
  String get schattingNietTeMeten =>
      "لا يمكننا قياس ذلك لبلدك نفسه، لأننا لا نملك السعر الحقيقي. لذلك نقيس في مناطق مشابهة نعرف فيها السعر الحقيقي. في بلدك قد يبتعد التقدير أكثر.";
  @override
  String get schattingAchterafGemeten =>
      "نقيس ذلك بمقارنة التقدير لاحقًا بالسعر الحقيقي.";
  @override
  String schattingGemetenOp(String waar) =>
      "تم القياس في: $waar.";
  @override
  String get schattingZekerHoog =>
      "درجة اليقين: عالية.";
  @override
  String get schattingZekerMiddel =>
      "درجة اليقين: متوسطة. استخدم التقدير كاتجاه، لا كوعد.";
  @override
  String get schattingZekerLaag =>
      "درجة اليقين: منخفضة. استخدم التقدير فقط كاتجاه تقريبي.";
  @override
  String schattingBijgewerkt(String datum) =>
      "تم تحديث هذه الأرقام في $datum.";
  @override
  String get schattingBronnenUitleg =>
      "التقدير عملنا الخاص، مصنوع من بيانات مفتوحة. لقد عدّلنا هذه البيانات. أصحاب هذه البيانات لم يصنعوا التقدير ولم يوافقوا عليه.";
  @override
  String get schattingNiet =>
      "لا يُرسل شيء عنك: يجلب التطبيق فقط ملف منطقة السعر الخاصة بك، وهو نفسه للجميع هناك. كما في كل طلب، يرى الخادم عنوان IP الخاص بك (انظر بيان الخصوصية). لا نستخدم بيانات مدفوعة من بورصة الكهرباء، بل بيانات مفتوحة بترخيص أو بإذن مكتوب فقط.";
  @override
  String get schattingTwijfel =>
      "لست متأكدًا؟ انظر في تطبيق مورّد الكهرباء: هناك سعرك الحقيقي.";
  @override
  String get schattingWebsite =>
      "مزيد من الشرح على موقعنا";
  @override
  String get schattingNietBeschikbaar =>
      "لا يوجد الآن تقدير للسعر بالساعة لمنطقتك. لا يستخدم التطبيق عندها أسعارًا بالساعة.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "في مناطق تشبه منطقتك، ابتعد التقدير في المتوسط عن سعر السوق الحقيقي بنحو $cent سنت لكل كيلوواط ساعة.";
  @override
  String schattingTop3Vooruit(int n) =>
      "من الصعب أن نعرف قبل بضعة أيام أي الساعات ستكون الأرخص بالضبط. من أرخص 3 ساعات في اليوم أصاب التقدير في المتوسط $n فقط من كل 10، أي بقدر ما تصيب لو نظرت ببساطة إلى الأسبوع السابق. يخبرك التقدير أساسًا هل سيكون اليوم رخيصًا أم غاليًا.";
  @override
  String get schattingAchtervoegsel =>
      " (تقدير)";
  @override
  String get uurprijzenNzOpDeDag =>
      "لا تصل أسعار الساعات في نيوزيلندا إلا في اليوم نفسه، وعادةً خلال فترة الصباح.";
  @override
  String get prijsBronNz =>
      "الأسعار بالساعة في نيوزيلندا: توقعات Electricity Authority، CC BY 4.0. يرتبها التطبيق لكل يوم.";
  @override
  String prijsBronPse(String dag) =>
      "الأسعار بالساعة في بولندا: RCE من PSE S.A. (raporty.pse.pl)، بتاريخ $dag. عالج التطبيق البيانات ويرتبها لكل يوم.";
  @override
  String get prijsOntarioRpp =>
      "تدفع معظم الأسر في أونتاريو تعرفة ثابتة حسب الفترة الزمنية. اختر هذا فقط إذا كان سعر الكهرباء لديك يتغير كل ساعة مع السوق.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'وقت يُتوقع أن يكون رخيصًا${nacht ? ' (الليلة)' : ''}: ${_ltr(venster)} ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "سعر الجملة المتوقع سالب ${isToday ? "اليوم" : "غدًا"} من ${_ltr(van)} إلى ${_ltr(tot)}. الكهرباء حينها على الأرجح هي الأرخص في اليوم. ما يجب تشغيله على أي حال، شغّله حينها.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "سعر الجملة المتوقع سالب الآن، حتى ${_ltr(tot)}. الكهرباء الآن على الأرجح هي الأرخص في اليوم. ما يجب تشغيله على أي حال، شغّله الآن.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'سعر الجملة المتوقع أثناء التشغيل: في المتوسط $prijs لكل kWh. في وقت عادي (${_ltr('$van–$tot')}) ذلك اليوم: في المتوسط $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "سعر الجملة المتوقع سالب: ${_ltr(venster)}";
  @override
  String get prijsBronIeso =>
      "الأسعار بالساعة في أونتاريو: IESO. © Independent Electricity System Operator؛ راجع شروط الاستخدام على www.ieso.ca. يرتبها التطبيق لكل يوم.";
  @override
  String get prijsSchattingBron =>
      'أسعار ساعية تقديرية: تقديرنا الخاص، وليس سعر سوق الكهرباء. مبنية على أسعار سوق الكهرباء في الدول المجاورة (المصدر: Energinet، www.energidataservice.dk) وتوقعات ألمانية (المصدر: Bundesnetzagentur | SMARD.de)، CC BY 4.0، معدّلة. قد يختلف السعر الحقيقي.';
  @override
  String get prijsBronAemo =>
      "أسعار سوق الكهرباء (العقد الديناميكي) في أستراليا. المصدر: ${_ltr('AEMO')}. يرتّبها التطبيق لكل يوم.";
  @override
  String tariefBedoelJe(String amount) =>
      'هذا كثير على كيلوواط ساعة واحد. هل تقصد $amount؟';
  @override
  String get tariefTitel => 'سعر الكهرباء لديك';
  @override
  String get tariefPrijsKort => 'سعر الكهرباء لكل kWh';
  @override
  String get tariefPrijsVraag =>
      'كم تدفع لكل كيلوواط ساعة؟ شاملًا الضرائب وضريبة القيمة المضافة. تجده في فاتورتك.';
  @override
  String get tariefTerugKort => 'المقابل لكل kWh مصدَّر';
  @override
  String get tariefTerugVraag =>
      'كم تحصل لكل كيلوواط ساعة تصدّره؟ إن لم تحصل على شيء، أدخل 0.';
  @override
  String get tariefSaldeerVraag =>
      'لديّ صافي القياس / عدّادي يدور إلى الخلف';
  @override
  String get tariefSaldeerUitleg =>
      'ما تصدّره يُقاص مقابل ما تأخذه من الشبكة.';
  @override
  String get tariefSaldeerTot => 'حتى نهاية أي سنة؟';
  @override
  String get tariefWeetNiet => 'لا أعرف';
  @override
  String get btwFout =>
      "أدخل نسبة مئوية من 0 إلى 50، مثل 15 أو 5.5.";
  @override
  String get tariefFout => 'أدخل مبلغًا لكل kWh، بفاصلة أو نقطة.';
  @override
  String tariefSchatting(String gap) =>
      'تقدير لبلدك: الكيلوواط ساعة الذي تستخدمه بنفسك يساوي نحو $gap أكثر من الذي تصدّره.';
  @override
  String get balkonVergoedingEigenTarief =>
      'هل تحصل مع ذلك على مقابل للكهرباء التي تصدّرها؟ أدخل إذن تعرفتك الخاصة.';
  @override
  String get tariefUitnodiging =>
      'أدخل سعر الكهرباء لديك لترى ما يجلبه ذلك.';
  @override
  String get tariefInvullen => 'أدخل سعر الكهرباء';
  @override
  String get metJouwTarief => 'بتعرفتك';
  @override
  String get tariefSaldeert =>
      'ما دام لديك صافي القياس، فالتوقيت يوفّر القليل في فاتورتك.';
  @override
  String get tariefGeenVerschil =>
      'بتعرفتك، استخدام الكهرباء بنفسك لا يساوي أكثر من تصديرها. التوقيت يوفّر حينها القليل.';
  @override
  String maandBespaard(String money) => 'وفّر لك ذلك نحو $money';
  @override
  String get tariefWissen => 'مسح';
  @override
  String maandNaam(int month) => _shuhur[month - 1];
  @override
  String maandTitel(int month) => '${maandNaam(month)} على طاقتك الشمسية';
  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'معًا: ' : ''}${_marrat(runs)} على الطاقة الشمسية، '
      'في ${_ayyam(days, gen: true)}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'نحو ${_ltr('$kwh\u00A0kWh')} استُخدمت في وقت مناسب (تقدير)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'معًا: ' : ''}${_marrat(runs)} على الطاقة الشمسية هذا الأسبوع، '
      'في ${_ayyam(days, gen: true)}';
  @override
  String get kaartSluiten => 'إغلاق';
  @override
  String datumKort(DateTime d) => '${d.day} ${_shuhur[d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagLang(d.weekday)} ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 أيام';
  @override
  String get pauzeWeek => 'أسبوع واحد';
  @override
  String get pauze2Weken => 'أسبوعان';
  @override
  String get pauzeDatum => 'اختر تاريخًا…';
  @override
  String pauzeTot(String datum) => 'متوقفة حتى $datum ضمنًا';
  @override
  String pauzeKort(String datum) => 'متوقفة حتى $datum ضمنًا';
  @override
  String pauzeVandaag(String datum) => 'الإشعارات متوقفة حتى $datum ضمنًا';
  @override
  String pauzeCheck(String datum) => 'إشعاراتك متوقفة مؤقتًا حتى $datum ضمنًا.';
  @override
  String get pauzeWeerAan => 'إعادة التفعيل';
  @override
  String get snelMorgenKort => 'غدًا';
  @override
  String get snelMorgenLang => 'خطة الغد';
  @override
  String get snelDelenKort => 'مشاركة';
  @override
  String get snelDelenLang => 'مشاركة الخطة';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'لم تنل ألواح شرفتك هذا القدر من الشمس منذ ${d.day} ${maandNaam(d.month)}.'
      : 'لم ينل سطحك هذا القدر من الشمس منذ ${d.day} ${maandNaam(d.month)}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? _plural(maanden,
          zero: 'لم تنل ألواح شرفتك هذا القدر من الشمس خلال الأشهر الـ$maanden الماضية.',
          one: 'لم تنل ألواح شرفتك هذا القدر من الشمس خلال الشهر الماضي.',
          two: 'لم تنل ألواح شرفتك هذا القدر من الشمس خلال الشهرين الماضيين.',
          few: 'لم تنل ألواح شرفتك هذا القدر من الشمس خلال الأشهر الـ$maanden الماضية.',
          many: 'لم تنل ألواح شرفتك هذا القدر من الشمس خلال الأشهر الـ$maanden الماضية.',
          other: 'لم تنل ألواح شرفتك هذا القدر من الشمس خلال الأشهر الـ$maanden الماضية.')
      : _plural(maanden,
      zero: 'لم ينل سطحك هذا القدر من الشمس خلال الأشهر الـ$maanden الماضية.',
      one: 'لم ينل سطحك هذا القدر من الشمس خلال الشهر الماضي.',
      two: 'لم ينل سطحك هذا القدر من الشمس خلال الشهرين الماضيين.',
      few: 'لم ينل سطحك هذا القدر من الشمس خلال الأشهر الـ$maanden الماضية.',
      many: 'لم ينل سطحك هذا القدر من الشمس خلال الأشهر الـ$maanden الماضية.',
      other: 'لم ينل سطحك هذا القدر من الشمس خلال الأشهر الـ$maanden الماضية.');
  @override
  String get perWeekKop => 'في الأسبوع';
  @override
  String get perWeekGeleerd => 'بهذا المعدّل كنت تشغّلها.';
  @override
  String get kloptGisteren => 'هل كان تقدير الأمس صحيحًا؟';
  @override
  String get weetJePrecies => 'تعرف الرقم بالضبط؟ أدخل الكيلوواط ساعة';
  @override
  String get nietPerWeek => 'أبدًا';
  @override
  String zetTimerOp(String uren) => 'اضبط المؤقت على $uren';
  @override
  String klaarRondZin(String tijd) => 'الانتهاء نحو $tijd.';
  @override
  String startZelfRond(String tijd) => 'البدء تلقائيًا نحو $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'اضبط ${_plural(n, zero: 'المؤقتات', one: 'المؤقت', two: 'المؤقتين', few: 'المؤقتات', many: 'المؤقتات', other: 'المؤقتات')} '
      '${vanaf == null ? 'صباح الغد' : 'غدًا ابتداءً من $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      isToday ? 'خطتك لليوم' : 'خطتك للغد';
  @override
  String get kiesEerstTimer => 'اختر مؤقتك أولًا';
  @override
  String voorstelLabel(String namen) => 'مقترح: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'تم الحفظ. بعد ${_plural(n, zero: '$n يوم آخر', one: 'يوم واحد آخر', two: 'يومين آخرين', few: '$n أيام أخرى', many: '$n يومًا آخر', other: '$n يوم آخر')} تتكيف التوقعات مع ألواحك.';
  @override
  String get opbrengstLeert => 'تم الحفظ. التوقعات تتكيف مع ألواحك.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'يتوقع التطبيق الآن ${percent(pct)} ${lager ? 'أقل' : 'أكثر'}. تعلّم ذلك مما أدخلته عن ${_ayyam(dagen, gen: true)}.';
  // begin il
  @override
  String get ilTitel =>
      'التعلّم من العاكس لديك';
  @override
  String get ilUitleg =>
      'في المساء يقرأ التطبيق كم أنتجت ألواحك من الكهرباء في ذلك اليوم. هكذا تناسب التوقعات سطحك أكثر فأكثر. يجب أن يقيس الجهاز كل ألواحك.';
  @override
  String get ilWacht =>
      'لم يُقَس يوم كامل بعد. يلزم فتح التطبيق مساءين متتاليين، بعد غروب الشمس وفي البيت.';
  @override
  String ilControle(int n) =>
      'الأيام المقيسة: $n من 5. بعدها يتعلّم التطبيق منها.';
  @override
  String ilAnders(String paneel) =>
      'القياس بعيد جدًا عمّا يتوقعه التطبيق. لذلك لا يتعلّم التطبيق منه. هل يقيس الجهاز كل ألواحك؟ هل بياناتك في «$paneel» صحيحة؟';
  @override
  String ilLeert(int n) =>
      'يتعلّم التطبيق من ألواحك. الأيام المقيسة: $n.';
  @override
  String get ilWeg =>
      'حُذفت الأيام المقيسة. ما أدخلته بنفسك يبقى.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'يتوقع التطبيق الآن ${percent(pct)} ${lager ? 'أقل' : 'أكثر'}. تعلّم ذلك من إنتاجك المقيس.';
  @override
  String get ilFactorGoed =>
      'التوقعات تطابق إنتاجك المقيس.';
  @override
  String ilMarge(int pct) =>
      'في 4 من كل 5 أيام، أنتجت ألواحك أكثر أو أقل من المتوقع بنسبة ${percent(pct)} على الأكثر.';
  @override
  String ilWaakhond(String titel) =>
      'هل «$titel» مُفعَّل؟ عندها يُحسب أيضًا ما يقيسه التطبيق نفسه. ما أدخلته بنفسك له الأولوية.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'التوقعات تطابق ما أدخلته (${_ayyam(dagen)}).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'استغلّ ${isToday ? 'اليوم' : 'الغد'}: بعده على الأرجح '
      '${switch (n) { 2 => 'يومان', 3 => 'ثلاثة أيام', _ => 'بضعة أيام' }} بشمس أقل بكثير.';
  @override
  String get grijsNa => ' بعد ذلك شمس أقل.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'في الأسبوع: $lijst.${geleerd ? ' بهذا المعدّل كنت تشغّلها.' : ''}';
  @override
  String get voorstelAanpassen => 'تعديل';
  @override
  String get hoeVaakPerWeek => 'كم مرة يعمل كل جهاز في الأسبوع؟';
  @override
  String get geenVoorstel => 'لا اقتراح';
  @override
  String heroTimerNu(String namen) => 'اضبط المؤقت الآن: $namen';
  @override
  String heroAanNu(String namen) => 'شغّل الآن: $namen';
  @override
  String get statusTimerNu => 'اضبط المؤقت الآن';
  @override
  String get statusAanNu => 'شغّل الآن';
  @override
  String get timerGezet => 'تم ضبط المؤقت';
  @override
  String timerGezetRond(String tijd) => 'تم ضبط المؤقت · البدء نحو $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet، $apparaat';
  @override
  String isTimerGezet(String apparaat) => 'مؤقت $apparaat مضبوط';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'المتوقع ${isToday ? 'اليوم' : 'غدًا'}: ${_kwh(kwh)} من سطحك';
  @override
  String get koopGratis => 'يبقى مجانيًا: أكثر لحظات اليوم شمسًا.';
  @override
  String get koopOok => 'اشترِ مرة واحدة واحصل أيضًا على:';
  @override
  List<String> get koopPunten => const [
        'خطتك مع ضبط المؤقت',
        'الإشعارات',
        'الغد والأيام القادمة',
        'الأداة',
        'السيارة وسخان الماء',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat: تم التشغيل';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? 'تم تسجيل ضبط مؤقت $apparaat.'
          : 'تم تسجيل تشغيل $apparaat.';
  @override
  String aangezetOm(String tijd) => 'تم التشغيل الساعة $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan، $apparaat';
  @override
  String isAangezet(String apparaat) => 'تم تشغيل $apparaat';
  @override
  String get opbrengstFout => 'أدخل رقمًا، مثلًا 12.5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "توقع التطبيق أمس ${_ltr(verwacht)}.";
  @override
  String get opbrengstTeHoog =>
      "هذا أكثر مما يمكن أن تنتجه ألواحك في يوم واحد. هل مكتوب ${_ltr('Wh')}؟ اقسم الرقم إذن على ${_ltr('1000')}.";
  @override
  String andereTijdzone(String plaats) =>
      'الأوقات بتوقيت $plaats. تتوقف الإشعارات ما دام هاتفك في منطقة زمنية أخرى.';
  @override
  String zonweekBespaard(String money) => 'وفّرت منذ بدايتك: نحو $money';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'من $year يوفّر لك هذا نحو $money';
  @override
  String get waakhond => 'مراقب الإنتاج';
  @override
  String get waakhondUnknown =>
      'لا توجد بيانات كافية بعد. أدخل إنتاجك اليومي من حين لآخر، وسيراقب التطبيق إن كانت ألواحك تعطي ما ينبغي.';
  @override
  String waakhondHealthy(int pct) =>
      'تعطي ألواحك نحو ${percent(pct)} مما يتوقعه التطبيق. يبدو سليمًا.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'تعطي ألواحك نحو ${percent(pct)} مما يتوقعه التطبيق: أقل قليلًا من المعتاد. راقبها (ظل، أوساخ؟).';
  @override
  String waakhondCheck(int pct) =>
      'منذ مدة لا تعطي ألواحك إلا نحو ${percent(pct)} مما يتوقعه التطبيق. افحص نظامك: انظر في تطبيق العاكس واتصل بالفنّي الذي ركّبه ما دام الضمان ساريًا.';
  @override
  String get voerOpbrengstIn => 'أدخل إنتاج الأمس';
  @override
  String get opbrengstVraag =>
      'كم كيلوواط ساعة أظهر تطبيق العاكس للأمس؟';
  @override
  String get opbrengstVeld => 'إنتاج الأمس';
  @override
  String get waakhondUitlegTitel => 'ماذا يفعل المراقب؟';
  @override
  String get waakhondUitleg =>
      'كل يوم يحسب التطبيق كم من الكهرباء ينبغي أن تنتج ألواحك.\n\nمن حين لآخر، أدخل ما يظهره تطبيق العاكس. يقارن المراقب عندها بين هذين الرقمين. لا تُحسب إلا الأيام التي فيها شمس كافية.\n\nبعد أن تُدخل 5 أيام كهذه على الأقل، يضع المراقب متوسط آخر الأيام التي أدخلتها (20 يومًا على الأكثر) بجانب المتوقع. ترى النتيجة هنا على شاشة اليوم. إذا كانت منخفضة جدًا بوضوح، فقد يكون هناك خلل: عاكس يتوقف باستمرار، أو لوح معطّل، أو أوساخ، أو ظل جديد.\n\nيستخدم التطبيق أيضًا ما تُدخله لتعديل التوقعات. الأيام الأخيرة لها الوزن الأكبر.\n\nإذا لم تُدخل شيئًا، لا يفعل المراقب شيئًا.';
  @override
  String get begrepen => 'فهمت';
  @override
  String get opslaan => 'حفظ';
  @override
  String get annuleren => 'إلغاء';
  @override
  String get opbrengstBedankt => 'تم الحفظ. المراقب يتابع.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'اليوم' : 'غدًا';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day أقل بنحو ${percent(pct)} بسبب الحرارة على ألواح شرفتك (تقدير).'
          : '$day أقل بنحو ${percent(pct)} بسبب الحرارة على سطحك (تقدير).',
      ExplanationKind.heavyClouds =>
        'غيوم كثيفة $day: تعطي ألواحك القليل.',
      ExplanationKind.mixedClouds =>
        '$day غائم جزئيًا على الأرجح: الشمس تظهر وتغيب.',
      ExplanationKind.evenGrey =>
        '$day رمادي بشكل متساوٍ على الأرجح (ضباب أو طبقة سحب رقيقة): ألواحك تنتج أقل طوال اليوم.',
      ExplanationKind.clearCool =>
        'صافٍ ومعتدل البرودة — أفضل ظروف لألواحك.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: سماء صافية، لكن الشمس في هذا الوقت من السنة منخفضة جدًا لألواح شرفتك.'
          : '$day: سماء صافية، لكن الشمس في هذا الوقت من السنة منخفضة جدًا لسطحك.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'مشمس اليوم' : 'مشمس جزئيًا'}: ${_ltr(window)}';
  @override
  String get tikVoorPlan => ' اضغط لعرض خطتك كاملة.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'مشمس غدًا' : 'مشمس جزئيًا غدًا'}: ${_ltr(window)}';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: اضبط المؤقت على $uren الليلة. وبذلك ينتهي التشغيل غدًا نحو $tijd.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: اضبط المؤقت على $uren الليلة. وبذلك يبدأ التشغيل غدًا نحو $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: اضبط وقت الانتهاء الليلة على $tijd.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: شغّل غدًا الساعة $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name: الموعد أبعد مما يصل إليه المؤقت. اضبطه صباح الغد.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: الموعد أبعد مما يصل إليه المؤقت. اضبطه ابتداءً من $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'الشمس قليلة اليوم' : 'الشمس قليلة غدًا';
  @override
  String get widgetOud => 'افتح SunMoment لخطة جديدة';
  @override
  String widgetBijgewerkt(String tijd) => 'آخر تحديث $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'آخر تحديث ${opDag(weekday)} الساعة \u2066$tijd\u2069';
  @override
  String get widgetPinTitel => 'ضع SunMoment على شاشتك الرئيسية';
  @override
  String get widgetPinUitleg => 'اطّلع على خطة اليوم دون فتح التطبيق.';
  @override
  String get widgetPinKnop => 'إضافة الأداة';
  @override
  String get nietNu => 'ليس الآن';

  @override
  String get feedbackTitel => 'الملاحظات والمساعدة';
  @override
  String get feedbackRij => 'أرسل لنا رسالة';
  @override
  String feedbackNaar(String email) => 'بريدنا الإلكتروني: $email';
  @override
  String get feedbackUitleg =>
      'هل هناك ما ليس صحيحًا، أو لديك فكرة؟ تُرسل رسالتك عبر تطبيق البريد أو المراسلة لديك. اكتب بلغتك.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'هناك خطأ',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'فكرة',
    FeedbackKind.melding => 'الإشعار لا يصل',
    FeedbackKind.anders => 'شيء آخر',
  };
  @override
  String get feedbackBericht => 'رسالتك';
  @override
  String get feedbackTechInfo => 'إرفاق معلومات تقنية';
  @override
  String get feedbackTechUitleg =>
      'يساعد في إصلاح المشكلات. لا اسم ولا عنوان، لكن مكانك وإعداداتك: ترى أدناه بالضبط ما يُرفق. لكن تطبيق البريد يرسل عنوان بريدك الإلكتروني.';
  @override
  String get feedbackVersturen => 'إرسال';
  @override
  String get feedbackKopieer => 'نسخ';
  @override
  String get feedbackGekopieerd => 'تم النسخ. الصقه في رسالة بريد أو رسالة.';
  @override
  String get feedbackGeenApp =>
      'لم يُعثر على تطبيق للإرسال. تم نسخ النص؛ الصقه في رسالة بريد أو رسالة.';
  @override
  String get feedbackGeenAppVraag =>
      'لم يُعثر على تطبيق للإرسال. هل تريد نسخ النص لتلصقه بنفسك في بريد أو رسالة؟';
  @override
  String get techInfoKop => 'معلومات تقنية (يمكنك حذفها)';
  @override
  String get beoordeel => 'قيّم SunMoment';
  @override
  String get checkTitel => 'فحص الإشعارات';
  @override
  String checkToestemming(bool ok) => ok
      ? 'الإشعارات مفعّلة لـ SunMoment'
      : 'الإشعارات متوقفة لـ SunMoment';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'فئة «$naam» مفعّلة'
      : 'فئة «$naam» متوقفة في Android';
  @override
  String get checkBatterijOfStop =>
      "قد يمنع توفير البطارية الإشعار. أو هل أوقفت SunMoment إجباريًا من إعدادات الهاتف؟ عندها تُحذف الإشعارات المخططة حتى تفتح التطبيق مرة أخرى.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'البطارية: بلا قيود'
      : 'توفير البطارية قد يمنع الإشعار';
  @override
  String checkGepland(bool ok) => ok
      ? 'الإشعار الصباحي التالي مجدول'
      : 'لا يوجد إشعار صباحي مجدول. هذا طبيعي مع قلة الشمس، أو حين لا يكون اليوم من أكثر أيامك شمسًا.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'لم يُحدّث التطبيق نفسه بعد. يحدث ذلك خلال يوم.'
      : 'آخر تحديث تلقائي: $tijd';
  @override
  String get openAppInstellingen => 'فتح إعدادات التطبيق';

  @override
  String weetjesTitel(Country c) => 'معلومات مفيدة';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('شغّل الأجهزة واحدًا تلو الآخر', 'تسحب الغسالات وغسالات الصحون أكثر كهرباء أثناء التسخين. واحدًا تلو الآخر، تغطي طاقتك الشمسية جزءًا أكبر منها.');
  static const _weetje2 = ('البطارية المنزلية: احسب أولًا', 'غالبًا ما تحتاج البطارية إلى سنوات كثيرة لتسترد ثمنها. احسب باستهلاكك أنت.');
  static const _weetje3 = ('لا تشغّل المجفف إلا عند وجود أحد في البيت', 'ينصح خبراء السلامة بعدم تشغيل المجفف حين لا يكون أحد في البيت. ضع كاشف دخان في الغرفة التي يوجد فيها.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'ينتهي صافي القياس دفعة واحدة في 1 يناير 2027',
        'لا يوجد إلغاء تدريجي. بعد ذلك تساوي الكهرباء التي تستخدمها بنفسك أكثر بكثير من التي تعيدها إلى الشبكة.',
      ),
      (
        'العقد الثابت لا يحتفظ عادةً بصافي القياس',
        'من 2027 تدفع ضريبة الطاقة وضريبة القيمة المضافة على كل كهرباء الشبكة، حتى مع عقد ثابت. فقط إذا كان عقدك يعد بصافي القياس صراحةً قد يختلف الأمر. اقرأه.',
      ),
      (
        'من 2027: الاستهلاك الذاتي يساوي نحو \u20660.22⁠–⁠0.30 €\u2069 لكل kWh',
        'إعادة الكهرباء إلى الشبكة لا تجلب صافيًا شيئًا تقريبًا في معظم العقود الثابتة: من 0 إلى 3 سنتات لكل kWh.',
      ),
      (
        'لا تطفئ ألواحك',
        'مع عقد ثابت لا يجدي ذلك. فقط مع عقد ديناميكي، عند الأسعار السالبة، قد يكون منطقيًا.',
      ),
      (
        'البطارية المنزلية لا تسترد تكلفتها عادةً (بعد)',
        'تدوم غالبًا نحو 10 سنوات، لكن استرداد ثمنها قد يستغرق 15 سنة أو أكثر. لا يوجد دعم.',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'الشبكة في أشد ازدحامها من \u206616:00⁠–⁠21:00\u2069',
        'تطلب الحكومة استخدام كهرباء أقل في هذه الساعات. الإضاءة والحاسوب المحمول والتلفاز والطبخ لا مشكلة فيها.',
      ),
      (
        'الألواح على سطحك: غالبًا بلا ترخيص',
        'يجب أن يكون ميل الألواح مثل ميل السطح. أحيانًا يلزم ترخيص مع ذلك، مثلًا إذا لم تسمح الخطة المحلية. بلديتك تعرف.',
      ),
      (
        'سجّل ألواحك الشمسية',
        'هذا إلزامي بالقانون ويتم عبر energieleveren.nl. شركة الشبكة تحتاج هذه المعلومة.',
      ),
      (
        'سجّل بطارية منزلك أيضًا',
        'هل بطاريتك موصولة بالشبكة وقدرتها \u20660.8\u00A0kW\u2069 أو أكثر؟ إذن سجّلها بنفسك عبر energieleveren.nl.',
      ),
      (
        'الألواح الشمسية على منزلك: ضريبة قيمة مضافة 0%',
        'التركيب أيضًا بلا ضريبة قيمة مضافة. أما الألواح متعددة الوظائف، مثل ألواح PVT والمجمّعات الشمسية والألواح في النوافذ، فضريبتها 21%.',
      ),
      (
        'ضريبة القيمة المضافة على ما تعيده للشبكة: غالبًا لا شيء',
        'من يعيد الكهرباء إلى الشبكة يُعدّ رسميًا خاضعًا لضريبة القيمة المضافة. بلا رقم ضريبي ومع ألواح لا تتجاوز \u206615,000\u2069 واط ذروة، لا داعي لفعل شيء.',
      ),
      (
        'مايو هو أكثر الشهور شمسًا',
        'في مايو تسطع الشمس في هولندا 223 ساعة في المتوسط، أكثر من أي شهر آخر.',
      ),
      (
        'في ديسمبر شمس أقل بعشر مرات من يونيو',
        'على مدار يوم كامل، الإشعاع الشمسي في ديسمبر عُشر ما هو عليه في يونيو فقط. لذلك تنتج ألواحك كهرباء أقل بكثير في الشتاء.',
      ),
      (
        'الساحل الغربي هو الأكثر شمسًا',
        'وكذلك جزر وادن الغربية. عندما تهب الريح من البحر، يجعل ماء البحر البارد السحب الركامية أقل.',
      ),
      (
        'في الصيف تكون الشمس أقوى نحو الواحدة والنصف',
        'ليس في الثانية عشرة: في هولندا تكون الشمس صيفًا في أعلى نقطة لها نحو الواحدة والنصف. حينها تكون أقوى.',
      ),
      (
        'في 2025 كان سعر الكهرباء سالبًا 581 ساعة',
        'كان ذلك في بورصة الكهرباء، نحو 7% من السنة. السبب: كهرباء شمسية وريحية أكثر من الحاجة، في أيام مشمسة كثيرة الرياح في الربيع والصيف.',
      ),
      (
        'غسالة الصحون: اختر برنامج eco',
        'يستغرق وقتًا أطول، لكنه يستهلك كهرباء أقل بأكثر من 25% من البرنامج العادي. تشغيلها ممتلئة دائمًا بدل ثلاثة أرباع يوفر نحو 20% إضافية.',
      ),
    ],
    Country.be => const [
      (
        'إعادة الكهرباء إلى الشبكة تجلب القليل',
        'لا تحصل إلا على بضعة سنتات لكل kWh تضعه على الشبكة. كهرباء الشبكة تكلّف بسهولة 25 سنتًا أو أكثر. استخدام طاقتك الشمسية بنفسك يوفّر أكثر.',
      ),
      (
        'تعرفة القدرة: تجنّب الذروات الكبيرة',
        'يقيس مشغّل الشبكة كل شهر ربع الساعة الذي سحبت فيه أكبر قدر من الكهرباء من الشبكة. تدفع حسب متوسط هذه الذروات الشهرية على 12 شهرًا، وهو \u20662.5 kW\u2069 على الأقل. شغّل الأجهزة واحدًا تلو الآخر، لا معًا.',
      ),
      (
        'ساعات شبكة رخيصة من 11:00 إلى 17:00',
        'منذ 2026 تتضمن تعرفة النهار/الليل ساعات رخيصة كل يوم من 11:00 إلى 17:00، إضافةً إلى الليل. هذا يناسب الساعات المشمسة.',
      ),
      (
        'الأنظمة القديمة: عدّاد يدور إلى الخلف حتى 2030',
        'الأنظمة السابقة لعام 2024 التي تصل إلى \u206610 kW\u2069 تحتفظ به حتى نهاية 2030، حتى مع عدّاد رقمي. بالنسبة لها، التوقيت يجلب القليل الآن. الأنظمة الأحدث أو الأكبر ليس لديها ذلك.',
      ),
      (
        'ألواح المقبس: ابقَ دون 800 واط',
        'دون 800 واط ومع عدّاد رقمي لا تحتاج إلى التسجيل. مع عدّاد قديم يجب أن تُبلغ Fluvius خلال 30 يومًا.',
      ),
      (
        'تحقق من استهلاكك في Mijn Fluvius',
        'مع عدّاد رقمي ترى هناك، لكل ربع ساعة، ما تأخذه من الشبكة وما تعيده إليها.',
      ),
      (
        'بروكسل: تعرفات شبكة جديدة في 2028 و2030',
        'من 1 يناير 2028 يعتمد جزء من رسوم الشبكة على القدرة المتاحة لمنزلك، لا على وقت استخدامك للكهرباء. ومن 1 يناير 2030 توجد ثلاث فترات: الذروة \u206617:00\u2060–\u206022:00\u2069، النهار \u206607:00\u2060–\u206017:00\u2069، الليل \u206622:00\u2060–\u206007:00\u2069.',
      ),
      (
        'التعرفة الليلية الحصرية تنتهي في 1 يناير 2028',
        'عندها تنتهي تمامًا التعرفة الليلية الحصرية لسخان الماء أو التدفئة بالتخزين، وكذلك الإشارة التي تشغّلها. وحتى ذلك الحين تشغّل الشبكة هذا السخان: لا يحتاج إلى مؤقّت.',
      ),
      _weetje2,
      (
        'شغّل المجفف وأنت في البيت',
        'هذا ما تنصح به خدمات الإطفاء. تأكد من وجود كاشف دخان يعمل.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'يوليو هو الشهر الأكثر شمسًا، لا يونيو',
        'في يونيو تكون الأيام أطول، لكن الشمس تسطع أكثر في المتوسط في يوليو. هذا ما يقيسه معهد الأرصاد البلجيكي (KMI) في أوكل.',
      ),
      (
        'عقد ديناميكي: سعر لكل ربع ساعة',
        'مع العقد الديناميكي يتغير سعر الكهرباء كل ربع ساعة. أسعار الغد معروفة قبل يوم. تحتاج إلى عدّاد رقمي.',
      ),
      (
        'سخان بمضخة حرارية: ماء ساخن من الشمس',
        'يستهلك سخان الماء بمضخة حرارية كهرباء أقل بكثير من السخان الكهربائي العادي. دعه يسخّن الماء عندما تنتج ألواحك الكهرباء، قرب الظهر.',
      ),
      (
        'ما تضعه على الشبكة لا يُحسب في ذروتك',
        'في تعرفة القدرة لا تُحسب إلا الكهرباء التي تأخذها من الشبكة. إذا وضعت ألواحك كهرباء كثيرة على الشبكة، فلا ترتفع ذروتك.',
      ),
      (
        'رسوم الشبكة في 2027: نحو 498\u00A0€ في السنة',
        'في 2027 تدفع الأسرة المتوسطة في فلاندر نحو 498\u00A0€ رسوم شبكة للكهرباء، شاملة الضريبة. هذا أكثر بـ35\u00A0€ من 2026.',
      ),
      (
        'عدّاد رقمي للجميع بحلول يوليو 2029',
        'في موعد أقصاه 1\u00A0يوليو 2029 يجب استبدال كل العدّادات القديمة في فلاندر بعدّاد رقمي.',
      ),
      (
        'موقع Stroomvoorspeller يعرض الشمس والرياح قربك',
        'يقدّر هذا الموقع التابع للحكومة الفلمنكية كل ساعة كم من الكهرباء يأتي من الشمس والرياح، وكذلك لكل بلدية. وفيه أيضًا توقّع للغد.',
      ),
      (
        'Tarif Impact: ثلاثة أسعار في اليوم',
        'مع عدّاد رقمي يمكنك أن تطلب من مورّدك tarif Impact. تكون الشبكة عندها أرخص في \u206601:00\u2060–\u206007:00\u2069 و\u206611:00\u2060–\u206017:00\u2069، وأغلى في \u206617:00\u2060–\u206022:00\u2069.',
      ),
      (
        'في عطلة نهاية الأسبوع أيضًا ساعات غالية',
        'منذ 2026 لم تعد عطلة نهاية الأسبوع رخيصة بالكامل في تعرفة النهار والليل. يوم السبت والأحد أيضًا تكلّف الكهرباء أكثر في \u206607:00\u2060–\u206011:00\u2069 و\u206617:00\u2060–\u206022:00\u2069.',
      ),
      (
        'عدّاد رقمي: مجانًا، وللجميع بنهاية 2029',
        'استبدال العدّاد القديم بعدّاد رقمي مجاني. بحلول 31\u00A0ديسمبر 2029 يُفترض أن تكون كل العدّادات في والونيا رقمية.',
      ),
      (
        'بروكسل: عدّاد ذكي عند الطلب، بلا تكلفة إضافية',
        'يمكن لكل أسرة في بروكسل أن تطلب من Sibelga تركيب عدّاد ذكي بلا تكلفة إضافية. لا تدفع إلا مقابل توصيل جديد أو عدّاد إضافي.',
      ),
      (
        'بروكسل: عطلة نهاية الأسبوع كلها بالتعرفة المنخفضة',
        'مع عدّاد النهار والليل في بروكسل تدفع التعرفة المنخفضة ليلًا وطوال عطلة نهاية الأسبوع وفي العطل الرسمية. التعرفة المرتفعة تسري فقط في أيام العمل نهارًا.',
      ),
    ],
    Country.de => const [
      (
        'استخدام كهربائك بنفسك يجلب أكثر',
        'الأنظمة الصغيرة الجديدة تحصل على نحو 7.7 سنت لكل kWh تُرسله إلى الشبكة (2026). كهرباء الشبكة تكلّف نحو 37 سنتًا في المتوسط. لذا فكل kWh تستخدمه بنفسك يساوي أكثر بكثير.',
      ),
      (
        'قانون ذروة الطاقة الشمسية: استخدم الكهرباء وقت الظهيرة',
        'منذ 25 فبراير 2025 لا يُسمح للأنظمة الجديدة دون عدّاد ذكي إلا بإرسال 60% على الأكثر من قدرتها القصوى إلى الشبكة. ومع عدّاد ذكي لا يُدفع شيء حين تكون أسعار سوق الكهرباء سالبة.',
      ),
      (
        'ألواح الشرفة: الكهرباء التي تصدّرها لا تجلب شيئًا تقريبًا',
        'يُسمح لأنظمة الشرفة بعاكس حتى 800 واط وألواح حتى 2,000 واط. سجّلها في Marktstammdatenregister. الكهرباء التي تذهب إلى الشبكة لا يُدفع مقابلها تقريبًا أبدًا.',
      ),
      _weetje1,
      (
        'البطارية المنزلية: احسب أولًا',
        'البطارية لا تسترد ثمنها في كل بيت. يعتمد ذلك على سعر الكهرباء، ومقابل التصدير، وكم من الكهرباء تستهلك في المساء.',
      ),
      (
        'لا تشغّل المجفف إلا عند وجود أحد في البيت',
        'تنصح Stiftung Warentest بعدم تشغيل المجفف دون رقابة، مثلًا وأنت خارج البيت. ضع كاشف دخان في الغرفة التي يوجد فيها.',
      ),
      (
        'الشاحن أو المضخة الحرارية: قد تخفّض الشبكة قدرته',
        'يجوز لمشغّل الشبكة أن يخفّض قدرة الشواحن والمضخات الحرارية وبطاريات المنازل الجديدة، لكنه لا يطفئها أبدًا. والرسوم الأرخص حسب الوقت متاحة فقط مع أحد هذه الأجهزة. وعندها تشمل كل الكهرباء التي تمر عبر العداد نفسه.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'لا ضريبة قيمة مضافة على الألواح الشمسية والبطارية',
        'لا تدفع ضريبة القيمة المضافة على الألواح الشمسية على منزلك أو قربه. وينطبق ذلك أيضًا على العاكس والتركيب وبطارية المنزل.',
      ),
      (
        'مستأجر أو في شقة: يمكنك طلب ألواح الشرفة',
        'على المؤجر من حيث المبدأ أن يسمح بألواح الشرفة؛ ومجرد مظهر مختلف ليس سببًا للرفض، كما قضت محكمة العدل الاتحادية. وفي شقة تملكها يجب على المالكين أيضًا السماح بها، لكنهم يقررون الكيفية.',
      ),
      (
        'لا ضريبة دخل على كهربائك الشمسية',
        'ما تكسبه ألواح حتى 30 kWp على منزل لأسرة واحدة معفى من ضريبة الدخل. ويشمل ذلك أيضًا المقابل عن الكهرباء التي ترسلها إلى الشبكة.',
      ),
      (
        'على كل مورد أن يقدم تعرفة ديناميكية',
        'منذ 2025 على كل مورد كهرباء أن يقدم تعرفة ديناميكية. وتحتاج لذلك إلى عداد ذكي. يمكنك طلبه بنفسك؛ ويُعد مبلغ لمرة واحدة حتى 100 يورو معقولًا.',
      ),
      (
        'سعر سوق الكهرباء يتغير كل ربع ساعة',
        'منذ أكتوبر 2025 تحدد بورصة الكهرباء سعرًا لكل ربع ساعة. ويجب تقديم عروض اليوم التالي حتى 12:00، لذا تُعرف أسعار الغد بعد الظهر.',
      ),
      (
        '573 ساعة بسعر سالب',
        'في 2025 كان سعر سوق الكهرباء سالبًا خلال 573 ساعة، أكثر من 2024 (457 ساعة). ومع تعرفة ديناميكية تكون هذه الساعات أرخص وقت للغسيل.',
      ),
      (
        'شمس أقل بكثير في الشتاء',
        'في يونيو ويوليو يسقط في المتوسط أكثر من 160 kWh من ضوء الشمس في الشهر على كل متر مربع، وفي ديسمبر أقل من 20 kWh. لذا تنتج ألواحك في الشتاء أقل بكثير.',
      ),
      (
        'الأيام الباردة المشمسة مفيدة للألواح',
        'تعمل الألواح الشمسية بكفاءة أكبر عندما يكون الجو باردًا. لذلك يعطي يوم صافٍ وبارد كهرباء كثيرة نسبيًا.',
      ),
      (
        'الغسلة القصيرة لا توفر الكهرباء',
        'البرنامج القصير يوفر الوقت لا الطاقة. ودرجة الحرارة أهم بكثير من المدة. للغسيل العادي اختر برنامج Eco.',
      ),
      (
        'غسالة الصحون: لا تشطف أولًا',
        'غسالة صحون ممتلئة على برنامج Eco تستهلك أقل من الغسل باليد. لا تشطف الصحون أولًا، خاصة بالماء الدافئ.',
      ),
      (
        '2025: عام قياسي للكهرباء الشمسية',
        'في 2025 جاء 16% من الكهرباء المنتجة في ألمانيا من الألواح الشمسية: 70.1 مليار kWh. وهذا أعلى رقم في عام كامل منذ بدء الإحصاء في 2018.',
      ),
      (
        'شارك كهرباءك الشمسية مع الآخرين',
        'منذ 1 يونيو 2026 يجب على مشغل الشبكة أن يتيح مشاركة الكهرباء من نظامك مع آخرين في منطقة شبكته (energy sharing). أما باقي الكهرباء فيواصلون شراءه من مورّد.',
      ),
    ],
    Country.at => const [
      (
        'استخدامك للكهرباء بنفسك يساوي عادةً أكثر',
        'كثير من المورّدين لا يدفعون إلا نحو \u20662⁠–⁠6\u2069 سنتات لكل kWh تعيده (2026). تدفع OeMAG سعر السوق، الذي يُحدَّد من جديد كل شهر. كهرباء الشبكة تكلّف أكثر بكثير.',
      ),
      (
        'الأنظمة الجديدة: يجوز حدّ التصدير عند \u206670%\u2069',
        'في الأنظمة الجديدة أو الموسّعة يجوز لمشغّل الشبكة أن يحدّ ما تعيده إلى الشبكة عند \u206670%\u2069 من قدرة الألواح. يعيد المنزل عندها أقل بنحو \u20662%\u2069 فقط في السنة. استخدم أكثر بنفسك في ظهيرة الأيام المشمسة.',
      ),
      _weetje1,
      (
        'البطارية المنزلية: احسب أولًا',
        'غالبًا ما تحتاج البطارية إلى سنوات كثيرة لتسترد ثمنها. بعض الولايات تقدّم دعمًا، مثلًا بورغنلاند. احسب باستهلاكك أنت.',
      ),
      _weetje3,
      (
        'الصيف: شبكة أرخص من 10:00 إلى 16:00',
        'من 1 أبريل إلى 30 سبتمبر تكون رسوم الشبكة عن كل kWh أقل بنسبة \u206620%\u2069 كل يوم من 10:00 إلى 16:00 في 2026. وتعود هذه الفترة في 2027 أيضًا. تحتاج إلى عداد ذكي يقيس استهلاكك كل ربع ساعة.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'شارك كهرباء الشمس دون تأسيس جمعية',
        'بموجب قانون الكهرباء الجديد (ElWG) يمكنك أيضًا مشاركة كهرباء الشمس بعقد مباشر بين الأشخاص (P2P). لم تعد بحاجة إلى تأسيس جمعية. تتفقون على السعر بأنفسكم، ويمكن أن يكون مجانيًا.',
      ),
      (
        'مجتمع الطاقة: رسوم أقل على الكهرباء المشتركة',
        'في مجتمع للطاقة المتجددة (EEG) لا تدفع ضريبة الكهرباء ولا مساهمة الطاقة المتجددة على الكهرباء المشتركة. وفي المنطقة المحلية أو الإقليمية تكون رسوم الشبكة أقل أيضًا.',
      ),
      (
        'الذروة القصيرة عند التشغيل لا تُحسب وحدها',
        'في السعر الجديد لأعلى ذروة لديك يُحسب متوسط ربع ساعة كاملة. بضع دقائق من القدرة العالية عند تشغيل جهاز لا تجعل ربع الساعة تلك غالية وحدها.',
      ),
      (
        'من أكتوبر 2027: شبكة أرخص في ليالي الشتاء',
        'من 1 أكتوبر حتى 31 مارس ستكون رسوم الشبكة أقل كل ليلة من 23:00 إلى 05:00، لأول مرة في أكتوبر 2027. يجب أن يتمكن مشغل الشبكة من قراءة عدادك الذكي كل ربع ساعة.',
      ),
      (
        'القياس كل ربع ساعة: غالبًا تفعّله بنفسك',
        'للحصول على رسوم الشبكة الأرخص في الصيف تحتاج إلى عداد ذكي يقيس كل ربع ساعة. يمكنك عادةً تفعيل ذلك بنفسك في بوابة العملاء.',
      ),
      (
        'العقد الديناميكي لا يناسب الجميع',
        'في العقد الديناميكي يتغير السعر كل ساعة أو حتى كل ربع ساعة، ولا تعرف الأسعار إلا في اليوم السابق. إذا كنت تستخدم الكهرباء غالبًا في الصباح الباكر والمساء، فالسعر الثابت على الأرجح أفضل بحسب الوزارة.',
      ),
      (
        'التعرفة الاجتماعية: 6 سنتات لكل kWh من الطاقة',
        'إذا كنت معفى من رسوم ORF (وليس بصفتك طالبًا)، تدفع مقابل الطاقة 6 سنتات فقط لكل kWh، لحد أقصى 2900 kWh في السنة. وتضاف رسوم الشبكة والضرائب والرسوم الأخرى.',
      ),
      (
        'مضخة حرارية: دعم حتى 5000 يورو في 2027',
        'إذا استبدلت تدفئة تعمل بزيت التدفئة أو الغاز أو الفحم أو مدافئ كهربائية تخزينية بمضخة حرارية، تحصل في 2027 على ما يصل إلى 5000 يورو ما دام التمويل متاحًا. قدّم الطلب قبل أن تطلب أي شيء: الأعمال السابقة لا تُحتسب.',
      ),
      (
        'تختلف الشمس كثيرًا حسب المنطقة',
        'في Neusiedl am See تسطع الشمس في المتوسط نحو 2100 ساعة في السنة، وفي Krimml نحو 1360 ساعة فقط. كمية كهرباء الشمس التي تنتجها تعتمد كثيرًا على مكان سكنك.',
      ),
      (
        'نحو 11 GW من الألواح الشمسية',
        'في نهاية 2025 كان في النمسا نحو 11 GW من الألواح الشمسية. وفي 2025 وحدها أضيف نحو 1.8 GW.',
      ),
      (
        'سيارات كهربائية أكثر من البنزين والديزل معًا',
        'في أكتوبر 2026 سُجلت في النمسا 8434 سيارة كهربائية جديدة. وللشهر الثاني على التوالي كانت أكثر من سيارات البنزين والديزل الجديدة معًا.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'ألواح المقبس: أقل من 800 واط',
        'إذا كانت قدرة نظامك أقل من 800 واط فلا تحتاج إلى عقد ربط بالشبكة. أبلغ مشغّل الشبكة قبل أسبوعين من تشغيله.',
      ),
      (
        'اعتبارًا من 2027: أعلى ربع ساعة لديك سيدخل في الحساب',
        'اعتبارًا من 2027 يحاسبك مشغّل الشبكة أيضًا على أعلى ربع ساعة لديك في الشهر. يختلف موعد البدء من منطقة شبكة إلى أخرى. وفي موعد أقصاه 1 يوليو 2028 يسري ذلك على الجميع. شغّل الأجهزة الكبيرة واحدًا بعد الآخر: هكذا تبقى الذروة منخفضة.',
      ),
    ],
    Country.ch => const [
      (
        'استخدام كهربائك بنفسك يوفّر نحو \u206615⁠–⁠20 Rp\u2069 لكل kWh أكثر من تصديرها',
        'في 2026 تكلّف كهرباء الشبكة نحو \u206627.7 Rp\u2069 لكل kWh (الوسيط). الكهرباء الشمسية المصدَّرة تجلب \u20666⁠–⁠13 Rp\u2069، حسب شركة الكهرباء لديك.',
      ),
      (
        'استخدام كهربائك بنفسك يجلب أكثر',
        'من 1 يناير 2027 تكلّف كهرباء الشبكة نحو \u206626.5 Rp\u2069 لكل kWh (الوسيط). الكهرباء المصدَّرة تجلب أقل بكثير، لذا فاستخدامها بنفسك يوفّر أكثر.',
      ),
      (
        "كثير من مشغلي الشبكات: إعادة \u206670%\u2069 على الأكثر",
        "كثير من مشغلي الشبكات (مثل CKW وWWZ) لا يسمحون للأنظمة الجديدة، أو التي لها عاكس جديد، بأن تعيد إلى الشبكة أكثر من \u206670%\u2069 من قدرة الألواح. ومنذ 1 يناير 2026 يسمح لهم القانون بأن يقتطعوا بهذه الطريقة \u20663%\u2069 على الأكثر من الإنتاج السنوي. استخدم أكثر بنفسك في ظهيرة الأيام المشمسة.",
      ),
      (
        'من 2027 قد يتبع مقابل التصدير سعر السوق',
        'من 1 يناير 2027 يجوز لشركة الكهرباء أن تدفع السعر السائد لحظة التصدير. في ظهيرة الأيام المشمسة يكون هذا السعر منخفضًا غالبًا. الأنظمة الصغيرة تحتفظ بحد أدنى قانوني.',
      ),
      (
        'تحقق من تعرفة الليل والظهيرة لديك',
        'كثير من شركات الكهرباء تلغي التعرفة الليلية الرخيصة. بعضها يجعل الظهيرة أرخص بدلًا منها. انظر في جدول تعرفتك قبل تشغيل الأجهزة ليلًا.',
      ),
      (
        'ألواح المقبس: حتى 600 واط',
        'يُسمح بأنظمة المقبس الشمسية الصغيرة حتى 600 واط. أبلغ مشغّل الشبكة قبل تشغيلها.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "شارك الكهرباء الشمسية مع جيرانك: رسوم شبكة أقل بـ \u206640%\u2069",
        "منذ 1 يناير 2026 يمكنك أن تُكوّن مع جيرانك في منطقة الشبكة نفسها مجتمعًا محليًا للكهرباء (LEG). عن الكهرباء الشمسية المشتركة تدفع تعرفة شبكة أقل بـ \u206640%\u2069، أو بـ \u206620%\u2069 إذا كان على الكهرباء أن تمر عبر محوّل.",
      ),
      (
        "الأنظمة الصغيرة: \u20666 Rp\u2069 على الأقل لكل kWh",
        "تحصل الأنظمة الأقل من \u206630 kW\u2069 بحكم القانون على \u20666 Rp\u2069 على الأقل لكل kWh عن الكهرباء الشمسية المصدَّرة. إذا كان سعر السوق أقل، يدفع مشغّل الشبكة الفرق كل ربع سنة.",
      ),
      (
        "الألواح شديدة الميل تحصل على مكافأة",
        "هل ميل ألواحك \u206675\u2069 درجة على الأقل، كما على واجهة مبنى؟ عندها تضيف Pronovo مكافأة إلى الدعم لمرة واحدة: \u2066400 CHF\u2069 لكل kW إذا كانت مدمجة في الواجهة، و\u2066200 CHF\u2069 لكل kW إذا كانت مثبتة عليها.",
      ),
      (
        "الدعم لمرة واحدة من \u20662 kW\u2069",
        "دعم Pronovo لمرة واحدة هو فقط للأنظمة التي لا تقل عن \u20662 kW\u2069 في مكان ثابت. اللوح الصغير الذي يوصل بالمقبس لا يستحقه.",
      ),
      (
        "2027: الطاقة والشبكة تكلفان تقريبًا الشيء نفسه",
        "في 2027 تدفع الأسرة النموذجية نحو \u206611.35 Rp\u2069 لكل kWh عن الطاقة نفسها و\u206610.94 Rp\u2069 عن الشبكة (الوسيط). سعر بلديتك موجود على strompreis.elcom.admin.ch.",
      ),
      (
        "تعرفات الشبكة الديناميكية مسموحة الآن",
        "منذ 2026 يجوز لمشغّل الشبكة أن يحسب تعرفة شبكة ديناميكية تكافئ الاستهلاك حين تكون الشبكة هادئة. إذا كانت هذه تعرفته الأساسية، فعليه أن يعرض أيضًا تعرفة بلا جزء ديناميكي.",
      ),
      (
        "الغسالة: نحو \u206610%\u2069 من كهربائك",
        "تستهلك الغسالة في المتوسط نحو \u206610%\u2069 من كهرباء الأسرة. اختر برنامج التوفير على \u206620\u2060–\u206030\u2069 درجة: يستغرق وقتًا أطول، لكن البرنامج القصير يستهلك كهرباء وماء أكثر بكثير.",
      ),
      (
        "غسالة الصحون أفضل من الغسل باليد",
        "غسالة الصحون الحديثة تستهلك لنفس الصحون نصف الماء وكهرباء أقل بالربع مقارنة بالغسل باليد. شغّلها فقط عندما تمتلئ، ولا تشطف الصحون مسبقًا.",
      ),
      (
        "الكهرباء الشمسية تغطي نحو \u206614%\u2069 من الاستهلاك",
        "في 2025 أنتجت الألواح الشمسية في سويسرا \u20667948 GWh\u2069. هذا \u206613.7%\u2069 من كل الكهرباء التي استهلكها البلد في ذلك العام.",
      ),
      (
        "في أبريل كانت الكهرباء الشمسية تساوي \u20662.3 Rp\u2069 فقط",
        "في أبريل 2026 كانت الكهرباء الشمسية تساوي في السوق في المتوسط \u20662.3 Rp\u2069 فقط لكل kWh (من دون ضريبة). كهرباء الشبكة تكلف أكثر من عشرة أضعاف. لذا يفيد الاستهلاك الذاتي أكثر في الربيع.",
      ),
      (
        "اعرف كم شمسًا يتلقى سقفك",
        "على sonnendach.ch تُظهر الحكومة الاتحادية لكل سقف كم كهرباء وحرارة يمكن أن ينتج. توجد أيضًا نسخة للواجهات.",
      ),
      (
        "السيارة تبقى متوقفة 23 ساعة في اليوم",
        "بحسب EnergieSchweiz تبقى السيارة متوقفة في المتوسط 23 ساعة في اليوم. لذا يوجد غالبًا وقت لشحن سيارة كهربائية والشمس مشرقة.",
      ),
    ],
    Country.li => const [
      (
        'اسأل عمّا تحصل عليه مقابل الكهرباء المصدَّرة',
        'قارن ما تحصل عليه مقابل الكهرباء المصدَّرة بسعر الكهرباء لديك. إذا كانت كهرباء الشبكة أغلى، فالاستهلاك الذاتي يوفّر أكثر.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        'اعتبارًا من 2027: أعلى ربع ساعة لديك يدخل في الحساب',
        'اعتبارًا من 1 يناير 2027 تحتسب Liechtensteinische Kraftwerke (LKW) أيضًا ربع الساعة في الشهر الذي تستخدم فيه أكبر قدر من الكهرباء في وقت واحد: \u20662.10 CHF\u2069 لكل kW. ومن 17:00 إلى 22:00 تكلّف كل kWh \u20662.10 Rp\u2069 إضافية. شغّل الأجهزة واحدًا تلو الآخر.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'التصدير: سعر سوق الكهرباء لكل ربع ساعة',
        'في تعويض LKW بسعر السوق تحصل الكهرباء التي تصدّرها على سعر سوق الكهرباء لكل ربع ساعة، لكن ليس أقل من صفر أبدًا. في فترات بعد الظهر المشمسة يكون السعر منخفضًا غالبًا: عندها يكون استخدامها بنفسك هو الأوفر.',
      ),
      (
        '303 ساعات بسعر تحت الصفر',
        'في 2025 كان السعر في بورصة الكهرباء تحت الصفر لمدة 303 ساعات. ومع كثرة الألواح الشمسية يحدث هذا أكثر فأكثر. وكان أدنى سعر في 11 مايو بين 13:00 و14:00.',
      ),
      (
        'الشبكة أرخص في الصيف',
        'في 2027 تكلّف شبكة LKW \u20666.70 Rp\u2069 لكل kWh من 1 أبريل إلى 30 سبتمبر. ومن أكتوبر إلى مارس \u20668.80 Rp\u2069 لكل kWh (دون ضريبة القيمة المضافة).',
      ),
      (
        'LKWfree: من 2027 سعر لكل ربع ساعة',
        'من 2027 تتبع تعرفة LKWfree الديناميكية سعر سوق الكهرباء لكل ربع ساعة، مضافًا إليه \u20661.40 Rp\u2069 لكل kWh. ترى أسعار الغد قبل يوم.',
      ),
      (
        'تعرفة أخرى؟ فقط في 1 يناير أو 1 يوليو',
        'لدى LKW يمكنك تغيير التعرفة فقط في 1 يناير أو 1 يوليو. أبلغ قبل شهرين: لموعد 1 يوليو إذن حتى نهاية أبريل على الأكثر.',
      ),
      (
        'ألواح شمسية: \u2066650 CHF\u2069 لكل kWp من الدولة',
        'على سطح قائم تعطي الدولة \u2066650 CHF\u2069 لكل kWp، أي \u20666500 CHF\u2069 مقابل \u206610 kWp\u2069. وتضيف البلدية غالبًا حتى المبلغ نفسه. اسأل بلديتك.',
      ),
      (
        'دعم؟ أولًا الموافقة ثم البدء',
        'لا تبدأ بالألواح الشمسية أو المضخة الحرارية إلا بعد الموافقة على الدعم. إن بدأت قبل ذلك تفقد حقك في الدعم.',
      ),
      (
        'سخان ماء بمضخة حرارية: دعم \u2066750 CHF\u2069',
        'لسخان ماء بمضخة حرارية تعطي الدولة \u2066750 CHF\u2069. ويُدعم سخان واحد لكل مسكن.',
      ),
      (
        'مبنى من كل ثلاثة ينتج كهرباء شمسية',
        'في نهاية 2025 كان في ليختنشتاين 3852 نظامًا شمسيًا بقدرة إجمالية \u206687.1 MWp\u2069. أي أن نحو ثلث المباني ينتج كهرباءه الشمسية بنفسه.',
      ),
      (
        'اغسل على 20 درجة',
        'الغسيل غير المتسخ كثيرًا ينظف جيدًا على 20 درجة، كما تقول LKW. وهذا يوفّر حتى 70% من الطاقة مقارنة بالغسل على 60 درجة.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'ألواح المقبس: حتى 600 واط',
        'يُسمح بأنظمة المقبس الشمسية الصغيرة حتى 600 واط. سجّل نظامك لدى LKW. تعدّل LKW عدّادك مجانًا.',
      ),
    ],
    Country.lu => const [
      (
        'التصدير أم الاستهلاك الذاتي؟',
        'تحقق مما تحصل عليه مقابل الكهرباء المصدَّرة وقارنه بسعر الكهرباء لديك. إذا كانت كهرباء الشبكة أغلى، فالاستهلاك الذاتي يجلب أكثر.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'دفعة ثابتة للأنظمة التي تبدأ في 2027',
        'إذا بدأ نظامك حتى 10 kWp ضخ الكهرباء إلى الشبكة في 2027، فالدفعة الثابتة 0.1293 يورو لكل kWh. ومن 10 إلى 30 kWp هي 0.1215 يورو.',
      ),
      (
        'Klimabonus أو دفعة ثابتة',
        'إذا حصلت على Klimabonus لألواح شمسية جديدة، فإنك تتنازل عن دفعة ثابتة مقابل الكهرباء التي تضخها إلى الشبكة. لكن يمكنك بيع الفائض بسعر السوق.',
      ),
      (
        'Klimabonus يُخصم من الفاتورة مباشرة',
        'من 1 يناير 2027 يمكن خصم Klimabonus للألواح الشمسية الجديدة، مع بطارية أو بدونها، من الفاتورة مباشرة. ويجب على الشركة أن تمنحك المبلغ كاملًا كخصم.',
      ),
      (
        'بطارية منزلية: حتى 2,250 يورو من Klimabonus',
        'تحصل على Klimabonus لبطارية منزلية مع ألواحك الشمسية. يجب أن تكون سعتها \u20662 kWh\u2069 على الأقل، ومن \u20669 kWh\u2069 تحصل على الحد الأقصى 2,250 يورو.',
      ),
      (
        'مضخة حرارية: Klimabonus أعلى حتى نهاية يونيو 2027',
        'إذا طلبت مضخة حرارية لمسكن قائم في موعد أقصاه 30 يونيو 2027، يكون Klimabonus أعلى. ويجب حينها إصدار الفاتورة في موعد أقصاه 31 ديسمبر 2028.',
      ),
      (
        'عدادك الذكي يقيس كل ربع ساعة',
        'يسجّل عداد Smarty من Creos استهلاكك للكهرباء كل ربع ساعة. وفيه منفذ لشاشة منفصلة أو لنظام منزل ذكي.',
      ),
      (
        'يوليو: شمس أكثر بست مرات من ديسمبر',
        'بحسب MeteoLux تسطع الشمس في يوليو في المتوسط نحو ست مرات أطول مما في ديسمبر. لذلك تنتج ألواحك في الشتاء أقل بكثير.',
      ),
      (
        'الشمس أكبر مصدر للكهرباء',
        'في 2025 جاء 34% من الكهرباء المنتَجة في لوكسمبورغ من الشمس. وللمرة الأولى تجاوزت الطاقة الشمسية طاقة الرياح.',
      ),
      (
        'نظام أقدم؟ انتقال مجاني إلى الاستهلاك الذاتي',
        'هل يضخ نظامك الأقدم كل الكهرباء إلى الشبكة؟ يمكنك الانتقال إلى استخدامها بنفسك دون تكلفة إضافية. تواصل لذلك مع مشغّل الشبكة.',
      ),
      (
        'المجفف: اختر «جاف للكي»',
        'برنامج «جاف للكي» يستهلك طاقة أقل من «جاف للخزانة». والأفضل: انشر الغسيل في الخارج واعصره جيدًا أولًا.',
      ),
      (
        'دعم سعر الكهرباء في 2027 أيضًا',
        'اتفقت الحكومة على أن تواصل في 2027 دفع 4 سنتات لكل kWh (شاملة الضريبة) من سعر الكهرباء. وهذا للأسر التي تستهلك أقل من \u206625,000 kWh\u2069 في السنة.',
      ),
      (
        'تكاليف الشبكة: انتبه إلى القدرة',
        'منذ 1 يناير 2025 لكل منزل قدرة مرجعية. إذا استخدمت كهرباء أكثر في الوقت نفسه، فإن هذا الجزء الزائد يكلّف أكثر لكل kWh. لدى معظم المنازل الفرق صغير حاليًا. يفيد تشغيل الأجهزة واحدًا بعد الآخر.',
      ),
    ],
    Country.gb => const [
      (
        'طاقتك الشمسية تساوي أكثر من التصدير',
        'كل وحدة (kWh) تستخدمها بنفسك توفّر نحو 33 بنسًا وفق سقف الأسعار للفترة من يناير إلى مارس 2027. معظم تعرفات التصدير تدفع بين 3 و15 بنسًا لكل وحدة.',
      ),
      (
        'تحقق مما تدفعه تعرفة التصدير لديك',
        'يجب على المورّدين الكبار أن يدفعوا لك أكثر من 0 بنس لكل وحدة تصدّرها. بعضهم لا يدفع إلا نحو 3 بنسات؛ والتعرفات المخصصة لعملائهم تدفع غالبًا من 12 إلى 15 بنسًا. لا يلزم أن يكون مورّد التصدير هو مورّد الكهرباء لديك.',
      ),
      (
        'تعرفة تغذية (Feed-in Tariff) قديمة؟ كل وحدة تستخدمها مهمة',
        'مع تعرفة التغذية القديمة ودون عدّاد تصدير، يُحسب تصديرك عادةً على أنه نصف ما تنتجه ألواحك. زيادة الاستهلاك في البيت لا تُنقص هذا المبلغ.',
      ),
      (
        'ألواح المقبس مسموحة منذ 27 أغسطس 2026',
        'في إنجلترا واسكتلندا وويلز يمكنك استخدام طقم مقبس معتمد واحد حتى 800 واط لكل بيت. اشترِ طقمًا كاملًا. ليس مسموحًا في أيرلندا الشمالية بعد.',
      ),
      (
        'لا ضريبة قيمة مضافة على الكهرباء حتى 31 مارس 2027',
        'لا ضريبة قيمة مضافة على كهرباء البيت من 1 أكتوبر 2026 إلى 31 مارس 2027. الألواح الشمسية والبطاريات التي يركّبها فنّي عليها أيضًا 0% ضريبة حتى ذلك الحين.',
      ),
      (
        'أيرلندا الشمالية: الاستهلاك الذاتي يجلب أكثر',
        'تتقاضى Power NI منذ يوليو 2026 نحو 34 بنسًا لكل وحدة شاملة الضريبة. وتدفع مقابل التصدير 11.88 بنس لكل وحدة من 1 أكتوبر 2026 إلى 30 سبتمبر 2027، مرة واحدة في السنة.',
      ),
      (
        'السيارة الكهربائية: قد يبدأ الشاحن لاحقًا',
        'الشواحن المنزلية الجديدة مضبوطة لتتجنب الساعات المزدحمة في أيام العمل. يمكنك تغيير ذلك. وقد تبدأ أيضًا متأخرة حتى نصف ساعة عن الوقت المضبوط. لذا قد يبدأ الشحن بعد الوقت المعروض.',
      ),
      (
        'لا تشغّل المجفف إلا عند وجود أحد في البيت',
        'تنصح خدمة الإطفاء في كورنوال بألا تترك الغسالة أو المجفف يعملان ليلًا أو دون مراقبة. وتنصح فرقة إطفاء لندن بتنظيف فلتر المجفف بعد كل تشغيل.',
      ),
      (
        'مجفف بمضخة حرارية؟ تحقّق من الاستدعاء',
        'تطلب فرقة إطفاء لندن التوقف عن استخدام بعض المجففات بمضخة حرارية من Haier وHoover وCandy وCaple وBaumatic وIberna وLamona وMontpellier. تحقّق من مجففك واطلب تعديله.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: الساعات الرخيصة عادةً في الليل',
        'مع Economy 7 لديك سبع ساعات أرخص كل ليلة، عادةً من 00:00 إلى 07:00. تختلف الساعات بالضبط حسب المورّد والعدّاد. راجع فاتورتك.',
      ),
      (
        'الكهرباء أغلى ما تكون في أول المساء',
        'في سوق الجملة تكون الكهرباء عادةً أغلى في ذروة المساء وأرخص في الليل. تحدّد Ofgem ذروة المساء من 16:00 إلى 19:00.',
      ),
      (
        'مكافأة على استهلاك أقل في أوقات الذروة',
        'مع خدمة Demand Flexibility Service من NESO، التي تدير منظومة الكهرباء، يمكن لمورّدك أن يكافئك إذا استهلكت كهرباء أقل في أوقات الذروة. تحتاج إلى عدّاد ذكي. التخطّي لا يكلّف شيئًا.',
      ),
      (
        'ما مدى نظافة كهربائك؟ انظر قبلها بأيام',
        'تتوقّع NESO لكل منطقة في بريطانيا العظمى مدى نظافة الكهرباء، قبل أكثر من أربعة أيام، على carbonintensity.org.uk. شغّل أجهزتك عندما تكون الكهرباء أنظف.',
      ),
      (
        'التشغيل المؤجَّل: يوم واحد مقدّمًا على الأكثر',
        'بحسب القانون لا يمكن ضبط التشغيل المؤجَّل لغسّالة أو غسّالة مجفّفة أو غسّالة صحون جديدة لأكثر من يوم واحد مقدّمًا. اضبطه إذن في اليوم السابق للساعات المشمسة على الأبكر.',
      ),
      (
        'ألواح المقبس في إنجلترا: ليس على الخشب',
        'من دون تصريح بناء لا يجوز في إنجلترا تثبيت طقم شمسي بالمقبس على جدار أو شرفة أو سياج أو بوابة من الخشب، ولا على كسوة خشبية. اختر مكانًا ليس من الخشب.',
      ),
      (
        'لا ضريبة دخل على الكهرباء الشمسية التي تبيعها',
        'لا تدفع ضريبة دخل على الكهرباء التي تبيعها من ألواح بيتك. الشرط: ألا تنوي إنتاج كهرباء أكثر بكثير مما يستهلكه بيتك.',
      ),
      (
        'شتلاند: مايو أكثر شمسًا من يونيو',
        'في ليرويك في جزر شتلاند تسطع الشمس في مايو نحو 192 ساعة في المتوسط، أكثر من يونيو (148 ساعة). وفي ديسمبر نحو 21 ساعة فقط.',
      ),
      (
        'أيرلندا الشمالية: Economy 7 يتحرّك مع الساعة',
        'لدى Power NI تكون الساعات السبع الرخيصة من 01:00 إلى 08:00 في التوقيت الشتوي ومن 02:00 إلى 09:00 في التوقيت الصيفي. وتتحرّك عند تغيير الساعة.',
      ),
      (
        'أيرلندا الشمالية: مايو أكثر الشهور شمسًا',
        'في أيرلندا الشمالية تسطع الشمس أكثر في مايو وأقل في ديسمبر. وكثيرًا ما يكون في يوليو وأغسطس شمس أقل مما تتوقّع، مع غيوم أكثر ورياح غربية.',
      ),
    ],
    Country.fr => const [
      (
        'طاقتك الشمسية تساوي نحو \u20660.19 €\u2069 لكل kWh',
        'كهرباء الشبكة تكلّف نحو \u20660.20 €\u2069 لكل kWh (tarif Bleu Base منذ 1 أغسطس 2026). الأنظمة الجديدة (من 5 يونيو 2026) لا تحصل إلا على \u20660.011 €\u2069 لكل kWh تُرسله إلى الشبكة.',
      ),
      (
        'لا مكافأة شمسية للأنظمة الجديدة بعد الآن',
        'منذ 5 يونيو 2026 لم تعد الأنظمة الجديدة تحصل على «prime à l’autoconsommation»، وانخفض مقابل التصدير إلى \u20660.011 €\u2069 لكل kWh. العقود الأقدم تحتفظ بسعرها لمدة 20 سنة.',
      ),
      (
        'الساعات الرخيصة تنتقل إلى بعد الظهر',
        'تنقل Enedis جزءًا من «heures creuses» إلى بعد الظهر، حسب الموسم. تحقق من فاتورتك: ربما تغيّرت ساعاتك.',
      ),
      (
        'طقم المقبس الشمسي: أبلغ Enedis أولًا',
        'يجب الإبلاغ عن طقم شمسي جاهز للتوصيل لدى Enedis باتفاقية CACSI المجانية. الكهرباء التي يرسلها إلى الشبكة لا يُدفع مقابلها. لذا شغّل أجهزتك حين ينتج الطقم.',
      ),
      (
        'Tempo: احتفظ بالشمس للأيام الحمراء',
        'مع خيار Tempo تكلّف كهرباء ساعات الذروة في الأيام الحمراء الـ22 أكثر من \u20660.70 €\u2069 لكل kWh. في يوم أحمر شغّل أجهزتك على الطاقة الشمسية، أو انتظر يومًا أزرق.',
      ),
      (
        'لا تشغّل المجفف إلا وأنت في البيت',
        'ينصح رجل إطفاء بعدم تشغيل المجفف وأنت خارج البيت أو نائم. نظّف فلتر الوبر بعد كل استخدام. كل بيت يحتاج إلى كاشف دخان.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'ألواح على السطح؟ إلى البلدية أولًا',
        'لتركيب ألواح شمسية على سطح، تقدّم أولًا «déclaration préalable» إلى mairie. حين يكتمل ملفك، أمام البلدية شهر واحد للرد. إن لم يصل رد في الموعد، فهذا يعني غالبًا الموافقة.',
      ),
      (
        'ضريبة قيمة مضافة 5.5% على الأنظمة الشمسية الصغيرة',
        'الألواح حتى 9 kW على مسكن ضريبتها 5.5% بدل 20%. يجب أن يكون المركّب معتمدًا وأن تُستهلك الكهرباء في المكان. البطارية المنزلية غير مشمولة.',
      ),
      (
        'حتى 3 kWp: لا ضريبة على الكهرباء المبيعة',
        'المال من كهرباء نظام حتى 3 kWp معفى من ضريبة الدخل والاقتطاعات الاجتماعية. ينطبق ذلك على بيع الكل أو الفائض فقط، إن لم يكن النظام لعملك.',
      ),
      (
        'Tempo: لون الغد عند 10:30',
        'تنشر RTE كل يوم عند 10:30 لون Tempo لليوم التالي. هكذا تعرف في الوقت المناسب هل الأفضل تشغيل الغسالة اليوم أم غدًا.',
      ),
      (
        '24 و31 ديسمبر ليسا أحمرين أبدًا',
        'منذ 1 نوفمبر 2026 لم يعد يمكن أن يكون 24 و31 ديسمبر يومَي Tempo أحمرين. لكن يمكن أن يكونا أزرقين أو أبيضين.',
      ),
      (
        'دائمًا 5 ساعات رخيصة على الأقل ليلًا',
        'حتى مع ساعات رخيصة بعد الظهر، تبقى لك ليلًا 5 ساعات رخيصة متتالية على الأقل، بين 23:00 و07:00.',
      ),
      (
        'سخان ماء بمؤقّت؟ اضبطه بنفسك',
        'سخان الماء الموصول بالعداد يتبع الساعات الرخيصة الجديدة وحده. إن كنت تستخدم مؤقّتًا يدويًا، فتذكّر تغييره حين تتغير ساعاتك.',
      ),
      (
        'السعر المنظَّم يتغير في فبراير وأغسطس',
        'يتغير tarif Bleu مرتين في السنة، في فبراير وفي أغسطس. تحقّق حينها هل ما زال نقل الاستهلاك يوفّر بالقدر نفسه.',
      ),
      (
        'عند الظهر تكلّف الكهرباء أحيانًا أقل من لا شيء',
        'في 2025 كان سعر الجملة سالبًا لمدة 513 ساعة، غالبًا عند الظهر من أبريل إلى أغسطس. مع سعر ثابت لا ترى ذلك في فاتورتك.',
      ),
      (
        'الجنوب يحظى بضعف الشمس تقريبًا',
        'تحظى بريست وروان بنحو 1500 ساعة شمس في السنة، ومرسيليا بنحو 2800. كلما سكنت جنوبًا أكثر، أنتجت ألواحك كهرباء أكثر.',
      ),
      (
        'EcoWatt: نشرة الطقس للكهرباء',
        'يبيّن EcoWatt من RTE وADEME مدى ضغط الشبكة. أخضر: لا تنبيه. برتقالي: الشبكة متوترة. أحمر: متوترة جدًا، وستحدث انقطاعات إن لم ينخفض الاستهلاك.',
      ),
      (
        'البطارية المنزلية: نادرًا ما تكون مربحة في فرنسا',
        'بحسب photovoltaique.info، نادرًا ما تسترد بطارية لكهربائك الشمسية كلفتها في فرنسا، لأنها غالية. شغّل أجهزتك بدلًا من ذلك حين تسطع الشمس.',
      ),
    ],
    Country.dk => const [
      (
        'استخدام طاقتك الشمسية ما زال أفضل من بيعها',
        'يُدفع مقابل الفائض بسعر السوق كل ساعة، وغالبًا لا يتجاوز نحو \u206620 øre\u2069 لكل kWh وقت الظهيرة في الربيع. شراء الكهرباء يكلّف أكثر بكثير، لأن تعرفات الشبكة والضريبة تُضاف إليه.',
      ),
      (
        'تجنّب \u206617:00⁠–⁠21:00\u2069 في الشتاء',
        'من 1 أكتوبر إلى 31 مارس تفرض معظم شركات الشبكة أعلى تعرفة لها من 17:00 إلى 21:00. في شتاء 2026\u2060–\u206027 تبلغ لدى Radius نحو \u2066100 øre\u2069 لكل kWh، مقابل نحو \u206611 øre\u2069 ليلًا.',
      ),
      (
        'ضريبة الكهرباء شبه صفرية في 2026 و2027',
        'تبلغ Elafgift نحو \u20661 øre\u2069 لكل kWh من 1 يناير 2026 إلى 31 ديسمبر 2027. كانت قبل ذلك نحو \u206690 øre\u2069. الكهرباء أرخص، لذا فنقل الاستهلاك إلى الشمس يوفّر أقل قليلًا.',
      ),
      (
        'ألواح الشرفة: ليس في مقبس عادي',
        'في الدنمارك لا يجوز توصيل الألواح الشمسية عبر قابس ومقبس عاديين. ألواح الشرفة مسموحة فقط حين يوصلها كهربائي معتمد كنظام عادي.',
      ),
      (
        'المجفف: كاشف دخان وفلتر نظيف',
        'تقول Bolius إن كاشف الدخان الذي يعمل قد ينقذ الأرواح عند الحريق، فاختبره بانتظام. نظّف فلتر الوبر في المجفف بعد كل تشغيل.',
      ),
      (
        'تعرفة الشبكة تتغيّر خلال اليوم',
        'تقول Forbrugerrådet Tænk إن تعرفة الشبكة تتغيّر خلال اليوم، بسعر ثابت أو متغيّر. في الشتاء تكون عادةً الأعلى من 17:00 إلى 21:00. انقل ما تستطيع إلى أرخص الساعات.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'لا تُطفئ المجمّد في الساعات الغالية',
        'تقول وكالة الطاقة الدنماركية: لا تُطفئ المجمّد لتوفير بضع كرونات. يقلّ حفظ الطعام، ثم يستهلك المجمّد كهرباء أكثر ليبرد من جديد.',
      ),
      (
        'برنامج eco الطويل يستهلك أقل',
        'تقول Sparenergi إن برنامج غسالة الصحون القصير يستهلك غالبًا طاقة أكثر من برنامج eco الطويل. اختر eco ودعه يعمل بهدوء ما دامت الشمس مشرقة.',
      ),
      (
        'التشغيل المؤجّل لا يكلّف شيئًا تقريبًا',
        'تقول Sparenergi إن الغسالة التي تنتظر موعد التشغيل لا تستهلك إلا بضعة واط. التشغيل لاحقًا مفيد حتى مع سعر ثابت لكل kWh: نقل الكهرباء أرخص ليلًا.',
      ),
      (
        'أكثر شمس حول كاتيغات وفي بورنهولم',
        'تشرق الشمس في الدنمارك نحو \u20661,669\u2069 ساعة في السنة في المتوسط (\u20661991–2020\u2069). منطقة كاتيغات وبورنهولم تحصلان على أكثر شمس، ووسط يوتلاند على أقلّها.',
      ),
      (
        'في يونيو شمس أكثر بخمس مرات من ديسمبر',
        'عادةً تشرق الشمس نحو 227 ساعة في يونيو ونحو 43 ساعة فقط في ديسمبر (\u2066DMI, 1991–2020\u2069). لذلك تنتج الألواح في الشتاء كهرباء أقل بكثير.',
      ),
      (
        'الألواح تعمل حتى بدون شمس ظاهرة',
        'الدنمارك ليست البلد الأكثر ساعات شمس. ومع ذلك تعمل الطاقة الشمسية هناك جيدًا، كما تقول Energistyrelsen: لا يلزم أن تكون الشمس ظاهرة كي تنتج الألواح الكهرباء.',
      ),
      (
        'أول مزرعة رياح بحرية في العالم',
        'أول مزرعة رياح بحرية في العالم دنماركية: Vindeby قبالة Lolland، منذ 1991. واليوم يأتي أكثر من \u206640%\u2069 من كهرباء الدنمارك من توربينات الرياح.',
      ),
      (
        'نحو \u2066175,000\u2069 منظومة شمسية',
        'في 30 سبتمبر 2026 كان في الدنمارك \u2066175,455\u2069 منظومة شمسية متصلة بالشبكة، بقدرة إجمالية نحو \u20665,468 MW\u2069.',
      ),
      (
        'سيارة من كل أربع كهربائية',
        'في نهاية أكتوبر 2026 كان في الدنمارك \u2066741,200\u2069 سيارة كهربائية: \u206624.9%\u2069 من كل سيارات الركاب. ونحو 9 من كل 10 منها تملكها الأسر.',
      ),
      (
        'شحن السيارة من مقبس: \u20666 A\u2069 على الأكثر',
        'تقول Sikkerhedsstyrelsen إن المقبس الدنماركي العادي لا يتحمّل لوقت طويل إلا \u20666 A\u2069. الأفضل: دائرة شحن بقاطع تسرّب خاص بها يركّبها كهربائي معتمد (Bolius).',
      ),
      (
        'خصم ضريبي لتركيب الألواح أو مضخة حرارية',
        'أجرة العمل لتركيب ألواح شمسية (مع بطارية أيضًا) أو مضخة حرارية تدخل في håndværkerfradrag: حتى \u20669,200 kr.\u2069 للشخص في 2027 (\u20669,000 kr.\u2069 في 2026). المواد لا تُحسب، ولا تدفع نقدًا.',
      ),
      (
        'بيع الكهرباء الشمسية: بلا ضريبة حتى \u20667,000 kr.\u2069',
        'الكهرباء التي تستهلكها بنفسك معفاة من الضريبة. إذا بعت بأكثر من \u20667,000 kr.\u2069 في السنة، يُحسب عادةً \u206660%\u2069 من الجزء الزائد دخلًا (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'استخدام طاقتك الشمسية بنفسك غالبًا ما يجلب أكثر',
        'تحقق مما تحصل عليه مقابل الكهرباء التي تعيدها، وما تدفعه مقابل كهرباء الشبكة. هل الشراء أغلى؟ إذن استخدم كهرباءك حين تشرق الشمس.',
      ),
      (
        'القواعد تختلف من بلد إلى آخر',
        'صافي القياس، ومقابل التصدير، وألواح المقبس، وتعرفات الشبكة تختلف حسب البلد وأحيانًا حسب المنطقة. اسأل شركة الشبكة أو مورّد الطاقة عمّا ينطبق عليك.',
      ),
      (
        'ألواح المقبس: تحقق من القواعد أولًا',
        'في بعض البلدان يمكنك توصيل ألواح صغيرة بمقبس. وفي أخرى لا يوصلها إلا كهربائي.',
      ),
      (
        'المجفف: فقط وأنت في البيت',
        'لا تشغّل المجفف إلا وأنت في البيت ومستيقظ. نظّف فلتر الوبر بعد كل استخدام. تأكد من وجود كاشف دخان يعمل.',
      ),
      (
        'قد تكون التوقعات أقل دقة هنا',
        'هنا تأتي التوقعات من نموذج للطقس، لا من قياسات قريبة. قد تصل سحابة قبل ما يُظهره النموذج أو بعده. انظر إلى السماء بنفسك أيضًا.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'نصف الكرة الجنوبي: الصيف في ديسمبر تقريبًا',
        'هل تسكن جنوب خط الاستواء؟ هناك يأتي الصيف في ديسمبر تقريبًا والشتاء في يونيو تقريبًا. وأكثر الأشهر شمسًا تكون حول رأس السنة.',
      ),
      (
        'في يناير تكون الأرض أقرب إلى الشمس',
        'ومع ذلك يكون الشتاء في الشمال. الفصول تأتي من ميل الأرض، لا من بعدها عن الشمس.',
      ),
      (
        'الظهر الشمسي يتغير خلال السنة',
        'اللحظة التي تكون فيها الشمس في أعلى نقطة اسمها الظهر الشمسي. وهي تتحرك خلال السنة، فلا تقع كل يوم في نفس الساعة.',
      ),
      (
        'الألواح الشمسية تحب البرد',
        'تعمل الخلايا الشمسية عادةً أفضل في درجات الحرارة المنخفضة. لذلك اليوم المشمس والبارد جيد لألواحك.',
      ),
      (
        'الغسيل: معظم الطاقة تسخّن الماء',
        'نحو 90% من طاقة الغسالة يذهب إلى تسخين الماء. الغسيل بماء أبرد يستهلك كهرباء أقل بكثير.',
      ),
      (
        'غسالة الصحون: ممتلئة وبلا شطف مسبق',
        'تستهلك غسالة الصحون تقريبًا نفس الكهرباء والماء وهي نصف ممتلئة أو ممتلئة. الشطف قبلها يزيد الماء والطاقة: يكفي أن تزيل بقايا الطعام.',
      ),
      (
        'مجفف بمضخة حرارية: كهرباء أقل بكثير',
        'يستهلك المجفف بمضخة حرارية طاقة أقل بنحو 70% من المجفف العادي.',
      ),
      (
        'أول خلية شمسية عملية من عام 1954',
        'صنع باحثون في Bell Telephone في الولايات المتحدة عام 1954 أول خلية شمسية مفيدة حقًا. ألواحك مبنية على ذلك.',
      ),
      (
        'في 2025 تفوقت الشمس على الرياح',
        'في 2025 أنتجت الألواح الشمسية لأول مرة في العالم كهرباء أكثر من توربينات الرياح: 2,778 TWh، أي أكثر بنسبة 30% من 2024.',
      ),
      (
        'في كل مكان تقريبًا من 3 إلى 5 kWh يوميًا',
        '93% من الناس يعيشون في بلد تعطي فيه ألواح بقدرة 1 kWp في المتوسط من 3 إلى 5 kWh يوميًا. وفي البلدان المشمسة يتغير الإنتاج غالبًا قليلًا خلال السنة.',
      ),
      (
        'إسبانيا: عطلة نهاية الأسبوع كلها ساعات رخيصة',
        'في التعرفة الإسبانية 2.0TD يكون السبت والأحد والعطل الوطنية ذات التاريخ الثابت ساعات رخيصة طوال اليوم. وفي أيام العمل تكون الكهرباء أغلى من 10:00 إلى 14:00 ومن 18:00 إلى 22:00 (سبتة ومليلية: بعد ساعة).',
      ),
      (
        'أونتاريو: كهرباء رخيصة جدًا ليلًا',
        'في تعرفة Ultra-Low Overnight في أونتاريو (كندا) تكلف الكهرباء 3.7 سنت لكل kWh كل ليلة من 23:00 إلى 07:00. وفي أيام العمل من 16:00 إلى 21:00 تكلف 37.7 سنت. الأسعار بالسنت الكندي، حددتها OEB اعتبارًا من 1 نوفمبر 2026.',
      ),
      (
        'الولايات المتحدة: انتهى الخصم الضريبي للألواح',
        'في الولايات المتحدة لا ينطبق الخصم الضريبي الفيدرالي بنسبة 30% على الألواح الشمسية أو البطاريات المنزلية التي بدأ تشغيلها بعد 31 ديسمبر 2025.',
      ),
      (
        'كسوف كلي للشمس في 2 أغسطس 2027',
        'في 2 أغسطس 2027 تختفي الشمس تمامًا حتى 6 دقائق و23 ثانية، ومن ذلك في المغرب وإسبانيا ومصر والسعودية. عندها تنتج ألواحك كهرباء أقل بكثير لبعض الوقت.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'الإشعار لا يصل؟';
  @override
  String get hulpIntro =>
      'يقيّد Android التطبيقات التي لم تفتحها منذ فترة. '
      'هكذا تستمر إشعاراتك في الوصول:';
  @override
  String get hulpAlleTelefoons => 'كل الهواتف';
  @override
  List<String> get hulpAlleStappen => const [
    'افتح SunMoment من حين لآخر — هذا يُبقي التطبيق «نشطًا» لدى Android.',
    'الإعدادات ← التطبيقات ← SunMoment ← البطارية ← اختر «الاستخدام غير المحدّد بقيود»، أو أوقف «إيقاف نشاط التطبيق مؤقتًا عند عدم استخدامه».',
    'تحقق من أن الإشعارات مفعّلة: الإعدادات ← التطبيقات ← SunMoment ← الإشعارات.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'الإعدادات ← البطارية ← حدود استخدام الخلفية ← أزل SunMoment من «التطبيقات الخاملة» و«التطبيقات الخاملة بعمق».',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'الإعدادات ← التطبيقات ← SunMoment ← موفّر البطارية ← «بلا قيود».',
    'فعّل «التشغيل التلقائي» لـ SunMoment.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'الإعدادات ← البطارية ← متقدم ← أوقف التحسين لـ SunMoment.',
    'فعّل «التشغيل التلقائي» لـ SunMoment.',
  ];
  @override
  String get hulpSlot =>
      'ألا يزال الإشعار لا يصل؟ فافتح التطبيق بنفسك، وسترى فيه دائمًا أحدث خطة.';
  @override
  String get grpPlaats => 'المكان';
  @override
  String get grpDak => "الألواح والبطارية";
  @override
  String get grpApparaten => 'الأجهزة';
  @override
  String get grpHulp => 'المساعدة والمعلومات';
  @override
  String get gekochtKort => 'تم الشراء';
  @override
  String get gratisHierKort => 'مجاني على هذا الهاتف';
  @override
  String get gratisHier =>
      'لا يستطيع Google Play بيع هذا التطبيق على هاتفك، لذا فكل شيء مجاني هنا.';
  @override
  String get geenApparatenKort => 'لا أجهزة بعد';
  @override
  String dakKort(int n, String richting) => '${panelenAantal(n)}، $richting';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'متوقفة'
          : [
              if (ochtend != null) 'الصباح $ochtend',
              if (avond != null) 'المساء $avond',
            ].join(' · ');
  @override
  String get nuLabel => 'الآن';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'مشمس',
        DayVerdict.wisselend => 'مشمس جزئيًا',
        DayVerdict.weinigZon => 'شمس قليلة',
      };
  @override
  String get programmaDuurVraag =>
      'كم يستغرق البرنامج الذي تختاره عادةً؟ (يظهر على الشاشة)';
  @override
  String get programmaDuurEco =>
      'غالبًا ما يستغرق برنامج eco من 3 إلى 4\u00A0ساعات.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      'لم يبقَ وقت مشمس ${isToday ? 'اليوم' : 'غدًا'} لـ: $names.';
  @override
  String get timerStapVraag => "ما مقدار كل خطوة في مؤقتك؟";
  @override
  String timerStapHint(String uur) =>
      "أنصاف ساعات أولًا ثم ساعات كاملة؟ اختر إذن «$uur».";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "فوق $grens يتقدم مؤقت هذا الجهاز بساعات كاملة. اختر للخطوات «$uur».";
  @override
  String timerMerkStapVan(String uren) =>
      "يُضبط مؤقت هذا الجهاز بخطوات من $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "يختلف الحد الأقصى حسب الطراز.";
  @override
  String get timerLetOpKop =>
      "هل يفعل الجهاز شيئًا آخر؟";
  @override
  String get timerLetOpStart =>
      "لا يبدأ العد التنازلي؟ تأكد من أن الباب مغلق جيدًا وأنك ضغطت على زر البدء.";
  @override
  String get timerLetOpMeteen =>
      "يبدأ فورًا؟ إذن الوقت الذي اخترته أقصر من البرنامج. اختر وقتًا أطول.";
  @override
  String get timerLetOpUit =>
      "هل أطفأته أو انقطعت الكهرباء؟ غالبًا ما يضيع ضبط المؤقت. اضبطه من جديد.";
  @override
  String get timerLetOpSlot =>
      "الأزرار لا تستجيب؟ قد يكون قفل الأطفال مفعّلًا. غالبًا يُلغى بالضغط المطوّل بضع ثوانٍ على زر القفل.";
  @override
  String get timerLetOpWasmiddel =>
      "هل سينتظر الغسيل طويلًا؟ المسحوق أفضل من المنظف السائل.";
  @override
  String get accuVeilig =>
      "اشحن بطارية الدراجة أو السكوتر فقط وأنت في المنزل ومستيقظ. افصلها عن الكهرباء عندما تمتلئ.";
  @override
  String get voorbeeldAirco =>
      "مكيف متنقل";
  @override
  String get voorbeeldBroodbakmachine =>
      "آلة خبز";
  @override
  String get voorbeeldStep =>
      "سكوتر كهربائي";
  @override
  String get voorbeeldScooter =>
      "دراجة نارية كهربائية";
  @override
  String get voorbeeldSlowcooker =>
      "قدر طهي بطيء";
  @override
  String get voorbeeldWasDroog =>
      "غسالة ومجفف معًا";
  @override
  String get timerMerkStopUit =>
      "تريد الإلغاء؟ أطفئ الجهاز.";
  @override
  String get timerMerkStopNul =>
      "تريد الإلغاء؟ اضغط زر المؤقت حتى لا يظهر أي وقت.";
  @override
  String get timerMerkStopPauze =>
      "تريد الإلغاء؟ اضغط أولًا بدء/إيقاف مؤقت، ثم اجعل الوقت صفرًا.";
  @override
  String get timerMerkStopStart =>
      "تريد الإلغاء؟ اضغط زر البدء بضع ثوانٍ.";
  @override
  String get timerMerkStopTimer =>
      "تريد الإلغاء؟ اضغط زر المؤقت بضع ثوانٍ.";
  @override
  String get timerMerkStopProgramma =>
      "تريد الإلغاء؟ اختر برنامجًا آخر.";
  @override
  String get timerMerkStopMeteen =>
      "إذا ضغطت زر المؤقت مرة أخرى بعد ذلك، يبدأ البرنامج فورًا.";
  @override
  String get timerMerkStroomWeg =>
      "انقطعت الكهرباء أو نُزع القابس؟ ضاع ضبط المؤقت. اضبطه من جديد.";
  @override
  String get timerMerkStroomKlok =>
      "انقطعت الكهرباء؟ اضبط الساعة والمؤقت من جديد.";
  @override
  String get timerMerkStroomBlijft =>
      "تستمر الساعة في العمل عند انقطاع الكهرباء.";
  @override
  String get timerMerkGeenSchakelaar =>
      "لا تضع مفتاحًا زمنيًا أو أي مفتاح آخر بين المقبس وهذا الجهاز. دليل الاستخدام يمنع ذلك.";
  @override
  String get timerMerkTeKort =>
      "هل الوقت أقصر من البرنامج؟ عندها يبدأ فورًا.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: لا يناسب ساعات الشمس لأن خطوة المؤقت $stap. يمكنك تشغيل الجهاز بنفسك الساعة $tijd.";
  @override
  String get timerMerkVensterStart =>
      "تختار على الساعة وقت بدء فقط. خذه من التطبيق.";
  @override
  String get timerMerkVensterUren =>
      "تختار على الساعة وقت بدء ثم عدد الساعات. احسب الساعات من البدء إلى الانتهاء في التطبيق.";
  @override
  String get timerMerkStopKnop =>
      "تريد الإلغاء؟ اضغط زر المؤقت مرة أخرى.";
  @override
  String get timerMerkSlotOpen =>
      "هل الشاحن مقفل؟ إذن لا يبدأ الشحن. افتح القفل أولًا.";
  @override
  String get timerMerkLaadklep =>
      "صِل الكابل وأقفل السيارة. ثم اضغط الزر داخل غطاء الشحن خلال دقيقة. عندها فقط تنتظر السيارة.";
  @override
  String get timerMerkVenster =>
      "تختار على الساعة وقت بدء ووقت انتهاء. خذهما من التطبيق.";
  @override
  String get timerLetOpSchakelklok =>
      "لا توصل الغسالة أو المجفف أو غسالة الصحون بمفتاح زمني أو مقبس ذكي. كثير من الشركات المصنّعة تمنع ذلك. استخدم مؤقت الجهاز نفسه.";
  @override
  String timerMerkFout(String modellen) =>
      "هل لديك $modellen، المصنوع من أغسطس إلى نوفمبر 2024؟ قد يبدأ فورًا بسبب عيب. الشركة المصنّعة تصلحه مجانًا.";
  @override
  String get timerMerkStap10 =>
      "يُضبط هذا الجهاز بخطوات من عشر دقائق.";
  @override
  String get timerMerkEenSchema =>
      "هل لشاحن السيارة جدول أيضًا؟ شغّل واحدًا منهما فقط، وإلا فقد لا تُشحن السيارة.";
  @override
  String get apparaatRijstkoker =>
      "طباخة أرز";
  @override
  String get apparaatAirco =>
      "مكيف";
  @override
  String get timerMerkAlle =>
      "الكل";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0س';
    return h == 0 ? '½\u00A0س' : '${_ltr('$h½')}\u00A0س';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? 'الفترة التجريبية: يتبقى ${_ayyam(days)}'
      : 'فترتك التجريبية على وشك الانتهاء';
  @override
  String get ongedaanMaken => 'تراجع';
  @override
  String get apparatenKiezen => 'اختر الأجهزة';
  @override
  String get kiesMinstensEen => 'اختر جهازًا واحدًا على الأقل.';
  @override
  String get apparaatWeg => 'تمت إزالة الجهاز.';
  @override
  String get naamNodig => 'أدخل اسمًا أولًا';
  @override
  String get prijzenWissen => 'مسح الأسعار';
  @override
  String get ogBatterijPerDag => 'البطارية يومًا بيوم';
  @override
  String get nachtMagWel => 'الليل مناسب';
  @override
  String get faqNietGevonden => 'لم يُعثر على أي سؤال.';
  @override
  String get faqZoeken => 'ابحث في الأسئلة';
  @override
  String get accuInvullen => 'أدخِل البطارية المنزلية';
  @override
  String get feedbackEerstBericht => 'اكتب رسالتك أولًا';
  @override
  String get widgetHandmatig =>
      'لا يعمل؟ اضغط مطولًا على شاشتك الرئيسية واختر الأدوات ← SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'ليس قبل $tijd: الإشعار المسائي يخص الغد.';
  @override
  String get huisNietBijgewerkt => 'لم يُحدَّث بعد. حاول مرة أخرى لاحقًا.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'لا يوجد اتصال بالإنترنت. ستُحدَّث بيانات أهل البيت بمجرد عودة الاتصال.';
  @override
  String get aiSyncHalf =>
      'وصل ما فعله باقي أهل البيت. أما ما فعله هذا الهاتف فسيُرسل في المرة القادمة.';
  @override
  String get aiWachttijdVoorbij =>
      'انتهت مدة الانتظار. حاول مرة أخرى الآن.';
  @override
  String get aiNieuweCodeLater =>
      'ستعرف الهواتف الأخرى بذلك بمجرد عودة الاتصال.';
  @override
  String get huisNuBijwerken => 'تحديث الآن';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'نسخة احتياطية تلقائية';
  @override
  String get backupUitleg =>
      'يضع التطبيق بنفسه نسخة من بياناتك في مجلد تختاره، مثل المستندات أو بطاقة SD. يحدث ذلك عندما تفتح التطبيق: مرة في الأسبوع، وبعد أي تغيير مرة واحدة في اليوم على الأكثر. تبقى أحدث نسختين. قبل أن تفتح ملفًا، يضع التطبيق هناك نسخة أيضًا. تبقى حتى تحذفها بنفسك. لا تحتاج إلى حساب، ولا يرسل التطبيق إلينا شيئًا. هل المجلد على هذا الهاتف فقط؟ إذن تضيع النسخة إن ضاع هاتفك أو تعطّل. لذلك اختر بطاقة SD إن أمكن، أو انقل الملفات من حين لآخر إلى مكان آخر.';
  @override
  String backupMap(String map) => 'المجلد: $map';
  @override
  String backupLaatste(String datum) => 'آخر نسخة احتياطية: $datum';
  @override
  String get backupNogGeen =>
      'لا توجد نسخة احتياطية بعد.';
  @override
  String get backupNu =>
      'إنشاء نسخة احتياطية الآن';
  @override
  String get backupAndereMap =>
      'اختيار مجلد آخر';
  @override
  String get backupGeenToegang =>
      'لم يعد التطبيق يصل إلى المجلد. اختر المجلد من جديد.';
  @override
  String get backupMislukt =>
      'لم تنجح آخر نسخة احتياطية. سيحاول التطبيق مرة أخرى لاحقًا.';
  @override
  String get backupNietNodig =>
      "لم تُنشأ نسخة احتياطية جديدة الآن. آخر نسخة احتياطية ما زالت في مجلدك.";
  @override
  String get backupNuNiet =>
      "لم تُنشأ نسخة احتياطية الآن. يمكن المحاولة مرة أخرى لاحقًا.";
  @override
  String get backupTerugzetten =>
      'للاستعادة، اضغط على «$verhuisOpenen» واختر أحدث ملف في ذلك المجلد.';
  @override
  String get backupIphone =>
      'على iPhone أو iPad، بياناتك موجودة في النسخة الاحتياطية للجهاز نفسه (iCloud أو حاسوبك)، إذا كانت مفعّلة.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "سيكون أحد في البيت اليوم"
      : "سيكون أحد في البيت غدًا";
  @override
  String nogEenWas(String van, String tot) =>
      "هل لديك غسلة أخرى؟ شغّلها بين $van و$tot فتعمل هي أيضًا في معظمها على الشمس.";
  @override
  String nogTeKomen(String kwh) => "المتبقي اليوم: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "جيد أيضًا: التشغيل الساعة $tijd";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'ترجمة أفضل؟ أخبرنا';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "الكيلوواط ساعة الذي تستخدمه بنفسك يساوي نحو $bedrag أكثر من الكيلوواط ساعة الذي تصدّره.";
  @override
  String get regelWaardeSchatting =>
      "هذا تقدير حذر. حسبناه بأنفسنا اعتمادًا على المصدر أدناه.";
  @override
  String regelTotEnMet(String datum) =>
      "تسري حتى $datum ضمنًا";
  @override
  String get regelAlleenOnderzoek =>
      "لم نجد مصدرًا رسميًا. هذا من بحثنا الخاص.";
  @override
  String get regelSalderenUitleg =>
      "يمكنك أن تخصم الكهرباء التي تصدّرها إلى الشبكة من الكهرباء التي تأخذها من الشبكة.";
  @override
  String get regelIedereenSaldeert =>
      "هنا كل من لديه ألواح شمسية يستفيد من صافي القياس.";
  @override
  String get regelPiekKwartier =>
      "جزء من رسوم الشبكة يعتمد على ربع الساعة الذي كان فيه استهلاكك الأعلى خلال الشهر. تشغيل أجهزة كبيرة كثيرة معًا يرفعه.";
  @override
  String get regelPiekVermogen =>
      "هل تستهلك في الوقت نفسه كهرباء أكثر من قدرتك المرجعية؟ عندها يكلّف الجزء الزائد أكثر لكل كيلوواط ساعة. لمعظم المنازل لا يُحدث هذا فرقًا كبيرًا حاليًا.";
  @override
  String regelStekkerTot(int watts) =>
      "يمكن لألواح المقبس أن تعطي معًا $watts واط على الأكثر.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "فقط لمن لا يزال لديه النظام القديم: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "لا مزيد من صافي القياس";
  @override
  String get regelFeitSalderen =>
      "لم يعد صافي القياس موجودًا. تدفع ضريبة الطاقة وضريبة القيمة المضافة على كل الكهرباء التي تأخذها من الشبكة. الكهرباء التي تعطيها للشبكة لم تعد تُخصم منها.";
  @override
  String get regelFeitMinimumTitel =>
      "حد أدنى لمقابل التصدير";
  @override
  String get regelFeitMinimum =>
      "هل لديك مورّد واحد للشراء والتصدير، واتصال منزلي عادي؟ عندها تحصل مقابل الكهرباء التي تصدّرها على نصف سعر الكهرباء المتفق عليه على الأقل، دون ضريبة الطاقة وضريبة القيمة المضافة. تسري هذه القاعدة في 2027 و2028 و2029.";
  @override
  String get regelFeitKostenTitel =>
      "رسوم التصدير";
  @override
  String get regelFeitKosten =>
      "هل يطلب مورّدك رسوم تصدير مقابل الكهرباء التي تصدّرها إلى الشبكة؟ من عام 2027 تظهر هذه الرسوم في فاتورتك لكل كيلوواط ساعة. يوضح عقدك كيف يحسبها المورّد.";
  @override
  String get regelFeitBatterijTitel =>
      "ضريبة الطاقة مرتين مع بطارية منزلية";
  @override
  String get regelFeitBatterij =>
      "هل لديك بطارية منزلية؟ من عام 2027 يمكن لمورّدك أن يجنّبك دفع ضريبة الطاقة مرتين على الكهرباء التي تخزّنها ثم تعيدها إلى الشبكة. المورّد غير ملزم بذلك. اسأل مورّدك.";
  @override
  String get regelFeitTijdTitel =>
      "خطة بأسعار حسب الساعة";
  @override
  String get regelFeitTijd =>
      "يجب على كبار الموردين أن يعرضوا عليك خطة يتغير سعرها حسب وقت اليوم إذا كان لديك عداد ذكي. اطلبها من مورّدك.";
  @override
  String get regelFeitOverschotTitel =>
      "تسوية الفائض كل شهر";
  @override
  String get regelFeitOverschot =>
      "في التعويض المبسّط تُسوّى الكهرباء التي تضخّها في الشبكة كل شهر، ولا تساوي أبدًا أكثر من الكهرباء التي تأخذها من الشبكة في ذلك الشهر. وما يتبقى يضيع.";
  @override
  String get regelFeitNegatiefTitel =>
      "لا دفع عند الأسعار السالبة";
  @override
  String get regelFeitNegatief =>
      "قد لا تحصل الألواح الشمسية الأحدث على أي دفع مقابل الكهرباء المُصدّرة إلى الشبكة ما دام سعر سوق الكهرباء سالبًا. استخدم كهرباءك الشمسية في تلك الأوقات، مثلًا لتشغيل الغسالة.";
  @override
  String get regelFeitExportgrensTitel =>
      "60% كحد أقصى إلى الشبكة";
  @override
  String get regelFeitExportgrens =>
      "إلى أن يُركَّب عداد ذكي، قد تُقيَّد الألواح التي بدأت العمل قبل 2027 ولها تعرفة تغذية بأن تضخ 60% فقط من قدرتها في الشبكة. ما يزيد على ذلك يضيع: استخدمه بنفسك في الظهيرة المشمسة، مثلًا للسيارة أو سخان الماء أو البطارية المنزلية.";
  @override
  String get regelFeitExportHelftTitel =>
      "الألواح من 2027: ضخ 50% على الأكثر";
  @override
  String get regelFeitExportHelft =>
      "الألواح التي تبدأ العمل في 2027 أو بعده قد تُقيَّد بأن تضخ 50% فقط من قدرتها في الشبكة إلى أن يُركَّب عداد ذكي مع وحدة تحكم. من \u206620\u00A0kWp\u2069 قد يبقى الحد بعد ذلك أيضًا. حتى \u20662\u00A0kWp\u2069 لا ينطبق هذا الحد. استخدم الباقي بنفسك في الظهيرة المشمسة.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "رسوم الشبكة حسب الوقت";
  @override
  String get regelFeitNettariefTijd =>
      "مع مضخة حرارية أو شاحن أو بطارية منزلية يحق لشركة الشبكة التحكم فيها (§ 14a) وعداد ذكي، يمكنك اختيار رسوم شبكة تتغير حسب وقت اليوم. تحدد شركة الشبكة الساعات كل سنة.";
  @override
  String get regelFeitExportVastTitel =>
      "أكثر قليلًا مقابل التغذية لمدة تسع سنوات";
  @override
  String get regelFeitExportVast =>
      "عملاء PG&E وSCE الذين يقدّمون طلب توصيل ألواح جديدة قبل نهاية 2027 يحصلون لمدة تسع سنوات على رصيد أعلى قليلًا مقابل الكهرباء التي يضخونها في الشبكة.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "مشكلة مع شركة الكهرباء؟";
  @override
  String regelFeitHulp(String naam) =>
      "قدّم شكوى إلى الشركة أولًا. لم تجد حلًا؟ $naam تساعدك مجانًا.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "دعم البطارية المنزلية يتناقص";
  @override
  String get regelFeitAccusubsidie =>
      "ينخفض دعم الحكومة للبطارية المنزلية على مراحل. المهم هو يوم تركيب البطارية، لا يوم طلبها.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "لا ضريبة على الكهرباء التي تبيعها";
  @override
  String get regelFeitBelastingvrij =>
      "لا تدفع ضريبة دخل على ما تحصل عليه مقابل الكهرباء التي ترسلها من بيتك إلى الشبكة، حتى حد سنوي.";
  @override
  String get regelFeitKortingWegTitel =>
      "لم يعد هناك خصم ضريبي على الكهرباء المرسلة";
  @override
  String get regelFeitKortingWeg =>
      "لم يعد هناك خصم ضريبي على الكهرباء التي ترسلها إلى الشبكة منذ 2026. لذلك صار استخدام كهربائك الشمسية بنفسك أكثر فائدة من قبل.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "السعر الثابت ينتهي بعد 10 سنوات";
  @override
  String get regelFeitTienJaarPrijs =>
      "تحصل على سعر ثابت لكهربائك الشمسية لمدة 10 سنوات. بعد ذلك اختر مشتريًا جديدًا أو استخدم المزيد بنفسك. بدون عقد جديد لن تحصل على شيء.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "النظام القديم يستمر 10 سنوات";
  @override
  String get regelFeitTienJaarOud =>
      "هل ما زلت على النظام القديم الذي تُخصم فيه الكهرباء المرسلة من استهلاكك؟ ينتهي بعد 10 سنوات من بدء تشغيل ألواحك. ابحث عن هذا التاريخ. بعده من الأفضل أن تستخدم الكهرباء الشمسية بنفسك.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "دعم للألواح الشمسية في البيت";
  @override
  String get regelFeitSubsidiePanelen =>
      "يمكنك الحصول على دعم حكومي لتركيب ألواح شمسية على بيتك. قدّم الطلب على الموقع الرسمي PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "لا ضريبة قيمة مضافة الآن على الألواح والبطاريات";
  @override
  String get regelFeitGeenBtw =>
      "هل ستركّب ألواحًا شمسية أو بطارية منزلية؟ لا تدفع الآن ضريبة القيمة المضافة. بعد ذلك ستكون 5%. إذا اشتريتها بدون تركيب فستدفع الضريبة.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "مبلغ إضافي عند إرسال الكهرباء في أوقات الذروة";
  @override
  String get regelFeitPiekVergoeding =>
      "على شركات الشبكة أن تدفع مقابل الكهرباء التي ترسلها البيوت في أوقات الذروة. اسأل شركة الكهرباء عن هذه الساعات وعما ستحصل عليه.";
  @override
  String get regelFeitUurprijsTitel =>
      "اختيار أسعار بالساعة";
  @override
  String get regelFeitUurprijs =>
      "هل ما زلت تحصل على سعر شهري للكهرباء المرسلة؟ يمكنك أن تطلب من شركة الكهرباء أسعارًا بالساعة. عندها يمكن أن يُدفع لك جزء أكبر من الرصيد المتبقي. لا يمكنك العودة إلى السعر الشهري.";
  @override
  String get regelFeitAftrekTitel =>
      "خصم ضريبي على ألواح 2026";
  @override
  String get regelFeitAftrek =>
      "هل ركّبت ألواحًا شمسية في بيتك ودفعت ثمنها في 2026؟ يمكنك خصم جزء من ضريبة الدخل. أضفه إلى إقرارك عن 2026 واحتفظ بالفواتير.";
  @override
  String get regelFeitDelenTitel =>
      "مشاركة الكهرباء الشمسية";
  @override
  String get regelFeitDelen =>
      "يمكنك مشاركة الكهرباء الشمسية التي لا تستخدمها عبر الشبكة مع عناوين أخرى، مثل الأهل أو الجيران. يجب التسجيل أولًا. تجد القواعد في المصدر.";
  @override
  String get regelFeitVerlooptTitel =>
      "رصيدك له مدة";
  @override
  String regelFeitVerloopt(int maanden) =>
      "رصيد الكهرباء المرسلة صالح لمدة $maanden شهرًا. بعد ذلك لا يُخصم من فاتورتك. استخدمه في الوقت المناسب.";
  @override
  String get regelFeitAnderHuisTitel =>
      "استخدم الرصيد لبيت آخر";
  @override
  String get regelFeitAnderHuis =>
      "هل بقي لديك رصيد من الكهرباء المرسلة؟ يمكنك استخدامه أيضًا لبيت آخر باسمك لدى شركة الشبكة أو شركة الكهرباء نفسها. اسأل عن ذلك.";
  @override
  String get regelFeitPerMaandTitel =>
      "الحساب شهرًا بشهر";
  @override
  String get regelFeitPerMaand =>
      "تُخصم الكهرباء المرسلة فقط من الكهرباء التي تأخذها من الشبكة في الشهر نفسه. لذلك استخدم أكبر قدر ممكن بنفسك في الأشهر المشمسة.";
  @override
  String get regelFeitAanmeldenTitel =>
      "سجّل ألواحك الشمسية";
  @override
  String get regelFeitAanmelden =>
      "يجب تسجيل الألواح الشمسية الموصولة بالشبكة لدى Eskom أو لدى بلديتك. هل تأتيك الكهرباء مباشرة من Eskom؟ التسجيل مجاني حاليًا للأنظمة حتى 50 kVA.";
  @override
  String get regelFeitContractTitel =>
      "تريد مالًا مقابل كهربائك؟ وقّع عقدًا";
  @override
  String get regelFeitContract =>
      "تحصل على مال مقابل الكهرباء المرسلة فقط إذا كان لديك عقد مع مشترٍ. بدون عقد تذهب كهرباؤك إلى الشبكة مجانًا.";
  @override
  String get regelFeitHelftTitel =>
      "بع حتى النصف";
  @override
  String get regelFeitHelft =>
      "يمكنك عادةً بيع ما يصل إلى نصف كهرباء سطحك للشبكة. ولا تحتاج الأسرة إلى تسجيل شركة لذلك.";
  @override
  String get regelFeitKortingOverTitel =>
      "هل بقي خصم ضريبي من سنوات سابقة؟";
  @override
  String get regelFeitKortingOver =>
      "لم يعد هناك خصم ضريبي اتحادي على الألواح الشمسية المركّبة بعد 2025. هل بقي جزء من خصم سابق؟ يمكنك نقله إلى إقرارك التالي.";
  @override
  String get regelFeitOudeDatumTitel =>
      "النظام القديم ينتهي في يوم محدد";
  @override
  String get regelFeitOudeDatum =>
      "هل ما زلت على النظام القديم الذي تُخصم فيه الكهرباء المرسلة من استهلاكك؟ ينتهي للجميع في التاريخ المذكور هنا. بعده من الأفضل أن تستخدم الكهرباء الشمسية بنفسك.";
  @override
  String get regelFeitMeldNaTitel =>
      "ألواح شمسية جديدة؟ سجّلها";
  @override
  String regelFeitMeldNa(String naam) =>
      "سجّل الألواح الشمسية الجديدة: $naam. إذا فعلت ذلك خلال أربعة أسابيع من بدء التشغيل فأنت ضمن المهلة.";
  @override
  String get regelNetbeheerderDno =>
      "لدى شركة الشبكة في منطقتك (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "التسجيل أولًا ثم التشغيل";
  @override
  String regelFeitMeldVoor(String naam) =>
      "سجّل الألواح الشمسية قبل أن تبدأ بإنتاج الكهرباء: $naam. غالبًا ما تتولى شركة التركيب ذلك. اسأل عنه.";
  @override
  String get regelFeitNulBtwTitel =>
      "لا ضريبة قيمة مضافة على ألواح البيت";
  @override
  String get regelFeitNulBtw =>
      "هل ستركّب ألواحًا شمسية على بيتك؟ لا تدفع ضريبة القيمة المضافة على الألواح والتركيب.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "نظام صغير؟ لا ضريبة دخل";
  @override
  String get regelFeitKleinBelastingvrij =>
      "هل تبيع كهرباء الألواح الشمسية على بيتك؟ مع نظام صغير لا تدفع ضريبة دخل على ذلك. تجد في المصدر حتى أي حجم ينطبق هذا.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "المقابل يستمر 20 سنة";
  @override
  String get regelFeitTwintigJaar =>
      "المقابل القانوني للكهرباء التي ترسلها إلى الشبكة يستمر 20 سنة. ابحث متى ينتهي عندك. هكذا تختار شيئًا جديدًا في الوقت المناسب.";
  @override
  String get regelFeitUurMarktTitel =>
      "المقابل يتبع سعر اللحظة";
  @override
  String get regelFeitUurMarkt =>
      "ليس لديك اتفاق آخر مع شركة الشبكة؟ إذن يتبع مقابل الكهرباء التي ترسلها سعر السوق في تلك اللحظة. قد يكون منخفضًا في الساعات المشمسة. وتحتفظ الأنظمة الصغيرة بحد أدنى للمقابل.";
  @override
  String get regelFeitOpAfstandTitel =>
      "خفض الألواح عن بُعد عند الطوارئ";
  @override
  String get regelFeitOpAfstand =>
      "يجب أن يكون خفض الألواح الشمسية الجديدة أو إيقافها ممكنًا عن بُعد. يحدث ذلك فقط عند طوارئ في الشبكة، كحل أخير. أحيانًا ينطبق ذلك بدءًا من حجم معيّن فقط.";
  @override
  String get regelFeitStopcontactTitel =>
      "كهرباء شمسية عند انقطاع التيار";
  @override
  String get regelFeitStopcontact =>
      "انقطعت الكهرباء؟ في كثير من الأنظمة الشمسية وضع طوارئ له مقبس خاص. ابحث من الآن عن مكان هذا المقبس وكيفية تشغيل وضع الطوارئ.";
  @override
  String get regelFeitSteunTitel =>
      "دعم لألواح شمسية في البيت";
  @override
  String regelFeitSteun(String naam) =>
      "يوجد دعم لتركيب ألواح شمسية على بيتك: $naam. تحقق في المصدر هل يمكنك الحصول عليه. افعل ذلك قبل أن تطلب أي شيء.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'عرض بسيط';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'يعرض فقط ما عليك فعله الآن، بخط كبير.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'تباين أعلى';
  @override
  String get meerContrastUitleg =>
      'نص أغمق وحواف أوضح، حتى لو لم يطلب هاتفك ذلك.';
  @override
  String get planAlleTijden =>
      'كل الأوقات والتأشير';
  @override
  String planVoorproef(int n) =>
      _plural(n, zero: '$n أجهزة · أوقات البدء وأزرار التشغيل والسبب', one: 'وقت البدء وزر التشغيل والسبب', two: 'جهازان · أوقات البدء وأزرار التشغيل والسبب', few: '$n أجهزة · أوقات البدء وأزرار التشغيل والسبب', many: '$n جهازًا · أوقات البدء وأزرار التشغيل والسبب', other: '$n جهاز · أوقات البدء وأزرار التشغيل والسبب');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)}، ${d.day} ${maandNaam(d.month)}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'لا يعرف التطبيق بعد كيف تدفع ثمن الكهرباء. لذلك لا يقترح وقتًا بعد. انظر إلى فاتورتك: إذا كان فيها سعران مختلفان لكل kWh، فلديك ساعات أرخص.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'هل هذا صحيح؟ على البطارية يُكتب غالبًا Ah. ${_ltr('$ah\u00A0Ah')} عند ${_ltr('$volt\u00A0V')} تساوي ${_ltr('$kwh\u00A0kWh')}.';
  @override
  String get hintNachtGb =>
      'تنصح خدمة الإطفاء في كورنوال بعدم ترك الغسالة أو المجفف يعملان ليلًا. تفضّل ألّا يكون ليلًا؟';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'السيارة: اشحن من $from إلى $to بتيار ${_ltr('$amps\u00A0A')} لكل طور. الشحن البطيء يُبقي أعلى ذروة لك في الشهر منخفضة.';
  @override
  String get ampMinVraag =>
      "ما أقل تيار شحن لسيارتك؟";
  @override
  String get autoTraagVerlies =>
      'الشحن البطيء يفقد قليلًا من الكهرباء أكثر في شاحن السيارة.';
  @override
  String get frTempoNoot =>
      'Tempo: لا يعرف التطبيق لون اليوم بعد. يحسب كل يوم كأنه يوم أزرق. في الأيام الحمراء تكون ساعاتك الغالية أغلى بكثير.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'اختر إجابة أولًا.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'الألواح: $dak، $wp لكل لوح'
      '${hoek == null ? '' : '، الميل ${_ltr('$hoek°')}'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} تغيّرت الأوقات.'
      '${clockChanged ? ' تغيّر التوقيت بمقدار ساعة.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'الأماكن التي وُجدت: $n';
  @override
  String plaatsGekozen(String naam) => 'تم الاختيار: $naam';
  @override
  String get verhuisdZelfdePlaats => 'انتقلت داخل المكان نفسه؟';
  @override
  String get helpGetallenFout =>
      'لا يستطيع التطبيق قراءة الأرقام الآن. حاول مرة أخرى. لم ينجح ذلك؟ أرسل لنا رسالة عادية.';
  @override
  String get checkGetallenFout => 'لا يستطيع التطبيق قراءة الأرقام الآن. حاول مرة أخرى.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "الأوقات بتوقيت $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "لأسعار الكهرباء والساعات الرخيصة في منطقتك، وللطقس. بلا عنوان وبلا GPS: مدينة قريبة تكفي.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'أيام مشمسة: كل يوم من $van إلى $tot. سنخبرك إذا تغيّر ذلك.';
  @override
  String get nieuweTelefoonBackup =>
      'النسخ الاحتياطي التلقائي متوقف على هذا الهاتف.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "كل شيء متاح لمدة ${_ayyam(dagen, gen: true)}. بعدها تبقى أكثر لحظات اليوم شمسًا مجانية؛ ولبقية الميزات تدفع مرة واحدة إن أردت.";
  @override
  String get welkomAuto =>
      "وينطبق ذلك أيضًا على سيارتك الكهربائية.";
  @override
  String get boilerKlokSeizoenDal =>
      "سخان الماء: الشمس قليلة جدًا في هذه الأسابيع. دعه يسخّن في ساعاتك الرخيصة.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "سخان الماء: الشمس قليلة جدًا في هذه الأسابيع. الوقت لا يغيّر فاتورتك.";
  @override
  String get boilerVoetDal =>
      "الماء الساخن لا يكفي في الشتاء؟ أضف فترة ثانية في ساعاتك الرخيصة. لا تضبط سخان الماء على أقل من \u206660 °C\u2069.";
  @override
  String get boilerVoetEenPrijs =>
      "الماء الساخن لا يكفي في الشتاء؟ أضف فترة ثانية. لا تضبط سخان الماء على أقل من \u206660 °C\u2069.";
  @override
  String get anderBalkonVraag =>
      "هل الشرفة مختلفة أيضًا؟";
  @override
  String get anderBalkonJa =>
      "نعم، مكان آخر";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "مكانك الجديد: $name. هل ألواح الشرفة مركّبة الآن بشكل مختلف؟ عندها يمسح التطبيق الظل وقدرة العاكس وإنتاج العام الماضي. ويُمحى أيضًا ما تعلّمه التطبيق عن ألواح الشرفة. يبقى سجلّك وتوفيرك."
      : "مكانك الجديد: $name. سطح آخر أو ألواح أخرى؟ عندها يمسح التطبيق الظل وقدرة العاكس وإنتاج العام الماضي. ويُمحى أيضًا ما تعلّمه التطبيق عن ألواحك. يبقى سجلّك وتوفيرك.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'أقل من ${_ltr('$watts\u00A0W')}';
  @override
  String get onleesbaarBackupTekst => 'هل لديك نسخة احتياطية؟ فاستعِدها.';
  @override
  String get onleesbaarBackupKnop => 'استعادة النسخة الاحتياطية';
  @override
  String allesWissenBackupMap(String map) =>
      'تبقى نسخك الاحتياطية في المجلد «$map». يمكنك حذفها بنفسك.';
  @override
  String get toegankelijkheid => 'إمكانية الوصول';
  @override
  String huisVerhuisdDoor(String naam) =>
      'أنشأ الهاتف «$naam» رمزًا جديدًا. اطلب الرمز الجديد وأدخله أدناه.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'أنشأ أحد أهل بيتك رمزًا جديدًا. اطلب الرمز الجديد وأدخله.'
      : 'أنشأ الهاتف «$naam» رمزًا جديدًا. اطلب الرمز الجديد وأدخله.';
  @override
  String get huisNieuweCodeTitel => 'رمز ربط جديد';
  @override
  String get huisCodeInvullen => 'إدخال الرمز';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'لا تعرض مرة أخرى';
  @override
  String get tegelLabel => 'متى أشغّل؟';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'عند الجهاز';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam: التشغيل نحو $aan، الانتهاء نحو $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'بالنسبة لهذا الوقت من السنة، هذا يوم جيد.';
  @override
  String get maandZonMinder =>
      'كانت الشمس أقل من المعتاد في هذا الوقت من السنة. السبب هو الطقس، وليس أنت.';
  @override
  String get maandZonMeer =>
      'كانت الشمس أكثر من المعتاد في هذا الوقت من السنة.';
  @override
  String get maandZonGewoon =>
      'كانت الشمس تقريبًا كالمعتاد في هذا الوقت من السنة.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "الوقت لا يهم كثيرًا: التشغيل بين $van و$tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: الوقت لا يهم كثيرًا، التشغيل بين $van و$tot";
  @override
  String get heelGoedMoment => "وقت جيد جدًا";
  @override
  String get goedMoment => "وقت جيد";
  @override
  String get prijsVastZonSchatting =>
      "أسعار الغد معروفة بالفعل. أما كمية الشمس فما زالت تقديرًا.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'آخر نسخة احتياطية: ${datumEind(datum)} تم التحقق: الملف مقروء.';
  @override
  String get backupNietLeesbaar =>
      'تعذّرت قراءة النسخة الاحتياطية الجديدة بشكل صحيح. تبقى نسخك الاحتياطية السابقة. سيحاول التطبيق مرة أخرى لاحقًا.';
  @override
  String verhuisInhoud(int beurten) =>
      'عدد الإدخالات في سجل هذا الملف: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'كل ما فحصه التطبيق';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'لم يتم جلب توقعات الطقس بعد.'
      : 'آخر جلب لتوقعات الطقس: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'يفترض التطبيق:';
  @override
  String aannameChipHoek(int hoek) =>
      'الميل ${_ltr('$hoek°')}';
  @override
  String aannameChipWatt(String watt) =>
      '$watt لكل لوح';
  @override
  String get aannameChipsKlopt =>
      'صحيح';
  @override
  String get aannameChipsHint =>
      'اضغط لتغييره في الإعدادات.';
  @override
  String get snelVragen =>
      'الآن أم لاحقًا؟';
  @override
  String get snelVragenUitleg =>
      'كم تحصل عليه من الشمس إذا بدأت في وقت آخر.';
  @override
  String snelGepland(String tijd, int pct) =>
      'هل تبدأ في $tijd كما هو مخطط؟ عندها يأتي ${approxPercent(pct)} من الكهرباء من شمسك.';
  @override
  String snelNu(int pct) =>
      'هل تبدأ الآن؟ عندها تكون النسبة ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'تفضّل وقتًا لاحقًا؟ فابدأ في موعد أقصاه $tijd، والنتيجة تكاد تكون جيدة بالقدر نفسه.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'هل يلزم أن يتم خلال $duur؟ فابدأ الساعة $tijd، ليأتي ${approxPercent(pct)} من الكهرباء من شمسك.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'توقعات جديدة: البدء الآن الساعة $nu (كان $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "كسوف الشمس $venster: يحجب القمر هنا حتى نحو ${percent(procent)} من الشمس. تنتج ألواحك الشمسية كهرباء أقل خلال ذلك.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'ساعات خاصة اليوم';
  @override
  String get specialTitel =>
      'ساعات خاصة، اليوم فقط';
  @override
  String get specialUitleg =>
      'هل أرسل لك مورّد الكهرباء أو مشغّل الشبكة رسالة عن اليوم؟ أدخل الساعات هنا. يخطّط التطبيق اليوم حولها. وغدًا تختفي.';
  @override
  String get specialLieverNiet =>
      'الأفضل عدم استخدام الكهرباء حينها';
  @override
  String get specialJuist =>
      'استخدام الكهرباء حينها بالذات (مجانية أو رخيصة جدًا)';
  @override
  String get specialVan =>
      'من أي ساعة؟';
  @override
  String get specialTot =>
      'حتى أي ساعة؟';
  @override
  String get specialFout =>
      'يجب أن يكون وقت النهاية بعد وقت البداية.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'طلبت عدم استخدام الكهرباء اليوم من $from إلى $to. لا يخطّط التطبيق شيئًا حينها.'
      : 'ذكرت أن الكهرباء اليوم مجانية أو رخيصة جدًا من $from إلى $to. يختار التطبيق هذه الساعات حين يستطيع.';
  @override
  String get prijsVanafKnop =>
      'سعر جديد من تاريخ معيّن';
  @override
  String get prijsVanafUitleg =>
      'مثلًا عقد جديد من 1 يناير. يمكن أن يكون ذلك اليوم قد مضى. حتى ذلك اليوم يحسب التطبيق بسعرك الحالي، وبعده بالسعر الجديد. ما وفّرته في السنوات السابقة يبقى محسوبًا بالسعر القديم. لكن ما وفّرته في تلك السنة قبل ذلك اليوم يُحسب عندئذ بالسعر الجديد.';
  @override
  String get prijsVanafDag =>
      'من';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'من $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'يبقى التطبيق على بعد $min دقيقة من بداية الساعات الرخيصة ونهايتها، إن بقي البرنامج يتّسع. قد تختلف ساعة عدّادك قليلًا. هذه الدقائق الـ$min اختيار خاص بالتطبيق.';
  @override
  String margeRandPastNiet(int min) =>
      'مع ترك $min دقيقة عن بداية الساعات الرخيصة أو نهايتها لا يتّسع هذا البرنامج. لذلك هو قريب من الحدّ. التزم بهذا الوقت بدقة.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "هل أمام الشمس شجرة أو بيت؟ اختر حتى أي ساعة أو من أي ساعة تكون ألواحك في الظل. في تلك الساعات يحسب التطبيق ضوء السماء فقط، لا الشمس نفسها. يتذكر التطبيق اليوم الذي تختار فيه ذلك. في الأشهر الأخرى تكون الشمس في مكان آخر، فيحسب التطبيق الوقت بنفسه. الشجرة التي تسقط أوراقها لا تتبع هذه القاعدة.";
  @override
  String get terugleverGrens =>
      "أقصى ما يمكن أن يرسله العاكس لديك إلى الشبكة";
  @override
  String get terugleverGrensUitleg =>
      "فارغ = لا حد. تعرفه شركة الشبكة أو المركّب. يستخدمه التطبيق فقط لوقت شحن بطاريتك.";
  @override
  String accuLaadPas(String tijd) =>
      "اجعل بطاريتك تبدأ الشحن اليوم نحو الساعة $tijd فقط. عندها يبقى فيها مكان حين تكون كهرباء الشمس أكثر مما يُسمح لك بتصديره. ليست كل تطبيقات البطاريات قادرة على ضبط وقت البدء.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "اجعل بطاريتك تبدأ الشحن غدًا نحو الساعة $tijd فقط. عندها يبقى فيها مكان حين تكون كهرباء الشمس أكثر مما يُسمح لك بتصديره. ليست كل تطبيقات البطاريات قادرة على ضبط وقت البدء.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "إذا جاءت الشمس كما هو متوقع، تحتفظ هكذا بنحو \u2066$kwh\u00A0كيلوواط ساعة\u2069 من الشمس كانت ستضيع فوق حد التغذية إلى الشبكة البالغ \u2066$watt\u00A0واط\u2069.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "لا يُسمح لـ SunMoment باستخدام الكاميرا بعد. شغّل الكاميرا في إعدادات هاتفك. أو الصق الرمز أو اكتبه.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "في ألمانيا ولوكسمبورغ تدفع أيضًا رسوم شبكة لكل kWh (Netzentgelt). تجدها في فاتورتك. أضفها إلى «$allInBelasting».";
  @override
  String get allInEnerginet =>
      "لا يضيف التطبيق تعرفة الشبكة وتعرفة النظام لدى Energinet. تظهر منفصلة في فاتورتك. أضفها إلى «$allInBelasting».";
  @override
  String get contractNorgespris =>
      "هل لديك Norgespris؟ اختر إذن «$contractEen». مع Norgespris يكون سعر الكهرباء نفسه في كل ساعة.";
  @override
  String get tariefPrijzenGelijk =>
      "أسعارك متساوية. عندها لا يغيّر الوقت شيئًا في فاتورتك. الأفضل أن تختار «$contractEen».";
  @override
  String get blokGelijk =>
      'البداية والنهاية متساويتان. اختر وقت نهاية آخر.';
  @override
  String get alNetUrenAlEr =>
      "هذه الساعات موجودة في القائمة بالفعل.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "قُرِّبت إلى أرباع ساعة كاملة: $uren.";
  @override
  String get blokHalf =>
      'اختر وقت بداية ووقت نهاية. وإلا فلن تُحتسب هذه الفترة.';
  @override
  String get prijsAndereOok =>
      'أدخل السعر الآخر أيضًا.';
  @override
  String contractLiepKop(String datum) =>
      "كان عقدك ساريًا حتى \u2066$datum\u2069. هل ما زالت ساعاتك الرخيصة وسعرك صحيحة؟";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "مع الأسعار بالساعة التي يعرفها التطبيق الآن، كنت ستدفع نحو ${_ltr(verschil)} أقل لكل كيلوواط ساعة من هذا السعر الثابت. يوم أو يومان لا يقولان الكثير عن سنة كاملة.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "مع الأسعار بالساعة التي يعرفها التطبيق الآن، كان هذا السعر الثابت سيكون أقل بنحو ${_ltr(verschil)} لكل كيلوواط ساعة. يوم أو يومان لا يقولان الكثير عن سنة كاملة.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'ستضبطه لاحقًا؟ ستجد الإعداد المناسب حينها في التطبيق.';
  @override
  String get gisterenAlGezet => 'هل ضبطت المؤقت مساء أمس؟ اتركه كما هو.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'ستضبطه لاحقًا؟ اختر الإعداد الذي يجعله ينتهي نحو $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: ليبدأ البرنامج غدًا نحو $tijd.';
  @override
  String get prijsVanafKosten =>
      'هل تتغير رسوم التصدير أيضًا؟ غيّرها بنفسك في ذلك اليوم.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'لا يغيّر الوقت كثيرًا في فاتورتك';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'مضختك الحرارية تستخدم الشمس بنفسها. يبقى القليل جدًا لأجهزتك.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "لا يوجد";
  @override
  String stroomkaartGoedkoop(String tijden) => "رخيص: \u2066$tijden\u2069";
  @override
  String get stroomkaartTikHint => "اضغط على ساعة لترى المزيد.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "يبقى مجانيًا: الساعات الرخيصة اليوم، وساعات الغد حين تُعرف الأسعار.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag قد يحصل تشغيل واحد لجهاز على ${_kwh(kwhDag)} من شمسك، و${isToday ? 'اليوم' : 'غدًا'} ${_kwh(kwhNu)}. لا يقول التطبيق «أجّل» إلا إذا أعطى يوم لاحق ${_ltr('$grens\u00A0kWh')} أكثر على الأقل.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag قد يحصل تشغيل واحد لجهاز على ${_kwh(kwhDag)} من شمسك، مقابل ${_kwh(kwhNu)} ${isToday ? 'اليوم' : 'غدًا'}. ${isToday ? 'اليوم' : 'غدًا'} لا يوجد وقت مشمس مناسب لأجهزتك، أما ذلك اليوم فعلى الأرجح يوجد.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "الألواح نفسها؟ عندها يمسح التطبيق الظل وما تعلّمه عن ألواحك. تبقى ألواحك${batterij ? ' وبطاريتك' : ''}.";
  @override
  String get verhuisKoppelVraag =>
      "هل ستنتقل أجهزتك المرتبطة معك؟";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "المرتبط: $namen.\n\nإذا كنت ستأخذها معك، فأبقِ على الربط. هل ستبقى في مكانها؟ عندها يتوقف التطبيق عن قراءتها ويحذف مفاتيحها وكلمات مرورها من هذا الهاتف. ستأخذ بعضها فقط؟ أبقِ عليها الآن وألغِ ربط الباقي في «$plek».";
  @override
  String get verhuisKoppelHoud => "الإبقاء على الربط";
  @override
  String get verhuisKoppelWeg => "حذف الربط";
  @override
  String verhuisOokGewist(String namen) => 'يُمسح أيضًا: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'مع «$ja» يُمسح أيضًا: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "اختر رقمًا بين $van و$tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "وتُحذف أيضًا أسعار الكهرباء التي أدخلتها وإجاباتك عن عقدك.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "لا يصل هذا المؤقت أبعد من مدة البرنامج. عندها يعطيك التطبيق وقتًا لتشغيل الجهاز بنفسك.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "هل أعدت إعداد التطبيق؟ اختر إذن «$bestand». فيه بياناتك السابقة.";
  @override
  String get backupTelefoonKwijt =>
      "هل المجلد على هذا الهاتف؟ إذن تضيع النسخة إذا ضاع الهاتف أو تعطّل. لذلك ضع الملف أحيانًا في مكان آخر أيضًا.";

  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "يضع التطبيق أولًا نسخة من بياناتك الحالية في مجلد النسخ الاحتياطية. يحتوي اسم هذه النسخة على «voor-overzetten».";
  @override
  String get verhuisKopieMislukt =>
      "لم ينجح عمل النسخة. لم يتغير شيء. هل تريد نقل البيانات مع ذلك؟ أوقف أولًا النسخ الاحتياطي التلقائي.";
  @override
  String get backupVoorOverzetten =>
      "للرجوع إلى ما كان قبل نقل ملف، اختر الملف الذي يحتوي اسمه على «voor-overzetten».";
  @override
  String get backupGemaakt => "تم إنشاء النسخة الاحتياطية.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "هل لديك عداد رقمي وتعطي مجموعتك أقل من $watts واط؟ عندها لا تحتاج إلى تسجيلها. في كل الحالات الأخرى سجّلها لدى مشغّل الشبكة.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "لم نجد هنا حدًا رسميًا. يحسب التطبيق مع ألواح مقبس حتى $watts واط.";
  @override
  String get regelStekkerMelden =>
      "أبلغ مشغّل الشبكة عن ألواح المقبس لديك.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "تحت $watts واط ومع عدّاد رقمي، لا تحتاج إلى الإبلاغ عن ألواح المقبس. من $watts واط فأكثر، أو مع عدّاد قديم، أبلغ عنها مشغّل الشبكة.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "تحقق أيضًا من أن الساعات الرخيصة أرخص فعلًا. عند كثير من المورّدين يكون السعر نفسه.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "رسوم الشبكة فوق قدرتك المرجعية";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "لقد انتقلت. ربما تغيّرت شركة الشبكة لديك الآن.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "المهم هو طريقة شحن سيارتك، وليس توصيل منزلك. لا تعرف؟ اختر طورًا واحدًا.";
  @override
  String get ampUitleg =>
      "تجد هذا في التطبيق أو على لوحة بيانات الشاحن. وإذا كانت سيارتك تشحن بتيار أقل، فاختر ما تتحمّله السيارة.";
  @override
  String autoGemeten(String kw) =>
      "قاسه شاحن السيارة: ${_ltr('$kw\u00A0kW')}.";
  @override
  String get autoGemetenOvernemen =>
      "استخدام هذه القيمة";
  @override
  String get autoZelfUitleg =>
      "عندها لا يعطي التطبيق أوقات شحن لسيارتك.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "اضبط تيار الشحن عندها على ${_ltr('$amps\u00A0A')}.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "يحسب التطبيق مبدئيًا بطور واحد وتيار شحن ${_ltr('$amps\u00A0A')}. هل لديك 3 أطوار أو تيار آخر؟ غيّر ذلك إذن في $where."
      : "يحسب التطبيق مبدئيًا بطور واحد وتيار شحن ${_ltr('$amps\u00A0A')}. هل تشحن بتيار آخر؟ غيّر ذلك في $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'الثلاجة: kWh في السنة (على ملصق الطاقة)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "هل هذا صحيح؟ على البطارية يُكتب غالبًا Ah. ${_ltr('$ah\u00A0Ah')} تساوي ${withKwh(kwh12)} عند ${_ltr('12\u00A0V')}، و${withKwh(kwh24)} عند ${_ltr('24\u00A0V')}، أو ${withKwh(kwh48)} عند ${_ltr('48\u00A0V')}.";
  @override
  String get ogOnderweg =>
      "هل أنت في سفر؟ اختر إذن في $instellingen ← $grpPlaatsPanelen ← $grpPlaats المكان الذي أنت فيه الآن. وتأكد أيضًا أن اتجاه ألواحك ما زال صحيحًا.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} في اليوم";
  @override
  String aannameOgVerbruik(String kwh) =>
      "الاستهلاك الثابت في اليوم، دون الأجهزة الكبيرة: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "هل تنزل بطاريتك تحت ${percent(pct)} من الجزء القابل للاستخدام؟ عندها يقول التطبيق إن البطارية قد لا تكفي ذلك اليوم. هذا احتياطك، في حال أخطأت توقعات الطقس.";
  @override
  String get aannameOgStart =>
      "لا يعرف التطبيق كم بطاريتك ممتلئة؟ عندها يحسب كأن الجزء القابل للاستخدام نصف ممتلئ.";
  @override
  String aannameOgWeg(String kwh) =>
      "هل أنت غائب؟ عندها يحسب التطبيق ${withKwh(kwh)} في اليوم. إن لم تُدخل شيئًا، فهذا ربع استهلاكك الثابت.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "السعر في الساعات الرخيصة أعلى من السعر في الساعات الغالية. هل هذا صحيح؟";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'تُحسب النصيحة بمجرد أن تضغط على «$doeIk».';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "ليست لديك ألواح شمسية، ولا يستطيع التطبيق عرض أسعارك بالساعة. ما دام الأمر كذلك، يبقى كل ما في التطبيق مجانيًا.";
  @override
  String get gratisVoorJouProefAl =>
      "ليست لديك ألواح شمسية وتدفع السعر نفسه طوال اليوم. إذن لا يوجد ما يحتاج إلى فتح: كل ما في التطبيق يبقى مجانيًا. إذا أضفت ألواحًا أو ساعات رخيصة أو أسعارًا بالساعة، فلن تبدأ فترة تجريبية مجانية جديدة. تبقى فترتك التجريبية السابقة سارية.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "هذا الملف كبير جدًا. ملف SunMoment أصغر بكثير. اختر الملف الذي أنشأه هاتفك القديم.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'الأماكن: GeoNames (CC BY 4.0). منحنيات استهلاك الأجهزة: REFIT، University of Strathclyde (CC BY 4.0). السنة الشمسية لكل مكان: PVGIS، © الاتحاد الأوروبي. عدّل التطبيق هذه البيانات.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "فارغ = بلا حد. يعرفه مشغّل الشبكة أو المركّب. عندها يضع التطبيق الأجهزة كثيرة الاستهلاك غالبًا في الساعات التي تعطي فيها ألواحك أكثر من هذا الحد.";
  @override
  String get eigenGrens =>
      "أقصى قدرة لتوصيلتك";
  @override
  String get eigenGrensUitleg =>
      "فارغ = بلا حد. مثلًا المصهر الرئيسي أو القدرة في عقدك. ينبّهك التطبيق حين تتجاوز أجهزة خطتك معًا هذا الحد. السيارة وحدها تحصل حينها على وقت آخر أو تيار شحن أقل، والباقي يبقى في مكانه. بالكيلوواط: \u20663 × 25\u2069 أمبير نحو \u206617\u00A0kW\u2069، و\u20661 × 40\u2069 أمبير نحو \u20669\u00A0kW\u2069.";
  @override
  String get eigenGrensIt =>
      "في إيطاليا لدى معظم البيوت 3 كيلوواط؛ ويسمح العداد بما لا يقل عن 10% أكثر، أي نحو 3.3 كيلوواط.";
  @override
  String eigenGrensNotitie(String kw) =>
      "واحدًا بعد الآخر، لا معًا: هذا يساعدك على البقاء تحت حدّك البالغ $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "نحو الساعة $tijd تسحب خطتك معًا نحو $kw. هذا أكثر من حدك البالغ $grens. شغّل جهازًا واحدًا لاحقًا.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "معًا: $lijst. يضيف التطبيق تقديرًا لما يستهلكه باقي المنزل.";
  @override
  String get eigenGrensDeAuto => "السيارة";
  @override
  String get eigenGrensDeBoiler => "سخان الماء";
  @override
  String eigenGrensAuto(String pad) =>
      "هل تُشحن السيارة في ذلك الوقت؟ اختر تيار شحن أقل ($pad) أو اشحن لاحقًا.";
  @override
  String get klaarVoor =>
      "جاهز قبل";
  @override
  String get klaarVoorUitleg =>
      "هل يجب أن ينتهي في الوقت؟ عندها يختار التطبيق أفضل وقت ينتهي قبله.";
  @override
  String get klaarVoorGeen =>
      "لا وقت محدد";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam (وقت الانتهاء $tijd): شمس خاصة أقل بنحو $kwh من أفضل وقت.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam (وقت الانتهاء $tijd): شمس اليوم لا تكفي لذلك.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "غدًا لن تملأ الشمس بطاريتك. هل تريد شحنها الليلة في الساعات الرخيصة (${_ltr('$van–$tot')})؟ عندها يكفي نحو ${_ltr('$lo–$hi\u00A0kWh')}. تقدير فقط: التطبيق غير مربوط ببطاريتك، ولا يعرف المستوى الحقيقي ولا يتحكم بشيء.";
  @override
  String get accuNetDynamisch =>
      "مع أسعار تتغير كل ساعة لا يقدّم التطبيق نصيحة عن شحن بطاريتك من الشبكة الليلة: فهو يحتاج إلى ساعات رخيصة ثابتة.";
  @override
  String get accuNetNiet =>
      "غدًا تملأ الشمس بطاريتك. لا حاجة عندها إلى الشحن من الشبكة الليلة. تقدير فقط: التطبيق غير مربوط ببطاريتك، ولا يعرف المستوى الحقيقي ولا يتحكم بشيء.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "غدًا لن تملأ الشمس بطاريتك. هل تريد شحنها الليلة في الساعات الرخيصة (${_ltr('$van–$tot')})؟ عندها يكفي نحو ${_ltr('$lo–$hi\u00A0kWh')}. تقدير من مستوى بطاريتك المربوطة الآن. التطبيق لا يتحكم بشيء.";
  @override
  String get accuNetNietGemeten =>
      "غدًا تملأ الشمس بطاريتك. لا حاجة عندها إلى الشحن من الشبكة الليلة. تقدير من مستوى بطاريتك المربوطة الآن. التطبيق لا يتحكم بشيء.";
  @override
  String get accuZonderPanelen =>
      "بدون ألواح، تُشحن بطاريتك من الشبكة فقط.";
  @override
  String accuNetPct(String lo, String hi) =>
      "هذا يعادل نحو $lo إلى $hi% من بطاريتك.";
  @override
  String get accuNetPiek =>
      "اشحن ببطء، موزعًا على تلك الساعات، لا بالقدرة الكاملة: هكذا لا يصنع الشحن ذروة شهرية جديدة.";
  @override
  String get accuNetGrens =>
      "اشحن ببطء، موزعًا على تلك الساعات، لا بالقدرة الكاملة: هكذا يبقى بيتك، مع السيارة والأجهزة الأخرى، تحت حدك الخاص بسهولة أكبر.";
  @override
  String get vergelijkMetPanelen =>
      "مع الألواح، يخص هذا الحساب الكهرباء التي تأخذها من الشبكة فقط.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "هنا تُحتسب المقاصة حسب الفترة الزمنية: الكهرباء الشمسية التي تصدّرها نهارًا تُحسب عادةً بأقل إذا استخدمت الكهرباء مساءً. لذلك استخدامها بنفسك نهارًا مُجدٍ.";
  @override
  String get regelPiekPerDag =>
      "جزء من رسوم الشبكة يعتمد على ربع الساعة الذي كان فيه استهلاكك الأعلى في كل يوم. تُجمع هذه الذروات اليومية على الفاتورة كلها. تشغيل أجهزة كبيرة كثيرة معًا يرفعه.";
  @override
  String get regelPiekAfschakelen =>
      "لديك قدرة متعاقد عليها. إذا استخدمت أكثر في وقت واحد، يقطع العداد الكهرباء وعليك إعادة تشغيلها. تشغيل أجهزة كبيرة كثيرة معًا قد يسبب ذلك.";
  @override
  String get piekNotitieAfschakelen =>
      "واحدًا بعد الآخر، لا معًا: هكذا تبقى تحت القدرة المتعاقد عليها ولا يقطع العداد الكهرباء.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "العقد ساري حتى";
  @override
  String get contractTotUitleg =>
      "هل تكتب تاريخ الانتهاء؟ عندها تظهر لك قبل نحو ستة أسابيع بطاقة هادئة واحدة لتراجع عقدك.";
  @override
  String get nietIngevuld =>
      "لم يُدخل بعد";
  @override
  String contractEindeKop(String datum) =>
      "عقدك ساري حتى $datum. وقت مناسب لتراجع بهدوء:";
  @override
  String get contractKijkUren =>
      "هل فيه ساعات أرخص، وما هي";
  @override
  String get contractKijkTerug =>
      "كم يكلّفك أو يُكسبك تصدير الكهرباء";
  @override
  String get contractKijkSoort =>
      "سعر ثابت أم سعر بالساعة";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "مقارنة التصدير";
  @override
  String get terugVergelijkUitleg =>
      "كم يُكسبك تصدير الكهرباء مع عرض آخر؟ أدخل مبالغ عرض وجدته بنفسك.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "مقابلك الآن: ${_ltr(vergoeding)} لكل كيلوواط ساعة مصدَّرة.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "رسوم التصدير لديك الآن: ${_ltr(kosten)} لكل كيلوواط ساعة.";
  @override
  String get terugVergelijkJouwVast =>
      "رسوم التصدير لديك في السنة (مبلغ ثابت أو حسب الشريحة)";
  @override
  String get terugVergelijkVergoeding =>
      "مقابل العرض لكل كيلوواط ساعة مصدَّرة";
  @override
  String get terugVergelijkKosten =>
      "رسوم التصدير في العرض لكل كيلوواط ساعة (إن لم توجد: اتركه فارغًا)";
  @override
  String get terugVergelijkVast =>
      "رسوم التصدير في العرض في السنة، مبلغ ثابت أو حسب الشريحة (إن لم توجد: اتركه فارغًا)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "إذا صدّرت مثل العام الماضي (${withKwh(kwh)})، يُكسبك هذا العرض ${approx(bedrag)} أكثر سنويًا. هذا تقدير.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "إذا صدّرت مثل العام الماضي (${withKwh(kwh)})، يُكسبك عقدك الحالي ${approx(bedrag)} أكثر سنويًا. هذا تقدير.";
  @override
  String get terugVergelijkNodig =>
      "أدخل مقابل العرض وما صدّرته العام الماضي بالكيلوواط ساعة. عندها يقارن التطبيق.";
  @override
  String get terugVergelijkEigenNodig =>
      "أدخل أولًا مقابلك لكل كيلوواط ساعة مصدَّرة. عندها يستطيع التطبيق المقارنة.";
  @override
  String get terugVergelijkGrens =>
      "هكذا نحسب: كيلوواط ساعة العام الماضي مضروبة في المقابل ناقص الرسوم لكل كيلوواط ساعة، ناقص الرسوم السنوية. التكاليف الأخرى والخصومات غير محسوبة.";
  @override
  String get terugVergelijkUurprijs =>
      "تحصل على سعر كل ساعة مقابل ما تصدّره إلى الشبكة. لذلك لا يمكن للتطبيق مقارنة التصدير بمقابل ثابت.";
  @override
  String get slimStekkerKopieer =>
      "نسخ الأوقات لمقبس ذكي";
  @override
  String get slimStekkerUitleg =>
      "نص عادي لتطبيق المقبس أو السيارة. لا يُربط شيء ولا يُرسل شيء.";
  @override
  String slimStekkerAuto(String venster) =>
      "شحن السيارة: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "تم النسخ. الصقه في تطبيق المقبس أو السيارة.";
  @override
  String get machineNotitie =>
      "ملاحظة عند الجهاز";
  @override
  String get machineNotitieUitleg =>
      "سطر واحد تراه عندما تقف عند الجهاز، مثلًا: اختر برنامج Eco 40.";
  @override
  String get systeemTitel =>
      "نظامك";
  @override
  String get systeemUitleg =>
      "لوقت لاحق: من ركّبه وحتى متى يسري الضمان. يمكن أن يبقى كل شيء فارغًا. يُحفظ ضمن نسختك الاحتياطية.";
  @override
  String get systeemInstallateur =>
      "المركِّب";
  @override
  String get systeemGeplaatst =>
      "تاريخ التركيب";
  @override
  String get systeemGarantie =>
      "الضمان حتى";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "المستوى: ${percent(pct)} ($moment). يحسب التطبيق من هناك.";
  @override
  String get boilerOpwarmUren =>
      'ساعات التسخين (من بارد إلى ساخن)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "المصدر: \u2066MeteoSwiss\u2069 (\u2066ICON-CH\u2069)، \u2066CC BY 4.0\u2069، مع تعديل";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "المولّد: لا حاجة إليه ${isToday ? 'اليوم' : 'غدًا'}. الشمس تملأ البطارية على أي حال.";
  @override
  String ogWeerVoor(String plaats) =>
      "الطقس هو طقس $plaats. هل أنت في مكان آخر؟ اختر المكان ($instellingen ← $grpPlaatsPanelen ← $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "أكثر من $max؟ اختر $max. في $pad تضيف الباقي كسطح ثانٍ.";
  @override
  String get aannamePanelenGeschat =>
      "عدد الألواح تقديري: لم تكن تعرفه بعد عند الإعداد.";
  @override
  String get accuStandHuisUitleg =>
      "انظر في تطبيق بطاريتك أو العاكس. أدخل النسبة المئوية الظاهرة هناك.";
  @override
  String get allInZonderNettarief =>
      "تُضاف إلى ذلك تعرفة الشبكة لدى شركة الشبكة. التطبيق يحسبها.";
  @override
  String frAchtUren(String duur) =>
      "في فرنسا، للعداد ذي الساعات الرخيصة 8 ساعات رخيصة يوميًا. أدخلت $duur. هل تنقص فترة، مثلًا بعد الظهر؟";
  @override
  String totaalBeurten(int runs) =>
      '${_marrat(runs)} على الطاقة الشمسية';
  @override
  String get hetHelePlan =>
      "الخطة كاملة";
  @override
  String get gebruiktAanname =>
      "هذا تشغيل عادي: يفترض التطبيق هذا الاستهلاك.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: يستغرق البرنامج في التطبيق $duur.";
  @override
  String get timerAndersKop =>
      "لا يناسب تمامًا؟";
  @override
  String timerAndersUitleg(String geen) =>
      "هل يتيح جهازك وقت بدء فقط، مثل البدء عند 10:00؟ اختر إذن «$geen» واضبط الوقت بنفسك. عندها يخطط التطبيق فقط للأيام التي يكون فيها أحد في المنزل. ألا يمكن ضبط المؤقت بالقِصر الذي يقوله التطبيق؟ شغّل الجهاز إذن في تلك اللحظة.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "بطارية المقبس لديك لا تمتلئ: تضع شمسك فيها ${approxKwh(kwh)}. ما تشغّله نهارًا يأتي مباشرة من ألواحك.";
  @override
  String kaartSluitenVan(String titel) =>
      "إغلاق: $titel";
  @override
  String geteldAls(String bedrag) =>
      "محسوب على أنه $bedrag لكل kWh.";
  @override
  String get ogGeneratorOok =>
      "هل تشحن من كهرباء الرصيف أو أثناء القيادة؟ أدخل تلك الساعات والكيلوواط هنا.";
  @override
  String get ecoDuurtLanger =>
      "لكنه يستغرق وقتًا أطول.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam (وقت الانتهاء $tijd): هذا أغلى من أرخص وقت.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam (وقت الانتهاء $tijd): هذا لا يتسع. بدون وقت الانتهاء هذا يوجد وقت مناسب.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'لم يُحدَّث: حُذف البيت الذي يخصه هذا الربط، لذلك لا يشارك التطبيق شيئًا بعد الآن. لتشارك من جديد، اضغط على «$huisOntkoppelen». ثم اطلب الرمز من أهل بيتك واضغط على «$huisHebCode».';
  @override
  String get huisCodeLabel =>
      'رمز الربط. استخدم النسخ أو المشاركة.';
  @override
  String get uitnodigingUitleg =>
      'أرسل هذا الرمز إلى الهاتف الجديد أو دعه يمسح رمز QR. سيعرض ذلك الهاتف رقمًا؛ اضغط هنا على الرقم نفسه. عندها فقط يصبح مرتبطًا.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'صالح حتى $tijd، لهاتف واحد.';
  @override
  String get uitnodigingGeldig =>
      'يعمل الرمز مرة واحدة، لمدة 10 دقائق.';
  @override
  String get uitnodigingMaken =>
      'جارٍ إنشاء الدعوة…';
  @override
  String get uitnodigingGeenVerbinding =>
      'لا يوجد اتصال بخادم الربط. حاول مرة أخرى.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam يريد الربط. ما الرقم الظاهر على ذلك الهاتف؟';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'هاتف يريد الربط. ما الرقم الظاهر على ذلك الهاتف؟';
  @override
  String get uitnodigingWeigerKnop =>
      'لا أعرفه، رفض';
  @override
  String get uitnodigingGeweigerd =>
      'تم الرفض. لم تتم مشاركة أي شيء.';
  @override
  String get uitnodigingKlaar =>
      'تم الربط. أنتم تتشاركون الآن بيانات المنزل.';
  @override
  String get uitnodigingMislukt =>
      'لم ينجح الربط. لم تتم مشاركة أي شيء؛ أنشئ رمزًا جديدًا.';
  @override
  String get uitnodigingFoutGetal =>
      'كان الرقم خاطئًا. لم تتم مشاركة أي شيء؛ أنشئ رمزًا جديدًا.';
  @override
  String get uitnodigingTeVeel =>
      'استخدم هاتفان هذا الرمز. للاحتياط تم إيقافه؛ لم تتم مشاركة أي شيء.';
  @override
  String get uitnodigingVerlopen =>
      'انتهت صلاحية هذا الرمز. لم تتم مشاركة أي شيء.';
  @override
  String get uitnodigingNieuw =>
      'إنشاء رمز جديد';
  @override
  String get uitnodigingGetalTitel =>
      'اضغط على هذا الرقم في الهاتف المرتبط بالفعل';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'اضغط على الرقم $getal في الهاتف المرتبط بالفعل.';
  @override
  String get uitnodigingWachten =>
      'في انتظار الهاتف الآخر…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'في انتظار $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'لم يعد هذا الرمز يعمل. اطلب رمزًا جديدًا.';
  @override
  String get hOntkoppeld =>
      'تم إلغاء الربط. لم يعد هذا الهاتف يشارك أي شيء.';
  @override
  String get hOntkoppeldLater =>
      'تم إلغاء الربط. سيُحدَّث الخادم بمجرد عودة الاتصال.';
  @override
  String get hTeVaakGeprobeerd =>
      'محاولات ربط كثيرة جدًا من هذه الشبكة خلال الساعة الماضية. حاول مرة أخرى بعد ساعة.';
  @override
  String hTeVaakOver(int m) =>
      'محاولات ربط كثيرة جدًا من هذه الشبكة خلال الساعة الماضية. حاول مرة أخرى بعد ${_plural(m, zero: '\u2066$m\u2069 دقيقة', one: 'دقيقة واحدة', two: 'دقيقتين', few: '\u2066$m\u2069 دقائق', many: '\u2066$m\u2069 دقيقة', other: '\u2066$m\u2069 دقيقة')}.';
  @override
  String get hScanGeenCode =>
      'رمز QR هذا ليس رمز ربط. وجّه الكاميرا إلى رمز QR على الهاتف الآخر.';
  @override
  String get hNogSteedsOnleesbaar =>
      'ما زالت غير قابلة للقراءة. استعد النسخة الاحتياطية أو اضبط التطبيق من جديد.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "خذ مفاتيح الأجهزة أيضًا (مشفّرة)";
  @override
  String get backupSleutelsUitleg =>
      "عندها لا تحتاج إلى ربط أجهزتك من جديد على هاتف جديد. تدخل المفاتيح ملفك مشفّرة، بعبارة مرور لا يعرفها أحد غيرك.";
  @override
  String get backupSleutelsKies =>
      "اختر عبارة مرور";
  @override
  String get backupSleutelsWaarschuwing =>
      "استخدم 10 أحرف على الأقل. بدون عبارة المرور هذه لا يمكنك استرجاع المفاتيح. لا نستطيع مساعدتك في ذلك. اكتبها في مكان آمن.";
  @override
  String get backupSleutelsVeld =>
      "عبارة المرور";
  @override
  String get backupSleutelsNogEens =>
      "عبارة المرور مرة أخرى";
  @override
  String get backupSleutelsTeKort =>
      "استخدم 10 أحرف على الأقل.";
  @override
  String get backupSleutelsNietGelijk =>
      "عبارتا المرور غير متطابقتين.";
  @override
  String get backupSleutelsAan =>
      "تشغيل";
  @override
  String get backupSleutelsTerugVraag =>
      "استرجاع مفاتيح الأجهزة؟";
  @override
  String get backupSleutelsTerugUitleg =>
      "في هذا الملف مفاتيح أجهزتك، مشفّرة. اكتب عبارة المرور لاسترجاعها. هل تتخطى هذه الخطوة؟ عندها تربط أجهزتك من جديد.";
  @override
  String get backupSleutelsFout =>
      "عبارة المرور هذه غير صحيحة. حاول مرة أخرى.";
  @override
  String get backupSleutelsOverslaan =>
      "تخطي";
  @override
  String get backupSleutelsKlaar =>
      "تم استرجاع مفاتيح أجهزتك.";
  @override
  String get backupSleutelsMislukt =>
      "لم ينجح الاسترجاع. اربط أجهزتك من جديد.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "سجّل الدخول من جديد إلى هذه الروابط: $namen.";
  @override
  String get backupSleutelsNietMee =>
      "تعذّر وضع مفاتيح أجهزتك في الملف هذه المرة. حاول لاحقًا.";
  @override
  String get backupMetSleutels =>
      "مع مفاتيح أجهزتك، مشفّرة.";
  @override
  String get backupZonderSleutels =>
      "بدون مفاتيح الأجهزة. أنشئ نسخة احتياطية جديدة.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "استخدم أحرفًا مختلفة أكثر.";
  @override
  String get backupSleutelsToon =>
      "إظهار عبارة المرور";
  @override
  String get backupSleutelsVerberg =>
      "إخفاء عبارة المرور";
  @override
  String get backupSleutelsOokHier =>
      "خذها أيضًا على هذا الهاتف";
  @override
  String backupSleutelsDatum(String datum) =>
      "هذا الملف من ${datumEind(datum)} استخدم عبارة المرور التي كانت لديك حينها.";
  @override
  String get backupSleutelsInloggen =>
      "قد تطلب بعض الروابط منك تسجيل الدخول من جديد رغم ذلك.";
  @override
  String get backupSleutelsUitMelding =>
      "لم تعد النسخ الاحتياطية الجديدة تحتوي على مفاتيح الأجهزة. الملفات الأقدم ما زالت تحتويها، مشفّرة.";
  @override
  String get backupSleutelsVoorstel =>
      "في الحقول أدناه عبارة مرور قوية جاهزة لك: خمس كلمات إنجليزية مختارة عشوائيًا. اكتبها في مكان ما أو احفظها في مدير كلمات المرور. يمكنك أيضًا كتابة عبارتك الخاصة.";
  @override
  String get backupSleutelsAndere =>
      "عبارة مرور أخرى";
  @override
  String get backupSleutelsGekopieerd =>
      "تم نسخ عبارة المرور. احفظها في مكان آمن.";
  @override
  String get backupSleutelsTeZwak =>
      "من السهل جدًا تخمين عبارة المرور هذه. اجعلها أطول بكلمات لا علاقة بينها، أو استخدم العبارة المقترحة.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "انتهت صلاحية قائمة القواعد المسحوبة في $datum. لا يزال التطبيق يستخدمها، لكنه لم يتمكن من الحصول على قائمة أحدث.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "تسجيل الدخول من جديد";
  @override
  String get verhuisSleutelsInBestand =>
      "في هذا الملف مفاتيح أجهزتك، مشفّرة. أبقِ عبارة المرور في متناول يدك.";
  @override
  String get nieuweTelefoonSleutels =>
      "استرجاع مفاتيح الأجهزة";
  @override
  String get huisMetingenDelenAan =>
      "مشاركة قياساتي مع أهل البيت";
  @override
  String get uitnodigingGastMislukt =>
      "تعذّر على هذا الهاتف حفظ الربط. اطلب رمزًا جديدًا.";
  @override
  String get uitnodigingWachtOvername =>
      "في انتظار أن يستلمه الهاتف الآخر…";
  @override
  String get uitnodigingNietOvergenomen =>
      "لم يستلمه الهاتف الآخر. أنشئ رمزًا جديدًا.";
  @override
  String get uitnodigingGeenGetal =>
      "ألا ترى رقمًا على الهاتف الجديد؟ اضغط إذن على «$uitnodigingWeigerKnop».";
  @override
  String get uitnodigingBlijvenProberen =>
      "لا يوجد اتصال. سنواصل المحاولة.";
  @override
  String get huisUitlegPrijs =>
      "اربط الهواتف في بيتك. عندها ترى ما شغّله غيرك. كل شيء مشفّر؛ لا يمكننا قراءته.";
  @override
  String get huisAlleenZonPrijs =>
      "يرى أهل البيت ما شغّلته اليوم أو أمس ومتى، وكذلك «$alGedaan». ما توفّره يُحسب على هاتفك أنت فقط. أما «$vandaagNiet» فيبقى لك وحدك.";
  @override
  String get uitnodigingNieuweApp =>
      "ليس لديك SunMoment على هاتفك بعد؟ ثبّت التطبيق، ثم اضغط على «$alElders» في الشاشة الأولى والصق الرمز.";
  @override
  String get uitnodigingEerstApp =>
      "ليس على الهاتف الآخر SunMoment بعد؟ ثبّت التطبيق عليه أولًا. يعمل الرمز لمدة 10 دقائق فقط.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "المجموع نحو ${_ltr('$totaal kWp')} ($wp لكل لوح)";
  @override
  String get iOntkoppelenMislukt =>
      "لم ينجح قطع الاتصال. حاول مرة أخرى.";
  @override
  String get iOostEnWest =>
      "الشرق والغرب";
  @override
  String iRichtingGeschat(String richting) =>
      "إلى أن تعرف، يحسب التطبيق على أساس الجهة الأكثر شمسًا: $richting.";
  @override
  String get iKwpWeetIk =>
      "أعرف القدرة الإجمالية (${_ltr('kWp')})";
  @override
  String get iKwpVeld =>
      "القدرة الإجمالية";
  @override
  String get iKwpUitleg =>
      "تجدها في عرض السعر أو في تطبيق العاكس. يحسب التطبيق عدد الألواح.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: إن لزم الأمر، فالأفضل الساعة $tijd";
  @override
  String get lVoorDeZon =>
      "قبل ساعات الشمس، لكي تبقى الشمس للمجففة.";
  @override
  String get bwZonEnPrijs =>
      "تم الاختيار حسب الشمس وسعر الكهرباء معًا.";
  @override
  String get sJaarBedragFout =>
      "أدخل مبلغًا لكل سنة، بفاصلة أو نقطة.";
  @override
  String get sGetalGroterDanNul =>
      "أدخل عددًا أكبر من 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "من دون شمس يستخدم منزلك ${_ltr('$avondKw\u00A0kW')} مساءً (رقمك أنت) و${_ltr('$nachtKw\u00A0kW')} ليلًا (اختيار التطبيق).${warmtepompKw == null ? '' : " مضختك الحرارية تُحسب أيضًا بعد غياب الشمس: نحو ${_ltr('$warmtepompKw\u00A0kW')}."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "حسب ما أدخلته، يعود ${percent(pct)} مما يدخل. يحسب التطبيق بهذا الرقم.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "البطارية $nu عند آخر قياس ($tijd)، الأدنى $laag، الأعلى $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "قيس بينما كان التطبيق مفتوحًا، هنا أو على هاتف أحد أهل البيت.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'تم التشغيل الساعة $aan · الانتهاء نحو $klaar';
  @override
  String akAanKlaar(String aan) =>
      'تم التشغيل الساعة $aan · انتهى';
  @override
  String get akAllesKlaar =>
      'انتهى كل شيء.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment تطبيق مستقل من Gala Apps. لم تصنع الشركات المصنّعة المذكورة التطبيق ولم تختبره أو توافق عليه، ولا تقدّم أي مساعدة بشأنه. أسماء العلامات التجارية مملوكة لأصحابها، وهي مذكورة هنا فقط لبيان الجهاز الذي يمكنك قراءته.";
  @override
  String get koppelAlleenEigen =>
      "لا تربط إلا جهازًا تملكه أو يحق لك إدارته. إن كان للمؤجّر أو لشخص آخر، فاسأل أولًا. لا تتجاوز أبدًا كلمة مرور أو أي حماية أخرى.";
  @override
  String get koppelGevorderden =>
      "للمستخدمين المتقدمين";
  @override
  String get koppelGevorderdenUitleg =>
      "تُقرأ هذه الأجهزة عبر Modbus أو واجهة أخرى بلا كلمة مرور. تشغّلها أنت أو المركّب. اقرأ التحذير أولًا.";
  @override
  String get koppelOpenWaarschuwing =>
      "اقرأ هذا قبل تشغيل هذه الواجهة. ليس لها كلمة مرور. ما دامت مفعّلة، يستطيع أي جهاز في شبكتك المنزلية، حتى جهاز ضيف أو جهاز مصاب، قراءة جهازك، وأحيانًا التحكم فيه أيضًا. لا تفتح في الراوتر أي منفذ إلى هذا الجهاز. أوقف الواجهة مجددًا عندما لا تعود تستخدم الربط: إلغاء الربط في SunMoment لا يفعل ذلك. هل أنت متردد؟ اتركها متوقفة؛ التطبيق يعمل أيضًا دون ربط.";
  @override
  String get koppelOpenUit =>
      "أوقف الواجهة مجددًا على جهازك عندما لا تعود تستخدمها.";
  @override
  String get koppelNieuwLabel =>
      "الربط ميزة جديدة لم تُختبر كثيرًا بعد. يُظهر الاختبار فورًا إن كان يعمل لديك.";
  @override
  String get koppelNieuwUitleg =>
      "صُنع هذا الربط وفق وثائق الشركة المصنّعة، لكن لم يؤكده بعد تقرير اختبار من جهاز حقيقي؛ ويُظهر الاختبار أدناه فورًا إن كان يعمل لديك.";
  @override
  String get koppelGarantieAlgemeen =>
      "يقرأ التطبيق القياسات فقط ولا يرسل أي إعدادات إلى جهازك. الضمان من شأن الشركة المصنّعة؛ إن ساورك شك فراجع شروط الضمان.";
  @override
  String get koppelGarantieMaker =>
      "التطبيق يقرأ فقط؛ إن ساورك شك فراجع شروط الضمان.";
  @override
  String get koppelGarantieBosch =>
      "ينشئ التطبيق مرة واحدة مفتاح وصول على البوابة لديك ولا يرسل أي إعدادات أخرى. إلغاء الربط لا يزيل هذا المفتاح من البوابة. إن ساورك شك فراجع شروط الضمان.";
  @override
  String get koppelGarantieKostal =>
      "تكتب KOSTAL أن أي إساءة استخدام تُنهي الضمان.";
  @override
  String get koppelGarantieAnker =>
      "تكتب Anker أن الاستخدام غير السليم قد يؤثر في الضمان أو يُتلف الجهاز.";
  @override
  String get koppelGarantieVictron =>
      "تقدّم Victron بروتوكول Modbus TCP كما هو، مجانًا ودون ضمان.";
  @override
  String get koppelGarantieFritz =>
      "لا تقدّم AVM أي ضمان لهذه الواجهة، وقد تغيّرها دون إشعار.";
  @override
  String get koppelGarantieSunStrong =>
      "تكتب SunStrong أنك تستخدم هذه الواجهة على مسؤوليتك، وأنها لا تتحمل أي مسؤولية عنها.";
  @override
  String get koppelGarantieHomevolt =>
      "تكتب Tibber أنها لا تضمن الاستقرار أو الدعم أو التوافق لعمليات الربط الخاصة مثل هذه.";
  @override
  String get koppelGarantieOpenDtu =>
      "يكتب OpenDTU أنك تستخدم هذه الواجهة على مسؤوليتك، وأنها قد تتغير.";
  @override
  String get vKoppelDruk =>
      "الجهاز يستجيب، لكنه لا يعطي بيانات الآن. ربما ما زال يبدأ التشغيل. حاول مرة أخرى بعد دقيقة.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "يطلب خادم ${_ltr(merk)} من التطبيق الانتظار. حاول مرة أخرى بعد ربع ساعة.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "يعطي خادم ${_ltr(merk)} خطأ الآن. لا يمكنك فعل شيء حيال ذلك. حاول مرة أخرى لاحقًا.";
  @override
  String get vKoppelKaartOnbekend =>
      "يعطي الجهاز ردًا لا يعرفه التطبيق. اضغط هنا لاختباره مرة أخرى.";
  @override
  String get vKoppelEcoflowHoofd =>
      "هذه ليست الوحدة الرئيسية في نظام EcoFlow لديك. اكتب عنوان IP للوحدة الرئيسية.";
  @override
  String get vKoppelFritzGeenMeter =>
      "جهاز FRITZ!Box لديك يستجيب، لكنه لا يرى الآن أي جهاز FRITZ!Smart Energy 250. هل هو مشغّل ومسجّل في FRITZ!Box؟";
  @override
  String get vKoppelGeenVerseMeting =>
      "الجهاز يستجيب، لكن ليس لديه قياس حديث الآن. تحقق في تطبيق الجهاز مما إذا كان ما زال يقيس.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "الأيام المحسوبة: $n من $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "تعطي ألواحك نحو ${percent(pct)} مما يتوقعه التطبيق. هذا مرتفع بشكل لافت. هل عدد الألواح وقدرة كل لوح صحيحان؟";
  @override
  String get vWaakhondGrens =>
      "أدخلت حدًا لما يمكنك ضخه في الشبكة. في الأيام المشمسة قد يخفض هذا الحد إنتاج ألواحك. عندها يكون الإنتاج الأقل طبيعيًا.";
  @override
  String get vCsvLeeg =>
      "لا توجد مرات تشغيل في سجلك بعد، لذلك لا يوجد ما تشاركه.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'شهرًا بشهر';
  @override
  String get perMaandTelefoon =>
      'هذه تشغيلات هذا الهاتف.';
  @override
  String perMaandEerder(String sinds) =>
      'لم يعد التطبيق يعرف شهر التشغيلات الأقدم. لكنها محسوبة في «$sinds».';
  @override
  String eersteBeurt(String maand) =>
      'أول تشغيل: $maand';
  @override
  String get balkonOvernemen =>
      'لديّ هذه المجموعة';
  @override
  String get balkonOvernemenUitleg =>
      'عندها يخطط التطبيق لأجهزتك حسب شمس هذه المجموعة.';
  @override
  String klokVerzetOp(String datum) =>
      'في $datum تتغير الساعة بمقدار ساعة. انظر هنا مرة أخرى حينها: قد يختلف الوقت.';
  @override
  String meldTijdTip(String tijd) =>
      'تشغّل أجهزتك عادةً نحو $tijd. يمكن أن يصل الإشعار قبل ذلك بقليل.';
  @override
  String meldTijdZet(String tijd) =>
      'اضبط الإشعار على $tijd';
  @override
  String get nachtMeten =>
      'احسبه بعداد الكهرباء';
  @override
  String get nachtMetenUitleg =>
      'اقرأ العداد عند النوم وعند الاستيقاظ، مع الأرقام بعد الفاصلة. لا تشغّل في تلك الساعات الغسالة أو غسالة الصحون ولا تشحن السيارة. هل هناك قراءتان؟ اجمعهما.';
  @override
  String get nachtStandAvond =>
      'القراءة عند النوم';
  @override
  String get nachtStandOchtend =>
      'القراءة عند الاستيقاظ';
  @override
  String get nachtUren =>
      'الساعات بينهما';
  @override
  String nachtUitkomst(String watt) =>
      'يستخدم منزلك حينها نحو $watt.';
  @override
  String get nachtKanNiet =>
      'لا يمكن أن يكون هذا صحيحًا. تحقق من القراءتين والساعات مرة أخرى.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "لذلك يبدأ البرنامج نحو $echt وليس في أفضل وقت، نحو $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "إذا ضُبط المؤقت الساعة $tijd، يبدأ البرنامج في أفضل وقت.";
  @override
  String aiMorgenAan(String tijd) =>
      'شغّل غدًا الساعة $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'لا وقت مناسب اليوم لـ: $namen.' : 'لا وقت مناسب غدًا لـ: $namen.'} لا تريد التخطيط لأي شيء بين $van و$tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: اليوم من بطاريتك، ابتداءً من $tijd" : "$name: غدًا من بطاريتك، ابتداءً من $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "الآن فائض ${_ltr('$kw\u00A0kW')}، يكفي لـ: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "أسعار الساعات هنا توقعات (آخر تحديث: $tijd). لا توجد توقعات أحدث الآن، لذلك قد تختلف الأسعار.";
  @override
  String backupLogBestand(String bestand) =>
      "هل تنقصك إدخالات أقدم؟ اختر إذن «$bestand». هذا الملف من قبل تلف السجل.";
  @override
  String get logBeschadigd =>
      "كان جزء من سجلك تالفًا وتعذرت قراءته. لذلك قد تنقص هنا إدخالات أقدم. من الآن يواصل التطبيق العدّ كالمعتاد.";
  @override
  String get opbrengstTitelDag =>
      "أدخل إنتاج ألواحك";
  @override
  String get opbrengstVraagDag =>
      "كم كيلوواط ساعة يُظهر تطبيق العاكس لهذا اليوم؟";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "توقع التطبيق في ذلك اليوم ${_ltr(verwacht)}. هذا فرق كبير. هل الرقم واليوم صحيحان؟ إذن اضغط مرة أخرى على «$knop».";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "يتوقع التطبيق الآن أقل بنسبة ${_ltr(percent(pct))}. هذا بسبب إجاباتك عن «$vraag»."
      : "يتوقع التطبيق الآن أكثر بنسبة ${_ltr(percent(pct))}. هذا بسبب إجاباتك عن «$vraag».";
  @override
  String get tipLijnLijst =>
      "في يوم دافئ ومشمس، انشر الغسيل في الخارج بدلًا من استخدام المجفف.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "في الساعات المقيسة، توقع التطبيق ${_ltr(kwh)} من الشمس.";
  @override
  String csvBereik(int dagen) =>
      "يحتوي الملف على تشغيلاتك في آخر $dagen يومًا.";
  @override
  String bespaardBekend(String bedrag) =>
      "التوفير في التشغيلات المعروف سعرها: ${_ltr(bedrag)}.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'ساعات ثابتة بلا كهرباء';
  @override
  String get stroomuitvalHint =>
      'هل تنقطع الكهرباء حسب جدول؟ يمكن إدخال الساعات هنا.';
  @override
  String get stroomuitvalUitleg =>
      'هل تنقطع الكهرباء في البيت حسب جدول؟ يمكن إدخال تلك الساعات هنا. عندها لا يخطط التطبيق لأي شيء فيها، ولا في ربع الساعة قبلها وبعدها. إذا تغيّر الجدول فيجب تعديله هنا، لأن التطبيق لا يجلبه بنفسه.';
  @override
  String get stroomuitvalDagen =>
      'في أي أيام؟';
  @override
  String get stroomuitvalNacht =>
      'هل يستمر الانقطاع بعد منتصف الليل؟ يُختار عندها اليوم الذي يبدأ فيه.';
  @override
  String get stroomuitvalGeenDag =>
      'يجب اختيار يوم واحد على الأقل.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: تنقطع الكهرباء قبل البدء. قد يضيع عندها إعداد المؤقت. من الأفضل ضبطه بعد الساعة $tijd.';
  @override
  String uitvalZon(String uren) =>
      'حسب الجدول تنقطع الكهرباء في الساعات المشمسة ($uren). لذلك لا يخطط التطبيق لأي شيء فيها.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'لا وقت مناسب اليوم لـ: $namen. لا يخطط التطبيق لأي شيء في الساعات التي بلا كهرباء ($uren).'
          : 'لا وقت مناسب غدًا لـ: $namen. لا يخطط التطبيق لأي شيء في الساعات التي بلا كهرباء ($uren).';
  @override
  String uitvalUren(String uren) =>
      'لا كهرباء حسب الجدول: $uren.';
}
