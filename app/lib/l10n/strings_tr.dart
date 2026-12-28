import '../core/day_plan.dart';
import '../core/place_clock.dart' show clockTexts;
import '../core/nudge_budget.dart';
import '../core/explanation.dart';
import '../core/shift_share.dart' show kSchuifKwh;
import '../data/countries.dart';
import '../feedback/feedback_kind.dart';
import '../feedback/morning_why.dart' show DayNote;
import 'plural.dart';
import 'strings.dart';

/// Turkish plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.tr, n, one: one, other: other);

/// Türkçe. Polite "siz" throughout, as Android and most Turkish apps for a
/// broad audience do. Suffixes are never glued to a placeholder (a time,
/// a name, a town): their vowel harmony depends on the word, so the
/// sentences are built to need none.
class StringsTr extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Güneş yalnızca uygulamanın hiçbir şey planlamadığı saatlerde var ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      '${isToday ? 'Önümüzdeki günlerde' : 'Yarından sonra'} hava muhtemelen belirgin şekilde daha güneşli olmayacak.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Termosifon: ucuz saatlerinizde ($hours) ısınmasına izin verin.";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Termosifon: en ucuz saatlerde ($window) ısınmasına izin verin.";
  @override
  String get boilerZonderPanelen =>
      "Termosifon: en ucuz saatlerde ısınmasına izin verin.";
  @override
  String get boilerVoetZonderPanelen =>
      "Termosifonu 60\u00A0°C'nin altına ayarlamayın.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Başlangıç değişti: saat $tijd için kurulan bildirim iptal edildi.";
  @override
  String get pHerinneringMislukt =>
      "Hatırlatıcı kurulamadı. Tekrar deneyin.";
  @override
  String get pHeroAllesGeregeld =>
      "Bugün için her şey tamam.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Yarın saat $tijd için hatırlat";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Yarın saat $tijd için bir bildirim alacaksınız.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: zamanlayıcınız için henüz çok erken — yarın saat $tijd olduktan sonra kurun.';
  @override
  String get fSpecialAlVoorbij =>
      "Bu bitiş saati bugün zaten geçti. Daha geç bir saat seçin.";
  // Turkish has a dotted and a dotless i: "i" becomes "İ", "ı" becomes "I".
  @override
  String capitalFirst(String t) =>
      t.startsWith('i') ? 'İ${t.substring(1)}' : super.capitalFirst(t);
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "$scheme ile şebekeye verdiğiniz elektrik, kendiniz kullandığınızla aşağı yukarı aynı değerdedir. Zamanlama bu durumda paranız için değil, daha çok güneş için önemlidir. Güneş saatleri kalır.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "$scheme ile şebekeye verdiğiniz elektrik için şebeke fiyatından yüksek sabit bir ücret alırsınız. Bu düzen bitene kadar elektriği kendiniz kullanmak para kazandırmaz.";
  @override
  String get terugleverenLevertNiets =>
      "Burada şebekeye verdiğiniz elektrik için hiçbir şey almazsınız. Kendiniz kullandığınız her kWh, elektriğin tam fiyatını kazandırır.";
  @override
  String get terugleverenMinder =>
      "Burada şebekeye verdiğiniz elektrik için, şebeke elektriğinin fiyatından daha az alırsınız. Yani kendiniz kullanmak kazandırır.";
  @override
  String get terugkoopEigen =>
      "Burada şebekeye verilen elektriğin geri alım ücreti, tedarikçinizle yaptığınız kendi sözleşmenizde yazar. Bunu fiyatlarınıza girin ($instellingen → $stroomEnPrijs); uygulama kendi elektriğinizi kullanmanın ne kazandırdığını gösterir.";
  @override
  String get regelPiekNetbedrijf =>
      "Şebeke ücretinizin bir kısmı, aynı anda ne kadar elektrik kullandığınıza bağlıdır. Bunun nasıl ölçüleceğine dağıtım şirketiniz karar verir. Aynı anda çalışan çok sayıda büyük cihaz genellikle bunu artırır.";
  @override
  String get regelPiekBlokken =>
      "Şebeke ücretinizin bir kısmı, her zaman dilimi için anlaşılan gücünüze bağlıdır. Bu, her dilimdeki en yüksek beş çeyrek saatinizin ekimden eylüle kadar ölçülen ortalamasıdır. Bunu aşarsanız fazlası için ek ücret ödersiniz. Aynı anda çalışan çok sayıda büyük cihaz bunu artırır. Anlaşılan gücün değiştirilmesini dağıtım şirketinizden isteyebilirsiniz.";
  @override
  String get piekNotitieAlgemeen =>
      "Aynı anda değil, art arda: böylece en yüksek tüketiminiz ve onunla şebeke ücretinizin bir kısmı düşük kalır.";
  const StringsTr();

  static const _gunler = [
    'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'
  ];
  static const _aylar = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz',
    'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
  ];

  @override
  String get zonnig => 'Güneşli gün';
  @override
  String get wisselend => 'Parçalı güneşli';
  @override
  String get weinigZon => 'Az güneş';

  @override
  String get vandaag => 'Bugün';
  @override
  String get morgen => 'Yarın';
  @override
  String get besteMoment => 'Panellerinizde güneş';

  @override
  String get deelKnop => 'Ev halkıyla paylaş';
  @override
  String get deelOnderwerp => 'SunMoment güneş planı';
  @override
  String get deelVoet => 'Hava durumuna göre bir tahmin, SunMoment ile.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${isToday ? 'Bugün' : 'Yarın'} ${sunny ? 'güneşli' : 'parçalı güneşli'}, '
      'en iyi zaman $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: şimdi açın, bitiş yaklaşık $klaar.'
      : '$naam: başlangıç $start, bitiş yaklaşık $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'Bugün' : 'Yarın'} büyük cihazlar için iyi bir zaman yok.';
  @override
  String get geenVerwachting =>
      'Bu gün için henüz tahmin yok. Daha sonra tekrar bakın.';
  @override
  String get bewaarDeWas => 'Bekleyemiyorsa: çoğunlukla şebeke elektriğiyle. Mümkünse eko programını seçin: daha az elektrik harcar.';

  @override
  String weekdagKort(int weekday) =>
      const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'][weekday - 1];
  @override
  String weekdagLang(int weekday) => _gunler[weekday - 1];
  @override
  String get komendeDagen => 'Önümüzdeki günler';
  @override
  String get besteLabel => 'en iyi';
  @override
  String get weekOnzeker => 'İleriye gittikçe tahmin daha belirsiz.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Çamaşır için ${isTomorrow ? 'yarını' : '${weekdagLang(weekday)} gününü'} '
      'bekleyin: o gün daha çok güneş var, yaklaşık $venster '
      '(${onzeker ? 'henüz belirsiz' : 'tahmin'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      '${isToday ? 'Önümüzdeki günlerde' : 'Yarından sonra'} hava muhtemelen '
      'belirgin şekilde daha güneşli olmayacak. Çamaşır bekleyemiyorsa en iyi '
      'şansınız ${isToday ? 'bugün' : 'yarın'} yaklaşık $venster '
      '(kısmen kendi güneşinizle).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Çamaşır için ${weekdagLang(weekday)} gününü bekleyin${onzeker ? ' (henüz belirsiz)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'En iyi şans: $venster';
  @override
  String get kanaalWeek => 'En iyi çamaşır günü (kış)';
  @override
  String get kanaalWeekUitleg =>
      'Pazar akşamı: yılın karanlık yarısında haftanın en iyi çamaşır günü';
  @override
  String weekTitel(int weekday) =>
      'En iyi çamaşır günü: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'En çok güneş: yaklaşık $venster. Henüz kesin değil: o sabah uygulamaya bakın.';
  @override
  String get weerdata =>
      'Hava durumu verileri: Deutscher Wetterdienst (DWD), ICON dünya modeli, lisans CC BY 4.0, SunMoment tarafından kendi hava durumu dosyalarına çevrilir (Bunny.net). Android\'de bazen yedek olarak Bright Sky üzerinden. Bazı yerler için ayrıca DMI (HARMONIE DINI) ve ECMWF (IFS open data), lisans CC BY 4.0, ABD\'de ise NOAA (HRRR). SunMoment tarafından güneş enerjisine çevrilir. Yer başına tipik güneş yılı: PVGIS, © Avrupa Birliği.';
  @override
  String get opnieuw => 'Tekrar dene';
  @override
  String get brandveilig =>
      'Güvenliğiniz için uyurken veya evde değilken cihazları çalıştırmamanız daha iyidir. Zamanlayıcıyı yalnızca cihazınız için güvenliyse kullanın. Çalışan bir duman dedektörünüz olsun.';
  @override
  String get teZonnig => 'Fazla iyimser';
  @override
  String get klopte => 'Aşağı yukarı doğru';
  @override
  String get teSomber => 'Fazla kötümser';
  @override
  String get bedanktKalibratie => 'Teşekkürler. Tahmin buna göre ayarlanacak.';
  @override
  String get batterijNotitie =>
      'Ev bataryasıyla zamanlama daha az önemlidir: bataryanız fazlayı zaten depolar.';
  @override
  String get stekkerbatterijNotitie =>
      'Prize takılan bataryayla da zamanlama işe yarar: ısıtma sırasında çamaşır ve bulaşık makinesi bataryanın verdiğinden çok daha fazla çeker.';
  @override
  String get capaciteitNotitie =>
      'Aynı anda değil, art arda: böylece kapasite tarifesi zirveniz (Flandre) düşük kalır.';
  @override
  String get piekNotitie =>
      'Aynı anda değil, art arda: böylece aylık en yüksek zirveniz düşük kalır.';
  @override
  String verouderdeData(String tijd) =>
      'Bağlantı yok — bu, $tijd itibarıyla alınan tahmindir.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Henüz yeni tahmin yok — bu, $tijd itibarıyla alınan tahmindir.';
  @override
  String get taalEnWeergave => 'Dil ve görünüm';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Bir yönde en fazla $max panel olabilir. Önce çatı bölümlerinden panel çıkarın.';
  @override
  String get taalMeertalig => 'Dil / Language';
  @override
  String get waarPanelen => 'Panelleriniz nerede?';
  @override
  String get panelenOpDak => 'Çatıda';
  @override
  String get panelenDakStekker => 'Çatı + prize takılan paneller';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      'Çatıda $roof + $plug prize takılan, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Çatı';
  @override
  String get stekkerDeel => 'Prize takılan paneller';
  @override
  String deel(int n) => 'Bölüm $n';
  @override
  String get geenAutoBoiler => 'Araç veya termosifon yok';
  @override
  String get omvormerVraag => 'İnvertörünüzün gücü';
  @override
  String get omvormerUitleg => 'Setiniz en fazla kaç watt verebilir? '
      'Bunu invertörün üzerinde veya kılavuzda bulabilirsiniz.';
  @override
  String get grpApp => 'Uygulama';
  @override
  String panelenAantal(int n) => '$n panel';
  @override
  String get timerBereikHint => 'Sayının kaça kadar çıktığına bakın, ör. 24\u00A0sa.';
  @override
  String get checkGeplandUit =>
      'Planlanmış sabah bildirimi yok: kapalı. Şuradan açın: '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Planlanmış sabah bildirimi yok: telefonunuz panellerinizden farklı bir '
      'saat dilimindedir.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Son otomatik güncelleme: $tijd. Bu çok uzun zaman önceydi: '
      'Android uygulamayı kısıtlıyor.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: zamanlayıcı kuruldu';
  @override
  String get alleenStekker => 'Yalnızca prize takılan paneller';
  @override
  String get stekkerStand => 'Nasıl monte edildiler?';
  @override
  String get dakRechtop => 'Dik (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Sıradaki: $naam, saat $tijd';
  @override
  String get heroAllesAan => 'Hepsi başlatıldı. Gerisi kendiliğinden olur.';
  @override
  String get statusStraks => 'Sırada';
  @override
  String get statusVoorbij => 'Geçti';
  @override
  String boilerKlok(String from, String to) =>
      'Termosifon: zaman saatini $from⁠–⁠$to olarak ayarlayın. Bu saat önümüzdeki haftalar için uygundur.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Termosifon: zaman saatinizi şimdi $from⁠–⁠$to olarak ayarlayın.'
      '${clockChanged ? ' Saatler bir saat ileri ya da geri alındı.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Tamam';
  @override
  String get boilerKlokSeizoen =>
      'Termosifon: bu haftalarda güneş çok az. Gece ısınmasına izin verin.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Bugün yeterince güneş var.' : 'Yarın yeterince güneş var.';
  @override
  String boilerKlokDeels({required bool today}) =>
      '${today ? 'Bugün' : 'Yarın'} termosifona biraz güneş kalıyor: gerisi şebekeden gelir.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      '${today ? 'Bugün' : 'Yarın'} termosifona az güneş kalıyor: şebeke elektriği kullanır.';
  @override
  String stapVan(int n, int total) => 'Adım $n / $total';
  @override
  String besparingKop(String amount) => 'Yılda yaklaşık $amount';
  @override
  String get besparingModelKort =>
      '2027\'den itibaren, çamaşır makinesi, bulaşık makinesi ve kurutma '
      'makinesi kendi güneş enerjinizle çalışırsa (ortalama hane).';
  @override
  String get besparingModelExtra =>
      'Elektrikli termosifon veya elektrikli araçla yılda '
      '€40⁠–⁠370 olabilir.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Çamaşır makinesi, bulaşık makinesi ve kurutma makinesi birlikte yılda '
      'yaklaşık $kwh kWh elektriği güneşli saatlere kaydırabilir. Kendi '
      'kullandığınız bir kWh, şebekeye verdiğinizden yaklaşık $gap daha değerlidir.';
  @override
  String get besparingAlgemeenExtra =>
      'Elektrikli termosifon veya elektrikli araçla çok daha fazla olabilir.';
  @override
  String get wattPerPaneelKort => 'Panel başına watt (teklifinizde, ör. 430)';
  @override
  String get codeGekopieerd => 'Kod kopyalandı.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Widget tam sürümün parçasıdır.";
  @override
  String get beurtenVolledig =>
      "Çalıştırmaların sayılması tam sürümün parçasıdır.";
  @override
  String get autoBoilerVolledig =>
      "Araç ve termosifon tam sürümün parçasıdır.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Denemenin bitişi: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Ondan sonra bildirim gelmez.";
  @override
  String get meldingenVolledig => 'Bildirimler tam sürümün parçasıdır.';
  @override
  String panelenNaar(bool north) => north
      ? 'Paneller artık bu yerde olağan olduğu gibi kuzeye bakıyor.'
      : 'Paneller artık bu yerde olağan olduğu gibi güneye bakıyor.';
  @override
  String avondmeldingAan(String hhmm) => 'Akşam bildirimi artık açık ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'dün saat $tijd';

  @override
  String get wasmachine => 'Çamaşır makinesi';
  @override
  String get vaatwasser => 'Bulaşık makinesi';
  @override
  String get wasdroger => 'Kurutma makinesi';

  @override
  String eindtijd(String tijd) => 'Bitiş saatini ayarlayın: $tijd';
  @override
  String startOm(String tijd) => 'Başlangıç: saat $tijd';
  @override
  String get momentVoorbij =>
      'Güneşle tam bir program için çok geç.';
  @override
  String get zetNuAan => 'Şimdi açın';
  @override
  String get geenApparaten =>
      'Hangi cihazların planlanacağını $instellingen → $grpApparaten bölümünden seçin.';
  @override
  String get drogerNaThuiskomst =>
      'Kurutma makinesini yalnızca evde biri varken planlıyoruz; ayarlarınıza göre günün en güneşli kısmında evde kimse yok.';
  @override
  String get alleenAlsThuis =>
      'Bu cihazları yalnızca evde biri varken planlıyoruz; ayarlarınıza göre günün en güneşli kısmında evde kimse yok.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Zamanlayıcınız henüz bu kadar ileriye kurulamıyor. Yarın saat $tijd sonrasında kurun.'
      : 'Zamanlayıcınız henüz bu kadar ileriye kurulamıyor. Saat $tijd sonrasında kurun.';
  @override
  String get timerMorgenochtend =>
      'Zamanlayıcınız için henüz çok ileride. Yarın sabah kurun.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return '$h\u00A0saat';
    // Review 24: a half hour in words, as NL, EL and AR do.
    if (h == 0) return 'yarım saat';
    return '$h,5\u00A0saat';
  }

  @override
  String urenKort(int h) => '$h\u00A0sa';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Cihazlarınız için en iyi an';
  @override
  String get welkomUitleg =>
      "Uygulama sabah zamanlayıcıyı kaç saate kuracağınızı söyler. Güneş paneliniz varsa cihazınız güneşli bir günde kendi güneşinizle, yani kendi panellerinizin elektriğiyle çalışır. Ucuz saatleriniz varsa uygulama onları gösterir.";
  @override
  String get welkomAutoBoiler => "Bu, elektrikli aracınız ve termosifonunuz için de geçerlidir.";
  @override
  String get besparingModel =>
      '2027\'den itibaren güneş panelli ortalama bir hane, çamaşır makinesini, '
      'bulaşık makinesini ve kurutma makinesini kendi güneş enerjisiyle '
      'çalıştırarak yılda tahminen €10⁠–⁠70 tasarruf eder. Elektrikli '
      'termosifon veya elektrikli araçla yılda €40⁠–⁠370 olabilir.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Çamaşır makinesi, bulaşık makinesi ve kurutma makinesi birlikte yılda '
      'yaklaşık 50⁠–⁠220 kWh elektriği güneşli saatlere kaydırabilir. '
      'Kendi kullandığınız bir kWh, şebekeye verdiğinizden yaklaşık $gap daha '
      'değerlidir. Bu, yılda yaklaşık $perYear eder. Elektrikli termosifon '
      'veya elektrikli araçla çok daha fazla olabilir.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    Currency.eur => '€$amount',
    Currency.chf => 'CHF $amount',
    Currency.gbp => '£$amount',
    Currency.dkk => 'DKK $amount',
  };
  // Turkish writes the lira as "TL" after the amount.
  @override
  String moneyIso(String iso, String amount) => iso == 'TRY'
      ? '${groupThousands(amount)} TL'
      : super.moneyIso(iso, amount);
  @override
  String get besparingZonderBedrag =>
      'Çamaşır makinesi, bulaşık makinesi ve kurutma makinesi birlikte yılda '
      'yaklaşık 50⁠–⁠220 kWh elektriği güneşli saatlere kaydırabilir. '
      'Bunun ne kadar kazandıracağı, elektrik fiyatınız ile şebekeye verdiğiniz '
      'elektrik için aldığınız ücret arasındaki farka bağlıdır.';
  @override
  String besparingOudeRegeling(String scheme) =>
      '$scheme ile şebekeye verdiğiniz elektrik, şebekeden aldığınızdan '
      'düşülür. Bu düzen bitene kadar güneşle çalıştırmak faturanızda pek az '
      'tasarruf sağlar.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Hâlâ eski düzende misiniz ($scheme)?';
  @override
  String get oudeRegelingUitleg => "Yeni sistemlere kapalıdır. Sisteminiz hâlâ bu kapsamdaysa bunu açın: uygulama o zaman bunu hesaba katar.";
  @override
  String get oudeRegelingAlleenGeld =>
      'Açık: uygulama artık para önerisi vermez, çünkü bu düzenlemede saat faturayı pek değiştirmez. Güneş saatleri kalır.';
  @override
  String get land => 'Ülke';
  @override
  String get plaats => 'Yer';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'Hollanda',
    Country.be => 'Belçika',
    Country.de => 'Almanya',
    Country.at => 'Avusturya',
    Country.ch => 'İsviçre',
    Country.li => 'Lihtenştayn',
    Country.lu => 'Lüksemburg',
    Country.gb => 'Birleşik Krallık',
    Country.fr => 'Fransa',
    Country.dk => 'Danimarka',
    Country.world => 'Diğer ülke',
  };

  @override
  String get stap1Titel => 'Panelleriniz nerede?';
  @override
  String get stap1Uitleg => "Hava durumu ve bulunduğunuz yerin elektrik fiyatları için. Adres yok, GPS yok: yakındaki bir yer yeterli.";
  @override
  String get weerdataKort =>
      'Hava durumu: DWD (CC BY 4.0), SunMoment tarafından güneş enerjisine çevrilir.';
  @override
  String get opbrengstLink => 'Tahmin doğru mu? Dünkü üretimi girin';
  @override
  String get ritmeVraag => 'Ne sıklıkla bildirim istersiniz?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'Haftada yaklaşık 2 kez',
        NudgeRhythm.some => 'Haftada yaklaşık 3 kez',
        NudgeRhythm.every => 'Her güneşli gün',
      };
  @override
  String get ritmeUitleg =>
      'Uygulama önümüzdeki günlerin en güneşlisini seçer. Tek bildirim tüm cihazlarınızı kapsar.';
  @override
  String get meldingSub => 'En güneşli günlerde.';
  @override
  String startRond(String tijd) => 'Başlangıç yaklaşık $tijd';
  @override
  String get thuiskomVraag => 'Eve genellikle ne zaman biri gelir?';
  @override
  String get thuiskomWisselt => 'Değişiyor';
  @override
  String get thuiskomAnderUur => 'Başka saat…';
  @override
  String get thuiskomUitleg =>
      'Böylece eve geldiğinizde çamaşır bitmiş olur, hem de güneşle. Kurutma makinesi yalnızca evde biri varken çalışır.';
  @override
  String proefNog(int days) => 'Ücretsiz deneme: $days gün kaldı';
  @override
  String proefEindigtOm(String tijd) =>
      "Ücretsiz deneme: bugün saat $tijd itibarıyla bitiyor";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Ücretsiz deneme: yarın saat $tijd itibarıyla bitiyor";
  @override
  String get proefVoorbijTitel => 'Ücretsiz denemeniz sona erdi';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Satın al' : 'Satın al: $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Daha önce satın aldınız mı? Satın alımınızı geri yükleyin.";
  @override
  String get gekocht => 'Satın alındı. Desteğiniz için teşekkürler.';
  @override
  String get koopMislukt =>
      'Satın alma tamamlanamadı. Lütfen daha sonra tekrar deneyin.';
  @override
  String get koopWacht =>
      'Ödemeniz hâlâ işleniyor. Bu biraz sürebilir.';
  @override
  String get winkelWeg =>
      'Play Store\'a şu anda ulaşılamıyor. Play Store\'u açın, oturum açtığınızdan emin olun ve tekrar deneyin.';
  @override
  String get geenAankoop => "Bu Google hesabına ait bir satın alma bulunamadı. Başka bir hesapla mı satın aldınız? Play Store'da o hesabı seçip tekrar dokunun.";
  @override
  String get huisTitel => 'Ev halkı';
  @override
  String get huisUitleg =>
      'Evinizdeki telefonları bağlayın. Böylece hafta kartı herkesin güneşle çalıştırmalarını sayar ve başkasının neyi zaten başlattığını görürsünüz. Her şey şifrelenir; biz okuyamayız.';
  @override
  String get huisStart => 'Kodumu göster';
  @override
  String get huisCodeUitleg =>
      'Bu kodu diğer telefona gönderin ve orada $instellingen, sonra $grpApp, sonra $huisTitel, sonra $huisHebCode bölümüne girin. Kodu başka kimseyle paylaşmayın: kodu olan herkes yerinizi ve ayarlarınızı görür, paylaştıklarınızı da değiştirebilir.';
  @override
  String get huisCodeDelen => 'Kodu paylaş';
  @override
  String get huisHebCode => 'Kodum var';
  @override
  String get huisCodeVeld => 'Ev halkınızdan gelen kod';
  @override
  String get huisCodeFout =>
      'Bu kod doğru değil. “$huisScan” düğmesine dokunun ve kamerayı diğer telefondaki QR koduna tutun ya da kodun tamamını kopyalayıp “$huisPlakken” düğmesine dokunun.';
  @override
  String get huisCodeEigen =>
      'Bu, bu telefonun kendi kodu. Diğer telefondaki kodu girin.';
  @override
  String get huisKoppelenMislukt =>
      'Bağlantı kurulamadı. İnternet bağlantınızı kontrol edip yeniden deneyin.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Panoda ev halkı kodu yok. Kodun tamamını kopyalayıp yeniden yapıştırın.';
  @override
  String get huisBezigBijwerken =>
      'Güncelleniyor…';
  @override
  String get huisPlakken => 'Yapıştır';
  @override
  String get huisKoppelen => 'Bağla';
  @override
  String get huisWelGekoppeld => 'Bağlandı.';
  @override
  String get huisOntkoppelen => 'Bağlantıyı kaldır';
  @override
  String get huisOntkoppelenVraag =>
      'Bağlantı kaldırılsın mı? Diğer telefonlar artık çalıştırmalarınızı görmez. Daha önce gelenler kalır.';
  @override
  String get huisNietGekoppeld => 'Bağlı değil';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: bağlantı kodu';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Henüz bağlı değil. Kodu diğer telefonla paylaşın.'
      : '$others başka telefona bağlı';
  @override
  String huisLaatst(String when) => 'Son güncelleme: $when';
  @override
  String huisBericht(String code) =>
      'SunMoment\'inizi benimkine bağlayın: $instellingen, sonra $grpApp, sonra $huisTitel, sonra $huisHebCode. Bu kodu başka kimseyle paylaşmayın.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      'Birlikte: bu hafta $runs kez kendi güneşinizle';
  @override
  String get widgetProefVoorbij => 'Deneme bitti · SunMoment\'i açın';
  @override
  String get volledigTitel => 'SunMoment tam sürüm';
  @override
  String get eenmalig => 'Tek seferlik ödeme, abonelik yok.';
  @override
  String get geenPlaatsGevonden =>
      'Yer bulunamadı. Yakındaki daha büyük bir yeri deneyin.';
  @override
  String get schattingBewolking =>
      'Hava durumu kaynağımızın burada güneş ışığı ölçümü yok. Güneşi bulut örtüsünden tahmin ediyoruz; bu yüzden daha az kesin.';
  @override
  String get aantalPanelen => 'Panel sayısı';
  @override
  String get richting => 'Paneller hangi yöne bakıyor?';
  @override
  List<String> get compass =>
      const ['K', 'KD', 'D', 'GD', 'G', 'GB', 'B', 'KB'];
  @override
  List<String> get compassLong => const [
    'Kuzey',
    'Kuzeydoğu',
    'Doğu',
    'Güneydoğu',
    'Güney',
    'Güneybatı',
    'Batı',
    'Kuzeybatı',
  ];
  @override
  String get tweedeKant => 'İkinci taraf hangi yöne bakıyor?';
  @override
  String get meerDakvlakken => 'Birden fazla yöne bakan paneller';
  @override
  String get meerDakvlakkenUitleg =>
      'Örneğin doğu ve batı, ya da düz ve eğimli bir çatı.';
  @override
  String dakvlak(int n) => 'Çatı bölümü $n';
  @override
  String get dakvlakToevoegen => 'Bölüm ekle';
  @override
  String get dakvlakWeghalen => 'Bölümü kaldır';
  @override
  String get weergave => 'Görünüm';
  @override
  String get themaSysteem => 'Telefonunuzla aynı';
  @override
  String get themaLicht => 'Açık';
  @override
  String get themaDonker => 'Koyu';
  @override
  String get verdelingVraag => 'Her tarafta kaç panel var?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1 panel · $kant2: $n2 panel';
  @override
  String get soortDak => 'Çatı tipi';
  @override
  String get dakSchuin => 'Eğimli (${approx('35°')})';
  @override
  String get dakPlat => 'Düz (${approx('12°')})';
  @override
  String get dakSteil => 'Dik eğimli (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Doldurursanız uygulama panelleriniz için daha kesin hesaplar. Geçen yıl kaç kWh ürettiler? İnvertör uygulamanızda yazar.';
  @override
  String get jaarOpbrengstKort => 'Geçen yılın üretimi (isteğe bağlı)';
  @override
  String get jaarOpbrengstFout => 'Tam sayıyı girin, örneğin 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'Bu paneller için alışılmadık bir sayı. Sıfırların sayısını kontrol edin.';
  @override
  String get batterijVraag => 'Güneş enerjiniz için bataryanız var mı?';
  @override
  String get batterijNee => 'Hayır';
  @override
  String get batterijThuis => 'Ev bataryası';
  @override
  String get batterijStekker => 'Prize takılan batarya';
  @override
  String get batterijStekkerUitleg => 'İkisi de mi var? O zaman ikisini de seçin.';
  @override
  String get stap3Titel => 'Hangi cihazlar güneş enerjisiyle çalışsın?';
  @override
  String get timerVraag => 'Çamaşır makinenizde ne tür bir zamanlayıcı var?';
  @override
  String get timerVraagVaatwasser =>
      'Bulaşık makinenizde ne tür bir zamanlayıcı var?';
  @override
  String get zelfdeTimerVaatwasser =>
      'Bulaşık makinesinde de çamaşır makinesiyle aynı zamanlayıcı var';
  @override
  String get timerVraagDroger =>
      'Kurutma makinenizde ne tür bir zamanlayıcı var?';
  @override
  String get zelfdeTimerDroger =>
      'Kurutma makinesinde çamaşır makinesiyle aynı zamanlayıcı var';
  @override
  String get eigenApparaatToevoegen => 'Kendi cihazınızı ekleyin';
  @override
  String get eigenApparaatAanpassen => 'Kendi cihazınız';
  @override
  String get eigenVoorbeelden => 'Hızlı seçim:';
  @override
  String get eigenNaam => 'Ad';
  @override
  String get eigenNaamHint => 'Ör. ekmek makinesi';
  @override
  String get eigenVermogen => 'Kaç watt? Cihazın etiketine bakın.';
  @override
  String get eigenDuur => 'Ne kadar süre çalışır?';
  @override
  String get eigenPiekDuur => 'En çok tüketen kısım ne kadar sürüyor?';
  @override
  String get eigenPiekVraag => 'En çok ne zaman elektrik çeker?';
  @override
  String get eigenPiekGelijk => 'Tüm süre boyunca aşağı yukarı aynı';
  @override
  String get eigenPiekBegin => 'Çoğunlukla başta (ısınırken)';
  @override
  String get eigenTimerVraag => 'Ne tür bir zamanlayıcısı var?';
  @override
  String get eigenWegVraag => 'Evde kimse yokken çalışabilir mi?';
  @override
  String get eigenNietVoor =>
      'Isıtıcı, ocak, fritöz veya ütü için değil: bunlar başında kimse yokken açık olmamalı.';
  @override
  String get weghalen => 'Kaldır';
  @override
  String get wijzigingenBewaren => 'Değişiklikler kaydedilsin mi?';
  @override
  String get weggooien => 'Kaydetme';
  @override
  String get voorbeeldEbike => 'E-bisiklet bataryası';
  @override
  String get voorbeeldOntvochtiger => 'Nem alıcı';
  @override
  String watt(int w) => '${w >= 1000 ? '${w ~/ 1000}.${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = '$h\u00A0saat', ms = '$m\u00A0dakika';
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs $ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m dk';
    return m == 0 ? '$h sa' : '$h sa $m dk';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => '… sa sonra hazır';
  @override
  String get timerStartOver => '… sa sonra başlat';
  @override
  String get timerEindtijd => clockTexts('Bitiş saati (ör. 14:00)');
  @override
  String get timerGeen => 'Zamanlayıcı yok';
  @override
  String get timerBereik => 'Zamanlayıcınız en fazla ne kadar ileri gidebilir?';
  @override
  String get thuisVraag =>
      'Gün içinde cihazları açmak için genellikle evde biri var mı?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Evet: uygulama her cihaz için günün en güneşli zamanını seçer. '
          'Cihazı kendiniz açarsınız ya da zamanlayıcıyı kullanırsınız. '
          'Kurutma makinesi de gündüz çalışabilir.'
      : 'Hayır: çamaşır ve bulaşık makinesi için bir zamanlayıcı ayarı önerilir, '
          'böylece siz dışarıdayken güneşle çalışırlar. Kurutma makinesi siz '
          'evdeyken çalışır: çalışırken evde olmak daha güvenlidir. Akşam '
          'bildirimi, zamanlayıcıyı nasıl kuracağınızı bir gece önceden '
          'söyler.';
  @override
  String get infoStekkerTitel => 'Prize takılan güneş paneli nedir?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Prize takılan (balkon) güneş paneli, kendiniz bir prize taktığınız '
      'birkaç paneldir. ${general ? 'Kaç watt\'a izin verildiği ülkeden ülkeye değişir.' : 'Birlikte en fazla $watts watt verebilirler.'}\n\n'
      '“$omvormerVraag” altında setinizin kaç watt verebileceğini seçin. '
      'Çatınızda da panel mi var? O zaman bu yalnızca prize takılan paneller '
      'için geçerlidir, çatınız için değil.';
  @override
  String get infoBatterijTitel => 'Ev bataryası mı, prize takılan batarya mı?';
  @override
  String get infoBatterij =>
      'Ev bataryası: bir kurulumcunun bağladığı büyük bir batarya (çoğu zaman '
      '5 ila 15 kWh). Gün içindeki güneş enerjinizin çoğunu depolar.\n\n'
      'Prize takılan batarya: kendiniz prize taktığınız daha küçük bir batarya '
      '(çoğu zaman 1 ila 3\u00A0kWh). Genellikle en fazla 800 watt verir. Kaç watt\'a izin verildiği ülkeden ülkeye değişir.\n\n'
      'İkisi de olabilir. O zaman ikisini de seçin.\n\n'
      'Bu, uygulama için ne anlama gelir? Ev bataryasıyla zamanlama daha az '
      'önemlidir: batarya fazlayı zaten depolar. Yalnızca prize takılan '
      'bataryayla zamanlama yine işe yarar: çamaşır makinesi ısıtma sırasında '
      'yaklaşık 2.000 watt çeker, bataryanın verdiğinden çok daha fazla.\n\n'
      'Elektrik kesintisi mi? Batarya evinize ancak yedek güç bağlantısıyla kurulduysa elektrik verir. Kurulumu yapan firmaya sorun.';
  @override
  String get infoThuisTitel => 'Neden bu soru?';
  @override
  String get infoThuis =>
      'Cevabınız planı şöyle değiştirir:\n\n'
      '• Evet: uygulama her cihaz için en güneşli zamanı seçer. Cihazı '
      'kendiniz açarsınız ya da zamanlayıcıyı kullanırsınız.\n\n'
      '• Hayır: çamaşır ve bulaşık makinesi için bir zamanlayıcı ayarı önerilir, '
      'böylece siz dışarıdayken güneşle çalışırlar. Uygulama kurutma '
      'makinesini yalnızca evde olduğunuz zamana planlar: orada olmak daha '
      'güvenlidir. Akşam bildirimi, zamanlayıcıyı nasıl kuracağınızı bir '
      'gece önceden söyler.\n\n'
      '• Gün içinde buzdolabınız, modeminiz ve diğer cihazlarınız da güneş elektriğini kullanır. '
      'Böylece çamaşır makinesine daha az kalır. '
      'Evde biri varken bu tüketim daha yüksektir: uygulama yaklaşık 400\u00A0watt, kimse yokken 250\u00A0watt varsayar. '
      'Bu yüzden uygulama o zaman biraz daha temkinli planlar.';
  @override
  String get auto2Vraag => "Evde ikinci bir elektrikli aracı da şarj ediyor musunuz?";
  @override
  String get auto2ThuisVraag => "İkinci araç gün içinde ne zaman evde?";
  @override
  String get auto2Uitleg =>
      "İkinci araç, birincisi şarj olurken artan güneşi alır. Ucuz saatler ve bildirim birinci araç için kalır.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'İkinci araç: şarj akımını $amps\u00A0A olarak ayarlayın, $from ile $to arası. Çatınızdan yaklaşık $kwh\u00A0kWh.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "İkinci araç: yine de evde mi? O zaman $from ile $to arasında, $amps\u00A0A ile.";
  @override
  String auto2Niet({required bool today}) => today
      ? "İkinci araç: bugün birinci araçtan sonra çok az güneş kalıyor."
      : "İkinci araç: yarın birinci araçtan sonra çok az güneş kalacak.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Araç: şarj istasyonunuzu veya araç uygulamanızı $amps A (şarj akımı) olarak ayarlayın, $from ile $to arası. Çatınızdan yaklaşık $kwh kWh.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler
          ? 'Araç ve termosifon'
          : (car ? 'Elektrikli araç' : 'Termosifon');
  @override
  String get autoNiet =>
      'Araç: bugün yeterince güneş kalmadı. Size uygun olduğunda şarj edin.';
  @override
  String get autoVoorbij =>
      'Araç: bugünün güneşi bitti. Size uygun olduğunda şarj edin.';
  @override
  String get boilerVoet =>
      "Kışın sıcak su yetmiyor mu? Geceye ikinci bir zaman aralığı ekleyin. Termosifonu 60\u00A0°C'nin altına ayarlamayın.";
  @override
  String get autoVraag => 'Evde elektrikli araç şarj ediyor musunuz?';
  @override
  String get autoGeen => 'Hayır';
  @override
  String get auto1Fase => "Evet, tek fazlı (1\u00A0faz)";
  @override
  String get auto3Fasen => "Evet, üç fazlı (3\u00A0faz)";
  @override
  String get ampVraag =>
      "Aracınız faz başına kaç amperle şarj oluyor? Araç ve şarj istasyonundan düşük olanı seçin.";
  @override
  String get boilerVraag =>
      'Zaman saatli bir termosifonunuz ya da sıcak su tanklı bir ısı pompanız var mı?';
  @override
  String get boilerGeen =>
      "Hayır veya bilmiyorum";
  @override
  String get boilerElektrisch => 'Elektrikli termosifon';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Elektrikli rezistanslı güneş enerjili su ısıtıcı';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Kendi zaman programı olan ısı pompası (sıcak su)";
  @override
  String get ja => 'Evet';
  @override
  String get nee => 'Hayır';
  @override
  String get meldingKnop => 'Güneşli günlerde bana bildirim gönder';
  @override
  String get zonderMelding => 'Planımı göster';
  @override
  String get verder => 'İleri';
  @override
  String get terug => 'Geri';
  @override
  String get klaar => 'Bitti';

  @override
  String get instellingen => 'Ayarlar';
  @override
  String get meldingen => 'Bildirimler';
  @override
  String get ochtendmelding => 'Sabah bildirimi';
  @override
  String get tijdOchtendmelding => 'Sabah bildiriminin saati';
  @override
  String get tijdAvondmelding => 'Akşam bildiriminin saati';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('16:00 veya sonrası bir saat seçin. Bildirim gece yarısı kaybolur; plan sonra uygulamada.');
  @override
  String get avondmelding => 'Akşam bildirimi: yarının planı';
  @override
  String get privacyBronnen => 'Gizlilik ve kaynaklar';
  @override
  String get privacyTekst =>
      'Hesap gerekmez ve uygulama bize okuyabileceğimiz hiçbir şey göndermez. Bize yalnızca kendiniz gönderdiğiniz bir geri bildirim mesajı ulaşır.\n\nHava durumu için telefonunuz tahmini kendisi ister (Alman DWD gibi hava durumu servislerinin verileri). Tahmin kendi yeriniz içindir ve uygulama onu kendi güneş panelleriniz, çatınız ve cihazlarınızla birleştirir. Her ülkede uygulama önce Bunny.net\'teki (bir Avrupa şirketi) kendi hava durumu dosyalarımıza sorar. Konumunuz gizli kalsın diye telefonunuz oradan büyük bir bölgenin hava durumunu indirir. Telefonunuz bunun içinden kendi yerinizin tahminini, yaklaşık 10\u00A0km\'lik bir kareyi, kendisi seçer. Böylece kimse nerede yaşadığınızı öğrenmez ve tahmin yine de yereldir. Hava durumu dosyalarımızdan sonuç alınamazsa Android telefon Bright Sky\'a sorar. Bunun için konumunuzu yaklaşık 10\u00A0km\'lik bir alana yuvarlayarak gönderir. Her internet isteğinde olduğu gibi, sorulan hava durumu hizmeti IP adresinizi görür.\n\niPhone veya iPad\'de uygulama, her ülkede hava durumunu yalnızca Bunny.net\'teki kendi hava durumu dosyalarımızdan ister.\n\nEv halkınızı bağlamadığınız sürece tüm ayarlarınız telefonunuzda kalır. Ev halkınızı bağlarsanız, hangi cihazı ne zaman çalıştırdığınızın listesi şifrelenmiş olarak Bunny.net\'teki küçük betiğimizden geçer. Evinizin ayarları da (örneğin yeriniz, çatınız, cihazlarınız ve sözleşmeniz) şifrelenmiş olarak gider; böylece ev halkından biri bunları tek bir düğmeyle devralabilir. Bunların hiçbirini biz okuyamayız. Bugün “Zaten yapıldı” olarak işaretlediğiniz cihaz da gönderilir. Bu hiçbir zaman tasarruf sayılmaz.\n\nDinamik tarifede telefonunuz Bunny.net\'ten fiyat bölgenizin fiyat dosyasını da alır. Avustralya\'da (Batı Avustralya ve Kuzey Bölgesi hariç) bu, NEM bölgenizin dosyasıdır. Danimarka\'da dağıtım şirketinizi seçerseniz onun tarife dosyasını da alır. Yeriniz gönderilmez. Android dahil her istekte hizmet, her web sitesinde olduğu gibi IP adresinizi görür.';
  @override
  String get privacyTekstKoppelen =>
      "Bir sayaç, invertör veya batarya bağlarsanız telefonunuz onu yalnızca uygulama açıkken okur: çoğunlukla doğrudan kendi wifi ağınızda, birkaç markada ise orada kendiniz oluşturduğunuz bir anahtarla üreticinin hizmeti üzerinden. Bu anahtar yalnızca o üreticiye gider, bize gitmez. Ev halkınızı da bağlarsanız cihazın adresi (anahtarsız) ve ölçtükleri şifreli olarak gider.";
  @override
  String get privacyVerklaring => 'Gizlilik politikasının tamamı';
  @override
  String get ossLicenties => 'Açık kaynak lisansları';
  @override
  String get weerdataLicentie => 'Hava durumu verisi lisansı (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'SunMoment için bildirimler kapalı. Uygulama ayarlarından açın.';

  @override
  String klaarRond(String tijd) => 'eve geldiğinizde, saat $tijd civarında biter';

  @override
  String get gedaan => 'Başlatıldı';
  @override
  String get widgetMeerApparaten => 'Diğer cihazlar';
  @override
  String mijlpaal(int n) =>
      'Dönüm noktası: kendi güneşinizle $n. çalıştırmanız.';
  @override
  String zonweek(int n) => n == 0
      ? 'Bu hafta henüz kendi güneşinizle çalıştırma yok'
      : 'Bu hafta $n kez kendi güneşinizle';
  @override
  String get huisVol =>
      'Bu ev halkı dolu: en fazla 8 telefon olabilir. Bağlantısı kesilmemiş eski telefonlar 90 gün daha sayılır. Beklemek istemiyor musunuz? “$huisNieuweCode” düğmesine dokunun ve yeni kodu ev halkınıza gönderin.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Şu an ödeyemiyor musunuz? SunMoment'i ücretsiz kullanın.";
  @override
  String get gratisVragenTitel =>
      "SunMoment'i ücretsiz kullanın";
  @override
  String get gratisVragenUitleg =>
      "Para bir süre kısıtlı olsa bile herkes kendi güneşini ya da ucuz saatleri akıllıca kullanmayı hak eder. Kendi güneş elektriğinizden kendiniz kullandığınız her kWh, şebekeden almanız gerekmeyen bir kWh'dir. Bu yüzden SunMoment'i ücretsiz de kullanabilirsiniz. Hiçbir soru sorulmadan bu telefonda tüm özelliklere erişirsiniz.";
  @override
  String get gratisVragenUitleg2 =>
      "İleride durumunuz düzelirse istediğiniz zaman ($instellingen → $volledigTitel) satın alabilir ya da bahşiş bırakabilirsiniz. Böylece ödeyemeyen başkalarına da yardım etmiş olursunuz.";
  @override
  String get gratisVragenJa =>
      "Ücretsiz kullan";
  @override
  String get gratisGekozen =>
      "SunMoment'i ücretsiz kullanıyorsunuz. Aramızda olmanıza çok sevindik.";
  @override
  String get gratisGekozenKort =>
      "SunMoment'i ücretsiz kullanıyorsunuz.";
  @override
  String get tochKopen =>
      "Yine de satın al";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "SunMoment'i şimdi satın alabilir misiniz?";
  @override
  String get gratisVraagTekst =>
      "Bir süredir SunMoment'i ücretsiz kullanıyorsunuz. Şimdi ödeyebilir misiniz? Tek bir satın alma ile uygulamanın devam etmesine ve ödeyemeyenlere yardım edersiniz. Ücretsiz devam etmek de olur; o zaman hiçbir şey değişmez.";
  @override
  String get gratisDoorgaan =>
      "Ücretsiz devam et";
  @override
  String get nietMeerVragen =>
      "Bir daha sorma";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Hava: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Hava: KNMI ve Alman Meteoroloji Servisi (DWD)";
  @override
  String get knmiBron => "Kaynak: KNMI, CC BY 4.0, değiştirildi";
  @override
  String bronBewerkt(String bron) =>
      "Kaynak: $bron, değiştirildi";
  @override
  String weerKortVan(String namen) => 'Hava: $namen';
  @override
  String get dmiBron => "Kaynak: DMI, CC BY 4.0, değiştirildi";
  @override
  String get ecmwfBron =>
      'Bu hizmet, European Centre for Medium-Range Weather Forecasts (ECMWF) verilerine ve ürünlerine dayanır. Kaynak: www.ecmwf.int, lisans CC BY 4.0, SunMoment tarafından değiştirildi. ECMWF, verilerdeki hata veya eksikliklerden, verilerin erişilebilirliğinden ya da kullanımlarından doğan zararlardan sorumlu değildir.';
  @override
  String get noaaBron => "Kaynak: NOAA (HRRR), değiştirildi";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Markanızı seçin";
  @override
  String get koppelMerkNietInProef =>
      "Bu marka bu denemeye dahil değil. Uygulama onu okumaz. Bağlantıyı buradan kesin.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment bu markayı uzaktan geçici olarak kapattı. Uygulama bu cihazı şu an okumuyor. Marka yeniden açılınca okuma kendiliğinden sürer; bir şey yapmanız gerekmez.";
  @override
  String get koppelNieuwereVersie =>
      "Bu bağlantılar uygulamanın daha yeni bir sürümünden geliyor. Bunları değiştirmek için uygulamayı güncelleyin.";
  @override
  String get koppelModbusWaarschuwing =>
      "Modbus'ı açmadan önce bunu okuyun. Modbus'ın şifresi yoktur. Açıkken ev ağınızdaki her cihaz, bir misafirin cihazı veya virüslü bir cihaz da, invertörünüzü okuyabilir ve birçok modelde ayarlarını da değiştirebilir. Cihazınızda varsa “yalnızca okuma” seçeneğini seçin. Modeminizde bu cihaza port açmayın. Bir şarj istasyonu veya enerji yöneticisi zaten Modbus kullanıyorsa önce kurulumcunuza sorun. Bağlantıyı artık kullanmadığınızda Modbus'ı tekrar kapatın: SunMoment'te bağlantıyı kesmek bunu yapmaz. Emin değil misiniz? Kapalı bırakın; uygulama bağlantı olmadan da çalışır.";
  @override
  String get koppelModbusZelfAan =>
      "Kendim açacağım";
  @override
  String get koppelModbusUit =>
      "Artık kullanmadığınızda cihazınızda Modbus'ı tekrar kapatın.";
  @override
  String get koppelTesterMededeling =>
      "Bir deneme sürümünü test ediyorsunuz. Bu marka henüz gerçek bir cihazda denenmedi. Uygulama yalnızca ölçüm değerlerini okur ve hiçbir ayar göndermez. Cihazınızda bir şeyi açmanız gerekirse önce o adımdaki uyarıyı okuyun ve saklamak istemiyorsanız testten sonra tekrar kapatın. Bu test için asla bir şifreyi kapatmayın. Bir şey ters giderse veya emin değilseniz: durun ve bize e-posta gönderin. Katılım ücretsiz ve gönüllüdür; istediğiniz zaman bırakabilirsiniz.";
  @override
  String get koppelVerslagUitleg =>
      "“Test raporu gönder” ile Gala Apps'e şunları gönderirsiniz: marka, model, yazılım sürümü, port ve yuvarlanmış ölçüm değerleri. IP adresi ve seri numarası yok. Gönderdiğiniz ad ve e-posta adresini veya numarayı da görürüz. Bunu bağlantıyı iyileştirmek ve bir markanın gerçek bir cihazda çalıştığını kaydetmek için kullanırız. Mesajınızı en geç 12 ay sonra sileriz; raporu adınız ve adresiniz olmadan saklarız. Göndermek gönüllüdür; göndererek onay vermiş olursunuz. Geri çekmek veya sildirmek için: bize e-posta gönderin.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Markanız buna ne diyor?";
  @override
  String get timerMerkIntro =>
      "Okuduğumuz kılavuzlardan. Markanıza dokunun.";
  @override
  String timerMerkNaam(String naam) =>
      "Kılavuzda adı “$naam”.";
  @override
  String timerMerkKies(String keuze) =>
      "Uygulamada şunu seçin: “$keuze”.";
  @override
  String get timerMerkStapHalf =>
      "Bu makine yarım saatlik adımlarla ayarlanır.";
  @override
  String get timerMerkStapUur =>
      "Bu makine birer saatlik adımlarla ayarlanır.";
  @override
  String timerMerkMax(String uren) =>
      "En fazla $uren önceden ayarlayabilirsiniz.";
  @override
  String timerMerkMin(String uren) =>
      "En kısa süre $uren.";
  @override
  String get timerMerkBron =>
      "Bu bilgi markanın kılavuzundan veya yardım sayfasından alındı. Başka bir model farklı çalışabilir. O zaman makinenizin kılavuzuna bakın.";
  @override
  String get timerHulpMerkNiet =>
      "Markanız listede yok mu? Her marka farklı bir ad kullanır. Makinenizin kılavuzuna bakın.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Yalnızca evde biri varken";
  @override
  String get thuisAlleenUit =>
      "Siz evde değilken zamanlayıcıyla çalışabilir.";
  @override
  String get thuisAlleenAan =>
      "O zaman onu yalnızca evde biri varken planlarız. Evde olmadığınız bir günde, siz eve dönene kadar bekler.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: evden çıkmadan hemen önce açın. Güneş: ${approxPercent(pct)} (eve dönünce ${approxPercent(later)}). Yalnızca bu cihaz için güvenliyse.";
  @override
  String zodraThuis(String name) =>
      "$name: eve döner dönmez açın. Her geçen saat güneş azalır.";
  @override
  String get avondMaaktNietUit =>
      "Eve döndüğünüzde güneş neredeyse gitmiş olur. O zaman bir şeyi saat kaçta açtığınız fark etmez.";
  @override
  String get eerderWegHint =>
      "Evden daha erken mi çıkıyorsunuz? Bildirimin daha erken gelmesini seçin.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: bugün gündüz evde kimse yok."
      : "$names: yarın gündüz evde kimse olmayacak.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Yarın evde biri olacak ve güneş bekleniyor."
      : "${const ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'][weekday - 1]} evde biri olacak ve güneş bekleniyor.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "“$tegel” bölümüne göre ${const ['pazartesileri', 'salıları', 'çarşambaları', 'perşembeleri', 'cumaları', 'cumartesileri', 'pazarları'][weekday - 1]} gündüz evde biri var.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Hafta sonu evde misiniz? Bunu “$tegel” bölümünde ayarlayın. O zaman kurutma makinesini de o günlere planlarız."
      : "Hafta sonu evde misiniz? Bunu “$tegel” bölümünde ayarlayın. O zaman evde birinin olmasını bekleyenleri de o günlere planlarız.";
  @override
  String get weekendInstellen => "Hafta sonunu ayarla";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Prize takılan bataryanız saat $tijd civarında doluyor. Bundan sonra açtığınız cihazlar, aksi halde şebekeye gidecek güneş enerjisiyle çalışır.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Uygulamanın seçimi: prize takılan bataryanız ${kw == null ? '' : 'en fazla $kw kW ile şarj olup boşalır ve '}eviniz ihtiyaç duyduğunda ona elektrik verir. Hep aynı miktarı mı veriyor? O zaman dolduktan sonraki an daha da önemli.";
  @override
  String get accuStekkerGrootteVraag =>
      "Prize takılan bataryanız ne kadar büyük?";
  @override
  String get accuStekkerZonderGrootte =>
      "Boyut olmadan uygulama ne zaman dolacağını söyleyemez. Boyutu bataryanızın uygulamasında veya kılavuzunda bulursunuz.";
  @override
  String get accuStekkerHint =>
      "Boyutu girin, uygulama ne zaman dolacağını söylesin.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Prize takılan bataryanız olmadan hesaplandı. Bu yüzden burada tutar yok. Boyutunu $waar bölümünden girin.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Prize takılan bataryanızla tasarruf şöyle sayılır: eviniz, aynı çalıştırmanın olağan bir saatte ($van–$tot arasında bir başlangıç) yapılmasına göre şebekeden ne kadar az elektrik alıyorsa o kadar. Uygulama bunu yarım saatlik adımlarla, bataryanızla birlikte hesaplar.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Güneşli günlerde güneşiniz ve ucuz saatler çoğunlukla aynı zamanı gösterir: öğle saatlerini. Bu plan dinamik bir sözleşmede de size yardımcı olur.";
  @override
  String voorproefGeld(String money) =>
      "Tarifenizle bunun değeri yılda ${approx(money)}.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Tarifenizle bunun değeri $year yılından itibaren yılda ${approx(money)}.";
  @override
  String get voorproefZonderKosten =>
      "Şebekeye verilen elektrik için masraf ödüyor musunuz? Girerseniz uygulama bunu da hesaba katar.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'Her 5 günün 4\'ünde panelleriniz beklenenden en fazla ${percent(pct)} daha fazla ya da daha az üretti. Bunu girdiğiniz $dagen günden görebilirsiniz.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Evde elektrikli araç şarj ediyor musunuz, ya da termosifonunuz var mı? Bunlar çok elektrik kullanır. Uygulama size bunlar için en ucuz saatleri de söyler.'
      : boiler
      ? 'Evde elektrikli araç şarj ediyor musunuz, ya da termosifonunuz var mı? Bunlar çok elektrik kullanır. Uygulama bunları da güneşinize göre planlar.'
      : 'Evde elektrikli araç şarj ediyor musunuz? Uygulama size şarjın ne zaman en ucuz olduğunu da söyler.';
  @override
  String get grootTijdschakelaar =>
      'Saati bir kez ayarlarsınız. Bu saat önümüzdeki haftalar için uygundur.';
  @override
  String kanAltijdBij(String group) =>
      'İstediğiniz zaman $instellingen → $group bölümünden değiştirebilirsiniz.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Araç: $from ile $to arası $amps\u00A0A ile şarj edebilirsiniz.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Gününüz yükleniyor…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Yeniden denemek için ekranı aşağı çekin.";
  @override
  String get verouderdOnlineVervolg =>
      "Bir şey yapmanız gerekmiyor: yeni tahmin kendiliğinden gelecek. O zamana kadar plan daha az kesin.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Ayarlarınız okunamıyor";
  @override
  String get instellingenOnleesbaarTekst =>
      "Uygulama şu anda ayarlarınızı okuyamıyor. Yeniden deneyin. Olmuyor mu? O zaman uygulamayı baştan ayarlayın. Bize bir rapor da gönderebilirsiniz.";
  @override
  String get opnieuwInstellen =>
      "Baştan ayarla";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Korsika henüz kapsanmıyor. Orada şebekeye verdiğiniz elektrik için Fransa anakarasından farklı kurallar geçerli.';
  @override
  String get tariefBandUitleg =>
      'Uygulama tasarrufunuzu bu fiyatla değil, yukarıdaki ucuz saatler fiyatınızla hesaplar.';
  @override
  String get tariefBandLeeg =>
      'Yukarıya ucuz ve pahalı saatler için fiyatınızı girin.';
  @override
  String get tariefUurUitleg =>
      'kWh başına ortalama ne ödediğiniz, vergiler ve KDV dahil. Yani yalnızca borsa fiyatının üstüne eklenen kısım değil.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "$jaar yılı dahil hâlâ mahsuplaşmanız vardı. O zaman yaptıklarınız yalnızca şebekeye verme masrafı için sayılır."
      : "$jaar yılı dahil hâlâ mahsuplaşmanız vardı. O zaman yaptıklarınız parada sayılmaz.";
  @override
  String get koopPuntAuto => "Ucuz saatlerde araç şarjı";
  @override
  String get koopPuntKlein => "Güneş elektriğinizin şarj ve küçük cihazlar için ne zaman yettiği";
  @override
  String get proefNietGestartKort => "Ücretsiz deneme henüz başlamadı";
  @override
  String get proefWachtGoedkeuring =>
      "Ücretsiz deneme hâlâ onay bekliyor. Bu bir çocuğun hesabı mı? O zaman önce bir ebeveynin kendi cihazında onay vermesi gerekir. Bunun için hiçbir şey ödemezsiniz.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Bugün" : "Yarın"} $van–$tot arası borsa fiyatı sıfırın altında. Yine de başka bir zaman daha ucuz, çünkü o saatlerde şebeke ücretleri daha yüksek.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Borsa fiyatı şu an sıfırın altında, $tot saatine kadar. Yine de başka bir zaman daha ucuz, çünkü o saatlerde şebeke ücretleri daha yüksek.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "Almanya'da borsa fiyatı ${isToday ? "bugün" : "yarın"} $uren sıfırın altında.";
  @override
  String get deMeestalNl => "Hollanda'da da o zaman çoğunlukla böyledir.";
  @override
  String get deMeestalBe => "Belçika'da da o zaman çoğunlukla böyledir.";
  @override
  String get deAdviesDynamisch =>
      "Dinamik sözleşmenizle o saatlerde şebekeye elektrik vermemeniz daha iyi olur. Gerekirse invertörünüzü kendi uygulamasından kapatın. Büyük cihazları bu saatlerde çalıştırın.";
  @override
  String get deAdviesVast =>
      "Sabit fiyat veya mahsuplaşmayla hiçbir şey yapmanız gerekmez. Kendi güneş elektriğinizi kullanın.";
  @override
  String deGoedkoopst(String uren) =>
      "Alman fiyatına göre en ucuz üç saat $uren. Bunlar çoğunlukla sizin için de en ucuz saatlerdir.";
  @override
  String get deBron =>
      "Alman borsa fiyatına göre, kendi fiyatınıza göre değil. Kaynak: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Kaynak: Alman borsa fiyatı, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "Avusturya'da da borsa fiyatı o zaman sıfırın altına düşebilir.";
  @override
  String get deKanOokCh =>
      "İsviçre'de de borsa fiyatı o zaman sıfırın altına düşebilir.";
  @override
  String get deKanOokCz =>
      "Çekya'da da borsa fiyatı o zaman sıfırın altına düşebilir.";
  @override
  String get de51Nieuw =>
      "Yeni sistemler bu saatlerde şebekeye verilen elektrik için ödeme almayabilir. O saatlerde kendi güneş elektriğinizi kullanın veya depolayın.";
  @override
  String get de51Mogelijk =>
      "Sisteminiz 25 Şubat 2025'te veya daha sonra mı çalışmaya başladı? O zaman bu saatlerde şebekeye verdiğiniz elektrik için ödeme almayabilirsiniz. Kendi güneş elektriğinizi kullanın veya depolayın.";
  @override
  String get deNieuwVraag =>
      "Sistem 25 Şubat 2025'te veya daha sonra çalışmaya başladı";
  @override
  String get deNieuwUitleg =>
      "O zaman borsa fiyatının sıfırın altında olduğu saatlerde şebekeye verdiğiniz elektrik için ödeme almayabilirsiniz.";
  @override
  String de60Voorstel(String watt) =>
      "Öneri: gücün %60'ı, $watt. Akıllı sayacı olmayan yeni sistemler çoğu zaman daha fazlasını şebekeye veremez. Sizde farklıysa değiştirin.";
  @override
  String get deVanaf2027Vraag =>
      "Sistem 1 Ocak 2027'de veya daha sonra çalışmaya başladı";
  @override
  String get deVanaf2027Uitleg =>
      "O zaman çoğu zaman gücün %60'ı yerine en fazla %50'si şebekeye verilebilir.";
  @override
  String de50Voorstel(String watt) =>
      "Öneri: gücün %50'si, $watt. 2027'den itibaren çalışmaya başlayan sistemler, kontrol kutulu akıllı sayaç takılana kadar çoğu zaman daha fazlasını şebekeye veremez. Sizde farklıysa değiştirin.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Öneri: gücün %50'si, $watt. 2027'den itibaren çalışmaya başlayan 20\u00A0kWp ve üzeri sistemler, akıllı sayaçla bile çoğu zaman daha fazlasını şebekeye veremez. Sizde farklıysa değiştirin.";
  @override
  String get netUrenTitel =>
      "Ucuz şebeke saatleri (§ 14a, modül 3)";
  @override
  String get netUrenUitleg =>
      "Dağıtım şirketinizden ısı pompanız, şarj istasyonunuz veya ev bataryanız için zamana göre değişen bir şebeke ücretiniz var mı? Dağıtım şirketinizi seçin. Listede yoksa fiyat listesindeki ucuz saatleri girin.";
  @override
  String get netUrenOpRekening =>
      'Elektrik faturanızda “Netzbetreiber” kelimesine bakın. Tedarikçinizden farklı bir şirket olabilir.';
  @override
  String get netUrenZoek =>
      'Ada veya yere göre arayın';
  @override
  String get netUrenOmgeving =>
      'Çevrenizde';
  @override
  String get netUrenAlle =>
      'Tüm dağıtım şirketleri';
  @override
  String netUrenVanafDag(String datum) =>
      "Şebeke ücretinizin saate göre değişmeye başladığı tarih: $datum. Uygulama o zaman daha ucuz saatlere plan yapar.";
  @override
  String get netUrenZelf =>
      'Bu şirketin saatleri uygulamada yok. Fiyat listesinden kendiniz girin.';
  @override
  String get netUrenToevoegen =>
      "Saat ekleyin";
  @override
  String get netUrenGeen =>
      "Girilmedi";
  @override
  String get deAdviesEigenApp =>
      "Kendi fiyat uygulamanıza bakın; fiyat orada negatifse şebekeye elektrik vermemeniz daha iyi olur.";
  @override
  String get gbMeterOpGmt => 'Sayacım bütün yıl GMT saatinde kalır';
  @override
  String get gbWintertijdUren =>
      "Bazı sayaçlar yıl boyunca kış saatinde (GMT) kalır. O zaman yazın ucuz saatleriniz, saatinize göre bir saat geç başlar. Faturanıza bakın ya da tedarikçinize sorun.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Bataryanız güneşin verdiğinden daha yavaş şarj oluyor. Saat $tijd civarından itibaren güneş enerjinizin bir kısmı şebekeye gidiyor: cihazlarınız için iyi bir an.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Sıcak su: bu haftalarda güneş çok az. Isı pompanızın kendi programını izlemesine izin verin.";
  @override
  String get warmtepompBoilerVoet =>
      "Isı pompanızın suyu ara sıra daha çok ısıtan bir programı var mı (bir bakteri olan lejyonellaya karşı)? Açık bırakın.";
  @override
  String get boilerBalkonDal =>
      "Termosifon: balkon paneliniz termosifon için çok küçük. Ucuz saatlerinizde ısınmasına izin verin.";
  @override
  String get boilerBalkonEenPrijs =>
      "Termosifon: balkon paneliniz termosifon için çok küçük. Saat, faturanızı değiştirmez.";
  @override
  String get boilerBalkonNacht =>
      "Termosifon: balkon paneliniz termosifon için çok küçük. Gece ısınmasına izin verin.";
  @override
  String get uurEenheid => 'sa';
  @override
  String get ogMeldingSchatting =>
      "Bu bir tahmin: uygulama akünüzün ne kadar dolu olduğunu bilmiyor. Ne kadar dolu olduğuna bakın ve uygulamaya girin ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Bugün büyük cihazlara kalan: ${approxKwh(kwh)}.'
      : 'Yarın büyük cihazlara kalan: ${approxKwh(kwh)}.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Bekleyemiyorsa: akünüzü takip edin.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Yarın saat önemli değil';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Bataryanız yarın neredeyse hiç güneş almayacak.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Sözleşmenizde “dinamik” yazıyor mu ya da tedarikçinizin uygulaması saatlik ya da çeyrek saatlik fiyat gösteriyor mu? O zaman “$contractUur” seçeneğini seçin.";
  @override
  String get contractUurWel =>
      "Uygulama her gün bölgenizin saatlik fiyatlarını alır ve cihazlarınızın en ucuza ne zaman çalıştığını söyler.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "Telefonunuzun saati yanlış. Telefonun ayarlarından saati otomatik yapın, böylece uygulamadaki saatler doğru olur.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Akşam bildiriminiz son günlerde $n kez gelmedi. Bunun nedeni çoğu zaman telefonun pil tasarrufu için uygulamayı durdurmasıdır.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Bildirimler açıkken çalışır ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (makinenin saati henüz değişmedi mi? O zaman $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Açıklama: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Bu sayı önceki yerinize ait ve burada hesaba katılmıyor. Panellerinizin burada bir yılda ne ürettiğini öğrendiğinizde bunu girin.";
  @override
  String get wegVervangVraag =>
      "Bu seyahati zaten planladınız. Yenisiyle değiştirmek istiyor musunuz?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Planınız şu anda hazırlanamadı. Bunun nedeni internet bağlantınız değil. Tekrar deneyin.";
  @override
  String get autoNietMorgen =>
      "Araç: yarın şarj için yeterince güneş olmayacak. Size uygun olduğunda şarj edin.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Bataryanız: yarın akşam ${approxKwh(kwh)}${ochtend ? ', sabaha kadar yeter' : tot == null ? '' : ', ${approx(tot)} saatine kadar yeter'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: yarın akşam bataryanızdan, $tijd itibarıyla";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Yarın gün boyu düşük tarifeniz geçerli. Saat önemli değil.';
  @override
  String get frSeizoenUren =>
      'Fransa\'da ucuz saatleriniz yazın ve kışın farklı olabilir. Mevsim değiştiğinde faturanızdan kontrol edin (1 Nisan ve 1 Kasım).';
  @override
  String get landVraagPerioden =>
      'Faturanızda P1, P2 ve P3 için farklı bir kWh fiyatı var mı?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'bugün $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Gündüz/gece tarifesi";
  @override
  String get tariefTijdvakken => "Çok zamanlı tarife";
  @override
  String get tariefNachtLaag => "Çok ucuz gece tarifesi";
  @override
  String get tariefMiddag => "Ucuz öğle saatleri";
  @override
  String get tariefNetUren => "Saate göre şebeke tarifesi";
  @override
  String get salderenNaam => "net mahsuplaşma";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Kod kullan';
  @override
  String get huisTeGroot =>
      'Paylaşılacak çok fazla şey var. Ev halkınız bu telefondaki yeni çalıştırmaları şimdilik göremiyor. Daha sonra tekrar deneyin.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "Girdiğiniz doluluk (saat $tijd): yaklaşık $kwh\u00A0kWh. Uygulama o andan itibaren bununla hesaplar.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "Saat $tijd itibarıyla bağlı bataryanız yaklaşık $kwh\u00A0kWh gösteriyordu. Uygulama o andan itibaren bununla hesaplar.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Cihazlarınız için en iyi an: kendi güneşinizle veya ucuz saatlerde."
          : zon
              ? "Cihazlarınız için en iyi an: kendi güneşinizle."
              : "Cihazlarınız için en iyi an: ucuz saatlerde.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag bir yıkama güneşinizden ${approxKwh(kwhDag)} alabilir; ${isToday ? 'bugün' : 'yarın'} ise ${approxKwh(kwhNu)}. ${isToday ? 'Bugün' : 'Yarın'} cihazlarınız için iyi bir güneşli an yok; o gün muhtemelen var.";
  @override
  String get regelNaVensterZon =>
      "Artık günün en güneşli kısmına sığmıyor. Sonrasında güneş hâlâ programın büyük bir kısmını karşılıyor; ne kadar olduğu yukarıda yazıyor.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Ne zaman çalıştırmalı?";
  @override
  String get inAgendaBestand =>
      "Takvim dosyası olarak paylaş";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Bu karşılaştırma kendi sözleşmenizin biraz lehine çıkar: uygulama bu çalıştırmaları tam da o sözleşmenin ucuz saatlerine koydu.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Saatler evdeki saate göredir.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Koşullar veya gizlilik politikası değişti. Şurada yer alıyor: $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Ucuz saatlerinizi paylaşın (örneğin yazdırmak için)";
  @override
  String get koelkastTitel =>
      "Önümüzdeki 7 günün ucuz saatleri";
  @override
  String get koelkastVoet =>
      "Elektrik sözleşmenizin sabit saatleri. SunMoment ile.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Bugünün saatlik fiyatları eksik. İnternetinizi kontrol edin ve tekrar deneyin.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Önce ülkenizi seçin.";
  @override
  String get adStekkerTelt =>
      "Prize takılan paneller de sayılır.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Bulunduğunuz yerin hava durumu için. Adres yok, GPS yok: yakındaki bir yer yeterli.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Bir cihazı mı çalıştırıyorsunuz? “$timer” ya da “$aan” düğmesine dokunun. Böylece burada sayılır.';
  @override
  String get dagenWeerLanger =>
      'Günler şimdiden yeniden uzuyor.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Bu sayı önceki panellerinize ait ve şimdi hesaba katılmıyor. Şimdiki panellerinizin bir yılda ne ürettiğini öğrendiğinizde bunu girin.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Önceki çalıştırmalar da bugünkü fiyatlarınızla hesaplanır. Fiyatlarınız değişirse bu tutar da değişir.";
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
      'Cihazlar için ${isTomorrow ? 'yarını' : '${weekdagLang(weekday)} gününü'} '
      'bekleyin: o gün daha çok güneş var, yaklaşık $venster '
      '(${onzeker ? 'henüz belirsiz' : 'tahmin'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      '${isToday ? 'Önümüzdeki günlerde' : 'Yarından sonra'} hava muhtemelen '
      'belirgin şekilde daha güneşli olmayacak. Bekleyemiyorsanız en iyi '
      'şansınız ${isToday ? 'bugün' : 'yarın'} yaklaşık $venster '
      '(kısmen kendi güneşinizle).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      '${weekdagLang(weekday)} gününü bekleyin${onzeker ? ' (henüz belirsiz)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Cihazlarınız için en iyi gün: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Kaydedilemedi. Telefonunuz dolu mu? Biraz yer açın ve tekrar deneyin.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => '$van ile $tot arası';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Teşekkürler. Tahmin olduğu gibi kalıyor.";
  @override
  String get terugbetaaldBewaard => "Ayarlarınız ve kaydınız korunur.";
  @override
  String allesWissenBewaar(String knop) =>
      "Bu geri alınamaz. Verilerinizi saklamak mı istiyorsunuz? Önce “$knop” düğmesine dokunun.";
  @override
  String allesWissenHuizen(String namen) =>
      "Diğer evleriniz de silinir: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Bu telefon ev halkınızdan da ayrılır. Diğerleri kendi verilerini korur.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Bildirim almaya devam etmek ister misiniz? Buna dokunun veya uygulamayı açın. Aksi halde bildirimler kendiliğinden durur.";
  @override
  String get laatsteVoorStilLente =>
      "Ondan sonra, ilkbaharda güneş geri döndüğünde en fazla bir bildirim daha gelir.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Bataryalarınız ${percent(a)} ve ${percent(b)} dolu.";
  @override
  String get kanaalLopend =>
      "Süren çalıştırmalar";
  @override
  String get kanaalLopendUitleg =>
      "Bir cihaz çalışırken ne zaman biteceği";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam saat $tijd civarında biter";
  @override
  String get snelWanneerKort =>
      "Ne zaman?";
  @override
  String get snelWanneerLang =>
      "Çamaşır ne zaman?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Ayarlar → Pil → Uygulama başlatma → SunMoment → “Otomatik olarak yönet”i kapatın ve tüm anahtarları açın.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Ayarlar → Uygulamalar → SunMoment → Uygulamaların pil kullanımı → “Kısıtlanmamış”ı seçin.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Ayarlar → Pil → Güç tasarrufu ayarları → Uygulama pil yönetimi → SunMoment → “Arka plan etkinliğine izin ver”i açın.',
  ];
  @override
  List<String> get hulpVivo => const [
    'SunMoment simgesine basılı tutun → Uygulama bilgileri → Pil → Pil optimizasyonu → “Optimize edilmemiş”i seçin.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Neler yapabilirsiniz";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Fiyatınızı ucuz saatleri olan bir teklifle kendi rakamlarınızla karşılaştırın.";
  @override
  String get eenPrijsTipsUitleg =>
      "Daha az elektrik kullanmanın yolları, kaynağıyla birlikte.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Yalnızca bir deneme: ayarlarınız olduğu gibi kalır.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "Uygulama bu dosyayı okuyamıyor. SunMoment'in oluşturduğu bir dosya seçin (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Pazar: haftanın en iyi çamaşır günü";
  @override
  String get weekKeuzeUitleg =>
      "Pazar akşamı tek bir bildirim, yalnızca bir gün açıkça daha güneşliyse.";
  @override
  String get kanaalOverzicht =>
      "Özetler";
  @override
  String get kanaalOverzichtUitleg =>
      "Pazar akşamı haftanın en iyi çamaşır günü, ayın 1'inde de kendi güneşinizle geçen ayınız";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Dün: beklenen $verwacht, gerçek $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Dün uygulama $verwacht bekliyordu. Panellerinizin gerçekte ne ürettiğini bilmiyor.";
  @override
  String get recordSindsBegin =>
      "Tahmine göre uygulamayı kullanmaya başladığınızdan beri en güneşli gün.";
  @override
  String recordSinds(String datum) =>
      "Tahmine göre $datum tarihinden beri en güneşli gün.";
  @override
  String get prijsMeldingSchakelaar =>
      "Fiyat düşükken bildirim";
  @override
  String get prijsMeldingUitleg =>
      "Günde en fazla bir, yalnızca gündüz.";
  @override
  String get prijsMeldingNegatief =>
      "Borsa fiyatı 0'ın altında";
  @override
  String prijsMeldingOnder(String grens) =>
      "Fiyatınız $grens altında";
  @override
  String get prijsMeldingEigenPrijs =>
      "Kendi kWh fiyatınızı girin, böylece kendi sınırınızı da seçebilirsiniz.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Borsa fiyatı 0'ın altında: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "O zaman ne ödeyeceğiniz sözleşmenize bağlıdır.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Düşük fiyat: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Fiyatınız o zaman kWh başına $grens altında, kendi vergileriniz ve marjınızla.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Telefonunuz sayacınızın anahtarını şu an kaydedemedi. Biraz sonra tekrar deneyin.";
  @override
  String get nietBewaard =>
      "Telefonunuz bunu şu an kaydedemedi. Biraz sonra tekrar deneyin.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Bataryanız bugün neredeyse hiç güneş almıyor.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Oldu: panelleriniz şu an $kw\u00A0kW veriyor.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Kontrol: uygulamadaki kurallar hâlâ doğru mu? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Kontrol: bağlanabilen hangi markalar geçici olarak kapalı? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Yaşadığınız yerdeki kurallar";
  @override
  String get regelsUitleg =>
      "Bu kurallar bulunduğunuz yer için geçerlidir. Her kuralda kaynağı ve ne zaman kontrol ettiğimizi görürsünüz.";
  @override
  String get regelsGeen =>
      "Uygulamanın bulunduğunuz yer için kendi kuralları yok. Sizin girdiklerinizle hesaplar.";
  @override
  String get regelsVerouderd =>
      "Bulunduğunuz yer için bazı kurallar uzun zamandır kontrol edilmedi. Uygulamayı güncelledikten sonra yeniden görünürler.";
  @override
  String get regelBesparing =>
      "Kendi güneşinizden bir kWh ne kazandırır";
  @override
  String get regelRegeling =>
      "Şebekeye verme düzenlemesi";
  @override
  String get regelOudeRegeling =>
      "Eski şebekeye verme düzenlemesi";
  @override
  String get regelPiek =>
      "En yüksek tüketiminize göre şebeke ücreti";
  @override
  String get regelSpitsuren =>
      "Şebekede yoğun saatler";
  @override
  String get regelStekker =>
      "Prize takılan güneş panelleri";
  @override
  String get regelFeestdagen =>
      "Ucuz tarifeli resmi tatiller";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "Bu yılın listesi henüz yayımlanmadı. O zamana kadar uygulama resmi tatili normal bir iş günü sayar.";
  @override
  String regelTarief(String naam) =>
      "Tarife $naam";
  @override
  String regelNagekeken(String datum) =>
      "Kontrol tarihi: $datum";
  @override
  String get regelStatusGeldt =>
      'Şu an geçerli';
  @override
  String get regelStatusBesloten =>
      'Karar verildi, henüz geçerli değil';
  @override
  String regelVanaf(String datum) =>
      "Geçerlilik başlangıcı: $datum";
  @override
  String get regelKloptNiet =>
      "Bu doğru değil mi?";
  @override
  String regelFeedback(String id) =>
      "$id kuralı doğru değil.\nNe farklı?\nResmi kaynağı biliyor musunuz? Bağlantıyı buraya ekleyin:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Sayacınızın önerilen saatlerde ölçtüğü: kendi güneşinizden $kwh.";
  @override
  String get gemetenAlleenOpen =>
      "Yalnızca Bugün ekranı açıkken ölçüldü. Yukarıdaki tahmin tüm saatleri sayar.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Bir haftadır güneş az. Güneşli bir gün gelince onu burada görürsünüz.";
  @override
  String stekkerMinderDan(int watts) =>
      "Burada setiniz toplamda $watts\u00A0watt'tan az vermelidir.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Telefonunuz sayacınızın anahtarını şu an okuyamadı. Biraz sonra tekrar deneyin: bağlantı olduğu gibi kalıyor.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Burada paneller fişle prize takılamaz. Onları yalnızca yetkili bir elektrikçi sabit olarak bağlayabilir.";
  @override
  String get stekkerRegelsOnbekend =>
      "Ülkenizdeki balkon güneş seti kurallarını bilmiyoruz. Kaç watt'a izin verildiği ve seti prize kendiniz takıp takamayacağınız ülkeden ülkeye değişir. Bağlamadan önce yerel kuralları kontrol edin.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Shelly'nizde şifre var mı? O zaman uygulama onu şimdilik okuyamaz. Yine de şifreyi kaldırmayın.";
  @override
  String get koppelStapHuawei =>
      "Kurulumcunuzdan Huawei dongle veya invertörünüzde Modbus TCP'yi açmasını isteyin. Uygulama yalnızca okur.";
  @override
  String get koppelStapSungrow =>
      "Kurulumcunuzdan Sungrow WiNet-S'inizde Modbus TCP'yi açmasını isteyin veya invertörün LAN portunu kullanın. IP adresini buraya yazın.";
  @override
  String get koppelStapOpenDtu =>
      "OpenDTU güvenlik ayarlarında şifresiz okumayı açık bırakın.";
  @override
  String get koppelStapApsystems =>
      "AP EasyPower uygulamasında yerel modu açın. Uygulama 8050 numaralı porttan okur.";
  @override
  String get koppelStapMarstek =>
      "Marstek uygulamasında Open API'yi açın. Olmazsa Marstek desteğine sorun. Bataryanızın IP adresini buraya yazın.";
  @override
  String get koppelStapHomey =>
      "Homey uygulamasında Energy Dongle ayarlarından yerel API'yi açın. IP adresi de orada görünür. Uygulama yalnızca Hollanda ve Belçika'daki gibi şifrelemesiz bir sayacı okur.";
  @override
  String get koppelStapSparky =>
      "Yerel API, 95 sürümlü yazılımdan itibaren açıktır (Flint: 105). Chargee uygulamasında kontrol edebilirsiniz: Profile → My House → Local API. Uygulama yalnızca Hollanda ve Belçika'daki gibi şifrelemesiz bir sayacı okur.";
  @override
  String get koppelStapSmartGateways =>
      "Ağ geçidini Smart Gateways kılavuzunda anlatıldığı gibi wifi ağınıza bağlayın. Ağ geçidinin IP adresini buraya yazın; modeminizde bulabilirsiniz. Uygulama 82 numaralı portu okur.";
  @override
  String get koppelStapEcoTracker =>
      "EcoTracker cihazınızın IP adresini buraya yazın; modeminizde bulabilirsiniz. Bağlantı yok mu? everHome uygulamasında Lokaler HTTP-Server seçeneğinin açık olduğunu kontrol edin.";
  @override
  String get aqKoppelStapAdres =>
      "Bu cihazın IP adresini buraya yazın; modeminizde bulabilirsiniz. Uygulama yalnızca okur.";
  @override
  String get aqKoppelStapGoEController =>
      "go-e uygulamasında Controller'ınızın yerel HTTP API v2'sini açın. Controller'ın IP adresini buraya yazın. Uygulama yalnızca şebekeyi ve panelleri okur.";
  @override
  String get aqKoppelStapSmartEvse =>
      "SmartEVSE'nizin IP adresini yazın. Uygulama, menüde EV METER adlı sayacı okur; Disabled ise okunacak güç yoktur.";
  @override
  String aqKoppelMenu(String pad) =>
      "Üreticinin menüsünde: $pad. Başka bir dilde adı farklı olabilir.";
  @override
  String get koppelStapEvcc =>
      "evcc'nin çalıştığı cihazın IP adresini buraya yazın; modeminizde bulabilirsiniz. Uygulama evcc'den ev bataryanızı, panellerinizi ve şarj istasyonunuzun şu anda ne şarj ettiğini okur, port 7070. Hiçbir şeyi kontrol etmez. evcc'nin bir şebeke sayacı varsa, uygulama onun ölçtüğünü de okur.";
  @override
  String get koppelStapIammeter =>
      "IAMMETER'inizi wifi ağınıza bağlayın. IP adresini buraya yazın; modeminizde bulabilirsiniz. Uygulama yalnızca gücü okur, IAMMETER bulutu olmadan.";
  @override
  String get koppelStapIotawatt =>
      "IoTaWatt'ta şebeke bağlantınızın serisine Grid, panellerinizinkine Solar adını verin. Uygulamanın şebekeye ne zaman verdiğinizi görmesi için Grid'de “Allow negative values” seçeneğini açın. IoTaWatt'ınızda şifre var mı? O zaman uygulama onu şimdilik okuyamaz. Şifreyi açık bırakın.";
  @override
  String get koppelStapEchonet =>
      "HEMS kontrol cihazınızın, ev bataryanızın veya invertörünüzün IP adresini buraya yazın; modeminizde bulabilirsiniz. Uygulama ECHONET Lite üzerinden panellerinizin, ev bataryanızın ve sayacınızın şu anda ne yaptığını sorar. Hiçbir şeyi kontrol etmez.";
  @override
  String get koppelStapAmsReader =>
      "AMS reader cihazınıza modeminizde sabit bir adres verin ve bu IP adresini buraya yazın. Uygulama gücü doğrudan okuyucudan okur, bulut olmadan. Okuyucudaki parola açık kalabilir.";
  @override
  String get koppelShellyKanalen =>
      "Tüm kanalları topla";
  @override
  String get koppelShellyKanalenHulp =>
      "Shelly cihazınızda birden fazla kanal var. Birlikte tüm evi mi ölçüyorlar? Bunu açın. Bir kanal yalnızca panelleri veya tek bir cihazı mı ölçüyor? Kapalı bırakın.";
  @override
  String get koppelTekenOm =>
      "Artı ve eksiyi değiştir";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Satın alma Apple hesabınıza bağlıdır. Ev halkınızdan kendi hesabı olan biri, uygulamayı kendi hesabıyla satın alır.";
  @override
  String get koopAccountGoogle =>
      "Satın alma Google hesabınıza bağlıdır. Ev halkınızdan kendi hesabı olan biri, uygulamayı kendi hesabıyla satın alır.";
  @override
  String get geldTerugIos =>
      "Memnun kalmadınız mı? Paranızı Apple'dan geri isteyebilirsiniz: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Deneme henüz başlamadı · SunMoment\'i açın';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Sayacınızı veya invertörünüzü bağlayın (beta)';
  @override
  String get koppelProefUitleg =>
      'Yeni: uygulama yalnızca okur, kendi wifi\'nizde. Bir test raporu bize yardımcı olur.';
  @override
  String get koppelStuurVerslag =>
      'Test raporu gönder';
  @override
  String get koppelVerslagVraag =>
      'Oldu. Bize yardım etmek ister misiniz? Kısa test raporunu gönderin. İçinde adres veya seri numarası yok.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (tahmini)';
  @override
  String get heleDagUren => 'bütün gün';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Elektriğiniz belirli saatlerde daha ucuz. Uygulama olmadan bir cihaz çoğu zaman bu ucuz saatlerde çalışır. Bu yüzden burada tutar yok. $instellingen → $stroomEnPrijs bölümünde saatlerinizin kWh başına fiyatlarını girin; uygulama tutarı o zaman hesaplar.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Paneller kar altında";
  @override
  String get sneeuwUitleg =>
      "Uygulama bugün güneşe güvenmez. Uygulama, panellerinizin ne kadar ürettiğini öğrenirken bu günü dışarıda bırakır.";
  @override
  String get sneeuwGezet =>
      "Paneller kar altında: uygulama bugün güneşe güvenmez.";
  @override
  String get buurDelen => "Panelli bir komşunuza anlatın";
  @override
  String get buurTekst =>
      "SunMoment, çamaşır ve bulaşık makinesini kendi güneş elektriğinizle en iyi ne zaman çalıştıracağınızı söyler.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Şu an $kw\u00A0kW fazlanız var.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Geçen hafta: $n kez kendi güneşinizle.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Sayaç";
  @override
  String get koppelGroepOmvormer =>
      "İnvertör";
  @override
  String get koppelGroepBatterij =>
      "Batarya";
  @override
  String get koppelBatterijViaOmvormer =>
      "Bataryanız invertöre mi bağlı (örneğin BYD)? O zaman invertörü bağlayın. Bataryayı da gösterir.";
  @override
  String get koppelIpNakijken =>
      "IP adresinin doğru olup olmadığına da bakın. Modeminizde veya cihazın uygulamasında bulabilirsiniz.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Yanıt vermiyor, oysa diğer cihazınız yanıt veriyor. Açık mı, yoksa modeminiz ona başka bir IP adresi mi verdi?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Dikkat: cihazın kendi saatine göre bu ölçüm $tijd zamanına ait. Cihaz hâlâ veri alıyor mu ve saati doğru mu?";
  @override
  String get koppelPoortDicht =>
      "Cihaz orada ama uygulamayı içeri almıyor. Bağlantı büyük olasılıkla hâlâ kapalı.";
  @override
  String get koppelNacht =>
      "Şu an hava karanlık. Bazı invertörler o zaman uyur ve yanıt vermez. Gündüz yeniden deneyin.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Yeni API (v2) kullanan bir P1 sayacı için. Dene'ye dokunun. Uygulama isteyince P1 sayacınızın düğmesine basın.";
  @override
  String get koppelDrukKnop =>
      "Şimdi P1 sayacınızın düğmesine kısaca basın. Uygulama bekliyor.";
  @override
  String get koppelKnopTeLaat =>
      "Düğmeye basılmadı. Dene'ye yeniden dokunun.";
  @override
  String get koppelCertFout =>
      "Bu cihaz gerçek bir HomeWizard sayacı olduğunu kanıtlayamıyor. Uygulama onunla konuşmuyor.";
  @override
  String get koppelSleutelWeg =>
      "Uygulama artık sayacınızı okuyamıyor. Dene'ye dokunun ve düğmeye yeniden basın.";
  @override
  String get koppelStapKostal =>
      "Kurulumcunuzdan KOSTAL invertörünüzde Modbus/SunSpec (TCP) özelliğini açmasını isteyin. IP adresini buraya yazın.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Satın alma hakkında daha fazla";
  @override
  String get liveMinderZon =>
      "Panelleriniz şu an beklenenden az üretiyor.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "İnvertörünüz bir arıza bildiriyor. Kendi uygulamasına bakın veya kurulumcunuzu arayın.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Bir ev bataryası ne sağlardı?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "$size\u00A0kWh'lik bir bataryayla: önümüzdeki $n gün boyunca eviniz için bataryadan günde yaklaşık ${oneOrRange(low, high)}\u00A0kWh.";
  @override
  String get batterijCheckGeen =>
      "Önümüzdeki günlerde bir bataryayı şarj edecek kadar güneş artmıyor.";
  @override
  String get batterijCheckUitleg =>
      "Hava tahmini ve uygulamanın hesapladığı tüketimden bir tahmin (%90 kullanılabilir, %89 verim). Satın alma tavsiyesi değildir ve geri ödeme süresi hakkında bir şey söylemez.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Kilometreden";
  @override
  String get autoKmVeld =>
      "İki şarj arasındaki kilometre";
  @override
  String get autoVerbruikVeld =>
      "Aracınızın tüketimi (100\u00A0km'de kWh, aracın ekranında yazar)";
  @override
  String get autoTweeAutos =>
      "Tek şarj istasyonunda iki araç mı var? İkisinin şarj ettiğini toplayın.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Bir gün böyle görünür (örnek)";
  @override
  String get voorbeeldLabel =>
      "Örnek, sizin eviniz değil";
  @override
  String voorbeeldDag(String from, String to) =>
      "Güneşli bir gün. Cihazlarınız için en iyi zaman $from ile $to arası.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: $at saatinde açın";
  @override
  String get voorbeeldUitleg =>
      "Bugün ekranı böyle görünür. Kurulumdan sonra uygulama sizin yeriniz, panelleriniz ve cihazlarınızla hesaplar. Tutarlar yalnızca kendi bilgilerinizle görünür.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Akıllı priz (Shelly)";
  @override
  String get stekkerUitleg =>
      "Kendi wifi ağınızdaki bir Shelly prizle cihazı açın. Yalnızca düğmeye bastığınızda, asla kendiliğinden değil. Kurutma makinesi için değil. Bir cihazı yalnızca güvenliyse çalıştırın. Yalnızca elektrik kesintisinden sonra seçilmiş programa kendiliğinden devam eden bir cihazla çalışır. Önce bunu deneyin.";
  @override
  String stekkerAdres(String name) =>
      "$name için prizin adresi";
  @override
  String get stekkerKnop =>
      "Prizden aç";
  @override
  String get stekkerFout =>
      "Priz yanıt vermedi. Cihazı kendiniz açın.";
  @override
  String get stekkerWachtwoord =>
      "Prizin şifresi (yalnızca bir şifre belirlediyseniz)";
  @override
  String get stekkerFoutWachtwoord =>
      "Priz bir şifre istiyor veya şifre yanlış. Cihazı kendiniz açın.";
  @override
  String get stekkerFoutGeweigerd =>
      "Priz açılmayı reddediyor: kendini korumaya aldı (aşırı güç, aşırı ısınma veya voltaj hatası). Cihaz açık değil.";
  @override
  String stekkerTimer(int minutes) =>
      "Priz açık, ancak prizdeki bir zamanlayıcı onu $minutes dk sonra kendiliğinden kapatacak. Programınız daha uzun sürüyorsa bu zamanlayıcıyı Shelly uygulamasından kapatın.";
  @override
  String get stekkerFoutHttps =>
      "Bu priz yalnızca güvenli bağlantıyla konuşuyor (yeni Shelly'ler gibi HTTPS). Uygulama bunu iPhone ve iPad'de henüz yapamıyor. Cihazı kendiniz açın.";
  @override
  String get stekkerFoutAnder =>
      "Bu adreste öncekinden farklı bir cihaz yanıt veriyor. Hiçbir şey açılmadı. Yeni prizinizse adresi yeniden girin.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Başka bir SunSpec invertör";
  @override
  String get koppelStapSma =>
      "Kurulumcunuzdan SMA invertörünüzde Modbus'ı açmasını isteyin. Ondan sonra uygulama şifresiz okur. IP adresini buraya yazın.";
  @override
  String get koppelStapSolarEdge =>
      "Kurulumcunuzdan SolarEdge invertörünüzde Modbus TCP'yi açmasını isteyin; bu yalnızca ağ kablosuyla çalışır. Aynı anda yalnızca bir cihaz bağlanabilir. Uygulama 1502 ve 502 numaralı portları kendisi dener.";
  @override
  String get koppelStapSunSpec =>
      "Kurulumcunuzdan Modbus TCP'yi (SunSpec) açmasını isteyin. Uygulamanın yalnızca okuduğunu söyleyin.";
  @override
  String get koppelStapVictron =>
      "Victron GX ekranında: Settings → Integrations → Modbus TCP Server → açık. Seçebiliyorsanız yalnızca okuma seçeneğini seçin.";
  @override
  String get koppelStapZendure =>
      "Zendure uygulamasında HEMS ekleyin ve sonra yeniden kapatın. Böylece yerel API açılır.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Oldu: bataryanız şu an ${percent(pct)} dolu.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Bataryanız $tijd civarında dolacak; cihazlarınızı ondan sonra açın.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Sayacınızı veya invertörünüzü bağlayın";
  @override
  String get koppelIntro =>
      "Wifi'nizde akıllı sayaç veya invertör mü var? O zaman uygulama şu an gerçekten ne ürettiğinizi gösterir. Yalnızca okuma, yalnızca evde.";
  @override
  String get koppelZoeken =>
      "Wifi'nizde kendini bildiren sayaçlar aranıyor…";
  @override
  String get koppelZoekOpnieuw =>
      "Yeniden ara";
  @override
  String get koppelNietsGevonden =>
      "Wifi'nizde kendini bildiren sayaç yok. Çoğu marka bunu yapmaz: aşağıdan markanızı seçin.";
  @override
  String get koppelKiesMerk =>
      "Ya da markanızı seçin";
  @override
  String get koppelIpAdres =>
      "IP adresi";
  @override
  String get koppelIpHulp =>
      "Modeminizin uygulamasında veya cihazın küçük ekranında bulursunuz. Şuna benzer: 192.168.1.23.";
  @override
  String get koppelTest =>
      "Dene";
  @override
  String get koppelBewaar =>
      "Kaydet";
  @override
  String get koppelOntkoppel =>
      "Bağlantıyı kes";
  @override
  String koppelLaatstGezien(String tijd) =>
      "son görülme $tijd";
  @override
  String get koppelNogNietGezien =>
      "henüz görülmedi";
  @override
  String koppelGeluktTerug(String kw) =>
      "Oldu: sayacınız şu an şebekeye $kw\u00A0kW verdiğini söylüyor.";
  @override
  String get koppelStapHomeAssistant =>
      "Home Assistant'ta profiliniz → Güvenlik altında uzun ömürlü bir erişim token'ı oluşturun ve aşağıya yapıştırın. Home Assistant'ınızın IP adresini yazın (port 8123). Uygulama şebekeyi, panelleri ve bataryayı Enerji panonuzun bildiği gibi okur. En iyisi bunun için yönetici hakları olmayan ayrı bir kullanıcı oluşturun.";
  @override
  String get koppelStapYouless =>
      "YouLess'inizin IP adresini yazın; modeminizde bulabilirsiniz. Uygulama gücü bulut olmadan doğrudan YouLess'ten okur. Şifresi mi var? O zaman uygulama onu okuyamaz, çünkü giriş yapmaz. Şifreyi açık bırakın.";
  @override
  String get koppelStapEsphome =>
      "SlimmeLezer'inizin veya başka bir ESPHome P1 okuyucunuzun IP adresini yazın. ESPHome web sunucusu açık olmalı; SlimmeLezer'de varsayılan olarak açıktır. Uygulama yalnızca gücü okur.";
  @override
  String get koppelStapPowerfox =>
      "poweropti'nizin IP adresini, aşağıya da etiketteki cihaz kimliğini yazın. Yerel bağlantı yalnızca ücretli powerfox PRO hizmeti ve v2.02.07 veya daha yeni yazılımla çalışır.";
  @override
  String get koppelStapWattwaechter =>
      "WattWächter'inizin IP adresini yazın. API güvenliğini açtınız mı? O zaman Einstellungen → API-Sicherheit bölümündeki okuma token'ını aşağıya yapıştırın. Güç göstermiyorsa önce sayacınızın PIN kilidini açın.";
  @override
  String get koppelStapSmaMeter =>
      "SMA Energy Meter veya Sunny Home Manager'ınızın IP adresini yazın. Sayaç ölçümlerini ağınıza kendisi gönderir; modeminiz multicast'e izin vermelidir.";
  @override
  String get koppelStapFritz =>
      "FRITZ!Box'ınızın IP adresini (genellikle 192.168.178.1) ve Smart Home yetkisi olan bir FRITZ!Box kullanıcısını yazın; en iyisi bunun için ayrı bir kullanıcı oluşturun. Uygulama yalnızca FRITZ!Smart Energy 250'nizin ölçtüğünü okur.";
  @override
  String get koppelStapTasmota =>
      "Tasmota cihazınızın IP adresini yazın. Akıllı priz için Değer alanını boş bırakın. Sayacınızdaki bir IR okuyucu için betiğinizdeki adı yazın, örneğin SML.Power_curr. Web şifresi varsa onu girin.";
  @override
  String get koppelStapGoodwe =>
      "SEMS+ uygulamasında Modbus TCP'yi açın; bunun için invertörünüz internete bağlı olmalıdır. Olmazsa kurulumcunuza sorun. İnvertörünüzün IP adresini buraya yazın. Uygulama yalnızca okur.";
  @override
  String get koppelStapAnker =>
      "Anker uygulamasında üçüncü taraf ayarlarında (Three-Party Control) Modbus TCP'yi açın. Solarbank veya Smart Meter'ınızın IP adresini buraya yazın. Solarbank Max, XE ve 4 E5000 Pro ile çalışır, Solarbank 1, 2 veya 3 ile çalışmaz.";
  @override
  String get koppelStapPeblar =>
      "Peblar'ınızın web sayfasında gelişmiş ayarlarda yerel API için bir token oluşturun ve aşağıya yapıştırın. Şarj istasyonunun IP adresini buraya yazın. Yazılım 1.6 veya daha yeni olmalı.";
  @override
  String get koppelStapGoE =>
      "go-e uygulamasında yerel HTTP API v2'yi açın. Şarj istasyonunuzun IP adresini buraya yazın. Uygulama yalnızca arabanın şarj olup olmadığını ve ne kadar hızlı şarj olduğunu okur.";
  @override
  String get koppelStapNrgkick =>
      "NRGkick uygulamasında yerel API'yi açın. IP adresini buraya yazın. API için bir kullanıcı adı ve şifre belirlediyseniz onları girin.";
  @override
  String get koppelStapKebaP30 =>
      "Kurulumcunuzdan şarj istasyonunun içindeki DSW1.3 DIP anahtarıyla UDP arayüzünü açmasını isteyin. IP adresini buraya yazın. Aynı anda Modbus kullanmayın.";
  @override
  String get koppelStapKebaP40 =>
      "KEBA eMobility uygulamasında Modbus TCP'yi açın. Şarj istasyonunuzun IP adresini buraya yazın. Aynı anda UDP arayüzünü kullanmayın.";
  @override
  String get koppelStapCfos =>
      "cFos Power Brain'inizin IP adresini yazın. Web sayfasında şifre varsa kullanıcıyı ve şifreyi girin.";
  @override
  String get koppelStapWarp =>
      "WARP şarj istasyonunuzun IP adresini yazın. Uygulama yerleşik sayacını okur; sayacı olmayan bir WARP güç bilgisi vermez.";
  @override
  String get koppelStapSessy =>
      "Sessy'nizin IP adresini ve dongle üzerinde yazan kullanıcı adı ile şifreyi girin. Uygulama bataryanın doluluğunu ve gücünü okur.";
  @override
  String get koppelStapSessyP1 =>
      "Sessy P1 dongle'ınızın IP adresini ve dongle üzerinde yazan kullanıcı adı ile şifreyi girin. Uygulama şebekeden ne çektiğinizi ve şebekeye ne verdiğinizi okur.";
  @override
  String get koppelStapFenecon =>
      "FEMS'inizin IP adresini yazın. Okuma arayüzü FEMS ile birlikte gelir. Misafir şifresini değiştirdiniz mi? O zaman yenisini aşağıya girin.";
  @override
  String get koppelStapIndevolt =>
      "Indevolt uygulamasında yerel arayüzü (HTTP) açın. Bataryanızın IP adresini buraya yazın.";
  @override
  String get koppelStapEcoflow =>
      "EcoFlow STREAM'iniz için Modbus TCP'yi EcoFlow'un anlattığı gibi açın. Sisteminizin ana ünitesinin IP adresini buraya yazın. Uygulama yalnızca okur.";
  @override
  String get koppelStapBluetti =>
      "BLUETTI'nizin web sayfasında Modbus TCP'yi açın. IP adresini buraya yazın. Uygulama yalnızca okur.";
  @override
  String get koppelStapBluettiMeter =>
      "BLUETTI S Meter'ınızın web sayfasında Modbus TCP'yi açın. IP adresini buraya yazın. Uygulama yalnızca okur.";
  @override
  String get koppelStapHomevolt =>
      "Tibber desteğinden Homevolt'unuzun yerel arayüzünü açmasını isteyin. Ardından Homevolt'unuzun IP adresini ve web sayfası şifresini buraya yazın.";
  @override
  String get koppelWaaromInstallateur =>
      "Neden kurulumcunuz aracılığıyla?";
  @override
  String get koppelWaaromZo =>
      "Bu neden gerekli?";
  @override
  String get koppelWaaromSma =>
      "SMA'da Modbus fabrikadan kapalı gelir. Yalnızca kurulumcu girişiyle, şebeke ayarlarıyla aynı menüden açılabilir; SMA bu ayarları ayrıca Grid Guard koduyla korur. Bu yüzden bunu kurulumcunuz yapar. Ardından uygulama şifresiz okur.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec, KOSTAL'ınızın gelişmiş ayarlarındadır. Bu ayarlar sahibine açık değildir: kurulumcu olarak giriş, kurulumcunun servis kodunu ister. Ardından uygulama şifresiz okur.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP fabrikadan kapalı gelir. Kurulumcuların uygulaması SolarEdge Go'da, invertörün devreye alma menüsünden açılır. Bu yüzden kurulumcunuzdan istersiniz.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Bilmekte fayda var: SolarEdge invertörü aynı anda yalnızca bir Modbus bağlantısına ve yalnızca ağ kablosuyla izin verir. Bir ev bataryası, enerji yöneticisi, evcc veya başka bir uygulama bu bağlantıyı zaten kullanıyorsa, ikisinden yalnızca biri bağlanabilir: uygulama ya da o sistem. Uygulama o zaman invertöre ulaşamadığını söyler. Bu durumda tercihen o sistemi bağlayın (uygulama evcc ve Home Assistant'ı da okur) ya da ayrı bir sayaç, örneğin P1 veya Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "WiNet-S'te Modbus TCP için 502 numaralı port fabrikadan kapalı gelir ve Sungrow yalnızca gerekeni açmayı önerir. Sungrow, cihaz sahibinin bunu kendisinin yapıp yapamayacağını belirtmez; kurulumcunuz yapabilir.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP, SEMS+ uygulamasında açılır. GoodWe bunun normal bir sahip hesabıyla olup olmadığını belirtmez. Siz yapamazsanız kurulumcunuz yapabilir. Uygulama yalnızca okur.";
  @override
  String get koppelWaaromKebaP30 =>
      "DIP anahtarı şarj istasyonunun içindedir. Ona ulaşmak için gövdenin açılması gerekir ve arkasında şebeke gerilimi vardır. Bu bir elektrikçinin işidir: şarj istasyonunu kendiniz açmayın.";
  @override
  String get koppelWaaromHomevolt =>
      "Homevolt'un yerel arayüzü fabrikadan kapalı gelir. Yalnızca Tibber destek ekibi açabilir; önce bataryanız için mümkün olup olmadığını kontrol ederler. Ardından Homevolt'unuzun web sayfası için kendiniz bir şifre belirlersiniz.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox, poweropti'nin yerel arayüzünü yalnızca ücretli PRO hizmetiyle açar. PRO olmadan uygulama, doğru cihaz kimliğiyle bile poweropti'nizi okuyamaz.";
  @override
  String get koppelWaaromHomeAssistant =>
      "Uygulama yalnızca okur. Yönetici hakları olmayan ayrı bir kullanıcının token'ıyla uygulama gerekenden fazla erişim almaz. Bırakmak isterseniz, o token'ı veya kullanıcıyı Home Assistant'ta silin.";
  @override
  String get koppelGroepMeterUitleg =>
      "Uygulamaya şu anda şebekeye ne verdiğinizi veya şebekeden ne aldığınızı söyler.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Uygulamaya panellerinizin şu anda ne ürettiğini söyler.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Uygulamaya bataryanızın ne kadar dolu olduğunu söyler.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Uygulamaya aracınızın şu anda şarj olup olmadığını söyler.";
  @override
  String get koppelZoekMerk =>
      "Markanızı arayın";
  @override
  String get koppelZoekGeen =>
      "Marka bulunamadı.";
  @override
  String get koppelZoekViaHub =>
      "Markanız listede yok mu? evcc veya Home Assistant kullanıyorsanız, onu bağlayın: birçok başka markayı okurlar.";
  @override
  String get koppelGHomeWizardVraag =>
      "HomeWizard sayacınız veya Energy Socket'iniz mi var?";
  @override
  String get koppelGHomeWizardUitleg =>
      "Uygulama HomeWizard cihazlarını doğrudan okuyamaz. HomeWizard'ınızı zaten kendi Home Assistant'ınızda veya evcc'de okuyor musunuz? O zaman onu bağlayın: uygulama sayacınızı oradan okur.";
  @override
  String get koppelGHomeWizardAndere =>
      "Ya da uygulamanın tanıdığı başka bir P1 okuyucu bağlayın:";
  @override
  String get koppelKlaarToken =>
      "Hazır tutun: IP adresi ve bir token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Hazır tutun: IP adresi ve şifre.";
  @override
  String get koppelKlaarLogin =>
      "Hazır tutun: IP adresi, kullanıcı adı ve şifre.";
  @override
  String get koppelKlaarApparaatId =>
      "Hazır tutun: IP adresi ve etiketteki cihaz kimliği.";
  @override
  String get koppelVraagModbusAan =>
      "Kurulumcunuza Modbus TCP'nin açık olup olmadığını sorun.";
  @override
  String get koppelSolarEdgeBezet =>
      "Başka bir sistem Modbus bağlantısını zaten kullanıyor mu? SolarEdge'iniz aynı anda yalnızca birine ve yalnızca ağ kablosuyla izin verir.";
  @override
  String get koppelStapKostalKsem =>
      "KOSTAL Smart Energy Meter'ınızın web sayfasında Modbus için “TCP Slave” seçeneğini açın ve ayarları kaydedin. Yapamazsanız kurulumcunuza sorun. KSEM'inizin IP adresini buraya yazın. Uygulama yalnızca okur. Modbus şifrelemesini (TLS) kapalı bırakın; uygulama 502 numaralı porttan okur.";
  @override
  String get koppelStapNeurio =>
      "Neurio sensörünüzün veya Generac PWRview cihazınızın IP adresini yazın; modeminizde bulabilirsiniz. Uygulama sensörü kendi ağınızda, hesap olmadan okur.";
  @override
  String get koppelStapSolakon =>
      "Solakon ONE'ınız ağınızda olmalı ve Modbus TCP açık olmalı. IP adresini buraya yazın; modeminizde bulabilirsiniz. Uygulama şebekeyi yalnızca bir Solakon sayacı bağlıysa görür. Uygulama yalnızca okur.";
  @override
  String get koppelStapSunEnergyXt =>
      "SunEnergyXT uygulamasında bataryanızın yerel modunu açın. Bataryanızın IP adresini buraya yazın; SunEnergyXT uygulamasında bulabilirsiniz. Uygulama yalnızca dinler ve bataryaya hiçbir şey göndermez. Bir test 11 saniyeye kadar sürebilir. Yerel mod açıkken SunEnergyXT uygulaması bataryayı kontrol edemez ve bulut üzerinden strateji değişiklikleri engellenir. Bunu geri almak için yerel modu yeniden kapatın.";
  @override
  String get koppelLoginFout =>
      "Cihaz şifreyi veya token'ı kabul etmiyor. Kontrol edin, yeniden yazın ve Dene'ye dokunun.";
  @override
  String get koppelFritzGeblokkeerd =>
      "FRITZ!Box'ınız yanlış bir şifreden sonra bir süre girişleri engeller. Birkaç dakika bekleyin, şifreyi kontrol edin ve Dene'ye dokunun.";
  @override
  String get koppelFritzStrooilicht =>
      "FRITZ!Smart Energy 250 dağınık ışık görüyor. Sayacın optik portuna düz ve sıkıca oturduğunu kontrol edin.";
  @override
  String get koppelFritzGeenWaarden =>
      "FRITZ!Smart Energy 250 şu anda sayacınızdan değer almıyor. Sayacın optik portunda mı? Bir dakika sonra yeniden deneyin.";
  @override
  String get koppelSolakonMeter =>
      "Solakon sayacı veya akım pensi bağlı";
  @override
  String get koppelStekkerVraag =>
      "Bu prizin arkasında ne var? Uygulama bir prizi yalnızca balkon panelleri için kullanır, asla şebeke bağlantınız olarak kullanmaz.";
  @override
  String get koppelStekkerBalkon =>
      "Balkon panelleri";
  @override
  String get koppelStekkerAnders =>
      "Başka bir şey";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Bilmekte fayda var: yerel mod açık olduğu sürece bataryayı artık SunEnergyXT uygulamasıyla kontrol edemezsiniz. Yerel modu yeniden kapatırsanız tekrar edebilirsiniz, ama o zaman bu uygulama bataryayı artık okuyamaz.";
  @override
  String get koppelStapMennekes =>
      "Kurulumcunuzdan şarj istasyonunuzda enerji yönetim sistemleri için Modbus TCP sunucusunu açmasını isteyin. Şarj istasyonunuzun IP adresini buraya yazın. AMTRON 4You 500 ve 4Business 700 ile çalışır. Uygulama yalnızca okur.";
  @override
  String get koppelWaaromMennekes =>
      "MENNEKES'in kısa kılavuzuna göre şarj istasyonundaki Modbus TCP sunucusunu yalnızca yetkin bir elektrikçi açabilir. Bu yüzden kurulumcunuzdan istersiniz.";
  @override
  String get koppelStapSolarAssistant =>
      "SolarAssistant'ın yerel API'si yerel bir şifre ister: bunu “Configuration → Configure local access” altında belirleyin. SolarAssistant'ınızın IP adresini buraya yazın ve SolarAssistant'ınızdan aldığınız bir token'ı aşağıya yapıştırın. Uygulama yalnızca okur.";
  @override
  String get koppelStapSunStrong =>
      "PVS5 veya PVS6 cihazınızın IP adresini buraya yazın; modeminizde bulabilirsiniz. PVS'nizin seri numarasını aşağıya yazın; SunStrong Connect uygulamasında veya etikette yazar. PVS6'da yazılım 2025.06 veya daha yeni, PVS5'te 2025.11 veya daha yeni olmalı. Uygulama yalnızca okur.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong, PVS'nizin yerel API şifresini seri numarasından üretir. Uygulama şifreyi seri numarasından kendisi hesaplar ve asla göstermez. Bu telefonda, güvenli depolamada yalnızca o şifre kalır; seri numarası kalmaz.";
  @override
  String get koppelStapBosch =>
      "Bosch, Buderus ve IVT'nin K 40 RF (MX400) cihazıyla çalışır, yazılım 15.00.01 veya daha yeni. Ağ geçidinin IP adresini buraya yazın; modeminizde bulabilirsiniz. Ağ geçidinin etiketindeki Login ve Pass bilgilerini aşağıya yazın. Ağ geçidindeki WLAN ve Wireless düğmelerine aynı anda 1 saniye basın (ışıklar mavi yanıp söner) ve 5 dakika içinde Dene'ye dokunun. Uygulama yalnızca okur.";
  @override
  String get koppelWaaromBosch =>
      "Bosch, etiketteki Login ve Pass bilgilerini ve düğmelere basmanızı bir kez ister: böylece ağ geçidine erişebildiğinizi gösterirsiniz. Uygulama etiketteki şifreyi bir token almak için bir kez kullanır ve saklamaz. Bu telefonda, güvenli depolamada yalnızca token kalır.";
  @override
  String get koppelKlaarSerienummer =>
      "Hazır tutun: IP adresi ve PVS'nizin seri numarası.";
  @override
  String get koppelKlaarLabel =>
      "Hazır tutun: IP adresi ve ağ geçidinin etiketindeki Login ve Pass. Ayrıca ağ geçidindeki iki düğmeye basacaksınız.";
  @override
  String get koppelSerienummer =>
      "Seri numarası";
  @override
  String get koppelLabelLogin =>
      "Login (etiket)";
  @override
  String get koppelLabelPass =>
      "Pass (etiket)";
  @override
  String get koppelDrukKnoppen =>
      "Şimdi ağ geçidinizdeki WLAN ve Wireless düğmelerine aynı anda 1 saniye basın. Uygulama bekliyor.";
  @override
  String get koppelKnoppenTeLaat =>
      "Düğmelere basılmadı. Dene'ye yeniden dokunun.";
  @override
  String get koppelCertAnders =>
      "Bu cihaz ilk seferdekinden farklı bir sertifika gösteriyor. Bu yüzden uygulama ona bağlanmıyor. Cihazı değiştirdiniz mi? Bağlantıyı kesin ve yeniden bağlayın.";
  @override
  String get koppelGroepWarmtepomp =>
      "Isı pompası";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Uygulamaya ısı pompanızın şu an ne kadar tükettiğini ve termosifonunuzun ne kadar sıcak olduğunu söyler.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Oldu: ısı pompanız şu an $kw\u00A0kW tüketiyor.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Oldu: termosifonunuzdaki su şu an $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "İnternet üzerinden, kendi anahtarınızla";
  @override
  String get koppelGroepCloudUitleg =>
      "Uygulamanın wifi ağınızda okuyamadığı markalar için ya da bu işe yaramadığında. Anahtarı markadaki hesabınızda kendiniz oluşturursunuz.";
  @override
  String get koppelWerktViaInternet =>
      "İnternet üzerinden çalışır: uygulama cihazı wifi ağınızda değil, markanın sunucusunda okur.";
  @override
  String get koppelStapFoxEss =>
      "Fox ESS Cloud'a giriş yapın. Kişisel merkezinizde, API yönetimi altında bir API anahtarı oluşturun. Aşağıda giriş yaptığınız sunucuyu seçin ve anahtarı yapıştırın. Uygulama yalnızca okur, en fazla dakikada bir.";
  @override
  String get koppelStapSenec =>
      "developer.senec.com adresinde mevcut SENEC hesabınızla giriş yapın. Orada bir ürüne abone olun; böylece bir abonelik anahtarı alırsınız. Aşağıya yapıştırın. Uygulama yalnızca okur, en fazla dakikada bir.";
  @override
  String get koppelStapVictronVrm =>
      "GX cihazınızla wifi üzerinden bağlantı çalışmıyor mu, ya da evde değil misiniz? O zaman VRM'de bir access token oluşturun ve aşağıya yapıştırın. Uygulama yalnızca okur, en fazla dakikada bir.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Veriler $merk sunucusundan doğrudan bu telefona gelir, kendi anahtarınızla. Arada bize ait bir sunucu yoktur. Anahtar yalnızca bu telefonda, güvenli depolamada kalır. Durdurmak mı istiyorsunuz? Burada bağlantıyı kesin ya da $merk hesabınızdaki anahtarı silin.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Hazır tutun: $merk hesabınızda kendiniz oluşturduğunuz bir anahtar.";
  @override
  String get koppelCloudSleutel =>
      "Kendi anahtarınız";
  @override
  String get koppelKiesInstallatie =>
      "VRM'de birden fazla tesisiniz var. Uygulamanın hangisini okuyacağını aşağıda seçin; hemen denenir.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "Anahtar çalışmıyor (artık). $merk hesabınızda yeni bir anahtar oluşturun, buraya yapıştırın ve Dene'ye dokunun.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$oud yerine $nieuw gelecek. Uygulama her türden bir cihaz okur.";
  @override
  String get koppelAdresKloptNiet =>
      "Bu adres doğru değil. Şuna benzer: 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Anahtarınız çalışıyor, ancak $merk hesabınızda hiç sistem yok. Anahtarı tesisinizin bağlı olduğu hesapta oluşturun.";
  @override
  String get koppelFoxServerNakijken =>
      "Yukarıda giriş yaptığınız sunucuyu seçtiniz mi?";
  @override
  String get koppelViaInternetKort =>
      "internet üzerinden";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "Anahtar bu telefondan silindi. $merk hesabınızdan da silin.";
  @override
  String get koppelOntkoppelVraag =>
      "Bağlantı kesilsin mi?";
  @override
  String get koppelOntkoppelUitleg =>
      "Uygulama okumayı bırakır ve anahtarı veya şifreyi bu telefondan siler. Daha sonra yeniden bağlayabilirsiniz.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "Uygulama okumayı bırakır. Daha sonra yeniden bağlayabilirsiniz.";
  @override
  String get koppelToonSleutel =>
      "Metni göster";
  @override
  String get koppelVerbergSleutel =>
      "Metni gizle";
  @override
  String get koppelOpslaanVraag =>
      "Deneme başarılı. Geri dönmeden önce bu cihazı kaydetmek ister misiniz?";
  @override
  String koppelGekoppeld(String label) =>
      "Bağlandı: $label. Uygulama artık gerçek ölçümlerinizi gösteriyor.";
  @override
  String get koppelTestBezig =>
      "Deneniyor…";
  @override
  String get koppelNietOpIphone =>
      "Bu marka henüz iPhone'da çalışmıyor. Uygulama onu burada okumaz.";
  @override
  String get koppelIntroCloud =>
      "Sayacınızı, invertörünüzü, bataryanızı, şarj istasyonunuzu veya ısı pompanızı bağlayın. O zaman uygulama şu an gerçekten ne ürettiğinizi ve kullandığınızı gösterir. Uygulama yalnızca okur: çoğu markayı kendi wifi'nizde, birkaçını kendi anahtarınızla internet üzerinden.";
  @override
  String get koppelProefUitlegCloud =>
      "Yeni: uygulama yalnızca okur, kendi wifi'nizde veya kendi anahtarınızla internet üzerinden. Bir test raporu bize yardımcı olur.";
  @override
  String get koppelSerienummerKort =>
      "PVS'nizin seri numarasının tamamını etiketteki gibi yazın.";
  @override
  String get koppelGekoppeldKort =>
      "bağlı";
  @override
  String koppelGeluktWatt(String w) =>
      "Oldu: sayacınız şu an $w\u00A0W gösteriyor.";
  @override
  String koppelZoekAantal(int n) =>
      "Bulunan markalar: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Markanın sunucusu şu anda yanıt vermiyor. İnternetiniz var mı? Birkaç dakika sonra yeniden deneyin.";
  @override
  String get onlineApparaatCloud =>
      "Bağladığınız cihaz, markanın sunucusu üzerinden";
  @override
  String get onlineStuurtSleutel =>
      "Gönderilen: o marka için kendi anahtarınız. Dönen: cihazınızın ölçümleri.";
  @override
  String get eigenPrijsTitel =>
      "Kendi elektrik fiyatınız";
  @override
  String get eigenPrijsNiet =>
      "Kendi Tibber hesabınızla";
  @override
  String get eigenPrijsUitleg =>
      "Tibber'da dinamik bir sözleşmeniz mi var? O zaman kendi Tibber hesabınızla giriş yapın. Uygulama da her çeyrek saat için kendi fiyatınızla, her şey dahil, plan yapar. Bu bir beta, yalnızca test sürümlerinde.";
  @override
  String get eigenPrijsWaarom =>
      "Neden?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Fiyatlar Tibber'dan doğrudan bu telefona gelir. Arada bize ait bir sunucu yoktur. Giriş bilgileriniz bu telefonda şifreli kalır. Bırakmak mı istiyorsunuz? Buradan Bağlantıyı kes'e dokunun: uygulama giriş bilgilerinizi ve fiyatlarınızı siler. Bağlantı anahtarlarının şifreli yedeğini açarsanız, giriş bilgileriniz parola ifadenizle şifrelenmiş olarak yedeğe girer. İzninizi tamamen Tibber hesabınızdan geri çekersiniz.";
  @override
  String get eigenPrijsInloggen =>
      "Tibber'a giriş yapın";
  @override
  String get eigenPrijsPlakUitleg =>
      "Giriş yaptıktan sonra bir SunMoment sayfasına gelirsiniz. O sayfanın adresini kopyalayın ve buraya yapıştırın.";
  @override
  String get eigenPrijsPlakVeld =>
      "Girişten sonraki adres";
  @override
  String get eigenPrijsKoppel =>
      "Bağla";
  @override
  String get eigenPrijsGekoppeld =>
      "Bağlandı. Uygulama kendi fiyatınızla plan yapıyor.";
  @override
  String get eigenPrijsBron =>
      "Kaynak: Tibber (kendi sözleşmeniz)";
  @override
  String get eigenPrijsOntkoppel =>
      "Bağlantıyı kes";
  @override
  String get eigenPrijsOpnieuw =>
      "Kendi fiyatınızı kullanmaya devam etmek için Tibber'a yeniden giriş yapın.";
  @override
  String get eigenPrijsFout =>
      "Bağlantı kurulamadı. Yeniden giriş yapın ve yeni adresi yapıştırın.";
  @override
  String get eigenPrijsKiesHuis =>
      "Hangi ev?";
  @override
  String get eigenPrijsGeenHuis =>
      "Tibber hesabınızda hiç ev yok.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Bugün" : "Yarın"} $van–$tot arası kendi fiyatınız sıfırın altında: o zaman kullandığınız elektrik için para alırsınız. Zaten çalıştırmanız gereken ne varsa o zaman çalıştırın.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Kendi fiyatınız şu an sıfırın altında, $tot saatine kadar: kullandığınız elektrik için para alırsınız. Zaten çalıştırmanız gereken ne varsa şimdi çalıştırın.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Fiyatlarınız şu zamana kadar belli: $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Bugünkü fiyatlarınız belli. Yarının fiyatları genellikle öğleden sonra gelir.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Bugünkü ve yarınki fiyatlarınız belli.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Tibber'dan henüz fiyat gelmedi. Uygulama daha sonra tekrar deneyecek.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Tibber fiyatınız $munt cinsinden. Uygulama bu para birimini henüz desteklemiyor, bu yüzden kendi fiyatınız olmadan plan yapıyor.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Tibber fiyatınız $munt cinsinden, ancak uygulama burada $hier ile hesaplıyor. Bu yüzden kendi fiyatınız olmadan plan yapıyor.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Bu, giriş yaptıktan sonraki adres değil. SunMoment sayfasının adresini kopyalayıp buraya yapıştırın.";
  @override
  String get eigenPrijsGeweigerd =>
      "Tibber'a izin vermediniz. Hiçbir şey bağlanmadı.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber'a şu an ulaşılamıyor. Biraz sonra aynı adresle tekrar deneyin.";
  @override
  String get eigenPrijsPlakken =>
      "Yapıştır";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Bağlantı kesilsin mi?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "Uygulama Tibber giriş bilgilerinizi ve fiyatlarınızı bu telefondan siler. Sonra yeniden kendi fiyatınız olmadan plan yapar.";
  @override
  String thuisPrijsNiet(String bron) =>
      "$bron fiyatlarıyla";
  @override
  String thuisPrijsBron(String bron) =>
      "Kaynak: $bron (evinizde)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "$bron fiyatlarıyla planla";
  @override
  String get thuisPrijsVoor =>
      "Uygulama o zaman kendi aldığı saatlik fiyatlarla değil, bu fiyatlarla planlar.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "Uygulama elektrik fiyatlarınızı kendi wifi ağınızda, doğrudan $bron cihazından okur. Fiyatlar bu telefonda kalır. Uygulama fiyatı $bron nasıl veriyorsa öyle alır. Vergiler ve ek ücret dahil değil mi? O zaman uygulamadaki tutarlarda da yoktur.";
  @override
  String thuisPrijsLezen(String bron) =>
      "Uygulama fiyatları $bron cihazından istiyor.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron fiyat vermiyor. Önce orada elektrik fiyatınızı ayarlayın.";
  @override
  String thuisPrijsVast(String bron) =>
      "$bron fiyatı gün boyu aynı. Yani fiyat açısından bir şeyi ne zaman çalıştırdığınız fark etmez.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron bir şifre istiyor. O zaman uygulama fiyatları okuyamaz.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron şu anda ulaşılamıyor. Uygulama fiyatları yalnızca evde, kendi wifi ağınızda okuyabilir.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "Uygulama $bron yanıtını okuyamıyor.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron fiyatları $munt olarak veriyor. Uygulama bu para birimiyle planlayamaz.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron fiyatları $munt olarak veriyor ama uygulama burada $hier ile hesaplıyor. Oradaki para biriminin doğru olup olmadığına bakın.";
  @override
  String get thuisPrijsDagNiet =>
      "Bu günün fiyatları henüz bu telefonda değil.";
  @override
  String get thuisPrijsOpen =>
      "Uygulamayı evde, kendi wifi ağınızda açın. O zaman fiyatları alır.";
  @override
  String get onlineEigenPrijs =>
      "Kendi elektrik fiyatınız, Tibber'da";
  @override
  String get onlineStuurtEigenAccount =>
      "Gönderilen: kendi Tibber giriş bilgileriniz. Gelen: kendi fiyatlarınız.";
  @override
  String get onlineViaInternet =>
      "İnternet üzerinden kendi anahtarınızla bağladığınız bir cihaz bu listede yer alır.";
  @override
  String get koppelGroepLaadpaal =>
      "Şarj istasyonu";
  @override
  String koppelGeluktLaden(String kw) =>
      "Oldu: şarj istasyonunuz şu an $kw\u00A0kW ile şarj ediyor.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Yalnızca bu telefonda, güvenli depolamada kalır.";
  @override
  String get koppelApparaatId =>
      "Cihaz kimliği";
  @override
  String get koppelWachtwoord =>
      "Şifre";
  @override
  String get koppelWachtwoordAlsAan =>
      "Şifre (yalnızca açıksa)";
  @override
  String get koppelGebruiker =>
      "Kullanıcı adı";
  @override
  String get koppelMeetwaarde =>
      "Değer";
  @override
  String get koppelMeetwaardeHulp =>
      "Akıllı priz için boş. Sayaç okuyucu için örneğin SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Önce anahtarı veya şifreyi girin.";
  @override
  String koppelGeluktAf(String kw) =>
      "Oldu: sayacınız şu an şebekeden $kw\u00A0kW çektiğini söylüyor.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Oldu: invertörünüz panellerinizin şu an $kw\u00A0kW verdiğini söylüyor.";
  @override
  String get koppelGelukt =>
      "Oldu: cihaz yanıt veriyor.";
  @override
  String get koppelStapHomeWizard =>
      "HomeWizard uygulamasında P1 sayacının yerel API'sini açın.";
  @override
  String get koppelStapFronius =>
      "Fronius GEN24'ünüz mü var? İnvertörün web sayfasını açın, İletişim → Solar API'ye gidin ve açın. Olmazsa kurulumcunuza sorun.";
  @override
  String get koppelApiUit =>
      "Yerel API hâlâ kapalı.";
  @override
  String get koppelNietBereikbaar =>
      "Ulaşılamıyor. Evde, kendi wifi'nizde misiniz?";
  @override
  String get koppelToestemming =>
      "Uygulama ev ağınızı kullanabilir mi? Ayarlar → SunMoment'te Yerel Ağ'ı açın.";
  @override
  String get koppelOnbekend =>
      "Bu cihaz uygulamanın tanımadığı bir yanıt veriyor. Seçtiğiniz marka doğru mu? O zaman aşağıdaki test raporunu bize gönderin.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Bu cihaz şifre istiyor. Uygulama oturum açmaz, bu yüzden onu şimdilik okuyamaz.';
  @override
  String get amKoppelWachtwoordInvullen =>
      "Bu cihaz şifre veya token istiyor. Aşağıya yazın ve yeniden Dene'ye dokunun.";
  @override
  String get amKoppelBezet =>
      'Cihaz yanıt veriyor, ancak şu anda başka uygulamalar onu okuyor. Bir dakika sonra yeniden deneyin.';
  @override
  String get amKoppelMeterPin =>
      "WattWächter'ınız sayacınızdan henüz güç değeri almıyor. Sayacın optik portunda mı? Hâlâ bir şey vermiyorsa, önce sayacınızın PIN kodunu açın.";
  @override
  String get amKoppelEsphomeNamen =>
      "ESPHome okuyucunuzda “Power Consumed” ve “Power Produced” adlı sensörler yok. Uygulama yalnızca SlimmeLezer'deki bu adları okur.";
  @override
  String get amKoppelLocalNaam =>
      'Adla olmuyor mu? O zaman IP adresini yazın; onu modeminizde bulabilirsiniz.';
  @override
  String get amKoppelShellyGeenEm =>
      "Bu Shelly'de uygulamanın okuduğu bir enerji ölçer yok. Uygulama Shelly EM, 3EM, Pro 3EM, Pro EM veya EM Gen3 okur.";
  @override
  String get amKoppelGeenMeterData =>
      'Cihaz yanıt veriyor, ancak şu anda sayacınızdan veri almıyor. Sayacın portuna düzgün bağlı mı? Bir dakika sonra yeniden deneyin.';
  @override
  String get amKoppelHaGeenSensoren =>
      "Home Assistant yanıt veriyor, ancak Enerji panonuz henüz şebekeyi, panelleri veya bataryayı tanımıyor. Bunları orada ayarlayın ve yeniden Dene'ye dokunun.";
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Uygulama bu değeri Tasmota cihazınızda bulamıyor. Cihazın verdikleri: $paden. Bunlardan birini Değer alanına yazın.';
  @override
  String get koppelGeenThuisAdres =>
      "Bu, kendi wifi'nizdeki bir adres değil. Uygulama oraya bir şey göndermez.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Home Connect ile beyaz eşya (beta)";
  @override
  String get hcUitleg =>
      "Bosch, Siemens, Neff, Gaggenau ve Constructa için. Uygulama çamaşır makinenizin, kurutma makinenizin veya bulaşık makinenizin ne zaman bittiğini görür.";
  @override
  String get hcWaarom =>
      "Home Connect sayfasında, tarayıcınızda oturum açarsınız. Uygulama şifrenizi asla görmez. Anahtar bu telefonda kalır. Yalnızca cihaz anahtarlarının şifreli yedeğini açarsanız, parola ifadenizle şifrelenmiş olarak yedeğe girer. Uygulama yalnızca siz dokunduğunuzda bir şey başlatır.";
  @override
  String get hcKoppel =>
      "Home Connect bağla";
  @override
  String get hcCodeUitleg =>
      "Home Connect sayfasında oturum açın. Kod istiyor mu? O zaman bu kodu yazın:";
  @override
  String get hcOpenPagina =>
      "Sayfayı aç";
  @override
  String get hcKopieerCode =>
      "Kodu kopyala";
  @override
  String get hcWachten =>
      "Oturum açmanız bekleniyor…";
  @override
  String get hcVerlopen =>
      "Kodun süresi doldu. Tekrar deneyin.";
  @override
  String get hcGeweigerd =>
      "İzin vermediniz. Hiçbir şey bağlanmadı.";
  @override
  String get hcGekoppeld =>
      "Home Connect ile bağlandı.";
  @override
  String get hcGeenMachines =>
      "Home Connect hiçbir çamaşır makinesi, kurutma makinesi veya bulaşık makinesi göstermiyor.";
  @override
  String get hcKiesMachine =>
      "Bu hangi makine?";
  @override
  String get hcNietGekozen =>
      "Henüz seçilmedi. Seçmek için dokunun.";
  @override
  String get hcOntkoppelVraag =>
      "Home Connect anahtarı bu telefondan silinir. Makineleriniz bir şey fark etmez. Verdiğiniz izin, siz orada geri çekene kadar Home Connect'te geçerli kalır.";
  @override
  String hcKlaarOm(String tijd) =>
      "Bitiş: $tijd (makinenize göre)";
  @override
  String hcStartOm(String tijd) =>
      "Başlangıç: $tijd (makinenize göre)";
  @override
  String hcNaAdvies(String duur) =>
      "Bu, önerilen zamandan $duur sonra.";
  @override
  String hcVoorAdvies(String duur) =>
      "Bu, önerilen zamandan $duur önce.";
  @override
  String get hcZoalsAdvies =>
      "Bu tam önerilen zaman.";
  @override
  String get hcGeenEindtijd =>
      "Makinenizin henüz bitiş saati yok.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Bitiş saatini ayarla: $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Başlangıç saatini ayarla: $tijd";
  @override
  String get hcBevestigTitel =>
      "Makine ayarlansın mı?";
  @override
  String hcBevestigEind(String tijd) =>
      "Makineniz seçilen programı daha sonra başlatır ve saat $tijd itibarıyla işini bitirir.";
  @override
  String hcBevestigStart(String tijd) =>
      "Bulaşık makineniz seçilen programı $tijd saatinde başlatır.";
  @override
  String get hcInstellen =>
      "Ayarla";
  @override
  String get hcNietVerbonden =>
      "Makineniz şu anda Home Connect ile bağlı değil.";
  @override
  String get hcBedieningUit =>
      "Makinede uzaktan kontrolü açın.";
  @override
  String get hcStartUit =>
      "Makinede uzaktan başlatmayı açın. Yaklaşık 24\u00A0saat açık kalır.";
  @override
  String get hcLokaalBezig =>
      "Makine şu anda düğmelerle kullanılıyor. Birazdan tekrar deneyin.";
  @override
  String get hcNietKlaar =>
      "Makineniz başlamaya hazır değil. Makineyi açın ve kapağı kapatın.";
  @override
  String get hcGeenProgramma =>
      "Önce makinede bir program seçin.";
  @override
  String get hcGelukt =>
      "Tamam. Makineniz ayarlandı.";
  @override
  String hcFout(String tekst) =>
      "Home Connect bildiriyor: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect şu anda erişilemiyor. Daha sonra tekrar deneyin.";
  @override
  String get hcOpnieuwKoppelen =>
      "Bağlantı artık çalışmıyor. Home Connect bağlantısını yeniden kurun.";
  @override
  String get hcVernieuw =>
      "Yeniden oku";
  @override
  String get hcStaatWacht =>
      "Makineniz şimdi başlama saatini bekliyor.";
  @override
  String get hcStaatDraait =>
      "Makineniz şu an çalışıyor.";
  @override
  String get hcGeenStarttijd =>
      "Makineniz henüz bir başlama saati bildirmiyor. Saatin ayarlı olup olmadığını makinede kontrol edin.";
  @override
  String get hcNietInAccount =>
      "Bu makine artık Home Connect hesabınızda değil.";
  @override
  String hcVoegEerstToe(String machines) =>
      "Home Connect'te: $machines. Önce bunları uygulamada cihazlarınıza ekleyin.";
  @override
  String get hcOpslagSlot =>
      "Telefonunuzun güvenli deposu şu an okunamıyor. Telefonunuzun kilidini açıp tekrar deneyin.";
  @override
  String get hcOntkoppelTitel =>
      "Bağlantı kesilsin mi?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: çamaşır makineniz, kurutma makineniz veya bulaşık makineniz (yalnızca test sürümü)";
  @override
  String get onlineStuurtHomeConnect =>
      "Gönderilen: Home Connect anahtarınız ve ayarladığınızda saat.";
  @override
  String liveOver(String kw) =>
      "Şu an $kw\u00A0kW fazla: bir şey açmak için iyi bir an.";
  @override
  String liveVanNet(String kw) =>
      "Şu an şebekeden $kw\u00A0kW çekiyorsunuz.";
  @override
  String livePanelen(String kw) =>
      "Panelleriniz şu an $kw\u00A0kW veriyor.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Arabanız şu anda $kw\u00A0kW ile şarj oluyor.";
  @override
  String liveAutosLaden(String kw) =>
      "Arabalarınız şu anda toplam $kw\u00A0kW ile şarj oluyor.";
  @override
  String get liveAutoDuurUur =>
      "Bu şarj şu anda şebekeden, pahalı bir saatte geliyor.";
  @override
  String get liveWachtAlsHetKan =>
      "Panelleriniz şu an beklenenden çok daha az üretiyor. Mümkünse bekleyin.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Şu an ölçülen: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Bataryanız ${percent(pct)} dolu.";
  @override
  String get liveBatterijVol =>
      "Batarya dolu: şimdi açtığınız şey güneşten gelir.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Grafikler";
  @override
  String get grafiekStroom =>
      "Elektrik";
  @override
  String get grafiekGisteren =>
      "Dün";
  @override
  String get grafiekZon =>
      "Güneş, ölçülen";
  @override
  String get grafiekZonVerwacht =>
      "Güneş, beklenen";
  @override
  String get grafiekVanNet =>
      "Şebekeden";
  @override
  String get grafiekNaarNet =>
      "Şebekeye";
  @override
  String get grafiekHuis =>
      "Ev";
  @override
  String get grafiekHuisUitleg =>
      "Evin tüketimi hesaplanır: şebeke artı güneş artı batarya.";
  @override
  String get grafiekBesteUren =>
      "En iyi saatler";
  @override
  String get grafiekPrijzen =>
      "Elektrik fiyatları";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Daha yüksek, daha pahalı demektir. Tutarları kendi kWh fiyatınızı girdiğinizde görürsünüz.";
  @override
  String get grafiekPrijsOnderNul =>
      "Çizginin altında fiyat sıfırın altındadır.";
  @override
  String get grafiekBatterij =>
      "Batarya";
  @override
  String get grafiekApparaten =>
      "Cihazlar";
  @override
  String get grafiekAuto =>
      "Araba şarjı";
  @override
  String get grafiekWarmtepomp =>
      "Isı pompası";
  @override
  String get grafiekPerDag =>
      "Günlük";
  @override
  String get grafiek7Dagen =>
      "7 gün";
  @override
  String get grafiek30Dagen =>
      "30 gün";
  @override
  String get grafiekAlleenOpen =>
      "Uygulama açıkken ölçüldü.";
  @override
  String get grafiekGeenMeting =>
      "Bir sayaç, invertör veya batarya bağladığınızda ölçüm grafikleri görünür.";
  @override
  String get grafiekNogNiets =>
      "Henüz gösterilecek bir şey yok.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Güneş: en yüksek $kw, saat $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Şebekeden $vanNet, şebekeye $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Batarya şu an $nu, en düşük $laag, en yüksek $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: en yüksek $kw, bugün $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Güneş $zon, şebekeden $vanNet, şebekeye $naarNet.";
  @override
  String get grafiekNu =>
      "Şimdi";
  @override
  String get grafiekGoedkoopsteUur =>
      "En ucuz saat";
  @override
  String get grafiekDeelsGemeten =>
      "Kısmen ölçüldü";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct öz tüketim";
  @override
  String get grafiekGemiddeldPerDag =>
      "Günlük ortalama";
  @override
  String get grafiekGemiddeld =>
      "Ortalama";
  @override
  String get grafiekSamenVandaag =>
      "Bugün toplam";
  @override
  String get grafiekTotNu =>
      "Şimdiye kadar";
  @override
  String get grafiekNietGemeten =>
      "Ölçülmedi";
  @override
  String get grafiekToonTabel =>
      "Tablo olarak göster";
  @override
  String get grafiekVerbergTabel =>
      "Tabloyu gizle";
  @override
  String get grafiekKTijd =>
      "Saat";
  @override
  String get grafiekKDag =>
      "Gün";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "$bron ölçtü, saat $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Mahsuplaşma sürdükçe saat size para kazandırmaz."
        : "Mahsuplaşma sürdükçe kendiniz kullanmak yalnızca şebekeye verme masrafı kadar değerlidir: kWh başına ${approx(kosten)}.";
    if (later == null || vanaf == null) return nu;
    return "$nu $vanaf yılından itibaren kendiniz kullanmak, şebekeye vermekten kWh başına ${approx(later)} daha değerli.";
  }
  @override
  String opDag(int weekday) => const ['Pazartesi günü', 'Salı günü', 'Çarşamba günü', 'Perşembe günü', 'Cuma günü', 'Cumartesi günü', 'Pazar günü'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Telefonunuz SunMoment bildirimlerini engelliyor.";
  @override
  String get betalingNogVerwerkt => "Ödemeniz hâlâ işleniyor. Bu biraz sürebilir.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Yeniden ödeme yapmanız gerekmez. Daha sonra “$opnieuwKijken” öğesine dokunun.";
  @override
  String get opnieuwKijken => "Yeniden kontrol et";
  @override
  String get winkelBezig => "İşleniyor, bir dakika…";
  @override
  String get terugbetaaldTekst => "Tam sürüm kapalı: mağaza satın alımınızı artık göstermiyor. Bu, bir para iadesinden sonra ya da mağazada başka bir hesapla oturum açıldığında olur.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Bugün saatin artık önemi yok.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Yarın ucuz: $venster.";
  @override
  String get geenWeerbericht => "Hava tahmini yok";
  @override
  String get geenWeerberichtTekst => "Tekrar çalıştığında en iyi zamanı görürsünüz.";
  @override
  String get meldTochThuistijd => "Yine de bildir, ev saatiyle";
  @override
  String meldingenTijdThuis(String plaats) => "Bildirimler $plaats saatiyle gelir.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Yarından itibaren akünüz zor yetecek. Çamaşırı bugün yıkamanız daha iyi." : "Yarından itibaren akünüz zor yetecek.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Yarından itibaren: ${const ['Pazartesiye', 'Salıya', 'Çarşambaya', 'Perşembeye', 'Cumaya', 'Cumartesiye', 'Pazara'][weekday - 1]} kadar $woord.";
  @override
  String get zonKomtNietOp => "Bu günlerde güneş burada doğmuyor.";
  @override
  String get gebruikGoedkopeUren => "Ucuz saatleri kullanın.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Yarına kadar bekleyin." : "${const ['Pazartesiye', 'Salıya', 'Çarşambaya', 'Perşembeye', 'Cumaya', 'Cumartesiye', 'Pazara'][weekday - 1]} kadar bekleyin.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Bugün mü olmalı? $venster." : "Yarın mı olmalı? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen gün ücretsiz, sonra isterseniz tek seferlik ödeme.";
  @override
  String get kiesEerstPlaats => "Önce yerinizi seçin.";
  @override
  String get kiesPlaatsUitLijst => "Listede yaşadığınız yere dokunun.";
  @override
  String get zonVoorbijVandaag => "Bugünün güneşi bitti.";
  @override
  String get zonnigsteUrenVoorbij => "Bugünün en güneşli saatleri geçti.";
  @override
  String nogGratis(int days) => "$days gün daha ücretsiz";
  @override
  String get weerKort => "Hava: Alman Meteoroloji Servisi (DWD)";
  @override
  String get prijsRedenMinstDuur => "Uygun olan en ucuz zaman.";
  @override
  String get jaMeldHetMe => "Evet, bana haber verin";
  @override
  String get eenPrijsAnders =>
      "Başka bir sözleşme mi? Buradan değiştirin.";
  @override
  String get alElders => "SunMoment'i başka bir yerde zaten kullanıyor musunuz?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "En az pahalı";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Tarifeniz bu mu: $naam? Ucuz: $uren.";
  @override
  String get landVraagDureUren =>
      "Elektrik size belirli saatlerde daha mı pahalı?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Yarın daha az güneş.";
  @override
  String get rekenhulpTitel => "Kendi elektriğiniz ne kadar değerli?";
  @override
  String get rekenhulpUitleg => "Şebekeden bir kWh'nin ne kadara mal olduğunu ve şebekeye verdiğiniz bir kWh için ne aldığınızı girin. Böylece kendi çatınızdan bir kWh'nin değerini görürsünüz.";
  @override
  String get zelfGebruikGeenWinst => "Tarifenizle öz tüketim para kazandırmaz. Saat önemli değil.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Burada güneş elektriğiniz şebekeye verdiğinizde daha çok kazandırır. Bu yüzden cihazlarınız güneşe göre değil, en ucuz saatlere göre planlanır.";
  @override
  String get boilerOpPrijs =>
      "Termosifon: güneşli saatlerde değil, en ucuz saatlerde ısınsın. Güneş elektriğiniz şebekeye verdiğinizde daha çok kazandırır.";
  @override
  String get zonGelijkPrijsTelt =>
      "Burada güneş elektriğiniz şebekeye verdiğinizde en az aynı kazancı sağlar. Bu yüzden cihazlarınız güneşe göre değil, en ucuz saatlere göre planlanır.";
  @override
  String get boilerOpPrijsGelijk =>
      "Termosifon: güneşli saatlerde değil, en ucuz saatlerde ısınsın. Güneş elektriğiniz şebekeye verdiğinizde en az aynı kazancı sağlar.";
  @override
  String get zonAllesVerkocht =>
      "Güneş elektriğinizin tamamı satılır. Evde kullandığınız elektrik şebekeden gelir. Saat, faturanız için fark etmez.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Burada şebekeye verdiğiniz elektrik, şebeke elektriğinin maliyetinden daha çok kazandırır. Cihazlarınızı tercihen güneş panellerinize vurmadığında çalıştırın, örneğin gün batımından sonra${rond == null ? '' : ' (yaklaşık $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Tercihen gün batımından sonra';
  @override
  String autoMorgenZon(String kwh) =>
      "Yarın çatınız araca yaklaşık $kwh\u00A0kWh verecek. Bu gece yalnızca yarın sabah ihtiyacınız olan kadarını şarj edin.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "elektrikli bisiklet", 'laptop' => "dizüstü bilgisayar", 'phone' => "telefon veya powerbank", 'tools' => "alet aküleri", 'mower' => "robot çim biçme makinesi", _ => id };
  @override
  String get kleineApparatenVraag => "Güneş elektriğiyle neyi şarj etmeyi seversiniz?";
  @override
  String get kleineApparatenUitleg => "Bugün ekranı size panellerinizin ne zaman yeterli verdiğini gösterir. Her şarj cihazının gücü bir tahmindir.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "$van ile $tot arasında paneller şunlar için yeterli elektrik veriyor: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Balkon seti";
  @override
  String get salderenKlopt => "Doğru";
  @override
  String get salderenAnders => "Bende durum farklı";
  @override
  String get salderenToch => "Yine de kendi güneşinizle çalıştırmak ister misiniz?";
  @override
  String get salderenDagzinAan => "En iyi zamanı göster";
  @override
  String get huisgenootVraag => "Yalnız yaşamıyor musunuz? Birlikte yaşadığınız kişiyi bağlayın: böylece ikiniz de neyin çalıştığını görürsünüz.";
  @override
  String get autoThuisVraag => "Araç gün içinde ne zaman evde?";
  @override
  String get autoAlleenWeekend => "Sadece hafta sonu";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Bugün az güneş var. Daha iyi gün: $dag." : "Yarın az güneş var. Daha iyi gün: $dag.";
  @override
  String batterijNietGerekend(String waar) => "Ev bataryası olmadan hesaplandı. Sizde var mı? $waar bölümünden ekleyin.";
  @override
  String salderenZin(String plaats) =>
      "$plaats bölgesinde genellikle mahsuplaşma vardır: şebekeye verdiğiniz, çektiğinizden düşülür. Saat bu durumda faturanızı pek değiştirmez.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Ne zaman haber almak istersiniz?';
  @override
  String get wanneerOchtend => 'Sabah';
  @override
  String get wanneerAvond => 'Bir önceki akşam';
  @override
  String get wanneerMoment => 'Zamanı gelince';
  @override
  String get wanneerAllebei => 'Sabah ve bir önceki akşam';
  @override
  String get wanneerMomentUitleg => 'Bildirim, cihazın açılması gereken anda gelir.';
  @override
  String get kanaalDag => 'Günün bildirimi';
  @override
  String get kanaalDagUitleg => 'Cihazlarınız için en iyi an';
  @override
  String get stilVraag => 'Bakmadığınız için uygulama bir süre sessiz kaldı. Uzakta mıydınız?';
  @override
  String get stilTerug => 'Evet, döndüm';
  @override
  String get stilGeen => 'Bildirim istemiyorum';
  @override
  String get ietsAnders => 'Başka bir şey mi?';
  @override
  String get balkonsetTelt => 'Balkon güneş paneli de sayılır.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Bugün az güneş var. Ucuz: $venster.' : 'Yarın az güneş var. Ucuz: $venster.';
  @override
  String get proefVoorbijGrijs => 'Deneme süreniz bitti. Bugün bir şey kaçırmıyorsunuz: güneş az.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  // TDK Yazım Kılavuzu, büyük harflerin kullanıldığı yerler
  // (tdk.gov.tr/icerik/yazim-kurallari/buyuk-harflerin-kullanildigi-yerler/):
  // "İki noktadan sonra gelen cümleler büyük harfle başlar".
  @override
  bool get kleinNaDubbelePunt => false;
  @override
  String redenZon(String window) => 'Güneş $window.';
  @override
  String redenWisselend(String window) => 'Parçalı güneşli: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Sonra mı ayarlayacaksınız? Saat $tijd civarında başlatan ayarı seçin.';
  @override
  String laatRondStarten(String tijd) => 'Saat $tijd civarında başlasın';
  @override
  String get timerWeetNietUitleg =>
      'Makinenizde hangi zamanlayıcı olduğunu bilmiyorsunuz. Uygulama ne zaman başlaması gerektiğini söyler.';
  @override
  String regelTimerAanname(String uren) =>
      'Uygulama en fazla $uren ileriye ayarlanabilen bir zamanlayıcı varsayar.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Daha fazla';
  @override
  String get grpPlaatsPanelen => 'Yer ve paneller';
  @override
  String get grpMeldingenThuis => 'Bildirimler ve ev';
  @override
  String get tipsTitel => 'İpuçları';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Burada güneş elektriğiniz için şebeke elektriğinin maliyetinden daha fazla ödeme alırsınız. O zaman kendiniz kullanmak para kazandırmaz. Bu yüzden uygulama tutar göstermez.';
  @override
  String get maandBlokken =>
      'Burada fiyatınız saate değil, ayda ne kadar elektrik kullandığınıza bağlıdır.';
  @override
  String get gratisTot24Kwh =>
      'Bu saatlerde günde en fazla 24\u00A0kWh ücretsizdir. Bunun üzerindeki kullanım için diğer saatlerin en düşük fiyatını ödersiniz. Sözleşmenize bakın.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "$jaar yılına kadar hâlâ mahsuplaşmanız var. O zamana kadar saat faturanızı az değiştirir. Sonrasında: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "$jaar yılına kadar hâlâ mahsuplaşmanız var. “$tariefTerugKort” alanına, şebekeye verdiğiniz elektrik için tedarikçinizin kWh başına ödediği tutarı yazın. Bu, $jaar yılından itibaren geçerlidir. Bilmiyor musunuz? Alanı boş bırakın.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} kullanıldı";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Bunun $kwh kadarı saat sayesinde fazladan";
  @override
  String waaromGebruikt(String kwh) =>
      "Bu çalıştırma $kwh kullanır.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Şimdi çalıştırırsanız tamamen güneşle çalışır."
      : pct >= 50
          ? "Şimdi çalıştırırsanız çoğunlukla güneşle çalışır."
          : "Şimdi çalıştırırsanız kısmen güneşle çalışır.";
  @override
  String get faqTitel =>
      "Sık sorulan sorular";
  @override
  String get faqNietErbij =>
      "Sorunuz burada yok mu? Bize mesaj gönderin.";
  @override
  String get faqAlleenEngels =>
      "Bu yanıtlar şimdilik İngilizce.";
  @override
  String get aannameThuis =>
      "Uygulama, gündüz evde birinin olduğunu varsayar.";
  @override
  String kloptNietPad(String a, String b) =>
      "Doğru değil mi? $a → $b bölümünden değiştirin.";
  @override
  String get perWeekAanname =>
      "Bunlar olağan sayılar; siz girmediniz. Doğru değil mi? “$voorstelAanpassen” seçeneğine dokunun.";
  @override
  String get perWeekUitleg =>
      "Uygulama bu sayılarla her cihaz için haftanın en güneşli günlerini seçer. Bugünün planı değişmez. Kısa çizgi (–) şu demektir: henüz sayı yok, bu yüzden o cihaz için haftalık öneri de yok.";
  @override
  String get tijdAanpassen =>
      "Saati değiştir";
  @override
  String get anderMoment =>
      "Başka bir saatte çalıştırıldı";
  @override
  String get anderMomentUitleg =>
      "Saati seçin. Uygulama o andaki güneşi sayar.";
  @override
  String dagMeesteZon(String venster) =>
      "En çok güneş $venster civarı.";
  @override
  String get dagPlanKomt =>
      "Saatli plan bir gün önce, “$morgen” sekmesinde gelir.";
  @override
  String get zonKaartWaarom =>
      "Panel olmadan güneş faturanızı değiştirmez. Uygulama yağmur yağıp yağmayacağını bilmez.";
  @override
  String get plaatsGeenPostcode =>
      "Posta koduyla arama yapılamaz. Yerleşim yerinizin veya yakındaki daha büyük bir yerin adını yazın.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: düz bir çatıda, bir iskelet üzerinde eğimli. $dakPlatLiggend: paneller gerçekten düz yatar.";
  @override
  String widgetStart(String tijd) =>
      "başlangıç $tijd";
  @override
  String get eenHuisgenoot =>
      "evinizden biri";
  @override
  String get terugOpDieTelefoon =>
      "Yalnızca o telefonda geri alınabilir.";
  @override
  String get zelfInvullen =>
      "Hayır, kendim dolduracağım";
  @override
  String get proefAppleVraagt =>
      "Ardından Apple ücretsiz bir satın almayı onaylamanızı ister. Hiçbir şey ödemezsiniz.";
  @override
  String proefStartIosLater(int dagen) =>
      "iPhone ve iPad'de denemeyi siz başlatırsınız: $instellingen → $volledigTitel bölümündeki “${proefStartKnop(dagen)}” düğmesiyle. Hiçbir zaman otomatik olarak ücret alınmaz.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Bize şuradan yazın: $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Tam sürüme bakın";
  @override
  String get typJePlaats =>
      "Yerinizi yazın";
  @override
  String get geenGpsRegel =>
      "Uygulama konumunuzu istemez. Yerinizi yazmanız yeterli.";
  @override
  String get huisgenootStart =>
      "Ev halkından biri SunMoment'i zaten kullanıyor mu? Kodu tarayın veya yapıştırın";
  @override
  String get huisgenootStartGeen =>
      "Bağlandınız. Ev halkınızın ayarları henüz gelmedi. Soruları burada yanıtlayın.";
  @override
  String get huisgenootStartOffline =>
      "İnternet yok. Daha sonra yeniden deneyin ya da soruları kendiniz yanıtlayın.";
  @override
  String herinnerMeOm(String tijd) =>
      "Saat $tijd için hatırlat";
  @override
  String herinneringGezet(String tijd) =>
      "Saat $tijd için bir bildirim alacaksınız.";
  @override
  String get gewoneDagLabel =>
      "Hava tahmini yok: bu, yılın bu zamanındaki sıradan bir gün.";
  @override
  String get verwachtingTeOud =>
      "Son hava tahmininiz üç günden eski, bu yüzden artık kullanılmıyor.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Zamanlayıcı $uren · bitiş yaklaşık $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Zamanlayıcı $uren · başlangıç yaklaşık $tijd";
  @override
  String get andersMenu =>
      "Başka saat";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Bugün bildirim yok: bu doğru. Yeterince güneşli bir günde uygulama yine haber verir."
          : "Bugün bildirim yok: bu doğru. Uygulama, yeterince güneşli ilk günde yine haber verir. Tahmine göre: $dag.";
  @override
  String get exportWeetJe =>
      "Geçen yıl şebekeye ne kadar elektrik verdiğinizi biliyor musunuz? O zaman uygulama daha kesin hesaplar.";
  @override
  String get invullen =>
      "Doldur";
  @override
  String get welkomKlein =>
      "Hesap yok · birkaç kısa soru";
  @override
  String get instellingenBewaard =>
      "Ayarlarınız kaydedildi.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Bu saatlerde panellerinize bol güneş vurur. O zaman bu çalıştırma ${bijnaAlles ? 'neredeyse tamamen' : 'büyük ölçüde'} kendi elektriğinizle olur.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Eksik bulduğum (köşeli parantezin içine x koyun):\n[ ] ülkemde saatlik fiyatlar\n[ ] ev bataryasını şebekeden şarj etme\n[ ] başka bir şey:\n";
  @override
  String get huisNogEenTelefoon =>
      "Bir telefon daha bağla";
  @override
  String get huisWatGedeeld =>
      "Neler paylaşılıyor?";
  @override
  String get huisTelefoonNaam =>
      "Bu telefonun adı ne?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Bu adı yalnızca ev halkınız görür. Örneğin: Ayşe.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Bağlı: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Bu telefonda yapılacaklar";
  @override
  String get nieuweTelefoonUitleg =>
      "Bazı şeyler dosyayla gelmez. Onları burada ayarlayın.";
  @override
  String get nieuweTelefoonHuis =>
      "Ev halkınız bağlı mıydı? Hâlâ mümkünse önce eski telefonunuzun bağlantısını kesin. Sonra bu telefonu yeniden bağlayın.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Bu telefonu bağlayın";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "${eind.day} ${maandNaam(eind.month)} tarihinden itibaren şebekeye verdiğiniz elektrik için daha az alırsınız. Bu uygulama size en çok o zaman yardımcı olur.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Bugün' : 'Yarın'} $venster elektrik her zamankinden çok daha pahalı.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Bugün' : 'Yarın'} saatin pek bir önemi yok.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "$van ile $tot arasında şebekeye elektrik vermek size para kaybettirir. O saatlerde olabildiğince kendiniz kullanın.";
  @override
  String get uurWilIk =>
      "Bunu istediğinizi bize bildirin";
  @override
  String get contractCheckAuto =>
      "Araç hesaba katılmadı. Sizde en büyük farkı büyük olasılıkla o yaratır.";
  @override
  String get contractCheckGroot =>
      "Ev bataryası ve ısı pompası hesaba katılmaz. Sonuç yalnızca çamaşır makinesi, bulaşık makinesi ve kurutma makinesi içindir.";
  @override
  String get tariefStaatOp =>
      "Yıllık faturanızda yazar.";
  @override
  String tariefResultaat(String gap) =>
      "Kendiniz kullanmak şu anda şebekeye vermekten kWh başına ${approx(gap)} daha değerli.";
  @override
  String get exportPerUur =>
      "Şebekeye verdiğim elektrik için her saat farklı bir fiyat alıyorum";
  @override
  String get exportPerUurUitleg =>
      "Uygulama o zaman saat saat borsa fiyatıyla hesaplar. Tedarikçinizin ücretlerini veya ek bedellerini uygulama bilmez: tutar bir tahmindir. Şebekeye verdiğiniz elektrik için sabit bir fiyat mı alıyorsunuz? O zaman bunu kapalı bırakın.";
  @override
  String get uurTerugGeenBedrag =>
      "Şebekeye verdiğiniz elektrik için her saat farklı bir fiyat alıyorsunuz. Uygulama tutarı yalnızca bugün için, bugünün fiyatları ve kendi kWh fiyatınızla hesaplayabilir. Bu yüzden burada tutar değil kWh görüyorsunuz.";
  @override
  String somUurTerug(String gap) =>
      "Şebekeye verdiğiniz elektrik için her saat farklı bir fiyat alıyorsunuz. Uygulama, günün sıradan bir saatiyle karşılaştırır: kendi fiyatınızın gün içi ortalaması eksi güneşli saatlerdeki borsa fiyatı, o saatlerdeki güneşe göre ağırlıklı. Bugün bu, kWh başına $gap eder. Tedarikçinizin şebekeye verme masraflarını uygulama bilmez.";
  @override
  String get tariefKostenHoe =>
      "Şebekeye verme masrafını nasıl ödüyorsunuz?";
  @override
  String get tariefKostenPerKwh =>
      "kWh başına";
  @override
  String get tariefKostenVast =>
      "Aylık veya kademeye göre sabit tutar";
  @override
  String get tariefKostenVastUitleg =>
      "Sabit bir tutarı uygulama her çalıştırma için hesaba katmaz: güneşle yapılan tek bir yıkama onu değiştirmez. Ancak şebekeye daha az vermek sizi daha düşük bir kademeye geçirebilir.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Kalanı (${approxKwh(kwh)}) şebekeden gelir." : "Kalanı (${approxKwh(kwh)}): $from ile $to arası.";
  @override
  String get autoOp1FaseMeer =>
      "1 fazda çatınızdan daha fazlası gelir.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Araç: ${today ? 'bugün' : 'yarın'} az güneş artıyor. Yine de şarj etmeniz mi gerekiyor? En güneşli saatler $from ile $to arası.";
  @override
  String get ampMinUitleg =>
      "Şarj akımını düşüremiyor musunuz? O zaman yukarıdakiyle aynısını seçin.";
  @override
  String get autoDeelsNet =>
      "Bir kısmı şebekeden gelir.";
  @override
  String get autoZelf =>
      "Evet, şarj istasyonum bunu kendisi ayarlıyor";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Sıcak su: ısı pompanızın sıcak su programını $from⁠–⁠$to olarak ayarlayın.";
  @override
  String get warmtepompTemperatuur =>
      "Uygulamanın seçimi: hava tahmini olan bir günde sıcaklık belirleyicidir. 18\u00A0°C ve üzerinde uygulama hiçbir şey hesaplamaz, donda tüm gücü, ikisinin arasında bir kısmını hesaplar.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Araç yine de evde mi? O zaman $from ile $to arasında, $amps\u00A0A ile.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Bataryanız: bu akşam ${approxKwh(kwh)}${ochtend ? ', sabaha kadar yeter' : tot == null ? '' : ', ${approx(tot)} saatine kadar yeter'}";
  @override
  String accuVolRond(String tijd) =>
      "Bataryanız saat $tijd civarında doluyor. Sonra güneş enerjiniz şebekeye gidiyor: cihazlarınız için en iyi an bu.";
  @override
  String get accuVangtAlles =>
      "Bataryanız dolmuyor ve hepsini alıyor. O zaman saatin pek önemi yok.";
  @override
  String accuNietVol(String kwh) =>
      "Bataryanız dolmuyor: güneşiniz ona ${approxKwh(kwh)} yüklüyor. Gündüz çalıştırdığınız cihazlar elektriğini doğrudan çatınızdan alır.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Aracınız ve termosifonunuz önce ${approxKwh(kwh)} güneş alıyor. Bu, bataryanıza girmiyor."
          : car
              ? "Aracınız önce ${approxKwh(kwh)} güneş alıyor. Bu, bataryanıza girmiyor."
              : "Termosifonunuz önce ${approxKwh(kwh)} güneş alıyor. Bu, bataryanıza girmiyor.";
  @override
  String get omvormerGrens =>
      "İnvertörünüz en fazla şunu verir";
  @override
  String get omvormerGrensUitleg =>
      "Boş = sınır yok. Güç, invertörün üstünde veya uygulamasında yazar.";
  @override
  String omvormerVeelMeer(String panels) =>
      "Bu, tüm panellerinizin toplamından ($panels) çok daha fazla. Sayı doğru mu? Bir yazım hatası her tahmine yansır.";
  @override
  String omvormerVeelMinder(String panels) =>
      "Bu, tüm panellerinizin toplamından ($panels) çok daha az. Sayı doğru mu? Uygulama güneşli bir günde bile bundan fazlasını hesaplamaz.";
  @override
  String get basisVerbruik =>
      "Eviniz her zaman yaklaşık şunu kullanır";
  @override
  String leegIsAanname(String v) =>
      "Boş = $v (uygulamanın seçimi).";
  @override
  String get avondVerbruik =>
      "Eviniz akşamları yaklaşık şunu kullanır";
  @override
  String get boilerVermogen =>
      "Termosifonunuzun gücü";
  @override
  String get ogWegVerbruik =>
      "Ben yokken, günde";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "$van ile $tot arasında setiniz, evinizin kullandığından ${approx(watt)} fazla veriyor. Şunlar için iyi bir an: şarj etmek veya $watt gücüne kadar bir cihaz.";
  @override
  String get balkonAllesZelf =>
      "Setinizin bugün verdiğini eviniz zaten kendisi kullanıyor (buzdolabı, modem). Bunun için bir şey planlamanız gerekmiyor.";
  @override
  String get aannamesTitel =>
      "Uygulama neyle hesaplıyor?";
  @override
  String get aannameEigen =>
      "Uygulamanın seçimi";
  @override
  String get aannameZelf =>
      "Girildi";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Cihazlar olmadan eviniz: evde biri varken $thuis, kimse yokken ve gece $weg.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "İnvertör: sınır girilmedi. Uygulama panellerinizin gücüyle hesaplıyor." : "İnvertör: en fazla $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Panellerinizin elektriğinin ${percent(pct)} kadarı kablolarda, invertörde ve panellerdeki kirden dolayı kaybolur. Bu, PVGIS'in (Avrupa Komisyonu) standart değeridir.";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Termosifon: $kw kW, günde $duur.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Balkon seti: güç girilmedi. Uygulama $watt ile hesaplıyor. Bu, balkon setleri için sınırdır, kendi setinizin gücü değildir."
          : "Balkon seti: en fazla $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Burada setiniz toplamda en fazla $watts\u00A0watt verebilir.";
  @override
  String get stekkerRegelsVerschilt =>
      "Kaç watt'a izin verildiği ve seti kendiniz bağlayıp bağlayamayacağınız ülkeden ülkeye değişir.";
  @override
  String get stekkerRegelsKnop =>
      "Yaşadığınız yerdeki kuralları görün";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Balkon seti: güç girilmedi. Uygulama ${usual ? 'olağan boyut olan ' : ''}$watt ile hesaplıyor. Kaç watt'a izin verildiği ülkeden ülkeye değişir.";
  @override
  String get aannameBron =>
      "Kaynağı olan sayı";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Gündüz evde: ${overdag == null ? 'güne göre değişir' : overdag ? 'evet' : 'hayır'}.${terug == null ? '' : " Eve dönüş yaklaşık $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "Uygulama bulaşık makinesinin bir yıkamasını yaklaşık $kwh\u00A0kWh olarak sayar.";
  @override
  String kwhDroger(String kwh) =>
      "Uygulama kurutma makinesinin bir kurutmasını yaklaşık $kwh\u00A0kWh olarak sayar.";
  @override
  String get linkNietOpen =>
      "Bağlantı açılmadı. Adres artık panonuzda.";
  @override
  String get controleTitel =>
      "Kendiniz nasıl kontrol edersiniz";
  @override
  String get controleOpbrengst =>
      "Günlük üretim: invertörünüzün uygulamasıyla karşılaştırın.";
  @override
  String get controleNet =>
      "Şebekeye daha az verilen: sayacınıza bakın.";
  @override
  String get controleBesparing =>
      "Tasarruf: bu bir tahmindir. Ölçülemez.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Burada değiştirdiğiniz şey hemen kaydedilir.';
  @override
  String get planVerandertVraag =>
      'Planınız değişecek. Devam edilsin mi?';
  @override
  String get doorgaanKnop =>
      'Devam et';
  @override
  String gewijzigd(String wat) =>
      'Değiştirildi: $wat';
  @override
  String get ongedaanGemaakt =>
      'Geri alındı.';
  @override
  String get paneelMinder =>
      'Bir panel az';
  @override
  String get paneelMeer =>
      'Bir panel fazla';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: haftada bir kez daha az';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: haftada bir kez daha fazla';
  @override
  String get anderDakVraag =>
      'Çatı da başka mı?';
  @override
  String get anderDakJa =>
      'Evet, başka çatı';
  @override
  String get zelfdePanelen =>
      'Hayır, aynı paneller';
  @override
  String get vorigeInstellingenTerug =>
      'Önceki ayarları geri getir';
  @override
  String get vorigeInstellingenUitleg =>
      'Devralmadan önceki ayarlarınızı geri alırsınız. Bu 24 saat boyunca mümkün.';
  @override
  String get terugzetten =>
      'Geri getir';
  @override
  String get allesWissen =>
      'Her şeyi sil ve baştan başla';
  @override
  String get nietAllesGewist =>
      'Her şey silinemedi. Tekrar deneyin.';
  @override
  String get allesWissenUitleg =>
      'Bu telefondaki ayarlarınız ve tasarrufunuz silinir. Satın alımınız kalır.';
  @override
  String get wissenKnop =>
      'Sil';
  @override
  String get nlVoorlichting =>
      'Hollanda tüketici bilgilendirme kuruluşu';
  @override
  String get woordenlijstTitel =>
      'Sözlük';
  @override
  String get paarDagenWeg =>
      'Birkaç gün yokum…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Mahsuplaşma (net metering)',
            'Şebekeye verdiğiniz elektrik, şebekeden aldığınız elektrikten düşülür.'),
        ('Şebekeye verme masrafı',
            'Şebekeye verdiğiniz elektrik için tedarikçinin aldığı ücret.'),
        ('Wp ve kWp',
            'Watt-peak (tepe güç): bir panelin güçlü güneşte yapılan standart testte verdiği güç (1000\u00A0W/m², 25\u00A0°C). Dışarıda genellikle biraz daha az, soğuk ve açık bir günde bazen daha fazladır. 1 kWp 1000 Wp eder.'),
        ('İnvertör',
            'Panellerin elektriğini evinize uygun hale getiren cihaz.'),
        ('Kapasite tarifesi',
            'Yalnızca toplam için değil, bir andaki en yüksek tüketiminiz için de ödersiniz.'),
        ('Dinamik tarife',
            'Elektriğinizin fiyatı piyasa fiyatıyla birlikte her saat veya çeyrek saatte değişir.'),
        ('Şebekeye verme ücreti',
            'Şebekeye verdiğiniz her kWh için size ödenen tutar.'),
        ('Çalıştırma',
            'Bir cihazın bir kez çalışması, örneğin bir yıkama.'),
        ('Kendi güneşiniz',
            'Kendi panellerinizden gelen ve hemen evde kullandığınız elektrik.'),
        ('Borsa fiyatı',
            'Elektriğin borsadaki fiyatı; vergiler ve tedarikçinizin masrafları hariç.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Güneş geri döndü';
  @override
  String get meldingenUit => 'Bildirimler kapalı';
  @override
  String get hulpTandwiel =>
      'Burada “Ayarlar”, telefonunuzun ayarları (dişli simgesi) demektir; SunMoment\'in ayarları değil.';
  @override
  String get hulpLaatZien =>
      'Olmuyor mu? Bu ekranı size yardım eden birine gösterin.';
  @override
  String get hulpAndereTelefoons => 'Diğer telefonlar';
  @override
  String get testNietGezien => 'Görmediniz mi?';
  @override
  String get watTeldeMee => 'Neler sayıldı';
  @override
  String get weggehaald => 'Kaldırıldı';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${balkon ? 'Balkon güneş setinizden' : 'Çatınızdan'} ${approxKwh(kwh)}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "Bu saat sayesinde ${balkon ? 'balkon güneş setinizden' : 'kendi çatınızdan'} ${approxKwh(kwh)} fazladan";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Bu çalıştırma ${balkon ? 'balkon güneş setinizden' : 'çatınızdan'} ${approxKwh(kwh)} alır: kullandığının ${approxPercent(pct)} kadarı.";
  @override
  String waaromTijdstip(String kwh) =>
      "Aradaki fark, ${approxKwh(kwh)}, saat sayesinde gelen fazladır. Bu, tasarruf sayılır.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Bu çalıştırmalar, artan ${withKwh(over)} içinden ${approxKwh(kwh)} kullanır.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "${isToday ? 'Bugün' : 'Yarın'} beklenen: balkon güneş setinizden ${approxKwh(kwh)}";
  @override
  String get batterijNietOplost =>
      "Bataryanızın çözmediği şeyler: dolunca kalan elektrik şebekeye gider. Bulutlu bir günde dolmaz; o zaman doğrudan güneş önemlidir. Akşam yapılan ağır bir çalıştırma da onu geceden önce boşaltır.";
  @override
  String get batterijNetLaden =>
      "Uygulama şebekeden şarjı henüz hesaba katmıyor.";
  @override
  String get batterijNetLadenStand =>
      "Geceleri şebekeden şarj oluyor mu? O zaman sabah “$accuStandVraag” bölümüne ne kadar dolu olduğunu girin.";
  @override
  String get accuBruikbaarHulp =>
      "Bataryanızın uygulamasında buna çoğu zaman rezerv denir. Rezerv ${percent(10)} mu? ${percent(90)} seçin. Boyut zaten kullanılabilir kısım mı? ${percent(100)} seçin.";
  @override
  String get meerOverBatterij =>
      "Bataryanız hakkında daha fazla";
  @override
  String get onlineThuisnetwerk =>
      "Uygulama, bağladığınız cihazları uygulama açıkken kendi ev ağınızda okur. Bu internet üzerinden gitmez. Bu yüzden bu listede yer almaz.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "batarya" : "batarya ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "boş";
  @override
  String ogTegelLaagst(int pct) =>
      "en düşük ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "$tijd civarı";
  @override
  String ogRendement(int pct) =>
      "Akünüze girenin yaklaşık ${percent(pct)} kadarı geri gelir. Bu sayı tek bir lityum batarya üreticisine aittir (Tesla Powerwall 3, veri sayfası 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Kurşun-asit akünüze giren enerjinin yaklaşık ${percent(pct)} kadarı geri gelir. Bu rakam ABD Enerji Bakanlığı için yapılmış bir çalışmadan alınmıştır (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Uygulamanın seçimi: güneş yokken eviniz akşam $avondKw\u00A0kW, gece $nachtKw\u00A0kW kullanır.${warmtepompKw == null ? '' : " Isı pompanız güneş battıktan sonra da sayılır: yaklaşık $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Ev bataryanızla tasarruf şöyle sayılır: eviniz, aynı çalıştırmanın olağan bir saatte ($van–$tot arasında bir başlangıç) yapılmasına göre şebekeden ne kadar az elektrik alıyorsa o kadar. Uygulama bunu yarım saatlik adımlarla, bataryanızla birlikte hesaplar.";
  @override
  String get geldBatterijOnbekend =>
      "Ev bataryanız var, ama uygulama boyutunu bilmiyor. Bu yüzden burada tutar yok. Boyutu $instellingen → $grpPlaatsPanelen → $grpDak bölümünde girin; o zaman uygulama bataryanızla hesaplar.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Gerek yok";
  @override
  String timerZetVanaf(String tijd) =>
      "Zamanlayıcıyı saat $tijd olduktan sonra kurun.";
  @override
  String nuNietsMelding(String tijd) =>
      "Şimdi bir şey yapmanız gerekmiyor. Saat $tijd olduğunda bildirim alırsınız.";
  @override
  String get landGewijzigdPrijzen =>
      "Ülke değişti. Fiyatlarınız silindi.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Bu çeviri henüz kontrol edilmedi. Hata mı gördünüz? Bize bildirin.';
  @override
  String get nogNietNagekeken => 'henüz kontrol edilmedi';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Her şey dahil o zaman kWh başına ortalama $prijs ödersiniz.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Her şey dahil o zaman para alırsınız: kWh başına ortalama $prijs.";
  @override
  String get autoNaApparaten =>
      "Şarjı diğer cihazlarınız bitince başlatın, aynı anda değil.";
  @override
  String get uurprijsGeenBedrag =>
      "Saatlik fiyatlarda bir kWh'nin değeri her saat farklıdır. Uygulama bu fiyatları bölgeniz için henüz bilmiyor. Bu yüzden tutar değil kWh görürsünüz.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Çalıştırma sırasında sizin fiyatınız, her şey dahil: ortalama kWh başına $prijs. O gün sıradan bir saatte ($van–$tot): ortalama $gewoon.";
  @override
  String get tipEigenDroger =>
      "Kendi kurutma makinenizle hesaplandı (bkz. $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Panelleriniz varsa uygulama kendi güneşinize göre planlar: güneşli saatlerde kendi elektriğiniz en ucuzdur. Kapalı günlerde tedarikçinizin uygulamasına bakın.";
  @override
  String get uurGeenLeverancier =>
      "Ucuz saatler için tedarikçinizin uygulamasına bakın.";
  @override
  String get uurKiesZelf =>
      "Ucuz saatlerimi kendim seçeyim";
  @override
  String get salderenGestoptTitel =>
      "Mahsuplaşma bitti";
  @override
  String get salderenGestoptTekst =>
      "Evde kullandığınız güneş elektriği artık şebekeye verdiğinizden daha değerli. Şebekeye verilen kWh başına yeni ücreti ve masrafı girin, tutar o zaman doğru olur.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Deneme sürenizde uygulamanın size plan yaptığı gün: $dagen. Henüz hiçbir çalıştırmayı işaretlemediniz, bu yüzden tasarruf sayılmadı.";
  @override
  String get nooitVanzelf =>
      "Hiçbir şey yapmanız gerekmiyor. Hiçbir zaman otomatik olarak ücret alınmaz.";
  @override
  String get koopGratisDal =>
      "Ücretsiz kalır: bugünün ucuz saatleri.";
  @override
  String koopVia(String winkel) =>
      "Yalnızca bir kez, $winkel üzerinden ödersiniz. Otomatik yenileme yoktur.";
  @override
  String get proefWinkelWeg =>
      "App Store şu anda yanıt vermiyor. Bu yüzden deneme henüz başlayamıyor. İnternetiniz olduğunu ve App Store'da oturum açtığınızı kontrol edin.";
  @override
  String get herstelNogNiets =>
      "Henüz satın alma bulunamadı. Bir dakika sonra tekrar deneyin. Satın aldığınız hesapla oturum açtığınızı da kontrol edin.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Hangi cihazlar ve hangi zamanlayıcı?";
  @override
  String get toonMijnPlan =>
      "Planımı göster";
  @override
  String get timerKlaarOverUitleg =>
      "Programın kaç saat sonra biteceğini seçersiniz.";
  @override
  String get timerStartOverUitleg =>
      "Programın kaç saat sonra başlayacağını seçersiniz (gecikmeli başlatma).";
  @override
  String get timerEindtijdUitleg =>
      "Programın biteceği saati seçersiniz.";
  @override
  String get timerGeenUitleg =>
      "Makineyi kendiniz çalıştırırsınız. Uygulama saatini söyler.";
  @override
  String get timerHulpKnop =>
      "Bunu makinemde nasıl görürüm?";
  @override
  String get timerHulpTitel =>
      "Zamanlayıcıyı nasıl kurarım?";
  @override
  List<String> get timerHulpStappen => [
        "Makineyi doldurun ve programı seçin.",
        "Küçük saat simgeli düğmeye, sayı uygulamanın söylediğiyle aynı olana kadar basın.",
        "Başlat düğmesine basın. Makine bekler ve kendiliğinden başlar. Sonra uygulamada “$timerGezet” seçeneğine dokunun.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Nasıl anlaşılır: programdan daha kısa bir süre seçemezsiniz. 3 saat seçerseniz program 3 saat sonra biter.";
  @override
  String get timerHerkenStartOver =>
      "Nasıl anlaşılır: programdan daha kısa bir süre, örneğin 1 saat seçebiliyor musunuz? O zaman bu zamanlayıcı sizde var. 3 saat seçerseniz program 3 saat sonra başlar.";
  @override
  String get timerHulpMerk =>
      "Her marka farklı bir ad kullanır: gecikmeli başlatma, bitiş saati, şu kadar sonra hazır. Emin değil misiniz? Makinenizin kılavuzuna bakın.";
  @override
  String get zoLaten =>
      "Böyle kalsın";
  @override
  String get geenMeldingen =>
      "Hayır, bildirim istemiyorum";
  @override
  String get meldingenLaterAan =>
      "İstediğiniz zaman $instellingen → $grpMeldingenThuis bölümünden açabilirsiniz.";
  @override
  String get meldingHerkansing =>
      "Bunun için sabahları bildirim ister misiniz?";
  @override
  String get plaatsTypHint =>
      "İlk harfleri yazın";
  @override
  String get plaatsNietGevonden =>
      "Köyünüz listede yok mu? En yakın daha büyük yeri seçin. Bu yeterlidir.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: bu akşam bir şey yapmanız gerekmiyor. Zamanlayıcıyı yarın sabah kurun.';
  @override
  String get testMeldingKnop => 'Test bildirimi gönder';
  @override
  String testMeldingTitel(String titel) => 'Örnek: $titel';
  @override
  String get testMeldingUitleg =>
      'Bu bir testtir: sabah bildiriminiz böyle görünür.';
  @override
  String get testMeldingGestuurd =>
      'Test bildirimi gönderildi. Görmüyor musunuz? “$hulpMelding” bölümüne bakın.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Test bildirimi gönderilemedi.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Evde ve dışarıda";
  @override
  String get stilleUrenTitel =>
      "Uyurken planlama yapılmasın";
  @override
  String stilleUrenTijden(String from, String to) =>
      "$from–$to arası.";
  @override
  String get thuisKortIemand =>
      "Gündüz evde biri var";
  @override
  String get thuisKortWeg =>
      "Gündüz evde kimse yok";
  @override
  String thuisKortVanaf(String tijd) =>
      "Eve dönüş: $tijd";
  @override
  String get thuisKortPerDag =>
      "Haftanın gününe göre";
  @override
  String get stilleUrenAanKort =>
      "uyku saatlerinde değil";
  @override
  String wegKort(String datum) =>
      "$datum dahil uzakta";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · satış $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · satış $back · masraf $cost";
  @override
  String warmtepompKort(String kw) =>
      "Isı pompası: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "Danimarka'da uygulama, dağıtım şirketinizin şebeke tarifesini her saat için kendisi ekler. Buraya girmeyin.";
  @override
  String get allInNettariefKies =>
      "Danimarka'da uygulama, dağıtım şirketinizin şebeke tarifesini her saat için ekler. Önce $instellingen → $stroomEnPrijs bölümünde dağıtım şirketinizi seçin. O zamana kadar tutar görmezsiniz.";
  @override
  String get meldingOplossen =>
      "Düzelt";
  @override
  String get batterijVooraf =>
      "Telefonunuz bu uygulamanın pil kullanımını kısıtlıyor. Bir bildirim bu yüzden geç gelebilir ya da hiç gelmeyebilir. Uygulamanın pil kullanımını “Kısıtlanmamış” olarak ayarlayın.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Denemeyi daha sonra, güneş geri geldiğinde de başlatabilirsiniz.${zon ? ' O zamana kadar bugünün en güneşli anı ücretsiz kalır.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "$dagen günlük deneme sürenizde henüz hiçbir çalıştırma veya ipucu sayılmadı: güneş azdı.";
  @override
  String proefNietsGeteld(int dagen) =>
      "$dagen günlük deneme sürenizde henüz hiçbir çalıştırma veya ipucu sayılmadı.";
  @override
  String get thuisWisselt =>
      "Güne göre değişir";
  @override
  String get thuisWisseltDagen =>
      "Gündüz evde birinin olduğu günlere dokunun.";
  @override
  String get thuisWisseltMeer =>
      "Her gün için ayrı bir saati $instellingen → $grpMeldingenThuis → $grpThuisWeg bölümünde seçersiniz.";
  @override
  String get hintNacht =>
      "Gece olmasın mı?";
  @override
  String get nieuwTijden =>
      "Uygulama artık başlama saatlerinizi daha hassas seçiyor. Bu yüzden alıştığınızdan farklı olabilirler.";
  @override
  String get nieuwOverdagWeg =>
      "Gündüz evde kimse yok mu? Uygulama artık çıkmadan önce ve eve dönünce ne yapmanın iyi olacağını söylüyor.";
  @override
  String get nieuwAutoZon =>
      "Arabanız artık daha sık kendi güneşinizle şarj saati alıyor.";
  @override
  String get nieuwLangApparaat =>
      "Havuz pompası veya saatlerce çalışan başka bir cihaz artık en güneşli saatleri alıyor.";
  @override
  String get nieuwTimerStap =>
      "Zamanlayıcınız 2 veya 3 saatlik adımlarla mı ilerliyor? Artık bunu cihazlarınızda belirtebilirsiniz. O zaman öneri zamanlayıcınıza uyar.";
  @override
  String get nieuwKoppelenZon =>
      "Yeni: sayacınızı, invertörünüzü veya ev bataryanızı çoğunlukla kendi wifi'nizde bağlayın. O zaman uygulama panellerinizin şu an gerçekten ne verdiğini ve ne kadarının arttığını gösterir.";
  @override
  String get nieuwKoppelenAccu =>
      "Yeni: invertörünüzü veya bataryanızı çoğunlukla kendi wifi'nizde bağlayın. O zaman uygulama bataryanızın şu an gerçekten ne kadar dolu olduğunu ve panellerinizin ne verdiğini gösterir.";
  @override
  String get nieuwKoppelenMeter =>
      "Yeni: akıllı sayacınızı kendi wifi'nizde bağlayın. O zaman uygulama evinizin şu an şebekeden ne çektiğini gösterir. Yalnızca okuma, yalnızca evde.";
  @override
  String get nieuwGrafieken =>
      "“$meerKnop” altında yeni: $grafiekTitel. Orada bağlı cihazlarınızın ne ölçtüğünü, gün gün de görürsünüz.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "“$meerKnop” altında yeni: $grafiekTitel. Orada bugünün elektrik fiyatlarını ve belli olur olmaz yarınınkileri görürsünüz.";
  @override
  String get nieuwHuisgenoten =>
      "Ev halkı artık 10 dakika geçerli bir davetle bağlanıyor. Zaten bağlı olan bir telefon yenisini onaylar. Sonra bağlı cihazları ve ölçtüklerini de paylaşırsınız.";
  @override
  String get nieuwSleutels =>
      "Yeni: cihaz anahtarlarınız, yalnızca sizin bildiğiniz bir parola ifadesiyle şifrelenip yedeğe girebilir. Böylece yeni bir telefonda cihazlarınızı yeniden bağlamanız gerekmez.";
  @override
  String get nieuwJapan =>
      "Japonya'da yeni: uygulama artık bölgeniz için JEPX elektrik fiyatlarını biliyor. Fiyatınız her saat değişiyor mu? O zaman “$contractUur” seçeneğini seçin.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Ev bataryanız ne kadar büyük?";
  @override
  String get accuWeetNiet =>
      "Bilmiyorum";
  @override
  String get accuZonderGrootte =>
      "Boyut olmadan uygulama akşamı tahmin etmez. Boyutu bataryanızın uygulamasında veya kılavuzunda bulursunuz.";
  @override
  String get accuHint =>
      "Boyutu girin, uygulama akşamı tahmin etsin.";
  @override
  String get accuBruikbaar =>
      "Kullanılabilir kısım";
  @override
  String get accuRendement => "Şarj ve deşarj verimi (veri sayfasından)";
  @override
  String get accuVermogen =>
      "Şarj ve deşarj, en fazla";
  @override
  String accuStandaard(String v) =>
      "Bilmiyor musunuz? Böyle bırakın: uygulama o zaman $v ile hesaplar.";
  @override
  String get accuStandVraag =>
      "Şu an ne kadar dolu?";
  @override
  String accuStand(int pct, String tijd) =>
      "Doluluk: ${percent(pct)} (saat $tijd). Uygulama oradan hesaplar.";
  @override
  String get accuUitlegTitel =>
      "Uygulama bataryanızı böyle tahmin ediyor";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "Uygulama yarım saatlik adımlarla hesaplar.\n\nBataryanız yalnızca evinizin ve planlanan cihazların kullanmadığı güneşle, ayarladığınızdan hızlı olmadan şarj olur. Güneş yokken evinize elektrik verir: akşam $avondKw\u00A0kW, gece $nachtKw\u00A0kW (uygulamanın seçimi). Giren enerjinin yaklaşık ${percent(rt)} kadarı geri gelir. Bu sayı tek bir üreticiden (Tesla Powerwall 3, veri sayfası 2023); sizin bataryanızda farklı olabilir. Uygulama ne kadar dolu olduğunu bilmiyorsa dünkü tahmini alır, yoksa: gece yarısı boş. Hepsi tahmindir.";
  @override
  String accuTot(String tijd) =>
      "Yaklaşık $tijd saatine kadar yeter.";
  @override
  String get accuTotOchtend =>
      "Sabaha kadar yeter.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: bu akşam bataryanızdan, $tijd itibarıyla";
  @override
  String accuAuto(String kwh) =>
      "Tahmin: bataryanızdan yaklaşık $kwh\u00A0kWh. Aracın aldığını eviniz gece artık alamaz.";
  @override
  String accuWhyStartStand(String kwh) =>
      "Gece yarısı bataryada yaklaşık $kwh\u00A0kWh vardı: girdiğiniz doluluğa göre.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "Gece yarısı bataryada yaklaşık $kwh\u00A0kWh vardı: dünkü tahmine göre.";
  @override
  String get accuWhyStartLeeg =>
      "Ne kadar dolu olduğunu bilmiyoruz: gece yarısı boş olduğunu varsayıyoruz.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Bataryanız: $kwh\u00A0kWh, ${percent(pct)} kullanılabilir, şarj ve deşarj en fazla $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Güneş bugün onu yaklaşık $kwh\u00A0kWh şarj ediyor.";
  @override
  String accuWhyHuis(String kwh) =>
      "Güneş battıktan sonra eviniz ondan yaklaşık $kwh\u00A0kWh kullanır (buzdolabı, ışık).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: bataryanızdan yaklaşık $kwh\u00A0kWh.";
  @override
  String accuOverzicht(String kwh) =>
      "Bataryanızdan cihazlarınız için: yaklaşık $kwh\u00A0kWh kendi güneş enerjisi (tahmin).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Bugün planınızın ve bildirimlerinizin dışında kalır.';
  @override
  String get alGedaanUitleg =>
      'Tasarruf olarak sayılmaz.';
  @override
  String get alGedaan =>
      'Zaten yapıldı';
  @override
  String get alGedaanNietGeteld =>
      'Zaten yapıldı. Tasarruf olarak sayılmaz.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: bugün sığmıyor. $van ile $tot arasında plan istemiyorsunuz.'
          : '$naam: yarın sığmıyor. $van ile $tot arasında plan istemiyorsunuz.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: bugün evde onu açacak kimse yok.'
          : '$naam: yarın evde onu açacak kimse olmayacak.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: bugün gündüz ucuz saatlere sığmıyor. Size uygun olduğunda çalıştırın."
          : "$naam: yarın gündüz ucuz saatlere sığmıyor. Size uygun olduğunda çalıştırın.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: bugün pahalı saatlerin dışında uygun an yok.'
          : '$naam: yarın pahalı saatlerin dışında uygun an yok.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? '3 fazda bugün yeterince güneş kalmıyor: en az $kw gerekir.'
          : '3 fazda yarın yeterince güneş kalmayacak: en az $kw gerekir.');
  @override
  String autoOp1Fase(String van, String tot) =>
      '1 fazda $van ile $tot arası olur, şarj istasyonunuz veya aracınız destekliyorsa.';
  @override
  String widgetKlaar(String tijd) =>
      'bitiş $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: bu kadar kazandırabilir. Size ne kazandırdığını birkaç hafta sonra “$overzichtTitel” bölümünde görürsünüz.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Deneme süreniz başladı';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Uygulama artık size gerçekten yardımcı olabilir. Bu yüzden $dagen günlük ücretsiz deneme süreniz bugün başlıyor. Sadece denemek mi istediniz? Ayarlarınızı ($pad) $proberen gün içinde eski haline getirirseniz bu deneme sayılmaz. Bunu yalnızca bir kez yapabilirsiniz.';
  @override
  String avondNachtStil(String van, String tot) =>
      '“$stilleUrenTitel” açık ($van\u2060–\u2060$tot). Bu yüzden bu bildirim gelmez: uygulama o zaman gece hiçbir şey planlamaz.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      '“$stilleUrenTitel” açık ($van\u2060–\u2060$tot). Bu bildirim yalnızca bu saatlerin dışındaki ucuz bir gece için gelir.';
  @override
  String get stilleUrenAuto => 'Araç için geçerli değil: o sessizce şarj olur.';
  @override
  String get autoBoilerWarmtepompTitel => 'Araç, termosifon ve ısı pompası';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Isı pompanız bugün güneşi kendisi kullanıyor (${approx('$kw\u00A0kW')}). Cihazlarınıza çok az kalıyor.'
          : 'Isı pompanız yarın güneşi kendisi kullanacak (${approx('$kw\u00A0kW')}). Cihazlarınıza çok az kalıyor.')
      : 'Isı pompanız gündüz güneşten ${approx('$kw\u00A0kW')} kullanıyor. Saatler bunu hesaba katıyor.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Güncellenmedi: şu anda başka bir ev kullanılıyor.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Bu bağlantı “$naam” evine ait. Uygulama çalıştırmaları ve ayarları yalnızca o ev kullanılırken paylaşır.";
  @override
  String get huisAlleenZon =>
      "Yalnızca güneşle yapılan çalıştırmalar sayılır. “Zaten yapıldı” bilgisini ev halkı da görür, yalnızca bugün. “Bugün değil” sizde kalır. Bir cihazı ne zaman başlattığınızı da görürler.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Ayarları $n. telefondan al";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Ayarları telefondan al: $name";
  @override
  String get huisgenootVeranderd =>
      "Ev halkınızdan biri bir şey değiştirdi. Siz de almak ister misiniz?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Bu telefonda farklı ayarlı: $wat. Alırsanız bunlar da değişir.';
  @override
  String get huisgenootBekijken =>
      "Göster";
  @override
  String get pauzeSamenTitel =>
      "Ara";
  @override
  String get pauzeSamenUitleg =>
      "Bir süre bildirim yok. Evde değil misiniz? O zaman plan ve widget da yok. Son akşam yine de ertesi günün bildirimi gelir.";
  @override
  String get pauzeOokPlan =>
      "Plan ve widget da yok (evde değilim)";
  @override
  String get huisToevoegenNog =>
      "Bir ev daha ekle";
  @override
  String get jeGegevens =>
      "Yeni telefon";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Hesaplama kuralları herkese açık';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Evler";
  @override
  String get huisToevoegen =>
      "İkinci bir ev ekle";
  @override
  String get huisToevoegenUitleg =>
      "Örneğin bir yazlık. Her evin kendi yeri, panelleri, cihazları ve kaydı vardır.";
  @override
  String get huisToevoegenKnop =>
      "Ekle";
  @override
  String get huisNaamDit =>
      "Bu evin adı";
  @override
  String get huisNaamNieuw =>
      "Yeni evin adı";
  @override
  String get huisNaamThuis =>
      "Ev";
  @override
  String get huisNaamVakantie =>
      "Yazlık";
  @override
  String get huisNieuwStart =>
      "Yeni ev aynı ayarlarla, kayıt olmadan başlar. Ardından ayarlardan ($grpPlaatsPanelen) o evin yerini ve panellerini seçin.";
  @override
  String huisWisselMislukt(String name) =>
      "Geçiş olmadı. Hâlâ $name evini kullanıyorsunuz. Lütfen daha sonra tekrar deneyin.";
  @override
  String huisWisselVraag(String name) =>
      "$name evine geçilsin mi? Uygulama o evin ayarları ve kaydıyla yeniden başlar.";
  @override
  String get huisWisselen =>
      "Geç";
  @override
  String get huisInGebruik =>
      "Kullanımda";
  @override
  String get huisHernoemen =>
      "Yeniden adlandır";
  @override
  String get huisVerwijderen =>
      "Evi kaldır";
  @override
  String huisVerwijderVraag(String name) =>
      "$name kaldırılsın mı? O evin ayarları ve kaydı silinir. Bu geri alınamaz.";
  @override
  String huisOpties(String naam) =>
      "$naam seçenekleri";
  @override
  String get huisAppBreed =>
      "Dil, bildirimler ve satın alımınız tüm evler için geçerlidir. Ev halkı tek bir eve bağlıdır. Yeni telefon için dosya tüm evleri içerir.";
  @override
  String batterijAvond(String kwh) =>
      "Tahmin: güneş battıktan sonra bataryanız akşam için yaklaşık $kwh\u00A0kWh verir.";
  @override
  String get batterijWhyTitel =>
      "Bataryanızı nasıl tahmin ediyoruz";
  @override
  String get batterijWhyRendement =>
      "Giren güneş enerjisinin yaklaşık %89'u geri çıkar: bir kısmı şarjda, bir kısmı deşarjda kaybolur. Bu rakam tek bir üreticiye ait (Tesla Powerwall 3, veri sayfası 2023). Sizin bataryanız farklı olabilir.";
  @override
  String get batterijWhyOnzeker =>
      "Bu bir tahmindir: güneş, gerçek tüketiminiz ve bataryanızın doluluğu farklı olabilir.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Havuz pompası";
  @override
  String get ogGeneratorKnop =>
      "Jeneratör";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Jeneratörü $duur çalıştıracağım ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Ne kadar süre?";
  @override
  String get ogGeneratorKw =>
      "Aküye kaç kW gidiyor?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "O gün +$kwh\u00A0kWh olarak sayılır, akünün en boş olduğu anda. Bunlar sizin kendi rakamlarınız.";
  @override
  String ogGenerator(String kwh) =>
      "Jeneratör: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "% olarak";
  @override
  String get ogInVolt =>
      "Volt olarak";
  @override
  String get ogVoltUitleg =>
      "Gerilimi, akü 6 saat boyunca ne şarj olup ne de akım verdikten sonra ölçün. Örneğin sabah erken, güneş panellere vurmadan önce ve mümkün olduğunca çok cihaz kapalıyken. Yük altında akü olduğundan daha boş görünür. Tablo Trojan'ın, 25\u00A0°C'de sıvı elektrolitli kurşun-asit aküler için. AGM veya jel akülerde bir tahmindir.";
  @override
  String get inAgenda =>
      "Takvime ekle";
  @override
  String agendaTitel(String apparaat) =>
      "Çalıştır: $apparaat";
  @override
  String get agendaMislukt =>
      "Bu telefonda takvim bulunamadı.";
  @override
  String get csvKnop =>
      "Kayıt tablo olarak (CSV)";
  @override
  String get fooiUitleg =>
      "Bahşiş; hava durumu, elektrik fiyatları ve ev halkıyla paylaşım için sunucuların ve GitHub gibi geliştirmenin kendi masraflarının ödenmesine yardım eder. Böylece SunMoment reklamsız ve hesapsız kalır, ödeyemeyenler için de ücretsizdir. Bahşiş isteğe bağlıdır: karşılığında ek bir şey almazsınız.";
  @override
  String fooiKnop(String prijs) =>
      "Bahşiş $prijs";
  @override
  String get fooiDank =>
      "Bahşişiniz için teşekkürler.";
  @override
  String get fooiMinder =>
      "Bir bahşiş eksik";
  @override
  String get fooiMeer =>
      "Bir bahşiş fazla";
  @override
  String get fooiAantal =>
      "Bahşiş sayısı";
  @override
  String get fooiAantalInPlay =>
      "Birden fazla mı? Adedi Google Play ödeme ekranında seçin.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "kWh başına kendi fiyatınız";
  @override
  String get allInUitleg =>
      "Saatlik fiyatlarda borsa fiyatından fazlasını ödersiniz. Faturanızda veya sözleşmenizde yazdığı gibi kWh başına eklenenleri girin: vergiler ve tedarikçinizin kâr payı, ikisi de KDV hariç. O zaman her çalıştırmanın kaç para tuttuğunu görürsünüz. Bu sayılar olmadan yalnızca ucuz ve pahalıyı görürsünüz. Fiyatınızı silmek için alanları boşaltın.";
  @override
  String get allInBelasting =>
      "kWh başına vergiler (KDV hariç)";
  @override
  String get allInOpslag =>
      "Tedarikçinin kWh başına kâr payı (KDV hariç)";
  @override
  String get allInBtw =>
      "KDV";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Örnek: borsa fiyatı kWh başına $beurs olduğunda kWh başına $prijs ödersiniz.";
  @override
  String beurtKost(String bedrag) =>
      "Kendi fiyatınızla $bedrag";
  @override
  String get vergelijkFormule =>
      "Ortalamayı kendi fiyatınızla hesaplayın";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Uygulamanın bildiği $uren saatin ortalaması; her saat eşit sayılır. Yıllık faturanız daha kesindir: elektriği gerçekten ne zaman kullandığınızı hesaba katar.";
  @override
  String get voorproefTitel =>
      "Yılda şebekeye verilen elektrik";
  @override
  String get voorproefVeld =>
      "Geçen yıl şebekeye verilen kWh (yıllık faturanızdan)";
  @override
  String voorproefTekst(String kwh) =>
      "Yılda ${approxKwh(kwh)} şebekeye veriyorsunuz.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Haftada $n kez kendi güneşinizle çalıştırırsanız şebekeye yılda ${approxKwh(kwh)} daha az verirsiniz. Bu bir tahmindir.";
  @override
  String get voorproefStaffels =>
      "Bazı tedarikçiler şebekeye verme masrafını kademeli alır: belirli bir kWh miktarının üstünde daha yüksek bir tutar ödersiniz. Sizin için nasıl olduğunu kendi tedarikçiniz söyleyebilir.";
  @override
  String balkonTitel(int watt) =>
      "Balkonumda $watt W ne verir?";
  @override
  String get balkonUitleg =>
      "Sadece bir deneme: ayarlarınız değişmez. Uygulama her biri 430\u00A0Wp olan normal güneş panelleriyle hesaplar. Setinizin ne kadar güçlü olduğunu aşağıda seçin.";
  @override
  String get balkonRechtop =>
      "Dik (balkon korkuluğunda)";
  @override
  String get balkonSchuin =>
      "Eğik (yerde veya düz bir çatıda)";
  @override
  String balkonJaar(String kwh) =>
      "Normal bir yılda ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Bugün, şu anki havayla: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Paneller bu kadar üretir. Yalnızca evinizin o anda kullandığı kadar tasarruf edersiniz; geri kalanı çoğu zaman ücretsiz olarak şebekeye gider.";
  @override
  String get balkonNietOpgeslagen =>
      "Bu kWh cinsinden bir tahmindir. Hiçbir şey kaydedilmedi. Uygulama gölgesiz bir balkonla hesaplar. Üzerine gölge düşerse daha az olur.";
  @override
  String get stroomkaartTitel =>
      "Saatlik fiyat";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Saatlik fiyat. Ucuz: $goedkoop. Pahalı: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Kendi fiyatınızla: kWh başına ${approx(laag)} ile ${approx(hoog)} arası.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Haftanın günlerine göre evde";
  @override
  String get weekroosterUitleg =>
      "Örneğin pazartesi evde, çarşamba işte. Kurutma makinesi ve zamanlayıcısız cihazlar o zaman evde biri olana kadar bekler.";
  @override
  String get weekroosterThuis =>
      "Evde";
  @override
  String get weekroosterWegWisselt =>
      "Dışarıda, saat değişir";
  @override
  String weekroosterWegTot(String tijd) =>
      "Dışarıda, eve dönüş $tijd";
  @override
  String get weekroosterGelijk =>
      "Her gün aynı";
  @override
  String get huisInstellingenOvernemen =>
      "Ayarları ev halkından al";
  @override
  String get huisInstellingenVraag =>
      "Ev halkınızın ayarları alınsın mı?";
  @override
  String get huisInstellingenUitleg =>
      "Yeriniz, çatınız, cihazlarınız, zamanlayıcılar, sözleşme ve fiyatlar, dağıtım şirketi ve araç diğer telefondaki gibi olur. Bildirimleriniz, diliniz, “$grpThuisWeg”, satın alımınız ve bağlantı sizde kalır.";
  @override
  String get huisInstellingenKnop =>
      "Al";
  @override
  String get huisInstellingenKlaar =>
      "Ayarlar alındı";
  @override
  String get huisInstellingenFout =>
      "Olmadı. Lütfen daha sonra tekrar deneyin.";
  @override
  String get huisInstellingenDelen =>
      "Ev halkınız da yerinizi, çatınızı, cihazlarınızı, zamanlayıcıları, sözleşmeyi, fiyatları ve aracınızı şifreli olarak alır; böylece bunları kullanabilirler. Bu asla kendiliğinden olmaz. Bu telefonun adını da görürler.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Ayarlarımı ev halkımla paylaş";
  @override
  String wegVanTot(String van, String tot) =>
      "Evde değil: $van – $tot (dahil)";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "$tot tarihine kadar (dahil) evde değilsiniz. O zamana kadar plan ve bildirim yok.${offGrid ? " Uygulama yalnızca aküyü izler." : ""}";
  @override
  String get wegTerug =>
      "Döndüm";
  @override
  String get wegWidget =>
      "Evde değilsiniz";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Yarın evde değilsiniz";
  @override
  String get dakPlatLiggend =>
      'Düz yatık (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Doğu ve batıya bakan düz çatı mı? İki parçaya bölün';
  @override
  String get warmtepompVraag =>
      'Isınma için ısı pompası';
  @override
  String warmtepompKw(String kw) =>
      'Kışın gündüz ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Bu bir tahmindir. Kışın ısı pompası gündüz de elektrik kullanır. Bu elektrik önce ısı pompasına gider, bu yüzden cihazlarınıza daha az güneş kalır. Daha ılık günlerde uygulama bunun daha azını hesaba katar, sıcak günlerde ise hiç hesaba katmaz. Gündüz ne kadar kullandığını belki ısı pompanızın uygulaması gösterir. Sıcak suyu burada saymayın. Uygulama onu termosifonda sorar.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Bu gece ucuz: $venster';
  @override
  String get avondmeldingNacht =>
      'Akşam bildirimi: ucuz gece';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Uygulamanın gönderdikleri";
  @override
  String get privacyKopWeer =>
      "Hava durumu";
  @override
  String get privacyKopHuisgenoten =>
      "Ev halkı";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Hesap yok. Uygulama bize okuyabileceğimiz hiçbir şey göndermez.",
        "Bize yalnızca kendiniz gönderdiğiniz bir geri bildirim mesajı ulaşır.",
        "Ev halkınızı bağlamadığınız sürece tüm ayarlarınız telefonunuzda kalır. Dinamik tarifede telefonunuz Bunny.net'ten fiyat bölgenizin fiyat dosyasını da alır.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Hava tahminini telefonunuz kendisi ister (Alman DWD gibi hava durumu servislerinin verileri). Her internet isteğinde olduğu gibi, hava durumu kaynağı IP adresinizi görür.",
        "Tahmininiz kendi yeriniz için yapılır. Telefonunuz Bunny.net'teki hava durumu dosyalarımızdan büyük bir bölgeyi indirir ve yerinizi kendisi seçer. Böylece kimse nerede yaşadığınızı öğrenmez. Her internet isteğinde olduğu gibi Bunny.net IP adresinizi görür, ama yerinizi veya ayarlarınızı görmez.",
        "Bright Sky yalnızca yedektir: kendi hava durumu dosyalarımızdan sonuç alınamazsa Android telefon hava durumunu Bright Sky'a sorar. Bright Sky o zaman konumunuzu yaklaşık 10\u00A0km'lik bir alana yuvarlanmış olarak alır. iPhone ve iPad'de değil.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Yalnızca ev halkınızı bağlarsanız.",
        "O zaman hangi cihazı ne zaman çalıştırdığınızın listesi ve evinizin ayarları (yer, çatı, cihazlar, sözleşme), Bunny.net'teki küçük betiğimizden şifrelenmiş olarak geçer. Bugün “Zaten yapıldı” olarak işaretlediğiniz cihaz da gönderilir. Bu hiçbir zaman tasarruf sayılmaz.",
        "Biz bunları okuyamayız. Ev halkından biri ayarlarınızı yalnızca bir düğmeyle devralır, asla kendiliğinden değil.",
      ];
  @override
  String get privacyAllesLezen =>
      "Tümünü oku";
  @override
  String get beloftesKop =>
      "Kontrol edebileceğiniz sözler";
  @override
  String get belofteAccount =>
      "Hesap yok";
  @override
  String get belofteAccountCheck =>
      "Bizde hesap açmazsınız ve bize hiç giriş yapmazsınız.";
  @override
  String get belofteTracking =>
      "Takip yok";
  @override
  String belofteTrackingCheck(String online) =>
      "“$online” bölümünde uygulamanın son isteklerini ve nereye gittiklerini görürsünüz.";
  @override
  String get belofteData =>
      "Verileriniz sizindir";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: tüm verileriniz tek bir dosyada.";
  @override
  String get belofteSom =>
      "Her tasarrufun bir hesabı var";
  @override
  String get belofteSomCheck =>
      "Bir tasarrufun yanındaki (i) simgesine dokunun.";
  @override
  String get belofteOnafhankelijk =>
      "Bağımsız";
  @override
  String get belofteOnafhankelijkCheck =>
      "Enerji şirketleriyle anlaşma yok. Reklam yok, abonelik yok.";
  @override
  String get helpVerbeterenTitel =>
      "SunMoment'i geliştirmeye yardım edin";
  @override
  String get helpVerbeterenKort =>
      "Önce kendiniz okuduğunuz birkaç sayıyı gönderin";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment'te takip yazılımı yok. Yardım etmek ister misiniz? O zaman bu sayıları gönderin. Onları aşağıda, e-postaya tam girecekleri gibi görürsünüz. Hiçbir şey kendiliğinden gitmez: e-postayı siz gönderirsiniz ve önce bir şey silebilirsiniz.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'yaklaşık\u00A0';
  @override
  String percent(Object n) => '%$n';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Sizin için her şey ücretsiz";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Güneş paneliniz yok ve gün boyu aynı fiyatı ödüyorsunuz. O zaman kilidi açılacak bir şey yok: uygulamadaki her şey ücretsiz kalır. Panel, ucuz saatler veya saatlik fiyatlar eklenirse, $dagen günlük ücretsiz denemeyi buradan kendiniz başlatabilirsiniz."
      : "Güneş paneliniz yok ve gün boyu aynı fiyatı ödüyorsunuz. O zaman kilidi açılacak bir şey yok: uygulamadaki her şey ücretsiz kalır. Panel, ucuz saatler veya saatlik fiyatlar eklenirse, $dagen günlük ücretsiz deneme o zaman başlar.";
  @override
  String get koopMens =>
      "Satın alımınız hava tahminlerinin masrafını karşılar ve uygulamayı reklamsız ve SunMoment hesabı olmadan tutar.";
  @override
  String get vergelijkEenUitleg =>
      "Gün boyu aynı fiyatı ödüyorsunuz. Ucuz saatli bir sözleşme size para kazandırır mı? Kendi bulduğunuz bir teklifin fiyatlarını girin.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Şu anki fiyatınız: kWh başına $prijs.";
  @override
  String get vergelijkGoedkoop =>
      "Ucuz saatlerdeki fiyat, her şey dahil";
  @override
  String get vergelijkDuur =>
      "Pahalı saatlerdeki fiyat, her şey dahil";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Önce kendi kWh fiyatınızı girin. Sonra uygulama karşılaştırabilir.";
  @override
  String get vergelijkEenAltijd =>
      "Bu fiyatlarla kendi fiyatınız her zaman daha düşük.";
  @override
  String get vergelijkUrenAltijd =>
      "Bu fiyatlarla ucuz saatli bir sözleşme her zaman daha ucuzdur. Pahalı saatlerdeki fiyatı bile kendi fiyatınızdan düşüktür.";
  @override
  String vergelijkDrempel(int procent) =>
      "Ucuz saatler ancak elektriğinizin ${percent(procent)} kadarından fazlasını ucuz saatlerde kullanırsanız para kazandırır.";
  @override
  String get vergelijkUurUitleg =>
      "Saatlik fiyatlı bir sözleşmeniz var. Ortalama ödediğinizi tek bir sabit fiyatla karşılaştırın.";
  @override
  String get vergelijkGemiddeld =>
      "kWh başına ortalama ödenen, her şey dahil (faturanızdan)";
  @override
  String get vergelijkVast =>
      "Karşılaştırılacak sabit fiyat, her şey dahil";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Saatlik fiyatlarla bu sabit fiyattan kWh başına yaklaşık $verschil daha az ödediniz.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Bu sabit fiyat, saatlik fiyatlarla ödediğinizden kWh başına yaklaşık $verschil daha düşük.";
  @override
  String get vergelijkGelijk =>
      "Bu fiyatlarla aşağı yukarı aynı tutuyor.";
  @override
  String get vergelijkZonderPrijzen =>
      "Yukarıdaki iki fiyatı da girin; uygulama bunları karşılaştırır.";
  @override
  String get vergelijkGrens =>
      "Burada yalnızca kWh fiyatı sayılır. Aylık sabit ücretler ve indirimler dahil değil; onları kendiniz karşılaştırın. Uygulama hiçbir tedarikçinin adını vermez.";
  @override
  String get prijzenVeranderdTitel =>
      "Fiyatlarınız değişti mi?";
  @override
  String get prijzenVeranderdTekst =>
      "Fiyatlar, örneğin yeni yılda veya yeni bir sözleşmeyle değişebilir. Son faturanıza bir bakın. Doğru fiyatlarla uygulamadaki tutarlar da doğru olur.";
  @override
  String get prijzenNakijken =>
      "Fiyatları kontrol et";
  @override
  String get prijzenKloppen =>
      "Hâlâ doğru";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Ülkenizin kuralları ve tutarları en son ${datumMetJaar(d)} tarihinde kontrol edildi.";
  @override
  String get stroomEnPrijs =>
      'Elektrik ve fiyat';
  @override
  String get zonnepanelenGeen =>
      'Güneş paneli: yok';
  @override
  String get geenAuto =>
      'Araç yok';
  @override
  String autoKort(int phases, int amps) =>
      'Araç: $phases faz, $amps\u00A0A';
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 araç';
  @override
  String get kwhPerBeurtVraag =>
      'Bir çalıştırma ne kadar elektrik harcıyor?';
  @override
  String kwhStandaard(String v) =>
      'Bilmiyor musunuz? $v olarak bırakın.';
  @override
  String get drogerSoortVraag =>
      'Nasıl bir kurutma makineniz var?';
  @override
  String get drogerCondens =>
      'Yoğuşmalı veya hava tahliyeli kurutma makinesi';
  @override
  String get drogerWarmtepomp =>
      'Isı pompalı kurutma makinesi';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Isı pompalı kurutma makinesi çok daha az elektrik harcar. Çalıştırma başına yaklaşık $kwh hesaplıyoruz. Bu bir tahmindir: tam değeri biliyorsanız aşağıda değiştirin.';
  @override
  String get stilleUrenUitleg =>
      'Uygulama, elektrik o saatlerde en ucuz olsa bile bu saatlere çalıştırma planlamaz. Komşularınız varsa kullanışlı.';
  @override
  String get stilleUrenVan =>
      'Başlangıç';
  @override
  String get wakkerUrenTitel =>
      'Ne zaman uyanıksınız?';
  @override
  String get stilleUren2Titel =>
      'Gündüz de bir dinlenme saati';
  @override
  String get stilleUrenTot =>
      'Bitiş';
  @override
  String get resetTitel =>
      'Bir ayar sıfırlandı';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Açılışta uygulama bir ayarı okuyamadı. Ayar yine başlangıçtaki gibi. Her şeyin doğru olduğunu Ayarlar\'da kontrol edin.' : 'Açılışta uygulama “$groep” bölümündeki bir ayarı okuyamadı. Ayar yine başlangıçtaki gibi. Her şeyin doğru olduğunu orada, Ayarlar\'da kontrol edin.';
  // r4-c
  @override
  String get crashKaartTitel => 'Bir şeyler ters gitti';
  @override
  String get crashKaartTekst =>
      'Bir rapor göndermek ister misiniz? Önce içinde ne olduğunu görürsünüz. Hiçbir şey kendiliğinden gönderilmez.';
  @override
  String get crashKaartKnop => 'Raporu görüntüle';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Bugün değil';
  @override
  String get vandaagNietAlle => 'Hepsi: bugün değil';
  @override
  String get alGedaanNietOpZon => 'Zaten yapıldı (güneşle değil)';
  @override
  String get alGedaanTeltNiet => 'Zaten yapıldı, güneşle değil. Tasarruf olarak sayılmaz.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: bugün değil veya zaten yapıldı';
  @override
  String drogerMorgen(String tijd) => 'Yarın $tijd saatinde kurutma makinesi güneş enerjisiyle çalışabilir.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'Kışın: pazar akşamı haftanın en iyi çamaşır günü, varsa. Güneşli bir günde de sabah bir bildirim.';
  @override
  String get meldingAvondSub =>
      'Güneşli bir günden önceki akşam: yarın için hazırlayacaklarınız.';
  @override
  String meldingGemist(int n) =>
      'Sabah bildiriminiz son günlerde $n kez gelmedi. Bunun nedeni çoğu zaman telefonun pil tasarrufu için uygulamayı durdurmasıdır.';
  @override
  String get balkUitlegKnop => 'Çubuklar ne anlama geliyor?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Güneş ve sıcaklık';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Bugün güneş en çok $from ile $to arası.'
          : 'Yarın güneş en çok $from ile $to arası.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Bugün az güneş var.' : 'Yarın az güneş var.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'En fazla $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'en fazla $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Çamaşırı dışarı mı asıyorsunuz? Güneş ve sıcaklık yardımcı olur. Uygulama yağmur yağıp yağmayacağını bilmez.';
  @override
  String somInJaar(int jaar, String som) => '$jaar yılında: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Verileriniz tek dosyada';
  @override
  String get verhuisUitleg =>
      'Ayarlarınızı ve kaydınızı tek bir dosyada toplayın. Dosyayı kendinize gönderin, örneğin e-postayla veya bulut alanınıza. Sonra yeni telefonunuzda burada açın. Dosya aynı zamanda verilerinizin okunabilir bir kopyasıdır.\n\nDosyada yaşadığınız yer var, bu yüzden yalnızca kendinizle paylaşın. Ev halkınızın anahtarı dosyada yok: yeni telefonu yeniden bağlayın. Satın alımınızı $instellingen → $volledigTitel bölümünde “$herstelKnop” ile geri alırsınız.';
  @override
  String get verhuisBewaren =>
      'Dosya oluştur ve paylaş';
  @override
  String get verhuisOpenen =>
      'Dosya aç';
  @override
  String get verhuisVervangVraag =>
      'Veriler taşınsın mı?';
  @override
  String get verhuisOverzetten =>
      'Taşı';
  @override
  String get verhuisKlaar =>
      'Tamam: verileriniz artık bu telefonda.';
  @override
  String get verhuisFoutGeenBestand =>
      'Bu bir SunMoment dosyası değil.';
  @override
  String get verhuisFoutNieuwer =>
      'Bu dosya SunMoment\'in daha yeni bir sürümünden. Önce uygulamayı güncelleyin.';
  @override
  String get verhuisFoutKapot =>
      'Bu dosya bozuk. Daha eski bir yedek gibi başka bir SunMoment dosyası seçin ya da yeni bir dosya oluşturun.';
  @override
  String get verhuisGeenDeelscherm =>
      'Bu telefonda paylaşım çalışmıyor.';
  @override
  String get verhuisHuizenOntbreken =>
      "Dikkat: bu dosyada yalnızca kullanımdaki ev var.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: verilerim';
  @override
  String get verhuisNotitie =>
      'SunMoment\'teki ayarlarınız ve kaydınız. Yeni telefonunuzda SunMoment\'i açın ve ilk ekranda “$alElders → $verhuisStart” seçeneğine dokunun. Ya da sonra: $instellingen → $grpApp → $jeGegevens. Yaşadığınız yeri içerir: yalnızca kendinizle paylaşın.';
  @override
  String get verhuisStart =>
      'Yeni telefon mu, yedek mi? Verilerinizi geri yükleyin';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Balkon panelinizde gölge var mı?'
      : 'Çatınızda gölge var mı?';
  @override
  String get schaduwUitleg =>
      'Güneşin önünde bir ağaç ya da ev mi var? Panellerinizin saat kaça kadar veya saat kaçtan itibaren gölgede kaldığını seçin. O saatlerde uygulama yalnızca gökyüzünün ışığını sayar, güneşin kendisini saymaz. Gölge mevsimlerle değişir, bu yüzden bu bir tahmindir.';
  @override
  String get schaduwTot =>
      'Gölge yaklaşık şu saate kadar';
  @override
  String get schaduwVanaf =>
      'Gölge yaklaşık şu saatten';
  @override
  String get schaduwGeen =>
      'Yok';
  @override
  String ampSpoken(int amps) => '$amps amper';
  @override
  String kwhSpoken(int kwh) => '$kwh kilovatsaat';
  @override
  String get autoKlaarVraag =>
      'Araç saat kaçta dolu olmalı?';
  @override
  String get autoKwhVraag =>
      'Genelde ne kadar şarj ediyorsunuz?';
  @override
  String get autoKwhUitleg =>
      'Olağan bir şarjın aküye yaklaşık kaç kWh eklediği. Birçok araç ve şarj istasyonu bunu şarjdan sonra gösterir. Bilmiyorsanız uygulama ucuz dönemin tamamını söyler.';
  @override
  String get autoKwhWeetNiet =>
      'Bilmiyorum';
  @override
  String get autoKwhAnders =>
      "Başka miktar";
  @override
  String get autoZelfZetten =>
      'Uygulama şarjı kendisi başlatmaz. Bu saati aracınızın uygulamasında veya şarj istasyonunda ayarlayın.';
  @override
  String get autoTijdMaaktNietUit =>
      "Araç: fiyatlar saatten saate neredeyse değişmiyor. Saat, faturanızı (neredeyse) değiştirmez.";
  @override
  String get autoPrijzenNogNiet =>
      "Araç: aracın dolu olması gereken saate kadarki saatlik fiyatlar henüz açıklanmadı. Genellikle öğleden sonra veya akşam açıklanır.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Bu telefondaki ayarlar ve kayıt, dosyadakilerle değiştirilecek.'
      : 'Bu telefondaki ayarlar ve kayıt, $datum tarihli dosyadakilerle değiştirilecek.';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Ev halkınız bunu fark eder: bu telefondaki çalıştırmalar değiştirilir.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Yalnızca $naam evi değiştirilir. Diğer evleriniz olduğu gibi kalır.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "Dosyadaki diğer evler eklenmez: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "Dosyadaki diğer evler eklenir: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Araç: $from ile $to arasında şarj edin. Elektrik o zaman en ucuz.'
          : 'Araç: $from ile $to arasında şarj edin ($kwh\u00A0kWh). Elektrik o zaman en ucuz.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Araç: saat $to olana kadar elektrik her saat aynı ucuzlukta. Size uygun olduğunda şarj edin.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Araç: $from ile $to arasında şarj edin ($kwh\u00A0kWh). Yalnızca ucuz saatler buna yetmez.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Araç: $to saatine kadar $kwh\u00A0kWh için yeterli zaman yok. $from ile $to arasında şarj edin.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Bu sürede yaklaşık $fits\u00A0kWh sığar. Daha fazlasını mı istiyorsunuz? $waar bölümünde aracın dolu olması gereken saati daha geç bir saate alın.';
  // top10-c
  @override
  String get feedbackZin =>
      'Bu cümle yanlış';
  @override
  String get feedbackZinUitleg =>
      'Uygulamada yanlış ya da tuhaf okunan bir cümle mi var? Aşağıya aynen yazın ve nasıl daha iyi olacağını ekleyin. Dilinizi ve son ekranların adlarını da göndeririz; bunları aşağıda görürsünüz.';
  @override
  String get feedbackZinSjabloon =>
      'Uygulamadaki cümle:\n\nŞöyle daha iyi:\n';
  @override
  String get maandDelenTip =>
      'Resim olarak paylaş';
  @override
  String get deelPlaatjeUitleg =>
      'Paylaşacağınız resim bu. Üzerinde isim ya da yer yok.';
  @override
  String get deelOpPlay =>
      'SunMoment · Google Play\'de';
  @override
  String get deelInAppStore =>
      'SunMoment · App Store\'da';
  @override
  String get weerdataKortZonder =>
      'Hava durumu: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      '${weekdagLang(weekday)} gününden itibaren akünüz zor yetecek.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      '${weekdagLang(weekday)} gününden itibaren akünüz zor yetecek. Çamaşır için ondan önceki en iyi gün: ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'O saatte bir kWh $at, sıradan bir saatte $normal. Bu daha ucuz değil, bu yüzden uygulama burada tasarruf saymaz.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Kış: az güneş';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Balkon güneş setiniz yaklaşık ${maandNaam(maand)} ayına kadar az güneş alıyor. Güneşli bir günde en iyi zamanı yine burada görürsünüz.'
      : 'Panelleriniz yaklaşık ${maandNaam(maand)} ayına kadar az güneş alıyor. Güneşli bir günde en iyi zamanı yine burada görürsünüz.';
  @override
  String netTip(String van, String tot) =>
      "Şebeke için iyi: $van ile $tot arasında olabildiğince az elektrik kullanın. Işık, televizyon ve dizüstü bilgisayar sorun değil.";
  @override
  String get netTipBron =>
      'Kaynak: Hollanda hükümeti (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Tarayıcınızda açılır';
  @override
  String get nieuwTitel =>
      'Yenilikler';
  @override
  String get nieuwTekst =>
      "Artık sayacınızı, invertörünüzü veya ev bataryanızı çoğunlukla kendi wifi'nizde bağlayabilirsiniz. Böylece şu an gerçekten ne olduğunu, “$meerKnop” altındaki grafiklerde de görürsünüz.";
  @override
  String get onlineTitel =>
      'Uygulama internette ne yaptı?';
  @override
  String get onlineUitleg =>
      'Uygulamanın internetten bir şey aldığı veya gönderdiği son 50 kez. Bu liste telefonunuzda kalır. “Başarısız” mı yazıyor? Bir süre internetiniz olmadıysa bu normaldir. Uygulama daha sonra tekrar dener. Bunny.net ve Bright Sky, uygulamanın hava durumunu ve fiyatları aldığı sunuculardır. Bu listede olmayanlar: satın alma, bahşiş ve değerlendirme. Bunları telefonunuz Google Play veya App Store ile kendisi yapar.';
  @override
  String get onlineLeeg =>
      'Henüz bir şey yok.';
  @override
  String get onlineWissen =>
      "Listeyi temizle";
  @override
  String get onlineVaakGelezen =>
      "Uygulamanın her dakika internetten okuduğu şeyler, örneğin internet üzerinden bir cihaz, burada yalnızca son 10 kez görünür.";
  @override
  String get onlineWeerBestanden =>
      'Hava durumu (kendi hava dosyalarımız, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Hava durumu (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Elektrik fiyatları (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Şebeke tarifesi (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Gönderilen: yerleşim yerinizin çevresinde büyük bir alan (yaklaşık bir ülke büyüklüğünde). Oturduğunuz yer değil.';
  @override
  String get onlineStuurtPlaats =>
      'Gönderilen: yerleşim yeriniz, yaklaşık 10\u00A0km\'ye yuvarlanmış, ve tarih';
  @override
  String get onlineStuurtZone =>
      'Gönderilen: fiyat bölgeniz ve tarih';
  @override
  String get onlineStuurtNetbedrijf =>
      'Gönderilen: dağıtım şirketiniz';
  @override
  String get onlineStuurtNiets =>
      'Gönderilen: sizinle ilgili hiçbir şey';
  @override
  String get onlineStuurtHuis =>
      'Gönderilen: haneniz ve bu telefon için rastgele birer kod (telefon numaranız değil) ile bir kontrol numarası. Gerisi şifreli.';
  @override
  String get onlineGelukt =>
      'Başarılı';
  @override
  String get onlineNietNieuw =>
      'Başarılı, yeni bir şey yok';
  @override
  String get onlineMislukt =>
      'Başarısız';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Şebekeye verilen kWh başına masraf';
  @override
  String get tariefKostenVraag =>
      'Şebekeye verdiğiniz her kWh için ne ödüyorsunuz? Hiçbir şey ödemiyorsanız boş bırakın.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'Bu, elektrik fiyatınızdan fazla. $amount mı demek istediniz?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Mahsuplaşmanız olduğu sürece kendiniz kullandığınız her kWh şebekeye verme masrafından tasarruf sağlar: yaklaşık $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Mahsuplaşmanız olduğu sürece zamanlama pek az tasarruf sağlar. Şebekeye verme masrafı ödüyor musunuz? “Elektrik fiyatınız” bölümüne girin.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Tarifenizle, kendiniz kullandığınız her kWh şimdi $now (şebekeye verme masrafı), $fromYear yılından itibaren ise $later kazandırır.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Kendi tarifenizle: elektrik almak kWh başına $prijs, şebekeye vermek $terug getirir ve $kosten tutar. Kendiniz kullandığınız her kWh bu yüzden $verschil kazandırır.';
  @override
  String somSalderenKosten(String kosten) =>
      'Mahsuplaşmanız olduğu sürece şebekeye verdiğiniz, aldığınızdan düşülür. Ama şebekeye verme masrafını verdiğiniz her şey için ödersiniz. Kendiniz kullandığınız her kWh bu yüzden $kosten kazandırır.';
  @override
  String get bronTerugleverkosten =>
      'Şebekeye verme masrafı: yıllık hesap özetinizden veya fiyat listenizden kendinizin girdiği tutar.';
  @override
  String get waarom =>
      'Neden?';
  @override
  String get waaromMoment =>
      'Neden bu saat?';
  @override
  String waaromVan(String naam) =>
      '$naam: neden bu saat?';
  @override
  String get zoRekenenWe =>
      'Böyle hesaplıyoruz';
  @override
  String get bronnenKop =>
      'Kaynaklar';
  @override
  String get weerBronHint => 'Hava durumu kaynağını gösterir';
  @override
  String get alleBronnen =>
      'Tüm kaynaklar';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'Sıradan bir saatte ($van ile $tot arasında başlatınca) bu ortalama ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'Uygulama başlangıç saatlerini yarım saat arayla karşılaştırır ve güneşin çalıştırmaları en iyi karşıladığı saati seçer.';
  @override
  String get regelNaWas =>
      'Kurutma makinesi ancak çamaşır makinesi bitince başlar.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Artık günün en güneşli kısmına sığmıyor. Sonrasında güneş hâlâ ${approxPercent(pct)} karşılıyor; ${percent(min)} ve üzerinde uygulama yine de planlar.';
  @override
  String get regelNaElkaar =>
      'İki cihaz asla aynı anda ısıtmaz: bir sonraki, öncekinin ısıtması bitince başlar.';
  @override
  String regelTimerPast(String uren) =>
      'Zamanlayıcınız en fazla $uren ileriye ayarlanabilir; bu saat bunun içinde.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Zamanlayıcınız en fazla $uren ileriye ayarlanabilir. Bu yüzden onu $tijd itibarıyla kurarsınız.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Gündüz evde birinin olduğunu söylediniz.'
      : 'Gündüz evde kimsenin olmadığını söylediniz. O zaman çalıştırmayı zamanlayıcı başlatır, kurutma makinesi ise yalnızca evde biri varken çalışır.';
  @override
  String regelThuiskomst(String tijd) =>
      'Eve $tijd gibi geliyorsunuz: çalıştırma tam o sırada biter.';
  @override
  String get regelOffGrid =>
      'Şebekeden bağımsız: uygulama yalnızca akünüzün ve invertörünüzün kaldırabileceğini planlar.';
  @override
  String waaromSchatting(String tijd) =>
      'Bu, $tijd itibarıyla alınan hava tahminine dayanan bir tahmindir. İleriye gittikçe daha belirsiz.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'En iyi saatte panelleriniz sıradan bir saate göre yalnızca ${approxKwh(kwh)} daha fazla kendi güneşini verir. $grens\u00A0kWh altında uygulama saat söylemez.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag bir yıkama güneşinizden ${approxKwh(kwhDag)} alabilir; ${isToday ? 'bugün' : 'yarın'} ise ${approxKwh(kwhNu)}. Uygulama ancak sonraki bir gün en az $grens\u00A0kWh fazla verirse “bekleyin” der.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Kendi tarifenizle: elektrik almak kWh başına $prijs, şebekeye vermek $terug getirir. Kendiniz kullandığınız her kWh bu yüzden $verschil kazandırır.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Kendi tarifenizi girmediniz. Uygulama ülkenizin tahminiyle hesaplar: kendiniz kullandığınız bir kWh $bereik kazandırır. Alt değeri alırız: $laag.';
  @override
  String get bronSchatting =>
      'Ülkeniz için tahmin: SunMoment\'in elektrik fiyatları ve şebekeye verilen elektrik ödemeleri üzerine kendi araştırması (Ekim–Kasım 2026).';
  @override
  String get somNietGeteld =>
      'Sayılmayan: diğer elektrik tüketiminiz ve bir ev bataryasının yaptığı.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Yalnızca “$aan” ya da “$timer” ile işaretlediğiniz çalıştırmalar sayılır.';
  @override
  String somBeurten(int n, String kwh) => '$n çalıştırma: toplam ${approxKwh(kwh)} fazladan kendi güneşiniz.';
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Sıradan saat ($van–$tot): ortalama kWh başına $prijs.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Alışkanlığınız ($uren): ortalama kWh başına $prijs.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam planlanan saatte: ortalama kWh başına $prijs.';
  @override
  String get somPrijzenEigen =>
      'Fiyatlar: sizin girdikleriniz.';
  @override
  String somPrijzenVast(String bron) =>
      'Fiyatlar: bu saatlerin sabit fiyatları ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Bugün" : "Yarın"} $van–$tot arası fiyat sıfırın altında olabilir. Bu bir tahmin, yani kesin değil. Zaten çalıştırmanız gereken ne varsa o zaman çalıştırın.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Fiyat şu an sıfırın altında olabilir, $tot saatine kadar. Bu bir tahmin, yani kesin değil. Zaten çalıştırmanız gereken ne varsa şimdi çalıştırın.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "$van ile $tot arasında fiyat sıfırın altında olabilir: şebekeye elektrik vermek o zaman size para kaybettirebilir. O saatlerde olabildiğince kendiniz kullanın.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Çalıştırma sırasında tahmini fiyat: ortalama kWh başına $prijs, büyük olasılıkla $lo ile $hi arasında. O gün sıradan bir saatte ($van–$tot): ortalama $gewoon. Bu bir tahmin, borsa fiyatı değil.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Çalıştırma sırasında borsa fiyatı: ortalama kWh başına $prijs. O gün sıradan bir saatte ($van–$tot): ortalama $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Dağıtım şirketinizin şebeke tarifesiyle, vergiler ve tedarikçi payı hariç.'
      : 'Vergiler, şebeke bedelleri ve tedarikçi payı hariç.';
  @override
  String regelWakker(String van, String tot) =>
      'Elle açtıklarınızı ve kurutma makinesini uygulama yalnızca $van ile $tot arasında planlar.';
  @override
  String get regelGoedkoopst =>
      'Uygulama hâlâ mümkün olan en ucuz saati seçer.';
  @override
  String get somGoedkoopBeurt =>
      'Her çalıştırmada fiyat farkına bakarız: karşılaştırma fiyatı eksi o andaki fiyat. Bu fark çarpı çalıştırmanın kWh değeri tasarrufunuzdur. İşaretlediğiniz andaki kendi fiyatlarınızla hesaplarız.';
  @override
  String get somTip =>
      'İpucu başına: kaynaktaki kWh × kendi fiyatınız.';
  @override
  String somMetUren(String som) =>
      'Ucuz saatlerinizle: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Tek fiyatla: $som';
  @override
  String somOpZon(String som) =>
      'Kendi güneşinizle: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Ucuz saatler ve ipuçları: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Güneş: ${approxKwh(zon)}. Sabit tüketim: ${approxKwh(vast)}. Planlanan çalıştırmalar: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Akü: gün başında ${approxKwh(begin)}, gün sonunda ${approxKwh(eind)}.';
  @override
  String ogSomKrap(String reserve) =>
      '“Zor yetecek” demek: akü gün sonunda ${approxKwh(reserve)} altında kalır ya da biter. Uygulama bu kadarını kendisi yedek olarak ayırır.';
  @override
  String get taalLandWijzig => 'Değiştir';
  @override
  String get beveiligingMail =>
      'Güvenlik sorunu mu var? Bize e-posta gönderin.';
  @override
  String get meldingAanzetten => 'Aç';
  @override
  String get urenOntbreken =>
      'Hangi saatlerin daha ucuz olduğunu seçin. O zamana kadar uygulama tek fiyatla hesaplar.';
  @override
  String urenVerlopen(String naam) =>
      'Uygulama, saatlerinizin ($naam) hâlâ doğru olduğundan emin değil. Uygulamayı güncelleyin veya ucuz saatlerinizi kendiniz girin. O zamana kadar uygulama tek fiyatla hesaplar.';
  @override
  String get urenKiezen =>
      'Ucuz saatlerinizi seçin';
  @override
  String get uurprijzenNogNiet =>
      "Bu günün saatlik fiyatları henüz gelmedi. Yarının fiyatları genellikle öğleden sonra veya akşam gelir.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Bağlantı yok, bu yüzden bu günün saatlik fiyatları gelmedi.";
  @override
  String dektMetZon(int pct) => 'Güneş ${approxPercent(pct)} karşılar.';
  @override
  String dektKort(int pct) => 'güneş ${approxPercent(pct)}';
  @override
  String morgenTijd(String tijd) => 'yarın $tijd';
  @override
  String startMorgenRond(String tijd) => 'Başlangıç yarın yaklaşık $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Dağıtım şirketiniz Doğu Danimarka\'da (DK2), yeriniz Batı Danimarka\'da (DK1). Uygulama dağıtım şirketinizin fiyatlarını kullanır.'
      : 'Dağıtım şirketiniz Batı Danimarka\'da (DK1), yeriniz Doğu Danimarka\'da (DK2). Uygulama dağıtım şirketinizin fiyatlarını kullanır.';
  @override
  String get teWeinigZonKort =>
      'Panelleriniz cihazlarınız için çok az elektrik üretiyor.';
  @override
  String get huisOnder16 =>
      '16 yaşından küçük müsünüz? Önce anne veya babanıza sorun.';
  @override
  String get huisQrUitleg =>
      'Yan yana mısınız? Bu kodu diğer telefonla tarayın: $huisHebCode, sonra $huisScan.';
  @override
  String get huisQrLabel =>
      'QR kodu. Diğer telefonla tarayın';
  @override
  String get huisScan =>
      'Kodu tara';
  @override
  String get huisScanUitleg =>
      'Kamerayı diğer telefondaki QR koda tutun.';
  @override
  String get huisGeenCamera =>
      'Kamera burada çalışmıyor. Kodu yapıştırın veya yazın.';
  @override
  String get kwhWatIs =>
      'kWh nedir?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh bir elektrik miktarıdır. Uygulama bir yıkamayı yaklaşık $wasKwh\u00A0kWh olarak sayar.';
  @override
  String get zonBalkUitleg =>
      'Çubuk ne kadar uzunsa o gün o kadar çok güneş var.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Panelleriniz ${isToday ? 'bugün' : 'yarın'} cihazlarınız için çok az elektrik üretiyor. Size uygun olduğunda çalıştırın.';
  @override
  String get zonVergelijk =>
      clockTexts('07:00–22:00 arası sıradan bir zamanla karşılaştırıldı: yalnızca kendi güneşinizden gelen ek elektrik tasarruf sayılır.');
  @override
  String get checkMeldingKlaar => 'Bir sonraki bildirim planlandı';
  @override
  String get checkMeldingGeen =>
      'Şu anda planlanmış bildirim yok. Yaklaşan uygun bir an yoksa veya bildirim günlerinizden biri değilse normaldir.';
  @override
  String get checkGeplandGeenPanelen =>
      'Planlanmış sabah bildirimi yok. Bugün başka ucuz bir an kalmadıysa veya bugün bildirim günlerinizden biri değilse normaldir.';
  @override
  String proefStartKort(int dagen) =>
      'Deneme, düğmeye dokunduğunuzda başlar ve $dagen gün sürer.';
  @override
  String get plaatsVraag =>
      'Nerede yaşıyorsunuz?';
  @override
  String get apparatenVraag =>
      'Hangi cihazları kullanıyorsunuz?';
  @override
  String get meldingGoedkoop =>
      'Ucuz saatler için bana bildirim gönder';
  @override
  String get ogOpHetNet =>
      'Şebekeye bağlı';
  @override
  String get koopGeeftJe =>
      'Tek seferlik satın alımla şunlara sahip olursunuz:';
  @override
  String get netbedrijfGeen =>
      'Bu adla bir dağıtım şirketi bulunamadı.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Alışkanlığınızla karşılaştırıldı: o günün $uren arası ortalama fiyatı.';
  @override
  String planScheeltGewoonte(String money) =>
      'Alışkanlığınıza göre bu plan size yaklaşık $money kazandırır';
  @override
  String get netbedrijfVraag =>
      'Dağıtım şirketiniz';
  @override
  String get netbedrijfHint =>
      'Adı faturanızda yazar.';
  @override
  String get netbedrijfZoek =>
      'Ara';
  @override
  String get netbedrijfNietGeladen =>
      'Liste yüklenemedi. İnternet bağlantınızı kontrol edip tekrar deneyin.';
  @override
  String get contractCheckTitel =>
      'Sözleşmeniz size uyuyor mu?';
  @override
  String get contractCheckKanNiet =>
      'Sözleşmeniz size uyuyor mu? Bu sözleşme için uygulama bunu henüz hesaplayamıyor.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Geçen ayki çalıştırma sayısı: $beurten. Ucuz saatlerinizle ${approx(eigen)}, tek fiyatla ${approx(een)} tuttu.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      '$sinds tarihinden beri çalıştırma sayısı: $beurten. Ucuz saatlerinizle ${approx(eigen)}, tek fiyatla ${approx(een)} tuttu.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Geçen ayki çalıştırma sayısı: $beurten/$nodig. Sözleşme kontrolü $nodig çalıştırmadan itibaren görünür.';
  @override
  String get contractCheckPast =>
      'Bu cihazlar için sözleşmeniz size uyuyor.';
  @override
  String get contractCheckNiet =>
      'Bu cihazlar için tek fiyat daha ucuz olurdu.';
  @override
  String get contractCheckScope =>
      'Yalnızca çamaşır makinesi, bulaşık makinesi ve kurutma makinesi için. Elektriğinizin geri kalanı sayılmaz.';
  @override
  String get prijsEenVergelijk =>
      'Bütün gün tek fiyat (karşılaştırmak için)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Ucuzlayınca bildirim';
  @override
  String get nuGoedkoopUitleg =>
      'Ucuz saatler başladığında ve makinenizin çalıştığını henüz işaretlemediyseniz.';
  @override
  String get nuGoedkoopTitel =>
      'Şimdi ucuz';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'İyi bir an: $apparaten. $tot saatine kadar ucuz.';
  @override
  String proefStartTitel(int dagen) =>
      'SunMoment\'i $dagen gün ücretsiz deneyin';
  @override
  String proefStartUitleg(int dagen) =>
      'Deneme, düğmeye dokunduğunuzda başlar ve $dagen gün sürer. Sonrasında yalnızca bugünün en güneşli anı ücretsiz kalır.';
  @override
  String get proefStartDicht =>
      'Deneme bittikten sonra, satın alana kadar şunlar kapanır:';
  @override
  String proefStartPrijs(String prijs) =>
      'Tam sürümün fiyatı tek seferlik $prijs. Abonelik yok.';
  @override
  String proefStartKnop(int dagen) =>
      '$dagen gün ücretsiz başlat';
  @override
  String proefGestart(int dagen) =>
      'Denemeniz başladı: $dagen gün boyunca her şey açık.';
  @override
  String proefUitlegVast(int dagen) =>
      'Deneme, başlattığınız günden itibaren $dagen gün sürer.';
  @override
  String get winkelWegIos =>
      'App Store\'a şu anda ulaşılamıyor. App Store\'u açın, oturum açtığınızdan emin olun ve tekrar deneyin.';
  @override
  String get geenAankoopIos =>
      'Bu Apple hesabında satın alma bulunamadı.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Son otomatik güncelleme: $tijd. Bildirimlerin doğru kalması için SunMoment\'i arada bir açın.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      '$tijd bildirimi henüz gelmedi.';
  @override
  String get hulpIntroIos =>
      'Bildirimlerin gelmeye devam etmesi için:';
  @override
  List<String> get hulpStappenIos => const [
        'SunMoment\'i arada bir açın. Uygulama o zaman sonraki günlerin bildirimlerini hazırlar.',
        'Bildirimlerin açık olduğunu kontrol edin: Ayarlar → Bildirimler → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Arka Planda Uygulama Yenile\'yi açın: Ayarlar → Genel → Arka Planda Uygulama Yenile → SunMoment. Düşük Güç Modu bunu duraklatır.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Ana ekranda boş bir yere basılı tutun. Sonra SunMoment widget\'ını ekleyin.';
  @override
  String get vooruitTitel =>
      'Bugün güneş çıkabilir';
  @override
  String get vooruitTekst =>
      'Hava tahmini eski. Bugünün planını görmek için SunMoment\'i açın.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'Deneme sürenizde: ${[
        if (beurten > 0) '$beurten çalıştırma',
        if (tips > 0) '$tips ipucu',
      ].join(' ve ')}, ${approxKwh(kwh)} kullanıldı${geld == null ? '' : '. Bu size tahminen $geld kazandırdı.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      '${approxStart(beurten)} çalıştırma daha, sonra $prijs geri kazanılmış olur.';
  @override
  String proefAlTerug(String prijs) =>
      'Tahminen bu, SunMoment\'in fiyatı olan $prijs tutarından bile fazla.';
  @override
  String get terugverdiendTitel =>
      'SunMoment kendini amorti etti (tahmini)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Başladığınızdan beri size ${approx(bespaard)} tasarruf sağladı. SunMoment\'in fiyatı $prijs idi.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Nasıl çalışır: uygulama en güneşli günleri seçer, haftada 2 ya da 3 kadar, ${timer ? 've zamanlayıcıyı kaç saate ayarlayacağınızı söyler' : 've cihazınızı saat kaçta çalıştıracağınızı söyler'}. Bulutlu gün mü? O zaman beklemeye değip değmediğini söyler.${knop ? ' Yaptığınızda “${timer ? timerGezet : gedaan}” düğmesine dokunun; başka bir şey hatırlamanız gerekmez.' : ''}'
      : 'Nasıl çalışır: her gün, bugün tasarruf için neler yapabileceğinizi görürsünüz. Yaptığınızda düğmeye dokunun: böylece uygulama ne kadar tasarruf ettiğinizi sayar.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Bugün ucuz' : 'Yarın ucuz'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Saat önemli değil';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Akü bu akşam ${approxPercent(pct)}' : 'Akü yarın akşam ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Elektrik fiyatınızda saat önemli değil. Bu yüzden uygulama bildirim göndermez.';
  @override
  String get ritmeElkeDag => 'Her gün';
  @override
  String get panelenOngeveer => 'Yaklaşık kaç panel?';
  @override
  String panelenGeschat(String panelen) =>
      'Uygulama o zaman $panelen ile hesaplar. Plan bir tahmindir.';
  @override
  String get meerDetails => 'Daha fazla ayrıntı';
  @override
  String get meesteZon => 'en çok güneş';
  @override
  String get panelenVraag =>
      'Güneş paneliniz var mı?';
  @override
  String get contractVraag =>
      'Elektriği nasıl ödüyorsunuz?';
  @override
  String get contractEen =>
      'Gün boyu aynı fiyat';
  @override
  String get contractVast =>
      'Belli saatlerde daha ucuz';
  @override
  String get contractUur =>
      "Her saat veya çeyrek saatte farklı fiyat";
  @override
  String get contractHint =>
      'Faturanıza bakın. kWh başına iki ya da daha fazla farklı fiyat varsa: belli saatlerde daha ucuz. Tek fiyat ya da iki kez aynı fiyat varsa: gün boyu aynı fiyat.';
  @override
  String get contractDk =>
      clockTexts('Neredeyse her dağıtım şirketi 17:00–21:00 arası daha fazla alır. Uygulama bunu hesaba katar.');
  @override
  String get contractUurGeen =>
      "Uygulama bölgeniz için saatlik fiyatları gösteremiyor. Bunlar için tedarikçinizin uygulamasına bakın.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Uygulama burada şimdilik saatlik fiyatları artık göstermiyor: bu fiyatları artık kullanmamıza izin yok. Bunlar için tedarikçinizin uygulamasına bakın.";
  @override
  String get welkeUren =>
      'Hangi saatler daha ucuz?';
  @override
  String get eigenUren =>
      'Kendi saatlerim';
  @override
  String get goedkoopVan =>
      'Ucuz başlangıç';
  @override
  String get goedkoopTot =>
      'bitiş';
  @override
  String get weekendGoedkoop =>
      'Tüm hafta sonu ucuz';
  @override
  String get extraBlok =>
      'Bir ucuz zaman dilimi daha';
  @override
  String get weekendEigenUren =>
      'Hafta sonu başka ucuz saatler';
  @override
  String get seizoenEigenUren =>
      'Yazın veya kışın başka ucuz saatler';
  @override
  String get seizoenUitleg =>
      'Başka saatlerin geçerli olduğu ayları seçin. Diğer aylarda yukarıdaki saatler geçerlidir.';
  @override
  String get seizoenMaanden =>
      'Hangi aylarda?';
  @override
  String get seizoenGeenMaand =>
      'En az bir ay seçin. Ay seçmezseniz bu saatler hiçbir zaman geçerli olmaz.';
  @override
  String get seizoenWeekendVoorrang =>
      'Hafta sonu, bu aylarda da hafta sonu için seçtiğiniz saatler geçerlidir.';
  @override
  String get nlVoorstel =>
      'Genellikle böyledir. Bazı bölgelerde farklıdır: sözleşmenize bakın.';
  @override
  String get prijzenVraag =>
      'Bir kWh ne kadar? Boş bırakabilirsiniz.';
  @override
  String get bandLaag =>
      'Ücretsiz ya da çok ucuz';
  @override
  String get bandDal =>
      'Ucuz saatler';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Programın bir kısmı ucuz saatlerde çalışır ($tijd).";
  @override
  String get bandMidden =>
      'Normal saatler';
  @override
  String get bandPiek =>
      'Pahalı saatler';
  @override
  String get prijsPerKwh =>
      'kWh fiyatı';
  @override
  String get geenGoedkoopMoment =>
      'Bugün artık ucuz bir saat kalmadı.';
  @override
  String get heleDagGoedkoop =>
      'Bugün gün boyu düşük tarifeniz geçerli. Saat önemli değil.';
  @override
  String get eenPrijs =>
      'Gün boyu aynı fiyatı ödüyorsunuz. O yüzden saat önemli değil.';
  @override
  String get prijsUitnodiging =>
      'Fiyatlarınızı girin, ne kadar tasarruf ettiğinizi görün.';
  @override
  String get prijzenInvullen =>
      'Fiyatları gir';
  @override
  String get goedkoopTitel =>
      'Ucuz saatler ve ipuçları';
  @override
  String get goedkoopUitleg =>
      clockTexts('O günün 07:00–22:00 arası ortalama fiyatıyla karşılaştırıldı.');
  @override
  String get tipKop =>
      'İpucu';
  @override
  String get tipWas30 =>
      '40\u00A0°C yerine 30\u00A0°C\'de yıkayın. Makine böylece elektriğin yalnızca üçte biri ile yarısı kadarını harcar.';
  @override
  String get tipWasEco =>
      'Eco 40-60 programını seçin. Pamuklu programa göre ortalama %25 daha az elektrik harcar.';
  @override
  String get tipWasVol =>
      'Her zaman tam dolu tamburla yıkayın.';
  @override
  String get tipVaatEco =>
      'Bulaşık makinesini eco programına alın. %25\'ten fazla elektrik tasarrufu sağlar.';
  @override
  String get tipVaatVol =>
      'Bulaşık makinesini ancak tamamen dolunca çalıştırın. Böylece daha seyrek çalışır: dörtte üç dolu yerine her zaman dolu çalıştırmak neredeyse %20 elektrik tasarrufu sağlar.';
  @override
  String get tipVoorspoelen =>
      'Bulaşıkları önceden sıcak suyla durulamayın.';
  @override
  String get tipLijn =>
      'Bugün hava güneşli. Kurutma makinesi yerine çamaşırı dışarı asın.';
  @override
  String get tipWarmtepomp =>
      'Isı pompalı kurutma makinesi normal bir makineye göre yaklaşık %70 daha az elektrik harcar.';
  @override
  String get doeIk =>
      'Yapıyorum';
  @override
  String get nietVoorMij =>
      'Bana göre değil';
  @override
  String get tipGeteld =>
      'Sayıldı';
  @override
  String contractHintLand(String naam) =>
      'Faturada adı: $naam.';
  @override
  String bron(String b) =>
      'Kaynak: $b';
  @override
  String dalKwh(String kwh) =>
      'Ucuz saatlerde ${approxKwh(kwh)}';
  @override
  String tipScheelt(String x) =>
      'Her seferinde ${approx(x)} tasarruf.';
  @override
  String goedkoopWeek(int n) =>
      'Bu hafta ucuz saatlerde $n kez';
  @override
  String tipsAantal(int n) =>
      'Uygulanan ipuçları: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Ucuz: $uren${weekend ? ', tüm hafta sonu' : ''}${zondag ? ', pazar günü tüm gün' : ''}${feestdagen ? ' ve resmi tatillerde' : ''}';
  @override
  String get huisNieuweCode =>
      'Yeni bağlantı kodu oluştur';
  @override
  String get huisNieuweCodeVraag =>
      'Kodu, çalıştırmalarınızı görmemesi gereken biri biliyorsa bunu yapın; örneğin eski bir telefonda. Bu telefon bundan sonra yalnızca yeni kodu kullanır. Ev halkınızdaki diğer telefonlara yeni kodun kısa sürede bir kez girilmesini isteyin: o zamana kadar eski kodu bilen kişi, onların paylaştıklarını hâlâ görebilir.';
  @override
  String get huisNieuweCodeKnop =>
      'Yeni kod oluştur';
  @override
  String get huisNieuweCodeGemaakt =>
      'Yeni kod oluşturuldu. Ev halkınızdaki diğer telefonlara gönderin.';
  @override
  String get huisVerhuisd =>
      'Ev halkınızdan biri yeni bir kod oluşturdu. Yeni kodu isteyin ve aşağıya girin.';
  @override
  String get huisOpnieuwKoppelen =>
      'Bir yedek geri yüklendikten sonra bu telefon artık bağlı değil. Yeniden bağlayın.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Bildirim $tijd için planlandı.',
        DayNote.sent => 'Bildirim $tijd saatinde gönderildi.',
        DayNote.heldBack => '$tijd bildirimi henüz gelmedi: Android onu bekletiyor.',
        DayNote.off => 'Bildirim yok: sabah bildirimi kapalı.',
        DayNote.quiet => 'Bildirim yok: bildirimlere ara verildi.',
        DayNote.noForecast => 'Bildirim yok: henüz hava tahmini yoktu.',
        DayNote.trialOver => 'Bildirim yok: deneme süresi sona erdi.',
        DayNote.trialNotStarted => 'Bildirim yok: deneme süresi henüz başlamadı.',
        DayNote.otherZone => 'Bildirim yok: telefonunuz başka bir saat dilimindeydi.',
        DayNote.noGoodMoment => 'Bildirim yok: güneşli iyi bir an yok.',
        DayNote.rhythm => 'Bildirim yok: en güneşli günlerinizden biri değil.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Bildirim yok: güneş önceki günlerle aynı ve o günler için zaten bildirim gönderildi.',
        DayNote.notRun => 'Bildirim yok: uygulama plan yapamadı.',
      };
  @override
  String get meldingPerDag => 'Gün gün';
  @override
  String get checkAllesGoed => 'Bu telefonda bildirim için her şey hazır.';
  @override
  String get fixMeldingen => 'Bildirimleri aç';
  @override
  String get fixBatterij => 'Pil ayarını aç';
  @override
  String fixUitleg(String merk) => '$merk için yardım';
  @override
  String zonKwh(String kwh) => 'Kendi güneşinizden ${approxKwh(kwh)}';
  @override
  String planScheelt(String money) => 'Bu plan size yaklaşık $money kazandırır';
  @override
  String get overzichtTitel =>
      "Tasarrufunuz";
  @override
  String get dezeWeek => 'Bu hafta';
  @override
  String get dezeMaand => 'Bu ay';
  @override
  String get sindsBegin => 'Başladığınızdan beri';
  @override
  String waardVanaf(String money, int year) =>
      'Mahsuplaşma bittiğinde ($year), aynı miktarda kendi güneşinizin değeri ${approx(money)} olur. O zamana kadar yaptıklarınız hâlâ mahsuplaşmaya girer.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Tahmin: her çalıştırmanın yaklaşık tükettiği. Para: kendi güneşinizden gelen ek elektrik, çarpı bunun bir kWh\'inin şebekeye verilenden ne kadar fazla değerli olduğu.'
      : 'Tahmin: her çalıştırmanın yaklaşık tükettiği.';
  @override
  String get overzichtSamen =>
      'Hafta ve ay tüm ev halkını sayar. Başladığınızdan beri: yalnızca sizin çalıştırmalarınız.';
  @override
  String get voorwaarden => 'Koşullar';
  @override
  String get koopGeldTerug =>
      "Memnun kalmadınız mı? Satın aldıktan sonraki 14 gün içinde paranızı iade ediyoruz.";
  @override
  String get ogVraag =>
      "Elektrik şebekesine bağlantı yok (ev, kulübe, tekne, karavan)";
  @override
  String get ogVraagUitleg =>
      'Yalnızca panel ve aküsü olan bir kulübe, tekne, karavan veya ev için. Uygulama o zaman parayla değil, kWh ve aküyle hesaplar.';
  @override
  String get ogTitel =>
      'Şebekeden bağımsız ve akü';
  @override
  String ogKort(String kwh, int pct) =>
      'Akü $kwh\u00A0kWh, ${percent(pct)} kullanılabilir';
  @override
  String get ogBatterijKwh =>
      'Akünüz ne kadar büyük?';
  @override
  String get ogBatterijKwhHint =>
      'Volt × Ah ÷ 1000. Örneğin 12\u00A0V × 200\u00A0Ah = 2,4 kWh.';
  @override
  String get ogSoort =>
      'Akü türü';
  @override
  String get ogLithium =>
      'Lityum (LiFePO4)';
  @override
  String get ogLood =>
      'Kurşun-asit, AGM veya jel';
  @override
  String ogBruikbaar(int pct) =>
      'Akünün en fazla ${percent(pct)} kadarını kullanırsınız';
  @override
  String get ogBruikbaarUitleg =>
      'Kurşun-asit akü yarısından fazla boşaltılırsa çok daha kısa ömürlü olur. Uzun süre tam dolmazsa da yıpranır. Bu yüzden ara sıra tamamen doldurun.';
  @override
  String get ogVerbruik =>
      'Büyük cihazlar olmadan günlük tüketim';
  @override
  String get ogVerbruikUitleg =>
      'Buzdolabı, lambalar, pompa, şarj ve invertörünüzün kendisi. Çamaşır makinesi değil: onu uygulama planlar.';
  @override
  String get ogSchatten =>
      'Tahmin etmeme yardım et';
  @override
  String ogApparaat(int n) =>
      'Cihaz $n';
  @override
  String get ogWatt =>
      'Watt';
  @override
  String get ogUren =>
      'Günde saat';
  @override
  String ogSchatting(String kwh) =>
      'Toplam günde ${approxKwh(kwh)}';
  @override
  String get ogOmvormer =>
      'İnvertörünüz kaç watt verebilir?';
  @override
  String get ogOmvormerUitleg =>
      'Etiket plakasında yazar. Bilmiyorsanız boş bırakın.';
  @override
  String get ogWaarschuw =>
      'Akünün zor yeteceği bir günden önceki akşam beni uyar';
  @override
  String get ogKaartTitel =>
      'Akünüz';
  @override
  String ogNu(int pct) =>
      'Şimdi ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Bu akşam ${approxPercent(pct)}' : 'Yarın akşam ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Bugün çamaşıra kalan: ${approxKwh(kwh)}.' : 'Yarın çamaşıra kalan: ${approxKwh(kwh)}.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Bugün sabit tüketime yeter, büyük cihazlara az kalır.' : 'Yarın sabit tüketime yeter, büyük cihazlara az kalır.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Bugün yetmiyor: tasarruf edin veya jeneratörü planlayın.' : 'Yarın yetmiyor: tasarruf edin veya jeneratörü planlayın.';
  @override
  String ogGrijsVanaf(int weekday) =>
      '${weekdagLang(weekday)} gününden itibaren akü zor yetecek. Çamaşırı daha erken yıkayın.';
  @override
  String get ogGeschat =>
      'Tahmin: uygulama akünüzün ne kadar dolu olduğunu bilmiyor.';
  @override
  String get ogStandKnop =>
      'Şu an ne kadar dolu?';
  @override
  String get ogStandVraag =>
      'Akünüz şu an ne kadar dolu?';
  @override
  String get ogStandUitleg =>
      'Akü monitörüne veya invertöre bakın.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Bugün aküye sığmıyor: $names.' : 'Yarın aküye sığmıyor: $names.';
  @override
  String ogTeZwaar(String names) =>
      'İnvertörünüz için çok güçlü: $names.';
  @override
  String get ogKoudeWas =>
      "Soğuk yıkama suyu ısıtmaz ve çok daha az elektrik ister.";
  @override
  String get ogMeldingTitel =>
      'Yarın akü zor yetecek';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Akünüz yarın $tijd civarında büyük olasılıkla boşalacak. Tasarruf edin veya jeneratörü planlayın.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Akünüz yarın büyük olasılıkla boşalacak. Tasarruf edin veya jeneratörü planlayın.' : 'Akünüz yarın ${approxPercent(pct)} seviyesine düşecek. Tasarruf edin.';
  @override
  String get prijsKop => 'Dinamik tarife';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'En ucuz zaman${nacht ? ' (gece)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      '${isToday ? 'Bugün' : 'Yarın'} $venster elektrik pahalı.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Bugün" : "Yarın"} $van–$tot arası borsa fiyatı sıfırın altında. Elektrik o zaman günün en ucuzu. Zaten çalıştırmanız gereken ne varsa o zaman çalıştırın.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Borsa fiyatı şu an sıfırın altında, $tot saatine kadar. Elektrik şu an günün en ucuzu. Zaten çalıştırmanız gereken ne varsa şimdi çalıştırın.";
  @override
  String get prijsBron =>
      'Borsa fiyatları (dinamik tarife): Energinet (www.energidataservice.dk), CC BY 4.0. Uygulama bunları günlük sıralar.';
  @override
  String get schattingLabel =>
      "Tahmin";
  @override
  String get schattingLabelUitleg =>
      "Tahmin, borsa fiyatı değil. Açıklama için dokunun.";
  @override
  String get schattingUitlegTitel =>
      "Bu tahmini böyle yapıyoruz";
  @override
  String get schattingKopEigen =>
      "Kendi hesabımız";
  @override
  String get schattingKopHoe =>
      "Nasıl hesaplıyoruz";
  @override
  String get schattingKopGoed =>
      "Tahmin ne kadar iyi?";
  @override
  String get schattingKopBronnen =>
      "Kaynaklar";
  @override
  String get schattingKopNiet =>
      "Kullanmadıklarımız";
  @override
  String get schattingEigen =>
      "Uygulamadaki saatlik fiyatlar SunMoment'in kendi yaptığı bir tahmindir. Gerçek borsa fiyatı değildir ve gerçek fiyat farklı olabilir. Bu yüzden tahminde bir kWh'in size maliyetini gösteren bir tutar görmezsiniz.";
  @override
  String get schattingMethodeNu =>
      "Elektrik borsası her gün yarının saatlik fiyatlarını yayımlar. Uygulamada ülkeniz için bu fiyatlar yok, bu yüzden onları kendimiz hesaplıyoruz. Energinet'in açık lisansla yayımladığı haliyle komşu ülkelerin borsa fiyatlarından başlıyor ve bunları Almanya ile Danimarka'daki rüzgâr, güneş ve elektrik tüketimi tahminleriyle düzeltiyoruz.";
  @override
  String get schattingMethodeVooruit =>
      "Henüz fiyatı olmayan günler için ileriye dönük hesaplıyoruz. Yalnızca o bölgedeki son günlerin gerçek fiyatlarına ve güne ve saate bakıyoruz. Burada hava tahminlerini kullanmıyoruz. Ne kadar ileride, o kadar belirsiz.";
  @override
  String schattingFout(String cent) =>
      "Tahmin, ortalama olarak gerçek fiyattan kWh başına yaklaşık $cent sent uzaktaydı.";
  @override
  String schattingTop3(int n) =>
      "Bir günün en ucuz 3 saatine bakıldığında, tahmin bunları ortalama 10'da $n doğru buldu.";
  @override
  String schattingBand(int n) =>
      "Bazen bir aralık görürsünüz: \u201Cmuhtemelen … ile … arasında\u201D. 10 durumun $n tanesinde gerçek fiyat bu aralığın içindeydi.";
  @override
  String get schattingNietTeMeten =>
      "Gerçek fiyata sahip olmadığımız için bunu ülkenizin kendisi için ölçemiyoruz. Bu yüzden gerçek fiyatını bildiğimiz benzer bölgelerde ölçüyoruz. Ülkenizde tahmin daha fazla sapabilir.";
  @override
  String get schattingAchterafGemeten =>
      "Bunu, tahmini sonradan gerçek fiyatla karşılaştırarak ölçüyoruz.";
  @override
  String schattingGemetenOp(String waar) =>
      "Ölçüldüğü yer: $waar.";
  @override
  String get schattingZekerHoog =>
      "Güven: yüksek.";
  @override
  String get schattingZekerMiddel =>
      "Güven: orta. Tahmini bir söz olarak değil, bir yön olarak kullanın.";
  @override
  String get schattingZekerLaag =>
      "Güven: düşük. Tahmini yalnızca kaba bir yön olarak kullanın.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Bu rakamlar $datum tarihinde güncellendi.";
  @override
  String get schattingBronnenUitleg =>
      "Tahmin, açık verilerden yapılmış kendi çalışmamızdır. Bu verileri işledik. Verilerin sahipleri tahmini ne yaptı ne de onayladı.";
  @override
  String get schattingNiet =>
      "Sizinle ilgili hiçbir şey gönderilmez: uygulama yalnızca fiyat bölgenizin dosyasını indirir ve bu dosya oradaki herkes için aynıdır. Her istekte olduğu gibi sunucu IP adresinizi görür (gizlilik bildirimine bakın). Ücretli borsa verisi kullanmayız; yalnızca lisanslı ya da yazılı izinli açık veriler kullanırız.";
  @override
  String get schattingTwijfel =>
      "Emin değil misiniz? Tedarikçinizin uygulamasına bakın: gerçek fiyatınız orada yazar.";
  @override
  String get schattingWebsite =>
      "Web sitemizde daha fazla açıklama";
  @override
  String get schattingNietBeschikbaar =>
      "Bölgeniz için şu anda saatlik fiyat tahmini yok. Uygulama o zaman saatlik fiyat kullanmaz.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "Sizinkine benzeyen bölgelerde tahmin, gerçek borsa fiyatından ortalama kWh başına yaklaşık $cent sent uzaktaydı.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Hangi saatlerin tam olarak en ucuz olacağını birkaç gün önceden söylemek zordur. Bir günün en ucuz 3 saatinden tahmin ortalama 10'da yalnızca $n doğru buldu; bu, sadece bir önceki haftaya bakmakla aşağı yukarı aynı. Tahmin daha çok bir günün ucuz mu pahalı mı olacağını söyler.";
  @override
  String get schattingAchtervoegsel =>
      " (tahmin)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Yeni Zelanda'da saatlik fiyatlar ancak aynı gün, genellikle sabah saatlerinde gelir.";
  @override
  String get prijsBronNz =>
      "Yeni Zelanda'da saatlik fiyatlar: Electricity Authority tahmini, CC BY 4.0. Uygulama bunları gün içinde sıralar.";
  @override
  String prijsBronPse(String dag) =>
      "Polonya'da saatlik fiyatlar: PSE S.A. (raporty.pse.pl) RCE verileri, alındığı tarih: $dag. Uygulama verileri işledi ve gün içinde sıralar.";
  @override
  String get prijsOntarioRpp =>
      "Ontario'daki hanelerin çoğu sabit, zaman dilimine göre bir tarife öder. Bunu yalnızca elektrik fiyatınız her saat piyasayla birlikte değişiyorsa seçin.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Ucuz olması beklenen${nacht ? ' (gece)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "${isToday ? "Bugün" : "Yarın"} $van–$tot arası beklenen toptan fiyat sıfırın altında. Elektrik o zaman muhtemelen günün en ucuzu. Zaten çalıştırmanız gereken ne varsa o zaman çalıştırın.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Beklenen toptan fiyat şu an sıfırın altında, $tot saatine kadar. Elektrik şu an muhtemelen günün en ucuzu. Zaten çalıştırmanız gereken ne varsa şimdi çalıştırın.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Çalıştırma sırasında beklenen toptan fiyat: ortalama kWh başına $prijs. O gün sıradan bir saatte ($van–$tot): ortalama $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Beklenen toptan fiyat 0'ın altında: $venster";
  @override
  String get prijsBronIeso =>
      "Ontario'da saatlik fiyatlar: IESO. © Independent Electricity System Operator; kullanım koşulları için www.ieso.ca adresine bakın. Uygulama bunları gün içinde sıralar.";
  @override
  String get prijsSchattingBron =>
      'Tahmini saatlik fiyatlar: kendi tahminimiz, borsa fiyatı değil. Komşu ülkelerin borsa fiyatlarından (Kaynak: Energinet, www.energidataservice.dk) ve Alman tahminlerinden (Kaynak: Bundesnetzagentur | SMARD.de) yapıldı, CC BY 4.0, düzenlendi. Gerçek fiyat farklı olabilir.';
  @override
  String get prijsBronAemo =>
      'Avustralya\'da borsa fiyatları (dinamik tarife). Kaynak: AEMO. Uygulama bunları günlük sıralar.';
  @override
  String tariefBedoelJe(String amount) =>
      'Bu, 1 kWh için çok fazla. $amount mı demek istediniz?';
  @override
  String get tariefTitel => 'Elektrik fiyatınız';
  @override
  String get tariefPrijsKort => 'kWh başına elektrik fiyatı';
  @override
  String get tariefPrijsVraag =>
      'kWh başına ne ödüyorsunuz? Vergiler ve KDV dahil. Faturanızda yazar.';
  @override
  String get tariefTerugKort => 'Şebekeye verilen kWh başına ücret';
  @override
  String get tariefTerugVraag =>
      'Şebekeye verdiğiniz kWh başına ne alıyorsunuz? Hiçbir şey almıyorsanız 0 girin.';
  @override
  String get tariefSaldeerVraag =>
      'Mahsuplaşmam var / sayacım geriye dönüyor';
  @override
  String get tariefSaldeerUitleg =>
      'Şebekeye verdiğiniz, şebekeden aldığınızdan düşülür.';
  @override
  String get tariefSaldeerTot => 'Hangi yılın sonuna kadar?';
  @override
  String get tariefWeetNiet => 'Bilmiyorum';
  @override
  String get btwFout =>
      "0 ile 50 arasında bir yüzde girin, örneğin 20 veya 10,5.";
  @override
  String get tariefFout => 'kWh başına bir tutar girin, virgül veya noktayla.';
  @override
  String tariefSchatting(String gap) =>
      'Ülkeniz için tahmin: kendi kullandığınız bir kWh, şebekeye verdiğinizden yaklaşık $gap daha değerlidir.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Yine de şebekeye verdiğiniz elektrik için ödeme alıyor musunuz? O zaman kendi tarifenizi girin.';
  @override
  String get tariefUitnodiging =>
      'Ne kazandırdığını görmek için elektrik fiyatınızı girin.';
  @override
  String get tariefInvullen => 'Elektrik fiyatını gir';
  @override
  String get metJouwTarief => 'sizin tarifenizle';
  @override
  String get tariefSaldeert =>
      'Mahsuplaşmanız olduğu sürece zamanlama faturanızda pek az tasarruf sağlar.';
  @override
  String get tariefGeenVerschil =>
      'Tarifenizle elektriği kendiniz kullanmak, şebekeye vermekten daha değerli değil. Zamanlama o zaman pek az tasarruf sağlar.';
  @override
  String maandBespaard(String money) => 'Bu size ${approx(money)} kazandırdı';
  @override
  String get tariefWissen => 'Temizle';
  @override
  String maandNaam(int month) => _aylar[month - 1];
  @override
  String maandTitel(int month) => '${maandNaam(month)}: kendi güneşinizle';
  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Birlikte: ' : ''}$days günde $runs kez kendi güneşinizle';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Yaklaşık $kwh\u00A0kWh iyi bir zamanda kullanıldı (tahmin)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Birlikte: ' : ''}bu hafta $days günde $runs kez kendi güneşinizle';
  @override
  String get kaartSluiten => 'Kapat';
  @override
  String datumKort(DateTime d) => '${d.day} ${const [
        'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl',
        'Eki', 'Kas', 'Ara'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${datumKort(d)} ${weekdagKort(d.weekday)}';
  @override
  String get pauze3Dagen => '3 gün';
  @override
  String get pauzeWeek => '1 hafta';
  @override
  String get pauze2Weken => '2 hafta';
  @override
  String get pauzeDatum => 'Tarih seçin…';
  @override
  String pauzeTot(String datum) => '$datum dahil duraklatıldı';
  @override
  String pauzeKort(String datum) => '$datum dahil duraklatıldı';
  @override
  String pauzeVandaag(String datum) => 'Bildirimler $datum dahil duraklatıldı';
  @override
  String pauzeCheck(String datum) =>
      'Bildirimleriniz $datum dahil duraklatıldı.';
  @override
  String get pauzeWeerAan => 'Yeniden aç';
  @override
  String get snelMorgenKort => 'Yarın';
  @override
  String get snelMorgenLang => 'Yarının planı';
  @override
  String get snelDelenKort => 'Paylaş';
  @override
  String get snelDelenLang => 'Planı paylaş';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Balkon güneş setiniz ${d.day} ${maandNaam(d.month)} tarihinden beri bu kadar güneş görmedi.'
      : 'Çatınız ${d.day} ${maandNaam(d.month)} tarihinden beri bu kadar güneş görmedi.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Balkon güneş setiniz $maanden aydır bu kadar güneş görmedi.'
      : 'Çatınız $maanden aydır bu kadar güneş görmedi.';
  @override
  String get perWeekKop => 'Haftada';
  @override
  String get perWeekGeleerd => 'Onları bu sıklıkta açtınız.';
  @override
  String get kloptGisteren => 'Dünkü tahmin doğru muydu?';
  @override
  String get weetJePrecies => 'Tam rakamı biliyor musunuz? kWh girin';
  @override
  String get nietPerWeek => 'hiç';
  @override
  // Always ends in "saat" ([uren]), so the dative is "saate".
  String zetTimerOp(String uren) => 'Zamanlayıcıyı ${uren}e kurun';
  @override
  String klaarRondZin(String tijd) => 'Saat $tijd civarında biter.';
  @override
  String startZelfRond(String tijd) => 'Saat $tijd civarında kendiliğinden başlar.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      '${_plural(n, one: 'Zamanlayıcıyı', other: 'Zamanlayıcıları')} '
      '${vanaf == null ? 'yarın sabah' : 'yarın, saat $vanaf sonrası'} kurun.';
  @override
  String planVoor({required bool isToday}) =>
      '${isToday ? 'Bugün' : 'Yarın'} için planınız';
  @override
  String get kiesEerstTimer => 'Önce zamanlayıcınızı seçin';
  @override
  String voorstelLabel(String namen) => 'önerilen: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Kaydedildi. $n gün daha, sonra tahmin panellerinize uyum sağlar.';
  @override
  String get opbrengstLeert => 'Kaydedildi. Tahmin panellerinize uyum sağlıyor.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'Uygulama artık ${percent(pct)} ${lager ? 'daha az' : 'daha fazla'} bekliyor. Bunu girdiğiniz $dagen günden öğrendi.';
  // begin il
  @override
  String get ilTitel =>
      'İnvertörünüzden öğrenme';
  @override
  String get ilUitleg =>
      'Uygulama akşamları panellerinizin o gün ne kadar elektrik ürettiğini okur. Böylece tahmin çatınıza giderek daha iyi uyar. Cihaz bütün panellerinizi ölçmelidir.';
  @override
  String get ilWacht =>
      'Henüz tam bir gün ölçülmedi. Uygulamayı iki akşam üst üste, gün batımından sonra ve evdeyken açın.';
  @override
  String ilControle(int n) =>
      'Ölçülen gün: $n/5. Ardından uygulama bunlardan öğrenir.';
  @override
  String ilAnders(String paneel) =>
      'Ölçüm, uygulamanın beklediğinden çok uzak. Bu yüzden uygulama ondan öğrenmiyor. Cihaz bütün panellerinizi ölçüyor mu? “$paneel” altındaki bilgileriniz doğru mu?';
  @override
  String ilLeert(int n) =>
      'Uygulama panellerinizden öğreniyor. Ölçülen gün: $n.';
  @override
  String get ilWeg =>
      'Ölçülen günler silindi. Kendi girdikleriniz kalır.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'Uygulama artık ${percent(pct)} ${lager ? 'daha az' : 'daha fazla'} bekliyor. Bunu ölçülen üretiminizden öğrendi.';
  @override
  String get ilFactorGoed =>
      'Tahmin, ölçülen üretiminizle uyuşuyor.';
  @override
  String ilMarge(int pct) =>
      'Her 5 günün 4’ünde panelleriniz beklenenden en fazla ${percent(pct)} daha fazla ya da daha az üretti.';
  @override
  String ilWaakhond(String titel) =>
      '“$titel” açık mı? O zaman uygulamanın kendi ölçtüğü de sayılır. Kendi girdikleriniz önceliklidir.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'Tahmin, girdiklerinizle uyuşuyor ($dagen gün).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      '${isToday ? 'Bugünü' : 'Yarını'} değerlendirin: ardından muhtemelen '
      '${switch (n) { 2 => 'iki', 3 => 'üç', _ => 'birkaç' }} gün boyunca çok daha az güneş olacak.';
  @override
  String get grijsNa => ' Ardından daha az güneş.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Haftada: $lijst.${geleerd ? ' Onları bu sıklıkta açtınız.' : ''}';
  @override
  String get voorstelAanpassen => 'Düzenle';
  @override
  String get hoeVaakPerWeek => 'Her cihaz haftada kaç kez çalışıyor?';
  @override
  String get geenVoorstel => 'Öneri yok';
  @override
  String heroTimerNu(String namen) => 'Zamanlayıcıyı şimdi kurun: $namen';
  @override
  String heroAanNu(String namen) => 'Şimdi açın: $namen';
  @override
  String get statusTimerNu => 'Zamanlayıcıyı şimdi kurun';
  @override
  String get statusAanNu => 'Şimdi açın';
  @override
  String get timerGezet => 'Zamanlayıcı kuruldu';
  @override
  String timerGezetRond(String tijd) =>
      'Zamanlayıcı kuruldu · başlangıç yaklaşık $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => '$apparaat zamanlayıcısı kuruldu';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      '${isToday ? 'Bugün' : 'Yarın'} beklenen: çatınızdan ${approxKwh(kwh)}';
  @override
  String get koopGratis => 'Ücretsiz kalır: bugünün en güneşli anı.';
  @override
  String get koopOok => 'Tek seferlik satın alımla ayrıca şunlara sahip olursunuz:';
  @override
  List<String> get koopPunten => const [
        'Zamanlayıcı ayarlı planınız',
        'Bildirimler',
        'Yarın ve önümüzdeki günler',
        'Ana ekranınızdaki plan (widget)',
        'Araç ve termosifon',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat başlatıldı';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Kaydedildi.'
          : '$apparaat başlatıldı. Kaydedildi.';
  @override
  String aangezetOm(String tijd) => 'Başlatıldı · $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat başlatıldı';
  @override
  String get opbrengstFout => 'Bir sayı girin, örneğin 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Dün uygulama $verwacht bekliyordu.";
  @override
  String get opbrengstTeHoog =>
      "Bu, panellerinizin bir günde verebileceğinden fazla. Wh mi yazıyor? O zaman 1000'e bölün.";
  @override
  String andereTijdzone(String plaats) =>
      'Saatler $plaats saatine göredir. Telefonunuz başka bir saat dilimindeyken bildirimler duraklatılır.';
  @override
  String zonweekBespaard(String money) =>
      'Başladığınızdan beri tasarruf: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      '$year yılından itibaren bu size yaklaşık $money kazandırır';
  @override
  String get waakhond => 'Üretim bekçisi';
  @override
  String get waakhondUnknown =>
      'Henüz yeterli veri yok. Arada bir günlük üretiminizi girin; uygulama panellerinizin olması gerekeni verip vermediğini takip eder.';
  @override
  String waakhondHealthy(int pct) =>
      'Panelleriniz, uygulamanın beklediğinin yaklaşık ${percent(pct)} kadarını veriyor. Sağlıklı görünüyor.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Panelleriniz, uygulamanın beklediğinin yaklaşık ${percent(pct)} kadarını veriyor: normalden biraz az. Göz kulak olun (gölge, kir?).';
  @override
  String waakhondCheck(int pct) =>
      'Panelleriniz bir süredir uygulamanın beklediğinin yalnızca yaklaşık ${percent(pct)} kadarını veriyor. Sisteminizi kontrol edin: invertör uygulamanıza bakın ve garanti sürerken kurulumcunuzu arayın.';
  @override
  String get voerOpbrengstIn => 'Dünkü üretimi girin';
  @override
  String get opbrengstVraag =>
      'İnvertör uygulamanız dün için kaç kWh gösterdi?';
  @override
  String get opbrengstVeld => 'Dünkü üretim';
  @override
  String get waakhondUitlegTitel => 'Bekçi ne yapar?';
  @override
  String get waakhondUitleg =>
      'Uygulama her gün panellerinizin ne kadar elektrik üretmesi gerektiğini hesaplar.\n\nArada bir, invertör uygulamanızın gösterdiğini girin. Bekçi bu iki sayıyı karşılaştırır. Yalnızca yeterince güneşli günler sayılır.\n\nBu tür en az 5 gün girdiğinizde bekçi, en son girdiğiniz günlerin (en fazla 20) ortalamasını beklenenle karşılaştırır. Sonucu burada, Bugün ekranında görürsünüz. Açıkça çok düşükse bir sorun olabilir: sürekli devre dışı kalan bir invertör, bozuk bir panel, kir veya yeni bir gölge.\n\nUygulama girdiklerinizi tahmini ayarlamak için de kullanır. Son günler en çok sayılır.\n\nHiçbir şey girmezseniz bekçi hiçbir şey yapmaz.';
  @override
  String get begrepen => 'Anladım';
  @override
  String get opslaan => 'Kaydet';
  @override
  String get annuleren => 'İptal';
  @override
  String get opbrengstBedankt => 'Kaydedildi. Bekçi işinin başında.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Bugün' : 'Yarın';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day sıcak nedeniyle balkon güneş setiniz yaklaşık ${percent(pct)} daha az üretir (tahmin).'
          : '$day sıcak nedeniyle çatınız yaklaşık ${percent(pct)} daha az üretir (tahmin).',
      ExplanationKind.heavyClouds =>
        '$day yoğun bulut: panelleriniz az verir.',
      ExplanationKind.mixedClouds =>
        '$day muhtemelen parçalı bulutlu: güneş gelip gider.',
      ExplanationKind.evenGrey =>
        '$day muhtemelen her yer gri (sis veya ince bir bulut tabakası): panelleriniz gün boyu daha az üretir.',
      ExplanationKind.clearCool =>
        'Açık ve yeterince serin — panelleriniz için en iyi koşullar.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: gökyüzü açık, ama yılın bu zamanında güneş balkon güneş setiniz için çok alçakta.'
          : '$day: gökyüzü açık, ama yılın bu zamanında güneş çatınız için çok alçakta.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Bugün güneşli' : 'Parçalı güneşli'}: $window';
  @override
  String get tikVoorPlan => ' Tüm plan için dokunun.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Yarın güneşli' : 'Yarın parçalı güneşli'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: zamanlayıcıyı $uren olarak bu akşam kurun. Böylece yarın saat $tijd civarında biter.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: zamanlayıcıyı $uren olarak bu akşam kurun. Böylece yarın saat $tijd civarında başlar.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: bu akşam bitiş saatini $tijd olarak ayarlayın.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: yarın $tijd saatinde açın.';
  @override
  String avondTeVer(String name) =>
      '$name: zamanlayıcınız için henüz çok erken — yarın sabah kurun.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: zamanlayıcınız için henüz çok erken — saat $tijd olduktan sonra kurun.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Bugün az güneş' : 'Yarın az güneş';
  @override
  String get widgetOud => 'Yeni plan için SunMoment\'i açın';
  @override
  String widgetBijgewerkt(String tijd) => 'güncellendi: $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'güncellendi: ${opDag(weekday)} saat $tijd';
  @override
  String get widgetPinTitel => 'SunMoment\'i ana ekranınıza ekleyin';
  @override
  String get widgetPinUitleg =>
      'Uygulamayı açmadan bugünün planını görün.';
  @override
  String get widgetPinKnop => 'Widget ekle';
  @override
  String get nietNu => 'Şimdi değil';

  @override
  String get feedbackTitel => 'Geri bildirim ve yardım';
  @override
  String get feedbackRij => 'Bize mesaj gönderin';
  @override
  String feedbackNaar(String email) => 'E-posta adresimiz: $email';
  @override
  String get feedbackUitleg =>
      'Bir şey doğru değil mi, ya da bir fikriniz mi var? Mesajınız kendi e-posta veya mesajlaşma uygulamanızla gider. Türkçe yazabilirsiniz.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'Bir şey yanlış',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'Fikir',
    FeedbackKind.melding => 'Bildirim gelmiyor',
    FeedbackKind.anders => 'Başka bir şey',
  };
  @override
  String get feedbackBericht => 'Mesajınız';
  @override
  String get feedbackTechInfo => 'Teknik bilgiyi ekle';
  @override
  String get feedbackTechUitleg =>
      'Sorunları çözmeye yardımcı olur. Ad veya adres yok, ama yeriniz ve ayarlarınız var: neyin eklendiğini aşağıda tam olarak görürsünüz. Ancak e-posta uygulamanız e-posta adresinizi gönderir.';
  @override
  String get feedbackVersturen => 'Gönder';
  @override
  String get feedbackKopieer => 'Kopyala';
  @override
  String get feedbackGekopieerd =>
      'Kopyalandı. Bir e-postaya veya mesaja yapıştırın.';
  @override
  String get feedbackGeenApp =>
      'Göndermek için uygulama bulunamadı. Metin kopyalandı; bir e-postaya veya mesaja yapıştırın.';
  @override
  String get feedbackGeenAppVraag =>
      'Göndermek için uygulama bulunamadı. Metni kopyalayıp kendiniz bir e-postaya veya mesaja yapıştırmak ister misiniz?';
  @override
  String get techInfoKop => 'Teknik bilgi (silebilirsiniz)';
  @override
  String get beoordeel => 'SunMoment\'i değerlendirin';
  @override
  String get checkTitel => 'Bildirim kontrolü';
  @override
  String checkToestemming(bool ok) => ok
      ? 'SunMoment için bildirimler açık'
      : 'SunMoment için bildirimler kapalı';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? '“$naam” kategorisi açık'
      : '“$naam” kategorisi Android\'de kapalı';
  @override
  String get checkBatterijOfStop =>
      "Pil tasarrufu bildirimi engelleyebilir. Ya da telefon ayarlarında SunMoment'i zorla durdurdunuz mu? O zaman planlanan bildirimler, uygulamayı yeniden açana kadar silinir.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Pil: kısıtlamasız'
      : 'Pil tasarrufu bildirimi engelleyebilir';
  @override
  String checkGepland(bool ok) => ok
      ? 'Bir sonraki sabah bildirimi planlandı'
      : 'Planlanmış sabah bildirimi yok. Az güneşte veya en güneşli günlerinizden biri değilse normaldir.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'Uygulama henüz kendiliğinden güncellenmedi. Bu bir gün içinde olur.'
      : 'Son otomatik güncelleme: $tijd';
  @override
  String get openAppInstellingen => 'Uygulama ayarlarını aç';

  @override
  String weetjesTitel(Country c) => 'Bilmekte fayda var';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Cihazları art arda açın', 'Çamaşır ve bulaşık makineleri en çok ısınırken elektrik çeker. Art arda çalışınca bunun daha fazlası güneş enerjinize sığar.');
  static const _weetje2 = ('Ev bataryası: önce hesap yapın', 'Bir bataryanın kendini amorti etmesi çoğu zaman uzun yıllar alır. Kendi tüketiminizle hesaplayın.');
  static const _weetje3 = ('Kurutma makinesini yalnızca evde biri varken çalıştırın', 'Güvenlik uzmanları, evde kimse yokken kurutma makinesini çalıştırmamayı önerir. Bulunduğu odaya bir duman dedektörü takın.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'Mahsuplaşma 1 Ocak 2027\'de bir anda bitiyor',
        'Yavaş bir geçiş yok. O tarihten sonra kendi kullandığınız elektrik, şebekeye verdiğinizden çok daha değerlidir.',
      ),
      (
        'Sabit sözleşme genellikle mahsuplaşmayı korumaz',
        '2027\'den itibaren şebekeden gelen tüm elektrik için enerji vergisi ve KDV ödersiniz, sabit sözleşmeyle de. Ancak sözleşmeniz mahsuplaşmayı açıkça vaat ediyorsa farklı olabilir. Okuyun.',
      ),
      (
        '2027\'den itibaren: kendiniz kullanmak kWh başına yaklaşık €0,22⁠–⁠0,30 değerinde',
        'Şebekeye vermek, çoğu sabit sözleşmede net olarak neredeyse hiçbir şey kazandırmaz: kWh başına 0 ila 3 sent.',
      ),
      (
        'Panellerinizi kapatmayın',
        'Sabit sözleşmeyle buna değmez. Yalnızca dinamik sözleşmede, negatif fiyatlarda mantıklı olabilir.',
      ),
      (
        'Ev bataryası genellikle (henüz) kendini amorti etmez',
        'Çoğu zaman yaklaşık 10 yıl dayanır, ama geri ödemesi 15 yıl veya daha uzun sürebilir. Sübvansiyon yok.',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'Şebeke en yoğun 16:00–21:00 arası',
        'Hükümet bu saatlerde daha az elektrik kullanılmasını istiyor. Işık, dizüstü bilgisayar, televizyon ve yemek pişirmek sorun değil.',
      ),
      (
        'Çatıdaki paneller: çoğunlukla izin gerekmez',
        'Paneller çatıyla aynı eğimde olmalı. Bazen yine de izin gerekir, örneğin yerel plan buna izin vermiyorsa. Belediyeniz bilir.',
      ),
      (
        'Güneş panellerinizi bildirin',
        'Bu yasal bir zorunluluktur ve energieleveren.nl üzerinden yapılır. Dağıtım şirketinin bu bilgiye ihtiyacı var.',
      ),
      (
        'Ev bataryanızı da bildirin',
        'Bataryanız şebekeye bağlı ve gücü 0,8\u00A0kW veya daha fazla mı? O zaman onu energieleveren.nl üzerinden kendiniz kaydedin.',
      ),
      (
        'Evinizdeki güneş panelleri: %0 KDV',
        'Kurulum da KDV\'siz. Birden fazla işlevi olan paneller, örneğin PVT paneller, güneş kolektörleri veya pencerelerdeki paneller ise %21 KDV\'li.',
      ),
      (
        'Satılan elektrikte KDV: genellikle yapacak bir şey yok',
        'Şebekeye elektrik veren kişi resmen KDV mükellefidir. KDV numaranız yoksa ve panelleriniz en fazla 15.000 watt-tepe ise hiçbir şey yapmanız gerekmez.',
      ),
      (
        'Mayıs en güneşli ay',
        'Mayısta Hollanda\'da güneş ortalama 223 saat parlar; bu, diğer tüm aylardan fazladır.',
      ),
      (
        'Aralıkta hazirana göre on kat az güneş',
        'Bütün bir gün boyunca aralıktaki güneş ışınımı hazirandakinin yalnızca onda biri. Paneller kışın bu yüzden çok daha az elektrik üretir.',
      ),
      (
        'Güneş en çok batı kıyısında parlar',
        'Batıdaki Wadden adalarında da öyle. Rüzgâr denizden estiğinde soğuk deniz suyu yüzünden daha az kümülüs bulutu oluşur.',
      ),
      (
        'Yazın güneş en güçlü saat bir buçuk civarında',
        'Öğlen değil: Hollanda\'da yazın güneş en yükseğe saat bir buçuk civarında çıkar. En güçlü olduğu an budur.',
      ),
      (
        '2025\'te elektriğin fiyatı 581 saat negatifti',
        'Bu, elektrik borsasındaydı; yılın yaklaşık %7\'si. Nedeni: ilkbahar ve yazın güneşli ve rüzgârlı günlerde gerekenden fazla güneş ve rüzgâr elektriği.',
      ),
      (
        'Bulaşık makinesi: eko programı seçin',
        'Daha uzun sürer ama standart programdan %25\'ten fazla daha az elektrik kullanır. Dörtte üç yerine hep dolu çalıştırmak neredeyse %20 daha tasarruf sağlar.',
      ),
    ],
    Country.be => const [
      (
        'Şebekeye vermek az kazandırır',
        'Şebekeye verdiğiniz kWh başına yalnızca birkaç sent alırsınız. Şebeke elektriği kolayca 25 sent veya daha fazla tutar. Kendi güneş enerjinizi kullanmak en çok tasarruf sağlar.',
      ),
      (
        'Kapasite tarifesi: büyük zirvelerden kaçının',
        'Dağıtım şirketi her ay şebekeden en çok elektrik çektiğiniz çeyrek saati ölçer. Bu aylık zirvelerin 12 aylık ortalamasına göre ödersiniz, en az 2,5 kW. Cihazları aynı anda değil, art arda açın.',
      ),
      (
        'Ucuz şebeke saatleri 11:00 ile 17:00 arası',
        '2026\'dan beri gündüz/gece tarifesinde, gecenin yanı sıra her gün 11:00 ile 17:00 arası ucuz saatler var. Bu, güneşli saatlere uyar.',
      ),
      (
        'Eski sistemler: geriye dönen sayaç 2030\'a kadar',
        '2024 öncesi 10\u00A0kW\'a kadar sistemler bunu 2030 sonuna kadar korur, dijital sayaçla da. Onlar için zamanlama şu an az kazandırır. Daha yeni veya daha büyük sistemlerde bu yok.',
      ),
      (
        'Prize takılan paneller: 800 W altında kalın',
        'Dijital sayaçla 800 W altında kayıt yaptırmanız gerekmez. Eski sayaçla 30 gün içinde Fluvius\'a bildirmelisiniz.',
      ),
      (
        'Tüketiminizi Mijn Fluvius\'ta kontrol edin',
        'Dijital sayaçla orada şebekeden ne aldığınızı ve şebekeye ne verdiğinizi çeyrek saat bazında görebilirsiniz.',
      ),
      (
        'Brüksel: 2028 ve 2030\'da yeni şebeke tarifeleri',
        '1 Ocak 2028\'den itibaren şebeke ücretinin bir kısmı, evinize ayrılan güce bağlıdır; ne zaman elektrik kullandığınıza değil. 1 Ocak 2030\'dan itibaren üç dilim var: puant 17:00\u2060–\u206022:00, gündüz 07:00\u2060–\u206017:00, gece 22:00\u2060–\u206007:00.',
      ),
      (
        'Özel gece tarifesi 1 Ocak 2028\'de bitiyor',
        'O gün termosifon veya depolamalı ısıtma için özel gece tarifesi ve bunları açan sinyal tamamen sona erer. O zamana kadar böyle bir termosifonu şebeke açar: zamanlayıcıya gerek yoktur.',
      ),
      _weetje2,
      (
        'Kurutma makinesini evdeyken çalıştırın',
        'İtfaiye bunu önerir. Çalışan bir duman dedektörünüz olsun.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'En güneşli ay haziran değil, temmuz',
        'Haziranda günler en uzundur ama güneş ortalama en çok temmuzda parlar. Bunu Belçika meteoroloji enstitüsü (KMI) Uccle\'da ölçüyor.',
      ),
      (
        'Dinamik sözleşme: her çeyrek saate bir fiyat',
        'Dinamik sözleşmede elektrik fiyatınız her çeyrek saatte değişir. Yarının fiyatları bir gün önceden bilinir. Bunun için dijital sayaç gerekir.',
      ),
      (
        'Isı pompalı termosifon: güneşten sıcak su',
        'Isı pompalı termosifon, normal elektrikli termosifondan çok daha az elektrik harcar. Suyu panelleriniz elektrik üretirken, öğle saatlerinde ısıtsın.',
      ),
      (
        'Şebekeye verdiğiniz elektrik zirvenize sayılmaz',
        'Kapasite tarifesinde yalnızca şebekeden aldığınız elektrik sayılır. Panelleriniz şebekeye çok elektrik verse de zirveniz yükselmez.',
      ),
      (
        '2027 şebeke ücretleri: yılda yaklaşık €498',
        '2027\'de Flaman Bölgesi\'nde ortalama bir hane elektrik için KDV dahil yaklaşık €498 şebeke ücreti öder. Bu, 2026\'dan €35 fazladır.',
      ),
      (
        'Temmuz 2029\'a kadar herkese dijital sayaç',
        'En geç 1\u00A0Temmuz 2029\'a kadar Flaman Bölgesi\'ndeki tüm eski sayaçlar dijital sayaçla değiştirilmelidir.',
      ),
      (
        'Stroomvoorspeller yakınınızdaki güneşi ve rüzgârı gösterir',
        'Flaman hükümetinin bu sitesi her saat elektriğin ne kadarının güneşten ve rüzgârdan geldiğini tahmin eder, belediye bazında da. Yarın için tahmin de vardır.',
      ),
      (
        'Tarif Impact: günde üç fiyat',
        'Dijital sayaçla tedarikçinizden tarif Impact isteyebilirsiniz. Şebeke o zaman 01:00\u2060–\u206007:00 ve 11:00\u2060–\u206017:00 arası en ucuz, 17:00\u2060–\u206022:00 arası en pahalıdır.',
      ),
      (
        'Hafta sonu da pahalı saatler var',
        '2026\'dan beri gündüz/gece tarifesinde hafta sonu artık tamamen ucuz değil. Cumartesi ve pazar da elektrik 07:00\u2060–\u206011:00 ve 17:00\u2060–\u206022:00 arası daha pahalı.',
      ),
      (
        'Dijital sayaç: ücretsiz, 2029 sonuna kadar herkese',
        'Eski sayacı dijital sayaçla değiştirmek ücretsizdir. 31\u00A0Aralık 2029\'a kadar Valonya\'daki tüm sayaçların dijital olması bekleniyor.',
      ),
      (
        'Brüksel: istek üzerine akıllı sayaç, ek ücret yok',
        'Brüksel\'deki her hane, Sibelga\'dan ek ücret olmadan akıllı sayaç takmasını isteyebilir. Yalnızca yeni bağlantı veya ek sayaç için ödeme yaparsınız.',
      ),
      (
        'Brüksel: tüm hafta sonu düşük tarife',
        'Brüksel\'de gündüz/gece sayacıyla gece, tüm hafta sonu ve resmî tatillerde düşük tarifeyi ödersiniz. Yüksek tarife yalnızca iş günlerinde gündüz geçerlidir.',
      ),
    ],
    Country.de => const [
      (
        'Kendi elektriğinizi kullanmak en çok kazandırır',
        'Yeni küçük sistemler şebekeye verilen her kWh için yaklaşık 7,7 sent alır (2026). Şebeke elektriği ortalama yaklaşık 37 sent. Yani kendi kullandığınız her kWh çok daha değerlidir.',
      ),
      (
        'Güneş Zirvesi Yasası: elektriği öğlen kullanın',
        '25 Şubat 2025\'ten beri akıllı sayacı olmayan yeni sistemler kurulu güçlerinin en fazla %60\'ını şebekeye verebilir. Akıllı sayaçla, borsa fiyatları negatifken ücret ödenmez.',
      ),
      (
        'Balkon paneli: şebekeye verilen elektrik neredeyse hiçbir şey kazandırmaz',
        'Balkon sistemlerinde en fazla 800 W invertör ve 2.000 W panel olabilir. Bunları Marktstammdatenregister\'e kaydedin. Şebekeye giden elektrik neredeyse hiç ödenmez.',
      ),
      _weetje1,
      (
        'Ev bataryası: önce hesap yapın',
        'Batarya her ev için kendini amorti etmez. Elektrik fiyatınıza, şebekeye verme ücretinize ve akşam ne kadar elektrik kullandığınıza bağlıdır.',
      ),
      (
        'Kurutma makinesini yalnızca evde biri varken çalıştırın',
        'Stiftung Warentest, kurutma makinesini başında kimse yokken, örneğin dışarıdayken çalıştırmamayı önerir. Bulunduğu odaya bir duman dedektörü takın.',
      ),
      (
        'Şarj istasyonu veya ısı pompası: şebeke gücü kısabilir',
        'Dağıtım şirketi yeni şarj istasyonlarının, ısı pompalarının ve ev bataryalarının gücünü kısabilir, ama onları asla tamamen kapatmaz. Saate göre şebeke ücreti sadece böyle bir cihazla olur ve aynı sayacın tüm elektriğine uygulanır.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'Güneş panelleri ve ev bataryasında KDV yok',
        'Evinizin üstündeki veya yanındaki güneş panelleri için KDV ödemezsiniz. Bu, invertör, montaj ve ev bataryası için de geçerlidir.',
      ),
      (
        'Kiracı veya kat maliki: balkon paneli isteyebilirsiniz',
        'Ev sahibi balkon paneline ilke olarak izin vermelidir; yalnızca farklı bir görünüm hayır demek için neden değildir, diye karar verdi Federal Yüksek Mahkeme. Kendi dairenizde diğer malikler de izin vermelidir, ama nasıl olacağına onlar da karar verir.',
      ),
      (
        'Güneş elektriğinize gelir vergisi yok',
        'Müstakil bir evde 30 kWp\'ye kadar panellerin kazandırdığı gelir vergisinden muaftır. Şebekeye verdiğiniz elektriğin ücreti de buna dahildir.',
      ),
      (
        'Her tedarikçi dinamik tarife sunmalı',
        '2025\'ten beri her elektrik tedarikçisi dinamik tarife sunmak zorundadır. Bunun için akıllı sayaç gerekir. Kendiniz isteyebilirsiniz; 100 avroya kadar tek seferlik bir ücret makul sayılır.',
      ),
      (
        'Borsa fiyatı her çeyrek saatte değişir',
        'Ekim 2025\'ten beri elektrik borsası her çeyrek saat için bir fiyat belirler. Ertesi günün teklifleri 12:00\'ye kadar verilmelidir, bu yüzden öğleden sonra yarının fiyatları bilinir.',
      ),
      (
        'Negatif fiyatlı 573 saat',
        '2025\'te elektriğin borsa fiyatı 573 saat boyunca negatifti, 2024\'ten (457 saat) fazla. Dinamik tarifeyle bu saatler çamaşır yıkamak için en ucuz zamandır.',
      ),
      (
        'Kışın çok daha az güneş',
        'Haziran ve temmuzda her metrekareye ayda ortalama 160 kWh\'ten fazla güneş ışığı düşer, aralıkta 20 kWh\'ten az. Panelleriniz kışın bu yüzden çok daha az üretir.',
      ),
      (
        'Soğuk, güneşli günler paneller için iyidir',
        'Güneş panelleri soğukta daha verimli çalışır. Açık ve soğuk bir gün bu yüzden oldukça fazla elektrik verir.',
      ),
      (
        'Kısa yıkama elektrik tasarrufu sağlamaz',
        'Kısa program zaman kazandırır, enerji değil. Sıcaklık, süreden çok daha önemlidir. Normal çamaşır için Eco programını seçin.',
      ),
      (
        'Bulaşık makinesi: önceden durulamayın',
        'Eco programında dolu bir bulaşık makinesi elde yıkamaktan daha az harcar. Bulaşıkları önceden durulamayın, özellikle sıcak suyla değil.',
      ),
      (
        '2025: güneş elektriğinde rekor yıl',
        '2025\'te Almanya\'da üretilen elektriğin %16\'sı güneş panellerinden geldi: 70,1 milyar kWh. Bu, sayım 2018\'de başladığından beri tam bir yıldaki en yüksek değerdir.',
      ),
      (
        'Güneş elektriğini başkalarıyla paylaşın',
        '1 Haziran 2026\'dan beri dağıtım şirketiniz, sisteminizin elektriğini kendi şebeke bölgesindeki başkalarıyla paylaşmayı mümkün kılmak zorunda (energy sharing). Geri kalan elektriği hâlâ bir tedarikçiden alırlar.',
      ),
    ],
    Country.at => const [
      (
        'Kendi kullanımınız genellikle daha değerlidir',
        'Birçok tedarikçi şebekeye verdiğiniz her kWh için yalnızca yaklaşık 2⁠–⁠6 sent öder (2026). OeMAG, her ay yeniden belirlenen piyasa fiyatını öder. Şebeke elektriği çok daha pahalı.',
      ),
      (
        'Yeni sistemler: şebekeye verilen güç %70 ile sınırlanabilir',
        'Yeni veya büyütülmüş sistemlerde dağıtım şirketi şebekeye verilen gücü panel gücünün %70\'i ile sınırlayabilir. Bir ev böylece yılda yalnızca yaklaşık %2 daha az verir. Güneşli öğlenlerde daha fazlasını kendiniz kullanın.',
      ),
      _weetje1,
      (
        'Ev bataryası: önce hesap yapın',
        'Bir bataryanın kendini amorti etmesi çoğu zaman uzun yıllar alır. Bazı eyaletler sübvansiyon verir, örneğin Burgenland. Kendi tüketiminizle hesaplayın.',
      ),
      _weetje3,
      (
        'Yaz: 10:00\u2060–\u206016:00 arası daha ucuz şebeke',
        '1 Nisan ile 30 Eylül arasında kWh başına şebeke ücreti her gün 10:00\u2060–\u206016:00 arası %20 daha düşüktür (2026). Bu saat aralığı 2027\'de de olacak. Tüketiminizi her çeyrek saatte ölçen akıllı bir sayaç gerekir.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'Dernek kurmadan güneş elektriği paylaşın',
        'Yeni elektrik yasasıyla (ElWG) güneş elektriğini eşler arası (P2P) bir sözleşmeyle de paylaşabilirsiniz. Artık dernek kurmanız gerekmez. Fiyatı kendiniz belirlersiniz, ücretsiz bile olabilir.',
      ),
      (
        'Enerji topluluğu: paylaşılan elektrikte daha az kesinti',
        'Bir yenilenebilir enerji topluluğunda (EEG) paylaşılan elektrik için elektrik vergisi ve yenilenebilir enerji katkısı ödemezsiniz. Yerel veya bölgesel bölgede şebeke ücreti de daha düşüktür.',
      ),
      (
        'Açarken kısa bir zirve tek başına sayılmaz',
        'En yüksek zirveniz için yeni fiyatta bütün bir çeyrek saatin ortalaması sayılır. Bir cihazı açarken birkaç dakikalık yüksek güç, o çeyrek saati tek başına pahalı yapmaz.',
      ),
      (
        'Ekim 2027\'den itibaren: kış gecelerinde daha ucuz şebeke',
        '1 Ekim\'den 31 Mart\'a kadar şebeke ücreti her gece 23:00 ile 05:00 arasında daha düşük olacak, ilk kez Ekim 2027\'de. Dağıtım şirketinizin akıllı sayacınızı her çeyrek saatte okuyabilmesi gerekir.',
      ),
      (
        'Çeyrek saatlik ölçüm: çoğu zaman kendiniz açarsınız',
        'Yazın daha ucuz şebeke ücreti için her çeyrek saatte ölçen bir akıllı sayaç gerekir. Bunu genellikle müşteri portalında kendiniz açabilirsiniz.',
      ),
      (
        'Dinamik sözleşme herkese uygun değil',
        'Dinamik sözleşmede fiyat her saat, hatta her çeyrek saatte değişir ve fiyatları ancak bir gün önce öğrenirsiniz. Elektriği çoğunlukla sabah erken ve akşam kullanıyorsanız, bakanlığa göre sabit tarife muhtemelen daha iyidir.',
      ),
      (
        'Sosyal tarife: enerji için kWh başına 6 sent',
        'ORF katkı payından muafsanız (öğrenci olarak değil), enerji için kWh başına yalnızca 6 sent ödersiniz, yılda en fazla 2.900 kWh için. Şebeke, vergiler ve harçlar ayrıca eklenir.',
      ),
      (
        'Isı pompası: 2027\'de 5.000 avroya kadar destek',
        'Mazotlu, gazlı, kömürlü ısıtmayı veya elektrikli depolamalı sobaları ısı pompasıyla değiştirirseniz, 2027\'de bütçe yettiği sürece 5.000 avroya kadar alırsınız. Bir şey sipariş etmeden önce başvurun: önceki işler sayılmaz.',
      ),
      (
        'Güneş bölgeden bölgeye çok değişir',
        'Neusiedl am See\'de güneş yılda ortalama yaklaşık 2.100 saat, Krimml\'de ise yalnızca yaklaşık 1.360 saat parlar. Ne kadar güneş elektriği ürettiğiniz, büyük ölçüde nerede yaşadığınıza bağlıdır.',
      ),
      (
        'Yaklaşık 11 GW güneş paneli',
        '2025 sonunda Avusturya\'da yaklaşık 11 GW güneş paneli vardı. Yalnızca 2025\'te yaklaşık 1,8 GW eklendi.',
      ),
      (
        'Benzinli ve dizel toplamından fazla elektrikli otomobil',
        'Ekim 2026\'da Avusturya\'da 8.434 yeni elektrikli otomobil tescil edildi. Üst üste ikinci ay, yeni benzinli ve dizel otomobillerin toplamından fazlaydı.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Prize takılan paneller: 800 W altı',
        '800 watt\'ın altında şebeke erişim sözleşmesi gerekmez. Açmadan iki hafta önce dağıtım şirketinize bildirin.',
      ),
      (
        '2027\'den itibaren: en yüksek çeyrek saatiniz hesaba katılacak',
        '2027\'den itibaren dağıtım şirketiniz aydaki en yüksek çeyrek saatinize göre de ücret alır. Ne zaman başlayacağı şebeke bölgesine göre değişir. En geç 1 Temmuz 2028\'de herkes için geçerli olur. Büyük cihazları art arda çalıştırın: böylece tepe değer düşük kalır.',
      ),
    ],
    Country.ch => const [
      (
        'Kendi elektriğinizi kullanmak, şebekeye vermekten kWh başına yaklaşık 15⁠–⁠20 Rp daha kazançlı',
        '2026\'da şebeke elektriği kWh başına yaklaşık 27,7 Rp (medyan). Şebekeye verilen güneş elektriği, elektrik şirketinize göre 6⁠–⁠13 Rp kazandırır.',
      ),
      (
        'Kendi elektriğinizi kullanmak en çok kazandırır',
        '1 Ocak 2027\'den itibaren şebeke elektriği kWh başına yaklaşık 26,5 Rp (medyan). Şebekeye verilen elektrik çok daha az kazandırır, bu yüzden kendiniz kullanmak en çok tasarruf sağlar.',
      ),
      (
        "Birçok dağıtım şirketi: en fazla %70 verilebilir",
        "Birçok dağıtım şirketi (örneğin CKW ve WWZ), yeni sistemlerin ve yeni invertörlü sistemlerin şebekeye panel gücünün en fazla %70'ini vermesine izin verir. 1 Ocak 2026'dan beri yasa, bu şekilde yıllık üretimin en fazla %3'ünün kesilmesine izin verir. Güneşli öğlenlerde daha fazlasını kendiniz kullanın.",
      ),
      (
        '2027\'den itibaren şebekeye verme ücreti piyasa fiyatını izleyebilir',
        '1 Ocak 2027\'den itibaren elektrik şirketiniz, şebekeye verdiğiniz andaki fiyatı ödeyebilir. Güneşli öğlenlerde bu fiyat çoğu zaman düşüktür. Küçük sistemler yasal bir alt sınırı korur.',
      ),
      (
        'Gece ve öğle tarifenizi kontrol edin',
        'Birçok elektrik şirketi ucuz gece tarifesini kaldırıyor. Bazıları bunun yerine öğleni ucuzlatıyor. Makineleri gece çalıştırmadan önce tarife belgenize bakın.',
      ),
      (
        'Prize takılan paneller: en fazla 600 W',
        'Küçük prize takılan güneş sistemlerine 600 watt\'a kadar izin verilir. Açmadan önce dağıtım şirketinize bildirin.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "Güneş elektriğini komşularla paylaşın: %40 daha az şebeke ücreti",
        "1 Ocak 2026'dan beri aynı şebeke bölgesindeki komşularla yerel bir elektrik topluluğu (LEG) kurabilirsiniz. Paylaşılan güneş elektriği için %40 daha az şebeke tarifesi ödersiniz; elektrik bir transformatörden geçmek zorundaysa %20.",
      ),
      (
        "Küçük sistemler: kWh başına en az 6 Rp",
        "30 kW altındaki sistemler, şebekeye verilen güneş elektriği için yasa gereği kWh başına en az 6 Rp alır. Piyasa fiyatı daha düşükse farkı dağıtım şirketi her çeyrekte öder.",
      ),
      (
        "Dik paneller bonus alır",
        "Panelleriniz en az 75 derece eğimli mi, örneğin bir cephede? O zaman Pronovo tek seferlik desteğe bir bonus ekler: cepheye entegreyse kW başına 400 CHF, cepheye monteliyse kW başına 200 CHF.",
      ),
      (
        "Tek seferlik destek 2 kW'tan itibaren",
        "Pronovo'nun tek seferlik desteği yalnızca sabit bir yerdeki en az 2 kW'lık sistemler içindir. Prize takılan küçük bir panel bu desteği almaz.",
      ),
      (
        "2027: enerji ve şebeke neredeyse aynı tutuyor",
        "2027'de tipik bir hane, enerjinin kendisi için kWh başına yaklaşık 11,35 Rp, şebeke için 10,94 Rp öder (medyan). Belediyenizin tarifesi strompreis.elcom.admin.ch adresinde.",
      ),
      (
        "Dinamik şebeke tarifeleri artık serbest",
        "2026'dan beri dağıtım şirketiniz, şebeke sakinken tüketimi ödüllendiren dinamik bir şebeke tarifesi uygulayabilir. Bu onun standart tarifesiyse, dinamik kısmı olmayan bir tarife de sunmak zorundadır.",
      ),
      (
        "Çamaşır makinesi: elektriğinizin yaklaşık %10'u",
        "Bir çamaşır makinesi ortalama olarak bir hanenin elektriğinin yaklaşık %10'unu kullanır. 20\u2060–\u206030 derecede eko programı seçin: daha uzun sürer, ama kısa program çok daha fazla elektrik ve su harcar.",
      ),
      (
        "Bulaşık makinesi elde yıkamaktan iyidir",
        "Modern bir bulaşık makinesi aynı bulaşık için elde yıkamaya göre yarı yarıya su ve dörtte bir daha az elektrik kullanır. Makineyi ancak doluyken çalıştırın ve önceden durulamayın.",
      ),
      (
        "Güneş elektriği tüketimin neredeyse %14'ünü karşılıyor",
        "2025'te İsviçre'deki güneş panelleri 7948 GWh elektrik üretti. Bu, ülkenin o yıl tükettiği tüm elektriğin %13,7'si.",
      ),
      (
        "Nisanda güneş elektriği yalnızca 2,3 Rp değerindeydi",
        "Nisan 2026'da güneş elektriği piyasada ortalama yalnızca kWh başına 2,3 Rp değerindeydi (KDV hariç). Şebeke elektriği bunun on katından fazlasına mal oluyor. İlkbaharda kendi elektriğinizi kullanmak bu yüzden daha da kârlı.",
      ),
      (
        "Çatınızın ne kadar güneş aldığını görün",
        "sonnendach.ch sitesinde federal hükümet her çatı için ne kadar elektrik ve ısı üretebileceğini gösterir. Cepheler için de bir sürümü var.",
      ),
      (
        "Bir otomobil günde 23 saat park halinde",
        "EnergieSchweiz'a göre bir otomobil ortalama günde 23 saat park halinde durur. Yani güneş parlarken elektrikli otomobili şarj etmek için çoğu zaman vakit vardır.",
      ),
    ],
    Country.li => const [
      (
        'Şebekeye verdiğiniz elektrik için ne aldığınızı sorun',
        'Şebekeye verdiğiniz elektrik için aldığınızı elektrik fiyatınızla karşılaştırın. Şebeke elektriği daha pahalıysa kendiniz kullanmak en çok tasarruf sağlar.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        '2027\'den itibaren: en yüksek çeyrek saatiniz sayılır',
        '1 Ocak 2027\'den itibaren Liechtensteinische Kraftwerke (LKW), ayın en çok elektriği aynı anda kullandığınız çeyrek saati için de kW başına 2,10 CHF alır. 17:00 ile 22:00 arası her kWh 2,10 Rp daha pahalıdır. Cihazları birbiri ardına açın.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'Şebekeye verilen elektrik: her çeyrek saatin borsa fiyatı',
        'LKW\'nin piyasa fiyatlı ödemesinde şebekeye verdiğiniz elektrik her çeyrek saatin borsa fiyatını alır, ama asla sıfırın altında değil. Güneşli öğleden sonraları bu fiyat çoğu zaman düşüktür: o zaman elektriği kendiniz kullanmak en kârlısıdır.',
      ),
      (
        'Fiyatın sıfırın altında olduğu 303 saat',
        '2025\'te elektrik borsasındaki fiyat 303 saat boyunca sıfırın altındaydı. Bu kadar çok güneş paneliyle bu giderek daha sık oluyor. En düşük fiyat 11 Mayıs\'ta 13:00 ile 14:00 arasındaydı.',
      ),
      (
        'Şebeke yazın daha ucuz',
        '2027\'de LKW\'de şebeke 1 Nisan\'dan 30 Eylül\'e kadar kWh başına 6,70 Rp. Ekimden marta kadar kWh başına 8,80 Rp (KDV hariç).',
      ),
      (
        'LKWfree: 2027\'den itibaren çeyrek saatlik fiyat',
        '2027\'den itibaren dinamik LKWfree tarifesi her çeyrek saatin borsa fiyatını izler, üstüne kWh başına 1,40 Rp. Yarının fiyatlarını bir gün önceden görürsünüz.',
      ),
      (
        'Başka tarife mi? Yalnızca 1 Ocak veya 1 Temmuz\'da',
        'LKW\'de tarifeyi yalnızca 1 Ocak veya 1 Temmuz\'dan itibaren değiştirebilirsiniz. İki ay önceden bildirin: 1 Temmuz için en geç nisan sonuna kadar.',
      ),
      (
        'Güneş panelleri: devletten kWp başına 650 CHF',
        'Mevcut bir çatıda devlet kWp başına 650 CHF verir, yani 10 kWp için 6500 CHF. Belediye genellikle aynı tutara kadar ekler. Belediyenize sorun.',
      ),
      (
        'Destek mi? Önce onay, sonra başlayın',
        'Güneş panellerine veya ısı pompasına ancak destek onaylandıktan sonra başlayın. Daha önce başlarsanız destek hakkınızı kaybedersiniz.',
      ),
      (
        'Isı pompalı termosifon: 750 CHF destek',
        'Sıcak su için ısı pompalı bir termosifona devlet 750 CHF verir. Konut başına bir termosifon desteklenir.',
      ),
      (
        'Her üç binadan biri güneş elektriği üretiyor',
        '2025 sonunda Liechtenstein\'da toplam 87,1 MWp gücünde 3852 güneş sistemi vardı. Böylece binaların yaklaşık üçte biri kendi güneş elektriğini üretiyor.',
      ),
      (
        '20 derecede yıkayın',
        'Çok kirli olmayan çamaşır 20 derecede iyi temizlenir, diyor LKW. Bu, 60 derecede yıkamaya göre %70\'e kadar enerji tasarrufu sağlar.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Prize takılan paneller: en fazla 600 W',
        'Küçük prize takılan güneş sistemlerine 600 watt\'a kadar izin verilir. Sisteminizi LKW\'ye kaydettirin. LKW sayacınızı ücretsiz uyarlar.',
      ),
    ],
    Country.lu => const [
      (
        'Şebekeye vermek mi, kendiniz kullanmak mı?',
        'Şebekeye verdiğiniz elektrik için ne aldığınıza bakın ve elektrik fiyatınızla karşılaştırın. Şebeke elektriği daha pahalıysa kendiniz kullanmak en çok kazandırır.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        '2027\'de başlayan sistemlere sabit ödeme',
        '10 kWp\'ye kadar sisteminiz 2027\'de şebekeye elektrik vermeye başlarsa sabit ödeme kWh başına 0,1293 avrodur. 10 ile 30 kWp arasında 0,1215 avrodur.',
      ),
      (
        'Klimabonus mu, sabit ödeme mi?',
        'Yeni güneş panelleri için Klimabonus alırsanız, şebekeye verdiğiniz elektrik için sabit ödemeden vazgeçersiniz. Fazlanızı yine de piyasa fiyatından satabilirsiniz.',
      ),
      (
        'Klimabonus doğrudan faturadan',
        '1 Ocak 2027\'den itibaren yeni güneş panelleri için Klimabonus, bataryalı ya da bataryasız, doğrudan faturadan düşülebilir. Firma tutarın tamamını size indirim olarak yansıtmalıdır.',
      ),
      (
        'Ev bataryası: 2.250 avroya kadar Klimabonus',
        'Güneş panellerinizin yanındaki ev bataryası için Klimabonus alırsınız. Batarya en az 2 kWh olmalı; 9 kWh\'den itibaren en yüksek tutar olan 2.250 avroyu alırsınız.',
      ),
      (
        'Isı pompası: Haziran 2027 sonuna kadar yüksek Klimabonus',
        'Mevcut bir konut için en geç 30 Haziran 2027\'de ısı pompası sipariş ederseniz Klimabonus daha yüksektir. Fatura da en geç 31 Aralık 2028\'de kesilmiş olmalıdır.',
      ),
      (
        'Akıllı sayacınız her çeyrek saatte ölçer',
        'Creos\'un Smarty sayacı elektrik tüketiminizi her çeyrek saatte kaydeder. Sayaçta ayrı bir ekran ya da akıllı ev sistemi için bir giriş vardır.',
      ),
      (
        'Temmuz: aralığın altı katı güneş',
        'MeteoLux\'e göre temmuzda güneş ortalama olarak aralıktakinin yaklaşık altı katı kadar uzun parlar. Yani panelleriniz kışın çok daha az elektrik üretir.',
      ),
      (
        'Güneş en büyük elektrik kaynağı',
        '2025\'te Lüksemburg\'da üretilen elektriğin %34\'ü güneşten geldi. Güneş böylece ilk kez rüzgârı geçti.',
      ),
      (
        'Eski sistem mi? Öz tüketime ücretsiz geçin',
        'Eski sisteminiz tüm elektriği şebekeye mi veriyor? Ek ücret ödemeden elektriği kendiniz kullanmaya geçebilirsiniz. Bunun için dağıtım şirketinizle iletişime geçin.',
      ),
      (
        'Kurutma makinesi: ütü kuruluğunu seçin',
        'Ütü kuruluğu programı, dolap kuruluğundan daha az enerji harcar. Daha da iyisi: çamaşırı dışarıda kurutun ve önce iyice sıkın.',
      ),
      (
        'Elektrik fiyatı desteği 2027\'de de',
        'Hükümet, 2027\'de de elektrik fiyatınızın kWh başına 4 sentini (KDV dahil) ödemeye devam etmeyi kararlaştırdı. Bu, yılda 25.000 kWh\'den az kullanan haneler için geçerlidir.',
      ),
      (
        'Şebeke bedeli: gücünüze dikkat edin',
        '1 Ocak 2025\'ten beri her hanenin bir referans gücü var. Aynı anda daha fazla elektrik kullanırsanız, bu fazla kısım kWh başına daha pahalı olur. Çoğu hane için fark şimdilik küçük. Cihazları art arda çalıştırmak yardımcı olur.',
      ),
    ],
    Country.gb => const [
      (
        'Kendi güneş elektriğiniz şebekeye vermekten daha değerli',
        'Kendi kullandığınız her birim (kWh), Ocak⁠–⁠Mart 2027 fiyat tavanında yaklaşık 33p tasarruf sağlar. Çoğu şebekeye verme tarifesi birim başına 3p ile 15p arası öder.',
      ),
      (
        'Şebekeye verme tarifenizin ne ödediğini kontrol edin',
        'Büyük tedarikçiler şebekeye verdiğiniz her birim için size 0p üzerinde ödeme yapmak zorundadır. Bazıları yalnızca yaklaşık 3p öder; kendi müşterilerine yönelik tarifeler çoğu zaman 12p ile 15p öder. Şebekeye verme tedarikçinizin elektrik tedarikçiniz olması gerekmez.',
      ),
      (
        'Eski Feed-in Tariff mı? Kullandığınız her birim önemli',
        'Eski bir Feed-in Tariff\'te ve şebekeye verme sayacı olmadan, şebekeye verdiğiniz genellikle panellerinizin ürettiğinin yarısı olarak sayılır. Evde daha çok kullanmak bu ödemeyi düşürmez.',
      ),
      (
        'Prize takılan panellere 27 Ağustos 2026\'dan beri izin var',
        'İngiltere, İskoçya ve Galler\'de ev başına 800 W\'a kadar onaylı tek bir prize takılan set kullanabilirsiniz. Eksiksiz bir set satın alın. Kuzey İrlanda\'da henüz izin yok.',
      ),
      (
        '31 Mart 2027\'ye kadar elektrikte KDV yok',
        '1 Ekim 2026\'dan 31 Mart 2027\'ye kadar evdeki elektrikte KDV yok. Bir kurulumcunun taktığı güneş panelleri ve bataryalarda da o tarihe kadar %0 KDV var.',
      ),
      (
        'Kuzey İrlanda: kendiniz kullanmak en çok kazandırır',
        'Power NI, Temmuz 2026\'dan beri KDV dahil birim başına yaklaşık 34p alıyor. Şebekeye verilen elektrik için 1 Ekim 2026 ile 30 Eylül 2027 arasında birim başına 11,88p öder, yılda bir kez.',
      ),
      (
        'Elektrikli araç: şarj istasyonu daha geç başlayabilir',
        'Yeni ev şarj istasyonları varsayılan olarak hafta içi yoğun saatlerden kaçınır. Bunu değiştirebilirsiniz. Ayarlanandan yarım saate kadar geç de başlayabilirler. Şarj, gösterilen saatten sonra başlayabilir.',
      ),
      (
        'Kurutma makinesini yalnızca evde biri varken çalıştırın',
        'Cornwall itfaiyesi, çamaşır makinesini veya kurutma makinesini asla gece ya da gözetimsiz çalışır bırakmamanızı önerir. Londra itfaiyesi, kurutma makinesinin filtresini her yüklemeden sonra temizlemenizi önerir.',
      ),
      (
        'Isı pompalı kurutma makinesi mi? Geri çağırmaya bakın',
        'Londra İtfaiyesi, Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona ve Montpellier markalı bazı ısı pompalı kurutma makinelerinin kullanılmamasını istiyor. Sizinkini kontrol edin ve onarttırın.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: ucuz saatler genellikle gece',
        'Economy 7 ile her gece yedi saat daha ucuz elektriğiniz olur, genellikle 00:00 ile 07:00 arası. Kesin saatler tedarikçinize ve sayacınıza bağlıdır. Faturanıza bakın.',
      ),
      (
        'Elektrik akşamın erken saatlerinde en pahalı',
        'Toptan piyasada elektrik genellikle akşam zirvesinde en pahalı, gece ise en ucuzdur. Ofgem akşam zirvesi olarak 16:00 ile 19:00 arasını belirtir.',
      ),
      (
        'Yoğun saatlerde daha az elektriğe ödeme alın',
        'Elektrik sistemini yöneten NESO\'nun Demand Flexibility Service programında, yoğun saatlerde daha az elektrik kullanırsanız tedarikçiniz sizi ödüllendirebilir. Akıllı sayaç gerekir. Katılmamak bir şeye mal olmaz.',
      ),
      (
        'Elektriğiniz ne kadar temiz? Günler önceden bakın',
        'NESO, Büyük Britanya\'nın her bölgesi için elektriğin ne kadar temiz olacağını dört günden fazla önceden carbonintensity.org.uk sitesinde tahmin eder. Cihazlarınızı elektrik en temizken çalıştırın.',
      ),
      (
        'Gecikmeli başlatma: en fazla bir gün önceden',
        'Yasaya göre yeni bir çamaşır makinesi, kurutmalı çamaşır makinesi veya bulaşık makinesinin gecikmeli başlatması bir günden fazla ileriye ayarlanamaz. Yani en erken güneşli saatlerden önceki gün ayarlayın.',
      ),
      (
        'İngiltere\'de prize takılan paneller: ahşaba değil',
        'İngiltere\'de imar izni olmadan prize takılan güneş kiti ahşap bir duvara, balkona, çite veya kapıya ya da ahşap kaplamaya takılamaz. Ahşap olmayan bir yer seçin.',
      ),
      (
        'Sattığınız güneş elektriğine gelir vergisi yok',
        'Evinizdeki panellerden sattığınız elektrik için gelir vergisi ödemezsiniz. Koşul: evinizin kullandığından çok daha fazla elektrik üretmeyi planlamamanız.',
      ),
      (
        'Shetland: mayıs hazirandan daha güneşli',
        'Shetland\'daki Lerwick\'te güneş mayısta ortalama yaklaşık 192 saat parlar, haziranda (148 saat) olduğundan fazla. Aralıkta ise yalnızca yaklaşık 21 saattir.',
      ),
      (
        'Kuzey İrlanda: Economy 7 saatle birlikte kayar',
        'Power NI\'da yedi ucuz saat kış saatinde 01:00 ile 08:00, yaz saatinde 02:00 ile 09:00 arasındadır. Saatler değiştiğinde onlar da kayar.',
      ),
      (
        'Kuzey İrlanda: en güneşli ay mayıs',
        'Kuzey İrlanda\'da güneş en çok mayısta, en az aralıkta parlar. Temmuz ve ağustosta daha fazla bulut ve batı rüzgârı yüzünden çoğu zaman beklediğinizden az güneş olur.',
      ),
    ],
    Country.fr => const [
      (
        'Kendi güneş elektriğiniz kWh başına yaklaşık €0,19 değerinde',
        'Şebeke elektriği kWh başına yaklaşık €0,20 (1 Ağustos 2026\'dan beri tarif Bleu Base). Yeni sistemler (5 Haziran 2026\'dan itibaren) şebekeye verilen her kWh için yalnızca €0,011 alır.',
      ),
      (
        'Yeni sistemler için güneş primi artık yok',
        '5 Haziran 2026\'dan beri yeni sistemler artık “prime à l\'autoconsommation” almıyor ve şebekeye verme ücreti kWh başına €0,011 seviyesine düştü. Eski sözleşmeler tarifelerini 20 yıl korur.',
      ),
      (
        'Ucuz saatler öğleden sonraya kayıyor',
        'Enedis, mevsime göre “heures creuses” saatlerinin bir kısmını öğleden sonraya kaydırıyor. Faturanızı kontrol edin: saatleriniz değişmiş olabilir.',
      ),
      (
        'Prize takılan güneş seti: önce Enedis\'e bildirin',
        'Tak-çalıştır bir güneş seti, ücretsiz CACSI sözleşmesiyle Enedis\'e bildirilmelidir. Şebekeye verdiği elektrik ödenmez. Bu yüzden makinelerinizi set üretirken çalıştırın.',
      ),
      (
        'Tempo: güneşi kırmızı günlere saklayın',
        'Tempo seçeneğinde, 22 kırmızı günde puant saat elektriği kWh başına €0,70 üzerinde tutar. Kırmızı bir günde makinelerinizi güneş enerjisiyle çalıştırın ya da mavi bir günü bekleyin.',
      ),
      (
        'Kurutma makinesini yalnızca evdeyken çalıştırın',
        'Bir itfaiyeci, dışarıdayken veya uyurken kurutma makinesini çalıştırmamayı önerir. Tüy filtresini her kullanımdan sonra temizleyin. Her evde bir duman dedektörü olmalı.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'Çatıya panel mi? Önce belediyeye',
        'Çatıya güneş paneli için önce mairie\'ye bir “déclaration préalable” verirsiniz. Dosya tamamsa belediyenin yanıt için 1 ayı vardır. Zamanında yanıt gelmezse bu genelde evet demektir.',
      ),
      (
        'Küçük güneş sistemlerinde %5,5 KDV',
        'Bir konuttaki en fazla 9 kW panellerde KDV %20 yerine %5,5\'tir. Kurulumcu sertifikalı olmalı ve elektrik yerinde kullanılmalıdır. Ev bataryası buna dahil değildir.',
      ),
      (
        '3 kWp\'ye kadar: sattığınız elektriğe vergi yok',
        'En fazla 3 kWp bir sistemin elektriğinden gelen para gelir vergisinden ve sosyal kesintilerden muaftır. Sistem işiniz için değilse, tamamını ya da yalnızca fazlasını satmanız için geçerlidir.',
      ),
      (
        'Tempo: yarının rengi 10:30\'da',
        'RTE her gün 10:30\'da ertesi günün Tempo rengini yayımlar. Böylece çamaşır makinesini bugün mü yarın mı çalıştıracağınızı zamanında bilirsiniz.',
      ),
      (
        '24 ve 31 Aralık asla kırmızı değil',
        '1 Kasım 2026\'dan beri 24 ve 31 Aralık artık kırmızı Tempo günü olamaz. Yine de mavi ya da beyaz olabilirler.',
      ),
      (
        'Gece her zaman en az 5 ucuz saat',
        'Öğleden sonra ucuz saatler olsa bile gece 23:00 ile 07:00 arasında art arda en az 5 ucuz saatiniz kalır.',
      ),
      (
        'Zamanlayıcılı termosifon mu? Kendiniz ayarlayın',
        'Sayaca bağlı bir termosifon yeni ucuz saatlere kendiliğinden uyar. Elle ayarlanan bir zamanlayıcı kullanıyorsanız, saatleriniz değişince onu güncellemeyi unutmayın.',
      ),
      (
        'Düzenlenen tarife şubat ve ağustosta değişir',
        'Tarif Bleu yılda iki kez, şubatta ve ağustosta değişir. O zaman tüketimi kaydırmanın hâlâ aynı kadar tasarruf sağlayıp sağlamadığına bakın.',
      ),
      (
        'Öğlen elektrik bazen bedavadan da ucuz',
        '2025\'te toptan fiyat 513 saat boyunca negatifti, çoğunlukla nisandan ağustosa öğle saatlerinde. Sabit fiyatla bunu faturanızda görmezsiniz.',
      ),
      (
        'Güney neredeyse iki kat daha fazla güneş alır',
        'Brest ve Rouen yılda yaklaşık 1.500 saat güneş alır, Marsilya yaklaşık 2.800. Ne kadar güneyde yaşarsanız panelleriniz o kadar çok elektrik üretir.',
      ),
      (
        'EcoWatt: elektriğin hava durumu',
        'RTE ve ADEME\'nin EcoWatt\'ı şebekenin ne kadar yüklü olduğunu gösterir. Yeşil: uyarı yok. Turuncu: şebeke gergin. Kırmızı: çok gergin, tüketim düşmezse kesintiler olur.',
      ),
      (
        'Ev bataryası: Fransa\'da nadiren kârlı',
        'photovoltaique.info\'ya göre kendi güneş elektriğiniz için bir batarya Fransa\'da nadiren kendini amorti eder, çünkü pahalıdır. Cihazlarınızı güneş varken çalıştırmanız daha iyi.',
      ),
    ],
    Country.dk => const [
      (
        'Kendi güneş elektriğinizi kullanmak hâlâ satmaktan iyi',
        'Fazla elektrik saatlik piyasa fiyatından ödenir, ilkbaharda öğlen saatlerinde çoğu zaman kWh başına yalnızca yaklaşık 20 øre. Elektrik satın almak çok daha pahalı, çünkü şebeke tarifeleri ve KDV eklenir.',
      ),
      (
        'Kışın 17:00⁠–⁠21:00 arasından kaçının',
        '1 Ekim\'den 31 Mart\'a kadar çoğu dağıtım şirketi en yüksek tarifesini 17:00 ile 21:00 arası uygular. Radius\'ta 2026\u2060–\u206027 kışında bu, kWh başına yaklaşık 100 øre; gece ise yaklaşık 11 øre.',
      ),
      (
        'Elektrik vergisi 2026 ve 2027\'de neredeyse sıfır',
        'Elafgift, 1 Ocak 2026\'dan 31 Aralık 2027\'ye kadar kWh başına yaklaşık 1 øre. Önceden yaklaşık 90 øre idi. Elektrik daha ucuz, bu yüzden tüketimi güneşe kaydırmak biraz daha az tasarruf sağlar.',
      ),
      (
        'Balkon panelleri: normal prize değil',
        'Danimarka\'da güneş panelleri sıradan bir fiş ve prizle bağlanamaz. Balkon panellerine yalnızca yetkili bir elektrikçi onları normal bir sistem gibi bağlarsa izin verilir.',
      ),
      (
        'Kurutma makinesi: duman dedektörü ve temiz filtre',
        'Bolius\'a göre çalışan bir duman dedektörü yangında hayat kurtarabilir: onu düzenli olarak test edin. Kurutma makinesinin tüy filtresini her yüklemeden sonra temizleyin.',
      ),
      (
        'Şebeke tarifesi gün içinde değişir',
        'Forbrugerrådet Tænk\'e göre şebeke tarifesi, sabit ya da değişken fiyatla, gün içinde değişir. Kışın genellikle 17:00 ile 21:00 arasında en yüksektir. Yapabildiğinizi en ucuz saatlere kaydırın.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'Pahalı saatlerde dondurucuyu kapatmayın',
        'Danimarka enerji ajansı diyor ki: birkaç kron tasarruf etmek için dondurucuyu kapatmayın. Yiyecekler daha kısa dayanır ve sonra dondurucu yeniden soğumak için daha çok elektrik harcar.',
      ),
      (
        'Uzun eko program daha az harcar',
        'Sparenergi\'ye göre kısa bir bulaşık makinesi programı çoğu zaman uzun bir eko programdan daha çok enerji harcar. Eko\'yu seçin ve güneş varken sakince çalışsın.',
      ),
      (
        'Gecikmeli başlatma neredeyse bedava',
        'Sparenergi\'ye göre başlama saatini bekleyen bir çamaşır makinesi yalnızca birkaç watt harcar. Sabit kWh fiyatında bile sonra başlatmak kazandırır: elektriğin taşınması gece daha ucuz.',
      ),
      (
        'En çok güneş Kattegat çevresinde ve Bornholm\'da',
        'Danimarka\'da güneş yılda ortalama yaklaşık 1.669 saat parlar (1991–2020). En çok güneşi Kattegat bölgesi ve Bornholm, en azını Orta Jutland alır.',
      ),
      (
        'Haziranda aralıktan beş kat fazla güneş',
        'Güneş normalde haziranda yaklaşık 227 saat, aralıkta ise yalnızca yaklaşık 43 saat parlar (DMI, 1991–2020). Kışın paneller bu yüzden çok daha az elektrik üretir.',
      ),
      (
        'Paneller güneş görünmese de çalışır',
        'Danimarka en çok güneş alan ülke değil. Yine de Energistyrelsen\'e göre güneş enerjisi orada iyi çalışır: panellerin elektrik üretmesi için güneşin görünmesi gerekmez.',
      ),
      (
        'Dünyanın ilk deniz rüzgâr santrali',
        'Dünyanın ilk deniz rüzgâr santrali Danimarka\'da: Lolland açıklarındaki Vindeby, 1991\'den. Bugün Danimarka elektriğinin %40\'tan fazlası rüzgârdan geliyor.',
      ),
      (
        'Yaklaşık 175.000 güneş sistemi',
        '30 Eylül 2026\'da Danimarka\'da şebekeye bağlı 175.455 güneş sistemi vardı, toplam yaklaşık 5.468\u00A0MW.',
      ),
      (
        'Her dört arabadan biri elektrikli',
        'Ekim 2026 sonunda Danimarka\'da 741.200 elektrikli otomobil vardı: tüm otomobillerin %24,9\'u. Neredeyse 10\'da 9\'u hanelere ait.',
      ),
      (
        'Arabayı prizden şarj etmek: en fazla 6\u00A0A',
        'Sıradan bir Danimarka prizi uzun süre yalnızca 6\u00A0A kaldırır, diyor Sikkerhedsstyrelsen. Daha iyisi: yetkili bir elektrikçinin kurduğu, kendi kaçak akım rölesi olan bir şarj hattı (Bolius).',
      ),
      (
        'Panel veya ısı pompası kurulumu için vergi indirimi',
        'Güneş paneli (bataryalı da olur) ya da ısı pompası kurulumunun işçiliği håndværkerfradrag\'a girer: 2027\'de kişi başı 9.200\u00A0kr.\'a kadar (2026\'da 9.000\u00A0kr.). Malzeme sayılmaz; nakit ödemeyin.',
      ),
      (
        'Güneş elektriği satmak: 7.000\u00A0kr.\'a kadar vergisiz',
        'Kendi kullandığınız elektrik vergisizdir. Yılda 7.000\u00A0kr.\'dan fazla satarsanız, genellikle aşan kısmın %60\'ı gelir sayılır (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'Kendi güneş elektriğinizi kullanmak çoğu zaman en çok kazandırır',
        'Şebekeye verdiğiniz elektrik için ne aldığınızı ve şebekeden aldığınız elektrik için ne ödediğinizi kontrol edin. Satın almak daha mı pahalı? O zaman güneş varken kendi elektriğinizi kullanın.',
      ),
      (
        'Kurallar ülkeden ülkeye değişir',
        'Mahsuplaşma, şebekeye verme ücreti, prize takılan paneller ve şebeke tarifeleri ülkeye, bazen de bölgeye göre değişir. Sizin için neyin geçerli olduğunu dağıtım şirketinize veya enerji tedarikçinize sorun.',
      ),
      (
        'Prize takılan paneller: önce kurallara bakın',
        'Bazı ülkelerde küçük panelleri prize takabilirsiniz. Başkalarında onları yalnızca bir elektrikçi bağlayabilir.',
      ),
      (
        'Kurutma makinesi: yalnızca evdeyken',
        'Kurutma makinesini yalnızca evde ve uyanıkken çalıştırın. Tüy filtresini her kullanımdan sonra temizleyin. Çalışan bir duman dedektörünüz olsun.',
      ),
      (
        'Tahmin burada daha az kesin olabilir',
        'Burada tahmin yakındaki ölçümlerden değil, bir hava durumu modelinden gelir. Bir bulut, modelin gösterdiğinden daha erken veya daha geç gelebilir. Siz de gökyüzüne bakın.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'Güney yarımküre: yaz aralık civarında',
        'Ekvatorun güneyinde mi yaşıyorsunuz? Orada yaz aralık civarında, kış haziran civarında olur. En güneşli aylar yılbaşı civarına denk gelir.',
      ),
      (
        'Ocak ayında Dünya güneşe en yakın',
        'Yine de kuzeyde o sırada kış vardır. Mevsimler Dünya\'nın eğikliğinden olur, güneşe uzaklıktan değil.',
      ),
      (
        'Güneş öğlesi yıl boyunca kayar',
        'Güneşin en yüksekte olduğu ana güneş öğlesi denir. Yıl boyunca kayar, yani her gün aynı saate denk gelmez.',
      ),
      (
        'Güneş panelleri soğuğu sever',
        'Güneş hücreleri genelde düşük sıcaklıkta en iyi çalışır. Güneşli ve serin bir gün panelleriniz için iyidir.',
      ),
      (
        'Çamaşır: enerjinin çoğu suyu ısıtır',
        'Bir çamaşır makinesinin enerjisinin yaklaşık %90\'ı suyu ısıtmaya gider. Daha soğuk bir yıkama çok daha az elektrik harcar.',
      ),
      (
        'Bulaşık makinesi: dolu çalıştırın, önden durulamayın',
        'Bulaşık makinesi yarı dolu da tam dolu da aşağı yukarı aynı elektrik ve suyu harcar. Önden durulamak ek su ve enerji harcar: sadece artıkları sıyırın.',
      ),
      (
        'Isı pompalı kurutma makinesi: çok daha az elektrik',
        'Isı pompalı kurutma makinesi, normal bir kurutma makinesinden yaklaşık %70 daha az enerji harcar.',
      ),
      (
        'İlk kullanışlı güneş hücresi 1954\'ten',
        'ABD\'de Bell Telephone araştırmacıları 1954\'te gerçekten kullanılabilen ilk güneş hücresini yaptı. Panelleriniz bunun üzerine kurulu.',
      ),
      (
        '2025\'te güneş rüzgârı geçti',
        '2025\'te güneş panelleri dünyada ilk kez rüzgâr türbinlerinden fazla elektrik üretti: 2.778 TWh, 2024\'ten %30 fazla.',
      ),
      (
        'Neredeyse her yerde günde 3 ila 5 kWh',
        'İnsanların %93\'ü, 1 kWp panelin ortalama günde 3 ila 5 kWh verdiği bir ülkede yaşıyor. Güneşli ülkelerde üretim yıl boyunca çoğu zaman az değişir.',
      ),
      (
        'İspanya: hafta sonunun tamamı ucuz saat',
        'İspanya\'nın 2.0TD tarifesinde cumartesi, pazar ve tarihi sabit olan resmî tatiller gün boyu ucuz saattir. Hafta içi elektrik 10:00–14:00 ve 18:00–22:00 arasında en pahalıdır (Ceuta ve Melilla: bir saat sonra).',
      ),
      (
        'Ontario: gece çok ucuz elektrik',
        'Ontario\'da (Kanada) Ultra-Low Overnight tarifesinde elektrik her gece 23:00–07:00 arasında kWh başına 3,7 sent. Hafta içi 16:00–21:00 arasında 37,7 sent. Fiyatlar Kanada senti cinsindendir; OEB 1 Kasım 2026\'dan itibaren belirledi.',
      ),
      (
        'ABD: güneş paneline vergi indirimi bitti',
        'ABD\'de %30\'luk federal vergi indirimi, 31 Aralık 2025\'ten sonra kullanılmaya başlanan güneş panelleri ve ev bataryaları için geçerli değil.',
      ),
      (
        '2 Ağustos 2027\'de tam güneş tutulması',
        '2 Ağustos 2027\'de güneş 6 dakika 23 saniyeye kadar tamamen kapanacak; Fas, İspanya, Mısır ve Suudi Arabistan bunlar arasında. Panelleriniz o sırada bir süre çok daha az üretir.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'Bildirim gelmiyor mu?';
  @override
  String get hulpIntro =>
      'Android, bir süredir açmadığınız uygulamaları kısıtlar. '
      'Bildirimlerin gelmeye devam etmesi için:';
  @override
  String get hulpAlleTelefoons => 'Tüm telefonlar';
  @override
  List<String> get hulpAlleStappen => const [
    'SunMoment\'i arada bir açın — bu, uygulamayı Android için “etkin” tutar.',
    'Ayarlar → Uygulamalar → SunMoment → Pil → “Kısıtlanmamış”ı seçin veya “Kullanılmıyorsa etkinliği duraklat”ı kapatın.',
    'Bildirimlerin açık olduğunu kontrol edin: Ayarlar → Uygulamalar → SunMoment → Bildirimler.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'Ayarlar → Pil → Arka plan kullanım sınırları → SunMoment\'i “Uyuyan uygulamalar” ve “Derin uyuyan uygulamalar”dan kaldırın.',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'Ayarlar → Uygulamalar → SunMoment → Pil tasarrufu → “Kısıtlama yok”.',
    'SunMoment için “Otomatik başlatma”yı açın.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'Ayarlar → Pil → Gelişmiş → SunMoment için optimizasyonu kapatın.',
    'SunMoment için “Otomatik başlatma”yı açın.',
  ];
  @override
  String get hulpSlot =>
      'Hâlâ bildirim yok mu? O zaman uygulamayı kendiniz açın: her zaman en güncel planı görürsünüz.';
  @override
  String get grpPlaats => 'Yer';
  @override
  String get grpDak => "Paneller ve batarya";
  @override
  String get grpApparaten => 'Cihazlar';
  @override
  String get grpHulp => 'Yardım ve bilgi';
  @override
  String get gekochtKort => 'Satın alındı';
  @override
  String get gratisHierKort => 'Bu telefonda ücretsiz';
  @override
  String get gratisHier =>
      'Google Play bu uygulamayı telefonunuzda satamıyor; bu yüzden burada her şey ücretsiz.';
  @override
  String get geenApparatenKort => 'Henüz cihaz yok';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Kapalı'
          : [
              if (ochtend != null) 'sabah $ochtend',
              if (avond != null) 'akşam $avond',
            ].join(' · ');
  @override
  String get nuLabel => 'şimdi';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'güneşli',
        DayVerdict.wisselend => 'parçalı güneşli',
        DayVerdict.weinigZon => 'az güneş',
      };
  @override
  String get programmaDuurVraag =>
      'Genellikle seçtiğiniz program ne kadar sürüyor? (ekranda gösterilir)';
  @override
  String get programmaDuurEco =>
      'Eco programı genellikle 3 ila 4\u00A0saat sürer.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      '${isToday ? 'Bugün' : 'Yarın'} şunlar için güneşli zaman kalmadı: $names.';
  @override
  String get timerStapVraag =>
      "Zamanlayıcınız hangi adımlarla ilerliyor?";
  @override
  String timerStapHint(String uur) =>
      "Önce yarım saat, sonra tam saat mi? O zaman “$uur” seçin.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "$grens üzerinde bu makinenin zamanlayıcısı birer saat ilerler. Adım olarak “$uur” seçin.";
  @override
  String timerMerkStapVan(String uren) =>
      "Bu makinenin zamanlayıcı adımı: $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "En uzun süre modele göre değişir.";
  @override
  String get timerLetOpKop =>
      "Makine başka bir şey mi yapıyor?";
  @override
  String get timerLetOpStart =>
      "Geri sayım başlamıyor mu? Kapağın iyice kapalı olduğuna ve başlata bastığınıza bakın.";
  @override
  String get timerLetOpMeteen =>
      "Hemen mi başlıyor? Seçtiğiniz süre programdan kısadır. Daha uzun bir süre seçin.";
  @override
  String get timerLetOpUit =>
      "Makineyi kapattınız mı ya da elektrik mi kesildi? Zamanlayıcı çoğu zaman silinir. Yeniden ayarlayın.";
  @override
  String get timerLetOpSlot =>
      "Düğmeler çalışmıyor mu? Çocuk kilidi açık olabilir. Genellikle kilit simgeli düğmeye birkaç saniye basılı tutunca kapanır.";
  @override
  String get timerLetOpWasmiddel =>
      "Çamaşır uzun süre mi bekleyecek? O zaman sıvı yerine toz deterjan kullanın.";
  @override
  String get accuVeilig =>
      "Bisiklet, scooter veya motosiklet bataryasını yalnızca evde ve uyanıkken şarj edin. Dolunca fişten çekin.";
  @override
  String get voorbeeldAirco =>
      "Taşınabilir klima";
  @override
  String get voorbeeldBroodbakmachine =>
      "Ekmek makinesi";
  @override
  String get voorbeeldStep =>
      "Elektrikli scooter";
  @override
  String get voorbeeldScooter =>
      "Elektrikli moped";
  @override
  String get voorbeeldSlowcooker =>
      "Yavaş pişirici";
  @override
  String get voorbeeldWasDroog =>
      "Kurutmalı çamaşır m.";
  @override
  String get timerMerkStopUit =>
      "İptal etmek mi istiyorsunuz? Makineyi kapatın.";
  @override
  String get timerMerkStopNul =>
      "İptal etmek mi istiyorsunuz? Süre kaybolana kadar zamanlayıcı düğmesine basın.";
  @override
  String get timerMerkStopPauze =>
      "İptal etmek mi istiyorsunuz? Önce başlat/duraklat düğmesine basın, sonra süreyi sıfırlayın.";
  @override
  String get timerMerkStopStart =>
      "İptal etmek mi istiyorsunuz? Başlat düğmesini birkaç saniye basılı tutun.";
  @override
  String get timerMerkStopTimer =>
      "İptal etmek mi istiyorsunuz? Zamanlayıcı düğmesini birkaç saniye basılı tutun.";
  @override
  String get timerMerkStopProgramma =>
      "İptal etmek mi istiyorsunuz? Başka bir program seçin.";
  @override
  String get timerMerkStopMeteen =>
      "Ardından zamanlayıcı düğmesine bir kez daha basarsanız program hemen başlar.";
  @override
  String get timerMerkStroomWeg =>
      "Elektrik mi kesildi ya da fiş mi çekildi? Zamanlayıcı silinmiştir. Yeniden ayarlayın.";
  @override
  String get timerMerkStroomKlok =>
      "Elektrik mi kesildi? Saati ve zamanlayıcıyı yeniden ayarlayın.";
  @override
  String get timerMerkStroomBlijft =>
      "Saat, elektrik kesilse de çalışmaya devam eder.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Prizle bu makine arasına zaman saati veya başka bir anahtar koymayın. Kullanım kılavuzu bunu yasaklar.";
  @override
  String get timerMerkTeKort =>
      "Süre programdan kısa mı? O zaman hemen başlar.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: zamanlayıcı adımı $stap olduğu için güneşli saatlere sığmıyor. Cihazı saat $tijd itibarıyla kendiniz çalıştırabilirsiniz.";
  @override
  String get timerMerkVensterStart =>
      "Saatten yalnızca bir başlangıç saati seçersiniz. Bunu uygulamadan alın.";
  @override
  String get timerMerkVensterUren =>
      "Saatten bir başlangıç saati, sonra da kaç saat süreceğini seçersiniz. Uygulamadaki başlangıçtan bitişe kadar olan saatleri sayın.";
  @override
  String get timerMerkStopKnop =>
      "İptal etmek mi istiyorsunuz? Zamanlayıcı düğmesine bir kez daha basın.";
  @override
  String get timerMerkSlotOpen =>
      "Şarj istasyonu kilitli mi? O zaman şarj başlamaz. Önce kilidini açın.";
  @override
  String get timerMerkLaadklep =>
      "Kabloyu takın ve arabayı kilitleyin. Sonra bir dakika içinde şarj kapağındaki düğmeye basın. Araba ancak o zaman bekler.";
  @override
  String get timerMerkVenster =>
      "Saatten bir başlangıç ve bir bitiş saati seçersiniz. Bunları uygulamadan alın.";
  @override
  String get timerLetOpSchakelklok =>
      "Çamaşır makinesini, kurutma makinesini veya bulaşık makinesini zaman saatine ya da akıllı prize bağlamayın. Birçok üretici bunu yasaklar. Makinenin kendi zamanlayıcısını kullanın.";
  @override
  String timerMerkFout(String modellen) =>
      "Ağustos–Kasım 2024 arasında üretilmiş $modellen modeliniz mi var? Bir arıza yüzünden hemen başlayabilir. Üretici bunu ücretsiz onarır.";
  @override
  String get timerMerkStap10 =>
      "Bu makine onar dakikalık adımlarla ayarlanır.";
  @override
  String get timerMerkEenSchema =>
      "Şarj istasyonunuzun da programı mı var? Yalnızca birini açın, yoksa araba şarj olmayabilir.";
  @override
  String get apparaatRijstkoker =>
      "Pilav pişirici";
  @override
  String get apparaatAirco =>
      "Klima";
  @override
  String get timerMerkAlle =>
      "Tümü";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0sa';
    return h == 0 ? '½\u00A0sa' : '$h½\u00A0sa';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? 'Deneme: $days gün kaldı'
      : 'Ücretsiz denemeniz neredeyse bitti';
  @override
  String get ongedaanMaken => 'Geri al';
  @override
  String get apparatenKiezen => 'Cihazları seçin';
  @override
  String get kiesMinstensEen => 'En az bir cihaz seçin.';
  @override
  String get apparaatWeg => 'Cihaz kaldırıldı.';
  @override
  String get naamNodig => 'Önce bir ad girin';
  @override
  String get prijzenWissen => 'Fiyatları sil';
  @override
  String get ogBatterijPerDag => 'Gün gün akü';
  @override
  String get nachtMagWel => 'Gece olabilir';
  @override
  String get faqNietGevonden => 'Soru bulunamadı.';
  @override
  String get faqZoeken => 'Sorularda ara';
  @override
  String get accuInvullen => 'Ev bataryasını girin';
  @override
  String get feedbackEerstBericht => 'Önce mesajınızı yazın';
  @override
  String get widgetHandmatig =>
      'Olmuyor mu? Ana ekranınıza basılı tutun ve Widget\'lar → SunMoment\'i seçin.';
  @override
  String avondVroegst(String tijd) =>
      'En erken $tijd: akşam bildirimi yarınla ilgilidir.';
  @override
  String get huisNietBijgewerkt =>
      'Henüz güncellenmedi. Daha sonra tekrar deneyin.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'İnternet bağlantısı yok. Bağlantı geri gelir gelmez ev halkının bilgileri güncellenecek.';
  @override
  String get aiSyncHalf =>
      'Ev halkınızdan diğerlerinin yaptıkları geldi. Bu telefonun yaptıkları bir dahaki sefere gönderilecek.';
  @override
  String get aiWachttijdVoorbij =>
      'Bekleme süresi doldu. Şimdi tekrar deneyin.';
  @override
  String get aiNieuweCodeLater =>
      'Diğer telefonlar bağlantı geri gelir gelmez bundan haberdar olacak.';
  @override
  String get huisNuBijwerken => 'Şimdi güncelle';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Otomatik yedek';
  @override
  String get backupUitleg =>
      "Uygulama, verilerinizin bir kopyasını seçtiğiniz bir klasöre kendiliğinden koyar, örneğin Belgeler'e veya SD kartınıza. Bu, uygulamayı açtığınızda olur: haftada bir kez, bir değişiklikten sonra da en fazla günde bir kez. En yeni 2 kopya saklanır. Bir dosya açmadan önce uygulama oraya bir kopya daha koyar. Bu kopya, siz silene kadar kalır. Hesap gerekmez ve uygulama bize hiçbir şey göndermez. Klasör yalnızca bu telefonda mı? O zaman telefon kaybolur ya da bozulursa kopya da gider. Bu yüzden tercihen SD kartınızı seçin ya da dosyaları ara sıra başka bir yere de koyun.";
  @override
  String backupMap(String map) => 'Klasör: $map';
  @override
  String backupLaatste(String datum) => 'Son yedek: $datum';
  @override
  String get backupNogGeen =>
      'Henüz yedek yok.';
  @override
  String get backupNu =>
      'Şimdi yedekle';
  @override
  String get backupAndereMap =>
      'Başka klasör seç';
  @override
  String get backupGeenToegang =>
      'Uygulama artık klasöre erişemiyor. Klasörü yeniden seçin.';
  @override
  String get backupMislukt =>
      'Son yedek olmadı. Uygulama daha sonra yeniden deneyecek.';
  @override
  String get backupNietNodig =>
      "Şu anda yeni bir yedek alınmadı. Son yedek hâlâ klasörünüzde.";
  @override
  String get backupNuNiet =>
      "Şu anda yedek oluşturulmadı. Lütfen daha sonra tekrar deneyin.";
  @override
  String get backupTerugzetten =>
      'Geri yüklemek için “$verhuisOpenen” düğmesine dokunun ve o klasördeki en yeni dosyayı seçin.';
  @override
  String get backupIphone =>
      'iPhone veya iPad\'inizde, yedekleme açıksa verileriniz cihazın kendi yedeğindedir (iCloud\'da veya bilgisayarınızda).';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Bugün evde biri var"
      : "Yarın evde biri olacak";
  @override
  String nogEenWas(String van, String tot) =>
      "Bir çamaşır daha mı var? $van ile $tot arasında başlatın, o da çoğunlukla güneşle çalışır.";
  @override
  String nogTeKomen(String kwh) => "Bugün daha beklenen: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Bu da olur: başlangıç saat $tijd";
  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Daha iyi bir çeviri mi? Bize bildirin';
  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Kendi kullandığınız bir kWh, şebekeye verdiğiniz bir kWh'ten yaklaşık $bedrag daha değerlidir.";
  @override
  String get regelWaardeSchatting =>
      "Bu temkinli bir tahmindir. Aşağıdaki kaynakla kendimiz hesapladık.";
  @override
  String regelTotEnMet(String datum) =>
      "Geçerli olduğu son gün: $datum";
  @override
  String get regelAlleenOnderzoek =>
      "Resmî bir kaynak bulunamadı. Bu, kendi araştırmamızdan geliyor.";
  @override
  String get regelSalderenUitleg =>
      "Şebekeye verdiğiniz elektriği şebekeden aldığınız elektrikten düşebilirsiniz.";
  @override
  String get regelIedereenSaldeert =>
      "Burada güneş paneli olan herkes net mahsuplaşmadan yararlanıyor.";
  @override
  String get regelPiekKwartier =>
      "Şebeke ücretinizin bir kısmı, ayın en yüksek tüketimli çeyrek saatine bağlıdır. Aynı anda çalışan çok sayıda büyük cihaz bunu artırır.";
  @override
  String get regelPiekVermogen =>
      "Referans gücünüzden fazla elektriği aynı anda mı kullanıyorsunuz? O zaman bu fazla kısım kWh başına daha pahalıdır. Çoğu hane için bu şimdilik pek fark etmez.";
  @override
  String regelStekkerTot(int watts) =>
      "Prize takılan bir güneş paneli seti toplamda en fazla $watts\u00A0watt verebilir.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Yalnızca eski düzenlemesi hâlâ olanlar için: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Artık net mahsuplaşma yok";
  @override
  String get regelFeitSalderen =>
      "Net mahsuplaşma artık yok. Şebekeden aldığınız tüm elektrik için enerji vergisi ve KDV ödersiniz. Şebekeye verdiğiniz elektrik artık bundan düşülmez.";
  @override
  String get regelFeitMinimumTitel =>
      "Şebekeye verilen elektrik için asgari ödeme";
  @override
  String get regelFeitMinimum =>
      "Hem alım hem de şebekeye verme için tek bir tedarikçiniz ve normal bir konut bağlantınız mı var? O zaman şebekeye verdiğiniz elektrik için, anlaştığınız elektrik fiyatının (enerji vergisi ve KDV hariç) en az yarısını alırsınız. Bu kural 2027, 2028 ve 2029 yıllarında geçerlidir.";
  @override
  String get regelFeitKostenTitel =>
      "Şebekeye verme masrafları";
  @override
  String get regelFeitKosten =>
      "Tedarikçiniz şebekeye verdiğiniz elektrik için masraf istiyor mu? 2027'den itibaren bu masraflar faturanızda kWh başına yazılır. Tedarikçinizin bunları nasıl hesapladığı sözleşmenizde yazar.";
  @override
  String get regelFeitBatterijTitel =>
      "Ev bataryasında iki kez enerji vergisi";
  @override
  String get regelFeitBatterij =>
      "Ev bataryanız var mı? 2027'den itibaren tedarikçiniz, depolayıp şebekeye geri verdiğiniz elektrik için iki kez enerji vergisi ödemenizi önleyebilir. Bunu yapmak zorunda değildir. Tedarikçinize sorun.";
  @override
  String get regelFeitTijdTitel =>
      "Saate göre fiyatlı tarife";
  @override
  String get regelFeitTijd =>
      "Büyük tedarikçiler, akıllı sayacınız varsa fiyatı günün saatine göre değişen bir tarife sunmak zorundadır. Tedarikçinizden isteyin.";
  @override
  String get regelFeitOverschotTitel =>
      "Fazla enerji her ay mahsup edilir";
  @override
  String get regelFeitOverschot =>
      "Basitleştirilmiş mahsuplaşmada şebekeye verdiğiniz elektrik her ay mahsup edilir ve o ay şebekeden aldığınız elektrikten asla daha değerli olmaz. Artan kısım kaybolur.";
  @override
  String get regelFeitNegatiefTitel =>
      "Negatif fiyatlarda ödeme yok";
  @override
  String get regelFeitNegatief =>
      "Daha yeni güneş panelleri, borsa fiyatı sıfırın altında olduğu sürece şebekeye verilen elektrik için ödeme almayabilir. O saatlerde kendi güneş elektriğinizi kullanın, örneğin çamaşır makinesi için.";
  @override
  String get regelFeitExportgrensTitel =>
      "Şebekeye en fazla %60";
  @override
  String get regelFeitExportgrens =>
      "Akıllı sayaç takılana kadar, 2027'den önce çalışmaya başlayan alım garantili güneş panellerinin şebekeye verdiği güç kurulu gücün %60'ıyla sınırlanabilir. Fazlası boşa gider: güneşli öğlenlerde onu kendiniz kullanın, örneğin araba, termosifon veya ev bataryası için.";
  @override
  String get regelFeitExportHelftTitel =>
      "2027'den itibaren paneller: şebekeye en fazla %50";
  @override
  String get regelFeitExportHelft =>
      "2027'de veya daha sonra çalışmaya başlayan güneş panellerinin şebekeye verdiği güç, kontrol kutulu akıllı sayaç takılana kadar kurulu gücün %50'siyle sınırlanabilir. 20\u00A0kWp ve üzerinde sınır sonra da kalabilir. 2\u00A0kWp'ye kadar bu sınır geçerli değildir. Kalanını güneşli öğlenlerde kendiniz kullanın.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Saate göre şebeke ücreti";
  @override
  String get regelFeitNettariefTijd =>
      "Dağıtım şirketinin kontrol edebildiği bir ısı pompası, şarj istasyonu veya ev bataryası (§ 14a) ve akıllı sayaçla, günün saatine göre değişen bir şebeke ücreti seçebilirsiniz. Saatleri dağıtım şirketiniz her yıl belirler.";
  @override
  String get regelFeitExportVastTitel =>
      "Dokuz yıl boyunca şebekeye verilen elektrik için biraz daha fazla";
  @override
  String get regelFeitExportVast =>
      "2027 sonundan önce yeni panellerin bağlantısı için başvuran PG&E ve SCE müşterileri, dokuz yıl boyunca şebekeye verdikleri elektrik için biraz daha yüksek kredi alır.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Elektrik şirketinizle sorun mu var?";
  @override
  String regelFeitHulp(String naam) =>
      "Önce şirkete şikâyette bulunun. Çözüm yok mu? $naam size ücretsiz yardım eder.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Ev bataryası desteği azalıyor";
  @override
  String get regelFeitAccusubsidie =>
      "Ev bataryası için devlet desteği adım adım azalıyor. Sipariş günü değil, bataryanın takıldığı gün geçerlidir.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Şebekeye verdiğiniz elektriğe vergi yok";
  @override
  String get regelFeitBelastingvrij =>
      "Evden şebekeye verdiğiniz elektrik için aldığınız paraya, yıllık bir sınıra kadar gelir vergisi ödemezsiniz.";
  @override
  String get regelFeitKortingWegTitel =>
      "Şebekeye verilen elektrik için vergi indirimi bitti";
  @override
  String get regelFeitKortingWeg =>
      "2026'dan beri şebekeye verdiğiniz elektrik için artık vergi indirimi yok. Bu yüzden kendi güneş elektriğinizi kullanmak eskisinden daha değerli.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Sabit fiyat 10 yıl sonra biter";
  @override
  String get regelFeitTienJaarPrijs =>
      "Güneş elektriğiniz için 10 yıl sabit fiyat alırsınız. Sonra yeni bir alıcı seçin ya da evde daha çok kullanın. Yeni sözleşme olmadan bir şey almazsınız.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Eski sistem 10 yıl sürer";
  @override
  String get regelFeitTienJaarOud =>
      "Şebekeye verdiğiniz elektriğin tüketiminizden düşüldüğü eski sistemde misiniz? Panelleriniz çalışmaya başladıktan 10 yıl sonra biter. O tarihi bulun. Sonrasında güneş elektriğini evde kullanmak daha akıllıca.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Evdeki güneş panelleri için destek";
  @override
  String get regelFeitSubsidiePanelen =>
      "Evinize güneş paneli için devlet desteği alabilirsiniz. Resmî site PM Surya Ghar üzerinden başvurun.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Şimdi panel ve bataryada KDV yok";
  @override
  String get regelFeitGeenBtw =>
      "Güneş paneli ya da ev bataryası mı taktırıyorsunuz? Şimdi KDV ödemezsiniz. Sonra %5 olacak. Montajsız alırsanız KDV ödersiniz.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Yoğun saatlerde verilen elektriğe ek para";
  @override
  String get regelFeitPiekVergoeding =>
      "Dağıtım şirketleri, evlerin yoğun saatlerde verdiği elektrik için ödeme yapmak zorunda. Hangi saatler olduğunu ve ne alacağınızı elektrik şirketinize sorun.";
  @override
  String get regelFeitUurprijsTitel =>
      "Saatlik fiyatları seçmek";
  @override
  String get regelFeitUurprijs =>
      "Verdiğiniz elektrik için hâlâ aylık fiyat mı alıyorsunuz? Elektrik şirketinizden saatlik fiyat isteyebilirsiniz. O zaman kalan alacağınızın daha büyük kısmı ödenebilir. Aylık fiyata geri dönemezsiniz.";
  @override
  String get regelFeitAftrekTitel =>
      "2026 panelleri için vergi indirimi";
  @override
  String get regelFeitAftrek =>
      "2026'da evinize güneş paneli taktırıp ödediniz mi? Bir kısmını gelir vergisinden düşebilirsiniz. 2026 beyannamenize yazın ve faturaları saklayın.";
  @override
  String get regelFeitDelenTitel =>
      "Güneş elektriğini paylaşmak";
  @override
  String get regelFeitDelen =>
      "Kullanmadığınız güneş elektriğini şebeke üzerinden başka adreslerle, örneğin aile ya da komşularla paylaşabilirsiniz. Önce kaydettirmeniz gerekir. Kurallar kaynakta yazıyor.";
  @override
  String get regelFeitVerlooptTitel =>
      "Alacağınızın süresi doluyor";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Şebekeye verdiğiniz elektrikten kalan alacak $maanden ay geçerlidir. Sonra faturanızdan düşülmez. Zamanında kullanın.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Alacağınızı başka bir evde kullanın";
  @override
  String get regelFeitAnderHuis =>
      "Şebekeye verdiğiniz elektrikten alacağınız mı kaldı? Aynı dağıtım şirketi ya da elektrik şirketindeyse, adınıza kayıtlı başka bir evde de kullanabilirsiniz. Şirketinize sorun.";
  @override
  String get regelFeitPerMaandTitel =>
      "Ay ay mahsup edilir";
  @override
  String get regelFeitPerMaand =>
      "Verdiğiniz elektrik yalnızca aynı ay şebekeden aldığınız elektrikle mahsup edilir. Bu yüzden güneşli aylarda evde olabildiğince çok kullanın.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Güneş panellerinizi kaydettirin";
  @override
  String get regelFeitAanmelden =>
      "Şebekeye bağlı güneş panelleri Eskom'a ya da belediyenize kaydettirilmelidir. Elektriği doğrudan Eskom'dan mı alıyorsunuz? O zaman 50 kVA'ya kadar kayıt şimdilik ücretsiz.";
  @override
  String get regelFeitContractTitel =>
      "Elektriğiniz için para mı istiyorsunuz? Sözleşme yapın";
  @override
  String get regelFeitContract =>
      "Verdiğiniz elektrik için ancak bir alıcıyla sözleşmeniz varsa para alırsınız. Sözleşme yoksa elektriğiniz şebekeye bedava gider.";
  @override
  String get regelFeitHelftTitel =>
      "Yarısına kadar satabilirsiniz";
  @override
  String get regelFeitHelft =>
      "Normalde çatınızdaki elektriğin yarısına kadarını şebekeye satabilirsiniz. Hane olarak bunun için şirket kurmanız gerekmez.";
  @override
  String get regelFeitKortingOverTitel =>
      "Önceki yıllardan vergi indirimi kaldı mı?";
  @override
  String get regelFeitKortingOver =>
      "2025'ten sonra takılan güneş panelleri için artık federal vergi indirimi yok. Önceki indirimden kullanmadığınız kısım mı var? Onu bir sonraki beyannamenize aktarabilirsiniz.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Eski sistem belli bir günde bitiyor";
  @override
  String get regelFeitOudeDatum =>
      "Şebekeye verdiğiniz elektriğin tüketiminizden düşüldüğü eski sistemde misiniz? Bu sistem herkes için burada görünen tarihte biter. Sonrasında güneş elektriğini evde kullanmak daha akıllıca.";
  @override
  String get regelFeitMeldNaTitel =>
      "Yeni güneş paneli mi var? Kaydettirin";
  @override
  String regelFeitMeldNa(String naam) =>
      "Yeni güneş panellerini kaydettirin: $naam. Bunu başlangıçtan sonraki dört hafta içinde yaparsanız zamanında olur.";
  @override
  String get regelNetbeheerderDno =>
      "bölgenizdeki dağıtım şirketine (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Önce kayıt, sonra çalıştırma";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Güneş panellerini elektrik üretmeye başlamadan önce kaydettirin: $naam. Bunu çoğu zaman montaj firması yapar. Sorun.";
  @override
  String get regelFeitNulBtwTitel =>
      "Evdeki güneş panellerinde KDV yok";
  @override
  String get regelFeitNulBtw =>
      "Evinize güneş paneli mi taktırıyorsunuz? Paneller ve montaj için KDV ödemezsiniz.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Küçük sistem mi? Gelir vergisi yok";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Kendi evinizdeki güneş panellerinin elektriğini mi satıyorsunuz? Küçük bir sistemde bunun için gelir vergisi ödemezsiniz. Hangi büyüklüğe kadar geçerli olduğu kaynakta yazar.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Ödeme 20 yıl sürer";
  @override
  String get regelFeitTwintigJaar =>
      "Şebekeye verdiğiniz elektrik için yasal ödeme 20 yıl sürer. Sizinkinin ne zaman bittiğine bakın. Böylece zamanında yeni bir seçim yapabilirsiniz.";
  @override
  String get regelFeitUurMarktTitel =>
      "Ödeme o anki fiyatı izler";
  @override
  String get regelFeitUurMarkt =>
      "Dağıtım şirketinizle başka bir anlaşmanız yok mu? O zaman şebekeye verdiğiniz elektriğin ödemesi o anki piyasa fiyatını izler. Güneşli saatlerde düşük olabilir. Küçük sistemler için en az ödeme sürer.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Acil durumda paneller uzaktan kısılır";
  @override
  String get regelFeitOpAfstand =>
      "Yeni güneş panelleri uzaktan kısılabilmeli ya da kapatılabilmelidir. Bu yalnızca şebekedeki acil durumlarda, son çare olarak yapılır. Bazen yalnızca belli bir büyüklükten sonra geçerlidir.";
  @override
  String get regelFeitStopcontactTitel =>
      "Elektrik kesilince güneş elektriği";
  @override
  String get regelFeitStopcontact =>
      "Elektrik mi kesildi? Birçok güneş sisteminde kendi prizi olan bir acil durum modu vardır. Bu prizin nerede olduğunu ve modun nasıl açıldığını şimdiden öğrenin.";
  @override
  String get regelFeitSteunTitel =>
      "Evde güneş paneli için destek";
  @override
  String regelFeitSteun(String naam) =>
      "Evinize güneş paneli için destek var: $naam. Alıp alamayacağınıza kaynaktan bakın. Bunu sipariş vermeden önce yapın.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Basit görünüm';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Yalnızca şimdi ne yapmanız gerektiğini büyük yazıyla gösterir.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Daha fazla kontrast';
  @override
  String get meerContrastUitleg =>
      'Telefonunuz istemese bile daha koyu yazı ve daha belirgin kenarlar.';
  @override
  String get planAlleTijden =>
      'Tüm saatler ve işaretleme';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Başlama saati, başlat düğmesi ve nedeni', other: '$n cihaz · başlama saatleri, düğmeler ve nedeni');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${d.day} ${maandNaam(d.month)} ${weekdagLang(d.weekday)}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'Uygulama elektriği nasıl ödediğinizi henüz bilmiyor. Bu yüzden henüz bir saat vermiyor. Faturanıza bakın: kWh başına iki farklı fiyat yazıyorsa daha ucuz saatleriniz var.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Doğru mu? Akünün üzerinde çoğu zaman Ah yazar. $ah\u00A0Ah, $volt\u00A0V ile $kwh\u00A0kWh eder.';
  @override
  String get hintNachtGb =>
      'Cornwall itfaiyesi, çamaşır makinesini veya kurutma makinesini gece çalıştırmamayı öneriyor. Gece olmasın mı?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Araç: $from ile $to arasında faz başına $amps\u00A0A ile şarj edin. Yavaş şarj, ayın en yüksek tepe değerini düşük tutar.';
  @override
  String get ampMinVraag =>
      "Arabanızın en düşük şarj akımı nedir?";
  @override
  String get autoTraagVerlies =>
      'Yavaş şarj, aracın kendi şarj cihazında biraz daha fazla elektrik kaybeder.';
  @override
  String get frTempoNoot =>
      'Tempo: uygulama günün rengini henüz bilmiyor. Her günü mavi gün olarak sayar. Kırmızı günlerde pahalı saatler çok daha pahalıdır.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Önce bir yanıt seçin.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Paneller: $dak, panel başına $wp'
      '${hoek == null ? '' : ', eğim $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Program saatleri değişti.'
      '${clockChanged ? ' Saatler bir saat ileri ya da geri alındı.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Bulunan yerler: $n';
  @override
  String plaatsGekozen(String naam) => 'Seçildi: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Aynı yer içinde mi taşındınız?';
  @override
  String get helpGetallenFout =>
      'Uygulama şu an sayıları okuyamıyor. Tekrar deneyin. Olmuyor mu? Bize normal bir mesaj gönderin.';
  @override
  String get checkGetallenFout => 'Uygulama şu an sayıları okuyamıyor. Tekrar deneyin.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Saatler $plaats saatiyle.";
  @override
  String get plaatsUitlegZonder =>
      "Bulunduğunuz yerin elektrik fiyatları ve ucuz saatleri için, bir de hava durumu için. Adres yok, GPS yok: yakındaki bir yer yeterli.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Güneşli günler: her gün $van ile $tot arası. Bu değişirse haber veririz.';
  @override
  String get nieuweTelefoonBackup =>
      'Otomatik yedek bu telefonda kapalı.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen gün her şey açık. Sonra bugünün en güneşli anı ücretsiz kalır; geri kalanı için isterseniz tek seferlik ödeme yaparsınız.";
  @override
  String get welkomAuto =>
      "Bu, elektrikli aracınız için de geçerlidir.";
  @override
  String get boilerKlokSeizoenDal =>
      "Termosifon: bu haftalarda güneş çok az. Ucuz saatlerinizde ısınmasına izin verin.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Termosifon: bu haftalarda güneş çok az. Saat, faturanızı değiştirmez.";
  @override
  String get boilerVoetDal =>
      "Kışın sıcak su yetmiyor mu? Ucuz saatlerinize ikinci bir zaman aralığı ekleyin. Termosifonu 60\u00A0°C'nin altına ayarlamayın.";
  @override
  String get boilerVoetEenPrijs =>
      "Kışın sıcak su yetmiyor mu? İkinci bir zaman aralığı ekleyin. Termosifonu 60\u00A0°C'nin altına ayarlamayın.";
  @override
  String get anderBalkonVraag =>
      "Balkon da başka mı?";
  @override
  String get anderBalkonJa =>
      "Evet, başka yer";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Yeni yeriniz: $name. Balkon setiniz artık farklı mı duruyor? O zaman uygulama gölgeyi, invertörünüzün gücünü ve geçen yılın üretimini siler. Uygulamanın balkon setiniz hakkında öğrendikleri de silinir. Kaydınız ve tasarrufunuz kalır."
      : "Yeni yeriniz: $name. Başka bir çatı ya da başka paneller mi? O zaman uygulama gölgeyi, invertörünüzün gücünü ve geçen yılın üretimini siler. Uygulamanın panelleriniz hakkında öğrendikleri de silinir. Kaydınız ve tasarrufunuz kalır.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => '$watts\u00A0W altında';
  @override
  String get onleesbaarBackupTekst => 'Yedeğiniz var mı? O zaman geri yükleyin.';
  @override
  String get onleesbaarBackupKnop => 'Yedeği geri yükle';
  @override
  String allesWissenBackupMap(String map) =>
      '“$map” klasöründeki yedekleriniz orada kalır. Onları kendiniz silebilirsiniz.';
  @override
  String get toegankelijkheid => 'Erişilebilirlik';
  @override
  String huisVerhuisdDoor(String naam) =>
      '“$naam” telefonu yeni bir kod oluşturdu. Yeni kodu isteyin ve aşağıya girin.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Ev halkınızdan biri yeni bir kod oluşturdu. Yeni kodu isteyin ve girin.'
      : '“$naam” telefonu yeni bir kod oluşturdu. Yeni kodu isteyin ve girin.';
  @override
  String get huisNieuweCodeTitel => 'Yeni bağlantı kodu';
  @override
  String get huisCodeInvullen => 'Kodu gir';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Bir daha gösterme';
  @override
  String get tegelLabel => 'Ne zaman açmalı?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Makinenin başında';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam saat $aan civarında başlar, $klaar civarında biter";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Yılın bu zamanı için bu iyi bir gün.';
  @override
  String get maandZonMinder =>
      'Yılın bu zamanına göre güneş normalden azdı. Bunun nedeni siz değil, havaydı.';
  @override
  String get maandZonMeer =>
      'Yılın bu zamanına göre güneş normalden fazlaydı.';
  @override
  String get maandZonGewoon =>
      'Yılın bu zamanına göre güneş aşağı yukarı normaldi.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Saat pek fark etmez: $van ile $tot arasında başlatın";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat – saat pek fark etmez: $van ile $tot arasında başlatın";
  @override
  String get heelGoedMoment => "Çok iyi bir an";
  @override
  String get goedMoment => "İyi bir an";
  @override
  String get prijsVastZonSchatting =>
      "Yarının fiyatları belli. Ne kadar güneş olacağı ise hâlâ bir tahmin.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Son yedek: ${datumEind(datum)} Kontrol edildi: dosya okunabiliyor.';
  @override
  String get backupNietLeesbaar =>
      'Yeni yedek doğru şekilde geri okunamadı. Önceki yedekleriniz duruyor. Uygulama daha sonra yeniden deneyecek.';
  @override
  String verhuisInhoud(int beurten) =>
      'Bu dosyanın kaydındaki çalıştırma sayısı: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Uygulamanın kontrol ettiği her şey';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Henüz hava tahmini alınmadı.'
      : 'Hava tahmininin son alınışı: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'Uygulama şunu varsayıyor:';
  @override
  String aannameChipHoek(int hoek) =>
      'eğim $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      'panel başına $watt';
  @override
  String get aannameChipsKlopt =>
      'Doğru';
  @override
  String get aannameChipsHint =>
      'Ayarlar\'da değiştirmek için dokunun.';
  @override
  String get snelVragen =>
      'Şimdi mi, sonra mı?';
  @override
  String get snelVragenUitleg =>
      'Başka bir zamanda başlatırsanız ne kadar güneş alırsınız.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Planlanan başlangıç: $tijd. O zaman elektriğin ${approxPercent(pct)} kadarı kendi güneşinizden gelir.';
  @override
  String snelNu(int pct) =>
      'Şimdi mi başlatıyorsunuz? O zaman ${approxPercent(pct)} olur.';
  @override
  String snelUiterlijk(String tijd) =>
      'Daha mı geç? En geç başlangıç: $tijd. Bu neredeyse aynı derecede iyi.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      '$duur içinde mi olmalı? En iyi başlangıç: $tijd. Böylece ${approxPercent(pct)} kendi güneşinizden gelir.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Yeni tahmin: başlangıç artık saat $nu (önce $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Güneş tutulması $venster: burada ay güneşin en fazla yaklaşık ${percent(procent)} kadarını örter. Panelleriniz o sırada daha az elektrik üretir.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Bugün özel saatler';
  @override
  String get specialTitel =>
      'Özel saatler, sadece bugün';
  @override
  String get specialUitleg =>
      'Tedarikçiniz ya da dağıtım şirketiniz bugün için bir mesaj mı gönderdi? Saatleri buraya yazın. Uygulama bugün bunlara göre planlar. Yarın silinir.';
  @override
  String get specialLieverNiet =>
      'O saatlerde elektrik kullanmamak daha iyi';
  @override
  String get specialJuist =>
      'Tam o saatlerde elektrik kullanmak (ücretsiz ya da çok ucuz)';
  @override
  String get specialVan =>
      'Saat kaçtan itibaren?';
  @override
  String get specialTot =>
      'Saat kaça kadar?';
  @override
  String get specialFout =>
      'Bitiş saati başlangıç saatinden sonra olmalı.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Bugün $from ile $to arasında elektrik kullanmamayı istediniz. Uygulama o saatlere bir şey planlamaz.'
      : 'Bugün $from ile $to arasında elektriğin ücretsiz ya da çok ucuz olduğunu belirttiniz. Uygulama mümkünse bu saatleri seçer.';
  @override
  String get prijsVanafKnop =>
      'Bir tarihten itibaren yeni fiyat';
  @override
  String get prijsVanafUitleg =>
      'Örneğin 1 Ocak\'tan itibaren yeni bir sözleşme. Bu gün geçmişte de olabilir. O güne kadar uygulama şimdiki fiyatınızla, sonra yenisiyle hesaplar. Önceki yıllarda tasarruf ettiğiniz, eski fiyatla sayılmaya devam eder. Ama aynı yıl o günden önce tasarruf ettiğiniz, artık yeni fiyatla sayılır.';
  @override
  String get prijsVanafDag =>
      'Başlangıç';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      '$datum itibarıyla: $bedragen';
  @override
  String margeRand(int min) =>
      'Program hâlâ sığıyorsa uygulama ucuz saatlerin başından ve sonundan $min dakika uzak durur. Sayacınızın saati biraz farklı olabilir. Bu $min dakika uygulamanın kendi seçimidir.';
  @override
  String margeRandPastNiet(int min) =>
      'Ucuz saatlerin başından ya da sonundan $min dakika uzak durunca bu program sığmıyor. Bu yüzden sınıra yakın. Bu saate tam olarak uyun.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Güneşin önünde bir ağaç ya da ev mi var? Panellerinizin saat kaça kadar veya saat kaçtan itibaren gölgede kaldığını seçin. O saatlerde uygulama yalnızca gökyüzünün ışığını sayar, güneşin kendisini saymaz. Uygulama bunu seçtiğiniz günü hatırlar. Diğer aylarda güneş başka bir yerde durur; o zaman uygulama saati kendisi yeniden hesaplar. Yapraklarını döken bir ağaç bu kurala uymaz.";
  @override
  String get terugleverGrens =>
      "İnvertörünüz şebekeye en fazla şunu verebilir";
  @override
  String get terugleverGrensUitleg =>
      "Boş = sınır yok. Bunu dağıtım şirketiniz veya kurulumcunuz bilir. Uygulama bunu yalnızca bataryanızın şarj saati için kullanır.";
  @override
  String accuLaadPas(String tijd) =>
      "Bataryanızı bugün ancak saat $tijd civarında şarj etmeye başlatın. Böylece şebekeye verebileceğinizden fazla güneş elektriğiniz olduğunda hâlâ yeri olur. Her batarya uygulaması bir başlangıç saati ayarlayamaz.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Bataryanızı yarın ancak saat $tijd civarında şarj etmeye başlatın. Böylece şebekeye verebileceğinizden fazla güneş elektriğiniz olduğunda hâlâ yeri olur. Her batarya uygulaması bir başlangıç saati ayarlayamaz.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Güneş beklendiği gibi gelirse, böylece aksi halde $watt\u00A0W şebekeye verme sınırınızın üstünde kaybolacak yaklaşık $kwh\u00A0kWh güneşi korursunuz.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment henüz kamerayı kullanamıyor. Telefonunuzun ayarlarından kameraya izin verin. Ya da kodu yapıştırın veya yazın.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "Almanya ve Lüksemburg'da kWh başına şebeke ücreti de ödersiniz (Netzentgelt). Faturanızda yazar. Bunu “$allInBelasting” alanına ekleyin.";
  @override
  String get allInEnerginet =>
      "Uygulama, Energinet'in şebeke tarifesini ve sistem tarifesini eklemez. Bunlar faturanızda ayrı yazar. Bunları “$allInBelasting” alanına ekleyin.";
  @override
  String get contractNorgespris =>
      "Norgespris kullanıyor musunuz? O zaman “$contractEen” seçeneğini seçin. Norgespris ile elektrik fiyatı her saat aynıdır.";
  @override
  String get tariefPrijzenGelijk =>
      "Fiyatlarınız aynı. O zaman saat faturanız için fark etmez. “$contractEen” seçeneğini seçmeniz daha iyi olur.";
  @override
  String get blokGelijk =>
      'Başlangıç ve bitiş aynı. Lütfen başka bir bitiş saati seçin.';
  @override
  String get alNetUrenAlEr =>
      "Bu saatler zaten listede.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Tam çeyrek saatlere yuvarlandı: $uren.";
  @override
  String get blokHalf =>
      'Lütfen hem başlangıç hem bitiş saati seçin. Yoksa bu blok sayılmaz.';
  @override
  String get prijsAndereOok =>
      'Diğer fiyatı da girin.';
  @override
  String contractLiepKop(String datum) =>
      "Sözleşmeniz $datum tarihine kadardı. Ucuz saatleriniz ve fiyatınız hâlâ doğru mu?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Uygulamanın şu an bildiği saatlik fiyatlarla, bu sabit fiyattan kWh başına yaklaşık $verschil daha az öderdiniz. Bir iki gün, bütün bir yıl hakkında pek az şey söyler.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Uygulamanın şu an bildiği saatlik fiyatlarla bu sabit fiyat, kWh başına yaklaşık $verschil daha düşük olurdu. Bir iki gün, bütün bir yıl hakkında pek az şey söyler.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Sonra mı ayarlayacaksınız? Doğru ayarı o zaman uygulamada görürsünüz.';
  @override
  String get gisterenAlGezet => 'Zamanlayıcıyı dün akşam kurdunuz mu? Öyle bırakın.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Sonra mı ayarlayacaksınız? Saat $tijd civarında bitiren ayarı seçin.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: yarın saat $tijd civarında başlasın.';
  @override
  String get prijsVanafKosten =>
      'Şebekeye verilen elektrik masrafı da değişiyor mu? O gün bunu kendiniz değiştirin.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Saat faturanızı pek değiştirmez';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Isı pompanız güneşi kendisi kullanıyor. Cihazlarınıza çok az kalıyor.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "yok";
  @override
  String stroomkaartGoedkoop(String tijden) => "Ucuz: $tijden";
  @override
  String get stroomkaartTikHint => "Daha fazlası için bir saate dokunun.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Ücretsiz kalır: bugünün ucuz saatleri ve fiyatlar belli olunca yarının ucuz saatleri.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag bir cihaz çalıştırması güneşinizden ${approxKwh(kwhDag)} alabilir; ${isToday ? 'bugün' : 'yarın'} ise ${approxKwh(kwhNu)}. Uygulama ancak sonraki bir gün en az $grens\u00A0kWh fazla verirse “bekleyin” der.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag bir cihaz çalıştırması güneşinizden ${approxKwh(kwhDag)} alabilir; ${isToday ? 'bugün' : 'yarın'} ise ${approxKwh(kwhNu)}. ${isToday ? 'Bugün' : 'Yarın'} cihazlarınız için iyi bir güneşli an yok; o gün muhtemelen var.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Aynı paneller mi? O zaman uygulama gölgeyi ve panelleriniz hakkında öğrendiklerini siler. Panelleriniz${batterij ? ' ve bataryanız' : ''} kalır.";
  @override
  String get verhuisKoppelVraag =>
      "Bağlı cihazlarınız sizinle geliyor mu?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Bağlı: $namen.\n\nYanınızda götürüyorsanız bağlantıları koruyun. Geride mi kalıyorlar? O zaman uygulama onları okumayı bırakır, anahtarlarını ve şifrelerini bu telefondan siler. Yalnızca bir kısmı mı geliyor? Şimdilik koruyun, kalanların bağlantısını “$plek” bölümünde kesin.";
  @override
  String get verhuisKoppelHoud => "Bağlantıları koru";
  @override
  String get verhuisKoppelWeg => "Bağlantıları sil";
  @override
  String verhuisOokGewist(String namen) => 'Ayrıca silinir: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      '“$ja” derseniz ayrıca silinir: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "$van ile $tot\u00A0$eenheid arasında bir sayı girin.";
  @override
  String get verhuisPrijzenWeg =>
      "Kendi elektrik fiyatlarınız ve sözleşmenizle ilgili yanıtlarınız da silinir.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Bu zamanlayıcı programın süresinden daha ileri gitmiyor. Uygulama o zaman cihazı kendiniz açmanız için bir saat verir.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Uygulamayı yeniden mi ayarladınız? O zaman “$bestand” dosyasını seçin. Önceki verileriniz onda.";
  @override
  String get backupTelefoonKwijt =>
      "Klasör bu telefonda mı? O zaman telefon kaybolursa veya bozulursa kopya da gider. Bu yüzden dosyayı ara sıra başka bir yere de koyun.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Uygulama önce şu anki verilerinizin bir kopyasını yedek klasörünüze koyar. Bu kopyanın adında “voor-overzetten” geçer.";
  @override
  String get verhuisKopieMislukt =>
      "Kopya alınamadı. Hiçbir şey değişmedi. Verileri yine de taşımak istiyor musunuz? O zaman önce otomatik yedeği kapatın.";
  @override
  String get backupVoorOverzetten =>
      "Bir dosyayı taşımadan önceki hâline dönmek mi istiyorsunuz? O zaman adında “voor-overzetten” geçen dosyayı seçin.";
  @override
  String get backupGemaakt => "Yedek alındı.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Dijital sayacınız var ve setiniz $watts\u00A0watt'tan az mı veriyor? O zaman bildirmeniz gerekmez. Diğer tüm durumlarda dağıtım şirketinize bildirin.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Burada resmî bir sınır bulamadık. Uygulama en fazla $watts\u00A0watt'lık setlerle hesaplar.";
  @override
  String get regelStekkerMelden =>
      "Setinizi dağıtım şirketinize bildirin.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "$watts\u00A0watt'ın altında ve dijital sayaçla setinizi bildirmeniz gerekmez. $watts\u00A0watt ve üzerinde ya da eski bir sayaçla dağıtım şirketinize bildirin.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Ucuz saatlerin gerçekten daha ucuz olup olmadığına da bakın. Birçok tedarikçide fiyat aynıdır.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Referans gücünüzün üstündeki şebeke ücreti";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Taşındınız. Dağıtım şirketiniz artık farklı olabilir.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Önemli olan aracınızın nasıl şarj olduğu, evinizin bağlantısı değil. Bilmiyor musunuz? 1 faz seçin.";
  @override
  String get ampUitleg =>
      "Bunu uygulamada veya şarj istasyonunuzun etiketinde bulabilirsiniz. Aracınız daha düşük akımla şarj oluyorsa, aracın kaldırabileceğini seçin.";
  @override
  String autoGemeten(String kw) =>
      "Şarj istasyonunuzun ölçtüğü: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Bunu kullanın";
  @override
  String get autoZelfUitleg =>
      "Uygulama bu durumda aracınız için şarj saati vermez.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "O zaman şarj akımını $amps\u00A0A olarak ayarlayın.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "Uygulama şimdilik 1 faz ve $amps\u00A0A şarj akımıyla hesaplıyor. 3 fazınız veya farklı bir akımınız mı var? O zaman bunu şuradan değiştirin: $where."
      : "Uygulama şimdilik 1 faz ve $amps\u00A0A şarj akımıyla hesaplıyor. Farklı bir akımla mı şarj ediyorsunuz? Bunu şuradan değiştirin: $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Buzdolabı: yıllık kWh (enerji etiketinde)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Doğru mu? Akünün üzerinde çoğu zaman Ah yazar. $ah\u00A0Ah; 12\u00A0V ile ${withKwh(kwh12)}, 24\u00A0V ile ${withKwh(kwh24)}, 48\u00A0V ile ${withKwh(kwh48)} eder.";
  @override
  String get ogOnderweg =>
      "Yolda mısınız? O zaman $instellingen → $grpPlaatsPanelen → $grpPlaats bölümünde şu an nerede olduğunuzu seçin. Panellerinizin yönünün hâlâ doğru olup olmadığına da bakın.";
  @override
  String ogPerDag(String kwh) =>
      "günde ${withKwh(kwh)}";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Büyük cihazlar olmadan günlük sabit tüketim: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Akünüz kullanılabilir kısmın ${percent(pct)} oranının altına düşerse uygulama o gün akünün zor yeteceğini söyler. Bu, hava tahmini tutmazsa diye yedeğinizdir.";
  @override
  String get aannameOgStart =>
      "Uygulama akünüzün ne kadar dolu olduğunu bilmiyor mu? O zaman kullanılabilir kısım yarı doluymuş gibi hesaplar.";
  @override
  String aannameOgWeg(String kwh) =>
      "Uzakta mısınız? O zaman uygulama günde ${withKwh(kwh)} hesaplar. Hiçbir şey girmezseniz bu, sabit tüketiminizin dörtte biridir.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Ucuz saatlerdeki fiyat, pahalı saatlerdeki fiyattan yüksek. Bu doğru mu?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Bir ipucu, “$doeIk” düğmesine dokunduğunuz anda sayılır.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Güneş paneliniz yok ve uygulama saatlik fiyatlarınızı gösteremiyor. Böyle olduğu sürece uygulamadaki her şey ücretsiz kalır.";
  @override
  String get gratisVoorJouProefAl =>
      "Güneş paneliniz yok ve gün boyu aynı fiyatı ödüyorsunuz. O zaman kilidi açılacak bir şey yok: uygulamadaki her şey ücretsiz kalır. Panel, ucuz saatler veya saatlik fiyatlar eklenirse yeni bir ücretsiz deneme başlamaz. Önceki denemeniz geçerli olmaya devam eder.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Bu dosya çok büyük. Bir SunMoment dosyası çok daha küçüktür. Eski telefonunuzda oluşturulan dosyayı seçin.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Yerler: GeoNames (CC BY 4.0). Cihazların güç tüketimi seyri: REFIT, University of Strathclyde (CC BY 4.0). Yer başına güneş yılı: PVGIS, © Avrupa Birliği. Uygulama bu verileri işledi.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Boş = sınır yok. Dağıtım şirketiniz veya kurulumcunuz bilir. O zaman uygulama çok elektrik çeken cihazları tercihen panellerinizin bu sınırdan fazlasını verdiği saatlere koyar.";
  @override
  String get eigenGrens =>
      "Bağlantınızın en yüksek gücü";
  @override
  String get eigenGrensUitleg =>
      "Boş = sınır yok. Örneğin ana sigortanız veya sözleşmenizdeki güç. Uygulama, planınız toplamda sınırı aştığında uyarır. O zaman yalnızca araba başka bir saat veya daha düşük şarj akımı alır; geri kalan yerinde kalır. kW olarak: 3 × 25\u00A0A yaklaşık 17 kW, 1 × 40\u00A0A yaklaşık 9 kW eder.";
  @override
  String get eigenGrensIt =>
      "İtalya'da çoğu evde 3\u00A0kW vardır; sayaç en az %10 fazlasına izin verir, yani yaklaşık 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Art arda, aynı anda değil: bu, $kw sınırınızın altında kalmanıza yardım eder.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Saat $tijd civarında planınız toplamda yaklaşık $kw çeker. Bu, $grens sınırınızdan fazla. Bir cihazı daha sonra başlatın.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Aynı anda: $lijst. Uygulama, evin geri kalanının tüketimi için bir tahmin ekler.";
  @override
  String get eigenGrensDeAuto => "araba";
  @override
  String get eigenGrensDeBoiler => "termosifon";
  @override
  String eigenGrensAuto(String pad) =>
      "Araba o sırada şarj mı oluyor? Daha düşük bir şarj akımı seçin ($pad) veya daha sonra şarj edin.";
  @override
  String get klaarVoor =>
      "Şu saatten önce bitsin";
  @override
  String get klaarVoorUitleg =>
      "Zamanında bitmesi mi gerekiyor? O zaman uygulama ondan önce biten en iyi anı seçer.";
  @override
  String get klaarVoorGeen =>
      "Sabit saat yok";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam, saat $tijd olmadan bitecek: en iyi ana göre yaklaşık $kwh daha az kendi güneşiniz.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam, saat $tijd olmadan bitecek: bugün güneş buna yetmiyor.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Yarın güneş bataryanızı doldurmayacak. Bu gece ucuz saatlerde ($van–$tot) şarj etmek ister misiniz? O zaman yaklaşık $lo–$hi\u00A0kWh yeter. Yalnızca tahmin: uygulama bataryanıza bağlı değil, gerçek seviyeyi bilmez ve hiçbir şeyi kontrol etmez.";
  @override
  String get accuNetDynamisch =>
      "Fiyatlar her saat değiştiğinde uygulama bu gece bataryayı şebekeden şarj etme konusunda öneri vermez: sabit ucuz saatlere ihtiyaç duyar.";
  @override
  String get accuNetNiet =>
      "Yarın güneş bataryanızı dolduruyor. Bu gece şebekeden şarj etmek o zaman gerekmez. Yalnızca tahmin: uygulama bataryanıza bağlı değil, gerçek seviyeyi bilmez ve hiçbir şeyi kontrol etmez.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Yarın güneş bataryanızı doldurmayacak. Bu gece ucuz saatlerde ($van–$tot) şarj etmek ister misiniz? O zaman yaklaşık $lo–$hi\u00A0kWh yeter. Bağlı bataryanızın şu anki seviyesinden bir tahmin. Uygulama hiçbir şeyi kontrol etmez.";
  @override
  String get accuNetNietGemeten =>
      "Yarın güneş bataryanızı dolduruyor. Bu gece şebekeden şarj etmek o zaman gerekmez. Bağlı bataryanızın şu anki seviyesinden bir tahmin. Uygulama hiçbir şeyi kontrol etmez.";
  @override
  String get accuZonderPanelen =>
      "Paneliniz yoksa bataryanız yalnızca şebekeden şarj olur.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Bu, bataryanızın yaklaşık %$lo ile %$hi kadarı.";
  @override
  String get accuNetPiek =>
      "Yavaş şarj edin, bu saatlere yayarak, tam güçte değil: böylece şarj yeni bir aylık zirve oluşturmaz.";
  @override
  String get accuNetGrens =>
      "Yavaş şarj edin, bu saatlere yayarak, tam güçle değil: böylece eviniz, araç ve diğer cihazlarla birlikte kendi sınırınızın altında daha kolay kalır.";
  @override
  String get vergelijkMetPanelen =>
      "Panellerle bu hesap yalnızca şebekeden aldığınız elektrikle ilgilidir.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Burada mahsuplaşma zaman dilimine göre yapılır: gündüz şebekeye verdiğiniz güneş elektriği, akşam elektrik kullandığınızda genellikle daha az sayılır. Yani gündüz kendiniz kullanmak kazandırır.";
  @override
  String get regelPiekPerDag =>
      "Şebeke ücretinizin bir kısmı, her günün en yüksek tüketimli çeyrek saatine bağlıdır. Bu günlük zirveler tüm fatura boyunca toplanır. Aynı anda çalışan çok sayıda büyük cihaz bunu artırır.";
  @override
  String get regelPiekAfschakelen =>
      "Sözleşme gücünüz var. Aynı anda daha fazla kullanırsanız sayaç elektriği keser ve tekrar açmanız gerekir. Aynı anda çok sayıda büyük cihaz bunu tetikleyebilir.";
  @override
  String get piekNotitieAfschakelen =>
      "Biri bittikten sonra diğeri, aynı anda değil: böylece sözleşme gücünüzün altında kalırsınız ve sayaç elektriği kesmez.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Sözleşme bitiş tarihi";
  @override
  String get contractTotUitleg =>
      "Bitiş tarihini girer misiniz? O zaman yaklaşık altı hafta önce sözleşmenizi gözden geçirmeniz için tek, sakin bir kart görürsünüz.";
  @override
  String get nietIngevuld =>
      "Doldurulmadı";
  @override
  String contractEindeKop(String datum) =>
      "Sözleşmeniz $datum tarihine kadar geçerli. Sakin sakin gözden geçirmek için iyi bir zaman:";
  @override
  String get contractKijkUren =>
      "ucuz saatleri var mı, varsa hangileri";
  @override
  String get contractKijkTerug =>
      "şebekeye verdiğiniz elektriğin size maliyeti ya da kazancı";
  @override
  String get contractKijkSoort =>
      "sabit fiyat mı, saatlik fiyat mı";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Şebekeye vermeyi karşılaştırın";
  @override
  String get terugVergelijkUitleg =>
      "Başka bir teklifle şebekeye verdiğiniz elektrik size ne kazandırırdı? Kendi bulduğunuz bir teklifin tutarlarını girin.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Şu anki ücretiniz: şebekeye verilen kWh başına $vergoeding.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Şu anki masrafınız: şebekeye verilen kWh başına $kosten.";
  @override
  String get terugVergelijkJouwVast =>
      "Yıllık masrafınız (sabit tutar veya kademe)";
  @override
  String get terugVergelijkVergoeding =>
      "Teklifin şebekeye verilen kWh başına ücreti";
  @override
  String get terugVergelijkKosten =>
      "Teklifin şebekeye verilen kWh başına masrafı (yoksa boş bırakın)";
  @override
  String get terugVergelijkVast =>
      "Teklifin yıllık masrafı, sabit tutar veya kademe (yoksa boş bırakın)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Geçen yıl kadar şebekeye verirseniz (${withKwh(kwh)}), bu teklif size yılda ${approx(bedrag)} daha fazla kazandırır. Bu bir tahmindir.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Geçen yıl kadar şebekeye verirseniz (${withKwh(kwh)}), kendi sözleşmeniz size yılda ${approx(bedrag)} daha fazla kazandırır. Bu bir tahmindir.";
  @override
  String get terugVergelijkNodig =>
      "Teklifin ücretini ve geçen yıl şebekeye verdiğiniz kWh miktarını girin. Sonra uygulama karşılaştırır.";
  @override
  String get terugVergelijkEigenNodig =>
      "Önce kendi ücretinizi girin. Sonra uygulama karşılaştırabilir.";
  @override
  String get terugVergelijkGrens =>
      "Şöyle hesaplıyoruz: geçen yılın kWh miktarı çarpı ücret eksi kWh başına masraf, eksi yıllık masraf. Diğer masraflar ve indirimler dahil değil.";
  @override
  String get terugVergelijkUurprijs =>
      "Şebekeye verdiğiniz elektrik için saatlik fiyat alıyorsunuz. Bu yüzden uygulama bunu sabit bir ücretle karşılaştıramaz.";
  @override
  String get slimStekkerKopieer =>
      "Akıllı priz için saatleri kopyala";
  @override
  String get slimStekkerUitleg =>
      "Priz veya araba uygulamanız için düz metin. Hiçbir şey bağlanmaz veya gönderilmez.";
  @override
  String slimStekkerAuto(String venster) =>
      "Arabayı şarj et: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Kopyalandı. Priz veya araba uygulamanıza yapıştırın.";
  @override
  String get machineNotitie =>
      "Makine notu";
  @override
  String get machineNotitieUitleg =>
      "Makinenin başındayken göreceğiniz tek satır, örneğin: Eco 40 programını seçin.";
  @override
  String get systeemTitel =>
      "Sisteminiz";
  @override
  String get systeemUitleg =>
      "Sonrası için: kimin kurduğu ve garantinin ne zamana kadar sürdüğü. Hepsi boş kalabilir. Yedeğinize dahil edilir.";
  @override
  String get systeemInstallateur =>
      "Kurulumu yapan";
  @override
  String get systeemGeplaatst =>
      "Kurulum tarihi";
  @override
  String get systeemGarantie =>
      "Garanti bitişi";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Doluluk: ${percent(pct)} ($moment). Uygulama oradan hesaplar.";
  @override
  String get boilerOpwarmUren =>
      'Isınma süresi (soğuktan)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Kaynak: MeteoSwiss (ICON-CH), CC BY 4.0, değiştirildi";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Jeneratör: ${isToday ? 'bugün' : 'yarın'} gerekmiyor. Güneş aküyü zaten dolduruyor.";
  @override
  String ogWeerVoor(String plaats) =>
      "Hava durumu $plaats için. Başka bir yerde misiniz? Yeri seçin ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "$max panelden fazla mı? $max seçin. Kalanını $pad bölümünde ikinci bir çatı yüzeyi olarak ekleyin.";
  @override
  String get aannamePanelenGeschat =>
      "Panel sayısı bir tahmin: kurulumda henüz bilmiyordunuz.";
  @override
  String get accuStandHuisUitleg =>
      "Bataryanızın veya invertörünüzün uygulamasına bakın. Orada yazan yüzdeyi girin.";
  @override
  String get allInZonderNettarief =>
      "Buna dağıtım şirketinizin şebeke ücreti eklenir. Uygulama bunu hesaba katar.";
  @override
  String frAchtUren(String duur) =>
      "Fransa'da ucuz saatli bir sayaçta günde 8 ucuz saat vardır. Siz $duur girdiniz. Örneğin öğleden sonra bir aralık eksik olabilir mi?";
  @override
  String totaalBeurten(int runs) =>
      '$runs kez kendi güneşinizle';
  @override
  String get hetHelePlan =>
      "Planın tamamı";
  @override
  String get gebruiktAanname =>
      "Bu olağan bir kullanım: uygulama bu tüketimi varsayar.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: uygulamaya göre bir program $duur sürer.";
  @override
  String get timerAndersKop =>
      "Tam uymuyor mu?";
  @override
  String timerAndersUitleg(String geen) =>
      "Makineniz yalnızca bir başlama saati mi ayarlayabiliyor, örneğin 10:00'da başla? O zaman “$geen” seçin ve saati kendiniz ayarlayın. Uygulama bu durumda yalnızca evde birinin olduğu günlere plan yapar. Zamanlayıcınız uygulamanın söylediği kadar kısa ayarlanamıyor mu? O zaman makineyi tam o anda çalıştırın.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Prize takılan bataryanız dolmuyor: güneşiniz ona ${approxKwh(kwh)} yüklüyor. Gündüz çalıştırdığınız cihazlar elektriğini doğrudan panellerinizden alır.";
  @override
  String kaartSluitenVan(String titel) =>
      "Kapat: $titel";
  @override
  String geteldAls(String bedrag) =>
      "kWh başına $bedrag olarak sayıldı.";
  @override
  String get ogGeneratorOok =>
      "Kıyı elektriğinden veya sürüş sırasında mı şarj ediyorsunuz? O saatleri ve kW'ı buraya girin.";
  @override
  String get ecoDuurtLanger =>
      "Ama daha uzun sürer.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam, saat $tijd olmadan bitecek: bu, en ucuz andan daha pahalı.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam, saat $tijd olmadan bitecek: bu sığmıyor. Bu bitiş saati olmadan uygun bir an olurdu.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Güncellenmedi: bu bağlantının evi silindi, bu yüzden uygulama artık hiçbir şey paylaşmıyor. Yeniden paylaşmak için “$huisOntkoppelen” düğmesine dokunun. Ardından ev halkınızdan birinden kodu isteyin ve “$huisHebCode” düğmesine dokunun.';
  @override
  String get uitnodigingUitleg =>
      'Bu kodu yeni telefona gönderin veya QR kodunu taratın. O telefon bir sayı gösterir; burada aynı sayıya dokunun. Ancak o zaman bağlanır.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      '$tijd saatine kadar, tek telefon için geçerli.';
  @override
  String get uitnodigingGeldig =>
      'Kod bir kez, 10 dakika boyunca çalışır.';
  @override
  String get uitnodigingMaken =>
      'Davet oluşturuluyor…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Bağlantı sunucusuna erişilemiyor. Lütfen tekrar deneyin.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam bağlanmak istiyor. O telefonda hangi sayı görünüyor?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Bir telefon bağlanmak istiyor. O telefonda hangi sayı görünüyor?';
  @override
  String get uitnodigingWeigerKnop =>
      'Tanımıyorum, reddet';
  @override
  String get uitnodigingGeweigerd =>
      'Reddedildi. Hiçbir şey paylaşılmadı.';
  @override
  String get uitnodigingKlaar =>
      'Bağlandı. Artık evin verilerini paylaşıyorsunuz.';
  @override
  String get uitnodigingMislukt =>
      'Bağlantı kurulamadı. Hiçbir şey paylaşılmadı; yeni bir kod oluşturun.';
  @override
  String get uitnodigingFoutGetal =>
      'Bu sayı yanlıştı. Hiçbir şey paylaşılmadı; yeni bir kod oluşturun.';
  @override
  String get uitnodigingTeVeel =>
      'Bu kodu iki telefon kullandı. Güvenlik için durduruldu; hiçbir şey paylaşılmadı.';
  @override
  String get uitnodigingVerlopen =>
      'Bu kodun süresi doldu. Hiçbir şey paylaşılmadı.';
  @override
  String get uitnodigingNieuw =>
      'Yeni kod oluştur';
  @override
  String get uitnodigingGetalTitel =>
      'Zaten bağlı olan telefonda bu sayıya dokunun';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Zaten bağlı olan telefonda $getal sayısına dokunun.';
  @override
  String get uitnodigingWachten =>
      'Diğer telefon bekleniyor…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Bekleniyor: $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Bu kod artık çalışmıyor. Yeni bir kod isteyin.';
  @override
  String get hOntkoppeld =>
      'Bağlantı kaldırıldı. Bu telefon artık hiçbir şey paylaşmıyor.';
  @override
  String get hOntkoppeldLater =>
      'Bağlantı kaldırıldı. Bağlantı geri gelir gelmez sunucu güncellenecek.';
  @override
  String get hTeVaakGeprobeerd =>
      'Son bir saatte bu ağdan çok fazla bağlantı denemesi yapıldı. Bir saat sonra tekrar deneyin.';
  @override
  String hTeVaakOver(int m) =>
      'Son bir saatte bu ağdan çok fazla bağlantı denemesi yapıldı. $m dakika sonra tekrar deneyin.';
  @override
  String get hScanGeenCode =>
      'Bu QR kod bir bağlantı kodu değil. Kamerayı diğer telefondaki QR koda tutun.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Hâlâ okunamıyor. Yedeği geri yükleyin ya da uygulamayı baştan ayarlayın.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Cihaz anahtarlarını da al (şifreli)";
  @override
  String get backupSleutelsUitleg =>
      "Böylece yeni bir telefonda cihazlarınızı yeniden bağlamanız gerekmez. Anahtarlar, yalnızca sizin bildiğiniz bir parola ifadesiyle şifrelenip dosyanıza girer.";
  @override
  String get backupSleutelsKies =>
      "Bir parola ifadesi seçin";
  @override
  String get backupSleutelsWaarschuwing =>
      "En az 10 karakter kullanın. Bu parola ifadesi olmadan anahtarları geri getiremezsiniz. Bu konuda size yardım edemeyiz. Güvenli bir yere yazın.";
  @override
  String get backupSleutelsVeld =>
      "Parola ifadesi";
  @override
  String get backupSleutelsNogEens =>
      "Parola ifadesi bir kez daha";
  @override
  String get backupSleutelsTeKort =>
      "En az 10 karakter kullanın.";
  @override
  String get backupSleutelsNietGelijk =>
      "İki parola ifadesi aynı değil.";
  @override
  String get backupSleutelsAan =>
      "Aç";
  @override
  String get backupSleutelsTerugVraag =>
      "Cihaz anahtarları geri getirilsin mi?";
  @override
  String get backupSleutelsTerugUitleg =>
      "Bu dosyada cihaz anahtarlarınız şifreli olarak var. Geri getirmek için parola ifadenizi yazın. Bunu atlıyor musunuz? O zaman cihazlarınızı yeniden bağlarsınız.";
  @override
  String get backupSleutelsFout =>
      "Bu parola ifadesi doğru değil. Tekrar deneyin.";
  @override
  String get backupSleutelsOverslaan =>
      "Atla";
  @override
  String get backupSleutelsKlaar =>
      "Cihaz anahtarlarınız geri getirildi.";
  @override
  String get backupSleutelsMislukt =>
      "Geri getirme olmadı. Cihazlarınızı yeniden bağlayın.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Bu bağlantılarda yeniden oturum açın: $namen.";
  @override
  String get huisCodeLabel =>
      'Bağlantı kodu. Kopyala veya Paylaş\'ı kullanın.';
  @override
  String get backupSleutelsNietMee =>
      "Cihaz anahtarlarınız bu sefer dosyaya eklenemedi. Lütfen daha sonra tekrar deneyin.";
  @override
  String get backupMetSleutels =>
      "Cihaz anahtarlarınızla birlikte, şifreli.";
  @override
  String get backupZonderSleutels =>
      "Cihaz anahtarları olmadan. Yeni bir yedek oluşturun.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Daha fazla farklı karakter kullanın.";
  @override
  String get backupSleutelsToon =>
      "Parola ifadesini göster";
  @override
  String get backupSleutelsVerberg =>
      "Parola ifadesini gizle";
  @override
  String get backupSleutelsOokHier =>
      "Bu telefonda da al";
  @override
  String backupSleutelsDatum(String datum) =>
      "Bu dosya $datum tarihli. O zamanki parola ifadenizi kullanın.";
  @override
  String get backupSleutelsInloggen =>
      "Bazı bağlantılar yine de yeniden oturum açmanızı isteyebilir.";
  @override
  String get backupSleutelsUitMelding =>
      "Yeni yedeklerde artık cihaz anahtarları yok. Eski dosyalarda hâlâ var, şifreli.";
  @override
  String get backupSleutelsVoorstel =>
      "Aşağıdaki alanlarda sizin için güçlü bir parola ifadesi hazır: rastgele seçilmiş beş İngilizce kelime. Bunu bir yere yazın ya da parola yöneticinizde saklayın. Kendi ifadenizi de yazabilirsiniz.";
  @override
  String get backupSleutelsAndere =>
      "Başka bir parola ifadesi";
  @override
  String get backupSleutelsGekopieerd =>
      "Parola ifadesi kopyalandı. Güvenli bir yerde saklayın.";
  @override
  String get backupSleutelsTeZwak =>
      "Bu parola ifadesini tahmin etmek çok kolay. Birbiriyle ilgisi olmayan kelimelerle uzatın ya da önerilen ifadeyi kullanın.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "Geri çekilen kurallar listesinin süresi $datum tarihinde doldu. Uygulama listeyi hâlâ kullanıyor ama daha yenisini alamadı.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Yeniden oturum açın";
  @override
  String get verhuisSleutelsInBestand =>
      "Bu dosyada cihaz anahtarlarınız şifreli olarak var. Parola ifadenizi hazır bulundurun.";
  @override
  String get nieuweTelefoonSleutels =>
      "Cihaz anahtarlarını geri getir";
  @override
  String get huisMetingenDelenAan =>
      "Ölçümlerimi ev halkımla paylaş";
  @override
  String get uitnodigingGastMislukt =>
      "Bu telefon bağlantıyı kaydedemedi. Lütfen yeni bir kod isteyin.";
  @override
  String get uitnodigingWachtOvername =>
      "Diğer telefonun devralması bekleniyor…";
  @override
  String get uitnodigingNietOvergenomen =>
      "Diğer telefon devralmadı. Yeni bir kod oluşturun.";
  @override
  String get uitnodigingGeenGetal =>
      "Yeni telefonda bir sayı görmüyor musunuz? O zaman “$uitnodigingWeigerKnop” düğmesine dokunun.";
  @override
  String get uitnodigingBlijvenProberen =>
      "Bağlantı yok. Denemeye devam ediyoruz.";
  @override
  String get huisUitlegPrijs =>
      "Evinizdeki telefonları bağlayın. Böylece başkasının neyi zaten başlattığını görürsünüz. Her şey şifrelenir; biz okuyamayız.";
  @override
  String get huisAlleenZonPrijs =>
      "Ev halkı bugün veya dün neyi ne zaman başlattığınızı görür; “$alGedaan” bilgisini de. Tasarrufunuz yalnızca kendi telefonunuzda sayılır. “$vandaagNiet” sizde kalır.";
  @override
  String get uitnodigingNieuweApp =>
      "Telefonunuzda henüz SunMoment yok mu? Uygulamayı yükleyin, ilk ekranda “$alElders” seçeneğine dokunun ve kodu yapıştırın.";
  @override
  String get uitnodigingEerstApp =>
      "Diğer telefonda henüz SunMoment yok mu? Önce uygulamayı oraya yükleyin. Kod yalnızca 10 dakika çalışır.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "Toplam yaklaşık $totaal\u00A0kWp (panel başına $wp)";
  @override
  String get iOntkoppelenMislukt =>
      "Bağlantı kesilemedi. Yeniden deneyin.";
  @override
  String get iOostEnWest =>
      "Doğu ve batı";
  @override
  String iRichtingGeschat(String richting) =>
      "Bilene kadar uygulama en güneşli yönle hesaplar: $richting.";
  @override
  String get iKwpWeetIk =>
      "Toplam gücü biliyorum (kWp)";
  @override
  String get iKwpVeld =>
      "Toplam güç";
  @override
  String get iKwpUitleg =>
      "Teklifte ya da invertör uygulamasında yazar. Uygulama panel sayısını hesaplar.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat – gerekirse en iyisi saat $tijd";
  @override
  String get lVoorDeZon =>
      "Güneşli saatlerden önce, böylece güneş kurutma makinesine kalır.";
  @override
  String get bwZonEnPrijs =>
      "Güneşe ve elektrik fiyatına göre seçildi.";
  @override
  String get sJaarBedragFout =>
      "Yıllık bir tutar girin, virgül veya noktayla.";
  @override
  String get sGetalGroterDanNul =>
      "0'dan büyük bir sayı girin.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Güneş yokken eviniz akşam $avondKw\u00A0kW (kendi girdiğiniz değer), gece $nachtKw\u00A0kW (uygulamanın seçimi) kullanır.${warmtepompKw == null ? '' : " Isı pompanız güneş battıktan sonra da sayılır: yaklaşık $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Giren enerjinin ${percent(pct)} kadarının geri çıktığını kendiniz girdiniz. Uygulama bununla hesaplar.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Batarya son ölçümde ($tijd) $nu, en düşük $laag, en yüksek $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Uygulama açıkken ölçüldü, burada ya da ev halkından birinin telefonunda.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Başlatıldı · $aan · saat $klaar civarında biter';
  @override
  String akAanKlaar(String aan) =>
      'Başlatıldı · $aan · bitti';
  @override
  String get akAllesKlaar =>
      'Hepsi bitti.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment, Gala Apps'in bağımsız bir uygulamasıdır. Adı geçen üreticiler uygulamayı yapmadı, test etmedi veya onaylamadı ve uygulamayla ilgili yardım vermez. Marka adları sahiplerine aittir ve burada yalnızca hangi cihazı okuyabileceğinizi söylemek için yer alır.";
  @override
  String get koppelAlleenEigen =>
      "Yalnızca size ait olan veya yönetmenize izin verilen bir cihazı bağlayın. Ev sahibinize veya başka birine aitse önce sorun. Bir şifreyi veya başka bir korumayı asla aşmaya çalışmayın.";
  @override
  String get koppelGevorderden =>
      "İleri düzey kullanıcılar için";
  @override
  String get koppelGevorderdenUitleg =>
      "Bu cihazlar Modbus veya şifresiz başka bir arayüz üzerinden okunur. Bunu siz veya kurulumcunuz açar. Önce uyarıyı okuyun.";
  @override
  String get koppelOpenWaarschuwing =>
      "Bu arayüzü açmadan önce bunu okuyun. Şifresi yoktur. Açık olduğu sürece ev ağınızdaki her cihaz, bir misafirin cihazı veya virüslü bir cihaz da, cihazınızı okuyabilir ve bazen kontrol de edebilir. Modeminizde bu cihaza port açmayın. Bağlantıyı artık kullanmadığınızda arayüzü tekrar kapatın: SunMoment'te bağlantıyı kesmek bunu yapmaz. Emin değil misiniz? Kapalı bırakın; uygulama bağlantı olmadan da çalışır.";
  @override
  String get koppelOpenUit =>
      "Artık kullanmadığınızda cihazınızdaki arayüzü tekrar kapatın.";
  @override
  String get koppelNieuwLabel =>
      "Cihaz bağlama yeni ve henüz az test edildi. Test, sizde çalışıp çalışmadığını hemen gösterir.";
  @override
  String get koppelNieuwUitleg =>
      "Bu bağlantı üreticinin belgelerine göre yapıldı, ancak henüz gerçek bir cihazdan gelen bir test raporuyla doğrulanmadı; aşağıdaki test sizde çalışıp çalışmadığını hemen gösterir.";
  @override
  String get koppelGarantieAlgemeen =>
      "Uygulama yalnızca ölçüm değerlerini okur ve cihazınıza hiçbir ayar göndermez. Garanti üreticinin sorumluluğundadır; emin değilseniz garanti koşullarınıza bakın.";
  @override
  String get koppelGarantieMaker =>
      "Uygulama yalnızca okur; emin değilseniz garanti koşullarınıza bakın.";
  @override
  String get koppelGarantieBosch =>
      "Uygulama ağ geçidinizde bir kez erişim anahtarı oluşturur ve başka hiçbir ayar göndermez. Bağlantıyı kesmek bu anahtarı ağ geçidinden silmez. Emin değilseniz garanti koşullarınıza bakın.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL, her türlü yanlış kullanımın garantiyi sona erdirdiğini yazıyor.";
  @override
  String get koppelGarantieAnker =>
      "Anker, yanlış kullanımın garantiyi etkileyebileceğini veya cihaza zarar verebileceğini yazıyor.";
  @override
  String get koppelGarantieVictron =>
      "Victron, Modbus TCP'yi olduğu gibi, ücretsiz ve garantisiz sunar.";
  @override
  String get koppelGarantieFritz =>
      "AVM bu arayüz için garanti vermez ve onu önceden haber vermeden değiştirebilir.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong, bu arayüzü kendi sorumluluğunuzda kullandığınızı ve SunStrong'un bunun için sorumluluk kabul etmediğini yazıyor.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber, bunun gibi özel entegrasyonlar için istikrar, destek veya uyumluluk garanti etmediğini yazıyor.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU, bu arayüzü kendi sorumluluğunuzda kullandığınızı ve arayüzün değişebileceğini yazıyor.";
  @override
  String get vKoppelDruk =>
      "Cihaz yanıt veriyor, ancak şu anda veri vermiyor. Belki yeni açılıyordur. Bir dakika sonra yeniden deneyin.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "$merk sunucusu uygulamadan beklemesini istiyor. On beş dakika sonra yeniden deneyin.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "$merk sunucusu şu anda hata veriyor. Bu konuda yapabileceğiniz bir şey yok. Daha sonra yeniden deneyin.";
  @override
  String get vKoppelKaartOnbekend =>
      "Cihaz, uygulamanın tanımadığı bir yanıt veriyor. Yeniden test etmek için buraya dokunun.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Bu, EcoFlow sisteminizin ana ünitesi değil. Ana ünitenin IP adresini yazın.";
  @override
  String get vKoppelFritzGeenMeter =>
      "FRITZ!Box yanıt veriyor, ancak şu anda bir FRITZ!Smart Energy 250 görmüyor. Cihaz açık mı ve FRITZ!Box'a kayıtlı mı?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Cihaz yanıt veriyor, ancak şu anda yeni bir ölçümü yok. Hâlâ ölçüm yapıp yapmadığına cihazın kendi uygulamasından bakın.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Sayılan gün: $n / $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Panelleriniz, uygulamanın beklediğinin yaklaşık ${percent(pct)} kadarını veriyor. Bu dikkat çekecek kadar yüksek. Panel sayısı ve panel başına güç doğru mu?";
  @override
  String get vWaakhondGrens =>
      "Şebekeye verebileceğiniz elektrik için bir sınır girdiniz. Güneşli günlerde bu sınır panellerinizi kısabilir. O zaman daha düşük üretim normaldir.";
  @override
  String get vCsvLeeg =>
      "Kaydınızda henüz çalıştırma yok. Bu yüzden paylaşılacak bir şey de yok.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Aylara göre';
  @override
  String get perMaandTelefoon =>
      'Bunlar bu telefondaki çalıştırmalardır.';
  @override
  String perMaandEerder(String sinds) =>
      'Uygulama daha eski çalıştırmaların ayını artık bilmiyor. Bunlar “$sinds” bölümünde sayılır.';
  @override
  String eersteBeurt(String maand) =>
      'İlk çalıştırma: $maand';
  @override
  String get balkonOvernemen =>
      'Bu set bende var';
  @override
  String get balkonOvernemenUitleg =>
      'Uygulama o zaman cihazlarınızı bu setin güneşine göre planlar.';
  @override
  String klokVerzetOp(String datum) =>
      '$datum tarihinde saatler bir saat değişir. O gün buraya tekrar bakın: saat farklı olabilir.';
  @override
  String meldTijdTip(String tijd) =>
      'Cihazlarınızı genellikle $tijd civarında çalıştırıyorsunuz. Bildirim hemen öncesinde gelebilir.';
  @override
  String meldTijdZet(String tijd) =>
      'Bildirimi $tijd olarak ayarla';
  @override
  String get nachtMeten =>
      'Elektrik sayacıyla hesapla';
  @override
  String get nachtMetenUitleg =>
      'Yatarken ve kalkarken sayacı okuyun, virgülden sonraki rakamlarla birlikte. Bu saatlerde çamaşır veya bulaşık makinesi çalıştırmayın ve araba şarj etmeyin. İki değer mi var? Toplayın.';
  @override
  String get nachtStandAvond =>
      'Yatarkenki değer';
  @override
  String get nachtStandOchtend =>
      'Kalkınca değer';
  @override
  String get nachtUren =>
      'Aradaki saat';
  @override
  String nachtUitkomst(String watt) =>
      'Eviniz bu sırada yaklaşık $watt kullanır.';
  @override
  String get nachtKanNiet =>
      'Bu doğru olamaz. Değerleri ve saatleri tekrar kontrol edin.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Bu yüzden en iyi saat olan $best civarında değil, $echt civarında başlar.";
  @override
  String aiStapPrecies(String tijd) =>
      "Zamanlayıcıyı saat $tijd olduğunda ayarlarsanız en iyi saatte başlar.";
  @override
  String aiMorgenAan(String tijd) =>
      'Yarın $tijd saatinde açın.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Bugün şunlar için uygun an yok: $namen.' : 'Yarın şunlar için uygun an yok: $namen.'} $van ile $tot arasında plan istemiyorsunuz.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: bugün bataryanızdan, $tijd itibarıyla" : "$name: yarın bataryanızdan, $tijd itibarıyla";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Şu an $kw\u00A0kW fazla, şunlar için yeterli: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Buradaki saatlik fiyatlar bir tahmindir (son güncelleme: $tijd). Şu anda daha yenisi yok, bu yüzden fiyatlar farklı olabilir.";
  @override
  String backupLogBestand(String bestand) =>
      "Eski kayıtlarınız mı eksik? O zaman “$bestand” dosyasını seçin. Bu dosya, kayıt bozulmadan öncesine ait.";
  @override
  String get logBeschadigd =>
      "Kaydınızın bir kısmı bozulmuştu ve okunamadı. Bu yüzden burada eski kayıtlar eksik olabilir. Uygulama bundan sonra her zamanki gibi saymaya devam eder.";
  @override
  String get opbrengstTitelDag =>
      "Panellerinizin üretimini girin";
  @override
  String get opbrengstVraagDag =>
      "İnvertör uygulamanız bu gün için kaç kWh gösteriyor?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Uygulama o gün $verwacht bekliyordu. Bu büyük bir fark. Sayı ve gün doğru mu? O zaman bir kez daha “$knop” düğmesine dokunun.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Uygulama şimdi ${percent(pct)} daha az bekliyor. Bu, şu soruya verdiğiniz yanıtlardan geliyor: “$vraag”."
      : "Uygulama şimdi ${percent(pct)} daha fazla bekliyor. Bu, şu soruya verdiğiniz yanıtlardan geliyor: “$vraag”.";
  @override
  String get tipLijnLijst =>
      "Sıcak ve güneşli bir günde çamaşırları kurutma makinesi yerine dışarıda kurutun.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "Ölçülen saatlerde uygulama $kwh güneş bekliyordu.";
  @override
  String csvBereik(int dagen) =>
      "Dosyada son $dagen günün çalıştırmaları bulunur.";
  @override
  String bespaardBekend(String bedrag) =>
      "Fiyatı bilinen çalıştırmalarda tasarruf: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Elektriğin kesildiği sabit saatler';
  @override
  String get stroomuitvalHint =>
      'Elektrik bir programa göre mi kesiliyor? Saatleri girin.';
  @override
  String get stroomuitvalUitleg =>
      'Sizde elektrik bir programa göre mi kesiliyor? O saatleri buraya girin. Uygulama o saatlerde ve önceki ile sonraki on beş dakikada hiçbir şey planlamaz. Program değişirse buradan değiştirin, çünkü uygulama onu kendisi almaz.';
  @override
  String get stroomuitvalDagen =>
      'Hangi günler?';
  @override
  String get stroomuitvalNacht =>
      'Gece yarısından sonra da sürüyor mu? O zaman başladığı günü seçin.';
  @override
  String get stroomuitvalGeenDag =>
      'En az bir gün seçin.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: başlamadan önce elektrik kesiliyor. Zamanlayıcının ayarı silinebilir. Saat $tijd sonrasında ayarlamanız daha iyi olur.';
  @override
  String uitvalZon(String uren) =>
      'Programınıza göre güneşli saatlerde elektrik yok ($uren). Bu yüzden uygulama o saatlerde hiçbir şey planlamaz.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Bugün uygun zaman yok: $namen. Uygulama elektriğinizin olmadığı saatlerde hiçbir şey planlamaz ($uren).'
          : 'Yarın uygun zaman yok: $namen. Uygulama elektriğinizin olmadığı saatlerde hiçbir şey planlamaz ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Programınıza göre elektrik yok: $uren.';
}
