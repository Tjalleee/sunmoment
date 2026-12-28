import '../core/day_plan.dart';
import '../core/place_clock.dart' show clockTexts;
import '../core/nudge_budget.dart';
import '../core/explanation.dart';
import '../core/shift_share.dart' show kSchuifKwh;
import '../data/countries.dart';
import '../feedback/feedback_kind.dart';
import '../feedback/morning_why.dart' show DayNote;
import 'strings.dart';

/// 日本語. Polite です/ます form, full-width punctuation, no spaces between
/// words or between numbers and units. Appliance timers use the words of
/// Japanese washing machines: "…時間後に終了" (予約), "…時間後に開始",
/// "終了時刻".
class StringsJa extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      '日差しがあるのは、アプリが何も予定を入れない時間帯（$van〜$tot）だけです。';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      '${isToday ? 'この先数日' : 'あさって以降'}は、はっきり晴れる見込みは少なそうです。';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "温水器：安い時間帯（$hours）に沸き上げてください。";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "温水器：いちばん安い時間帯（$window）に沸き上げてください。";
  @override
  String get boilerZonderPanelen =>
      "温水器：いちばん安い時間帯に沸き上げてください。";
  @override
  String get boilerVoetZonderPanelen =>
      "温水器は60°C未満に設定しないでください。";
  @override
  String vMeldingVervallen(String tijd) =>
      "開始時刻が変わったため、$tijdの通知は取り消されました。";
  @override
  String get pHerinneringMislukt =>
      "リマインダーを設定できませんでした。もう一度お試しください。";
  @override
  String get pHeroAllesGeregeld =>
      "今日の分はすべて済みました。";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "明日$tijdに知らせる";
  @override
  String fHerinneringMorgen(String tijd) =>
      "明日$tijdに通知が届きます。";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name：タイマーで設定できる範囲を超えています。明日$tijd以降にセットしてください。';
  @override
  String get fSpecialAlVoorbij =>
      "その終了時刻は今日はもう過ぎています。もっと遅い時刻を選んでください。";
  // P060-5: four-digit amounts are grouped too ("1,500").
  @override
  int get groupFrom => 4;
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "$schemeでは、売電した電気は自家消費した電気とほぼ同じ価値です。そのため時間帯はお金より、主に太陽のために大切です。太陽の時間はそのまま表示されます。";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "$schemeでは、売電した電気に電気料金より高い固定価格が支払われます。そのため制度が終わるまでは、自家消費してもお金の節約になりません。";
  @override
  String get terugleverenLevertNiets =>
      "ここでは、売電しても何も支払われません。自分で使う1kWhごとに、電気料金をまるごと節約できます。";
  @override
  String get terugleverenMinder =>
      "ここでは、売電価格が電力網の電気料金より安くなります。そのため自家消費のほうが得です。";
  @override
  String get terugkoopEigen =>
      "ここでは、送電した電気の買取単価はご自身の電力会社との契約で決まります。「$instellingen → $stroomEnPrijs」に入力すると、自家消費でいくら得になるかを表示します。";
  @override
  String get regelPiekNetbedrijf =>
      "電力網の料金の一部は、同時に使う電力の大きさで決まります。測り方は送配電会社が決めます。大きな機器を同時にたくさん使うと、たいてい高くなります。";
  @override
  String get regelPiekBlokken =>
      "電力網の料金の一部は、時間帯ごとの契約電力で決まります。契約電力は、時間帯ごとに最も多く使った5つの15分間の平均で、10月から9月までで測ります。超えると超過分に追加料金がかかります。大きな機器を同時にたくさん使うと高くなります。契約電力の変更は送配電会社に申し込めます。";
  @override
  String get piekNotitieAlgemeen =>
      "同時ではなく1台ずつ：最大の使用量を低く抑え、電力網の料金の一部も抑えられます。";
  const StringsJa();

  @override
  String get listSeparator => '、';

  /// The screens join names with ", "; Japanese lists use "、".
  static String _lijst(String namen) => namen.replaceAll(', ', '、');

  @override
  String get zonnig => '晴れの日';
  @override
  String get wisselend => '晴れたり曇ったり';
  @override
  String get weinigZon => '日差し少なめ';

  @override
  String get vandaag => '今日';
  @override
  String get morgen => '明日';
  @override
  String get besteMoment => 'パネルに当たる日差し';

  @override
  String get deelKnop => '家族と共有';
  @override
  String get deelOnderwerp => 'SunMomentの太陽光プラン';
  @override
  String get deelVoet => '天気予報にもとづく予想です（SunMoment）。';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${isToday ? '今日' : '明日'}は${sunny ? '晴れ' : '晴れたり曇ったり'}、'
      'ベストタイムは$window。';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam：今すぐスタート、$klaar頃に終了。'
      : '$naam：$startに開始、$klaar頃に終了。';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? '今日' : '明日'}は大きな家電に向いた時間がありません。';
  @override
  String get geenVerwachting => 'この日の予報はまだありません。後でもう一度ご確認ください。';
  @override
  String get bewaarDeWas => '待てない場合は、主に電力会社の電気で動きます。できればエココースを選んでください。使う電気が少なくなります。';

  @override
  String weekdagKort(int weekday) =>
      const ['月', '火', '水', '木', '金', '土', '日'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        '月曜日',
        '火曜日',
        '水曜日',
        '木曜日',
        '金曜日',
        '土曜日',
        '日曜日',
      ][weekday - 1];
  @override
  String get komendeDagen => 'この先数日';
  @override
  String get besteLabel => 'ベスト';
  @override
  String get weekOnzeker => '先の日ほど予報は不確かです。';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      '洗濯は${isTomorrow ? '明日' : weekdagLang(weekday)}まで待ちましょう。'
      '$venster頃に日差しが増えます（${onzeker ? 'まだ不確か' : '予想'}）。';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      '${isToday ? 'この先数日' : 'あさって以降'}は、はっきり晴れる見込みは少なそうです。'
      '洗濯を待てないなら、${isToday ? '今日' : '明日'}の$venster頃が'
      'いちばんのチャンスです（一部は自宅の太陽光）。';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) => '洗濯は${weekdagLang(weekday)}がおすすめ${onzeker ? '（まだ不確か）' : ''}';
  @override
  String widgetBesteKans(String venster) => 'いちばんのチャンス：$venster';
  @override
  String get kanaalWeek => '今週の洗濯日（冬）';
  @override
  String get kanaalWeekUitleg => '日曜の夜：日の短い季節に、今週いちばんの洗濯日をお知らせします';
  @override
  String weekTitel(int weekday) => 'いちばんの洗濯日：${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      '$venster頃にいちばん日が差します。まだ不確かなので、当日の朝にアプリをご確認ください。';
  @override
  String get weerdata =>
      '気象データ：Deutscher Wetterdienst（DWD）、ICON全球モデル、ライセンスCC BY 4.0。SunMomentが独自の気象ファイルに変換（Bunny.net）。Androidでは予備としてBright Sky経由の場合あり。一部の地点ではDMI（HARMONIE DINI）とECMWF（IFS open data）も使用、ライセンスCC BY 4.0。米国ではNOAA（HRRR）。SunMomentが太陽光発電量に換算。地点ごとの標準的な日射の年：PVGIS、© 欧州連合。';
  @override
  String get opnieuw => '再試行';
  @override
  String get brandveilig =>
      '安全のため、寝ている間や外出中は家電を運転させないほうがよいでしょう。タイマーは、お使いの家電で安全な場合にだけ使ってください。火災警報器が作動することを確認してください。';
  @override
  String get teZonnig => '楽観的すぎた';
  @override
  String get klopte => 'ほぼ合っていた';
  @override
  String get teSomber => '悲観的すぎた';
  @override
  String get bedanktKalibratie => 'ありがとうございます。予報を調整します。';
  @override
  String get batterijNotitie =>
      '家庭用蓄電池があれば、時間帯はそれほど重要ではありません。余った電気は蓄電池にためられます。';
  @override
  String get stekkerbatterijNotitie =>
      'プラグイン型蓄電池なら、時間帯を選ぶ価値はまだあります。食器洗い機や衣類乾燥機は、お湯や温風をつくるとき、蓄電池の出力より多くの電気を使います。';
  @override
  String get capaciteitNotitie =>
      '同時ではなく1台ずつ：容量料金（フランデレン）のピークを低く抑えられます。';
  @override
  String get piekNotitie =>
      '同時ではなく1台ずつ：月の最大ピークを低く抑えられます。';
  @override
  String verouderdeData(String tijd) => '接続なし — $tijd時点の予報です。';
  @override
  String verouderdeVerwachting(String tijd) =>
      '新しい予報はまだありません — $tijd時点の予報です。';
  @override
  String get taalEnWeergave => '言語と表示';
  @override
  String teVeelVoorEenRichting(int max) =>
      '1つの向きに置けるパネルは最大$max枚です。先に屋根面からパネルを減らしてください。';
  @override
  String get taalMeertalig => '言語 / Language';
  @override
  String get waarPanelen => 'パネルはどこにありますか？';
  @override
  String get panelenOpDak => '屋根の上';
  @override
  String get panelenDakStekker => '屋根＋プラグイン型パネル';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '屋根$roof枚＋プラグイン型$plug枚、$richting';
  @override
  String get dakEnkel => '屋根';
  @override
  String get stekkerDeel => 'プラグイン型パネル';
  @override
  String deel(int n) => 'パート$n';
  @override
  String get geenAutoBoiler => '車・温水器なし';
  @override
  String get omvormerVraag => 'パワコンの出力';
  @override
  String get omvormerUitleg => 'セットの出力は何ワットまでですか？'
      'パワコン本体か取扱説明書に書かれています。';
  @override
  String get grpApp => 'アプリ';
  @override
  String panelenAantal(int n) => 'パネル$n枚';
  @override
  String get timerBereikHint => '数字がどこまで上がるか確認してください（例：24時間）。';
  @override
  String get checkGeplandUit =>
      '朝の通知は予定されていません：オフになっています。'
      '$instellingen → $grpMeldingenThuisでオンにしてください。';
  @override
  String get checkGeplandTijdzone =>
      '朝の通知は予定されていません：スマートフォンがパネルとは別のタイムゾーンにあります。';
  @override
  String checkAchtergrondOud(String tijd) =>
      '最後の自動更新：$tijd。時間が経ちすぎています。Androidがアプリを制限しています。';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat：タイマー設定済み';
  @override
  String get alleenStekker => 'プラグイン型パネルのみ';
  @override
  String get stekkerStand => '設置のしかたは？';
  @override
  String get dakRechtop => '垂直（90°）';
  @override
  String heroStraks(String naam, String tijd) => 'この後：$tijdに$naam';
  @override
  String get heroAllesAan => 'すべてスタート済み。あとは自動で進みます。';
  @override
  String get statusStraks => 'この後';
  @override
  String get statusVoorbij => '終了';
  @override
  String boilerKlok(String from, String to) =>
      '温水器：タイムスイッチを$from〜$toに設定してください。この時間はこの先数週間使えます。';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      '温水器：タイムスイッチを今$from〜$toに設定してください。'
      '${clockChanged ? '夏時間の切り替えで、時計が1時間変わりました。' : ''}';
  @override
  String get boilerKlokIngesteld => '設定しました';
  @override
  String get boilerKlokSeizoen => '温水器：この時期は日差しが足りません。夜間に沸き上げてください。';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? '今日は日差しが十分です。' : '明日は日差しが十分です。';
  @override
  String boilerKlokDeels({required bool today}) =>
      '${today ? '今日' : '明日'}は温水器に回る日差しが少しあります。残りは電力会社の電気です。';
  @override
  String boilerKlokWeinig({required bool today}) =>
      '${today ? '今日' : '明日'}は温水器に回る日差しがわずかです。電力会社の電気を使います。';
  @override
  String stapVan(int n, int total) => 'ステップ$n/$total';
  @override
  String besparingKop(String amount) => '年間約$amount';
  @override
  String get besparingModelKort =>
      '2027年以降、洗濯機・食器洗い機・衣類乾燥機を自宅の太陽光で動かした場合'
      '（平均的な世帯）。';
  @override
  String get besparingModelExtra =>
      '電気温水器や電気自動車があれば、年間40⁠–⁠370ユーロになることもあります。';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      '洗濯機・食器洗い機・衣類乾燥機で、年間約${kwh}kWhを日の当たる時間に'
      '移せます。自家消費する1kWhは、売電する1kWhより約$gap高い価値があります。';
  @override
  String get besparingAlgemeenExtra => '電気温水器や電気自動車があれば、さらに大きくなります。';
  @override
  String get wattPerPaneelKort => 'パネル1枚あたりのワット数（見積書に記載、例：430）';
  @override
  String get codeGekopieerd => 'コードをコピーしました。';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "ウィジェットは製品版の機能です。";
  @override
  String get beurtenVolledig =>
      "運転の記録は製品版の機能です。";
  @override
  String get autoBoilerVolledig =>
      "車と温水器は製品版の機能です。";
  @override
  String proefEinde(String dag, String tijd) =>
      "無料体験の終了：$dag $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde。その後、通知は届きません。";
  @override
  String get meldingenVolledig => '通知は製品版の機能です。';
  @override
  String panelenNaar(bool north) => north
      ? 'この地域では一般的なとおり、パネルを北向きにしました。'
      : 'この地域では一般的なとおり、パネルを南向きにしました。';
  @override
  String avondmeldingAan(String hhmm) => '夜の通知をオンにしました（$hhmm）。';
  @override
  String gisterenOm(String tijd) => '昨日$tijd';

  @override
  String get wasmachine => '洗濯機';
  @override
  String get vaatwasser => '食器洗い機';
  @override
  String get wasdroger => '衣類乾燥機';

  @override
  String eindtijd(String tijd) => '終了時刻を$tijdに設定';
  @override
  String startOm(String tijd) => '$tijdにスタート';
  @override
  String get momentVoorbij => '太陽光で1回まるごと運転するには遅すぎます。';
  @override
  String get zetNuAan => '今すぐスタート';
  @override
  String get geenApparaten => 'プランに入れる家電を「$instellingen → $grpApparaten」で選んでください。';
  @override
  String get drogerNaThuiskomst =>
      '衣類乾燥機は誰かが在宅のときだけプランに入れます。設定では、いちばん日が差す時間帯は誰も在宅していません。';
  @override
  String get alleenAlsThuis =>
      'これらの家電は誰かが在宅のときだけプランに入れます。設定では、いちばん日が差す時間帯は誰も在宅していません。';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'タイマーで設定できる範囲を超えています。明日の$tijd以降にセットしてください。'
      : 'タイマーで設定できる範囲を超えています。$tijd以降にセットしてください。';
  @override
  String get timerMorgenochtend => 'タイマーで設定できる範囲を超えています。明日の朝にセットしてください。';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return '$h時間';
    if (h == 0) return '30分';
    return '$h.5時間';
  }

  @override
  String urenKort(int h) => '$h時間';
  @override
  String decimal(double v, {int digits = 1}) => fixedDigits(v, digits);

  @override
  String get welkomTitel => '家電を動かすいちばん良い時間';
  @override
  String get welkomUitleg =>
      "朝、タイマーを何時間後にセットすればよいかがアプリでわかります。太陽光パネルがあれば、晴れた日は家電が自宅のパネルの電気で動きます。安い時間帯がある場合は、それもお知らせします。";
  @override
  String get welkomAutoBoiler => "電気自動車や温水器にも使えます。";
  @override
  String get besparingModel =>
      '2027年以降、太陽光パネルのある平均的な世帯が、洗濯機・食器洗い機・衣類乾燥機を'
      '自宅の太陽光で動かすと、年間約10⁠–⁠70ユーロの節約になると見込まれます。'
      '電気温水器や電気自動車があれば、年間40⁠–⁠370ユーロになることもあります。';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      '洗濯機・食器洗い機・衣類乾燥機で、年間約50⁠–⁠220kWhを日の当たる時間に'
      '移せます。自家消費する1kWhは、売電する1kWhより約$gap高い価値があります。'
      '年間でおよそ$perYearです。電気温水器や電気自動車があれば、さらに大きくなります。';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    Currency.eur => '$amountユーロ',
    Currency.chf => '$amountスイスフラン',
    Currency.gbp => '$amountポンド',
    Currency.dkk => '$amountデンマーク・クローネ',
  };
  @override
  String moneyIso(String iso, String amount) =>
      iso == 'JPY'
          ? '${groupThousands(amount)}円'
          : super.moneyIso(iso, amount);
  @override
  String get besparingZonderBedrag =>
      '洗濯機・食器洗い機・衣類乾燥機で、年間約50⁠–⁠220kWhを日の当たる時間に'
      '移せます。どれだけ節約できるかは、電気の購入単価と売電単価の差によって決まります。';
  @override
  String besparingOudeRegeling(String scheme) =>
      '$schemeでは、売電した電気が購入した電気と相殺されます。そのため制度が終わるまでは、'
      '太陽光の時間に動かしても電気代はあまり下がりません。';
  @override
  String oudeRegelingVraag(String scheme) => '旧制度（$scheme）をまだ利用していますか？';
  @override
  String get oudeRegelingUitleg => "新しい設備はもう加入できません。あなたの設備がまだ対象なら、オンにするとアプリが計算に入れます。";
  @override
  String get oudeRegelingAlleenGeld =>
      'オン：この制度では時間帯で電気代はほとんど変わらないため、お金のアドバイスは表示しません。太陽の時間帯はそのまま表示します。';
  @override
  String get land => '国';
  @override
  String get plaats => '地域';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'オランダ',
    Country.be => 'ベルギー',
    Country.de => 'ドイツ',
    Country.at => 'オーストリア',
    Country.ch => 'スイス',
    Country.li => 'リヒテンシュタイン',
    Country.lu => 'ルクセンブルク',
    Country.gb => 'イギリス',
    Country.fr => 'フランス',
    Country.dk => 'デンマーク',
    Country.world => 'その他の国',
  };

  @override
  String get stap1Titel => 'パネルはどこにありますか？';
  @override
  String get stap1Uitleg => "天気と、お住まいの地域の電気料金のために使います。住所もGPSも不要です。お近くの町で十分です。";
  @override
  String get weerdataKort => '天気：DWD（CC BY 4.0）、SunMomentが太陽光発電量に換算。';
  @override
  String get opbrengstLink => '予想は合っていますか？昨日の発電量を入力';
  @override
  String get ritmeVraag => '通知の頻度は？';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => '週に約2回',
        NudgeRhythm.some => '週に約3回',
        NudgeRhythm.every => '晴れの日は毎日',
      };
  @override
  String get ritmeUitleg => 'この先数日のうち、いちばん晴れる日をアプリが選びます。1回の通知ですべての家電をお知らせします。';
  @override
  String get meldingSub => 'いちばん晴れる日に。';
  @override
  String startRond(String tijd) => '$tijd頃に開始';
  @override
  String get thuiskomVraag => 'ふだん誰かが帰宅するのは何時頃ですか？';
  @override
  String get thuiskomWisselt => '日によって違う';
  @override
  String get thuiskomAnderUur => '別の時間…';
  @override
  String get thuiskomUitleg =>
      'そうすれば、帰宅するころには、日差しのあるうちに洗濯が終わっています。衣類乾燥機は誰かが在宅のときだけ動かします。';
  @override
  String proefNog(int days) => '無料体験：残り$days日';
  @override
  String proefEindigtOm(String tijd) =>
      "無料体験：本日$tijdに終了";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "無料体験：明日$tijdに終了";
  @override
  String get proefVoorbijTitel => '無料体験期間が終了しました';
  @override
  String koopKnop(String? price) => price == null ? '購入' : '$priceで購入';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "購入済みですか？購入を復元";
  @override
  String get gekocht => '購入が完了しました。ご支援ありがとうございます。';
  @override
  String get koopMislukt => '購入できませんでした。しばらくしてからもう一度お試しください。';
  @override
  String get koopWacht => 'お支払いを処理中です。しばらく時間がかかることがあります。';
  @override
  String get winkelWeg =>
      '現在Playストアに接続できません。Playストアを開いてログインしているか確かめ、もう一度お試しください。';
  @override
  String get geenAankoop => "このGoogleアカウントで購入が見つかりませんでした。別のアカウントで購入しましたか？Playストアでそのアカウントを選んで、もう一度タップしてください。";
  @override
  String get huisTitel => '家族';
  @override
  String get huisUitleg =>
      '家族のスマートフォンをつなげると、週のカードに太陽光で運転した全員の回数がまとめて表示され、ほかの人がすでにスタートした家電もわかります。すべて暗号化されており、私たちには読めません。';
  @override
  String get huisStart => '自分のコードを表示';
  @override
  String get huisCodeUitleg =>
      'このコードをもう1台のスマートフォンに送り、そちらで「設定」→「アプリ」→「家族」→「コードを持っている」から入力してください。ほかの人には教えないでください。コードを知っている人は誰でも、場所や設定を見たり、共有している内容を変更したりできます。';
  @override
  String get huisCodeDelen => 'コードを共有';
  @override
  String get huisHebCode => 'コードを持っている';
  @override
  String get huisCodeVeld => '家族から届いたコード';
  @override
  String get huisCodeFout =>
      'このコードは正しくありません。「$huisScan」をタップして、もう1台のスマートフォンのQRコードを読み取ってください。または、コード全体をコピーして「$huisPlakken」をタップしてください。';
  @override
  String get huisCodeEigen =>
      'これはこのスマートフォン自身のコードです。もう一方のスマートフォンのコードを入力してください。';
  @override
  String get huisKoppelenMislukt =>
      '接続できませんでした。インターネット接続を確認して、もう一度お試しください。';
  @override
  String get huisGeenCodeOpKlembord =>
      'クリップボードに家族のコードがありません。コード全体をコピーして、もう一度貼り付けてください。';
  @override
  String get huisBezigBijwerken =>
      '更新中…';
  @override
  String get huisPlakken => '貼り付け';
  @override
  String get huisKoppelen => 'つなげる';
  @override
  String get huisWelGekoppeld => 'つながりました。';
  @override
  String get huisOntkoppelen => '解除';
  @override
  String get huisOntkoppelenVraag =>
      'つながりを解除しますか？ほかのスマートフォンから、このスマートフォンの運転記録が見えなくなります。すでに届いた記録は残ります。';
  @override
  String get huisNietGekoppeld => '未接続';
  @override
  String get huisBerichtOnderwerp => 'SunMoment：接続コード';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'まだつながっていません。もう1台のスマートフォンにコードを送ってください。'
      : 'ほかの$others台とつながっています';
  @override
  String huisLaatst(String when) => '最終更新：$when';
  @override
  String huisBericht(String code) =>
      '私のSunMomentとつなげてください：「設定」→「アプリ」→「家族」→「コードを持っている」。このコードはほかの人には教えないでください。\n\n$code';
  @override
  String zonweekSamen(int runs) => '家族で今週$runs回、自宅の太陽光で運転';
  @override
  String get widgetProefVoorbij => '無料体験終了 · SunMomentを開く';
  @override
  String get volledigTitel => 'SunMoment製品版';
  @override
  String get eenmalig => '買い切り（1回払い）。サブスクリプションではありません。';
  @override
  String get geenPlaatsGevonden => '地域が見つかりません。近くの大きな町でお試しください。';
  @override
  String get schattingBewolking =>
      'この地域には日射の観測データがありません。雲の量から日差しを推定しているため、精度は低めです。';
  @override
  String get aantalPanelen => 'パネルの枚数';
  @override
  String veld(String label, String value) => '$label：$value';
  @override
  String wp(int watts) => '${watts}Wp';
  @override
  String get richting => 'パネルはどちら向きですか？';
  @override
  List<String> get compass => const [
    '北',
    '北東',
    '東',
    '南東',
    '南',
    '南西',
    '西',
    '北西',
  ];
  @override
  List<String> get compassLong => const [
    '北向き',
    '北東向き',
    '東向き',
    '南東向き',
    '南向き',
    '南西向き',
    '西向き',
    '北西向き',
  ];
  @override
  String get tweedeKant => 'もう一方の面はどちら向きですか？';
  @override
  String get meerDakvlakken => '複数の向きにパネルがある';
  @override
  String get meerDakvlakkenUitleg => 'たとえば東と西、または陸屋根と傾斜屋根。';
  @override
  String dakvlak(int n) => '屋根面$n';
  @override
  String get dakvlakToevoegen => '屋根面を追加';
  @override
  String get dakvlakWeghalen => '屋根面を削除';
  @override
  String get weergave => '表示';
  @override
  String get themaSysteem => 'スマートフォンの設定に合わせる';
  @override
  String get themaLicht => 'ライト';
  @override
  String get themaDonker => 'ダーク';
  @override
  String get verdelingVraag => 'それぞれの面に何枚ありますか？';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1：$n1枚 · $kant2：$n2枚';
  @override
  String get soortDak => '屋根の種類';
  @override
  String get dakSchuin => '傾斜屋根（約35°）';
  @override
  String get dakPlat => '陸屋根（約12°）';
  @override
  String get dakSteil => '急勾配（約45°）';
  @override
  String get jaarOpbrengst =>
      '入力すると、お使いのパネルに合わせてより正確に計算します。昨年の発電量は何kWhでしたか？パワコンのアプリで確認できます。';
  @override
  String get jaarOpbrengstKort => '昨年の発電量（任意）';
  @override
  String get jaarOpbrengstFout => '整数で入力してください（例：3500）。';
  @override
  String get jaarOpbrengstVreemd =>
      'このパネルにしては珍しい数値です。ゼロの数を確認してください。';
  @override
  String get batterijVraag => '太陽光用の蓄電池はありますか？';
  @override
  String get batterijNee => 'なし';
  @override
  String get batterijThuis => '家庭用蓄電池';
  @override
  String get batterijStekker => 'プラグイン型蓄電池';
  @override
  String get batterijStekkerUitleg => '両方ある場合は、両方を選んでください。';
  @override
  String get stap3Titel => '太陽光で動かす家電は？';
  @override
  String get timerVraag => '洗濯機のタイマーはどのタイプですか？';
  @override
  String get timerVraagVaatwasser => '食器洗い機のタイマーはどのタイプですか？';
  @override
  String get zelfdeTimerVaatwasser => '食器洗い機も洗濯機と同じタイマー';
  @override
  String get timerVraagDroger => '衣類乾燥機のタイマーはどのタイプですか？';
  @override
  String get zelfdeTimerDroger => '衣類乾燥機も洗濯機と同じタイマー';
  @override
  String get eigenApparaatToevoegen => '家電を追加';
  @override
  String get eigenApparaatAanpassen => '追加した家電';
  @override
  String get eigenVoorbeelden => 'かんたん選択：';
  @override
  String get eigenNaam => '名前';
  @override
  String get eigenNaamHint => '例：ホームベーカリー';
  @override
  String get eigenVermogen => '消費電力は何ワットですか？家電のラベルをご覧ください。';
  @override
  String get eigenDuur => '運転時間は？';
  @override
  String get eigenPiekDuur => '電力を多く使う部分はどのくらい続きますか？';
  @override
  String get eigenPiekVraag => 'いちばん電気を使うのはいつですか？';
  @override
  String get eigenPiekGelijk => 'ずっとほぼ同じ';
  @override
  String get eigenPiekBegin => '主に最初（温めるとき）';
  @override
  String get eigenTimerVraag => 'タイマーはどのタイプですか？';
  @override
  String get eigenWegVraag => '誰もいないときに動かしても大丈夫ですか？';
  @override
  String get eigenNietVoor =>
      '暖房器具、コンロ、フライヤー、アイロンには使わないでください。これらは、そばに人がいないときに動かさないでください。';
  @override
  String get weghalen => '削除';
  @override
  String get wijzigingenBewaren => '変更を保存しますか？';
  @override
  String get weggooien => '破棄';
  @override
  String get voorbeeldEbike => '電動自転車のバッテリー';
  @override
  String get voorbeeldOntvochtiger => '除湿機';
  @override
  String watt(int w) =>
      '${w >= 1000 ? '${w ~/ 1000},${(w % 1000).toString().padLeft(3, '0')}' : w}W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m分';
    return m == 0 ? '$h時間' : '$h時間$m分';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m分';
    return m == 0 ? '$h時間' : '$h時間$m分';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => '…時間後に終了';
  @override
  String get timerStartOver => '…時間後に開始';
  @override
  String get timerEindtijd => clockTexts('終了時刻（例：14:00に終了）');
  @override
  String get timerGeen => 'タイマーなし';
  @override
  String get timerBereik => 'タイマーは最長で何時間先まで設定できますか？';
  @override
  String get thuisVraag => '日中、家電のスイッチを入れられる人はふだん家にいますか？';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'はい：アプリが家電ごとに一日でいちばん日が差す時間を選びます。'
          'ご自身でスイッチを入れるか、タイマーを使ってください。衣類乾燥機も日中に動かせます。'
      : 'いいえ：洗濯機と食器洗い機にはタイマー設定をお知らせするので、外出中も日差しの中で'
          '動きます。衣類乾燥機は在宅するまで待ちます。運転中は家にいるほうが安全だからです。'
          '夜の通知で、前の晩にタイマーの設定がわかります。';
  @override
  String get infoStekkerTitel => 'プラグイン型ソーラーとは？';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'プラグイン型（ベランダ）ソーラーは、ご自身でコンセントに差し込む数枚のパネルです。'
      '${general ? '何ワットまで認められるかは国によって異なります。' : '合計で最大${watts}Wまで出力できます。'}\n\n'
      '「$omvormerVraag」で、セットの出力を何ワットまでにするか選んでください。'
      '屋根にもパネルがある場合、これはプラグイン型パネルだけに適用され、屋根には適用されません。';
  @override
  String get infoBatterijTitel => '家庭用蓄電池？プラグイン型蓄電池？';
  @override
  String get infoBatterij =>
      '家庭用蓄電池：施工業者が配線する大きな蓄電池です（多くは5〜15kWh）。'
      '日中の太陽光の電気を多くためられます。\n\n'
      'プラグイン型蓄電池：ご自身でコンセントにつなぐ小さめの蓄電池です（多くは1〜3kWh）。'
      '出力はふつう最大800Wです。何ワットまで認められるかは国によって異なります。\n\n'
      '両方持つこともできます。その場合は両方を選んでください。\n\n'
      'アプリにとっての違いは？家庭用蓄電池があれば、時間帯はそれほど重要ではありません。'
      '余った電気は蓄電池にためられます。プラグイン型蓄電池だけなら、時間帯を選ぶ価値は'
      'まだあります。食器洗い機や衣類乾燥機は、お湯や温風をつくるとき、蓄電池の出力より多くの電気を使うからです。\n\n'
      '停電のときは？バックアップ用の接続で設置された蓄電池だけが家に電気を送れます。施工業者に確認してください。';
  @override
  String get infoThuisTitel => 'なぜこの質問を？';
  @override
  String get infoThuis =>
      '答えによってプランが次のように変わります。\n\n'
      '• はい：アプリが家電ごとにいちばん日が差す時間を選びます。'
      'ご自身でスイッチを入れるか、タイマーを使ってください。\n\n'
      '• いいえ：洗濯機と食器洗い機にはタイマー設定をお知らせするので、外出中も日差しの中で'
      '動きます。衣類乾燥機は在宅中だけプランに入れます。そのほうが安全だからです。'
      '夜の通知で、前の晩にタイマーの設定がわかります。\n\n'
      '• 日中は冷蔵庫やルーターなどの家電も太陽の電気を使います。'
      'そのぶん洗濯機に回せる電気が減ります。'
      '誰かが在宅していると、この使用量は多くなります。アプリは在宅時に約400W、不在時に約250Wとして計算します。'
      'そのため在宅時は、少し慎重に計画します。';
  @override
  String get auto2Vraag => "自宅で2台目の電気自動車も充電しますか？";
  @override
  String get auto2ThuisVraag => "2台目の車が日中家にあるのはいつですか？";
  @override
  String get auto2Uitleg =>
      "2台目の車には、1台目が充電している間に余る太陽光が回ります。安い時間帯と通知は1台目の車のものです。";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      '2台目の車：充電電流を${amps}Aに設定し、$fromから$toまで充電してください。太陽光から約${kwh}kWh。';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "2台目の車が家にある場合は、$from〜$toに${amps}Aで充電できます。";
  @override
  String auto2Niet({required bool today}) => today
      ? "2台目の車：今日は1台目のあとに残る太陽光が少なすぎます。"
      : "2台目の車：明日は1台目のあとに残る太陽光が少なすぎます。";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      '車：充電器か車のアプリで充電電流を${amps}Aに設定し、$fromから$toまで充電してください。太陽光から約${kwh}kWh。';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler ? '車と温水器' : (car ? '電気自動車' : '温水器');
  @override
  String get autoNiet => '車：今日は日差しが十分に残っていません。都合のよいときに充電してください。';
  @override
  String get autoVoorbij => '車：今日の日差しは終わりました。都合のよいときに充電してください。';
  @override
  String get boilerVoet =>
      "冬にお湯が足りませんか？夜にもう1つ時間帯を追加してください。温水器は60°C未満に設定しないでください。";
  @override
  String get autoVraag => '自宅で電気自動車を充電していますか？';
  @override
  String get autoGeen => 'いいえ';
  @override
  String get auto1Fase => "はい、単相で充電";
  @override
  String get auto3Fasen => "はい、三相で充電（動力）";
  @override
  String get ampVraag => "車は1相あたり何アンペアで充電しますか？車と充電器のうち低いほうを選んでください。";
  @override
  String get boilerVraag =>
      'タイムスイッチ付きの温水器、または貯湯タンク付きのヒートポンプはありますか？';
  @override
  String get boilerGeen =>
      "いいえ、またはわからない";
  @override
  String get boilerElektrisch => '電気温水器';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      '電気ヒーター付き太陽熱温水器';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "エコキュートなどのヒートポンプ給湯機（沸き上げ時間を設定できるもの）";
  @override
  String get ja => 'はい';
  @override
  String get nee => 'いいえ';
  @override
  String get meldingKnop => '晴れの日に通知を受け取る';
  @override
  String get zonderMelding => 'プランを見る';
  @override
  String get verder => '次へ';
  @override
  String get terug => '戻る';
  @override
  String get klaar => '完了';

  @override
  String get instellingen => '設定';
  @override
  String get meldingen => '通知';
  @override
  String get ochtendmelding => '朝の通知';
  @override
  String get tijdOchtendmelding => '朝の通知の時刻';
  @override
  String get tijdAvondmelding => '夜の通知の時刻';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('16:00以降の時刻を選んでください。通知は深夜0時に消えます。その後はアプリで計画を確認できます。');
  @override
  String get avondmelding => '夜の通知：明日のプラン';
  @override
  String get privacyBronnen => 'プライバシーと出典';
  @override
  String get privacyTekst =>
      'アカウントは不要で、アプリから私たちが読めるデータが送られることはありません。私たちに届くのは、ご自身で送ったフィードバックだけです。\n\n天気については、スマートフォン自身が予報を取得します（ドイツ気象局DWDなどの気象機関のデータ）。予報はご自分の場所に合わせたもので、アプリはそれをご自宅の太陽光パネル、屋根、家電と組み合わせます。どの国でも、まずBunny.net（欧州の企業）上の独自の気象ファイルから取得します。お住まいの場所を守るため、スマートフォンはそこから広い地域の天気をまとめてダウンロードします。その中から、スマートフォン自身がご自分の場所（約10km四方のマス）の予報を選びます。そのため、誰にもお住まいの場所を知られることはなく、予報もその土地に合ったものになります。独自の気象ファイルから取得できない場合は、AndroidのスマートフォンがBright Skyに問い合わせます。その際アプリは、約10kmの範囲に丸めた位置を送ります。インターネット上のあらゆる通信と同じく、問い合わせ先の気象サービスにはIPアドレスが見えます。\n\niPhoneやiPadでは、どの国でも、アプリはBunny.net上の独自の気象ファイルにだけ天気を問い合わせます。\n\n家族とつながない限り、設定はすべてスマートフォン内に保存されます。家族とつなげた場合、ご自身の運転記録は暗号化されて、Bunny.net上の小さなスクリプトを通ります。私たちには読めません。家族とつなげると、家の設定（場所、屋根、家電、契約など）も暗号化されて送られ、家族がボタン一つで引き継げます。私たちには読めません。今日「もう済んだ」にした家電も一緒に送られます。これが節約として数えられることはありません。\n\n市場連動型の料金の場合、スマートフォンはBunny.netからお住まいの価格エリアの価格ファイルも取得します。オーストラリア（西オーストラリア州と北部準州を除く）では、お住まいのNEM地域のファイルです。デンマークで送配電会社を選ぶと、その料金ファイルも取得します。お住まいの場所は送られません。Androidを含め、どの通信でも、ほかのウェブサイトと同じく、サービスにはIPアドレスが見えます。';
  @override
  String get privacyTekstKoppelen =>
      "メーター、パワコン、蓄電池をつなぐと、スマートフォンはアプリを開いている間だけそれを読み取ります。たいていはご自宅のWi-Fiで直接、一部のメーカーではご自身がそこで作ったキーを使ってメーカーのサービス経由です。そのキーはそのメーカーにだけ送られ、私たちには送られません。家族ともつないでいる場合、機器のアドレス（キーなし）と測定値は暗号化されて送られます。";
  @override
  String get privacyVerklaring => 'プライバシーポリシー全文';
  @override
  String get ossLicenties => 'オープンソースライセンス';
  @override
  String get weerdataLicentie => '気象データのライセンス（CC BY 4.0）';
  @override
  String get meldingenGeweigerd => 'SunMomentの通知がオフになっています。アプリの設定でオンにしてください。';

  @override
  String klaarRond(String tijd) => '帰宅する$tijd頃に終了';

  @override
  String get gedaan => 'スタート済み';
  @override
  String get widgetMeerApparaten => 'ほかの家電';
  @override
  String mijlpaal(int n) => '節目：自宅の太陽光で$n回目の運転です。';
  @override
  String zonweek(int n) =>
      n == 0 ? '今週はまだ自宅の太陽光で運転していません' : '今週$n回、自宅の太陽光で運転';
  @override
  String get huisVol =>
      'この家族は満員です（スマートフォン8台まで）。解除していない古いスマートフォンは90日間数えられます。待たずに済ませるには、「$huisNieuweCode」をタップして、新しいコードを家族に送ってください。';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "支払いが難しいですか？無料で使えます";
  @override
  String get gratisVragenTitel =>
      "SunMomentを無料で使う";
  @override
  String get gratisVragenUitleg =>
      "お金に余裕がない時期でも、だれもが自宅の太陽光や安い時間帯を上手に使えるべきだと、私たちは考えています。自宅の太陽光でつくった電気を自分で使えば、その分を電力網から取らずにすみます。だからSunMomentは無料でも使えます。理由をお尋ねすることはありません。このスマートフォンですべての機能をお使いいただけます。";
  @override
  String get gratisVragenUitleg2 =>
      "あとで余裕ができたら、いつでも「$instellingen → $volledigTitel」で購入したりチップを贈ったりできます。そうすれば、支払うのが難しいほかの方の助けにもなります。";
  @override
  String get gratisVragenJa =>
      "無料で使う";
  @override
  String get gratisGekozen =>
      "SunMomentを無料で使っています。ご参加いただき、ありがとうございます。";
  @override
  String get gratisGekozenKort =>
      "SunMomentを無料で使っています。";
  @override
  String get tochKopen =>
      "やっぱり購入する";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "SunMomentを今、購入できますか？";
  @override
  String get gratisVraagTekst =>
      "しばらくSunMomentを無料で使っています。今なら支払えますか？一度の購入で、アプリの継続と、支払えない人たちを支えることができます。このまま無料で使い続けても大丈夫です。その場合、何も変わりません。";
  @override
  String get gratisDoorgaan =>
      "無料で続ける";
  @override
  String get nietMeerVragen =>
      "今後表示しない";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "天気：KNMI";
  @override
  String get weerKortKnmiDwd =>
      "天気：KNMIとドイツ気象局（DWD）";
  @override
  String get knmiBron => "出典：KNMI、CC BY 4.0、加工あり";
  @override
  String bronBewerkt(String bron) =>
      "出典：$bron、加工あり";
  @override
  String weerKortVan(String namen) => '天気：$namen';
  @override
  String get dmiBron => "出典：DMI、CC BY 4.0、加工あり";
  @override
  String get ecmwfBron =>
      'このサービスは、European Centre for Medium-Range Weather Forecasts（ECMWF）のデータと製品に基づいています。出典：www.ecmwf.int、ライセンスCC BY 4.0、SunMomentが加工。ECMWFは、データの誤りや欠落、その利用可能性、またはその利用によって生じた損害について一切責任を負いません。';
  @override
  String get noaaBron => "出典：NOAA（HRRR）、加工あり";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "メーカーを選んでください";
  @override
  String get koppelMerkNietInProef =>
      "このメーカーは今回の試験の対象外です。アプリは読み取りません。ここで接続を解除してください。";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMomentはこのメーカーを遠隔で一時的に停止しました。アプリは今この機器を読み取りません。メーカーが再び有効になると自動的に再開します。何もする必要はありません。";
  @override
  String get koppelNieuwereVersie =>
      "これらの接続はアプリの新しいバージョンで作られたものです。変更するにはアプリを更新してください。";
  @override
  String get koppelModbusWaarschuwing =>
      "Modbusをオンにする前にお読みください。Modbusにはパスワードがありません。オンの間は、家のネットワークにあるどの機器でも、来客の機器や感染した機器でも、パワコンを読み取ることができ、多くの機種では設定を変えることもできます。機器に「読み取り専用」があれば選んでください。ルーターでこの機器へのポートを開けないでください。充電器やエネルギー管理システムがすでにModbusを使っている場合は、先に施工業者に相談してください。接続を使わなくなったらModbusをオフに戻してください。SunMomentで接続を解除してもオフにはなりません。迷ったら？オフのままにしてください。アプリは接続なしでも使えます。";
  @override
  String get koppelModbusZelfAan =>
      "自分でオンにする";
  @override
  String get koppelModbusUit =>
      "使わなくなったら、機器のModbusをオフに戻してください。";
  @override
  String get koppelTesterMededeling =>
      "試験版をテストしています。このメーカーはまだ実機で確認していません。アプリは測定値を読み取るだけで、設定は送りません。機器で何かをオンにする必要がある場合は、まずその手順の注意をお読みください。残しておきたくなければ、テストの後でオフに戻してください。このテストのためにパスワードをオフにしないでください。うまくいかないときや迷ったときは、やめてメールでご連絡ください。参加は無料で任意です。いつでもやめられます。";
  @override
  String get koppelVerslagUitleg =>
      "「テストレポートを送る」で、Gala Appsにメーカー、機種、ファームウェア、ポート、丸めた測定値を送ります。IPアドレスとシリアル番号は含まれません。送信に使った名前とメールアドレスまたは電話番号も私たちに見えます。接続の改善と、そのメーカーが実機で動くことの記録に使います。メッセージは遅くとも12か月後に削除し、レポートは名前とアドレスを除いて保管します。送信は任意で、送信することで同意したことになります。撤回や削除はメールでご連絡ください。";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "お使いのメーカーでの呼び方";
  @override
  String get timerMerkIntro =>
      "私たちが読んだ取扱説明書からの情報です。メーカーをタップしてください。";
  @override
  String timerMerkNaam(String naam) =>
      "取扱説明書では「$naam」と呼ばれています。";
  @override
  String timerMerkKies(String keuze) =>
      "アプリでは「$keuze」を選んでください。";
  @override
  String get timerMerkStapHalf =>
      "この機種は30分単位で設定します。";
  @override
  String get timerMerkStapUur =>
      "この機種は1時間単位で設定します。";
  @override
  String timerMerkMax(String uren) =>
      "最大$uren先まで設定できます。";
  @override
  String timerMerkMin(String uren) =>
      "最短は$urenです。";
  @override
  String get timerMerkBron =>
      "これはメーカーの取扱説明書またはサポートページによるものです。別の機種では異なる場合があります。その場合は、お使いの機械の取扱説明書をご覧ください。";
  @override
  String get timerHulpMerkNiet =>
      "お使いのメーカーがありませんか？呼び方はメーカーによって違います。機械の取扱説明書をご覧ください。";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "家に誰かいるときだけ";
  @override
  String get thuisAlleenUit =>
      "留守中でもタイマーで動かせます。";
  @override
  String get thuisAlleenAan =>
      "家に誰かいるときだけ計画します。留守の日は、帰宅するまで待ちます。";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name：お出かけの直前にスタート。太陽：${approxPercent(pct)}（帰宅後は${approxPercent(later)}）。この家電で安全な場合だけにしてください。";
  @override
  String zodraThuis(String name) =>
      "$name：帰宅したらすぐにスタート。遅くなるほど日差しは弱くなります。";
  @override
  String get avondMaaktNietUit =>
      "帰宅するころには、太陽はほとんど沈んでいます。その後は、何時にスタートしても変わりません。";
  @override
  String get eerderWegHint =>
      "もっと早く家を出ますか？通知の時刻を早めてください。";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names：今日は日中、家に誰もいません。"
      : "$names：明日は日中、家に誰もいません。";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "明日は誰かが家にいて、日差しも見込まれます。"
      : "${weekdagLang(weekday)}は誰かが家にいて、日差しも見込まれます。";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "「$tegel」では、毎週${weekdagLang(weekday)}の日中は誰かが家にいることになっています。";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "週末は家にいますか？「$tegel」で設定してください。その日は衣類乾燥機も計画します。"
      : "週末は家にいますか？「$tegel」で設定してください。その日は、誰かが家にいるのを待つものも計画します。";
  @override
  String get weekendInstellen => "週末を設定";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "プラグイン型蓄電池は$tijd頃満充電になります。そのあとに使う家電は、本来なら電力網へ流れる太陽光の電気で動きます。";
  @override
  String accuStekkerAanname(String? kw) =>
      "アプリが決めた値：プラグイン型蓄電池は${kw == null ? '' : '最大${kw}kWで充放電し、'}家で電気が必要なときに供給します。いつも同じ量を出す機種なら、満充電のあとの時間がさらに大切です。";
  @override
  String get accuStekkerGrootteVraag =>
      "プラグイン型蓄電池の容量は？";
  @override
  String get accuStekkerZonderGrootte =>
      "容量がないと、アプリはいつ満充電になるかを言えません。容量は蓄電池のアプリか取扱説明書に載っています。";
  @override
  String get accuStekkerHint =>
      "容量を入力すると、いつ満充電になるかをアプリがお知らせします。";
  @override
  String stekkerNietGerekend(String waar) =>
      "プラグイン型蓄電池なしで計算しているため、ここには金額を表示しません。$waarで容量を入力してください。";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "プラグイン型蓄電池がある場合、節約として数えるのは、ふつうの時間（$van〜$totの開始）に運転した場合とくらべて、電力網から買う電気が減った分です。蓄電池も含めて30分単位で計算します。";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "晴れた日は、自宅の太陽光が使える時間と安い時間帯が、たいてい昼頃に重なります。そのため、このプランは市場連動型の契約でも役に立ちます。";
  @override
  String voorproefGeld(String money) =>
      "あなたの料金では、年に${approx(money)}の価値になります。";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "あなたの料金では、$year年から年に${approx(money)}の価値になります。";
  @override
  String get voorproefZonderKosten =>
      "売電手数料を払っていますか？入力すると、アプリが計算に含めます。";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      '5日のうち4日は、パネルの発電量と予想の差が${percent(pct)}以内でした。入力された$dagen日分からわかります。';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? '自宅で電気自動車を充電していますか？温水器はありますか？どちらも電気をたくさん使います。アプリはそのいちばん安い時間帯もお知らせします。'
      : boiler
      ? '自宅で電気自動車を充電していますか？温水器はありますか？どちらも電気をたくさん使います。アプリはそれも太陽に合わせて計画します。'
      : '自宅で電気自動車を充電していますか？充電がいちばん安い時間もアプリがお知らせします。';
  @override
  String get grootTijdschakelaar =>
      '時間の設定は一度だけです。この時間はこの先数週間使えます。';
  @override
  String kanAltijdBij(String group) =>
      '$instellingen → $groupでいつでも変更できます。';
  @override
  String autoOchtend(String from, String to, int amps) =>
      '車：$fromから$toまで${amps}Aで充電できます。';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => '今日のプランを読み込んでいます…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "画面を下に引くと、もう一度試せます。";
  @override
  String get verouderdOnlineVervolg =>
      "操作は不要です。新しい予報は自動で届きます。それまでは計画の精度が下がります。";
  @override
  String get instellingenOnleesbaarTitel =>
      "設定を読み込めません";
  @override
  String get instellingenOnleesbaarTekst =>
      "今は設定を読み込めません。もう一度お試しください。うまくいかない場合は、アプリを設定し直してください。レポートを送っていただくこともできます。";
  @override
  String get opnieuwInstellen =>
      "設定し直す";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'コルシカ島はまだ対象外です。電力網に送り返す電気のルールが、フランス本土とは異なります。';
  @override
  String get tariefBandUitleg =>
      '節約額は、この料金ではなく、上の安い時間帯の料金で計算します。';
  @override
  String get tariefBandLeeg =>
      '上に安い時間帯と高い時間帯の料金を入力してください。';
  @override
  String get tariefUurUitleg =>
      '1kWhあたりの平均の支払額で、税金と付加価値税を含みます。市場価格に上乗せされる分だけではありません。';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "$jaar年まではネットメータリングを利用していました。その間の分は売電手数料の分だけ数えます。"
      : "$jaar年まではネットメータリングを利用していました。その間の分はお金としては数えません。";
  @override
  String get koopPuntAuto => "安い時間帯での車の充電";
  @override
  String get koopPuntKlein => "太陽光の電気で充電や小さな機器をまかなえる時間";
  @override
  String get proefNietGestartKort => "無料体験はまだ始まっていません";
  @override
  String get proefWachtGoedkeuring =>
      "無料体験は承認を待っています。お子さまのアカウントですか？その場合は、保護者がご自身の機器で先に承認する必要があります。料金はかかりません。";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "${isToday ? "今日" : "明日"}の$van〜$totは市場価格がマイナスです。それでも、その時間は託送料金が高いため、ほかの時間のほうが安くなります。";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "市場価格は今マイナスです（$totまで）。それでも、その時間は託送料金が高いため、ほかの時間のほうが安くなります。";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "ドイツでは${isToday ? "今日" : "明日"}の$uren、市場価格がマイナスになります。";
  @override
  String get deMeestalNl => "オランダでも、そのときはたいてい同じです。";
  @override
  String get deMeestalBe => "ベルギーでも、そのときはたいてい同じです。";
  @override
  String get deAdviesDynamisch =>
      "市場連動型の契約なら、その時間は売電しないほうがよいでしょう。必要ならパワコンのアプリでパワコンを止めてください。大きな家電はその時間に使いましょう。";
  @override
  String get deAdviesVast =>
      "固定価格やネットメータリングなら、何もする必要はありません。自宅の太陽光をそのまま使いましょう。";
  @override
  String deGoedkoopst(String uren) =>
      "ドイツの価格では、いちばん安い3時間は$urenです。たいていはあなたにとってもいちばん安い時間です。";
  @override
  String get deBron =>
      "ドイツの市場価格にもとづくもので、あなたの価格ではありません。出典：Energinet（energidataservice.dk）";
  @override
  String get deBronEigen =>
      "出典：ドイツの市場価格、Energinet（energidataservice.dk）";
  @override
  String get deKanOokAt =>
      "オーストリアでも、そのとき市場価格がマイナスになることがあります。";
  @override
  String get deKanOokCh =>
      "スイスでも、そのとき市場価格がマイナスになることがあります。";
  @override
  String get deKanOokCz =>
      "チェコでも、そのとき市場価格がマイナスになることがあります。";
  @override
  String get de51Nieuw =>
      "新しい設備は、この時間帯に送電した電気の対価を受け取れない場合があります。その時間は自家消費するか、蓄電してください。";
  @override
  String get de51Mogelijk =>
      "設備の運転開始は2025年2月25日以降ですか？その場合、この時間帯に送電した電気の対価を受け取れないことがあります。その時間は自家消費するか、蓄電してください。";
  @override
  String get deNieuwVraag =>
      "2025年2月25日以降に運転開始した設備";
  @override
  String get deNieuwUitleg =>
      "その場合、市場価格がマイナスの時間帯は送電した電気の対価を受け取れないことがあります。";
  @override
  String de60Voorstel(String watt) =>
      "提案：出力の60%、$watt。スマートメーターのない新しい設備は、多くの場合これ以上送電できません。異なる場合は変更してください。";
  @override
  String get deVanaf2027Vraag =>
      "2027年1月1日以降に運転開始した設備";
  @override
  String get deVanaf2027Uitleg =>
      "この場合、送電できるのは多くの場合、出力の60%ではなく50%までです。";
  @override
  String de50Voorstel(String watt) =>
      "提案：出力の50%、$watt。2027年以降に運転開始した設備は、制御装置付きのスマートメーターが付くまで、多くの場合これ以上送電できません。異なる場合は変更してください。";
  @override
  String de50VoorstelGroot(String watt) =>
      "提案：出力の50%、$watt。2027年以降に運転開始した20\u00A0kWp以上の設備は、スマートメーターがあっても、多くの場合これ以上送電できません。異なる場合は変更してください。";
  @override
  String get netUrenTitel =>
      "託送料金が安い時間帯（§ 14a、モジュール3）";
  @override
  String get netUrenUitleg =>
      "ヒートポンプ、EV充電器、家庭用蓄電池向けに、送配電会社の時間帯別の託送料金がありますか？一覧から送配電会社を選んでください。一覧にない場合は、その会社の料金表にある安い時間帯を入力してください。";
  @override
  String get netUrenOpRekening =>
      '電気の請求書で「Netzbetreiber」の欄を見てください。電力の契約先とは別の会社のことがあります。';
  @override
  String get netUrenZoek =>
      '会社名または地名で検索';
  @override
  String get netUrenOmgeving =>
      'お住まいの地域';
  @override
  String get netUrenAlle =>
      'すべての送配電会社';
  @override
  String netUrenVanafDag(String datum) =>
      "$datumから、託送料金が時間帯によって変わります。その後、アプリは安い時間帯に予定を立てます。";
  @override
  String get netUrenZelf =>
      'この会社の時間帯はアプリにありません。料金表を見て入力してください。';
  @override
  String get netUrenToevoegen =>
      "時間帯を追加";
  @override
  String get netUrenGeen =>
      "未入力";
  @override
  String get deAdviesEigenApp =>
      "ご自身の価格アプリを確認してください。そこでマイナスなら、売電しないほうがよいでしょう。";
  @override
  String get gbMeterOpGmt => 'メーターは一年中GMTのまま';
  @override
  String get gbWintertijdUren =>
      "一部のメーターは一年中、冬時間（GMT）のままです。その場合、夏は安い時間帯が時計の上で1時間遅く始まります。請求書を確認するか、電力会社にお問い合わせください。";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "蓄電池の充電が太陽光の発電に追いつきません。$tijd頃から太陽光の一部が電力網へ流れるので、家電を使うのによい時間です。";
  @override
  String get warmtepompBoilerSeizoen =>
      "給湯：この時期は日差しが足りません。ヒートポンプ給湯機はいつもの沸き上げ設定のままにしてください。";
  @override
  String get warmtepompBoilerVoet =>
      "ヒートポンプに、ときどきお湯を特に熱くするプログラム（細菌のレジオネラ対策）があれば、オンのままにしてください。";
  @override
  String get boilerBalkonDal =>
      "温水器：ベランダの太陽光パネルでは温水器には小さすぎます。安い時間帯に沸き上げてください。";
  @override
  String get boilerBalkonEenPrijs =>
      "温水器：ベランダの太陽光パネルでは温水器には小さすぎます。時間を変えても電気代は変わりません。";
  @override
  String get boilerBalkonNacht =>
      "温水器：ベランダの太陽光パネルでは温水器には小さすぎます。夜間に沸き上げてください。";
  @override
  String get uurEenheid => '時間';
  @override
  String get ogMeldingSchatting =>
      "これは推定です。バッテリーの残量はアプリにはわかりません。残量を確認して、アプリの「$vandaag → $ogStandKnop」に入力してください。";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? '今日の余り：大きな家電に${approxKwh(kwh)}。'
      : '明日の余り：大きな家電に${approxKwh(kwh)}。';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      '待てない場合：バッテリーの残量に気をつけてください。';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      '明日はいつ動かしても同じです';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "明日は蓄電池に太陽光がほとんど入りません。";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "契約に「ダイナミック」や「市場連動」とありますか？電力会社のアプリで1時間ごとの価格が見られますか？それなら「$contractUur」を選んでください。";
  @override
  String get contractUurWel =>
      "アプリは毎日お住まいの地域の1時間ごとの料金を取得し、家電を動かすのに一番安い時間を伝えます。";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "スマートフォンの時計がずれています。スマートフォンの設定で時刻を自動にすると、アプリの時刻が正しくなります。";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'ここ数日、夜の通知が$n回届きませんでした。電池を節約するため、スマートフォンがアプリを止めていることがよくあります。';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      '通知がオンのときに使えます（$grpMeldingenThuis）。';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd（機器の時計がまだ切り替わっていない場合は$oud）';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => '説明：$onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "この数値は以前の場所のものなので、ここでは計算に使いません。ここでのパネルの1年間の発電量がわかったら入力してください。";
  @override
  String get wegVervangVraag =>
      "この旅行はすでに予定されています。新しい予定に置き換えますか？";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "今はプランを作成できませんでした。インターネット接続の問題ではありません。もう一度お試しください。";
  @override
  String get autoNietMorgen =>
      "車：明日は充電できるほどの日差しがありません。都合のよいときに充電してください。";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "蓄電池：明日の夜${approxKwh(kwh)}${ochtend ? '、朝まで足ります' : tot == null ? '' : '、${approx(tot)}まで足ります'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name：明日の夜$tijdから、蓄電池の電気で";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      '明日は一日中、安い時間帯の料金が適用されます。時間を気にしなくて大丈夫です。';
  @override
  String get frSeizoenUren =>
      'フランスでは、安い時間帯が夏と冬で異なることがあります。季節が変わるとき（4月1日と11月1日）に請求書で確認してください。';
  @override
  String get landVraagPerioden =>
      '請求書に、P1・P2・P3で異なるkWh単価が載っていますか？';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => '今日$tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "昼夜別料金";
  @override
  String get tariefTijdvakken => "時間帯別料金";
  @override
  String get tariefNachtLaag => "深夜の超割安料金";
  @override
  String get tariefMiddag => "昼の割安時間";
  @override
  String get tariefNetUren => "時間帯別の託送料金";
  @override
  String get salderenNaam => "ネットメータリング";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'コードを使う';
  @override
  String get huisTeGroot =>
      '共有する内容が多すぎます。しばらくの間、このスマートフォンの新しい運転は家族に表示されません。後でもう一度お試しください。';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "$tijd時点で入力した残量：約${kwh}kWh。そこからはこの値で計算します。";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "$tijd時点の連携した蓄電池の残量：約${kwh}kWh。そこからはこの値で計算します。";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "家電を動かすいちばん良い時間は、自分の太陽光が使えるときか、安い時間帯です。"
          : zon
              ? "家電を動かすいちばん良い時間は、自分の太陽光が使えるときです。"
              : "家電を動かすいちばん良い時間は、安い時間帯です。";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "${dag}1回の洗濯で約${kwhDag}kWhの太陽光を使え、${isToday ? '今日' : '明日'}は約${kwhNu}kWhです。${isToday ? '今日' : '明日'}は家電に向いた日当たりのよい時間がありませんが、その日はありそうです。";
  @override
  String get regelNaVensterZon =>
      "一日でいちばん日が当たる時間には収まりません。そのあとも太陽が運転の大部分をまかないます。どれくらいかは上に表示しています。";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "いつ動かせばいい？";
  @override
  String get inAgendaBestand =>
      "カレンダーファイルとして共有";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'この比較は今の契約に少し有利です。アプリがこれらの運転を、その契約の安い時間帯にあえて入れたためです。';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => '時刻は自宅の時刻です。';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      '利用規約またはプライバシーポリシーが変更されました。$instellingen → $grpHulp → $privacyBronnenで確認できます。';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "安い時間帯を共有（印刷用など）";
  @override
  String get koelkastTitel =>
      "今後7日間の安い時間帯";
  @override
  String get koelkastVoet =>
      "電気契約の決まった時間帯です（SunMoment）。";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "今日の1時間ごとの料金がありません。インターネットを確認して、もう一度お試しください。";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "先に国を選んでください。";
  @override
  String get adStekkerTelt =>
      "プラグイン型パネルも含みます。";
  @override
  String get adPlaatsUitlegOffGrid =>
      "お住まいの地域の天気のために使います。住所もGPSも不要です。お近くの町で十分です。";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      '家電を動かしたら、「$timer」か「$aan」を押してください。ここに数えられます。';
  @override
  String get dagenWeerLanger =>
      '日がまた少しずつ長くなってきました。';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "この数値は以前のパネルのものなので、今は計算に使いません。今のパネルの1年間の発電量がわかったら入力してください。";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "以前の運転も、今の料金で計算しています。料金が変わると、この金額も変わります。";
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
      '家電は${isTomorrow ? '明日' : weekdagLang(weekday)}まで待ちましょう。'
      '$venster頃に日差しが増えます（${onzeker ? 'まだ不確か' : '予想'}）。';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      '${isToday ? 'この先数日' : 'あさって以降'}は、はっきり晴れる見込みは少なそうです。'
      '待てないなら、${isToday ? '今日' : '明日'}の$venster頃が'
      'いちばんのチャンスです（一部は自宅の太陽光）。';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) => '家電は${weekdagLang(weekday)}がおすすめ${onzeker ? '（まだ不確か）' : ''}';
  @override
  String weekTitelApparaten(int weekday) => '家電にいちばんよい日：${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      '保存できませんでした。スマートフォンの空き容量が不足していませんか？容量を空けて、もう一度お試しください。';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => '$vanから$totまで';
  @override
  String get zinTussen => '';
  @override
  String get zinPunt => '。';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "ありがとうございます。予報はこのままです。";
  @override
  String get terugbetaaldBewaard => "設定と記録はそのまま残ります。";
  @override
  String allesWissenBewaar(String knop) =>
      "元には戻せません。データを残したい場合は、先に「$knop」をタップしてください。";
  @override
  String allesWissenHuizen(String namen) =>
      "ほかの家も消えます：$namen。";
  @override
  String get allesWissenHuishouden =>
      "このスマートフォンは家族からも外れます。ほかの人の記録はそのまま残ります。";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "通知を引き続き受け取りますか？ここをタップするか、アプリを開いてください。そうしないと、通知は自動的に止まります。";
  @override
  String get laatsteVoorStilLente =>
      "その後の通知は、春に太陽が戻ってきたときの多くても1回だけです。";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "蓄電池は${percent(a)}と${percent(b)}です。";
  @override
  String get kanaalLopend =>
      "運転中";
  @override
  String get kanaalLopendUitleg =>
      "家電が動いている間、いつ終わるか";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naamは$tijd頃に終了";
  @override
  String get snelWanneerKort =>
      "いつ？";
  @override
  String get snelWanneerLang =>
      "洗濯機はいつ回せばいい？";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    '設定 → バッテリー → アプリ起動 → SunMoment →「自動的に管理」をオフにして、すべてのスイッチをオンにします。',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    '設定 → アプリ → SunMoment → アプリのバッテリー使用量 →「制限なし」を選びます。',
  ];
  @override
  List<String> get hulpRealme => const [
    '設定 → バッテリー → 省電力設定 → アプリのバッテリー管理 → SunMoment →「バックグラウンドアクティビティを許可」をオンにします。',
  ];
  @override
  List<String> get hulpVivo => const [
    'SunMomentのアイコンを長押し → アプリ情報 → バッテリー → バッテリーの最適化 →「最適化しない」を選びます。',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "できること";
  @override
  String get eenPrijsVergelijkUitleg =>
      "今の単価を、安い時間帯のあるプランと比べられます。自分の数字で計算します。";
  @override
  String get eenPrijsTipsUitleg =>
      "電気を減らす工夫です。出典つき。";
  @override
  String get eenPrijsBalkonUitleg =>
      "試算だけです。設定は変わりません。";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "このファイルを読み込めません。SunMomentが作ったファイル（sunmoment-….json）を選んでください。";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "日曜日：今週いちばんの洗濯日";
  @override
  String get weekKeuzeUitleg =>
      "日曜の夜に1回だけ通知します。はっきり晴れる日があるときだけです。";
  @override
  String get kanaalOverzicht =>
      "まとめ";
  @override
  String get kanaalOverzichtUitleg =>
      "日曜の夜に今週いちばんの洗濯日を、毎月1日に先月の自宅の太陽光での運転をお知らせします";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "昨日：予想$verwacht、実際$echt。";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "昨日の予想は$verwachtでした。パネルが実際にどれだけ発電したかは、アプリにはわかりません。";
  @override
  String get recordSindsBegin =>
      "予報では、使い始めてからいちばん晴れる日です。";
  @override
  String recordSinds(String datum) =>
      "予報では、$datum以来いちばん晴れる日です。";
  @override
  String get prijsMeldingSchakelaar =>
      "価格が安いときに通知";
  @override
  String get prijsMeldingUitleg =>
      "1日に1回まで、日中だけです。";
  @override
  String get prijsMeldingNegatief =>
      "市場価格がマイナス";
  @override
  String prijsMeldingOnder(String grens) =>
      "あなたの価格が$grens未満";
  @override
  String get prijsMeldingEigenPrijs =>
      "1kWhあたりのご自身の価格を入力すると、独自の基準も選べます。";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "市場価格がマイナス：$venster";
  @override
  String get prijsMeldingNegTekst =>
      "そのときの支払額は、ご契約によって異なります。";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "安い価格：$venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "その時間のあなたの価格は、税金と上乗せ分を含めて1kWhあたり$grens未満です。";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "スマートフォンがメーターのキーを今は保存できませんでした。少ししてからもう一度お試しください。";
  @override
  String get nietBewaard =>
      "いまは保存できませんでした。少したってから、もう一度お試しください。";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "今日は蓄電池に太陽光がほとんど入りません。";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "成功：パネルはいま${kw}kWを発電しています。";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => '確認：アプリのルールはまだ正しいか？（Bunny.net）';
  @override
  String get onlineMerkenUit =>
      "確認：接続できるメーカーのうち一時停止中のものは？（Bunny.net）";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "お住まいの地域のルール";
  @override
  String get regelsUitleg =>
      "お住まいの地域に当てはまるルールです。それぞれに出典と、私たちが確認した日が表示されます。";
  @override
  String get regelsGeen =>
      "お住まいの地域には独自のルールはありません。入力された内容をもとに計算します。";
  @override
  String get regelsVerouderd =>
      "あなたの地域のいくつかのルールは、長い間確認されていません。アプリを更新すると、また表示されます。";
  @override
  String get regelBesparing =>
      "自家発電の太陽光1kWhで節約できる額";
  @override
  String get regelRegeling =>
      "売電の制度";
  @override
  String get regelOudeRegeling =>
      "以前の売電制度";
  @override
  String get regelPiek =>
      "最大電力（kW）にかかる託送料金";
  @override
  String get regelSpitsuren =>
      "電力網の混雑時間帯";
  @override
  String get regelStekker =>
      "プラグイン型パネル";
  @override
  String get regelFeestdagen =>
      "安い料金の祝日";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "今年の一覧はまだ公表されていません。それまでアプリは祝日を通常の平日として数えます。";
  @override
  String regelTarief(String naam) =>
      "料金プラン$naam";
  @override
  String regelNagekeken(String datum) =>
      "確認日：$datum";
  @override
  String get regelStatusGeldt =>
      '現在適用中';
  @override
  String get regelStatusBesloten =>
      '決定済み、まだ適用前';
  @override
  String regelVanaf(String datum) =>
      "適用開始：$datum";
  @override
  String get regelKloptNiet =>
      "間違っていますか？";
  @override
  String regelFeedback(String id) =>
      "ルール$idが間違っています。\n何が違いますか？\n公式の出典をご存じなら、リンクをここに貼ってください：\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "メーターが提案の時間帯に測定：自家発電の太陽光から$kwh。";
  @override
  String get gemetenAlleenOpen =>
      "「今日」の画面を開いている間だけ測定しています。上の推定はすべての時間を数えています。";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "この1週間、日差しが少なめです。晴れの日が来たら、ここに表示されます。";
  @override
  String stekkerMinderDan(int watts) =>
      "ここでは、セット全体の出力は${watts}W未満でなければなりません。";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "スマートフォンがメーターのキーを今は読み取れませんでした。少ししてからもう一度お試しください。接続はそのまま残ります。";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "この地域では、パネルをプラグでコンセントにつなぐことはできません。固定で接続できるのは資格のある電気工事士だけです。";
  @override
  String get stekkerRegelsOnbekend =>
      "お住まいの国のベランダ用ソーラーの規則はわかりません。何ワットまで使えるか、自分でコンセントにつないでよいかは国によって違います。つなぐ前に地域の規則を確認してください。";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Shellyにパスワードを設定していますか？その場合、今はアプリで読み取れません。パスワードはオンのままにしてください。";
  @override
  String get koppelStapHuawei =>
      "HuaweiのドングルまたはパワコンでModbus TCPを有効にするよう、施工業者に頼んでください。このアプリは読み取るだけです。";
  @override
  String get koppelStapSungrow =>
      "Sungrow WiNet-SのModbus TCPをオンにするよう施工業者に頼むか、パワコンのLANポートを使ってください。ここにIPアドレスを入力します。";
  @override
  String get koppelStapOpenDtu =>
      "OpenDTUのセキュリティ設定で、パスワードなしの読み取りをオンのままにしてください。";
  @override
  String get koppelStapApsystems =>
      "AP EasyPowerアプリでローカルモードをオンにしてください。このアプリはポート8050で読み取ります。";
  @override
  String get koppelStapMarstek =>
      "MarstekアプリでOpen APIをオンにしてください。うまくいかなければMarstekのサポートに聞いてください。ここに蓄電池のIPアドレスを入力します。";
  @override
  String get koppelStapHomey =>
      "HomeyアプリのEnergy Dongleの設定でローカルAPIをオンにしてください。IPアドレスもそこに表示されます。アプリが読めるのは、オランダやベルギーのような暗号化されていないメーターだけです。";
  @override
  String get koppelStapSparky =>
      "ローカルAPIはファームウェア95以降（Flintは105以降）でオンになっています。Chargeeアプリで確認できます：Profile → My House → Local API。アプリが読めるのは、オランダやベルギーのような暗号化されていないメーターだけです。";
  @override
  String get koppelStapSmartGateways =>
      "Smart Gatewaysの説明書のとおりにゲートウェイをWi-Fiにつないでください。ゲートウェイのIPアドレスをここに入力します。IPアドレスはルーターで確認できます。アプリはポート82を読み取ります。";
  @override
  String get koppelStapEcoTracker =>
      "EcoTrackerのIPアドレスをここに入力します。IPアドレスはルーターで確認できます。つながらない場合は、everHomeアプリでLokaler HTTP-Serverがオンになっているか確認してください。";
  @override
  String get aqKoppelStapAdres =>
      "この機器のIPアドレスをここに入力してください。ルーターで確認できます。アプリは読み取るだけです。";
  @override
  String get aqKoppelStapGoEController =>
      "go-eアプリで、ControllerのローカルHTTP API v2をオンにしてください。ControllerのIPアドレスをここに入力してください。アプリが読み取るのは電力網とパネルだけです。";
  @override
  String get aqKoppelStapSmartEvse =>
      "SmartEVSEのIPアドレスを入力してください。アプリは、メニューでEV METERという名前のメーターを読み取ります。Disabledの場合、読み取れる電力はありません。";
  @override
  String aqKoppelMenu(String pad) =>
      "メーカーのメニューでは：$pad。ほかの言語では名前が違うことがあります。";
  @override
  String get koppelStapEvcc =>
      "evccが動いている機器のIPアドレスをここに入力してください。ルーターで確認できます。アプリはevccから、家庭用蓄電池、太陽光パネル、充電器が今充電している電力を読み取ります（ポート7070）。何も操作しません。evccに系統メーターがあれば、その計測値も読み取ります。";
  @override
  String get koppelStapIammeter =>
      "IAMMETERをWi-Fiにつないでください。IPアドレスをここに入力します。IPアドレスはルーターで確認できます。アプリは電力だけを読み取り、IAMMETERのクラウドは使いません。";
  @override
  String get koppelStapIotawatt =>
      "IoTaWattで、電力網との接続の系列にGrid、太陽光パネルの系列にSolarという名前を付けてください。売電しているときにアプリが分かるよう、Gridで「Allow negative values」をオンにしてください。IoTaWattにパスワードがありますか？その場合、アプリは今のところ読み取れません。パスワードはそのままにしてください。";
  @override
  String get koppelStapEchonet =>
      "HEMSコントローラー、家庭用蓄電池、またはパワコンのIPアドレスをここに入力してください。ルーターで確認できます。アプリはECHONET Liteで、太陽光パネル、家庭用蓄電池、電力メーターの今の状態を問い合わせます。何も操作しません。";
  @override
  String get koppelStapAmsReader =>
      "ルーターでAMS readerに固定アドレスを割り当て、そのIPアドレスをここに入力してください。アプリは機器から直接電力を読み取り、クラウドは使いません。機器のパスワードはそのままで構いません。";
  @override
  String get koppelShellyKanalen =>
      "すべてのチャンネルを合計する";
  @override
  String get koppelShellyKanalenHulp =>
      "お使いのShellyには複数のチャンネルがあります。合わせて家全体を測っていますか？その場合はオンにしてください。パネルだけ、または1台の機器だけを測るチャンネルがある場合は、オフのままにしてください。";
  @override
  String get koppelTekenOm =>
      "プラスとマイナスを入れ替える";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "購入は、お使いのAppleアカウントに紐づきます。別のAppleアカウントを使う同居の方は、ご自身で購入する必要があります。";
  @override
  String get koopAccountGoogle =>
      "購入は、お使いのGoogleアカウントに紐づきます。別のGoogleアカウントを使う同居の方は、ご自身で購入する必要があります。";
  @override
  String get geldTerugIos =>
      "ご満足いただけなかった場合は、Appleに返金をリクエストできます：reportaproblem.apple.com";
  @override
  String get widgetProefNietGestart =>
      '無料体験はまだ始まっていません · SunMomentを開く';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'メーターやパワコンをつなぐ（試験中）';
  @override
  String get koppelProefUitleg =>
      '新機能：アプリは自宅のWi-Fi内で読み取るだけです。テストレポートが私たちの助けになります。';
  @override
  String get koppelStuurVerslag =>
      'テストレポートを送る';
  @override
  String get koppelVerslagVraag =>
      'つながりました。ご協力いただけますか？短いテストレポートを送ってください。住所やシリアル番号は含まれません。';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel（推定）';
  @override
  String get heleDagUren => '一日中';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "電気が決まった時間帯に安くなる契約です。アプリがなくても、家電はその安い時間帯に動くことが多いです。そのため、ここには金額を出していません。「$instellingen → $stroomEnPrijs」で時間帯ごとの1kWhの料金を入力すると、アプリが金額を計算します。";
  @override
  String zinnen(String a, String b) => '$a$b';
  @override
  String get sneeuwKeuze => "パネルが雪に覆われている";
  @override
  String get sneeuwUitleg =>
      "今日は太陽光を当てにしません。パネルの発電量を学ぶとき、アプリはこの日を使いません。";
  @override
  String get sneeuwGezet =>
      "パネルが雪に覆われています。今日は太陽光を当てにしません。";
  @override
  String get buurDelen => "パネルのあるご近所に教える";
  @override
  String get buurTekst =>
      "SunMomentは、洗濯機や食器洗い機を自宅の太陽光で動かすのに一番よい時間を教えてくれます。";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "いま${kw}kW余っています。";
  @override
  String vorigeWeekOpZon(int n) =>
      "先週は自宅の太陽光で$n回動かしました。";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "メーター";
  @override
  String get koppelGroepOmvormer =>
      "パワコン";
  @override
  String get koppelGroepBatterij =>
      "蓄電池";
  @override
  String get koppelBatterijViaOmvormer =>
      "蓄電池がパワコンにつながっていますか（例：BYD）？その場合はパワコンを連携してください。蓄電池も表示されます。";
  @override
  String get koppelIpNakijken =>
      "IPアドレスが正しいかも確認してください。ルーターか機器のアプリで確認できます。";
  @override
  String get tKoppelAnderAntwoordt =>
      "応答がありません。もう一方の機器は応答しています。電源は入っていますか？それとも、ルーターが別のIPアドレスを割り当てましたか？";
  @override
  String tKoppelMetingVan(String tijd) =>
      "注意：機器自身の時計では、この測定値は$tijdのものです。機器はまだデータを受け取っていますか？時計は合っていますか？";
  @override
  String get koppelPoortDicht =>
      "機器は見つかりましたが、アプリからの接続を受け付けていません。連携機能がまだオフになっているようです。";
  @override
  String get koppelNacht =>
      "今は暗い時間です。夜は止まって応答しないパワコンもあります。昼間にもう一度試してください。";
  @override
  String get koppelStapHomeWizardV2 =>
      "新しいAPI（v2）のP1メーター用です。「テスト」をタップし、アプリに求められたらP1メーターのボタンを押してください。";
  @override
  String get koppelDrukKnop =>
      "P1メーターのボタンを今、短く押してください。アプリが待っています。";
  @override
  String get koppelKnopTeLaat =>
      "ボタンが押されませんでした。もう一度「テスト」をタップしてください。";
  @override
  String get koppelCertFout =>
      "この機器は本物のHomeWizardメーターであることを証明できません。アプリは通信しません。";
  @override
  String get koppelSleutelWeg =>
      "アプリはもうメーターを読み取れません。「テスト」をタップして、もう一度ボタンを押してください。";
  @override
  String get koppelStapKostal =>
      "KOSTALパワコンのModbus/SunSpec (TCP)をオンにするよう施工業者に頼んでください。ここにIPアドレスを入力します。";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "購入について詳しく";
  @override
  String get liveMinderZon =>
      "いまはパネルの発電が予想より少なめです。";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "パワコンが故障を知らせています。専用アプリを確認するか、施工業者に連絡してください。";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "家庭用蓄電池があったら？";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "${size}kWhの蓄電池なら、今後$n日間、1日あたり約${oneOrRange(low, high, '〜')}kWhを蓄電池から家で使えます。";
  @override
  String get batterijCheckGeen =>
      "今後数日は、蓄電池を充電できるほど太陽の余りがありません。";
  @override
  String get batterijCheckUitleg =>
      "天気予報とアプリが想定する使用量からの推定です（使用可能90％、往復効率89％）。購入のすすめではなく、回収期間についても示しません。";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "走行距離から";
  @override
  String get autoKmVeld =>
      "充電と充電の間の走行距離（km）";
  @override
  String get autoVerbruikVeld =>
      "車の電費（kWh/100km、車の画面に表示）";
  @override
  String get autoTweeAutos =>
      "1台の充電器で2台を充電する場合は、2台分を合計してください。";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "1日の例を見る（サンプル）";
  @override
  String get voorbeeldLabel =>
      "サンプルです。あなたの家ではありません";
  @override
  String voorbeeldDag(String from, String to) =>
      "晴れの日。機器を動かすのに一番よい時間は$from〜$toです。";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name：$atにスイッチオン";
  @override
  String get voorbeeldUitleg =>
      "これが「今日」の画面です。設定後は、あなたの地域・パネル・機器で計算します。金額はご自身の情報を入れてから表示されます。";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "スマートプラグ（Shelly）";
  @override
  String get stekkerUitleg =>
      "自宅のWi-FiにつないだShellyプラグで機器をオンにします。ボタンを押したときだけで、勝手にはオンになりません。乾燥機には使えません。安全なときだけ機器を動かしてください。停電のあと、選んだコースを自分で再開する機器でだけ使えます。先に試してください。";
  @override
  String stekkerAdres(String name) =>
      "$nameのプラグのアドレス";
  @override
  String get stekkerKnop =>
      "プラグでオン";
  @override
  String get stekkerFout =>
      "プラグが応答しませんでした。機器はご自身でオンにしてください。";
  @override
  String get stekkerWachtwoord =>
      "プラグのパスワード（設定している場合のみ）";
  @override
  String get stekkerFoutWachtwoord =>
      "プラグがパスワードを求めているか、パスワードが違います。機器はご自身でオンにしてください。";
  @override
  String get stekkerFoutGeweigerd =>
      "プラグがオンになりません。保護機能が働きました（電力過大、過熱、または電圧異常）。機器はオンになっていません。";
  @override
  String stekkerTimer(int minutes) =>
      "プラグはオンですが、プラグのタイマーにより$minutes分後に自動でオフになります。コースがそれより長い場合は、Shellyアプリでそのタイマーをオフにしてください。";
  @override
  String get stekkerFoutHttps =>
      "このプラグは安全な通信（新しいShellyと同じHTTPS）しか使いません。iPhoneとiPadのアプリではまだ対応していません。機器はご自身でオンにしてください。";
  @override
  String get stekkerFoutAnder =>
      "このアドレスでは以前と別の機器が応答しています。何もオンにしていません。新しいプラグの場合は、アドレスを入力し直してください。";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "その他のSunSpecパワコン";
  @override
  String get koppelStapSma =>
      "SMAパワコンのModbusをオンにするよう施工業者に頼んでください。そのあとはパスワードなしでアプリが読み取れます。ここにIPアドレスを入力します。";
  @override
  String get koppelStapSolarEdge =>
      "SolarEdgeパワコンのModbus TCPをオンにするよう施工業者に頼んでください。LANケーブルで接続したときだけ使えます。同時に接続できるのは1台だけです。アプリはポート1502と502を自分で試します。";
  @override
  String get koppelStapSunSpec =>
      "Modbus TCP（SunSpec）をオンにするよう施工業者に頼んでください。アプリは読み取るだけだと伝えてください。";
  @override
  String get koppelStapVictron =>
      "Victron GXの画面で：Settings → Integrations → Modbus TCP Server → オン。選べる場合は読み取り専用を選んでください。";
  @override
  String get koppelStapZendure =>
      "ZendureアプリでHEMSを追加し、もう一度閉じてください。これでローカルAPIがオンになります。";
  @override
  String koppelGeluktBatterij(int pct) =>
      "成功：蓄電池はいま${percent(pct)}です。";
  @override
  String liveBatterijVolOm(String tijd) =>
      "蓄電池は$tijd頃満充電になります。家電はそのあとにつけてください。";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "メーターやパワコンをつなぐ";
  @override
  String get koppelIntro =>
      "Wi-Fiにスマートメーターやパワコンがありますか？それなら、いま実際に発電している量をアプリが表示します。読み取りだけ、自宅だけです。";
  @override
  String get koppelZoeken =>
      "Wi-Fiで名乗り出るメーターを検索中…";
  @override
  String get koppelZoekOpnieuw =>
      "もう一度検索";
  @override
  String get koppelNietsGevonden =>
      "Wi-Fiで名乗り出るメーターはありませんでした。ほとんどのメーカーは名乗り出ません。下からメーカーを選んでください。";
  @override
  String get koppelKiesMerk =>
      "またはメーカーを選ぶ";
  @override
  String get koppelIpAdres =>
      "IPアドレス";
  @override
  String get koppelIpHulp =>
      "ルーターのアプリか機器の小さな画面に出ています。192.168.1.23のような形です。";
  @override
  String get koppelTest =>
      "テスト";
  @override
  String get koppelBewaar =>
      "保存";
  @override
  String get koppelOntkoppel =>
      "接続を解除";
  @override
  String koppelLaatstGezien(String tijd) =>
      "最終確認：$tijd";
  @override
  String get koppelNogNietGezien =>
      "まだ確認なし";
  @override
  String koppelGeluktTerug(String kw) =>
      "成功：メーターによると、いま${kw}kWを売電しています。";
  @override
  String get koppelStapHomeAssistant =>
      "Home Assistantのプロフィール → セキュリティで長期アクセストークンを作成し、下に貼り付けてください。Home AssistantのIPアドレスを入力してください（ポート8123）。アプリは、エネルギーダッシュボードと同じように電力網、太陽光パネル、蓄電池を読み取ります。できれば管理者権限のない専用ユーザーを作ってください。";
  @override
  String get koppelStapYouless =>
      "YouLessのIPアドレスを入力してください。ルーターで確認できます。アプリはクラウドを使わず、YouLess本体から電力を読み取ります。パスワードを設定していますか？その場合、アプリはログインしないため読み取れません。パスワードはオンのままにしてください。";
  @override
  String get koppelStapEsphome =>
      "SlimmeLezerなど、ESPHomeのP1リーダーのIPアドレスを入力してください。ESPHomeのWebサーバーをオンにしておく必要があります。SlimmeLezerでは最初からオンです。アプリは電力だけを読み取ります。";
  @override
  String get koppelStapPowerfox =>
      "poweroptiのIPアドレスを入力し、その下にラベルの機器IDを入力してください。ローカル接続は、有料のpowerfox PROサービスとファームウェアv2.02.07以降でのみ使えます。";
  @override
  String get koppelStapWattwaechter =>
      "WattWächterのIPアドレスを入力してください。APIセキュリティをオンにしていますか？その場合は、Einstellungen → API-Sicherheitの読み取りトークンを下に貼り付けてください。電力が表示されないときは、先にメーターのPINロックを解除してください。";
  @override
  String get koppelStapSmaMeter =>
      "SMA Energy MeterまたはSunny Home ManagerのIPアドレスを入力してください。メーターは測定値を自分でネットワークに送信します。ルーターでマルチキャストを通す必要があります。";
  @override
  String get koppelStapFritz =>
      "FRITZ!BoxのIPアドレス（通常は192.168.178.1）と、Smart Home権限のあるFRITZ!Boxユーザーを入力してください。できれば専用のユーザーを作ってください。アプリはFRITZ!Smart Energy 250が測定した値だけを読み取ります。";
  @override
  String get koppelStapTasmota =>
      "Tasmota機器のIPアドレスを入力してください。スマートプラグの場合、測定値は空欄のままにします。メーターのIRリーダーの場合は、スクリプトにある名前を入力します（例：SML.Power_curr）。Webパスワードがあれば入力してください。";
  @override
  String get koppelStapGoodwe =>
      "SEMS+アプリでModbus TCPをオンにしてください。パワコンがインターネットにつながっている必要があります。うまくいかないときは施工業者に頼んでください。ここにパワコンのIPアドレスを入力します。アプリは読み取るだけです。";
  @override
  String get koppelStapAnker =>
      "Ankerアプリのサードパーティ設定（Three-Party Control）でModbus TCPをオンにしてください。ここにSolarbankまたはSmart MeterのIPアドレスを入力します。Solarbank Max、XE、4 E5000 Proで使えます。Solarbank 1、2、3では使えません。";
  @override
  String get koppelStapPeblar =>
      "PeblarのWebページの詳細設定でローカルAPI用のトークンを作成し、下に貼り付けてください。ここに充電器のIPアドレスを入力します。ファームウェア1.6以降が必要です。";
  @override
  String get koppelStapGoE =>
      "go-eアプリでローカルHTTP API v2をオンにしてください。ここに充電器のIPアドレスを入力します。アプリは、車が充電中かどうかと充電の速さだけを読み取ります。";
  @override
  String get koppelStapNrgkick =>
      "NRGkickアプリでローカルAPIをオンにしてください。ここにIPアドレスを入力します。APIにユーザー名とパスワードを設定した場合は、それも入力してください。";
  @override
  String get koppelStapKebaP30 =>
      "充電器内のDIPスイッチDSW1.3でUDPインターフェースをオンにするよう、施工業者に頼んでください。ここにIPアドレスを入力します。Modbusと同時には使わないでください。";
  @override
  String get koppelStapKebaP40 =>
      "KEBA eMobilityアプリでModbus TCPをオンにしてください。ここに充電器のIPアドレスを入力します。UDPインターフェースと同時には使わないでください。";
  @override
  String get koppelStapCfos =>
      "cFos Power BrainのIPアドレスを入力してください。Webページにパスワードがある場合は、ユーザー名とパスワードを入力してください。";
  @override
  String get koppelStapWarp =>
      "WARP充電器のIPアドレスを入力してください。アプリは内蔵メーターを読み取ります。メーターのないWARPでは電力は表示されません。";
  @override
  String get koppelStapSessy =>
      "SessyのIPアドレスと、ドングルに印刷されたユーザー名とパスワードを入力してください。アプリは蓄電池の残量と電力を読み取ります。";
  @override
  String get koppelStapSessyP1 =>
      "Sessy P1ドングルのIPアドレスと、ドングルに印刷されたユーザー名とパスワードを入力してください。アプリは買電と売電の量を読み取ります。";
  @override
  String get koppelStapFenecon =>
      "FEMSのIPアドレスを入力してください。読み取り用インターフェースはFEMSに含まれています。ゲストパスワードを変更しましたか？その場合は、新しいパスワードを下に入力してください。";
  @override
  String get koppelStapIndevolt =>
      "Indevoltアプリでローカルインターフェース（HTTP）をオンにしてください。ここに蓄電池のIPアドレスを入力します。";
  @override
  String get koppelStapEcoflow =>
      "EcoFlowの説明に従って、EcoFlow STREAMのModbus TCPをオンにしてください。ここにシステムのメインユニットのIPアドレスを入力します。アプリは読み取るだけです。";
  @override
  String get koppelStapBluetti =>
      "BLUETTIのWebページでModbus TCPをオンにしてください。ここにIPアドレスを入力します。アプリは読み取るだけです。";
  @override
  String get koppelStapBluettiMeter =>
      "BLUETTI S MeterのWebページでModbus TCPをオンにしてください。ここにIPアドレスを入力します。アプリは読み取るだけです。";
  @override
  String get koppelStapHomevolt =>
      "HomevoltのローカルインターフェースをオンにするようTibberのサポートに頼んでください。そのあと、ここにHomevoltのIPアドレスとWebページのパスワードを入力します。";
  @override
  String get koppelWaaromInstallateur =>
      "なぜ施工業者に頼むのですか？";
  @override
  String get koppelWaaromZo =>
      "なぜ必要なのですか？";
  @override
  String get koppelWaaromSma =>
      "SMAではModbusは工場出荷時にオフです。オンにできるのは施工業者用のログインだけで、系統設定と同じメニューにあります。系統設定はSMAがGrid Guardコードでさらに保護しています。そのため施工業者が行います。その後、アプリはパスワードなしで読み取ります。";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpecはKOSTALの詳細設定にあります。この設定は所有者には開かれていません。施工業者としてログインするには施工業者のサービスコードが必要です。その後、アプリはパスワードなしで読み取ります。";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCPは工場出荷時にオフです。施工業者向けアプリSolarEdge Goの、パワコンの試運転メニューでオンにします。そのため施工業者に頼みます。";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "知っておきたいこと：SolarEdgeのパワコンが受け付けるModbus接続は同時に1つだけで、LANケーブル接続のときだけです。家庭用蓄電池、エネルギー管理システム、evcc、別のアプリがすでに使っていると、アプリかそのシステムのどちらか一方しか接続できません。そのときアプリは「接続できません」と表示します。その場合は、そのシステム（アプリはevccとHome Assistantも読み取れます）か、P1やShellyなどの別のメーターを連携してください。";
  @override
  String get koppelWaaromSungrow =>
      "WiNet-SのModbus TCP用ポート502は工場出荷時にオフで、Sungrowは必要なものだけをオンにするよう勧めています。所有者が自分でオンにしてよいかはSungrowは示していません。施工業者ならできます。";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCPはSEMS+アプリでオンにします。通常の所有者アカウントでできるかはGoodWeは示していません。できない場合は施工業者が行えます。アプリは読み取るだけです。";
  @override
  String get koppelWaaromKebaP30 =>
      "DIPスイッチは充電器の内部にあります。触れるにはケースを開ける必要があり、その奥には電源電圧がかかっています。電気工事士の作業です。充電器をご自身で開けないでください。";
  @override
  String get koppelWaaromHomevolt =>
      "Homevoltのローカルインターフェースは工場出荷時にオフです。オンにできるのはTibberのサポートだけで、まずお使いの蓄電池で可能かを確認します。その後、HomevoltのWebページのパスワードをご自身で設定します。";
  @override
  String get koppelWaaromPowerfox =>
      "powerfoxは、有料のPROサービスがある場合にだけpoweroptiのローカルインターフェースを開放します。PROがないと、正しい機器IDでもアプリはpoweroptiを読み取れません。";
  @override
  String get koppelWaaromHomeAssistant =>
      "アプリは読み取るだけです。管理者権限のない専用ユーザーのトークンなら、アプリに必要以上のアクセスを与えません。やめたいときは、Home Assistantでそのトークンかユーザーを削除してください。";
  @override
  String get koppelGroepMeterUitleg =>
      "いま電力網に売っている電力・買っている電力をアプリに伝えます。";
  @override
  String get koppelGroepOmvormerUitleg =>
      "いまパネルが発電している電力をアプリに伝えます。";
  @override
  String get koppelGroepBatterijUitleg =>
      "蓄電池の残量をアプリに伝えます。";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "いま車が充電中かどうかをアプリに伝えます。";
  @override
  String get koppelZoekMerk =>
      "メーカーを検索";
  @override
  String get koppelZoekGeen =>
      "メーカーが見つかりません。";
  @override
  String get koppelZoekViaHub =>
      "お使いのメーカーがありませんか？evccやHome Assistantを使っているなら、そちらを連携してください。多くのメーカーを読み取れます。";
  @override
  String get koppelGHomeWizardVraag =>
      "HomeWizardのメーターやEnergy Socketをお持ちですか？";
  @override
  String get koppelGHomeWizardUitleg =>
      "このアプリはHomeWizard製品を直接読み取れません。ご自身のHome Assistantやevccで、すでにHomeWizardを読み取っていますか？それならそちらを連携してください。アプリはそこからメーターの値を読み取ります。";
  @override
  String get koppelGHomeWizardAndere =>
      "または、このアプリが対応している別のP1リーダーを連携してください：";
  @override
  String get koppelKlaarToken =>
      "用意するもの：IPアドレスとトークン。";
  @override
  String get koppelKlaarWachtwoord =>
      "用意するもの：IPアドレスとパスワード。";
  @override
  String get koppelKlaarLogin =>
      "用意するもの：IPアドレス、ユーザー名、パスワード。";
  @override
  String get koppelKlaarApparaatId =>
      "用意するもの：IPアドレスとラベルの機器ID。";
  @override
  String get koppelVraagModbusAan =>
      "Modbus TCPがオンになっているか施工業者に聞いてください。";
  @override
  String get koppelSolarEdgeBezet =>
      "別のシステムがすでにModbus接続を使っていませんか？SolarEdgeは同時に1つの接続だけを、LANケーブル経由でのみ受け付けます。";
  @override
  String get koppelStapKostalKsem =>
      "KOSTAL Smart Energy MeterのWebページで、Modbusの「TCP Slave」をオンにして設定を保存してください。できない場合は施工業者に相談してください。ここにKSEMのIPアドレスを入力します。アプリは読み取るだけです。Modbusの暗号化（TLS）はオフのままにしてください。アプリはポート502で読み取ります。";
  @override
  String get koppelStapNeurio =>
      "NeurioセンサーまたはGenerac PWRviewのIPアドレスを入力してください。ルーターで確認できます。アプリはアカウントなしで、ご自宅のネットワーク内でセンサーを読み取ります。";
  @override
  String get koppelStapSolakon =>
      "Solakon ONEがネットワークにつながっていて、Modbus TCPがオンになっている必要があります。ここにIPアドレスを入力します。ルーターで確認できます。電力網の状況は、Solakonのメーターが接続されている場合にだけアプリで分かります。アプリは読み取るだけです。";
  @override
  String get koppelStapSunEnergyXt =>
      "SunEnergyXTアプリで蓄電池のローカルモードをオンにしてください。ここに蓄電池のIPアドレスを入力します。SunEnergyXTアプリで確認できます。アプリは受信するだけで、蓄電池には何も送信しません。テストには最大11秒かかることがあります。ローカルモードがオンの間は、SunEnergyXTアプリから蓄電池を操作できず、クラウドからの運転方針の変更もブロックされます。元に戻すには、ローカルモードを再びオフにしてください。";
  @override
  String get koppelLoginFout =>
      "機器がパスワードまたはトークンを受け付けません。確認して入力し直し、「テスト」をタップしてください。";
  @override
  String get koppelFritzGeblokkeerd =>
      "FRITZ!Boxは、パスワードを間違えるとしばらくログインをブロックします。数分待ってからパスワードを確認し、「テスト」をタップしてください。";
  @override
  String get koppelFritzStrooilicht =>
      "FRITZ!Smart Energy 250が迷光を検知しています。メーターの光ポートにまっすぐ、しっかり付いているか確認してください。";
  @override
  String get koppelFritzGeenWaarden =>
      "FRITZ!Smart Energy 250は現在メーターから値を受け取っていません。メーターの光ポートに付いていますか？1分後にもう一度お試しください。";
  @override
  String get koppelSolakonMeter =>
      "Solakonメーターまたは電流クランプを接続済み";
  @override
  String get koppelStekkerVraag =>
      "このプラグの先には何がつながっていますか？アプリがプラグを使うのはベランダの太陽光パネルだけで、系統連系点として使うことはありません。";
  @override
  String get koppelStekkerBalkon =>
      "ベランダの太陽光パネル";
  @override
  String get koppelStekkerAnders =>
      "その他";
  @override
  String get koppelSunEnergyXtLokaal =>
      "知っておきたいこと：ローカルモードがオンの間は、SunEnergyXTアプリで蓄電池を操作できなくなります。ローカルモードをオフに戻すと再び操作できますが、このアプリは蓄電池を読み取れなくなります。";
  @override
  String get koppelStapMennekes =>
      "充電器のエネルギー管理システム向けModbus TCPサーバーをオンにするよう施工業者に頼んでください。ここに充電器のIPアドレスを入力します。AMTRON 4You 500と4Business 700に対応しています。アプリは読み取るだけです。";
  @override
  String get koppelWaaromMennekes =>
      "MENNEKESのクイックガイドでは、充電器のModbus TCPサーバーをオンにできるのは資格のある電気工事士だけとされています。そのため施工業者に依頼します。";
  @override
  String get koppelStapSolarAssistant =>
      "SolarAssistantのローカルAPIにはローカルパスワードが必要です。「Configuration → Configure local access」で設定してください。ここにSolarAssistantのIPアドレスを入力し、下にSolarAssistantのトークンを貼り付けてください。アプリは読み取るだけです。";
  @override
  String get koppelStapSunStrong =>
      "ここにPVS5またはPVS6のIPアドレスを入力してください。ルーターで確認できます。下にPVSのシリアル番号を入力してください。SunStrong Connectアプリまたはラベルに記載されています。PVS6はファームウェア2025.06以降、PVS5は2025.11以降が必要です。アプリは読み取るだけです。";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrongは、PVSのローカルAPIのパスワードをシリアル番号から作ります。アプリはシリアル番号から自分でパスワードを求め、表示することはありません。このスマートフォンの安全な保存領域に残るのはそのパスワードだけで、シリアル番号は残りません。";
  @override
  String get koppelStapBosch =>
      "Bosch、Buderus、IVTのK 40 RF（MX400）、ファームウェア15.00.01以降で使えます。ここにゲートウェイのIPアドレスを入力してください。ルーターで確認できます。下にゲートウェイのラベルのLoginとPassを入力してください。ゲートウェイのWLANボタンとWirelessボタンを同時に1秒押し（ランプが青く点滅します）、5分以内に「テスト」をタップしてください。アプリは読み取るだけです。";
  @override
  String get koppelWaaromBosch =>
      "Boschは一度だけ、ラベルのLoginとPassとボタンの操作を求めます。これでゲートウェイに手が届くことを示します。アプリはラベルのパスワードをトークンの取得に一度だけ使い、保存しません。このスマートフォンの安全な保存領域に残るのはトークンだけです。";
  @override
  String get koppelKlaarSerienummer =>
      "用意するもの：IPアドレスとPVSのシリアル番号。";
  @override
  String get koppelKlaarLabel =>
      "用意するもの：IPアドレスと、ゲートウェイのラベルのLoginとPass。ゲートウェイのボタンを2つ押す操作もあります。";
  @override
  String get koppelSerienummer =>
      "シリアル番号";
  @override
  String get koppelLabelLogin =>
      "Login（ラベル）";
  @override
  String get koppelLabelPass =>
      "Pass（ラベル）";
  @override
  String get koppelDrukKnoppen =>
      "ゲートウェイのWLANボタンとWirelessボタンを今、同時に1秒押してください。アプリが待っています。";
  @override
  String get koppelKnoppenTeLaat =>
      "ボタンが押されませんでした。もう一度「テスト」をタップしてください。";
  @override
  String get koppelCertAnders =>
      "この機器は最初のときと違う証明書を示しています。そのためアプリは接続しません。機器を交換しましたか？接続を解除して、もう一度連携してください。";
  @override
  String get koppelGroepWarmtepomp =>
      "ヒートポンプ";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "ヒートポンプがいまどれだけ電気を使っているか、給湯タンクの湯温をアプリに伝えます。";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "成功：ヒートポンプはいま${kw}kWを使っています。";
  @override
  String koppelGeluktBoiler(String graden) =>
      "成功：給湯タンクの湯温はいま$graden°Cです。";
  @override
  String get koppelGroepCloud =>
      "インターネット経由（自分のキー）";
  @override
  String get koppelGroepCloudUitleg =>
      "Wi-Fi内でアプリが読み取れないメーカー、またはそれがうまくいかないとき用です。キーはメーカーの自分のアカウントで自分で作ります。";
  @override
  String get koppelWerktViaInternet =>
      "インターネット経由で動きます。アプリはWi-Fi内の機器ではなく、メーカーのサーバーを読み取ります。";
  @override
  String get koppelStapFoxEss =>
      "Fox ESS Cloudにログインします。個人センターのAPI管理でAPIキーを作成します。下でログインしているサーバーを選び、キーを貼り付けてください。アプリは読み取るだけで、多くても1分に1回です。";
  @override
  String get koppelStapSenec =>
      "developer.senec.comに、お持ちのSENECアカウントでログインします。そこで製品を購読すると、サブスクリプションキーが発行されます。下に貼り付けてください。アプリは読み取るだけで、多くても1分に1回です。";
  @override
  String get koppelStapVictronVrm =>
      "Wi-Fi内のGXとの接続がうまくいかないときや、外出中のときは、VRMでaccess tokenを作成して下に貼り付けてください。アプリは読み取るだけで、多くても1分に1回です。";
  @override
  String koppelWaaromCloud(String merk) =>
      "データは$merkのサーバーからこのスマートフォンへ、あなた自身のキーで直接届きます。間に私たちのサーバーはありません。キーはこのスマートフォンの安全な保存領域にだけ保存されます。やめたいときは、ここで接続を解除するか、$merkのアカウントでキーを削除してください。";
  @override
  String koppelKlaarCloud(String merk) =>
      "用意するもの：$merkの自分のアカウントで自分で作るキー。";
  @override
  String get koppelCloudSleutel =>
      "自分のキー";
  @override
  String get koppelKiesInstallatie =>
      "VRMに複数の設置先があります。アプリが読み取るものを下で選んでください。すぐにテストします。";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "キーが使えません（使えなくなりました）。$merkのアカウントで新しいキーを作り、ここに貼り付けて「テスト」をタップしてください。";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$oudは$nieuwに置き換わります。アプリが読み取るのは種類ごとに1台です。";
  @override
  String get koppelAdresKloptNiet =>
      "このアドレスは正しくありません。192.168.1.23のような形です。";
  @override
  String koppelCloudLeeg(String merk) =>
      "キーは使えますが、$merkのアカウントにシステムがありません。設備が登録されているアカウントでキーを作ってください。";
  @override
  String get koppelFoxServerNakijken =>
      "上で、ログインしているサーバーを選びましたか？";
  @override
  String get koppelViaInternetKort =>
      "インターネット経由";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "キーはこのスマートフォンから消去しました。$merkのアカウントでも削除してください。";
  @override
  String get koppelOntkoppelVraag =>
      "接続を解除しますか？";
  @override
  String get koppelOntkoppelUitleg =>
      "アプリは読み取りをやめ、このスマートフォンからキーまたはパスワードを消去します。あとでまた接続できます。";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "アプリは読み取りをやめます。あとでまた接続できます。";
  @override
  String get koppelToonSleutel =>
      "文字を表示";
  @override
  String get koppelVerbergSleutel =>
      "文字を隠す";
  @override
  String get koppelOpslaanVraag =>
      "テストは成功しました。戻る前にこの機器を保存しますか？";
  @override
  String koppelGekoppeld(String label) =>
      "接続しました：$label。アプリは実際の計測値を表示します。";
  @override
  String get koppelTestBezig =>
      "テスト中…";
  @override
  String get koppelNietOpIphone =>
      "このメーカーはまだiPhoneでは使えません。ここではアプリは読み取りません。";
  @override
  String get koppelIntroCloud =>
      "メーター、パワコン、蓄電池、EV充電器、ヒートポンプを接続しましょう。いま実際に発電・使用している量をアプリが表示します。アプリは読み取るだけです。ほとんどのメーカーは自宅のWi-Fi内で、いくつかは自分のキーでインターネット経由です。";
  @override
  String get koppelProefUitlegCloud =>
      "新機能：アプリは読み取るだけです。自宅のWi-Fi内か、自分のキーでインターネット経由です。テストレポートが私たちの助けになります。";
  @override
  String get koppelSerienummerKort =>
      "PVSのシリアル番号をラベルどおりすべて入力してください。";
  @override
  String get koppelGekoppeldKort =>
      "接続済み";
  @override
  String koppelGeluktWatt(String w) =>
      "成功：メーターはいま${w}Wを示しています。";
  @override
  String koppelZoekAantal(int n) =>
      "見つかったメーカー：$n";
  @override
  String get koppelCloudNietBereikbaar =>
      "メーカーのサーバーがいま応答しません。インターネットにつながっていますか？数分後にもう一度お試しください。";
  @override
  String get onlineApparaatCloud =>
      "つないだ機器（メーカーのサーバー経由）";
  @override
  String get onlineStuurtSleutel =>
      "送信：そのメーカー用の自分のキー。受信：機器の測定値。";
  @override
  String get eigenPrijsTitel =>
      "自分の電気料金";
  @override
  String get eigenPrijsNiet =>
      "自分のTibberアカウントで";
  @override
  String get eigenPrijsUitleg =>
      "Tibberの市場連動型の契約をお持ちですか？それなら自分のTibberアカウントでログインしてください。アプリは15分ごとの自分の料金（すべて込み）で計画します。これはベータ版で、テスト版のみです。";
  @override
  String get eigenPrijsWaarom =>
      "なぜ？";
  @override
  String get eigenPrijsWaaromTekst =>
      "料金はTibberからこのスマートフォンに直接届きます。間に私たちのサーバーはありません。ログイン情報はこのスマートフォンに暗号化して保存されます。やめたいときは、ここで「接続を解除」をタップしてください。アプリがログイン情報と料金を削除します。機器のキーの暗号化バックアップをオンにすると、ログイン情報もあなたのパスフレーズで暗号化してバックアップに含めます。許可を完全に取り消すには、Tibberのアカウントで行ってください。";
  @override
  String get eigenPrijsInloggen =>
      "Tibberにログイン";
  @override
  String get eigenPrijsPlakUitleg =>
      "ログイン後、SunMomentのページが開きます。そのページのアドレスをコピーして、ここに貼り付けてください。";
  @override
  String get eigenPrijsPlakVeld =>
      "ログイン後のアドレス";
  @override
  String get eigenPrijsKoppel =>
      "接続";
  @override
  String get eigenPrijsGekoppeld =>
      "接続しました。アプリは自分の料金で計画します。";
  @override
  String get eigenPrijsBron =>
      "出典：Tibber（自分の契約）";
  @override
  String get eigenPrijsOntkoppel =>
      "接続を解除";
  @override
  String get eigenPrijsOpnieuw =>
      "自分の料金を使い続けるには、Tibberにもう一度ログインしてください。";
  @override
  String get eigenPrijsFout =>
      "接続できませんでした。もう一度ログインして、新しいアドレスを貼り付けてください。";
  @override
  String get eigenPrijsKiesHuis =>
      "どの住まいですか？";
  @override
  String get eigenPrijsGeenHuis =>
      "Tibberアカウントに住まいがありません。";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "今日" : "明日"}の$van〜$totはあなたの料金がマイナスです。その時間に使う電気はお金がもらえます。どうせ動かすものは、その時間に。";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "あなたの料金は今マイナスです（$totまで）。今使う電気はお金がもらえます。どうせ動かすものは、今のうちに。";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "料金は$momentまでわかっています。";
  @override
  String get eigenPrijsBekendVandaag =>
      "今日の料金はわかっています。明日の料金はふつう午後のうちに届きます。";
  @override
  String get eigenPrijsBekendMorgen =>
      "今日と明日の料金がわかっています。";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Tibberからの料金はまだ届いていません。アプリがあとでもう一度試します。";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Tibberの料金は$muntです。アプリはまだこの通貨に対応していないため、あなたの料金を使わずに計画します。";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Tibberの料金は$muntですが、アプリはここでは$hierで計算します。そのため、あなたの料金を使わずに計画します。";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "これはログイン後のアドレスではありません。SunMomentのページのアドレスをコピーして、ここに貼り付けてください。";
  @override
  String get eigenPrijsGeweigerd =>
      "Tibberに許可を与えませんでした。何も接続されていません。";
  @override
  String get eigenPrijsNietBereikbaar =>
      "今はTibberに接続できません。少ししてから同じアドレスでもう一度お試しください。";
  @override
  String get eigenPrijsPlakken =>
      "貼り付け";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "接続を解除しますか？";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "アプリはこのスマートフォンからTibberのログイン情報と料金を削除します。その後は、あなたの料金を使わずに計画します。";
  @override
  String thuisPrijsNiet(String bron) =>
      "$bronの料金を使う";
  @override
  String thuisPrijsBron(String bron) =>
      "出典：$bron（ご自宅）";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "$bronの料金で計画する";
  @override
  String get thuisPrijsVoor =>
      "その場合、アプリは自分で取得する1時間ごとの料金ではなく、この料金で計画します。";
  @override
  String thuisPrijsUitleg(String bron) =>
      "アプリは自宅のWi-Fiで、$bronから直接電気料金を読み取ります。料金はこのスマートフォンに残ります。アプリは$bronが示す料金をそのまま使います。税金や上乗せ分が含まれていない場合は、アプリの金額にも含まれません。";
  @override
  String thuisPrijsLezen(String bron) =>
      "アプリが$bronに料金を問い合わせています。";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bronに料金がありません。まずそちらで電気料金を設定してください。";
  @override
  String thuisPrijsVast(String bron) =>
      "$bronの料金は一日中同じです。料金の面では、いつ機器を使っても変わりません。";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bronがパスワードを求めています。そのためアプリは料金を読み取れません。";
  @override
  String thuisPrijsBereik(String bron) =>
      "今は$bronに接続できません。アプリが料金を読み取れるのは、自宅のWi-Fiだけです。";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "アプリは$bronの応答を読み取れません。";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bronの料金の通貨は$muntです。この通貨ではアプリは計画できません。";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bronの料金の通貨は$muntですが、アプリはここでは$hierで計算します。$bronの通貨が正しいか確認してください。";
  @override
  String get thuisPrijsDagNiet =>
      "この日の料金は、まだこのスマートフォンにありません。";
  @override
  String get thuisPrijsOpen =>
      "自宅のWi-Fiでアプリを開いてください。そのときに料金を取得します。";
  @override
  String get onlineEigenPrijs =>
      "自分の電気料金（Tibber）";
  @override
  String get onlineStuurtEigenAccount =>
      "送信：自分のTibberログイン。受信：自分の料金。";
  @override
  String get onlineViaInternet =>
      "インターネット経由で自分のキーを使ってつないだ機器は、この一覧に出ます。";
  @override
  String get koppelGroepLaadpaal =>
      "EV充電器";
  @override
  String koppelGeluktLaden(String kw) =>
      "成功：充電器はいま${kw}kWで充電しています。";
  @override
  String get koppelSleutel =>
      "トークン";
  @override
  String get koppelSleutelHulp =>
      "このスマートフォンの安全な保存領域にだけ保存されます。";
  @override
  String get koppelApparaatId =>
      "機器ID";
  @override
  String get koppelWachtwoord =>
      "パスワード";
  @override
  String get koppelWachtwoordAlsAan =>
      "パスワード（オンの場合のみ）";
  @override
  String get koppelGebruiker =>
      "ユーザー名";
  @override
  String get koppelMeetwaarde =>
      "測定値";
  @override
  String get koppelMeetwaardeHulp =>
      "スマートプラグの場合は空欄。メーターリーダーの場合は、例：SML.Power_curr。";
  @override
  String get koppelSleutelNodig =>
      "先にキーまたはパスワードを入力してください。";
  @override
  String koppelGeluktAf(String kw) =>
      "成功：メーターによると、いま${kw}kWを買電しています。";
  @override
  String koppelGeluktPanelen(String kw) =>
      "成功：パワコンによると、パネルはいま${kw}kWを発電しています。";
  @override
  String get koppelGelukt =>
      "成功：機器が応答しています。";
  @override
  String get koppelStapHomeWizard =>
      "HomeWizardアプリで、P1メーターのローカルAPIをオンにしてください。";
  @override
  String get koppelStapFronius =>
      "Fronius GEN24をお使いですか？パワコンのWebページを開き、Communication → Solar APIでオンにしてください。できない場合は施工業者に聞いてください。";
  @override
  String get koppelApiUit =>
      "ローカルAPIがまだオフです。";
  @override
  String get koppelNietBereikbaar =>
      "接続できません。自宅のWi-Fiにつながっていますか？";
  @override
  String get koppelToestemming =>
      "アプリにローカルネットワークへのアクセスを許可していますか？設定 → SunMomentで「ローカルネットワーク」をオンにしてください。";
  @override
  String get koppelOnbekend =>
      "この機器から、アプリが認識できない応答が返ってきました。選んだメーカーは合っていますか？合っていれば、下のテストレポートを送ってください。";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'この機器はパスワードを求めています。アプリはログインしないため、今は読み取れません。';
  @override
  String get amKoppelWachtwoordInvullen =>
      'この機器はパスワードまたはトークンを求めています。下に入力して、もう一度「テスト」をタップしてください。';
  @override
  String get amKoppelBezet =>
      '機器は応答していますが、今はほかのアプリが読み取っています。1分後にもう一度お試しください。';
  @override
  String get amKoppelMeterPin =>
      'WattWächterはまだメーターから電力の値を受け取っていません。メーターの光ポートに付いていますか？それでも何も出ない場合は、まずメーターのPINを解除してください。';
  @override
  String get amKoppelEsphomeNamen =>
      'ESPHomeリーダーに「Power Consumed」と「Power Produced」という名前のセンサーがありません。アプリはSlimmeLezerと同じこの名前だけを読み取ります。';
  @override
  String get amKoppelLocalNaam =>
      '名前ではうまくいきませんか？その場合はIPアドレスを入力してください。ルーターで確認できます。';
  @override
  String get amKoppelShellyGeenEm =>
      'このShellyには、アプリが読み取るエネルギーメーターがありません。アプリが読み取るのはShelly EM、3EM、Pro 3EM、Pro EM、EM Gen3です。';
  @override
  String get amKoppelGeenMeterData =>
      '機器は応答していますが、今はメーターからデータを受け取っていません。メーターのポートにきちんと付いていますか？1分後にもう一度お試しください。';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistantは応答していますが、エネルギーダッシュボードにまだ電力網、太陽光パネル、蓄電池が設定されていません。そこで設定してから、もう一度「テスト」をタップしてください。';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'アプリはTasmota機器でその値を見つけられません。機器が出している値：$paden。そのいずれかを「測定値」に入力してください。';
  @override
  String get koppelGeenThuisAdres =>
      "これは自宅のWi-Fiのアドレスではありません。アプリはそこに何も送りません。";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Home Connectで家電を連携（ベータ版）";
  @override
  String get hcUitleg =>
      "Bosch、Siemens、Neff、Gaggenau、Constructa向け。洗濯機・乾燥機・食器洗い機がいつ終わるかをアプリが確認します。";
  @override
  String get hcWaarom =>
      "ブラウザでHome Connect自身のページにログインします。アプリがパスワードを見ることはありません。キーはこのスマートフォンに残ります。機器のキーの暗号化バックアップをオンにした場合だけ、あなたのパスフレーズで暗号化してバックアップに含めます。アプリが何かを始めるのは、あなたがタップしたときだけです。";
  @override
  String get hcKoppel =>
      "Home Connectと連携";
  @override
  String get hcCodeUitleg =>
      "Home Connectのページでログインしてください。コードを求められたら、このコードを入力してください：";
  @override
  String get hcOpenPagina =>
      "ページを開く";
  @override
  String get hcKopieerCode =>
      "コードをコピー";
  @override
  String get hcWachten =>
      "ログインを待っています…";
  @override
  String get hcVerlopen =>
      "コードの有効期限が切れました。もう一度お試しください。";
  @override
  String get hcGeweigerd =>
      "許可されませんでした。何も連携していません。";
  @override
  String get hcGekoppeld =>
      "Home Connectと連携しました。";
  @override
  String get hcGeenMachines =>
      "Home Connectに洗濯機・乾燥機・食器洗い機が表示されません。";
  @override
  String get hcKiesMachine =>
      "これはどの機械ですか？";
  @override
  String get hcNietGekozen =>
      "まだ選んでいません。タップして選んでください。";
  @override
  String get hcOntkoppelVraag =>
      "Home Connectのキーをこのスマートフォンから削除します。機械には何も影響しません。あなたが与えた許可は、Home Connect側で取り消すまで有効なままです。";
  @override
  String hcKlaarOm(String tijd) =>
      "$tijdに終了（機械の表示）";
  @override
  String hcStartOm(String tijd) =>
      "$tijdに開始（機械の表示）";
  @override
  String hcNaAdvies(String duur) =>
      "アドバイスより$duur遅いです。";
  @override
  String hcVoorAdvies(String duur) =>
      "アドバイスより$duur早いです。";
  @override
  String get hcZoalsAdvies =>
      "アドバイスどおりです。";
  @override
  String get hcGeenEindtijd =>
      "機械にはまだ終了時刻がありません。";
  @override
  String hcZetEindtijd(String tijd) =>
      "終了時刻を$tijdに設定";
  @override
  String hcZetStarttijd(String tijd) =>
      "開始時刻を$tijdに設定";
  @override
  String get hcBevestigTitel =>
      "機械を設定しますか？";
  @override
  String hcBevestigEind(String tijd) =>
      "選んだコースを後で開始し、$tijdに終わります。";
  @override
  String hcBevestigStart(String tijd) =>
      "食器洗い機は選んだコースを$tijdに開始します。";
  @override
  String get hcInstellen =>
      "設定";
  @override
  String get hcNietVerbonden =>
      "機械は今Home Connectに接続されていません。";
  @override
  String get hcBedieningUit =>
      "機械で遠隔操作をオンにしてください。";
  @override
  String get hcStartUit =>
      "機械で遠隔スタートをオンにしてください。約24時間オンのままです。";
  @override
  String get hcLokaalBezig =>
      "今、機械のボタンで操作中です。少し後でもう一度お試しください。";
  @override
  String get hcNietKlaar =>
      "機械はスタートの準備ができていません。電源を入れてドアを閉めてください。";
  @override
  String get hcGeenProgramma =>
      "まず機械でコースを選んでください。";
  @override
  String get hcGelukt =>
      "完了しました。機械を設定しました。";
  @override
  String hcFout(String tekst) =>
      "Home Connectのメッセージ：$tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connectに今つながりません。後でもう一度お試しください。";
  @override
  String get hcOpnieuwKoppelen =>
      "連携が使えなくなりました。Home Connectともう一度連携してください。";
  @override
  String get hcVernieuw =>
      "もう一度読み込む";
  @override
  String get hcStaatWacht =>
      "機械は今、開始時刻を待っています。";
  @override
  String get hcStaatDraait =>
      "機械は今、動いています。";
  @override
  String get hcGeenStarttijd =>
      "機械はまだ開始時刻を知らせていません。機械で時刻が設定されているか確認してください。";
  @override
  String get hcNietInAccount =>
      "この機械はもうHome Connectのアカウントにありません。";
  @override
  String hcVoegEerstToe(String machines) =>
      "Home Connectにあるもの：$machines。先にアプリの機器に追加してください。";
  @override
  String get hcOpslagSlot =>
      "スマートフォンの安全な保存領域を今は読み取れません。スマートフォンのロックを解除して、もう一度お試しください。";
  @override
  String get hcOntkoppelTitel =>
      "接続を解除しますか？";
  @override
  String get onlineHomeConnect =>
      "Home Connect：洗濯機・乾燥機・食器洗い機（テスト版のみ）";
  @override
  String get onlineStuurtHomeConnect =>
      "送信：Home Connectのキーと、設定したときの時刻。";
  @override
  String liveOver(String kw) =>
      "いま${kw}kW余っています。何かを動かすなら今がチャンスです。";
  @override
  String liveVanNet(String kw) =>
      "いま${kw}kWを電力網から使っています。";
  @override
  String livePanelen(String kw) =>
      "パネルはいま${kw}kWを発電しています。";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "車は今${kw}kWで充電中です。";
  @override
  String liveAutosLaden(String kw) =>
      "車は今あわせて${kw}kWで充電中です。";
  @override
  String get liveAutoDuurUur =>
      "この充電はいま電力網からで、高い時間帯です。";
  @override
  String get liveWachtAlsHetKan =>
      "いまはパネルの発電が予想よりかなり少なめです。できれば待ちましょう。";
  @override
  String warmtepompNuGemeten(String kw) =>
      "いまの実測：${kw}kW。";
  @override
  String liveBatterij(int pct) =>
      "蓄電池は${percent(pct)}です。";
  @override
  String get liveBatterijVol =>
      "蓄電池は満充電：いま動かす家電は太陽光の電気でまかなえます。";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "グラフ";
  @override
  String get grafiekStroom =>
      "電力";
  @override
  String get grafiekGisteren =>
      "昨日";
  @override
  String get grafiekZon =>
      "太陽光（計測）";
  @override
  String get grafiekZonVerwacht =>
      "太陽光（予測）";
  @override
  String get grafiekVanNet =>
      "電力網から";
  @override
  String get grafiekNaarNet =>
      "電力網へ";
  @override
  String get grafiekHuis =>
      "家";
  @override
  String get grafiekHuisUitleg =>
      "家の使用量は計算値です：電力網＋太陽光＋蓄電池。";
  @override
  String get grafiekBesteUren =>
      "おすすめの時間";
  @override
  String get grafiekPrijzen =>
      "電気料金";
  @override
  String get grafiekPrijsZonderBedrag =>
      "高いほど料金が高くなります。自分のkWh単価を入力すると金額が表示されます。";
  @override
  String get grafiekPrijsOnderNul =>
      "線より下は料金がマイナスです。";
  @override
  String get grafiekBatterij =>
      "蓄電池";
  @override
  String get grafiekApparaten =>
      "機器";
  @override
  String get grafiekAuto =>
      "車の充電";
  @override
  String get grafiekWarmtepomp =>
      "ヒートポンプ";
  @override
  String get grafiekPerDag =>
      "日ごと";
  @override
  String get grafiek7Dagen =>
      "7日間";
  @override
  String get grafiek30Dagen =>
      "30日間";
  @override
  String get grafiekAlleenOpen =>
      "アプリを開いている間に計測しました。";
  @override
  String get grafiekGeenMeting =>
      "メーター、パワコン、蓄電池を連携すると計測グラフが表示されます。";
  @override
  String get grafiekNogNiets =>
      "まだ表示するものがありません。";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "太陽光：最大$kw（$tijd）。";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "電力網から$vanNet、電力網へ$naarNet。";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "蓄電池は現在$nu、最低$laag、最高$hoog。";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam：最大$kw、今日$kwh。";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "太陽光$zon、電力網から$vanNet、電力網へ$naarNet。";
  @override
  String get grafiekNu =>
      "今";
  @override
  String get grafiekGoedkoopsteUur =>
      "最安の時間";
  @override
  String get grafiekDeelsGemeten =>
      "一部のみ計測";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "自家消費$pct";
  @override
  String get grafiekGemiddeldPerDag =>
      "1日平均";
  @override
  String get grafiekGemiddeld =>
      "平均";
  @override
  String get grafiekSamenVandaag =>
      "今日の合計";
  @override
  String get grafiekTotNu =>
      "現在まで";
  @override
  String get grafiekNietGemeten =>
      "未計測";
  @override
  String get grafiekToonTabel =>
      "表で表示";
  @override
  String get grafiekVerbergTabel =>
      "表を隠す";
  @override
  String get grafiekKTijd =>
      "時間";
  @override
  String get grafiekKDag =>
      "日付";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "$tijdに$bronで計測";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "ネットメータリングの間は、時間帯でお金は節約できません。"
        : "ネットメータリングの間は、自宅で使うメリットは売電手数料の分だけです：1kWhあたり${approx(kosten)}。";
    if (later == null || vanaf == null) return nu;
    return "$nu$vanaf年からは、自宅で使うほうが売電より1kWhあたり${approx(later)}お得です。";
  }
  @override
  String opDag(int weekday) => const ['月曜日は', '火曜日は', '水曜日は', '木曜日は', '金曜日は', '土曜日は', '日曜日は'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "スマートフォンがSunMomentの通知をブロックしています。";
  @override
  String get betalingNogVerwerkt => "お支払いはまだ処理中です。しばらくかかることがあります。";
  @override
  String get betalingNogVerwerktVervolg =>
      "もう一度支払う必要はありません。後で「$opnieuwKijken」をタップしてください。";
  @override
  String get opnieuwKijken => "もう一度確認";
  @override
  String get winkelBezig => "処理中です。少々お待ちください…";
  @override
  String get terugbetaaldTekst => "製品版は無効です。ストアに購入が表示されなくなりました。返金後や、ストアに別のアカウントでログインしている場合に起こります。";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "今日はもう時間帯で差はありません。";
  @override
  String prijsMorgenGoedkoop(String venster) => "明日は安い時間：$venster。";
  @override
  String get geenWeerbericht => "天気予報がありません";
  @override
  String get geenWeerberichtTekst => "接続が戻ったら、おすすめの時間が表示されます。";
  @override
  String get meldTochThuistijd => "それでも通知する（自宅の時刻で）";
  @override
  String meldingenTijdThuis(String plaats) => "通知は$plaatsの時刻で届きます。";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "明日からバッテリーに余裕がなくなります。洗濯は今日のほうがいいです。" : "明日からバッテリーに余裕がなくなります。";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "明日から${weekdagLang(weekday)}まで$woord。";
  @override
  String get zonKomtNietOp => "この時期、ここでは日が昇りません。";
  @override
  String get gebruikGoedkopeUren => "安い時間帯を使いましょう。";
  @override
  String zonKomtNietOpRegel({required bool goedkoop}) =>
      goedkoop ? '$zonKomtNietOp$gebruikGoedkopeUren' : zonKomtNietOp;
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "明日まで待ちましょう。" : "${weekdagLang(weekday)}まで待ちましょう。";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "今日中に済ませたい場合：$venster。" : "明日中に済ませたい場合：$venster。";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen日間無料。その後は、ご希望の場合のみ1回払いで購入できます。";
  @override
  String get kiesEerstPlaats => "先に地域を選んでください。";
  @override
  String get kiesPlaatsUitLijst => "一覧からお住まいの地域をタップしてください。";
  @override
  String get zonVoorbijVandaag => "今日の日差しは終わりました。";
  @override
  String get zonnigsteUrenVoorbij => "今日いちばん日が当たる時間は過ぎました。";
  @override
  String nogGratis(int days) => "無料体験：あと$days日";
  @override
  String get weerKort => "天気：ドイツ気象局（DWD）";
  @override
  String get prijsRedenMinstDuur => "条件に合う中でいちばん安い時間です。";
  @override
  String get jaMeldHetMe => "はい、通知を受け取る";
  @override
  String get eenPrijsAnders =>
      "別の契約にしますか？ここで変更できます。";
  @override
  String get alElders => "ほかのスマートフォンでSunMomentを使っていますか？";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "いちばん安い時間";
  @override
  String landVraagTarief(String naam, String uren) =>
      "料金プランは$naamですか？安い時間：$uren。";
  @override
  String get landVraagDureUren =>
      "決まった時間帯に電気代が高くなりますか？";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "明日は日差しが減ります。";
  @override
  String get rekenhulpTitel => "自宅の電気の価値は？";
  @override
  String get rekenhulpUitleg => "電力会社から買う1kWhの料金と、売電する1kWhで受け取る額を入力してください。自宅の屋根の1kWhの価値がわかります。";
  @override
  String get zelfGebruikGeenWinst => "お使いの料金では、自家消費してもお金は節約できません。時間帯は関係ありません。";
  @override
  String get zonVerkochtPrijsTelt =>
      "ここでは、太陽光の電気は売るほうが得になります。そのため、家電は日差しではなく、いちばん安い時間帯に入れています。";
  @override
  String get boilerOpPrijs =>
      "温水器：日差しの時間ではなく、いちばん安い時間帯に沸き上げてください。太陽光の電気は売るほうが得になります。";
  @override
  String get zonGelijkPrijsTelt =>
      "ここでは、太陽光の電気は売っても少なくとも同じだけ得になります。そのため、家電は日差しではなく、いちばん安い時間帯に入れています。";
  @override
  String get boilerOpPrijsGelijk =>
      "温水器：日差しの時間ではなく、いちばん安い時間帯に沸き上げてください。太陽光の電気は売っても少なくとも同じだけ得になります。";
  @override
  String get zonAllesVerkocht =>
      "太陽光の電気はすべて売られます。家で使う電気は電力会社から来ます。電気代にとって時間帯は関係ありません。";
  @override
  String zonNettoLiever({String? rond}) =>
      "ここでは、電気を売るほうが、電力会社から買う電気の料金より得になります。家電は、パネルに日が当たっていないとき、たとえば日没後${rond == null ? '' : '（$rond頃）'}に動かすのがおすすめです。";
  @override
  String get widgetNaZonsondergang => '日没後がおすすめ';
  @override
  String autoMorgenZon(String kwh) =>
      "明日は太陽光で車に約${kwh}kWh入ります。今夜は、明日の朝に必要な分だけ充電してください。";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "電動自転車", 'laptop' => "ノートパソコン", 'phone' => "スマートフォンやモバイルバッテリー", 'tools' => "電動工具のバッテリー", 'mower' => "ロボット芝刈り機", _ => id };
  @override
  String get kleineApparatenVraag => "太陽光で充電したいものは？";
  @override
  String get kleineApparatenUitleg => "「今日」に、パネルの発電が足りる時間を表示します。充電器の電力は目安です。";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "$van〜$totはパネルの発電で足ります：${namen.join('、')}。";
  @override
  String get balkonsetKnop => "ベランダ用パネル";
  @override
  String get salderenKlopt => "その通り";
  @override
  String get salderenAnders => "うちは違います";
  @override
  String get salderenToch => "それでも自宅の太陽光で動かしますか？";
  @override
  String get salderenDagzinAan => "いちばん良い時間を表示";
  @override
  String get huisgenootVraag => "ご家族と暮らしていますか？家族とつなぐと、動いている家電をお互いに見られます。";
  @override
  String get autoThuisVraag => "日中、車が家にあるのはいつですか？";
  @override
  String get autoAlleenWeekend => "週末だけ";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "今日は日差しが少なめ。$dagまで待ちましょう。" : "明日は日差しが少なめ。$dagまで待ちましょう。";
  @override
  String batterijNietGerekend(String waar) => "家庭用蓄電池なしで計算しています。お持ちですか？$waarで追加してください。";
  @override
  String salderenZin(String plaats) =>
      "$plaatsでは通常ネットメータリングです。売電した分は買った分から差し引かれます。そのため時間帯は電気代にほとんど影響しません。";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'いつ知らせますか？';
  @override
  String get wanneerOchtend => '朝';
  @override
  String get wanneerAvond => '前の晩';
  @override
  String get wanneerMoment => 'その時に';
  @override
  String get wanneerAllebei => '朝と前の晩';
  @override
  String get wanneerMomentUitleg => '家電をつける時に通知が届きます。';
  @override
  String get kanaalDag => '今日のお知らせ';
  @override
  String get kanaalDagUitleg => '家電にいちばんよい時間';
  @override
  String get stilVraag => 'しばらくアプリを開いていなかったため、アプリは通知を止めていました。お出かけでしたか？';
  @override
  String get stilTerug => 'はい、戻りました';
  @override
  String get stilGeen => '通知はいりません';
  @override
  String get ietsAnders => 'その他';
  @override
  String get balkonsetTelt => 'ベランダ用ソーラーも含みます。';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? '今日は日差しが少なめ。安い時間：$venster。' : '明日は日差しが少なめ。安い時間：$venster。';
  @override
  String get proefVoorbijGrijs => '無料体験は終わりました。今日は日差しが少ないので、見逃すことはありません。';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => '日差し：$window。';
  @override
  String redenWisselend(String window) => '晴れたり曇ったり：$window。';
  @override
  String meldingLaterStart(String tijd) =>
      '後で設定する場合は、$tijd頃に始まる設定を選んでください。';
  @override
  String laatRondStarten(String tijd) => '$tijd頃に始まるようにする';
  @override
  String get timerWeetNietUitleg =>
      'タイマーの種類が分からない場合は、スタートする時刻をアプリがお知らせします。';
  @override
  String regelTimerAanname(String uren) =>
      'アプリは最大$uren先まで設定できるタイマーを想定しています。';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'その他';
  @override
  String get grpPlaatsPanelen => '場所とパネル';
  @override
  String get grpMeldingenThuis => '通知と在宅';
  @override
  String get tipsTitel => 'ヒント';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'ここでは、太陽光の電気の買取額が電力会社から買う電気の料金より高くなっています。そのため、自分で使ってもお金の得にはなりません。アプリが金額を表示しないのはそのためです。';
  @override
  String get maandBlokken =>
      'ここでは、料金は時間帯ではなく、1か月に使う電気の量で決まります。';
  @override
  String get gratisTot24Kwh =>
      'この時間帯に無料になるのは1日24kWhまでです。それを超えた分は、ほかの時間帯でいちばん安い料金になります。契約内容をご確認ください。';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "$jaar年まではネットメータリング（相殺）が続きます。それまでは、時間帯を変えても電気代はあまり変わりません。その後：$kop。";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "$jaar年まではネットメータリング（相殺）が続きます。「$tariefTerugKort」の欄には、送り返した電気1kWhあたりに電力会社が支払う金額を入力してください。$jaar年から計算に使われます。わからない場合は空欄のままにしてください。";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))}を使用";
  @override
  String extraTijdstipKwh(String kwh) =>
      "そのうち$kwhは時間帯のおかげで増えた分";
  @override
  String waaromGebruikt(String kwh) =>
      "この運転は$kwhを使います。";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "今スタートすると、すべて太陽光でまかなえます。"
      : pct >= 50
          ? "今スタートすると、大部分を太陽光でまかなえます。"
          : "今スタートすると、一部を太陽光でまかなえます。";
  @override
  String get faqTitel =>
      "よくある質問";
  @override
  String get faqNietErbij =>
      "知りたいことが載っていませんか？メッセージを送ってください。";
  @override
  String get faqAlleenEngels =>
      "この回答は、今のところ英語のみです。";
  @override
  String get aannameThuis =>
      "アプリは、日中は誰かが家にいるものとして計算しています。";
  @override
  String kloptNietPad(String a, String b) =>
      "違う場合は「$a」→「$b」で変更してください。";
  @override
  String get perWeekAanname =>
      "これは一般的な回数で、ご自身で入力したものではありません。違う場合は「$voorstelAanpassen」をタップしてください。";
  @override
  String get perWeekUitleg =>
      "この回数をもとに、アプリは家電ごとにその週で日当たりのよい日を選びます。今日のプランは変わりません。ダッシュ（–）は、まだ回数がなく、その家電には週のおすすめがないという意味です。";
  @override
  String get tijdAanpassen =>
      "時刻を変更";
  @override
  String get anderMoment =>
      "別の時刻にスタートした";
  @override
  String get anderMomentUitleg =>
      "時刻を選んでください。その時刻の太陽光で計算します。";
  @override
  String dagMeesteZon(String venster) =>
      "$venster頃がいちばん日が当たります。";
  @override
  String get dagPlanKomt =>
      "時刻入りのプランは前日に「$morgen」に表示されます。";
  @override
  String get zonKaartWaarom =>
      "パネルがない場合、太陽で電気代は変わりません。雨が降るかどうかは、アプリではわかりません。";
  @override
  String get plaatsGeenPostcode =>
      "郵便番号では検索できません。お住まいの市町村名か、近くの大きな市の名前を入力してください。";
  @override
  String get dakPlatUitleg =>
      "$dakPlat：陸屋根に、架台で傾けて設置。$dakPlatLiggend：パネルを本当に水平に置いている場合。";
  @override
  String widgetStart(String tijd) =>
      "$tijd開始";
  @override
  String get eenHuisgenoot =>
      "家族の誰か";
  @override
  String get terugOpDieTelefoon =>
      "取り消しはそのスマートフォンでのみできます。";
  @override
  String get zelfInvullen =>
      "いいえ、自分で入力する";
  @override
  String get proefAppleVraagt =>
      "続いて、Appleの画面で無料（0円）の購入を確認するよう求められます。料金はかかりません。";
  @override
  String proefStartIosLater(int dagen) =>
      "iPhoneとiPadでは、「$instellingen」→「$volledigTitel」の「${proefStartKnop(dagen)}」ボタンでご自身で無料体験を開始します。自動で支払いが発生することはありません。";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "$instellingen → $grpHulp → $feedbackTitelからご連絡ください。";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "製品版を見る";
  @override
  String get typJePlaats =>
      "地域名を入力";
  @override
  String get geenGpsRegel =>
      "アプリは位置情報を求めません。地域名を入力するだけです。";
  @override
  String get huisgenootStart =>
      "家族がすでにSunMomentを使っていますか？コードを読み取るか貼り付ける";
  @override
  String get huisgenootStartGeen =>
      "つながりました。家族の設定はまだ届いていません。ここで質問に答えてください。";
  @override
  String get huisgenootStartOffline =>
      "インターネットにつながっていません。あとでもう一度試すか、ここで質問に答えてください。";
  @override
  String herinnerMeOm(String tijd) =>
      "$tijdに知らせる";
  @override
  String herinneringGezet(String tijd) =>
      "$tijdに通知が届きます。";
  @override
  String get gewoneDagLabel =>
      "天気予報がありません。今の季節のふつうの日として表示しています。";
  @override
  String get verwachtingTeOud =>
      "最後の天気予報は3日以上前のものなので、もう使っていません。";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "タイマーを$urenに · $tijd頃に終了";
  @override
  String timerOpStart(String uren, String tijd) =>
      "タイマーを$urenに · $tijd頃に開始";
  @override
  String get andersMenu =>
      "別の時間";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "今日は通知がありません。それで正常です。日差しが十分な日に、またアプリからお知らせします。"
          : "今日は通知がありません。それで正常です。日差しが十分な最初の日に、またアプリからお知らせします。予報では$dagです。";
  @override
  String get exportWeetJe =>
      "昨年、電力網に戻した電気の量がわかりますか？わかると、アプリの計算がより正確になります。";
  @override
  String get invullen =>
      "入力する";
  @override
  String get welkomKlein =>
      "アカウント不要 · 短い質問がいくつかあるだけ";
  @override
  String get instellingenBewaard =>
      "設定は保存されています。";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "この時間帯はパネルによく日が当たります。そのため今回の運転は、${bijnaAlles ? 'ほぼすべて' : '大部分'}自宅の電気でまかなえます。";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "欲しい機能（かっこの中にxを入れてください）：\n[ ] 自分の国の1時間ごとの電気料金（市場連動型）\n[ ] 家庭用蓄電池を電力網から充電\n[ ] その他：\n";
  @override
  String get huisNogEenTelefoon =>
      "スマートフォンをもう1台つなげる";
  @override
  String get huisWatGedeeld =>
      "何が共有されますか？";
  @override
  String get huisTelefoonNaam =>
      "このスマートフォンの名前は？";
  @override
  String get huisTelefoonNaamUitleg =>
      "この名前は家族だけに表示されます。例：はなこ";
  @override
  String huisGekoppeldMet(String namen) =>
      "接続中：$namen";
  @override
  String get nieuweTelefoonTitel =>
      "このスマートフォンでまだ必要なこと";
  @override
  String get nieuweTelefoonUitleg =>
      "いくつかの項目はファイルで移せません。ここで設定してください。";
  @override
  String get nieuweTelefoonHuis =>
      "家族とつなげていましたか？できれば先に古いスマートフォンで解除してください。そのあと、このスマートフォンをもう一度つなげてください。";
  @override
  String get nieuweTelefoonHuisKnop =>
      "このスマートフォンをつなげる";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "${datumKort(eind)}から、売電する電気の受取額が減ります。このアプリがいちばん役立つのはそのときです。";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? '今日' : '明日'}の$vensterは、電気がいつもよりずっと高くなります。";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? '今日' : '明日'}は、時間帯による差がほとんどありません。";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "$van〜$totは売電するとお金がかかります。その時間はできるだけ自宅で使いましょう。";
  @override
  String get uurWilIk =>
      "この機能がほしいと伝える";
  @override
  String get contractCheckAuto =>
      "車はこの計算に入っていません。ご家庭では、おそらく車がいちばん大きな差になります。";
  @override
  String get contractCheckGroot =>
      "家庭用蓄電池とヒートポンプは含まれません。結果は洗濯機、食器洗い機、乾燥機だけのものです。";
  @override
  String get tariefStaatOp =>
      "年間の精算書に載っています。";
  @override
  String tariefResultaat(String gap) =>
      "いまは、自宅で使うほうが売電より1kWhあたり${approx(gap)}お得です。";
  @override
  String get exportPerUur =>
      "売電の単価が1時間ごとに変わる";
  @override
  String get exportPerUurUitleg =>
      "その場合、アプリは1時間ごとに市場価格で計算します。電力会社の手数料や上乗せ分はアプリにはわかりません。金額は目安です。売電の単価が固定ですか？その場合はオフのままにしてください。";
  @override
  String get uurTerugGeenBedrag =>
      "売電の単価が1時間ごとに変わります。アプリが金額を計算できるのは今日の分だけです（今日の価格と、あなたの1kWhあたりの価格を使います）。そのため、ここでは金額ではなくkWhを表示しています。";
  @override
  String somUurTerug(String gap) =>
      "売電の単価が1時間ごとに変わります。アプリは、ふだんの時間帯と比べて計算します。「1日の平均のあなたの価格 − 日差しのある時間帯の市場価格（その時間の日差しの量で重み付け）」です。今日は1kWhあたり$gapです。売電にかかる電力会社の手数料は、アプリにはわかりません。";
  @override
  String get tariefKostenHoe =>
      "売電手数料はどのように支払いますか？";
  @override
  String get tariefKostenPerKwh =>
      "1kWhあたり";
  @override
  String get tariefKostenVast =>
      "月額または段階制の固定額";
  @override
  String get tariefKostenVastUitleg =>
      "固定額は1回ごとの計算には入れません。日差しで1回洗濯しても金額は変わらないためです。ただし、売電量が減ると、より低い段階になることがあります。";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "残り（${approxKwh(kwh)}）は電力網からです。" : "残り（${approxKwh(kwh)}）：$from〜$to。";
  @override
  String get autoOp1FaseMeer =>
      "1相なら、太陽光でまかなえる分が増えます。";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "車：${today ? '今日' : '明日'}は余る太陽光が少なめです。それでも充電が必要なら、$from〜$toが一番よく発電します。";
  @override
  String get ampMinUitleg =>
      "充電電流を下げられない場合は、上と同じ値を選んでください。";
  @override
  String get autoDeelsNet =>
      "一部は電力網からになります。";
  @override
  String get autoZelf =>
      "はい、充電器が自動で調整します";
  @override
  String warmtepompProgramma(String from, String to) =>
      "給湯：ヒートポンプ給湯機の沸き上げ時間を$from〜$toに設定してください。";
  @override
  String get warmtepompTemperatuur =>
      "アプリが決めた値：天気予報のある日は気温で計算します。18°C以上では0、氷点下では全出力、その間は一部として計算します。";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "車が家にある場合は、$from〜$toに${amps}Aで充電できます。";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "蓄電池：今夜${approxKwh(kwh)}${ochtend ? '、朝まで足ります' : tot == null ? '' : '、${approx(tot)}まで足ります'}";
  @override
  String accuVolRond(String tijd) =>
      "蓄電池は$tijd頃満充電になります。その後、太陽光の電気は電力網へ流れます。家電を使うのに最適な時間です。";
  @override
  String get accuVangtAlles =>
      "蓄電池が満充電にならないので、余った電気はすべて蓄電池にたまります。そのため時刻はあまり関係ありません。";
  @override
  String accuNietVol(String kwh) =>
      "蓄電池は満充電になりません（太陽光で入るのは${approxKwh(kwh)}）。日中に使う分は屋根から直接届きます。";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "車と温水器が先に太陽光を${approxKwh(kwh)}使います。その分は蓄電池に入りません。"
          : car
              ? "車が先に太陽光を${approxKwh(kwh)}使います。その分は蓄電池に入りません。"
              : "温水器が先に太陽光を${approxKwh(kwh)}使います。その分は蓄電池に入りません。";
  @override
  String get omvormerGrens =>
      "パワコンの最大出力";
  @override
  String get omvormerGrensUitleg =>
      "空欄＝上限なし。出力は本体またはそのアプリに書いてあります。";
  @override
  String omvormerVeelMeer(String panels) =>
      "パネルの合計（$panels）よりかなり大きい値です。数字は合っていますか？入力ミスはすべての予報に影響します。";
  @override
  String omvormerVeelMinder(String panels) =>
      "パネルの合計（$panels）よりかなり小さい値です。数字は合っていますか？晴れた日でもアプリはこれ以上を計算しません。";
  @override
  String get basisVerbruik =>
      "家がいつも使う電力（およそ）";
  @override
  String leegIsAanname(String v) =>
      "空欄＝$v（アプリが決めた値）。";
  @override
  String get avondVerbruik =>
      "家が夜に使う電力（およそ）";
  @override
  String get boilerVermogen =>
      "温水器の出力";
  @override
  String get ogWegVerbruik =>
      "留守のとき、1日あたり";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "$van〜$totの間、セットは家の使用量より${approx(watt)}多く発電します。充電や$wattまでの機器に良い時間です。";
  @override
  String get balkonAllesZelf =>
      "今日セットが発電する分は、家がすでに自分で使っています（冷蔵庫、ルーター）。何も計画する必要はありません。";
  @override
  String get aannamesTitel =>
      "アプリは何をもとに計算しますか？";
  @override
  String get aannameEigen =>
      "アプリが決めた値";
  @override
  String get aannameZelf =>
      "入力済み";
  @override
  String aannameHuis(String thuis, String weg) =>
      "家電を除いた家の使用量：在宅時は$thuis、不在時と夜間は$weg。";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "パワコン：上限は未入力です。アプリはパネルの出力で計算します。" : "パワコン：最大${kw}kW。";
  @override
  String aannameVerlies(int pct) =>
      "パネルの電気のうち${percent(pct)}は配線、パワコン、パネルの汚れで失われます。PVGIS（欧州委員会）の標準値です。";
  @override
  String aannameBoiler(String kw, String duur) =>
      "温水器：${kw}kW、1日$duur。";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "ベランダ用パネル：出力は未入力です。アプリは$wattで計算します。これはベランダ用パネルの上限で、ご自身のセットの出力ではありません。"
          : "ベランダ用パネル：最大$watt。";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "ここでは、セット全体の出力は最大${watts}Wまでです。";
  @override
  String get stekkerRegelsVerschilt =>
      "何ワットまで使えるか、自分でつないでよいかは国によって違います。";
  @override
  String get stekkerRegelsKnop =>
      "お住まいの地域のルールを見る";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "ベランダ用パネル：出力は未入力です。アプリは${usual ? '一般的な大きさの' : ''}$wattで計算します。何ワットまで認められるかは国によって異なります。";
  @override
  String get aannameBron =>
      "出典のある数値";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "日中の在宅：${overdag == null ? '日によって違う' : overdag ? 'はい' : 'いいえ'}。${terug == null ? '' : "$terug頃帰宅。"}";
  @override
  String kwhVaatwasser(String kwh) =>
      "このアプリでは食器洗い機1回を約${kwh}kWhとして数えます。";
  @override
  String kwhDroger(String kwh) =>
      "このアプリでは乾燥機1回を約${kwh}kWhとして数えます。";
  @override
  String get linkNietOpen =>
      "リンクを開けませんでした。アドレスをクリップボードにコピーしました。";
  @override
  String get controleTitel =>
      "自分で確かめる方法";
  @override
  String get controleOpbrengst =>
      "1日の発電量：パワコンのアプリと比べてください。";
  @override
  String get controleNet =>
      "売電が減った分：メーターの数値を見てください。";
  @override
  String get controleBesparing =>
      "節約額：これは推定です。測ることはできません。";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'ここで変更した内容はすぐに保存されます。';
  @override
  String get planVerandertVraag =>
      'プランが変わります。続けますか？';
  @override
  String get doorgaanKnop =>
      '続ける';
  @override
  String gewijzigd(String wat) =>
      '変更しました：$wat';
  @override
  String get ongedaanGemaakt =>
      '元に戻しました。';
  @override
  String get paneelMinder =>
      'パネルを1枚減らす';
  @override
  String get paneelMeer =>
      'パネルを1枚増やす';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat：週1回減らす';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat：週1回増やす';
  @override
  String get anderDakVraag =>
      '屋根も変わりましたか？';
  @override
  String get anderDakJa =>
      'はい、別の屋根です';
  @override
  String get zelfdePanelen =>
      'いいえ、同じパネルです';
  @override
  String get vorigeInstellingenTerug =>
      '前の設定に戻す';
  @override
  String get vorigeInstellingenUitleg =>
      '設定を引き継ぐ前の状態に戻します。24時間以内ならできます。';
  @override
  String get terugzetten =>
      '戻す';
  @override
  String get allesWissen =>
      'すべて消して最初からやり直す';
  @override
  String get nietAllesGewist =>
      'すべてを消すことはできませんでした。もう一度お試しください。';
  @override
  String get allesWissenUitleg =>
      'このスマートフォンの設定と節約の記録が消えます。購入はそのまま残ります。';
  @override
  String get wissenKnop =>
      '消す';
  @override
  String get nlVoorlichting =>
      'オランダの消費者向け情報機関';
  @override
  String get woordenlijstTitel =>
      '用語集';
  @override
  String get paarDagenWeg =>
      '数日間、留守にします…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('ネットメータリング',
            '電力網に流した電気を、電力網から使った電気と相殺するしくみです。'),
        ('売電手数料',
            '電力網に流した電気について、電力会社が請求する費用です。'),
        ('WpとkWp',
            'ワットピーク：強い日差しを当てる標準試験でパネルが出す出力です（1,000\u00A0W/m²、25\u00A0°C）。屋外ではふつう少し低く、寒くて晴れた日には高くなることもあります。1kWpは1,000Wpです。'),
        ('パワコン（パワーコンディショナー）',
            'パネルの電気を家で使える形に変える機器です。'),
        ('容量料金',
            '使った合計だけでなく、一度に使った最大の電力にも料金がかかります。'),
        ('市場連動型の料金',
            '電気の料金が、電力市場の価格に合わせて1時間ごと、または30分ごとに変わります。'),
        ('売電単価',
            '電力網に流した電気1kWhごとに受け取る金額です。'),
        ('運転',
            '家電が1回動くことです。たとえば洗濯1回です。'),
        ('自宅の太陽光',
            '自宅のパネルの電気を、その場で自分で使う分です。'),
        ('市場価格',
            '電力市場での電気の値段です。税金や電力会社の費用は含みません。'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => '太陽が戻ってきました';
  @override
  String get meldingenUit => '通知はオフです';
  @override
  String get hulpTandwiel =>
      'ここでの「設定」は、スマートフォン本体の設定（歯車のアイコン）のことです。SunMomentの設定ではありません。';
  @override
  String get hulpLaatZien => 'うまくいかないときは、手伝ってくれる人にこの画面を見せてください。';
  @override
  String get hulpAndereTelefoons => 'ほかのスマートフォン';
  @override
  String get testNietGezien => '届きませんでしたか？';
  @override
  String get watTeldeMee => 'カウントされたもの';
  @override
  String get weggehaald => '削除しました';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${balkon ? 'ベランダ用ソーラーセット' : '屋根'}から${approxKwh(kwh)}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "この時間帯のおかげで、${balkon ? 'ベランダ用ソーラーセット' : '自宅の屋根'}から${approxKwh(kwh)}多く使えます";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "この運転は${balkon ? 'ベランダ用ソーラーセット' : '屋根'}から${approxKwh(kwh)}を受け取ります。使う電気の${approxPercent(pct)}です。";
  @override
  String waaromTijdstip(String kwh) =>
      "その差の${approxKwh(kwh)}は、時間帯のおかげで増えた分です。これを節約として数えます。";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "これらの運転は、余っている${withKwh(over)}のうち${approxKwh(kwh)}を使います。";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "${isToday ? '今日' : '明日'}の予想：ベランダ用ソーラーセットから${approxKwh(kwh)}";
  @override
  String get batterijNietOplost =>
      "蓄電池でも解決できないこと：満タンになると、残りは電力網に流れます。くもりの日は満タンになりません。そのときは太陽の電気を直接使うことが大切です。また、夜に電気を多く使う運転をすると、深夜の前に空になります。";
  @override
  String get batterijNetLaden =>
      "電力網からの充電は、まだ計算に入れていません。";
  @override
  String get batterijNetLadenStand =>
      "夜に電力網から充電していますか？その場合は、朝に「$accuStandVraag」で今の充電量を入力してください。";
  @override
  String get accuBruikbaarHulp =>
      "蓄電池のアプリでは、これを予備（リザーブ）と呼ぶことがよくあります。予備が${percent(10)}なら${percent(90)}を選んでください。容量がすでに使える部分なら${percent(100)}を選んでください。";
  @override
  String get meerOverBatterij =>
      "蓄電池について詳しく";
  @override
  String get onlineThuisnetwerk =>
      "アプリを開いている間、つないだ機器は自宅のネットワーク内で読み取ります。インターネットは通らないので、この一覧には出ません。";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "蓄電池" : "蓄電池${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "空";
  @override
  String ogTegelLaagst(int pct) =>
      "最低${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "$tijd頃";
  @override
  String ogRendement(int pct) =>
      "蓄電池に入った電気のうち、戻ってくるのは約${percent(pct)}です。この数字はリチウム電池のメーカー1社のものです（Tesla Powerwall 3、2023年のデータシート）。";
  @override
  String ogRendementLood(int pct) =>
      "鉛蓄電池に入れた電気のうち、戻ってくるのは約${percent(pct)}です。この数値は米国エネルギー省向けの調査（PNNL、2020年）によるものです。";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "アプリが決めた値：日が出ていないとき、家は夜に${avondKw}kW、深夜に${nachtKw}kW使います。${warmtepompKw == null ? '' : "ヒートポンプは日没後も数えます：約${warmtepompKw}kW。"}";
  @override
  String accuBesparing(String van, String tot) =>
      "家庭用蓄電池がある場合、節約として数えるのは、ふつうの時間（$van〜$totの開始）に運転した場合とくらべて、電力網から買う電気が減った分です。蓄電池も含めて30分単位で計算します。";
  @override
  String get geldBatterijOnbekend =>
      "家庭用蓄電池がありますが、アプリはその容量を知りません。そのため、ここには金額を表示しません。「$instellingen → $grpPlaatsPanelen → $grpDak」で容量を入力すると、蓄電池を含めて計算します。";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "不要です";
  @override
  String timerZetVanaf(String tijd) =>
      "$tijd以降にタイマーをセットしてください。";
  @override
  String nuNietsMelding(String tijd) =>
      "今は何もしなくて大丈夫です。$tijdに通知が届きます。";
  @override
  String get landGewijzigdPrijzen =>
      "国を変更しました。料金の設定は消去されました。";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'この翻訳はまだ確認されていません。間違いを見つけたら、お知らせください。';
  @override
  String get nogNietNagekeken => '未確認';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "すべて込みで、その時間は平均で1kWhあたり$prijsです。";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "すべて込みで、その時間はお金を受け取れます：平均で1kWhあたり$prijs。";
  @override
  String get autoNaApparaten =>
      "充電は、ほかの家電が終わってから始めてください。同時には動かさないでください。";
  @override
  String get uurprijsGeenBedrag =>
      "時間ごとの料金では、1kWhの価値が毎時間変わります。お住まいの地域の料金は、アプリはまだ把握していません。そのため金額ではなくkWhを表示します。";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "運転中のあなたの料金（すべて込み）：平均で1kWhあたり$prijs。その日のふつうの時間（$van〜$tot）：平均で$gewoon。";
  @override
  String get tipEigenDroger =>
      "お使いの乾燥機で計算しています（「$instellingen → $grpApparaten」を参照）。";
  @override
  String get uurGeenZon =>
      "パネルがあれば、アプリは自宅の太陽に合わせて計画します。晴れた時間は自分の電気がいちばん安くなります。くもりの日は電力会社のアプリを確認してください。";
  @override
  String get uurGeenLeverancier =>
      "安い時間は電力会社のアプリで確認してください。";
  @override
  String get uurKiesZelf =>
      "安い時間を自分で選ぶ";
  @override
  String get salderenGestoptTitel =>
      "ネットメータリング（相殺制度）は終了しました";
  @override
  String get salderenGestoptTekst =>
      "自宅で使う太陽の電気は、売る電気より価値が高くなりました。新しい売電単価と売電手数料を入力すると、金額が正しくなります。";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "無料体験のうち、アプリがプランを出した日数：$dagen日。まだ運転を一度も記録していないため、節約は数えられていません。";
  @override
  String get nooitVanzelf =>
      "何もする必要はありません。自動で支払いが行われることはありません。";
  @override
  String get koopGratisDal =>
      "無料のまま：今日の安い時間帯。";
  @override
  String koopVia(String winkel) =>
      "お支払いは一度だけ、$winkelで行います。自動更新はありません。";
  @override
  String get proefWinkelWeg =>
      "現在App Storeから応答がないため、無料体験をまだ開始できません。インターネットに接続しているか、App Storeにサインインしているかを確認してください。";
  @override
  String get herstelNogNiets =>
      "購入はまだ見つかりません。1分ほどしてからもう一度お試しください。購入時のアカウントでサインインしているかも確認してください。";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "どの家電を使い、どのタイマーですか？";
  @override
  String get toonMijnPlan =>
      "プランを表示";
  @override
  String get timerKlaarOverUitleg =>
      "何時間後にコースが終わるかを選びます。";
  @override
  String get timerStartOverUitleg =>
      "何時間後にコースが始まるかを選びます（予約スタート）。";
  @override
  String get timerEindtijdUitleg =>
      "コースが終わる時刻を選びます。";
  @override
  String get timerGeenUitleg =>
      "ご自身で運転を始めます。時刻はアプリがお知らせします。";
  @override
  String get timerHulpKnop =>
      "自分の機械での見分け方は？";
  @override
  String get timerHulpTitel =>
      "タイマーの設定方法";
  @override
  List<String> get timerHulpStappen => [
        "洗濯物や食器を入れて、コースを選びます。",
        "「予約」ボタン（時計マークのこともあります）を、数字がアプリの表示と同じになるまで押します。",
        "スタートを押します。機械は待機して自動で始まります。そのあとアプリで「$timerGezet」をタップします。",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "見分け方：コースの時間より短い時間は選べません。3時間を選ぶと、3時間後に終わります。";
  @override
  String get timerHerkenStartOver =>
      "見分け方：1時間のように、コースの時間より短い時間を選べますか？選べるなら、このタイマーです。3時間を選ぶと、3時間後に始まります。";
  @override
  String get timerHulpMerk =>
      "呼び方はメーカーによって違います（予約スタート、終了時刻、〇時間後に終了など）。迷ったら、機械の取扱説明書をご覧ください。";
  @override
  String get zoLaten =>
      "このままにする";
  @override
  String get geenMeldingen =>
      "いいえ、通知は不要";
  @override
  String get meldingenLaterAan =>
      "$instellingen → $grpMeldingenThuisでいつでもオンにできます。";
  @override
  String get meldingHerkansing =>
      "これを朝に通知でお知らせしますか？";
  @override
  String get plaatsTypHint =>
      "最初の数文字を入力";
  @override
  String get plaatsNietGevonden =>
      "お住まいの町が一覧にありませんか？いちばん近い大きな町を選んでください。それで十分です。";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name：今夜は何もしなくて大丈夫です。タイマーは明日の朝に設定してください。';
  @override
  String get testMeldingKnop => 'テスト通知を送る';
  @override
  String testMeldingTitel(String titel) => '例：$titel';
  @override
  String get testMeldingUitleg =>
      'これはテストです。朝の通知はこのように表示されます。';
  @override
  String get testMeldingGestuurd =>
      'テスト通知を送りました。表示されない場合は「$hulpMelding」をご覧ください。';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'テスト通知を送れませんでした。';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "在宅と外出";
  @override
  String get stilleUrenTitel =>
      "寝ている間は予定を入れない";
  @override
  String stilleUrenTijden(String from, String to) =>
      "$from〜$to。";
  @override
  String get thuisKortIemand =>
      "日中はだれか在宅";
  @override
  String get thuisKortWeg =>
      "日中は不在";
  @override
  String thuisKortVanaf(String tijd) =>
      "$tijdから在宅";
  @override
  String get thuisKortPerDag =>
      "曜日ごとに違う";
  @override
  String get stilleUrenAanKort =>
      "睡眠中は除く";
  @override
  String wegKort(String datum) =>
      "$datumまで不在";
  @override
  String tariefKortKaal(String paid, String back) =>
      "購入$paid・売電$back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "購入$paid・売電$back・手数料$cost";
  @override
  String warmtepompKort(String kw) =>
      "ヒートポンプ：${kw}kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "デンマークでは、アプリが託送料金を1時間ごとに自動で加えます。ここには入力しないでください。";
  @override
  String get allInNettariefKies =>
      "デンマークでは、アプリが託送料金を1時間ごとに加えます。まず「$instellingen → $stroomEnPrijs」で送配電会社を選んでください。それまでは金額は表示されません。";
  @override
  String get meldingOplossen =>
      "解決する";
  @override
  String get batterijVooraf =>
      "お使いのスマートフォンがこのアプリの電池使用を制限しています。そのため通知が遅れたり届かなかったりすることがあります。アプリの電池使用を「制限なし」にしてください。";
  @override
  String proefLaterStarten({required bool zon}) =>
      "無料体験は、日差しが戻ってから始めることもできます。${zon ? 'それまでも、今日いちばん日が当たる時間は無料のままです。' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "$dagen日間の無料体験では、まだ運転もヒントもカウントされていません。日差しが少なかったためです。";
  @override
  String proefNietsGeteld(int dagen) =>
      "$dagen日間の無料体験では、まだ運転もヒントもカウントされていません。";
  @override
  String get thuisWisselt =>
      "日によって違う";
  @override
  String get thuisWisseltDagen =>
      "日中に誰かが家にいる曜日をタップしてください。";
  @override
  String get thuisWisseltMeer =>
      "曜日ごとの時刻は「$instellingen → $grpMeldingenThuis → $grpThuisWeg」で選べます。";
  @override
  String get hintNacht =>
      "夜は避けたいですか？";
  @override
  String get nieuwTijden =>
      "開始時刻をこれまでより正確に選ぶようになりました。そのため、いつもと違う時刻になることがあります。";
  @override
  String get nieuwOverdagWeg =>
      "昼間は留守ですか？出かける前にするとよいことと、帰宅後にするとよいことをお知らせするようになりました。";
  @override
  String get nieuwAutoZon =>
      "車の充電を、自宅の太陽光でできる時間に案内することが増えました。";
  @override
  String get nieuwLangApparaat =>
      "プールのポンプなど何時間も動く機器には、いちばん日差しの強い時間帯を選ぶようになりました。";
  @override
  String get nieuwTimerStap =>
      "タイマーは2時間または3時間刻みですか？家電の設定で選べるようになりました。タイマーに合った案内になります。";
  @override
  String get nieuwKoppelenZon =>
      "新機能：メーター、パワコン、家庭用蓄電池を、たいていは自宅のWi-Fiでつなげます。パネルがいま実際に発電している量と、余っている量をアプリが表示します。";
  @override
  String get nieuwKoppelenAccu =>
      "新機能：パワコンや蓄電池を、たいていは自宅のWi-Fiでつなげます。蓄電池がいま実際にどれだけ充電されているか、パネルがどれだけ発電しているかをアプリが表示します。";
  @override
  String get nieuwKoppelenMeter =>
      "新機能：スマートメーターを自宅のWi-Fiでつなげます。いま家が電力網から使っている量をアプリが表示します。読み取りだけ、自宅だけです。";
  @override
  String get nieuwGrafieken =>
      "「$meerKnop」に新しく「$grafiekTitel」ができました。連携した機器が計測した量を、日ごとにも見られます。";
  @override
  String get nieuwGrafiekenPrijzen =>
      "「$meerKnop」に新しく「$grafiekTitel」ができました。今日の電気料金と、わかりしだい明日の料金も見られます。";
  @override
  String get nieuwHuisgenoten =>
      "家族のスマートフォンは、10分間有効の招待でつなげるようになりました。すでにつながっているスマートフォンが新しいほうを承認します。そのあとは、連携した機器と計測データも共有されます。";
  @override
  String get nieuwSleutels =>
      "新機能：機器のキーをバックアップに入れられます。あなただけが知っているパスフレーズで暗号化されます。新しいスマートフォンで機器をもう一度連携する必要がなくなります。";
  @override
  String get nieuwJapan =>
      "新機能（日本）：お住まいのエリアのJEPXの電気料金をアプリが表示できるようになりました。料金が1時間ごとに変わる契約なら、「$contractUur」を選んでください。";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "家庭用蓄電池の容量は？";
  @override
  String get accuWeetNiet =>
      "わからない";
  @override
  String get accuZonderGrootte =>
      "容量がないと、アプリは夜の推定を出しません。容量は蓄電池のアプリか取扱説明書に載っています。";
  @override
  String get accuHint =>
      "容量を入力すると、アプリが夜を推定します。";
  @override
  String get accuBruikbaar =>
      "使える割合";
  @override
  String get accuRendement => "充放電効率（仕様書の値）";
  @override
  String get accuVermogen =>
      "充電・放電の上限";
  @override
  String accuStandaard(String v) =>
      "わからなければ、このままで大丈夫です。アプリは$vで計算します。";
  @override
  String get accuStandVraag =>
      "今どのくらい充電されていますか？";
  @override
  String accuStand(int pct, String tijd) =>
      "残量：${percent(pct)}（$tijd時点）。アプリはここから計算します。";
  @override
  String get accuUitlegTitel =>
      "アプリの蓄電池の推定方法";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "アプリは30分単位で計算します。\n\n蓄電池は、家と予定した家電が使わない太陽の電気だけで、設定した速さまで充電されます。日が出ていないときは家に電気を送ります：夜は${avondKw}kW、深夜は${nachtKw}kW（アプリが決めた値）。入れた電気のうち約${percent(rt)}が戻ります。この数値は1社のものです（Tesla Powerwall 3、2023年のデータシート）。お使いの蓄電池では違うことがあります。残量がわからないときは前日の見積もり、それもなければ「深夜0時に空」とします。すべて見積もりです。";
  @override
  String accuTot(String tijd) =>
      "$tijd頃まで足ります。";
  @override
  String get accuTotOchtend =>
      "朝まで足ります。";
  @override
  String accuRij(String name, String tijd) =>
      "$name：今夜$tijdから、蓄電池の電気で";
  @override
  String accuAuto(String kwh) =>
      "推定：蓄電池から約${kwh}kWh。車が使った分は、夜に家では使えません。";
  @override
  String accuWhyStartStand(String kwh) =>
      "深夜0時の残量は約${kwh}kWh：入力した残量からの計算です。";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "深夜0時の残量は約${kwh}kWh：前日の推定です。";
  @override
  String get accuWhyStartLeeg =>
      "残量がわからないため、深夜0時に空だったと仮定しています。";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "お使いの蓄電池：${kwh}kWh、使える割合${percent(pct)}、充電・放電は最大${kw}kW。";
  @override
  String accuWhyLaden(String kwh) =>
      "今日は太陽で約${kwh}kWh充電されます。";
  @override
  String accuWhyHuis(String kwh) =>
      "日が沈んだあと、家がそこから約${kwh}kWh使います（冷蔵庫、照明）。";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name：蓄電池から約${kwh}kWh。";
  @override
  String accuOverzicht(String kwh) =>
      "蓄電池から家電へ：自宅の太陽光で約${kwh}kWh（推定）。";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      '今日のプランと通知から外れます。';
  @override
  String get alGedaanUitleg =>
      '節約には数えません。';
  @override
  String get alGedaan =>
      'もう済んだ';
  @override
  String get alGedaanNietGeteld =>
      'もう済みました。節約には数えません。';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday ? '$naam：今日は入りません。$van〜$totは予定を入れない設定です。' : '$naam：明日は入りません。$van〜$totは予定を入れない設定です。');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday ? '$naam：今日は電源を入れる人が家にいません。' : '$naam：明日は電源を入れる人が家にいません。');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam：今日は日中の安い時間帯に入りません。都合のよいときに動かしてください。"
          : "$naam：明日は日中の安い時間帯に入りません。都合のよいときに動かしてください。");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday ? '$naam：今日は高い時間帯を避けて動かせる時間がありません。' : '$naam：明日は高い時間帯を避けて動かせる時間がありません。');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday ? '今日は、3相で充電するには太陽光の余りが足りません。最低$kw必要です。' : '明日は、3相で充電するには太陽光の余りが足りません。最低$kw必要です。');
  @override
  String autoOp1Fase(String van, String tot) =>
      '1相なら$van〜$totに充電できます（充電器か車が対応していれば）。';
  @override
  String widgetKlaar(String tijd) =>
      '$tijd終了';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop：これが見込める額です。ご家庭での実際の結果は、数週間後に「$overzichtTitel」でご覧いただけます。';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => '無料体験が始まりました';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'アプリが本当にお役に立てるようになったので、今日から$dagen日間の無料体験が始まりました。少し試してみただけでしたか？$proberen日以内に設定（$pad）を元に戻せば、この無料体験はカウントされません。これは1回だけできます。';
  @override
  String avondNachtStil(String van, String tot) =>
      '「$stilleUrenTitel」がオンです（$van〜$tot）。そのため、このお知らせは届きません。夜には何も予定しないからです。';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      '「$stilleUrenTitel」がオンです（$van〜$tot）。このお知らせは、その時間外の安い夜についてだけ届きます。';
  @override
  String get stilleUrenAuto => '車には適用されません。車は静かに充電します。';
  @override
  String get autoBoilerWarmtepompTitel => '車、温水器、ヒートポンプ';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? '今日はヒートポンプが太陽の電気を自分で使います（約${kw}kW）。家電に回る分はほとんど残りません。'
          : '明日はヒートポンプが太陽の電気を自分で使います（約${kw}kW）。家電に回る分はほとんど残りません。')
      : 'ヒートポンプが日中に太陽の電気を約${kw}kW使います。時間はそれを考慮しています。';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "更新されていません：いまは別の家が使われています。";
  @override
  String huisKoppelingHuis(String naam) =>
      "この接続は「$naam」のものです。その家を使っているあいだだけ、運転と設定を共有します。";
  @override
  String get huisAlleenZon =>
      "太陽光での運転だけが数えられます。「もう済んだ」は家族にも今日だけ表示されます。「今日はしない」は家族には表示されません。家電をスタートした時刻も家族に表示されます。";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "スマートフォン$nの設定を引き継ぐ";
  @override
  String huisInstellingenVanNaam(String name) =>
      "スマートフォンの設定を引き継ぐ：$name";
  @override
  String get huisgenootVeranderd =>
      "家族が設定を変えました。引き継ぎますか？";
  @override
  String huisgenootEigenAnders(String wat) =>
      'このスマートフォンでは別の設定：$wat。引き継ぐと、これも置き換わります。';
  @override
  String get huisgenootBekijken =>
      "見る";
  @override
  String get pauzeSamenTitel =>
      "一時停止";
  @override
  String get pauzeSamenUitleg =>
      "しばらく通知を止めます。留守にするなら、プランとウィジェットも止められます。最終日の夜には、翌日の通知が届きます。";
  @override
  String get pauzeOokPlan =>
      "プランとウィジェットも止める（留守にする）";
  @override
  String get huisToevoegenNog =>
      "家をもう1軒追加";
  @override
  String get jeGegevens =>
      "新しいスマートフォン";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      '計算ルールは公開しています';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "家";
  @override
  String get huisToevoegen =>
      "2軒目の家を追加";
  @override
  String get huisToevoegenUitleg =>
      "たとえば別荘。家ごとに場所、パネル、家電、記録が別になります。";
  @override
  String get huisToevoegenKnop =>
      "追加";
  @override
  String get huisNaamDit =>
      "この家の名前";
  @override
  String get huisNaamNieuw =>
      "新しい家の名前";
  @override
  String get huisNaamThuis =>
      "自宅";
  @override
  String get huisNaamVakantie =>
      "別荘";
  @override
  String get huisNieuwStart =>
      "新しい家は同じ設定で、記録なしで始まります。そのあと設定（$grpPlaatsPanelen）でその家の場所とパネルを選んでください。";
  @override
  String huisWisselMislukt(String name) =>
      "切り替えられませんでした。今の家（$name）のままです。あとでもう一度お試しください。";
  @override
  String huisWisselVraag(String name) =>
      "$nameに切り替えますか？その家の設定と記録でアプリが再起動します。";
  @override
  String get huisWisselen =>
      "切り替える";
  @override
  String get huisInGebruik =>
      "使用中";
  @override
  String get huisHernoemen =>
      "名前を変更";
  @override
  String get huisVerwijderen =>
      "家を削除";
  @override
  String huisVerwijderVraag(String name) =>
      "$nameを削除しますか？その家の設定と記録が消えます。元に戻せません。";
  @override
  String huisOpties(String naam) =>
      "$naamのオプション";
  @override
  String get huisAppBreed =>
      "言語、通知、購入はすべての家に共通です。家族の共有は1つの家に結び付きます。新しいスマートフォン用のファイルにはすべての家が入ります。";
  @override
  String batterijAvond(String kwh) =>
      "推定：日が沈んだあと、蓄電池から夜のために約${kwh}kWh使えます。";
  @override
  String get batterijWhyTitel =>
      "蓄電池の推定方法";
  @override
  String get batterijWhyRendement =>
      "入れた太陽光の電気のうち約89%が戻ってきます。一部は充電のとき、一部は放電のときに失われます。この数値は1社のメーカーのものです（Tesla Powerwall 3、2023年のデータシート）。お使いの蓄電池では異なる場合があります。";
  @override
  String get batterijWhyOnzeker =>
      "これは推定です。日差し、実際の使用量、蓄電池の残量によって変わります。";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "プールのポンプ";
  @override
  String get ogGeneratorKnop =>
      "発電機";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "発電機を$duur動かします（${kw}kW）。";
  @override
  String get ogGeneratorUren =>
      "どのくらいの時間ですか？";
  @override
  String get ogGeneratorKw =>
      "バッテリーに入るのは何kWですか？";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "その日のバッテリーが一番減ったときに+${kwh}kWhとして数えます。数値はご自身で入力したものです。";
  @override
  String ogGenerator(String kwh) =>
      "発電機：+${kwh}kWh";
  @override
  String get ogInProcent =>
      "%で";
  @override
  String get ogInVolt =>
      "ボルトで";
  @override
  String get ogVoltUitleg =>
      "6時間、充電も放電もしていないときに電圧を測ってください。たとえば朝早く、パネルに日が当たる前に、できるだけ多くの機器を切った状態で測ります。電気を使っている最中は、実際より空に近く見えます。表はTrojanのもので、液式鉛蓄電池・25°Cの値です。AGMやゲルでは目安です。";
  @override
  String get inAgenda =>
      "カレンダーに追加";
  @override
  String agendaTitel(String apparaat) =>
      "$apparaatをオン";
  @override
  String get agendaMislukt =>
      "このスマートフォンにカレンダーが見つかりません。";
  @override
  String get csvKnop =>
      "記録を表で書き出す（CSV）";
  @override
  String get fooiUitleg =>
      "チップは、天気・電気料金・家族との共有のためのサーバー代と、GitHubなど開発そのものの費用に充てられます。そのおかげで、SunMomentは広告もアカウントもなく、支払えない人も無料で使えます。チップは任意です。チップを贈っても、使える機能は増えません。";
  @override
  String fooiKnop(String prijs) =>
      "チップ$prijs";
  @override
  String get fooiDank =>
      "チップをありがとうございます。";
  @override
  String get fooiMinder =>
      "1つ減らす";
  @override
  String get fooiMeer =>
      "1つ増やす";
  @override
  String get fooiAantal =>
      "チップの数";
  @override
  String get fooiAantalInPlay =>
      "2つ以上贈る場合は、Google Playの支払い画面で数量を選べます。";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "1kWhあたりのご自身の料金";
  @override
  String get allInUitleg =>
      "市場連動型の料金では、市場価格より多く支払います。請求書や契約書に書かれているとおり、1kWhあたりに上乗せされる額を入力してください：税金・賦課金と電力会社のマージン（どちらも付加価値税抜き）。すると、1回ごとの費用が金額で表示されます。これらの数字がなければ、安い・高いだけが表示されます。料金を消すには欄を空にしてください。";
  @override
  String get allInBelasting =>
      "1kWhあたりの税金・賦課金（付加価値税抜き）";
  @override
  String get allInOpslag =>
      "1kWhあたりの電力会社のマージン（付加価値税抜き）";
  @override
  String get allInBtw =>
      "付加価値税";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "例：市場価格が1kWhあたり$beursのとき、1kWhあたり$prijsを支払います。";
  @override
  String beurtKost(String bedrag) =>
      "ご自身の料金で$bedrag";
  @override
  String get vergelijkFormule =>
      "ご自身の料金で平均を計算";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "アプリが把握している$uren時間の平均で、どの時間も同じ重みです。年間の請求書のほうが正確です：実際に電気を使った時間が反映されます。";
  @override
  String get voorproefTitel =>
      "年間の売電量";
  @override
  String get voorproefVeld =>
      "昨年の売電量（kWh、年間の請求書から）";
  @override
  String voorproefTekst(String kwh) =>
      "1年に${approxKwh(kwh)}を売電しています。";
  @override
  String voorproefMinder(int n, String kwh) =>
      "週$n回自宅の太陽光で運転すると、売電する電気が年に${approxKwh(kwh)}減ります。これは推定です。";
  @override
  String get voorproefStaffels =>
      "一部の電力会社は、売電手数料を段階的に請求します：一定のkWhを超えると高い額を支払います。ご自身の場合どうなるかは、契約中の電力会社にご確認ください。";
  @override
  String balkonTitel(int watt) =>
      "ベランダで${watt}Wだとどれくらいですか？";
  @override
  String get balkonUitleg =>
      "お試しです：設定は変わりません。1枚430Wpのふつうの太陽光パネルで計算します。下でセットの出力を選んでください。";
  @override
  String get balkonRechtop =>
      "垂直（ベランダの手すり）";
  @override
  String get balkonSchuin =>
      "傾斜（地面や平らな屋根）";
  @override
  String balkonJaar(String kwh) =>
      "平年で${approxKwh(kwh)}。";
  @override
  String balkonVandaag(String kwh) =>
      "今日、今の天気で：${approxKwh(kwh)}。";
  @override
  String get balkonZelfGebruik =>
      "これはパネルの発電量です。節約になるのは、その時に家で使う分だけです。残りは多くの場合、対価なしで電力網に流れます。";
  @override
  String get balkonNietOpgeslagen =>
      "これはkWhでの推定です。何も保存されていません。アプリは日陰のないベランダとして計算します。日陰があると、これより少なくなります。";
  @override
  String get stroomkaartTitel =>
      "時間ごとの料金";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "時間ごとの料金。安い：$goedkoop。高い：$duur。";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "ご自身の料金で：1kWhあたり${approx(laag)}〜${approx(hoog)}。";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "曜日ごとの在宅";
  @override
  String get weekroosterUitleg =>
      "たとえば月曜は家、水曜は仕事。乾燥機とタイマーのない機器は、誰かが家にいるときまで待ちます。";
  @override
  String get weekroosterThuis =>
      "家にいる";
  @override
  String get weekroosterWegWisselt =>
      "外出（時間は日による）";
  @override
  String weekroosterWegTot(String tijd) =>
      "外出（$tijdから家）";
  @override
  String get weekroosterGelijk =>
      "毎日同じ";
  @override
  String get huisInstellingenOvernemen =>
      "家族の設定を引き継ぐ";
  @override
  String get huisInstellingenVraag =>
      "家族の設定を引き継ぎますか？";
  @override
  String get huisInstellingenUitleg =>
      "場所、屋根、機器、タイマー、契約と料金、送配電会社、車がもう1台のスマートフォンと同じになります。通知、言語、「$grpThuisWeg」、購入、つながりはそのままです。";
  @override
  String get huisInstellingenKnop =>
      "引き継ぐ";
  @override
  String get huisInstellingenKlaar =>
      "設定を引き継ぎました";
  @override
  String get huisInstellingenFout =>
      "うまくいきませんでした。あとでもう一度お試しください。";
  @override
  String get huisInstellingenDelen =>
      "家族にも、お住まいの場所、屋根、機器、タイマー、契約、料金、車が暗号化して届き、引き継げるようになります。自動で引き継がれることはありません。このスマートフォンの名前も表示されます。";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "設定を家族と共有する";
  @override
  String wegVanTot(String van, String tot) =>
      "留守：$van〜$tot";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "$tot（当日を含む）まで留守です。それまでプランも通知もありません。${offGrid ? "バッテリーだけを見守ります。" : ""}";
  @override
  String get wegTerug =>
      "帰ってきました";
  @override
  String get wegWidget =>
      "留守中";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "明日から留守";
  @override
  String get dakPlatLiggend =>
      '平置き（約0〜5°）';
  @override
  String get dakOostWest =>
      '東西向きの陸屋根ですか？2つの面に分けましょう';
  @override
  String get warmtepompVraag =>
      '暖房用ヒートポンプ';
  @override
  String warmtepompKw(String kw) =>
      '冬の日中に約${kw}kW';
  @override
  String get warmtepompInfo =>
      '目安です。冬はヒートポンプが日中も電気を使います。その電気はまずヒートポンプに回るため、家電に使える太陽の電気が減ります。暖かめの日は少なめに、暑い日はゼロとして計算します。日中にどれくらい使うかは、ヒートポンプのアプリで確認できるかもしれません。お湯の分はここに含めないでください。それは温水器のところで聞きます。';
  @override
  String prijsVannachtTitel(String venster) =>
      '今夜の安い時間帯：$venster';
  @override
  String get avondmeldingNacht =>
      '夜の通知：安い夜';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "アプリが送信するもの";
  @override
  String get privacyKopWeer =>
      "天気";
  @override
  String get privacyKopHuisgenoten =>
      "家族";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "アカウントは不要です。アプリから私たちが読めるデータが送られることはありません。",
        "私たちに届くのは、ご自身で送ったフィードバックだけです。",
        "家族とつながない限り、設定はすべてスマートフォンの中に残ります。市場連動型の料金の場合、スマートフォンはBunny.netからお住まいの価格エリアの価格ファイルも取得します。",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "天気予報はスマートフォン自身が取得します（ドイツ気象局DWDなどの気象機関のデータ）。ほかのインターネット通信と同じく、天気の取得先にはIPアドレスが見えます。",
        "予報は、お住まいの場所に合わせて作られます。Bunny.net上の独自の気象ファイルから広い地域をダウンロードし、スマートフォン自身がその中からお住まいの場所を選びます。そのため、誰にもお住まいの場所は知られません。ほかのインターネット通信と同じく、Bunny.netにはIPアドレスが見えますが、お住まいの場所や設定は見えません。",
        "Bright Skyは予備としてだけ使います。独自の気象ファイルから取得できない場合、AndroidのスマートフォンがBright Skyに天気を問い合わせます。その際Bright Skyには、約10kmの範囲に丸めた位置が送られます。iPhoneとiPadでは使いません。",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "家族とつなげた場合だけです。",
        "そのとき、どの家電をいつ動かしたかのリストと家の設定（場所、屋根、家電、契約）が、暗号化されてBunny.net上の小さなスクリプトを通ります。今日「もう済んだ」にした家電も一緒に送られます。これが節約として数えられることはありません。",
        "私たちには読めません。家族が設定を引き継ぐのはボタンを押したときだけで、自動では行われません。",
      ];
  @override
  String get privacyAllesLezen =>
      "すべて読む";
  @override
  String get beloftesKop =>
      "確かめられる約束";
  @override
  String get belofteAccount =>
      "アカウントなし";
  @override
  String get belofteAccountCheck =>
      "私たちのアカウントを作ることも、私たちにログインすることもありません。";
  @override
  String get belofteTracking =>
      "追跡なし";
  @override
  String belofteTrackingCheck(String online) =>
      "「$online」で、アプリの最近の通信と送信先を確認できます。";
  @override
  String get belofteData =>
      "データはあなたのもの";
  @override
  String belofteDataCheck(String waar) =>
      "$waar：すべてのデータを1つのファイルに。";
  @override
  String get belofteSom =>
      "節約はすべて計算式つき";
  @override
  String get belofteSomCheck =>
      "節約の横の(i)をタップしてください。";
  @override
  String get belofteOnafhankelijk =>
      "独立";
  @override
  String get belofteOnafhankelijkCheck =>
      "電力会社との提携はありません。広告なし、サブスクリプションなし。";
  @override
  String get helpVerbeterenTitel =>
      "SunMomentの改善に協力する";
  @override
  String get helpVerbeterenKort =>
      "いくつかの数字を、内容を確認してから送る";
  @override
  String get helpVerbeterenUitleg =>
      "SunMomentには追跡ソフトウェアがありません。協力していただける場合は、これらの数字を送ってください。メールに入る内容をそのまま下に表示しています。自動では何も送られません。メールはご自身で送り、送る前に一部を消すこともできます。";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => '約';
  @override
  String percent(Object n) => '$n%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "すべて無料でお使いいただけます";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "太陽光パネルがなく、1日中同じ電気料金です。この場合、ロックを解除するものはなく、アプリはすべて無料のままです。パネル、安い時間帯、1時間ごとに変わる料金が加わったら、$dagen日間の無料体験をここからご自身で始められます。"
      : "太陽光パネルがなく、1日中同じ電気料金です。この場合、ロックを解除するものはなく、アプリはすべて無料のままです。パネル、安い時間帯、1時間ごとに変わる料金が加わったら、そのときに$dagen日間の無料体験が始まります。";
  @override
  String get koopMens =>
      "購入代金は天気予報の費用にあてられ、広告なし・SunMomentのアカウント不要のアプリを支えています。";
  @override
  String get vergelijkEenUitleg =>
      "1日中同じ電気料金です。安い時間帯のある契約なら節約になるでしょうか。自分で見つけたプランの料金を入力してください。";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "今の料金：1kWhあたり$prijs";
  @override
  String get vergelijkGoedkoop =>
      "安い時間帯の料金（すべて込み）";
  @override
  String get vergelijkDuur =>
      "高い時間帯の料金（すべて込み）";
  @override
  String get vergelijkEigenPrijsNodig =>
      "まず自分の1kWhあたりの料金を入力してください。そうすれば比較できます。";
  @override
  String get vergelijkEenAltijd =>
      "この料金なら、今の料金の方が常に安くなります。";
  @override
  String get vergelijkUrenAltijd =>
      "この料金なら、安い時間帯のある契約の方が常に安くなります。高い時間帯の料金でさえ、今の料金より安いからです。";
  @override
  String vergelijkDrempel(int procent) =>
      "安い時間帯のある契約が得になるのは、電気の${percent(procent)}を超える量を安い時間帯に使う場合だけです。";
  @override
  String get vergelijkUurUitleg =>
      "1時間ごとに料金が変わる契約です。平均で支払った料金を、一つの固定料金と比べてみましょう。";
  @override
  String get vergelijkGemiddeld =>
      "1kWhあたりの平均支払額（すべて込み、請求書から）";
  @override
  String get vergelijkVast =>
      "比較する固定料金（すべて込み）";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "1時間ごとの料金では、この固定料金より1kWhあたり約$verschil安く支払いました。";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "この固定料金は、1時間ごとの料金で支払った額より1kWhあたり約$verschil安くなります。";
  @override
  String get vergelijkGelijk =>
      "この料金なら、ほぼ同じ金額です。";
  @override
  String get vergelijkZonderPrijzen =>
      "上の2つの料金を両方入力すると、アプリが比較します。";
  @override
  String get vergelijkGrens =>
      "ここでは1kWhあたりの料金だけを比べます。毎月の基本料金や割引は含まれないので、ご自身で比べてください。アプリは電力会社の名前を挙げません。";
  @override
  String get prijzenVeranderdTitel =>
      "電気料金は変わりましたか？";
  @override
  String get prijzenVeranderdTekst =>
      "料金は、新しい年や新しい契約などで変わることがあります。最新の請求書を確認してください。正しい料金なら、アプリの金額も正しくなります。";
  @override
  String get prijzenNakijken =>
      "料金を確認";
  @override
  String get prijzenKloppen =>
      "変わっていません";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${d.year}年${datumKort(d)}';
  @override
  String regelsNagekeken(DateTime d) =>
      "お住まいの国のルールと金額の最終確認日：${datumMetJaar(d)}";
  @override
  String get stroomEnPrijs =>
      '電気と料金';
  @override
  String get zonnepanelenGeen =>
      '太陽光パネル：なし';
  @override
  String get geenAuto =>
      '車なし';
  @override
  String autoKort(int phases, int amps) =>
      '車：$phases相、${amps}A';
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '車2台';
  @override
  String get kwhPerBeurtVraag =>
      '1回の運転で電気をどれくらい使いますか？';
  @override
  String kwhStandaard(String v) =>
      'わからない場合は$vのままにしてください。';
  @override
  String get drogerSoortVraag =>
      '乾燥機の種類は？';
  @override
  String get drogerCondens =>
      '除湿式または排気式の乾燥機';
  @override
  String get drogerWarmtepomp =>
      'ヒートポンプ式乾燥機';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'ヒートポンプ式乾燥機は電気をずっと少なく使います。1回あたり約$kwhで計算します。これは推定です。正確な値がわかる場合は、下で変更してください。';
  @override
  String get stilleUrenUitleg =>
      'この時間には、電気がいちばん安くても運転を計画しません。近所に配慮したいときに便利です。';
  @override
  String get stilleUrenVan =>
      '開始';
  @override
  String get wakkerUrenTitel =>
      '起きている時間は？';
  @override
  String get stilleUren2Titel =>
      '日中の休息時間も';
  @override
  String get stilleUrenTot =>
      '終了';
  @override
  String get resetTitel =>
      '設定を1つ元に戻しました';
  @override
  String resetTekst(String? groep) =>
      groep == null ? '起動時に設定を1つ読み込めませんでした。最初の状態に戻っています。設定画面ですべて正しいか確認してください。' : '起動時に「$groep」の設定を1つ読み込めませんでした。最初の状態に戻っています。設定画面の「$groep」で、すべて正しいか確認してください。';
  // r4-c
  @override
  String get crashKaartTitel => '問題が発生しました';
  @override
  String get crashKaartTekst =>
      'レポートを送信しますか？先に内容を確認できます。自動で送信されることはありません。';
  @override
  String get crashKaartKnop => 'レポートを見る';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => '今日はしない';
  @override
  String get vandaagNietAlle => 'すべて今日はしない';
  @override
  String get alGedaanNietOpZon => 'もう済んだ（太陽光ではない）';
  @override
  String get alGedaanTeltNiet => 'もう済みました（太陽光ではない）。節約には数えません。';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu、$naam：今日はしない／もう済んだ';
  @override
  String drogerMorgen(String tijd) => '明日の$tijdなら乾燥機も太陽光に収まります。';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      '冬は、日曜の夜にその週でいちばん洗濯に向く日をお知らせします（ある場合）。晴れた日は朝にもお知らせします。';
  @override
  String get meldingAvondSub =>
      '晴れる日の前の晩に、明日のために準備することをお知らせします。';
  @override
  String meldingGemist(int n) =>
      'ここ数日、朝の通知が$n回届きませんでした。電池を節約するため、スマートフォンがアプリを止めていることがよくあります。';
  @override
  String get balkUitlegKnop => 'バーの意味は？';
  // end r4-a2
  @override
  String get zonEnTemperatuur => '日差しと気温';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? '今日は$fromから$to頃に日差しが最も強くなります。'
          : '明日は$fromから$to頃に日差しが最も強くなります。';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? '今日は日差しが少なめです。' : '明日は日差しが少なめです。';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => '最高$graden°${fahrenheit ? 'F' : 'C'}。';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => '最高$graden°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      '洗濯物を外に干しますか？日差しと暖かさが役立ちます。雨が降るかどうかは、アプリではわかりません。';
  @override
  String somInJaar(int jaar, String som) => '$jaar年：$som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'データを1つのファイルに';
  @override
  String get verhuisUitleg =>
      '設定と記録を1つのファイルにまとめます。メールやクラウドなどで自分に送り、新しいスマートフォンのこの画面で開いてください。このファイルは、読むことができるデータのコピーでもあります。\n\nファイルにはお住まいの地域が入っています。自分以外とは共有しないでください。家族のキーは入っていないので、新しいスマートフォンはもう一度つなげてください。購入は「$instellingen」→「$volledigTitel」の「$herstelKnop」で戻せます。';
  @override
  String get verhuisBewaren =>
      'ファイルを作って共有';
  @override
  String get verhuisOpenen =>
      'ファイルを開く';
  @override
  String get verhuisVervangVraag =>
      'データを移しますか？';
  @override
  String get verhuisOverzetten =>
      '移す';
  @override
  String get verhuisKlaar =>
      '完了：データはこのスマートフォンに移りました。';
  @override
  String get verhuisFoutGeenBestand =>
      'これはSunMomentのファイルではありません。';
  @override
  String get verhuisFoutNieuwer =>
      'このファイルはSunMomentの新しいバージョンで作られています。先にアプリを更新してください。';
  @override
  String get verhuisFoutKapot =>
      'このファイルは壊れています。古いバックアップなど、SunMomentの別のファイルを選ぶか、新しいファイルを作ってください。';
  @override
  String get verhuisGeenDeelscherm =>
      'このスマートフォンでは共有できません。';
  @override
  String get verhuisHuizenOntbreken =>
      "ご注意：このファイルには使用中の家だけが入っています。";
  @override
  String get verhuisOnderwerp =>
      'SunMoment：私のデータ';
  @override
  String get verhuisNotitie =>
      'SunMomentの設定と記録です。新しいスマートフォンでSunMomentを開き、最初の画面で「$alElders → $verhuisStart」をタップしてください。あとからでも：$instellingen → $grpApp → $jeGegevens。お住まいの地域が入っているので、自分以外とは共有しないでください。';
  @override
  String get verhuisStart =>
      '新しいスマートフォンですか？バックアップからデータを戻す';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'ベランダのパネルに影がありますか？'
      : '屋根に影がかかりますか？';
  @override
  String get schaduwUitleg =>
      '太陽の前に木や家がありますか？パネルが何時頃まで、または何時頃から影になるかを選んでください。その時間は、太陽そのものではなく空からの光だけで計算します。影は季節で動くので、これは目安です。';
  @override
  String get schaduwTot =>
      '影：〜時頃まで';
  @override
  String get schaduwVanaf =>
      '影：〜時頃から';
  @override
  String get schaduwGeen =>
      'なし';
  @override
  String ampSpoken(int amps) => '$ampsアンペア';
  @override
  String kwhSpoken(int kwh) => '$kwhキロワット時';
  @override
  String get autoKlaarVraag =>
      '何時までに車を満充電にしますか？';
  @override
  String get autoKwhVraag =>
      'ふだん何kWh充電しますか？';
  @override
  String get autoKwhUitleg =>
      'ふだんの充電でバッテリーに入るおおよそのkWhです。多くの車や充電器は充電後にこれを表示します。わからない場合は、安い時間帯全体をお知らせします。';
  @override
  String get autoKwhWeetNiet =>
      'わからない';
  @override
  String get autoKwhAnders =>
      "その他の量";
  @override
  String get autoZelfZetten =>
      'アプリが充電を始めるわけではありません。この時間を車のアプリか充電器で設定してください。';
  @override
  String get autoTijdMaaktNietUit =>
      "車：時間ごとの料金の差はほとんどありません。時間を変えても電気代は（ほぼ）変わりません。";
  @override
  String get autoPrijzenNogNiet =>
      "車：車の充電を終える時刻までの1時間ごとの料金はまだ発表されていません。ふつうは午後から夜にかけて発表されます。";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'このスマートフォンの設定と記録は、ファイルの内容に置き換わります。'
      : 'このスマートフォンの設定と記録は、$datumのファイルの内容に置き換わります。';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      '家族も気づきます：このスマートフォンの運転記録が置き換わります。';
  @override
  String verhuisAlleenHuis(String naam) =>
      "置き換わるのは家「$naam」だけです。ほかの家はそのままです。";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "ファイルのほかの家は追加されません：$namen。";
  @override
  String verhuisHuizenErbij(String namen) =>
      "ファイルのほかの家も追加されます：$namen。";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? '車：$from〜$toに充電してください。電気がいちばん安い時間です。'
          : '車：$from〜$toに充電してください（${kwh}kWh）。電気がいちばん安い時間です。';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      '車：$toまでは、どの時間も電気が同じように安いです。都合のよいときに充電してください。';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      '車：$from〜$toに充電してください（${kwh}kWh）。安い時間だけでは足りません。';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      '車：$toまでに${kwh}kWh充電する時間が足りません。$from〜$toに充電してください。';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'この時間で入るのは約${fits}kWhです。もっと充電したい場合は、$waarで、満充電にする時刻を遅くしてください。';
  // top10-c
  @override
  String get feedbackZin =>
      'この文がおかしい';
  @override
  String get feedbackZinUitleg =>
      'アプリの中に、間違っている文や不自然な文はありますか？下にその文を書き写し、どう直すと良いかを書いてください。お使いの言語と、最近開いた画面の名前も一緒に送られます。下で確認できます。';
  @override
  String get feedbackZinSjabloon =>
      'アプリの文：\n\nこう直すと良い：\n';
  @override
  String get maandDelenTip =>
      '画像で共有';
  @override
  String get deelPlaatjeUitleg =>
      '共有するのはこの画像です。名前や地域は入っていません。';
  @override
  String get deelOpPlay =>
      'SunMoment・Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment・App Store';
  @override
  String get weerdataKortZonder =>
      '天気：DWD（CC BY 4.0）。';
  @override
  String ogKrapVanaf(int weekday) =>
      '${weekdagLang(weekday)}からバッテリーに余裕がなくなります。';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      '${weekdagLang(weekday)}からバッテリーに余裕がなくなります。洗濯は${weekdagLang(dag)}がおすすめです。';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'その時間は1kWhあたり$at、ふつうの時間は$normalです。安くならないので、ここでは節約として数えません。';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      '冬：日照が少ない時期';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? '${maandNaam(maand)}頃まで、ベランダ用ソーラーセットの日照は少なめです。晴れた日には、ここで引き続き一番よい時間がわかります。'
      : '${maandNaam(maand)}頃まで、パネルの日照は少なめです。晴れた日には、ここで引き続き一番よい時間がわかります。';
  @override
  String netTip(String van, String tot) =>
      "電力網のために：$van〜$totは、できるだけ電気を控えめに。照明、テレビ、ノートパソコンは問題ありません。";
  @override
  String get netTipBron =>
      '出典：オランダ政府（Rijksoverheid）';
  @override
  String get opentInBrowser =>
      'ブラウザで開きます';
  @override
  String get nieuwTitel =>
      '新機能';
  @override
  String get nieuwTekst =>
      "メーター、パワコン、家庭用蓄電池を、たいていは自宅のWi-Fiでつなげるようになりました。いま実際に起きていることが、「$meerKnop」のグラフでも見られます。";
  @override
  String get onlineTitel =>
      'アプリはオンラインで何をしましたか？';
  @override
  String get onlineUitleg =>
      'アプリがインターネットで何かを取得または送信した直近50回です。このリストはスマートフォンの中だけに残ります。「失敗」と表示されていますか？しばらくインターネットにつながっていなかったときは普通のことです。アプリはあとでもう一度試します。Bunny.netとBright Skyは、アプリが天気と価格を取得するサーバーです。このリストにないもの：購入、チップ、評価。これらはスマートフォン自身がGoogle PlayまたはApp Storeで処理します。';
  @override
  String get onlineLeeg =>
      'まだありません。';
  @override
  String get onlineWissen =>
      "リストを消去";
  @override
  String get onlineVaakGelezen =>
      "アプリが毎分オンラインで読むもの（インターネット経由の機器など）は、ここには最後の10回だけ表示されます。";
  @override
  String get onlineWeerBestanden =>
      '天気（独自の気象ファイル、Bunny.net）';
  @override
  String get onlineWeerBrightSky =>
      '天気（Bright Sky）';
  @override
  String get onlinePrijzen =>
      '電気料金（Bunny.net）';
  @override
  String get onlineNettarief =>
      '託送料金（Bunny.net）';
  @override
  String get onlineHuis =>
      '$huisTitel（Bunny.net）';
  @override
  String get onlineStuurtGebied =>
      '送信：お住まいの地域を含む広い範囲（ひとつの国くらいの大きさ）。お住まいの場所ではありません。';
  @override
  String get onlineStuurtPlaats =>
      '送信：お住まいの地域（約10 kmに丸めたもの）と日付';
  @override
  String get onlineStuurtZone =>
      '送信：価格エリアと日付';
  @override
  String get onlineStuurtNetbedrijf =>
      '送信：送配電会社';
  @override
  String get onlineStuurtNiets =>
      '送信：あなたに関する情報はなし';
  @override
  String get onlineStuurtHuis =>
      '送信：家族とこのスマートフォンを表すランダムな番号（電話番号ではありません）、確認用の番号（ほかは暗号化）';
  @override
  String get onlineGelukt =>
      '成功';
  @override
  String get onlineNietNieuw =>
      '成功（新しい情報なし）';
  @override
  String get onlineMislukt =>
      '失敗';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      '1kWhあたりの売電手数料';
  @override
  String get tariefKostenVraag =>
      '電力網に送る1kWhごとにいくら払っていますか？払っていなければ空欄のままにしてください。';
  @override
  String tariefKostenBedoelJe(String amount) =>
      '電気料金より高くなっています。$amountのことですか？';
  @override
  String tariefSaldeertKosten(String cost) =>
      'ネットメータリングを利用している間は、自分で使う1kWhごとに売電手数料が節約できます：約$cost。';
  @override
  String get tariefSaldeertVraag =>
      'ネットメータリングを利用している間は、時間を選んでもあまり節約になりません。売電手数料を払っていますか？「ご契約の電気料金」に入力してください。';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'あなたの料金では、自分で使う1kWhごとに今は$now（売電手数料）、$fromYear年からは$laterの節約です。';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'あなたの料金：電気を買うと1kWhあたり$prijs、売ると$terug、売電手数料は$kosten。自分で使う1kWhごとに$verschilの節約です。';
  @override
  String somSalderenKosten(String kosten) =>
      'ネットメータリングの間は、売った電気が買った電気と相殺されます。でも売電手数料は売ったすべての電気にかかります。自分で使う1kWhごとに$kostenの節約です。';
  @override
  String get bronTerugleverkosten =>
      '売電手数料：年間明細や料金表を見て、ご自分で入力した金額。';
  @override
  String get waarom =>
      'なぜ？';
  @override
  String get waaromMoment =>
      'なぜこの時間？';
  @override
  String waaromVan(String naam) =>
      '$naam：なぜこの時間？';
  @override
  String get zoRekenenWe =>
      '計算のしかた';
  @override
  String get bronnenKop =>
      '出典';
  @override
  String get weerBronHint => '天気の出典を表示';
  @override
  String get alleBronnen =>
      'すべての出典';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'ふつうの時間（$van〜$totに開始）なら平均で約${kwh}kWh（約${percent(pct)}）です。';
  @override
  String get regelBesteStart =>
      'アプリは開始時刻を30分刻みで比べ、太陽が運転をいちばん多くまかなえる開始時刻を選びます。';
  @override
  String get regelNaWas =>
      '乾燥機は洗濯機が終わってから始まります。';
  @override
  String regelNaVenster(int pct, int min) =>
      '一日でいちばん日が当たる時間には収まりません。そのあとも太陽が約${percent(pct)}をまかなうため、${percent(min)}以上ならアプリは計画に入れます。';
  @override
  String get regelNaElkaar =>
      '2台が同時にヒーターを使うことはありません。前の機器の加熱が終わってから次が始まります。';
  @override
  String regelTimerPast(String uren) =>
      'タイマーは最大$uren先まで設定できます。この時間はその範囲内です。';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'タイマーは最大$uren先まで設定できます。そのため$tijd以降に設定してください。';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? '昼間は誰かが家にいる、と設定されています。'
      : '昼間は誰も家にいない、と設定されています。そのためタイマーで運転を始め、乾燥機は誰かが家にいるときだけ動かします。';
  @override
  String regelThuiskomst(String tijd) =>
      '$tijd頃帰宅：その時にちょうど運転が終わります。';
  @override
  String get regelOffGrid =>
      'オフグリッド：バッテリーとインバーターが対応できる分だけを計画します。';
  @override
  String waaromSchatting(String tijd) =>
      '$tijdの天気予報からの推定です。先になるほど不確かです。';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'いちばん良い時間でも、ふつうの時間より自家の太陽光は約${kwh}kWhしか増えません。${grens}kWh未満ではアプリは時間を示しません。';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "${dag}1回の洗濯で約${kwhDag}kWhの太陽光を使え、${isToday ? '今日' : '明日'}は約${kwhNu}kWhです。後の日が${grens}kWh以上多いときだけ「待ちましょう」と表示します。";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'あなたの料金：電気を買うと1kWhあたり$prijs、売ると$terug。自分で使う1kWhごとに$verschilの節約です。';
  @override
  String somSchatting(String bereik, String laag) =>
      '料金が未入力です。お住まいの国の目安で計算しています：自分で使う1kWhで$bereikの節約。低いほうの$laagを使います。';
  @override
  String get bronSchatting =>
      '国ごとの目安：電気料金と売電価格についてのSunMoment独自の調査（2026年10月〜11月）。';
  @override
  String get somNietGeteld =>
      '含まないもの：ほかの電気の使用分、家庭用蓄電池の働き。';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      '「$aan」または「$timer」を押した運転だけを数えます。';
  @override
  String somBeurten(int n, String kwh) => '$n回の運転：合計で約${kwh}kWhの太陽光が増えました。';
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'ふつうの時間（$van〜$tot）：平均で1kWhあたり$prijs。';
  @override
  String somGewoonte(String uren, String prijs) =>
      'いつもの時間帯（$uren）：平均で1kWhあたり$prijs。';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam（予定の時間）：平均で1kWhあたり$prijs。';
  @override
  String get somPrijzenEigen =>
      '料金：あなたが入力したもの。';
  @override
  String somPrijzenVast(String bron) =>
      '料金：この時間帯の決まった料金（$bron）。';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "今日" : "明日"}の$van〜$totは価格がマイナスになる可能性があります。これは推定なので確実ではありません。どうせ動かすものは、その時間に。";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "今は価格がマイナスになっている可能性があります（$totまで）。これは推定なので確実ではありません。どうせ動かすものは、今のうちに。";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "$van〜$totは価格がマイナスになる可能性があり、売電するとお金がかかることがあります。その時間はできるだけ自宅で使いましょう。";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      '運転中の推定価格：平均で1kWhあたり$prijs、おそらく$lo〜$hi。その日のふつうの時間（$van〜$tot）：平均で$gewoon。推定であり、市場価格ではありません。';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      '運転中の市場価格：平均で1kWhあたり$prijs。その日のふつうの時間（$van〜$tot）：平均で$gewoon。';
  @override
  String beursZonder({required bool net}) => net
      ? '託送料金を含み、税金と電力会社の上乗せは含みません。'
      : '税金、託送料金、電力会社の上乗せは含みません。';
  @override
  String regelWakker(String van, String tot) =>
      '手で入れる機器と乾燥機は、$van〜$totの間だけ計画します。';
  @override
  String get regelGoedkoopst =>
      'まだ間に合う、いちばん安い時間を選びます。';
  @override
  String get somGoedkoopBeurt =>
      '1回ごとに料金の差を見ます。比べる料金から、その時の料金を引いた差です。この差にその回のkWhをかけたものが節約額です。押したときのあなたの料金で計算します。';
  @override
  String get somTip =>
      'ヒントごと：出典のkWh × あなたの料金。';
  @override
  String somMetUren(String som) =>
      '安い時間帯で：$som';
  @override
  String somMetEenPrijs(String som) =>
      '単一料金で：$som';
  @override
  String somOpZon(String som) =>
      '自家の太陽光で：$som';
  @override
  String somGoedkoopTips(String geld) =>
      '安い時間帯とヒント：$geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      '太陽：約${zon}kWh。決まった消費：約${vast}kWh。予定の運転：約${beurten}kWh。';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'バッテリー：一日の始めに約${begin}kWh、終わりに約${eind}kWh。';
  @override
  String ogSomKrap(String reserve) =>
      '「余裕がない」とは、1日の終わりにバッテリーが約${reserve}kWhを下回るか、空になることです。この量はアプリ自身が予備として残します。';
  @override
  String get taalLandWijzig => '変更';
  @override
  String get beveiligingMail =>
      'セキュリティの問題がありますか？メールでお知らせください。';
  @override
  String get meldingAanzetten => 'オンにする';
  @override
  String get urenOntbreken =>
      '安い時間帯を選んでください。選ぶまでは、1つの料金で計算します。';
  @override
  String urenVerlopen(String naam) =>
      '登録した時間帯（$naam）が今も正しいか、アプリでは確認できません。アプリを更新するか、安い時間帯を自分で入力してください。それまでは、1つの料金で計算します。';
  @override
  String get urenKiezen =>
      '安い時間帯を選ぶ';
  @override
  String get uurprijzenNogNiet =>
      "この日の1時間ごとの料金はまだ届いていません。翌日の料金は、ふつう午後から夜にかけて届きます。";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "接続がないため、この日の1時間ごとの料金は届いていません。";
  @override
  String dektMetZon(int pct) => '約${percent(pct)}を太陽光でまかなえます。';
  @override
  String dektKort(int pct) => '太陽約${percent(pct)}';
  @override
  String morgenTijd(String tijd) => '明日$tijd';
  @override
  String startMorgenRond(String tijd) => '明日$tijd頃に開始';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? '送配電会社はデンマーク東部（DK2）、お住まいの場所は西部（DK1）にあります。アプリは送配電会社の価格を使います。'
      : '送配電会社はデンマーク西部（DK1）、お住まいの場所は東部（DK2）にあります。アプリは送配電会社の価格を使います。';
  @override
  String get teWeinigZonKort =>
      '太陽光パネルの発電が家電には足りません。';
  @override
  String get huisOnder16 =>
      '16歳未満ですか？まず保護者に確認してください。';
  @override
  String get huisQrUitleg =>
      '近くにいますか？もう1台のスマートフォンでこのコードを読み取ってください：「コードを持っている」→「コードを読み取る」。';
  @override
  String get huisQrLabel =>
      'QRコードで表示したコード。もう1台のスマートフォンで読み取ってください';
  @override
  String get huisScan =>
      'コードを読み取る';
  @override
  String get huisScanUitleg =>
      'もう1台のスマートフォンのQRコードにカメラを向けてください。';
  @override
  String get huisGeenCamera =>
      'ここではカメラが使えません。コードを貼り付けるか入力してください。';
  @override
  String get kwhWatIs =>
      'kWhとは？';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWhは電気の量です。このアプリでは洗濯1回を約${wasKwh}kWhとして数えます。';
  @override
  String get zonBalkUitleg =>
      'バーが長いほど、その日は日差しが多くなります。';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name：$doen。$daarna';
  @override
  String teWeinigZon({required bool isToday}) =>
      '${isToday ? '今日' : '明日'}は太陽光パネルの発電が家電には足りません。都合のよいときに使ってください。';
  @override
  String get zonVergelijk =>
      clockTexts('07:00〜22:00のふだんの時間と比べて、自宅の太陽光で増えた分だけを節約として数えています。');
  @override
  String get checkMeldingKlaar => '次の通知は予定されています';
  @override
  String get checkMeldingGeen =>
      '今は予定されている通知がありません。よい時間が近くにないときや、通知の日でないときは正常です。';
  @override
  String get checkGeplandGeenPanelen =>
      '朝の通知は予定されていません。今日はもう安い時間がないときや、今日が通知の日でないときは正常です。';
  @override
  String proefStartKort(int dagen) =>
      '無料体験はボタンをタップすると始まり、$dagen日間続きます。';
  @override
  String get plaatsVraag =>
      'お住まいはどこですか？';
  @override
  String get apparatenVraag =>
      'どの家電を使いますか？';
  @override
  String get meldingGoedkoop =>
      '安い時間帯を通知する';
  @override
  String get ogOpHetNet =>
      '電力網につながっています';
  @override
  String get koopGeeftJe =>
      '1回の購入で使えるもの：';
  @override
  String get netbedrijfGeen =>
      'この名前の送配電会社は見つかりません。';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'いつもの時間帯と比べています：その日の$urenの平均料金。';
  @override
  String planScheeltGewoonte(String money) =>
      'いつもの時間帯と比べて、このプランで約$moneyの節約';
  @override
  String get netbedrijfVraag =>
      'あなたの送配電会社';
  @override
  String get netbedrijfHint =>
      '名前は請求書に載っています。';
  @override
  String get netbedrijfZoek =>
      '検索';
  @override
  String get netbedrijfNietGeladen =>
      'リストを読み込めませんでした。インターネット接続を確認して、もう一度お試しください。';
  @override
  String get contractCheckTitel =>
      '今の契約は合っていますか？';
  @override
  String get contractCheckKanNiet =>
      '今の契約は合っていますか？この契約では、アプリはまだ計算できません。';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      '先月の運転回数：$beurten。安い時間帯のある今の契約で約$eigen、単一料金なら約$een。';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      '$sinds以降の運転回数：$beurten。安い時間帯で約$eigen、単一料金なら約$een。';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      '先月の運転回数：$beurten/$nodig。契約チェックは$nodig回から表示されます。';
  @override
  String get contractCheckPast =>
      'これらの家電については、今の契約が合っています。';
  @override
  String get contractCheckNiet =>
      'これらの家電については、単一料金のほうが安くなっていました。';
  @override
  String get contractCheckScope =>
      '洗濯機・食器洗い機・衣類乾燥機だけの計算です。そのほかの電気は含みません。';
  @override
  String get prijsEenVergelijk =>
      '一日中同じ料金（比較用）';
  @override
  String get nuGoedkoopSchakelaar =>
      '安くなったら通知';
  @override
  String get nuGoedkoopUitleg =>
      '安い時間帯が始まり、家電を動かしたことをまだアプリで記録していないとき。';
  @override
  String get nuGoedkoopTitel =>
      '今、電気が安い時間です';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      '$apparatenを動かすチャンスです。$totまで安い料金です。';
  @override
  String proefStartTitel(int dagen) =>
      'SunMomentを$dagen日間無料で試す';
  @override
  String proefStartUitleg(int dagen) =>
      '無料体験はボタンをタップすると始まり、$dagen日間続きます。その後は、今日いちばん日が差す時間だけが無料のままです。';
  @override
  String get proefStartDicht =>
      '無料体験が終わると、購入するまで次の機能が使えなくなります：';
  @override
  String proefStartPrijs(String prijs) =>
      '製品版は$prijs（買い切り・1回払い）です。サブスクリプションではありません。';
  @override
  String proefStartKnop(int dagen) =>
      '$dagen日間の無料体験を始める';
  @override
  String proefGestart(int dagen) =>
      '無料体験が始まりました：$dagen日間すべて使えます。';
  @override
  String proefUitlegVast(int dagen) =>
      '無料体験は、始めた日から$dagen日間です。';
  @override
  String get winkelWegIos =>
      '現在App Storeに接続できません。App Storeを開いてログインしているか確かめ、もう一度お試しください。';
  @override
  String get geenAankoopIos =>
      'このAppleアカウントで購入が見つかりませんでした。';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      '最後の自動更新：$tijd。ときどきSunMomentを開くと、通知が正しく保たれます。';
  @override
  String meldingNietGekomenIos(String tijd) =>
      '$tijdの通知はまだ届いていません。';
  @override
  String get hulpIntroIos =>
      '通知を受け取り続けるには：';
  @override
  List<String> get hulpStappenIos => const [
        'ときどきSunMomentを開いてください。そのときに、この先数日分の通知を準備します。',
        '通知がオンか確認します：設定 → 通知 → SunMoment。',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'アプリのバックグラウンド更新をオンにします：設定 → 一般 → アプリのバックグラウンド更新 → SunMoment。低電力モードでは止まります。',
      ];
  @override
  String get widgetPinUitlegIos =>
      'ホーム画面の空いている場所を長押しして、SunMomentのウィジェットを追加してください。';
  @override
  String get vooruitTitel =>
      '今日は晴れるかもしれません';
  @override
  String get vooruitTekst =>
      '天気予報が古くなっています。SunMomentを開くと、今日のプランが見られます。';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      '無料体験中の記録：${[
        if (beurten > 0) '$beurten回の運転',
        if (tips > 0) '$tips件のヒント',
      ].join('、')}、約${kwh}kWhを使用${geld == null ? '' : '。節約できたのは約$geldです。'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'あと約$beurten回で、$prijs分を取り戻せます。';
  @override
  String proefAlTerug(String prijs) =>
      '推定で、すでにSunMomentの価格（$prijs）を上回っています。';
  @override
  String get terugverdiendTitel =>
      'SunMomentの元が取れました（推定）';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      '使い始めてから約$bespaardの節約になりました。SunMomentの価格は$prijsでした。';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? '使い方：アプリが晴れの多い日を週に2〜3日ほど選び、${timer ? 'タイマーを何時間に設定するか' : '何時に家電を動かすか'}を伝えます。曇りの日は、待つ価値があるかを伝えます。${knop ? '${timer ? '設定したら' : '動かしたら'}「${timer ? timerGezet : gedaan}」をタップしてください。覚えておくのはそれだけです。' : ''}'
      : '使い方：毎日、今日できる節約がわかります。実行したらボタンをタップすると、節約した分をアプリが数えます。';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? '今日の安い時間帯' : '明日の安い時間帯'}：$venster';
  @override
  String get widgetTijdMaaktNietUit => 'いつ動かしても同じです';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? '今夜のバッテリー：${approxPercent(pct)}' : '明日の夜のバッテリー：${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'ご契約の電気料金では、時間帯による違いはありません。そのため、通知はお送りしません。';
  @override
  String get ritmeElkeDag => '毎日';
  @override
  String get panelenOngeveer => 'パネルはだいたい何枚ですか？';
  @override
  String panelenGeschat(String panelen) =>
      'アプリは$panelenとして計算します。プランは目安になります。';
  @override
  String get meerDetails => '詳しく';
  @override
  String get meesteZon => 'いちばん日が差す';
  @override
  String get panelenVraag =>
      '太陽光パネルはありますか？';
  @override
  String get contractVraag =>
      '電気料金はどう払っていますか？';
  @override
  String get contractEen =>
      '一日中同じ料金';
  @override
  String get contractVast =>
      '決まった時間帯が安い';
  @override
  String get contractUur =>
      '1時間または15分ごとに料金が変わる';
  @override
  String get contractHint =>
      '請求書を見てください。1kWhあたりの料金が2つ以上あり、金額が違えば、決まった時間帯が安い契約です。料金が1つ、または同じ金額が2回なら、一日中同じ料金です。';
  @override
  String get contractDk =>
      clockTexts('ほぼすべての送配電会社が17:00〜21:00は高く請求します。アプリはそれを考慮します。');
  @override
  String get contractUurGeen =>
      "お住まいの地域の1時間ごとの料金は、このアプリでは表示できません。電力会社のアプリでご確認ください。";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "このアプリでは、この地域の1時間ごとの料金を当面表示しません。その料金を使う許可がなくなったためです。電力会社のアプリでご確認ください。";
  @override
  String get welkeUren =>
      '安いのは何時ですか？';
  @override
  String get eigenUren =>
      '自分で時間を入れる';
  @override
  String get goedkoopVan =>
      '安い時間：開始';
  @override
  String get goedkoopTot =>
      '終了';
  @override
  String get weekendGoedkoop =>
      '週末は一日中安い';
  @override
  String get extraBlok =>
      '安い時間帯をもう1つ';
  @override
  String get weekendEigenUren =>
      '週末は別の安い時間帯';
  @override
  String get seizoenEigenUren =>
      '夏または冬は別の安い時間帯';
  @override
  String get seizoenUitleg =>
      '別の時間帯になる月を選んでください。ほかの月は上の時間帯です。';
  @override
  String get seizoenMaanden =>
      'どの月ですか？';
  @override
  String get seizoenGeenMaand =>
      '少なくとも1つの月を選んでください。月を選ばないと、この時間帯は使われません。';
  @override
  String get seizoenWeekendVoorrang =>
      '週末は、これらの月でも週末用に選んだ時間帯が使われます。';
  @override
  String get nlVoorstel =>
      '多くの場合はこうです。地域によって違うので、契約を確認してください。';
  @override
  String get prijzenVraag =>
      '1kWhはいくらですか？空欄でもかまいません。';
  @override
  String get bandLaag =>
      '無料またはとても安い';
  @override
  String get bandDal =>
      '安い時間帯';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "プログラムの一部は安い時間帯（$tijd）に動きます。";
  @override
  String get bandMidden =>
      'ふつうの時間帯';
  @override
  String get bandPiek =>
      '高い時間帯';
  @override
  String get prijsPerKwh =>
      '1kWhあたりの料金';
  @override
  String get geenGoedkoopMoment =>
      '今日はもう安い時間に間に合いません。';
  @override
  String get heleDagGoedkoop =>
      '今日は一日中、安い時間帯の料金が適用されます。時間を気にしなくて大丈夫です。';
  @override
  String get eenPrijs =>
      '一日中同じ料金です。そのため時間は関係ありません。';
  @override
  String get prijsUitnodiging =>
      '料金を入力すると、節約額がわかります。';
  @override
  String get prijzenInvullen =>
      '料金を入力';
  @override
  String get goedkoopTitel =>
      '安い時間帯とヒント';
  @override
  String get goedkoopUitleg =>
      clockTexts('その日の07:00〜22:00の平均料金と比べています。');
  @override
  String get tipKop =>
      'ヒント';
  @override
  String get tipWas30 =>
      '40°Cではなく30°Cで洗いましょう。使う電気が半分から3分の1になります。';
  @override
  String get tipWasEco =>
      'eco 40-60コースを選びましょう。綿コースより平均25%電気が少なくて済みます。';
  @override
  String get tipWasVol =>
      '洗濯はいつも満杯にして回しましょう。';
  @override
  String get tipVaatEco =>
      '食器洗い機をエココースにしましょう。電気を25%以上節約できます。';
  @override
  String get tipVaatVol =>
      '食器洗い機は完全に満杯になってから回しましょう。回す回数が減ります。4分の3ではなく毎回満杯にすると、電気をほぼ20%節約できます。';
  @override
  String get tipVoorspoelen =>
      '食器をお湯で予洗いしないでください。';
  @override
  String get tipLijn =>
      '今日は晴れです。乾燥機を使わず、洗濯物を外に干しましょう。';
  @override
  String get tipWarmtepomp =>
      'ヒートポンプ式乾燥機は、ふつうの乾燥機より電気が約70%少なくて済みます。';
  @override
  String get doeIk =>
      'やります';
  @override
  String get nietVoorMij =>
      '自分には合わない';
  @override
  String get tipGeteld =>
      '記録しました';
  @override
  String contractHintLand(String naam) =>
      '請求書での名前：$naam';
  @override
  String bron(String b) =>
      '出典：$b';
  @override
  String dalKwh(String kwh) =>
      '安い時間帯に約${kwh}kWh';
  @override
  String tipScheelt(String x) =>
      '1回あたり約$xの節約。';
  @override
  String goedkoopWeek(int n) =>
      '今週、安い時間帯に$n回';
  @override
  String tipsAantal(int n) =>
      '実行したヒント：$n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      '安い時間：$uren${weekend ? '、週末は一日中' : ''}${zondag ? '、日曜は一日中' : ''}${feestdagen ? '、祝日も' : ''}';
  @override
  String get huisNieuweCode =>
      '新しい接続コードを作る';
  @override
  String get huisNieuweCodeVraag =>
      '古いスマートフォンなど、見られたくない人がコードを持っている場合に使います。このスマートフォンはその後、新しいコードだけを使います。家族のほかのスマートフォンでも、早めに新しいコードを一度入力してもらってください。それまでは、古いコードを持つ人に家族が共有する内容が見えてしまいます。';
  @override
  String get huisNieuweCodeKnop =>
      '新しいコードを作る';
  @override
  String get huisNieuweCodeGemaakt =>
      '新しいコードを作りました。家族のほかのスマートフォンに送ってください。';
  @override
  String get huisVerhuisd =>
      '家族の誰かが新しいコードを作りました。新しいコードをもらって、下に入力してください。';
  @override
  String get huisOpnieuwKoppelen =>
      'バックアップを復元したので、このスマートフォンはつながっていません。もう一度つなげてください。';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => '通知は$tijdに予定されています。',
        DayNote.sent => '通知は$tijdに送信されました。',
        DayNote.heldBack => '$tijdの通知はまだ届いていません：Androidが止めています。',
        DayNote.off => '通知なし：朝の通知がオフです。',
        DayNote.quiet => '通知なし：通知を一時停止しています。',
        DayNote.noForecast => '通知なし：まだ天気予報がありませんでした。',
        DayNote.trialOver => '通知なし：無料体験期間が終了しました。',
        DayNote.trialNotStarted => '通知なし：無料体験期間はまだ始まっていません。',
        DayNote.otherZone => '通知なし：スマートフォンが別のタイムゾーンにありました。',
        DayNote.noGoodMoment => '通知なし：日差しのある良い時間がありません。',
        DayNote.rhythm => '通知なし：晴れの多い日ではありません。',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => '通知なし：前の日と同じ晴れ方で、その日にすでに通知しました。',
        DayNote.notRun => '通知なし：アプリが予定を立てられませんでした。',
      };
  @override
  String get meldingPerDag => '日ごと';
  @override
  String get checkAllesGoed => 'このスマートフォンでは通知の準備ができています。';
  @override
  String get fixMeldingen => '通知をオンにする';
  @override
  String get fixBatterij => 'バッテリー設定を開く';
  @override
  String fixUitleg(String merk) => '$merkのヘルプ';
  @override
  String zonKwh(String kwh) => '自宅の太陽光約${kwh}kWh';
  @override
  String planScheelt(String money) => 'このプランで約$moneyの節約';
  @override
  String get overzichtTitel =>
      "節約のまとめ";
  @override
  String get dezeWeek => '今週';
  @override
  String get dezeMaand => '今月';
  @override
  String get sindsBegin => '開始から';
  @override
  String waardVanaf(String money, int year) =>
      'ネットメータリングが終わると（$year年）、同じ量の自家発電は約$moneyの価値になります。それまでの分はネットメータリングの扱いのままです。';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? '予想：1回の運転で使うおおよその電力量。金額：自宅の太陽光で増えた分 × その1kWhが売電より高い価値の分。'
      : '予想：1回の運転で使うおおよその電力量。';
  @override
  String get overzichtSamen =>
      '今週と今月は家族全員の分です。開始からはあなたの分だけです。';
  @override
  String get voorwaarden => '利用規約';
  @override
  String get koopGeldTerug =>
      "ご満足いただけませんでしたか？購入から14日以内であれば返金いたします。";
  @override
  String get ogVraag =>
      "電力網につながっていない（住宅、小屋、船、キャンピングカー）";
  @override
  String get ogVraagUitleg =>
      'パネルとバッテリーだけの小屋、船、キャンピングカー、家向け。アプリはお金ではなく、kWhとバッテリーで計算します。';
  @override
  String get ogTitel =>
      'オフグリッドとバッテリー';
  @override
  String ogKort(String kwh, int pct) =>
      'バッテリー${kwh}kWh、使えるのは${percent(pct)}';
  @override
  String get ogBatterijKwh =>
      'バッテリーの容量は？';
  @override
  String get ogBatterijKwhHint =>
      'ボルト × Ah ÷ 1000。例：12V × 200Ah = 2.4kWh。';
  @override
  String get ogSoort =>
      'バッテリーの種類';
  @override
  String get ogLithium =>
      'リチウム（LiFePO4）';
  @override
  String get ogLood =>
      '鉛蓄電池（AGM・ゲル）';
  @override
  String ogBruikbaar(int pct) =>
      'バッテリーの${percent(pct)}まで使う';
  @override
  String get ogBruikbaarUitleg =>
      '鉛蓄電池は半分より深く放電すると、寿命がずっと短くなります。長いあいだ満充電にならない状態が続いても傷みます。ときどき満充電にしてください。';
  @override
  String get ogVerbruik =>
      '大きな家電を除いた1日の使用量';
  @override
  String get ogVerbruikUitleg =>
      '冷蔵庫、照明、ポンプ、充電、そしてインバーター自体。洗濯機は含めません（アプリが計画します）。';
  @override
  String get ogSchatten =>
      '推定を手伝ってもらう';
  @override
  String ogApparaat(int n) =>
      '機器$n';
  @override
  String get ogWatt =>
      'ワット';
  @override
  String get ogUren =>
      '1日の時間';
  @override
  String ogSchatting(String kwh) =>
      '合計1日${approxKwh(kwh)}';
  @override
  String get ogOmvormer =>
      'インバーターは何ワットまで出せますか？';
  @override
  String get ogOmvormerUitleg =>
      '銘板に書いてあります。わからなければ空欄のままにしてください。';
  @override
  String get ogWaarschuw =>
      '余裕のない日の前の晩に知らせる';
  @override
  String get ogKaartTitel =>
      'バッテリー';
  @override
  String ogNu(int pct) =>
      '今${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? '今夜${approxPercent(pct)}' : '明日の夜${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? '今日の余り：洗濯に${approxKwh(kwh)}。' : '明日の余り：洗濯に${approxKwh(kwh)}。';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? '今日は普段の使用には足りますが、大きな家電の分はあまり残りません。' : '明日は普段の使用には足りますが、大きな家電の分はあまり残りません。';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? '今日は不足：節電するか、発電機を用意してください。' : '明日は不足：節電するか、発電機を用意してください。';
  @override
  String ogGrijsVanaf(int weekday) =>
      '${weekdagLang(weekday)}から余裕がなくなります。洗濯は早めにしましょう。';
  @override
  String get ogGeschat =>
      '推定：バッテリーの残量はアプリにはわかりません。';
  @override
  String get ogStandKnop =>
      '今の残量は？';
  @override
  String get ogStandVraag =>
      '今のバッテリー残量は？';
  @override
  String get ogStandUitleg =>
      'バッテリーモニターかインバーターで確認してください。';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? '今日はバッテリーに収まりません：$names。' : '明日はバッテリーに収まりません：$names。';
  @override
  String ogTeZwaar(String names) =>
      'インバーターの出力を超えます：$names。';
  @override
  String get ogKoudeWas =>
      "冷水で洗えば水を温めないので、電気はずっと少なくてすみます。";
  @override
  String get ogMeldingTitel =>
      '明日は電気がぎりぎりです';
  @override
  String ogMeldingLeegOm(String tijd) =>
      '明日は$tijd頃バッテリーが空になりそうです。節電するか、発電機を用意してください。';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? '明日はバッテリーが空になりそうです。節電するか、発電機を用意してください。' : '明日はバッテリーが${approxPercent(pct)}まで下がります。節電しましょう。';
  @override
  String get prijsKop => '市場連動型の料金';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      '最も安い時間${nacht ? '（深夜）' : ''}：$venster（${_lijst(names)}）';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      '${isToday ? '今日' : '明日'}の$vensterは電気が高くなります。';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "今日" : "明日"}の$van〜$totは市場価格がマイナスです。その時間は1日でいちばん電気が安くなります。どうせ動かすものは、その時間に。";
  @override
  String prijsNegatiefNu(String tot) =>
      "市場価格は今マイナスです（$totまで）。今が1日でいちばん電気が安い時間です。どうせ動かすものは、今のうちに。";
  @override
  String get prijsBron =>
      '市場価格（市場連動型の料金）：Energinet（www.energidataservice.dk）、CC BY 4.0。アプリが日ごとに順位付けしています。';
  @override
  String get schattingLabel =>
      "推定";
  @override
  String get schattingLabelUitleg =>
      "推定です。取引所の価格ではありません。タップすると説明が表示されます。";
  @override
  String get schattingUitlegTitel =>
      "この推定の作り方";
  @override
  String get schattingKopEigen =>
      "独自の計算";
  @override
  String get schattingKopHoe =>
      "計算の方法";
  @override
  String get schattingKopGoed =>
      "推定の精度は？";
  @override
  String get schattingKopBronnen =>
      "出典";
  @override
  String get schattingKopNiet =>
      "使っていないもの";
  @override
  String get schattingEigen =>
      "アプリの時間別価格は、SunMomentが独自に作った推定です。実際の取引所の価格ではなく、実際の価格とは異なる場合があります。そのため、推定では1kWhあたりの支払額は表示しません。";
  @override
  String get schattingMethodeNu =>
      "電力取引所は毎日、翌日の時間別価格を発表します。アプリにはお住まいの国のその価格がないため、私たちが自分で計算します。近隣国の市場価格（Energinetがオープンライセンスで公開しているもの）から出発し、ドイツとデンマークの風・日射・電力使用の予測で補正します。";
  @override
  String get schattingMethodeVooruit =>
      "まだ価格が出ていない日については、先の価格を計算します。見るのは、そのエリアの最近数日の実際の価格と、曜日と時刻だけです。ここでは天気予報は使いません。先の日ほど不確かになります。";
  @override
  String schattingFout(String cent) =>
      "平均すると、推定は実際の価格から1kWhあたり約$centセント離れていました。";
  @override
  String schattingTop3(int n) =>
      "1日のうち最も安い3時間について見ると、推定が当たったのは平均で10回中$n回でした。";
  @override
  String schattingBand(int n) =>
      "「おそらく…から…の間」という幅が表示されることがあります。10回のうち$n回、実際の価格はその幅の中にありました。";
  @override
  String get schattingNietTeMeten =>
      "実際の価格がないため、お住まいの国そのものでは測定できません。そのため、実際の価格がわかっている似た地域で測定しています。お住まいの国では、推定のずれがもっと大きいことがあります。";
  @override
  String get schattingAchterafGemeten =>
      "後で推定と実際の価格を比べて測定しています。";
  @override
  String schattingGemetenOp(String waar) =>
      "測定した地域：$waar。";
  @override
  String get schattingZekerHoog =>
      "確かさ：高い。";
  @override
  String get schattingZekerMiddel =>
      "確かさ：中程度。推定は約束ではなく目安として使ってください。";
  @override
  String get schattingZekerLaag =>
      "確かさ：低い。推定はおおまかな目安としてだけ使ってください。";
  @override
  String schattingBijgewerkt(String datum) =>
      "これらの数値は$datumに更新されました。";
  @override
  String get schattingBronnenUitleg =>
      "推定はオープンデータから作った私たち独自のものです。データは私たちが加工しました。データの提供者は推定を作っておらず、承認もしていません。";
  @override
  String get schattingNiet =>
      "あなたに関する情報は送られません。アプリが取得するのは価格エリアのファイルだけで、そのエリアの全員に同じものです。ほかのすべての通信と同じく、サーバーにはあなたのIPアドレスが見えます（プライバシーポリシーを参照）。有料の取引所データは使わず、ライセンスのある公開データか、書面で許可を得たデータだけを使います。";
  @override
  String get schattingTwijfel =>
      "迷ったら、電力会社のアプリを確認してください。実際の価格が表示されています。";
  @override
  String get schattingWebsite =>
      "ウェブサイトで詳しく見る";
  @override
  String get schattingNietBeschikbaar =>
      "お住まいの地域には、現在時間別価格の推定がありません。その場合、アプリは時間別価格を使いません。";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "あなたのエリアに似たエリアでは、推定は実際の市場価格から平均で1kWhあたり約$centセント離れていました。";
  @override
  String schattingTop3Vooruit(int n) =>
      "数日先について、どの時間が最も安くなるかを言い当てるのは難しいです。1日のうち最も安い3時間のうち、推定が当たったのは平均で10回中$n回だけで、単純に前の週を見るのとほぼ同じでした。推定がおもに示すのは、その日が安いか高いかです。";
  @override
  String get schattingAchtervoegsel =>
      "（推定）";
  @override
  String get uurprijzenNzOpDeDag =>
      "ニュージーランドの1時間ごとの料金は当日にならないと届きません。ふつうは午前中に届きます。";
  @override
  String get prijsBronNz =>
      "ニュージーランドの時間別価格：Electricity Authorityの予測、CC BY 4.0。アプリが1日ごとに並べ替えています。";
  @override
  String prijsBronPse(String dag) =>
      "ポーランドの時間別価格：PSE S.A.（raporty.pse.pl）のRCE、$dag取得。アプリがデータを加工し、1日ごとに並べ替えています。";
  @override
  String get prijsOntarioRpp =>
      "オンタリオ州のほとんどの家庭は、時間帯別の固定料金を払っています。電気料金が1時間ごとに市場に合わせて変わる場合だけ、これを選んでください。";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      '安くなりそうな時間${nacht ? '（深夜）' : ''}：$venster（${_lijst(names)}）';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "${isToday ? "今日" : "明日"}の$van〜$totは卸売価格がマイナスになる見込みです。その時間は1日でいちばん電気が安くなりそうです。どうせ動かすものは、その時間に。";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "卸売価格は今マイナスの見込みです（$totまで）。今が1日でいちばん電気が安い時間になりそうです。どうせ動かすものは、今のうちに。";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      '運転中の卸売価格（予想）：平均で1kWhあたり$prijs。その日のふつうの時間（$van〜$tot）：平均で$gewoon。';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "卸売価格の予想がマイナス：$venster";
  @override
  String get prijsBronIeso =>
      "オンタリオ州の時間別価格：IESO。© Independent Electricity System Operator。利用規約はwww.ieso.caを参照。アプリが1日ごとに並べ替えています。";
  @override
  String get prijsSchattingBron =>
      '推定時間別価格：取引所の価格ではなく、私たち独自の推定です。近隣国の取引所価格（出典：Energinet、www.energidataservice.dk）とドイツの予測（出典：Bundesnetzagentur | SMARD.de）から作成、CC BY 4.0、加工済み。実際の価格とは異なる場合があります。';
  @override
  String get prijsBronAemo =>
      'オーストラリアの市場価格（市場連動型の料金）。出典：AEMO。アプリが日ごとに順位付けしています。';
  @override
  String tariefBedoelJe(String amount) =>
      '1kWhあたりにしては高すぎます。$amountのことですか？';
  @override
  String get tariefTitel =>
      'ご契約の電気料金';
  @override
  String get tariefPrijsKort =>
      '1kWhあたりの電気料金';
  @override
  String get tariefPrijsVraag =>
      '1kWhあたりいくら払っていますか？消費税などの税金込みの金額です。請求書に書いてあります。';
  @override
  String get tariefTerugKort =>
      '1kWhあたりの売電単価';
  @override
  String get tariefTerugVraag =>
      '売電する1kWhあたり、いくら受け取りますか？受け取りがなければ0と入力してください。';
  @override
  String get tariefSaldeerVraag =>
      'ネットメータリング（メーターが逆回転）を利用している';
  @override
  String get tariefSaldeerUitleg =>
      '売電した電気が、購入した電気と相殺されます。';
  @override
  String get tariefSaldeerTot =>
      '何年の末までですか？';
  @override
  String get tariefWeetNiet =>
      'わからない';
  @override
  String get btwFout =>
      "0から50までのパーセントを入力してください（例：10または8）。";
  @override
  String get tariefFout =>
      '1kWhあたりの金額を入力してください（小数点はカンマかピリオド）。';
  @override
  String tariefSchatting(String gap) =>
      'お住まいの国の予想：自家消費する1kWhは、売電する1kWhより約$gap高い価値があります。';
  @override
  String get balkonVergoedingEigenTarief =>
      '売電の対価を受け取っている場合は、ご自身の料金を入力してください。';
  @override
  String get tariefUitnodiging =>
      '電気料金を入力すると、どれだけお得になるかがわかります。';
  @override
  String get tariefInvullen =>
      '電気料金を入力';
  @override
  String get metJouwTarief =>
      'あなたの料金で計算';
  @override
  String get tariefSaldeert =>
      'ネットメータリングを利用している間は、時間を選んでも電気代はあまり下がりません。';
  @override
  String get tariefGeenVerschil =>
      'ご契約の料金では、自家消費しても売電より得になりません。時間を選んでも効果は小さくなります。';
  @override
  String maandBespaard(String money) =>
      'これで約$moneyの節約になりました';
  @override
  String get tariefWissen =>
      '消去';
  @override
  String eigenTarief(String text) => '$text（$metJouwTarief）';
  @override
  String maandNaam(int month) => '$month月';
  @override
  String maandTitel(int month) => '${maandNaam(month)}の太陽光運転';
  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? '家族で' : ''}$days日間に$runs回、自宅の太陽光で運転';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      '約${kwh}kWhをよい時間帯に使用（予想）';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? '家族で' : ''}今週$days日間に$runs回、自宅の太陽光で運転';
  @override
  String get kaartSluiten => '閉じる';
  @override
  String datumKort(DateTime d) => '${d.month}月${d.day}日';
  @override
  String datumMetDag(DateTime d) => '${datumKort(d)}（${weekdagKort(d.weekday)}）';
  @override
  String get pauze3Dagen => '3日間';
  @override
  String get pauzeWeek => '1週間';
  @override
  String get pauze2Weken => '2週間';
  @override
  String get pauzeDatum => '日付を選ぶ…';
  @override
  String pauzeTot(String datum) => '$datumまで一時停止中';
  @override
  String pauzeKort(String datum) => '$datumまで一時停止中';
  @override
  String pauzeVandaag(String datum) => '$datumまで通知を一時停止中';
  @override
  String pauzeCheck(String datum) => '通知は$datumまで一時停止中です。';
  @override
  String get pauzeWeerAan => '再開する';
  @override
  String get snelMorgenKort => '明日';
  @override
  String get snelMorgenLang => '明日のプラン';
  @override
  String get snelDelenKort => '共有';
  @override
  String get snelDelenLang => 'プランを共有';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) =>
      'これほどの日差しは${d.month}月${d.day}日以来です。';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) =>
      'これほどの日差しは$maandenか月ぶりです。';
  @override
  String get perWeekKop => '週あたり';
  @override
  String get perWeekGeleerd => 'これまでにスタートした回数です。';
  @override
  String get kloptGisteren => '昨日は合っていましたか？';
  @override
  String get weetJePrecies => '正確な値がわかりますか？kWhを入力';
  @override
  String get nietPerWeek => 'なし';
  @override
  String zetTimerOp(String uren) => 'タイマーを$urenに設定';
  @override
  String klaarRondZin(String tijd) => '$tijd頃に終了します。';
  @override
  String startZelfRond(String tijd) => '$tijd頃に自動で始まります。';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'タイマーは${vanaf == null ? '明日の朝' : '明日の$vanaf以降'}にセットしてください。';
  @override
  String planVoor({required bool isToday}) =>
      '${isToday ? '今日' : '明日'}のプラン';
  @override
  String get kiesEerstTimer => 'まずタイマーの種類を選んでください';
  @override
  String voorstelLabel(String namen) => 'おすすめ：${_lijst(namen)}';
  @override
  String opbrengstNogDagen(int n) =>
      '保存しました。あと$n日分で、予報がお宅のパネルに合わせて調整されます。';
  @override
  String get opbrengstLeert => '保存しました。予報がお宅のパネルに合わせて調整されます。';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'アプリは現在${percent(pct)}${lager ? '少なめ' : '多め'}に予想しています。入力された$dagen日分から学習しました。';
  // begin il
  @override
  String get ilTitel =>
      'パワコンから学習';
  @override
  String get ilUitleg =>
      '夕方以降、その日にパネルが発電した電力量をアプリが読み取ります。予報がお宅の屋根にだんだん合ってきます。機器がすべてのパネルを計測している必要があります。';
  @override
  String get ilWacht =>
      'まだ丸1日の計測がありません。日没後に自宅で、2日続けてアプリを開いてください。';
  @override
  String ilControle(int n) =>
      '計測した日数：5日中$n日。そのあとアプリが学習します。';
  @override
  String ilAnders(String paneel) =>
      '計測値がアプリの予想と大きく違います。そのためアプリは学習しません。機器はすべてのパネルを計測していますか？「$paneel」の内容は正しいですか？';
  @override
  String ilLeert(int n) =>
      'アプリがパネルから学習しています。計測した日数：$n。';
  @override
  String get ilWeg =>
      '計測した日を削除しました。ご自分で入力した分は残ります。';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'アプリは現在${percent(pct)}${lager ? '少なめ' : '多め'}に予想しています。計測した発電量から学習しました。';
  @override
  String get ilFactorGoed =>
      '予報は計測した発電量と合っています。';
  @override
  String ilMarge(int pct) =>
      '5日のうち4日は、パネルの発電量と予想の差が${percent(pct)}以内でした。';
  @override
  String ilWaakhond(String titel) =>
      '「$titel」がオンですか？その場合はアプリが計測した分も数えます。ご自分で入力した分が優先です。';
  // end il
  @override
  String leerFactorGoed(int dagen) => '予報は入力された値と合っています（$dagen日分）。';
  @override
  String pakDag(int n, {required bool isToday}) =>
      '${isToday ? '今日' : '明日'}がチャンスです。その後は日差しがずっと少ない日が'
      '${switch (n) { 2 => '2日', 3 => '3日', _ => '数日' }}続きそうです。';
  @override
  String get grijsNa => 'その後の数日は日差しが少なめです。';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      '週あたり：${_lijst(lijst)}。${geleerd ? 'これまでにスタートした回数です。' : ''}';
  @override
  String get voorstelAanpassen => '調整';
  @override
  String get hoeVaakPerWeek => '各家電を週に何回使いますか？';
  @override
  String get geenVoorstel => 'おすすめなし';
  @override
  String heroTimerNu(String namen) => '今すぐタイマー予約：${_lijst(namen)}';
  @override
  String heroAanNu(String namen) => '今すぐスタート：${_lijst(namen)}';
  @override
  String get statusTimerNu => '今すぐ予約';
  @override
  String get statusAanNu => '今すぐスタート';
  @override
  String get timerGezet => 'タイマー設定済み';
  @override
  String timerGezetRond(String tijd) => 'タイマー設定済み · $tijd頃に開始';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet、$apparaat';
  @override
  String isTimerGezet(String apparaat) => '$apparaatのタイマーは設定済みです';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      '${isToday ? '今日' : '明日'}の予想：屋根から約${kwh}kWh';
  @override
  String get koopGratis => '無料のまま：今日いちばん日が差す時間。';
  @override
  String get koopOok => '1回の購入で、さらにこちらも：';
  @override
  List<String> get koopPunten => const [
        'タイマー設定つきのプラン',
        '通知',
        '明日とこの先数日',
        'ウィジェット',
        '車と温水器',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat：スタート済み';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}。記録しました。'
          : '$apparaat：スタート済み。記録しました。';
  @override
  String aangezetOm(String tijd) => '$tijdにスタート';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan、$apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaatはスタート済みです';
  @override
  String get opbrengstFout => '数字を入力してください（例：12.5）。';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "昨日の予想は$verwachtでした。";
  @override
  String get opbrengstTeHoog =>
      "パネルが1日に発電できる量より多くなっています。単位がWhなら、1000で割ってください。";
  @override
  String andereTijdzone(String plaats) =>
      '時刻は$plaatsの時間です。スマートフォンが別のタイムゾーンにある間は、通知を停止します。';
  @override
  String zonweekBespaard(String money) => '開始からの節約：約$money';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      '$year年からは約$moneyの節約になります';
  @override
  String get waakhond => '発電量の見守り';
  @override
  String get waakhondUnknown =>
      'まだデータが足りません。ときどき1日の発電量を入力すると、パネルが本来の発電をしているかアプリが見守ります。';
  @override
  String waakhondHealthy(int pct) =>
      'パネルの発電量はアプリの予想の約${percent(pct)}です。順調です。';
  @override
  String waakhondSlightlyLow(int pct) =>
      'パネルの発電量はアプリの予想の約${percent(pct)}で、ふだんより少し少なめです。様子を見てください（影や汚れ？）。';
  @override
  String waakhondCheck(int pct) =>
      'しばらく前から、パネルの発電量がアプリの予想の約${percent(pct)}しかありません。システムを確認してください。パワコンのアプリを見て、保証期間中なら施工業者に連絡してください。';
  @override
  String get voerOpbrengstIn => '昨日の発電量を入力';
  @override
  String get opbrengstVraag => 'パワコンのアプリで、昨日は何kWhと表示されていましたか？';
  @override
  String get opbrengstVeld => '昨日の発電量';
  @override
  String get waakhondUitlegTitel => '見守りとは？';
  @override
  String get waakhondUitleg =>
      'アプリは毎日、パネルがどれだけ発電するはずかを計算しています。\n\nときどき、パワコンのアプリに表示された値を入力してください。見守り機能がこの2つの数字を比べます。数えるのは日差しが十分にあった日だけです。\n\nそうした日を5日以上入力すると、最近入力した日（最大20日）の平均と予想を並べて比べます。結果はここ「今日」の画面に表示されます。はっきり低すぎる場合は、何か問題があるかもしれません。たとえば、たびたび停止するパワコン、壊れたパネル、汚れや新しい影などです。\n\nアプリは入力された値を使って予報も調整します。最近の日ほど重視されます。\n\n何も入力しなければ、見守り機能は何もしません。';
  @override
  String get begrepen => 'わかりました';
  @override
  String get opslaan => '保存';
  @override
  String get annuleren => 'キャンセル';
  @override
  String get opbrengstBedankt => '保存しました。見守りに反映します。';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? '今日' : '明日';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$dayは暑さのため、ベランダ用ソーラーセットの発電が約${percent(pct)}少なくなります（予想）。'
          : '$dayは暑さのため、屋根のパネルの発電が約${percent(pct)}少なくなります（予想）。',
      ExplanationKind.heavyClouds => '$dayは厚い雲：パネルの発電はわずかです。',
      ExplanationKind.mixedClouds => '$dayは晴れたり曇ったりしそうです。',
      ExplanationKind.evenGrey =>
        '$dayは一日中どんよりしそうです（霧または薄い雲）。パネルの発電は終日少なめです。',
      ExplanationKind.clearCool => '晴れて涼しく、パネルには最高の条件です。',
      ExplanationKind.clearLowSun => balkon
          ? '$dayは晴れていますが、この時期は太陽が低く、ベランダ用ソーラーセットには届きにくくなります。'
          : '$dayは晴れていますが、この時期は太陽が低く、屋根には届きにくくなります。',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? '今日は晴れ' : '今日は晴れたり曇ったり'}：$window';
  @override
  String get tikVoorPlan => 'タップでプラン全体を表示。';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? '明日は晴れ' : '明日は晴れたり曇ったり'}：$window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name：今夜、タイマーを$urenに設定してください。明日$tijd頃に終了します。';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name：今夜、タイマーを$urenに設定してください。明日$tijd頃に始まります。';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name：今夜、終了時刻を$tijdに設定してください。';
  @override
  String avondStartOm(String name, String tijd) => '$name：明日$tijdにスタートしてください。';
  @override
  String avondTeVer(String name) => '$name：タイマーで設定できる範囲を超えています。明日の朝にセットしてください。';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name：タイマーで設定できる範囲を超えています。$tijd以降にセットしてください。';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? '今日は日差しが少なめ' : '明日は日差しが少なめ';
  @override
  String get widgetOud => 'SunMomentを開いて新しいプランを表示';
  @override
  String widgetBijgewerkt(String tijd) => '$tijd更新';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      '${weekdagLang(weekday)} $tijd更新';
  @override
  String get widgetPinTitel => 'SunMomentをホーム画面に';
  @override
  String get widgetPinUitleg => 'アプリを開かずに今日のプランを確認できます。';
  @override
  String get widgetPinKnop => 'ウィジェットを追加';
  @override
  String get nietNu => '後で';

  @override
  String get feedbackTitel => 'フィードバックとヘルプ';
  @override
  String get feedbackRij => 'メッセージを送る';
  @override
  String feedbackNaar(String email) => 'メールアドレス：$email';
  @override
  String get feedbackUitleg => 'うまくいかないことやアイデアはありますか？メッセージはお使いのメールまたはメッセージアプリから送られます。日本語で書いてかまいません。';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => '不具合がある',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'アイデア',
    FeedbackKind.melding => '通知が届かない',
    FeedbackKind.anders => 'その他',
  };
  @override
  String get feedbackBericht => 'メッセージ';
  @override
  String get feedbackTechInfo => '技術情報を添付';
  @override
  String get feedbackTechUitleg => '問題の解決に役立ちます。名前や住所は含まれませんが、場所と設定は含まれます。添付される内容はすべて下に表示されます。ただし、メールアプリはあなたのメールアドレスを送信します。';
  @override
  String get feedbackVersturen => '送信';
  @override
  String get feedbackKopieer => 'コピー';
  @override
  String get feedbackGekopieerd => 'コピーしました。メールやメッセージに貼り付けてください。';
  @override
  String get feedbackGeenApp => '送信に使えるアプリが見つかりません。テキストはコピー済みです。メールやメッセージに貼り付けてください。';
  @override
  String get feedbackGeenAppVraag =>
      '送信できるアプリが見つかりません。テキストをコピーして、メールやメッセージに自分で貼り付けますか？';
  @override
  String get techInfoKop => '技術情報（削除してもかまいません）';
  @override
  String get beoordeel => 'SunMomentを評価';
  @override
  String get checkTitel => '通知チェック';
  @override
  String checkToestemming(bool ok) =>
      ok ? 'SunMomentの通知はオンです' : 'SunMomentの通知はオフです';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? '「$naam」カテゴリはオンです'
      : '「$naam」カテゴリはAndroidでオフになっています';
  @override
  String get checkBatterijOfStop =>
      "省電力機能が通知を止めている可能性があります。または、スマートフォンの設定でSunMomentを強制停止しましたか？その場合、予定した通知はアプリを再び開くまで消えています。";
  @override
  String checkBatterij(bool ok) =>
      ok ? 'バッテリー：制限なし' : 'バッテリー節約機能が通知を妨げる可能性があります';
  @override
  String checkGepland(bool ok) => ok
      ? '次の朝の通知は予定されています'
      : '朝の通知は予定されていません。日差しが少ないときや、いちばん晴れる日のひとつでないときは正常です。';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'アプリはまだ自動更新していません。1日以内に行われます。'
      : '最後の自動更新：$tijd';
  @override
  String get openAppInstellingen => 'アプリの設定を開く';

  @override
  String weetjesTitel(Country c) => '知っておきたいこと';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('家電は1台ずつ順番に', '洗濯機や食器洗い機は、お湯を温めるときにいちばん電気を使います。1台ずつ動かせば、その分太陽光でまかなえます。');
  static const _weetje2 = ('家庭用蓄電池：まず計算を', '蓄電池は元を取るまでに何年もかかることが多いです。ご自身の使用量で計算してみてください。');
  static const _weetje3 = ('衣類乾燥機は誰かが在宅のときだけ', '安全の専門家は、誰も家にいないときに衣類乾燥機を動かさないよう勧めています。置いてある部屋に火災警報器を付けてください。');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'ネットメータリングは2027年1月1日に一度に終了',
        '段階的な廃止はありません。それ以降は、自家消費する電気のほうが、売電する電気よりずっと価値が高くなります。',
      ),
      (
        '固定契約でも、ふつうネットメータリングは続きません',
        '2027年からは、固定契約でも電力会社から買うすべての電気にエネルギー税と付加価値税がかかります。契約書にネットメータリングがはっきり約束されている場合だけ、例外かもしれません。ご確認ください。',
      ),
      (
        '2027年から：自家消費の価値は1kWhあたり約0.22〜0.30ユーロ',
        '多くの固定契約では、売電の手取りはほとんどありません。1kWhあたり0〜3セントです。',
      ),
      (
        'パネルの電源は切らないでください',
        '固定契約では得になりません。市場連動型の契約で、価格がマイナスのときだけ意味があることもあります。',
      ),
      (
        '家庭用蓄電池は（まだ）元が取れないことが多い',
        '寿命はおよそ10年のことが多いのに、元を取るには15年以上かかることもあります。補助金はありません。',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        '電力網がいちばん混むのは16:00⁠–⁠21:00',
        '政府はこの時間帯の電気の使用を減らすよう呼びかけています。照明、ノートPC、テレビ、料理は問題ありません。',
      ),
      (
        '屋根のパネル：たいてい許可は不要',
        'パネルは屋根と同じ傾きにする必要があります。地域の計画で認められない場合など、許可が必要なこともあります。自治体に確認できます。',
      ),
      (
        '太陽光パネルを届け出ましょう',
        '法律で義務付けられており、energieleveren.nlで行います。送配電会社にはこの情報が必要です。',
      ),
      (
        '家庭用蓄電池も届け出ましょう',
        '蓄電池が電力網につながっていて、出力が0.8kW以上ですか？それならenergieleveren.nlで自分で登録してください。',
      ),
      (
        '自宅の太陽光パネル：付加価値税0%',
        '設置費用にも付加価値税はかかりません。PVTパネル、太陽熱集熱器、窓に組み込んだパネルなど複数の機能を持つものは21%です。',
      ),
      (
        '売電分の付加価値税：たいてい手続き不要',
        '電気を売る人は正式には付加価値税の事業者です。付加価値税番号がなく、パネルが15,000ワットピーク以下なら何もする必要はありません。',
      ),
      (
        '5月がいちばん日照の多い月',
        'オランダでは5月の日照時間が平均223時間で、ほかのどの月よりも長くなります。',
      ),
      (
        '12月の日射は6月の10分の1',
        '1日を通して見ると、12月の日射量は6月のわずか10分の1です。冬はパネルの発電量がずっと少なくなります。',
      ),
      (
        '西海岸がいちばん日当たりがよい',
        '西部のワッデン諸島も同じです。海から風が吹くと、冷たい海水のせいで積雲ができにくくなります。',
      ),
      (
        '夏の太陽は午後1時半頃がいちばん強い',
        '正午ではありません。オランダでは夏、太陽が最も高くなるのは午後1時半頃で、そのときがいちばん強いのです。',
      ),
      (
        '2025年、電気の価格は581時間マイナスに',
        '電力取引所での話で、1年の約7%にあたります。原因は、春と夏の晴れて風の強い日に、太陽光と風力の電気が必要以上にあったことです。',
      ),
      (
        '食器洗い機はエコモードで',
        '時間は長くかかりますが、標準コースより電気が25%以上少なくて済みます。4分の3ではなく毎回満杯で回すと、さらに20%近く節約できます。',
      ),
    ],
    Country.be => const [
      (
        '売電の収入はわずか',
        '電力網に送った1kWhあたり、数セントしかもらえません。電力会社の電気は25セント以上かかることも珍しくありません。自宅の太陽光を自分で使うのがいちばんの節約です。',
      ),
      (
        '容量料金：大きなピークを避けましょう',
        '送配電会社は毎月、電力網からいちばん多く電気を使った15分間を測ります。料金はその月ごとのピークの12か月平均（最低2.5kW）で決まります。家電は同時ではなく1台ずつ動かしましょう。',
      ),
      (
        '11:00〜17:00は電力網の安い時間帯',
        '2026年から、昼夜別料金では毎日11:00〜17:00と夜間が安い時間帯です。日の当たる時間と重なります。',
      ),
      (
        '古い設備：逆回転メーターは2030年まで',
        '2024年より前の10kW以下の設備は、デジタルメーターでも2030年末までこの制度が続きます。そのため今はタイミングの効果は小さめです。新しい設備や10kWを超える設備にはこの制度はありません。',
      ),
      (
        'プラグイン型パネル：800W未満に',
        'デジタルメーターで800W未満なら届け出は不要です。古いメーターの場合は、30日以内にFluviusに届け出る必要があります。',
      ),
      (
        'Mijn Fluviusで使用量を確認',
        'デジタルメーターなら、15分ごとに電力網から買った量と送った量を確認できます。',
      ),
      (
        'ブリュッセル：2028年と2030年に新しい託送料金',
        '2028年1月1日から、託送料金の一部は使う時間ではなく、住まいで使える電力の大きさで決まります。2030年1月1日からは、ピーク17:00〜22:00、昼07:00〜17:00、夜22:00〜07:00の3区分になります。',
      ),
      (
        '専用の夜間料金は2028年1月1日に終了',
        'その日に、電気温水器や蓄熱暖房向けの専用夜間料金が完全に終わり、それらをオンにする信号もなくなります。それまでは電力網がその電気温水器を動かすので、タイマーは不要です。',
      ),
      _weetje2,
      (
        '衣類乾燥機は在宅中に',
        '消防もそう勧めています。火災警報器が作動することを確認してください。',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'いちばん日照が多いのは6月ではなく7月',
        '日が最も長いのは6月ですが、平均で最も日が照るのは7月です。ベルギー王立気象研究所（KMI）がユクルで測っています。',
      ),
      (
        '市場連動型の契約：15分ごとの価格',
        '市場連動型の契約では、電気の価格が15分ごとに変わります。翌日の価格は1日前にわかります。デジタルメーターが必要です。',
      ),
      (
        'ヒートポンプ給湯機：太陽光でお湯を',
        'ヒートポンプ給湯機は、ふつうの電気温水器よりずっと少ない電気で動きます。パネルが発電している昼頃にお湯を沸かしましょう。',
      ),
      (
        '売電はピークに数えられません',
        '容量料金で数えるのは、電力網から買う電気だけです。パネルがたくさん売電しても、ピークは上がりません。',
      ),
      (
        '2027年の託送料金：年に約498ユーロ',
        '2027年、フランデレンの平均的な世帯は電気の託送料金として税込みで約498ユーロ払います。2026年より35ユーロ多くなります。',
      ),
      (
        '2029年7月までに全員にデジタルメーター',
        '遅くとも2029年7月1日までに、フランデレンの古いメーターはすべてデジタルメーターに替わります。',
      ),
      (
        'Stroomvoorspellerで近くの太陽と風がわかる',
        'フランデレン政府のこのサイトは、電気のうち太陽と風から来る量を1時間ごとに推定します。市町村別にも見られ、明日の予報もあります。',
      ),
      (
        'Tarif Impact：1日3つの価格',
        'デジタルメーターがあれば、電力会社にtarif Impactを頼めます。託送料金は01:00〜07:00と11:00〜17:00が最も安く、17:00〜22:00が最も高くなります。',
      ),
      (
        '週末にも高い時間帯があります',
        '2026年から、昼夜別料金で週末がまるごと安いわけではなくなりました。土日も07:00〜11:00と17:00〜22:00は電気が高くなります。',
      ),
      (
        'デジタルメーター：無料、2029年末までに全員に',
        '古いメーターをデジタルメーターに替えるのは無料です。2029年12月31日までに、ワロンのメーターはすべてデジタルになる予定です。',
      ),
      (
        'ブリュッセル：頼めばスマートメーターを追加費用なしで',
        'ブリュッセルの世帯は、Sibelgaに追加費用なしでスマートメーターの設置を頼めます。費用がかかるのは新規接続や追加のメーターだけです。',
      ),
      (
        'ブリュッセル：週末はまるごと安い料金',
        'ブリュッセルの昼夜別メーターでは、夜間、週末の全日、法定の祝日は安い料金です。高い料金は平日の昼間だけです。',
      ),
    ],
    Country.de => const [
      (
        '自家消費がいちばん得',
        '新しい小規模設備は、電力網に送る1kWhあたり約7.7セントです（2026年）。電力会社の電気は平均約37セントです。つまり、自家消費する1kWhのほうがずっと価値があります。',
      ),
      (
        '太陽光ピーク法：昼に電気を使いましょう',
        '2025年2月25日から、スマートメーターのない新しい設備は、ピーク出力の最大60%までしか電力網に送れません。スマートメーターがある場合は、市場価格がマイナスのときは支払いがありません。',
      ),
      (
        'ベランダ太陽光：売電はほとんどお金になりません',
        'ベランダ設備は、パワコン800Wまで、パネル2,000Wまで認められています。Marktstammdatenregisterに登録してください。電力網に流れた電気には、ほとんど支払いがありません。',
      ),
      _weetje1,
      (
        '家庭用蓄電池：まず計算を',
        '蓄電池はどの家庭でも得になるわけではありません。電気料金、売電価格、夜にどれだけ電気を使うかによります。',
      ),
      (
        '衣類乾燥機は誰かが在宅のときだけ',
        'Stiftung Warentestは、外出中など目の届かないときに衣類乾燥機を動かさないよう勧めています。置いてある部屋に火災警報器を付けてください。',
      ),
      (
        '充電器やヒートポンプは出力を絞られることも',
        '送配電会社は、新しい充電器、ヒートポンプ、家庭用蓄電池の出力を絞ることができますが、完全に止めることはありません。時間帯別の安い託送料金は、これらの機器がある場合だけ選べます。その場合、同じメーターを通るすべての電気が対象です。',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        '太陽光パネルと家庭用蓄電池は付加価値税ゼロ',
        '自宅の上や近くの太陽光パネルには付加価値税がかかりません。パワコン、取り付け、家庭用蓄電池も同じです。',
      ),
      (
        '賃貸でも分譲でも：ベランダ太陽光を求められます',
        '家主は原則としてベランダ太陽光を認めなければなりません。見た目が変わるだけでは断る理由にならないと、連邦通常裁判所が判断しました。分譲マンションでも他の所有者は認める必要がありますが、方法は一緒に決めます。',
      ),
      (
        '太陽光の電気に所得税はかかりません',
        '一戸建ての30kWpまでのパネルの収入は所得税がかかりません。電力網に送った電気の代金も同じです。',
      ),
      (
        'どの電力会社も市場連動型の料金を用意する義務',
        '2025年から、どの電力会社も市場連動型の料金を用意しなければなりません。それにはスマートメーターが必要です。自分で頼むこともでき、100ユーロまでの一回払いは妥当とされます。',
      ),
      (
        '取引所の価格は15分ごとに変わります',
        '2025年10月から、電力取引所は15分ごとに価格を決めています。翌日分の入札は12:00までに出す必要があるので、午後には明日の価格がわかります。',
      ),
      (
        '価格がマイナスの時間は573時間',
        '2025年、電力の取引所価格がマイナスだったのは573時間で、2024年（457時間）より多くなりました。市場連動型の料金なら、その時間が洗濯にいちばん安い時間です。',
      ),
      (
        '冬は日差しがずっと少ない',
        '6月と7月は1か月に1平方メートルあたり平均160kWhを超える日射がありますが、12月は20kWh未満です。冬はパネルの発電がずっと少なくなります。',
      ),
      (
        '寒くて晴れた日はパネルに向いています',
        '太陽光パネルは寒いほうが効率よく働きます。そのため、晴れて寒い日は比較的多く発電します。',
      ),
      (
        '短い洗濯コースは電気の節約になりません',
        '短いコースは時間の節約で、エネルギーの節約ではありません。長さより温度のほうがずっと大切です。ふだんの洗濯にはEcoコースを選びましょう。',
      ),
      (
        '食器洗い機：予洗いしないで',
        'いっぱいに入れた食器洗い機のEcoコースは、手洗いより省エネです。食器を予洗いしないでください。特にお湯では。',
      ),
      (
        '2025年：太陽光の記録的な年',
        '2025年、ドイツでつくられた電気の16%が太陽光パネルからでした。701億kWhです。2018年に集計が始まってから、1年間でいちばん多い量です。',
      ),
      (
        '太陽光の電気をほかの人と分け合う',
        '2026年6月1日から、送配電会社は、あなたの設備の電気を同じ配電エリアのほかの人と分け合えるようにしなければなりません（エナジーシェアリング）。残りの電気は、これまでどおり電力会社から買います。',
      ),
    ],
    Country.at => const [
      (
        '自家消費のほうがたいてい得です',
        '多くの電力会社は、売電する1kWhあたり約2〜6セントしか払いません（2026年）。OeMAGは毎月決め直される市場価格を支払います。電力会社の電気はずっと高いです。',
      ),
      (
        '新設：送配電会社は売電を70%に制限できる',
        '新設または増設のシステムでは、送配電会社が売電をパネル出力の70%に制限できます。家庭では売電が年に約2%減るだけです。晴れた昼は自分でもっと使いましょう。',
      ),
      _weetje1,
      (
        '家庭用蓄電池：まず計算を',
        '蓄電池は元を取るまでに何年もかかることが多いです。一部の州（たとえばBurgenland）は補助金を出しています。ご自身の使用量で計算してみてください。',
      ),
      _weetje3,
      (
        '夏：10:00〜16:00は託送料金が安い',
        '4月1日〜9月30日は、毎日10:00〜16:00の1kWhあたりの託送料金が20%安くなります（2026年）。2027年もこの時間帯があります。15分ごとに使用量を測るスマートメーターが必要です。',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        '協会を作らずに太陽光の電気を分け合える',
        '新しい電気法（ElWG）では、個人間の契約（P2P）でも太陽光の電気を分け合えます。協会を作る必要はもうありません。価格は自分たちで決められ、無料でもかまいません。',
      ),
      (
        'エネルギー共同体：分け合う電気の負担が少ない',
        '再生可能エネルギー共同体（EEG）では、分け合う電気に電気税と再エネ賦課金がかかりません。地域内や地方のゾーンでは託送料金も安くなります。',
      ),
      (
        'スイッチを入れたときの短いピークはそれだけでは数えない',
        '最大ピークの新しい料金では、15分間全体の平均が使われます。機器を入れたときに数分だけ大きな電力を使っても、それだけでその15分が高くなるわけではありません。',
      ),
      (
        '2027年10月から：冬の夜は託送料金が安い',
        '10月1日〜3月31日は、毎晩23:00〜05:00の託送料金が安くなります。初めは2027年10月です。送配電会社がスマートメーターを15分ごとに読み取れることが必要です。',
      ),
      (
        '15分ごとの計測：自分でオンにできることが多い',
        '夏の安い託送料金には、15分ごとに測るスマートメーターが必要です。たいていはカスタマーポータルで自分で有効にできます。',
      ),
      (
        '市場連動型の契約は万人向けではない',
        '市場連動型の契約では、価格が1時間ごと、ときには15分ごとに変わり、価格は前日にしか分かりません。電気を主に早朝と夜に使うなら、省によると固定料金のほうがおそらく有利です。',
      ),
      (
        '社会料金：エネルギー分は1kWhあたり6セント',
        'ORF負担金を免除されている場合（学生としてではなく）、エネルギー分は1kWhあたり6セントだけで、年2,900kWhまでです。託送料金と税金・賦課金は別にかかります。',
      ),
      (
        'ヒートポンプ：2027年は最大5,000ユーロの補助',
        '灯油・ガス・石炭の暖房や電気蓄熱暖房をヒートポンプに替えると、2027年は予算がある限り最大5,000ユーロもらえます。何かを注文する前に申請してください。それより前の工事は対象外です。',
      ),
      (
        '日照は地域によって大きく違う',
        'Neusiedl am Seeでは日照が平均で年約2,100時間ですが、Krimmlでは約1,360時間だけです。どれだけ太陽光で発電できるかは、住む場所に大きく左右されます。',
      ),
      (
        '太陽光パネルは約11GW',
        '2025年末、オーストリアの太陽光パネルは約11GWでした。2025年だけで約1.8GW増えました。',
      ),
      (
        '電気自動車がガソリン車とディーゼル車の合計より多い',
        '2026年10月、オーストリアで8,434台の電気自動車が新たに登録されました。2か月続けて、ガソリン車とディーゼル車の新車の合計より多くなりました。',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'プラグイン型ソーラー：800W未満',
        '800W未満なら系統接続の契約は不要です。使い始める2週間前までに送配電会社に届け出てください。',
      ),
      (
        '2027年から：月の最大15分値が料金に反映されます',
        '2027年から、送配電会社は月のうち最も多く使った15分間の値でも料金を計算します。開始時期は供給エリアによって異なります。遅くとも2028年7月1日には全員に適用されます。大きな家電は順番に使いましょう。ピークを低く抑えられます。',
      ),
    ],
    Country.ch => const [
      (
        '自家消費は売電より1kWhあたり約15⁠–⁠20ラッペンお得',
        '2026年の電力会社の電気は1kWhあたり約27.7ラッペン（中央値）です。売電した太陽光の電気は、電力会社によって6〜13ラッペンです。',
      ),
      (
        '自家消費がいちばん得',
        '2027年1月1日から、電力会社の電気は1kWhあたり約26.5ラッペン（中央値）です。売電した電気はずっと安いので、自家消費がいちばん節約になります。',
      ),
      (
        "多くの送配電会社：売電はパネル出力の70%まで",
        "多くの送配電会社（CKWやWWZなど）は、新設のシステムとパワコンを新しくしたシステムの売電をパネル出力の70%までに制限しています。2026年1月1日からの法律で、こうして抑えてよいのは年間発電量の最大3%です。晴れた昼は自分でもっと使いましょう。",
      ),
      (
        '2027年から、売電価格は市場価格連動に',
        '2027年1月1日から、電力会社は売電した時点の価格で支払えるようになります。晴れた日の昼は、その価格が低いことがよくあります。小規模設備には法定の最低価格が残ります。',
      ),
      (
        '夜間料金と昼間料金を確認',
        '多くの電力会社が安い夜間料金をやめています。代わりに昼を安くするところもあります。夜に家電を動かす前に料金表をご確認ください。',
      ),
      (
        'プラグイン型ソーラー：600Wまで',
        '小さなプラグイン型ソーラーは600Wまで認められています。使い始める前に送配電会社に届け出てください。',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "近所と太陽光の電気を分け合う：託送料金が40%安く",
        "2026年1月1日から、同じ配電区域の近所の人と地域電力コミュニティ（LEG）をつくれます。分け合う太陽光の電気は託送料金が40%安くなります。変圧器を通す必要があるときは20%です。",
      ),
      (
        "小さなシステム：1kWhあたり最低6ラッペン",
        "30kW未満のシステムは、売電した太陽光の電気に法律で1kWhあたり最低6ラッペンを受け取れます。市場価格がそれより低いときは、送配電会社が四半期ごとに差額を払います。",
      ),
      (
        "急な角度のパネルにはボーナス",
        "パネルの傾きが75度以上（たとえば外壁）ですか？その場合、Pronovoは一回限りの補助金にボーナスを上乗せします。外壁に組み込んだものは1kWあたり400スイスフラン、外壁に取り付けたものは1kWあたり200スイスフランです。",
      ),
      (
        "一回限りの補助金は2kWから",
        "Pronovoの一回限りの補助金は、決まった場所にある2kW以上のシステムだけが対象です。小さなプラグイン型パネルは対象外です。",
      ),
      (
        "2027年：電気代と託送料金はほぼ同じ",
        "2027年、一般的な家庭は電気そのものに1kWhあたり約11.35ラッペン、託送料金に10.94ラッペン払います（中央値）。お住まいの自治体の料金はstrompreis.elcom.admin.chで見られます。",
      ),
      (
        "変動型の託送料金が認められました",
        "2026年から、送配電会社は系統が空いているときの使用を優遇する変動型の託送料金を設定できます。それが標準料金なら、変動部分のない料金も用意しなければなりません。",
      ),
      (
        "洗濯機：電気の約10%",
        "洗濯機は家庭の電気の平均約10%を使います。20\u2060–\u206030度のエコモードを選びましょう。時間は長くなりますが、短時間コースは電気と水をずっと多く使います。",
      ),
      (
        "食器洗い機は手洗いより省エネ",
        "最新の食器洗い機は、同じ量の食器なら手洗いより水が半分、電気が4分の1少なくて済みます。満杯になってから回し、予洗いはしないでください。",
      ),
      (
        "太陽光が消費の約14%をまかなう",
        "2025年、スイスの太陽光パネルは7948GWhを発電しました。これはその年に国全体で使った電気の13.7%です。",
      ),
      (
        "4月の太陽光の電気はわずか2.3ラッペン",
        "2026年4月、太陽光の電気の市場価値は平均で1kWhあたりわずか2.3ラッペンでした（税抜き）。電力会社の電気はその10倍以上です。春は自家消費が特にお得です。",
      ),
      (
        "屋根にどれだけ日が当たるか見る",
        "sonnendach.chでは、連邦政府が屋根ごとに発電量と熱の量を示しています。外壁用のバージョンもあります。",
      ),
      (
        "車は1日23時間止まっている",
        "EnergieSchweizによると、乗用車は平均して1日23時間止まっています。日が照っている間にEVを充電する時間はよくあります。",
      ),
    ],
    Country.li => const [
      (
        '売電でいくらもらえるか確認を',
        '売電でもらえる額と電気料金を比べてください。電力会社の電気のほうが高ければ、自家消費がいちばんの節約です。',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        '2027年から：月の最大15分値が料金に反映されます',
        '2027年1月1日から、Liechtensteinische Kraftwerke（LKW）では、月の中で一度に最も多く電気を使った15分間にも料金がかかります。1kWあたり2.10スイスフランです。17:00〜22:00は1kWhあたり2.10ラッペン高くなります。家電は1台ずつ使いましょう。',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        '売電：15分ごとの取引所価格',
        'LKWの市場価格による買い取りでは、売った電気に15分ごとの取引所価格が支払われますが、0を下回ることはありません。晴れた午後は価格が安いことが多いので、そのときは自分で使うのがいちばん得です。',
      ),
      (
        '価格がマイナスだった303時間',
        '2025年、電力取引所の価格は303時間マイナスでした。太陽光パネルが増え、こうしたことがますます増えています。最安値は5月11日の13:00〜14:00でした。',
      ),
      (
        '託送料金は夏のほうが安い',
        '2027年、LKWの託送料金は4月1日から9月30日まで1kWhあたり6.70ラッペンです。10月から3月までは8.80ラッペンです（税抜き）。',
      ),
      (
        'LKWfree：2027年から15分ごとの料金',
        '2027年から、市場連動型の料金LKWfreeは15分ごとの取引所価格に1kWhあたり1.40ラッペンを加えた料金になります。翌日の料金は前日にわかります。',
      ),
      (
        '料金プランの変更は1月1日か7月1日だけ',
        'LKWでは料金プランを変えられるのは1月1日か7月1日だけです。2か月前までに伝えてください。7月1日なら4月末までです。',
      ),
      (
        '太陽光パネル：国から1kWpあたり650スイスフラン',
        '既存の屋根なら国が1kWpあたり650スイスフラン、10kWpなら6500スイスフランを出します。自治体も多くの場合、同じ額まで上乗せします。自治体に聞いてみましょう。',
      ),
      (
        '補助金は承認を待ってから着工',
        '太陽光パネルやヒートポンプは、補助金の承認を受けてから始めてください。先に始めると、補助金を受ける権利がなくなります。',
      ),
      (
        'ヒートポンプ給湯機：補助金750スイスフラン',
        'お湯用のヒートポンプ給湯機に、国は750スイスフランを出します。補助の対象は1住戸につき1台です。',
      ),
      (
        '建物の3棟に1棟が太陽光発電',
        '2025年末、リヒテンシュタインでは3852の太陽光発電設備が動いており、合計87.1 MWpでした。建物のおよそ3分の1が自分で太陽光の電気をつくっています。',
      ),
      (
        '20度で洗濯',
        'あまり汚れていない洗濯物は20度でもきれいになる、とLKWは言います。60度で洗うのに比べて最大70%のエネルギーを節約できます。',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'プラグイン型ソーラー：600Wまで',
        '小さなプラグイン型ソーラーは600Wまで認められています。LKWに登録してください。LKWがメーターを無料で調整します。',
      ),
    ],
    Country.lu => const [
      (
        '売電？それとも自家消費？',
        '売電でもらえる額を確認し、電気料金と比べてください。電力会社の電気のほうが高ければ、自家消費がいちばん得です。',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        '2027年に始める設備の固定買取価格',
        '10kWp以下の設備が2027年に売電を始める場合、固定の買取価格は1kWhあたり0.1293ユーロです。10〜30kWpでは0.1215ユーロです。',
      ),
      (
        'Klimabonusか固定買取価格か',
        '新しい太陽光パネルでKlimabonusを受けると、売電した電気の固定買取価格はあきらめることになります。余った電気は市場価格で売ることができます。',
      ),
      (
        'Klimabonusを請求書から直接差し引き',
        '2027年1月1日から、新しい太陽光パネル（蓄電池の有無を問わず）のKlimabonusは請求書から直接差し引けます。業者は全額を値引きとしてあなたに渡す必要があります。',
      ),
      (
        '家庭用蓄電池：最大2,250ユーロのKlimabonus',
        '太陽光パネルと一緒に使う家庭用蓄電池にはKlimabonusが出ます。容量は2kWh以上が必要で、9kWh以上なら最大額の2,250ユーロです。',
      ),
      (
        'ヒートポンプ：2027年6月末まで高いKlimabonus',
        '既存の住宅用のヒートポンプを2027年6月30日までに注文すると、Klimabonusが高くなります。その場合、請求書は2028年12月31日までに発行される必要があります。',
      ),
      (
        'スマートメーターは15分ごとに計測',
        'CreosのSmartyメーターは電気の使用量を15分ごとに記録します。メーターには別の表示器やスマートホームシステムをつなぐ端子があります。',
      ),
      (
        '7月の日照は12月の約6倍',
        'MeteoLuxによると、7月の日照時間は平均して12月の約6倍です。冬はパネルの発電量がずっと少なくなります。',
      ),
      (
        '太陽が最大の電源に',
        '2025年、ルクセンブルクで作られた電気の34%が太陽光でした。太陽光が初めて風力を上回りました。',
      ),
      (
        '古い設備も無料で自家消費に',
        '古い設備で電気をすべて電力網に送っていますか？追加費用なしで自家消費に切り替えられます。送配電会社に連絡してください。',
      ),
      (
        '乾燥機は「アイロン仕上げ」を',
        '「アイロン仕上げ」コースは「収納仕上げ」より電気を使いません。さらに省エネなのは、先にしっかり脱水して外に干すことです。',
      ),
      (
        '2027年も電気代の補助',
        '政府は2027年も電気料金のうち1kWhあたり4セント（税込）を負担することで合意しました。年間の使用量が25,000kWh未満の家庭が対象です。',
      ),
      (
        '託送料金：同時に使う電力に注意',
        '2025年1月1日から、各家庭に基準電力が割り当てられています。同時にそれより多くの電気を使うと、超えた分は1kWhあたりの料金が高くなります。ほとんどの家庭では、今のところ差はわずかです。家電を順番に使うと効果的です。',
      ),
    ],
    Country.gb => const [
      (
        '自宅の太陽光は売電より価値が高い',
        '自家消費する1ユニット（kWh）ごとに、2027年1月〜3月の上限価格で約33ペンスの節約になります。多くの売電料金は1ユニットあたり3〜15ペンスです。',
      ),
      (
        '売電料金を確認しましょう',
        '大手の電力会社は、売電1ユニットごとに0ペンスより多く払う必要があります。約3ペンスしか払わない会社もあれば、自社の顧客向けの料金では12〜15ペンスのこともよくあります。売電先は電気の購入先と同じでなくてもかまいません。',
      ),
      (
        '旧Feed-in Tariff？自家消費の1ユニットも大切',
        '旧Feed-in Tariffで売電メーターがない場合、売電量はふつうパネルの発電量の半分とみなされます。家で多く使っても、その支払いは減りません。',
      ),
      (
        'プラグイン型ソーラーは2026年8月27日から解禁',
        'イングランド、スコットランド、ウェールズでは、1世帯あたり800Wまでの認証済みプラグイン型キットを1つ使えます。完成品のキットを購入してください。北アイルランドではまだ認められていません。',
      ),
      (
        '2027年3月31日まで電気に付加価値税なし',
        '2026年10月1日から2027年3月31日まで、家庭の電気に付加価値税はかかりません。施工業者が取り付ける太陽光パネルと蓄電池も、それまで付加価値税0%です。',
      ),
      (
        '北アイルランド：自家消費がいちばん得',
        'Power NIは2026年7月から、付加価値税込みで1ユニットあたり約34ペンスです。売電には2026年10月1日から2027年9月30日まで、1ユニットあたり11.88ペンスを年に1回支払います。',
      ),
      (
        '電気自動車：充電の開始が遅れることがあります',
        '新しい家庭用充電器は、初期設定で平日の混み合う時間帯を避けます。この設定は変更できます。また、設定より最大30分遅れて始まることがあります。充電は表示の時刻より後に始まる場合があります。',
      ),
      (
        '衣類乾燥機は誰かが在宅のときだけ',
        'コーンウォールの消防は、洗濯機や衣類乾燥機を夜間や目を離した状態で動かさないよう勧めています。ロンドン消防局は、乾燥機のフィルターを毎回掃除するよう勧めています。',
      ),
      (
        'ヒートポンプ式乾燥機？リコールを確認',
        'ロンドン消防局は、Haier、Hoover、Candy、Caple、Baumatic、Iberna、Lamona、Montpellierの一部のヒートポンプ式衣類乾燥機の使用をやめるよう呼びかけています。お使いの機種を確認し、改修を受けてください。',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7：安い時間帯はふつう夜間',
        'Economy 7では毎晩7時間、電気が安くなります。ふつうは00:00から07:00です。正確な時間は電力会社とメーターによるので、請求書を確認してください。',
      ),
      (
        '電気は夕方が最も高い',
        '卸売市場では、電気はふつう夕方のピークに最も高く、夜間に最も安くなります。Ofgemは16:00から19:00を夕方のピークとしています。',
      ),
      (
        '混む時間に電気を減らすと報酬',
        '電力系統を運用するNESOのDemand Flexibility Serviceでは、混む時間に使う電気を減らすと電力会社から報酬がもらえます。スマートメーターが必要です。参加しなくても費用はかかりません。',
      ),
      (
        '電気はどれだけクリーン？数日先まで確認',
        'NESOはcarbonintensity.org.ukで、グレートブリテンの地域ごとに電気のクリーンさを4日以上先まで予測しています。電気が最もクリーンなときに家電を動かしましょう。',
      ),
      (
        '予約スタートは最長1日先まで',
        '法律により、新しい洗濯機、洗濯乾燥機、食器洗い機の予約スタートは1日より先には設定できません。晴れる時間の前日以降にセットしてください。',
      ),
      (
        'イングランドのプラグイン型ソーラー：木の上は不可',
        '建築許可なしの場合、イングランドではプラグイン型ソーラーキットを木の壁、バルコニー、フェンス、門、木の外装材に取り付けられません。木ではない場所を選んでください。',
      ),
      (
        '売った太陽光の電気に所得税はかからない',
        '自宅のパネルで発電して売った電気に所得税はかかりません。条件は、家で使う量よりずっと多く発電するつもりがないことです。',
      ),
      (
        'シェトランド：5月は6月より日照が多い',
        'シェトランド諸島のラーウィックでは、5月の日照は平均約192時間で、6月（148時間）より多くなります。12月は約21時間しかありません。',
      ),
      (
        '北アイルランド：Economy 7は時計に合わせて動く',
        'Power NIでは、安い7時間は冬時間で01:00から08:00、夏時間で02:00から09:00です。時計を切り替えると時間帯も動きます。',
      ),
      (
        '北アイルランド：5月が最も日照の多い月',
        '北アイルランドでは、日照は5月に最も多く、12月に最も少なくなります。7月と8月は雲と西風が増え、思ったより日照が少ないことがよくあります。',
      ),
    ],
    Country.fr => const [
      (
        '自宅の太陽光の価値は1kWhあたり約0.19ユーロ',
        '電力会社の電気は1kWhあたり約0.20ユーロです（2026年8月1日からのtarif Bleu Base）。新しい設備（2026年6月5日以降）は、電力網に送る1kWhあたり0.011ユーロしかもらえません。',
      ),
      (
        '新しい設備に太陽光ボーナスはもうありません',
        '2026年6月5日から、新しい設備は「prime à l’autoconsommation」を受け取れなくなり、売電価格は1kWhあたり0.011ユーロに下がりました。古い契約は20年間その価格が続きます。',
      ),
      (
        '安い時間帯が午後に移ります',
        'Enedisは季節に応じて「heures creuses」の一部を午後に移しています。請求書をご確認ください。時間帯が変わっているかもしれません。',
      ),
      (
        'プラグイン型ソーラーキット：まずEnedisに届け出を',
        'プラグアンドプレイのソーラーキットは、無料のCACSI契約でEnedisに届け出る必要があります。電力網に送った電気には支払いがありません。キットが発電している間に家電を動かしましょう。',
      ),
      (
        'Tempo：赤の日のために太陽光を',
        'Tempoオプションでは、年22日の赤の日のピーク時間帯の電気は1kWhあたり0.70ユーロを超えます。赤の日は太陽光で家電を動かすか、青の日を待ちましょう。',
      ),
      (
        '衣類乾燥機は在宅中だけ',
        'ある消防士は、外出中や就寝中に衣類乾燥機を動かさないよう勧めています。糸くずフィルターは毎回掃除してください。どの家庭にも火災警報器が必要です。',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        '屋根にパネル？まず役所へ',
        '屋根に太陽光パネルを付けるには、まずmairieに「déclaration préalable」を出します。書類がそろえば、役所の回答期限は1か月です。期限内に回答がなければ、ふつうは許可されたことになります。',
      ),
      (
        '小さな太陽光設備は付加価値税5.5%',
        '住宅に付ける9kW以下のパネルは、付加価値税が20%ではなく5.5%です。施工業者は認定を受けている必要があり、電気はその場で使います。家庭用蓄電池は対象外です。',
      ),
      (
        '3kWpまで：売った電気に税金なし',
        '3kWp以下の設備の電気で得たお金は、所得税と社会保障負担が免除されます。全量売電でも余剰売電でも、仕事用の設備でなければ対象です。',
      ),
      (
        'Tempo：明日の色は10:30に発表',
        'RTEは毎日10:30に翌日のTempoの色を発表します。洗濯機を今日回すか明日にするか、早めに決められます。',
      ),
      (
        '12月24日と31日は赤の日になりません',
        '2026年11月1日から、12月24日と31日はTempoの赤の日になれなくなりました。青や白の日になることはあります。',
      ),
      (
        '夜はいつも5時間以上の安い時間帯',
        '午後に安い時間帯があっても、夜の23:00〜07:00に5時間以上続く安い時間帯が必ず残ります。',
      ),
      (
        'タイマー付き温水器？自分で設定を',
        'メーターにつながった温水器は、新しい安い時間帯に自動で合わせます。手動のタイマーを使っている場合は、時間帯が変わったら設定し直しましょう。',
      ),
      (
        '規制料金は2月と8月に変わります',
        'tarif Bleuは年に2回、2月と8月に変わります。そのときに、使う時間をずらす節約効果が今も同じか確かめましょう。',
      ),
      (
        '昼頃、電気が「タダ以下」になることも',
        '2025年、卸売価格は513時間マイナスでした。主に4月〜8月の昼頃です。固定料金なら請求書には表れません。',
      ),
      (
        '南は日照時間が北のほぼ2倍',
        'ブレストやルーアンの日照は年に約1,500時間、マルセイユは約2,800時間です。南に住むほど、パネルの発電量は増えます。',
      ),
      (
        'EcoWatt：電気の天気予報',
        'RTEとADEMEのEcoWattは、電力網の混み具合を示します。緑：警報なし。オレンジ：電力網がひっ迫。赤：非常にひっ迫しており、使用を減らさないと停電が避けられません。',
      ),
      (
        '家庭用蓄電池：フランスではめったに元が取れない',
        'photovoltaique.infoによると、自家用の太陽光のための蓄電池は高価なため、フランスではめったに元が取れません。日が照っているときに家電を動かしましょう。',
      ),
    ],
    Country.dk => const [
      (
        '自宅の太陽光は売るより使うほうが得',
        '余った電気は1時間ごとの市場価格で支払われ、春の昼頃は1kWhあたり約20オーレにすぎないこともよくあります。電気を買うと、託送料金と付加価値税が加わるのでずっと高くなります。',
      ),
      (
        '冬は17:00〜21:00を避けましょう',
        '10月1日〜3月31日は、多くの送配電会社が17:00〜21:00にいちばん高い料金をかけます。Radiusでは2026\u2060–\u206027年の冬、1kWhあたり約100オーレで、夜間は約11オーレです。',
      ),
      (
        '2026年と2027年は電気税がほぼゼロ',
        '2026年1月1日から2027年12月31日まで、Elafgiftは1kWhあたり約1オーレです。以前は約90オーレでした。電気が安くなるので、日差しの時間に使う節約効果は少し小さくなります。',
      ),
      (
        'ベランダパネル：ふつうのコンセントは不可',
        'デンマークでは、太陽光パネルをふつうのプラグとコンセントでつなぐことは認められていません。ベランダパネルは、認定電気工事士が通常の設備と同じように接続する場合だけ認められます。',
      ),
      (
        '衣類乾燥機：火災警報器とフィルター掃除',
        'Boliusによると、作動する火災警報器は火災のときに命を救うことがあります。定期的にテストしてください。衣類乾燥機の糸くずフィルターは毎回掃除してください。',
      ),
      (
        '託送料金は一日の中で変わる',
        'Forbrugerrådet Tænkによると、固定料金でも変動料金でも、託送料金は一日の中で変わります。冬はふつう17:00〜21:00がいちばん高くなります。できることは、いちばん安い時間に移しましょう。',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        '高い時間帯に冷凍庫を止めないで',
        'デンマークのエネルギー庁によると、数クローネを節約するために冷凍庫を止めてはいけません。食品が長持ちしなくなり、その後また冷やすためにかえって多くの電気を使います。',
      ),
      (
        '長いエココースのほうが省エネ',
        'Sparenergiによると、食器洗い機の短いコースは長いエココースより多くのエネルギーを使うことがよくあります。エココースを選び、日が照っている間にゆっくり動かしましょう。',
      ),
      (
        '予約スタートはほとんど電気を使いません',
        'Sparenergiによると、開始時刻を待っている洗濯機は数ワットしか使いません。kWh単価が固定でも、遅く始めると得です。夜は電気の託送料金が安いからです。',
      ),
      (
        '日照が多いのはカテガット周辺とボーンホルム',
        'デンマークの日照時間は平均で年に約1,669時間です（1991–2020年）。いちばん多いのはカテガット地域とボーンホルム、少ないのはユトランド中部です。',
      ),
      (
        '6月の日照は12月の5倍',
        '日照時間は平年で6月が約227時間、12月はわずか約43時間です（DMI、1991–2020年）。冬は太陽光パネルの発電がずっと少なくなります。',
      ),
      (
        '太陽が見えなくてもパネルは発電',
        'デンマークは日照時間が最も多い国ではありません。それでもEnergistyrelsenによると、太陽光発電はうまく機能します。太陽が見えなくてもパネルは発電するからです。',
      ),
      (
        '世界初の洋上風力発電所',
        '世界初の洋上風力発電所はデンマークにあります。1991年にロラン島沖で運転を始めたVindebyです。今ではデンマークの電力の40%以上が風力発電です。',
      ),
      (
        '太陽光発電設備は約17万5,000件',
        '2026年9月30日時点で、デンマークでは175,455件の太陽光発電設備が電力網につながり、合計で約5,468MWでした。',
      ),
      (
        '4台に1台が電気自動車',
        '2026年10月末、デンマークの電気乗用車は741,200台で、全乗用車の24.9%でした。その10台に9台近くが家庭のものです。',
      ),
      (
        'コンセントでの充電：最大6A',
        'Sikkerhedsstyrelsenによると、デンマークの普通のコンセントが長時間耐えられるのは6Aまでです。よりよいのは、認定電気工事業者が設置する、専用の漏電遮断器付き充電回路です（Bolius）。',
      ),
      (
        'パネルやヒートポンプ設置の税控除',
        '太陽光パネル（蓄電池付きも含む）やヒートポンプの設置工賃はhåndværkerfradragの対象です。2027年は1人あたり最大9,200クローネ（2026年は9,000クローネ）。材料費は対象外で、現金払いは不可です。',
      ),
      (
        '売電は7,000クローネまで非課税',
        '自分で使う電気には税金がかかりません。年に7,000クローネを超えて売ると、通常は超えた分の60%が所得になります（Skattestyrelsen）。',
      ),
    ],
    Country.world => const [
      (
        '自宅の太陽光は自分で使うのが得なことが多い',
        '売電でもらえる額と、電力会社の電気に払う額を確認してください。買うほうが高いなら、日が差しているときに自分の電気を使いましょう。',
      ),
      (
        'ルールは国によって違います',
        'ネットメータリング、売電価格、プラグイン型パネル、託送料金は国によって、ときには地域によっても違います。どれが当てはまるか、送配電会社か電力会社に聞いてください。',
      ),
      (
        'プラグイン型パネル：まずルールを確認',
        '小さなパネルをコンセントに差し込んでよい国もあれば、電気工事士しか接続できない国もあります。',
      ),
      (
        '衣類乾燥機：在宅中だけ',
        '衣類乾燥機は、在宅していて起きているときだけ動かしてください。糸くずフィルターは毎回掃除してください。火災警報器が作動することを確認してください。',
      ),
      (
        'この地域では予報の精度が低めかもしれません',
        'この地域の予報は、近くの観測ではなく気象モデルによるものです。雲はモデルの予想より早く来たり、遅く来たりすることがあります。ご自身でも空を見てください。',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        '南半球では12月頃が夏',
        '赤道より南に住んでいますか？それなら夏は12月頃、冬は6月頃です。いちばん日差しの多い月は年末年始のころです。',
      ),
      (
        '1月、地球は太陽にいちばん近い',
        'それでも北半球は冬です。季節は地軸の傾きで決まり、太陽との距離では決まりません。',
      ),
      (
        '南中時刻は1年で動く',
        '太陽がいちばん高くなる時刻を南中時刻といいます。1年を通して少しずつずれるので、毎日同じ時刻になるわけではありません。',
      ),
      (
        '太陽光パネルは寒さが好き',
        '太陽電池はふつう、気温が低いほうがよく働きます。晴れて涼しい日はパネルにとって良い日です。',
      ),
      (
        '洗濯：エネルギーの大半はお湯に',
        '洗濯機が使うエネルギーの約90%は水を温めるためです。低い温度で洗えば、電気をずっと少なくできます。',
      ),
      (
        '食器洗い機：まとめて、予洗いなし',
        '食器洗い機は半分でも満杯でも、使う電気と水はほぼ同じです。予洗いは水とエネルギーを増やします。食べ残しをこそげ落とすだけで十分です。',
      ),
      (
        'ヒートポンプ乾燥機は電気がずっと少ない',
        'ヒートポンプ式の衣類乾燥機は、ふつうの乾燥機よりエネルギーを約70%少なく使います。',
      ),
      (
        '最初の実用的な太陽電池は1954年',
        '1954年、アメリカのベル電話研究所の研究者が、初めて実用になる太陽電池を作りました。あなたのパネルもその延長にあります。',
      ),
      (
        '2025年、太陽光が風力を抜いた',
        '2025年、世界の太陽光発電は初めて風力発電を上回りました。2,778TWhで、2024年より30%多い量です。',
      ),
      (
        'ほぼどこでも1日3〜5kWh',
        '世界の人の93%は、1kWpのパネルが平均で1日3〜5kWhを生む国に住んでいます。日差しの多い国では、発電量の季節差が小さいことが多いです。',
      ),
      (
        'スペイン：週末は一日中安い時間帯',
        'スペインの2.0TD料金では、土曜・日曜・日付の決まった全国の祝日は一日中安い時間帯です。平日は10:00から14:00と18:00から22:00がいちばん高くなります（セウタとメリリャは1時間遅れ）。',
      ),
      (
        'オンタリオ：夜の電気がとても安い',
        'カナダ・オンタリオ州のUltra-Low Overnight料金では、毎晩23:00から07:00は1kWhあたり3.7セントです。平日の16:00から21:00は37.7セントです。価格はカナダセントで、OEBが2026年11月1日から定めたものです。',
      ),
      (
        'アメリカ：太陽光の税額控除は終了',
        'アメリカでは、2025年12月31日より後に使い始めた太陽光パネルや家庭用蓄電池に、30%の連邦税額控除はもう使えません。',
      ),
      (
        '2027年8月2日に皆既日食',
        '2027年8月2日、モロッコ、スペイン、エジプト、サウジアラビアなどで、太陽が最長6分23秒完全に隠れます。そのあいだパネルの発電はしばらく大きく減ります。',
      ),
    ],
  };

  @override
  String get hulpMelding => '通知が届きませんか？';
  @override
  String get hulpIntro =>
      'Androidは、しばらく開いていないアプリを制限します。'
      '通知を受け取り続けるには：';
  @override
  String get hulpAlleTelefoons => 'すべてのスマートフォン';
  @override
  List<String> get hulpAlleStappen => const [
    'ときどきSunMomentを開いてください。Androidにとってアプリが「使用中」のままになります。',
    '設定 → アプリ → SunMoment → バッテリー →「制限なし」を選ぶか、「使用していない時はアプリを一時停止する」をオフにします。',
    '通知がオンか確認します：設定 → アプリ → SunMoment → 通知。',
  ];
  @override
  List<String> get hulpSamsung => const [
    '設定 → バッテリー → バックグラウンドでの使用制限 →「スリープ中のアプリ」と「ディープスリープ中のアプリ」からSunMomentを外します。',
  ];
  @override
  List<String> get hulpXiaomi => const [
    '設定 → アプリ → SunMoment → バッテリーセーバー →「制限なし」。',
    'SunMomentの「自動起動」をオンにします。',
  ];
  @override
  List<String> get hulpOnePlus => const [
    '設定 → バッテリー → 詳細設定 → SunMomentの最適化をオフにします。',
    'SunMomentの「自動起動」をオンにします。',
  ];
  @override
  String get hulpSlot => 'それでも通知が来ない場合は、アプリを開いてください。いつでも最新のプランが表示されます。';
  @override
  String get grpPlaats => '場所';
  @override
  String get grpDak => "パネルと蓄電池";
  @override
  String get grpApparaten => '家電';
  @override
  String get grpHulp => 'ヘルプと情報';
  @override
  String get gekochtKort => '購入済み';
  @override
  String get gratisHierKort => 'このスマートフォンでは無料';
  @override
  String get gratisHier => 'お使いのスマートフォンではGoogle Playでこのアプリを販売できないため、すべて無料でお使いいただけます。';
  @override
  String get geenApparatenKort => '家電はまだありません';
  @override
  String dakKort(int n, String richting) => '${panelenAantal(n)}、$richting';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'オフ'
          : [
              if (ochtend != null) '朝$ochtend',
              if (avond != null) '夜$avond',
            ].join(' · ');
  @override
  String get nuLabel => '今';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => '晴れ',
        DayVerdict.wisselend => '晴れたり曇ったり',
        DayVerdict.weinigZon => '日差し少なめ',
      };
  @override
  String get programmaDuurVraag => 'ふだん選ぶコースは何時間かかりますか？（表示部に出ます）';
  @override
  String get programmaDuurEco =>
      'エココースは3〜4時間かかることがよくあります。';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      '${isToday ? '今日' : '明日'}は日差しの時間が残っていません：${_lijst(names)}。';
  @override
  String get timerStapVraag => "タイマーは何分・何時間刻みですか？";
  @override
  String timerStapHint(String uur) =>
      "最初は30分刻みで、途中から1時間刻みですか？その場合は「$uur」を選んでください。";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "この機種のタイマーは$grensを超えると1時間刻みです。刻みは「$uur」を選んでください。";
  @override
  String timerMerkStapVan(String uren) =>
      "この機種のタイマーは$uren刻みで設定します。";
  @override
  String get timerMerkMaxVerschilt =>
      "設定できる最長時間は機種によって違います。";
  @override
  String get timerLetOpKop =>
      "思ったとおりに動かないときは";
  @override
  String get timerLetOpStart =>
      "カウントダウンが始まりませんか？ドアがきちんと閉まっているか、スタートを押したかを確認してください。";
  @override
  String get timerLetOpMeteen =>
      "すぐに始まりますか？選んだ時間がコースの時間より短いためです。もっと長い時間を選んでください。";
  @override
  String get timerLetOpUit =>
      "電源を切ったり、停電したりしましたか？タイマーは消えていることがよくあります。もう一度設定してください。";
  @override
  String get timerLetOpSlot =>
      "ボタンが反応しませんか？チャイルドロックがかかっているかもしれません。多くの機種では、ロックマークのボタンを数秒長押しすると解除できます。";
  @override
  String get timerLetOpWasmiddel =>
      "洗濯物を長く待たせますか？液体洗剤より粉末洗剤が向いています。";
  @override
  String get accuVeilig =>
      "自転車やキックボード、バイクのバッテリーは、家にいて起きているときだけ充電してください。満充電になったらプラグを抜いてください。";
  @override
  String get voorbeeldAirco =>
      "スポットクーラー";
  @override
  String get voorbeeldBroodbakmachine =>
      "ホームベーカリー";
  @override
  String get voorbeeldStep =>
      "電動キックボード";
  @override
  String get voorbeeldScooter =>
      "電動バイク";
  @override
  String get voorbeeldSlowcooker =>
      "スロークッカー";
  @override
  String get voorbeeldWasDroog =>
      "洗濯乾燥機";
  @override
  String get timerMerkStopUit =>
      "取り消すときは、本体の電源を切ります。";
  @override
  String get timerMerkStopNul =>
      "取り消すときは、時間の表示が消えるまでタイマーボタンを押します。";
  @override
  String get timerMerkStopPauze =>
      "取り消すときは、先にスタート/一時停止を押し、時間をゼロにします。";
  @override
  String get timerMerkStopStart =>
      "取り消すときは、スタートボタンを数秒押し続けます。";
  @override
  String get timerMerkStopTimer =>
      "取り消すときは、タイマーボタンを数秒押し続けます。";
  @override
  String get timerMerkStopProgramma =>
      "取り消すときは、別のコースを選びます。";
  @override
  String get timerMerkStopMeteen =>
      "そのあとタイマーボタンをもう一度押すと、すぐに運転が始まります。";
  @override
  String get timerMerkStroomWeg =>
      "停電したり、プラグが抜けたりしましたか？予約は消えています。もう一度設定してください。";
  @override
  String get timerMerkStroomKlok =>
      "停電しましたか？時計とタイマーを設定し直してください。";
  @override
  String get timerMerkStroomBlijft =>
      "停電しても時計は動き続けます。";
  @override
  String get timerMerkGeenSchakelaar =>
      "コンセントとこの機械の間に、タイマーコンセントなどのスイッチを入れないでください。取扱説明書で禁止されています。";
  @override
  String get timerMerkTeKort =>
      "時間がコースより短いと、すぐに運転が始まります。";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam：タイマーが$stap刻みのため、日差しの時間に収まりません。$tijdに手動でスイッチを入れれば間に合います。";
  @override
  String get timerMerkVensterStart =>
      "時計で開始時刻だけを選びます。アプリの時刻をそのまま入れてください。";
  @override
  String get timerMerkVensterUren =>
      "時計で開始時刻を選び、次に時間数を選びます。アプリの開始時刻から終了時刻までの時間を数えてください。";
  @override
  String get timerMerkStopKnop =>
      "取り消すときは、タイマーボタンをもう一度押します。";
  @override
  String get timerMerkSlotOpen =>
      "充電器がロックされていると、充電は始まりません。先にロックを解除してください。";
  @override
  String get timerMerkLaadklep =>
      "ケーブルをつなぎ、車をロックします。そのあと1分以内に、充電口のふたの中にあるボタンを押してください。押すと、車は開始時刻まで待ちます。";
  @override
  String get timerMerkVenster =>
      "時計で開始時刻と終了時刻を選びます。アプリの時刻をそのまま入れてください。";
  @override
  String get timerLetOpSchakelklok =>
      "洗濯機、衣類乾燥機、食器洗い機をタイマーコンセントやスマートプラグにつながないでください。多くのメーカーが禁止しています。本体のタイマーを使ってください。";
  @override
  String timerMerkFout(String modellen) =>
      "2024年8月から11月に作られた$modellenをお使いですか？不具合で、すぐに運転が始まることがあります。メーカーが無料で修理します。";
  @override
  String get timerMerkStap10 =>
      "この機種は10分単位で設定します。";
  @override
  String get timerMerkEenSchema =>
      "充電器にもスケジュールがありますか？どちらか一方だけをオンにしてください。両方オンだと充電されないことがあります。";
  @override
  String get apparaatRijstkoker =>
      "炊飯器";
  @override
  String get apparaatAirco =>
      "エアコン";
  @override
  String get timerMerkAlle =>
      "すべて";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h時間';
    return h == 0 ? '30分' : '$h時間半';
  }

  @override
  String proefBijnaOm(int days) =>
      days >= 1 ? '無料体験：残り$days日' : '無料体験はまもなく終了します';
  @override
  String get ongedaanMaken => '元に戻す';
  @override
  String get apparatenKiezen => '家電を選ぶ';
  @override
  String get kiesMinstensEen => '家電を1つ以上選んでください。';
  @override
  String get apparaatWeg => '家電を削除しました。';
  @override
  String get naamNodig => '先に名前を入力してください';
  @override
  String get prijzenWissen => '料金を消去';
  @override
  String get ogBatterijPerDag => '日ごとのバッテリー';
  @override
  String get nachtMagWel => '夜でも大丈夫';
  @override
  String get faqNietGevonden => '質問が見つかりません。';
  @override
  String get faqZoeken => '質問を検索';
  @override
  String get accuInvullen => '家庭用蓄電池を入力する';
  @override
  String get feedbackEerstBericht => '先にメッセージを書いてください';
  @override
  String get widgetHandmatig => 'うまくいかない場合は、ホーム画面を長押しして「ウィジェット」→「SunMoment」を選んでください。';
  @override
  String avondVroegst(String tijd) => '$tijdより前にはできません。夜の通知は明日についてのお知らせです。';
  @override
  String get huisNietBijgewerkt => 'まだ更新されていません。しばらくしてからもう一度お試しください。';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'インターネットに接続されていません。接続が戻りしだい、家族の情報を更新します。';
  @override
  String get aiSyncHalf =>
      '家族の記録は届きました。このスマートフォンの記録は次回送られます。';
  @override
  String get aiWachttijdVoorbij =>
      '待ち時間が終わりました。もう一度お試しください。';
  @override
  String get aiNieuweCodeLater =>
      '接続が戻りしだい、ほかのスマートフォンにも伝わります。';
  @override
  String get huisNuBijwerken => '今すぐ更新';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      '自動バックアップ';
  @override
  String get backupUitleg =>
      'アプリがデータのコピーを、選んだフォルダ（「ドキュメント」やSDカードなど）に自動で保存します。保存はアプリを開いたときに行います。週に1回、変更があったときは多くても1日に1回です。新しい2つのコピーが残ります。ファイルを開く前にも、アプリがそこにコピーを1つ保存します。これは自分で消すまで残ります。アカウントは不要で、アプリから私たちに何も送りません。フォルダがこのスマートフォンの中だけにある場合、スマートフォンをなくしたり壊れたりするとコピーも失われます。できればSDカードを選ぶか、ときどきファイルを別の場所にも移してください。';
  @override
  String backupMap(String map) => 'フォルダ：$map';
  @override
  String backupLaatste(String datum) => '前回のバックアップ：$datum';
  @override
  String get backupNogGeen =>
      'まだバックアップはありません。';
  @override
  String get backupNu =>
      '今すぐバックアップ';
  @override
  String get backupAndereMap =>
      '別のフォルダを選ぶ';
  @override
  String get backupGeenToegang =>
      'フォルダにアクセスできなくなりました。もう一度フォルダを選んでください。';
  @override
  String get backupMislukt =>
      '前回のバックアップはうまくいきませんでした。後でもう一度試します。';
  @override
  String get backupNietNodig =>
      "今回は新しいバックアップを作りませんでした。最新のバックアップはフォルダにあります。";
  @override
  String get backupNuNiet =>
      "今はバックアップを作成しませんでした。後でもう一度お試しください。";
  @override
  String get backupTerugzetten =>
      '元に戻すには「$verhuisOpenen」をタップし、そのフォルダの一番新しいファイルを選んでください。';
  @override
  String get backupIphone =>
      'iPhoneやiPadでは、機器自体のバックアップ（iCloudまたはコンピュータ）がオンなら、データはその中に含まれています。';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "今日は家に人がいます"
      : "明日は家に人がいます";
  @override
  String nogEenWas(String van, String tot) =>
      "洗濯物がもう1回分ありますか？$van〜$totのあいだにスタートすると、こちらも大部分を太陽光でまかなえます。";
  @override
  String nogTeKomen(String kwh) => "今日これから：${approxKwh(kwh)}。";
  @override
  String ookGoed(String tijd) => "こちらもおすすめ：$tijdにスタート";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'もっと良い訳がありますか？お知らせください';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "自分で使う1kWhは、電力網に送る1kWhより約$bedrag価値が高くなります。";
  @override
  String get regelWaardeSchatting =>
      "これは控えめな見積もりです。下の出典をもとに私たちが計算しました。";
  @override
  String regelTotEnMet(String datum) =>
      "$datumまで適用";
  @override
  String get regelAlleenOnderzoek =>
      "公式の出典は見つかりませんでした。私たち自身の調査によるものです。";
  @override
  String get regelSalderenUitleg =>
      "電力網に送った電気を、電力網から使った電気から差し引くことができます。";
  @override
  String get regelIedereenSaldeert =>
      "ここでは、太陽光パネルのある家庭はすべてネットメータリングです。";
  @override
  String get regelPiekKwartier =>
      "電力網の料金の一部は、月の中で使用量が最も多かった15分間で決まります。大きな機器を同時にたくさん使うと高くなります。";
  @override
  String get regelPiekVermogen =>
      "基準電力より多くの電気を同時に使うと、その超えた分はkWhあたりの料金が高くなります。現在、ほとんどの家庭ではあまり影響はありません。";
  @override
  String regelStekkerTot(int watts) =>
      "プラグイン型パネルのセットは、合計で最大${watts}Wまで出力できます。";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "古い制度をまだ利用している人のみ：$naam";
  @override
  String get regelFeitSalderenTitel =>
      "ネットメータリングの終了";
  @override
  String get regelFeitSalderen =>
      "ネットメータリングはなくなりました。電力網から使う電気すべてにエネルギー税と付加価値税がかかります。電力網に送った電気はもう差し引かれません。";
  @override
  String get regelFeitMinimumTitel =>
      "売電の最低価格";
  @override
  String get regelFeitMinimum =>
      "電気の購入と売電を同じ電力会社と契約していて、一般的な住宅用の接続ですか？その場合、売った電気には、契約した電気料金（エネルギー税と付加価値税を除く）の少なくとも半分が支払われます。このルールは2027年、2028年、2029年に適用されます。";
  @override
  String get regelFeitKostenTitel =>
      "売電手数料";
  @override
  String get regelFeitKosten =>
      "電力会社は、電力網に送った電気に売電手数料をかけていますか？2027年から、この手数料は請求書にkWhあたりで記載されます。計算方法は契約書に書かれています。";
  @override
  String get regelFeitBatterijTitel =>
      "家庭用蓄電池でのエネルギー税の二重払い";
  @override
  String get regelFeitBatterij =>
      "家庭用蓄電池をお持ちですか？2027年から、電力会社は、ためてから電力網に戻した電気にエネルギー税が二重にかからないようにできます。ただし、義務ではありません。契約中の電力会社に聞いてください。";
  @override
  String get regelFeitTijdTitel =>
      "時間帯で価格が変わるプラン";
  @override
  String get regelFeitTijd =>
      "スマートメーターがあれば、大手の電力会社は時間帯によって価格が変わるプランを提供しなければなりません。電力会社に問い合わせてください。";
  @override
  String get regelFeitOverschotTitel =>
      "余剰電力は毎月精算";
  @override
  String get regelFeitOverschot =>
      "簡易補償では、電力網に送った電力は毎月精算され、その月に電力網から買った電力の価値を超えることはありません。残った分は失われます。";
  @override
  String get regelFeitNegatiefTitel =>
      "価格がマイナスのときは売電収入なし";
  @override
  String get regelFeitNegatief =>
      "新しい太陽光パネルでは、市場価格がマイナスの間、売電の支払いを受けられない場合があります。その時間帯は自家発電の電気を使いましょう。たとえば洗濯機に。";
  @override
  String get regelFeitExportgrensTitel =>
      "売電は出力の60%まで";
  @override
  String get regelFeitExportgrens =>
      "スマートメーターが付くまで、2027年より前に運転開始した、固定価格買取のある太陽光パネルは、売電が出力の60%までに制限されることがあります。それを超える分は失われます。晴れた日の昼は、車、電気温水器、蓄電池などで自分で使いましょう。";
  @override
  String get regelFeitExportHelftTitel =>
      "2027年以降のパネル：送電は50%まで";
  @override
  String get regelFeitExportHelft =>
      "2027年以降に運転を始める太陽光パネルは、制御装置付きのスマートメーターが付くまで、売電が出力の50%までに制限されることがあります。20\u00A0kWp以上では、その後も制限が続くことがあります。2\u00A0kWpまではこの制限はありません。晴れた日の昼は、残りを自分で使いましょう。";
  @override
  String get regelFeitNettariefTijdTitel =>
      "時間帯で変わる託送料金";
  @override
  String get regelFeitNettariefTijd =>
      "送配電会社が制御できるヒートポンプ、充電器、家庭用蓄電池（§ 14a）とスマートメーターがあれば、時間帯で変わる託送料金を選べます。時間帯は送配電会社が毎年決めます。";
  @override
  String get regelFeitExportVastTitel =>
      "9年間、売電の単価が少し高い";
  @override
  String get regelFeitExportVast =>
      "2027年末までに新しいパネルの接続を申し込んだPG&EとSCEのお客様は、9年間、売電分のクレジットが少し高くなります。";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "電力会社とのトラブルは？";
  @override
  String regelFeitHulp(String naam) =>
      "まず会社に苦情を伝えてください。解決しないときは、$naamが無料で助けてくれます。";
  @override
  String get regelFeitAccusubsidieTitel =>
      "家庭用蓄電池の補助金は減っていきます";
  @override
  String get regelFeitAccusubsidie =>
      "家庭用蓄電池への国の補助金は段階的に減ります。注文した日ではなく、設置した日で決まります。";
  @override
  String get regelFeitBelastingvrijTitel =>
      "売った電気に税金はかかりません";
  @override
  String get regelFeitBelastingvrij =>
      "自宅から売った電気の収入には、年間の上限まで所得税がかかりません。";
  @override
  String get regelFeitKortingWegTitel =>
      "売電の税額控除は終わりました";
  @override
  String get regelFeitKortingWeg =>
      "2026年以降に売った電気には、税額控除がありません。そのため、太陽光の電気は自分で使うほうが前よりお得です。";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "固定価格は10年で終わります";
  @override
  String get regelFeitTienJaarPrijs =>
      "太陽光の電気を固定価格で売れるのは10年間です。その後は新しい売り先を選ぶか、自宅でもっと使いましょう。新しい契約がないと、お金は受け取れません。";
  @override
  String get regelFeitTienJaarOudTitel =>
      "以前の制度は10年間です";
  @override
  String get regelFeitTienJaarOud =>
      "売った電気を使用量から差し引く以前の制度をまだ使っていますか？太陽光パネルの運転開始から10年で終わります。その日付を確認してください。その後は自宅で使うほうがお得です。";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "自宅の太陽光パネルに補助金";
  @override
  String get regelFeitSubsidiePanelen =>
      "自宅の太陽光パネルに国の補助金を受けられます。公式サイト「PM Surya Ghar」から申し込んでください。";
  @override
  String get regelFeitGeenBtwTitel =>
      "今はパネルと蓄電池に消費税がかかりません";
  @override
  String get regelFeitGeenBtw =>
      "太陽光パネルや家庭用蓄電池を設置しますか？今は付加価値税がかかりません。その後は5%になります。設置なしで買う場合は税がかかります。";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "混み合う時間の売電には上乗せ";
  @override
  String get regelFeitPiekVergoeding =>
      "送配電会社は、混み合う時間に家庭が送った電気にお金を払う決まりです。どの時間か、いくらもらえるかを電力会社に聞いてください。";
  @override
  String get regelFeitUurprijsTitel =>
      "1時間ごとの価格を選ぶ";
  @override
  String get regelFeitUurprijs =>
      "売った電気の価格はまだ月ごとですか？電力会社に1時間ごとの価格を頼めます。残った金額のうち、より多くを払い戻してもらえるようになります。月ごとの価格には戻せません。";
  @override
  String get regelFeitAftrekTitel =>
      "2026年の太陽光パネルの税額控除";
  @override
  String get regelFeitAftrek =>
      "2026年に自宅へ太陽光パネルを設置し、支払いも済ませましたか？費用の一部を所得税から引けます。2026年分の申告に書き、請求書を保管してください。";
  @override
  String get regelFeitDelenTitel =>
      "太陽光の電気を分け合う";
  @override
  String get regelFeitDelen =>
      "使わない太陽光の電気は、電線を通じて家族や近所など別の住所と分け合えます。先に登録が必要です。決まりは出典で確認できます。";
  @override
  String get regelFeitVerlooptTitel =>
      "クレジットには期限があります";
  @override
  String regelFeitVerloopt(int maanden) =>
      "売った電気のクレジットは$maandenか月有効です。その後は料金から引かれません。早めに使いましょう。";
  @override
  String get regelFeitAnderHuisTitel =>
      "クレジットを別の家で使う";
  @override
  String get regelFeitAnderHuis =>
      "売った電気のクレジットが残っていますか？同じ送配電会社や電力会社なら、あなた名義の別の家にも使えます。問い合わせてみてください。";
  @override
  String get regelFeitPerMaandTitel =>
      "月ごとに差し引き";
  @override
  String get regelFeitPerMaand =>
      "送った電気は、同じ月に電線から使った電気とだけ差し引きされます。晴れの多い月は、できるだけ自宅で使いましょう。";
  @override
  String get regelFeitAanmeldenTitel =>
      "太陽光パネルを登録しましょう";
  @override
  String get regelFeitAanmelden =>
      "電線につないだ太陽光パネルは、Eskomか自治体への登録が必要です。Eskomから直接電気を買っていますか？50 kVAまでの設備は、今のところ登録が無料です。";
  @override
  String get regelFeitContractTitel =>
      "電気を売るには契約が必要です";
  @override
  String get regelFeitContract =>
      "売電のお金を受け取れるのは、買い手と契約があるときだけです。契約がないと、電気は無料で電線に流れます。";
  @override
  String get regelFeitHelftTitel =>
      "半分まで売れます";
  @override
  String get regelFeitHelft =>
      "屋根で作った電気は、通常は半分まで売れます。家庭なら、そのために事業を登録する必要はありません。";
  @override
  String get regelFeitKortingOverTitel =>
      "以前の税額控除が残っていませんか？";
  @override
  String get regelFeitKortingOver =>
      "2025年より後に設置した太陽光パネルには、連邦の税額控除がありません。以前の控除が残っていれば、次の申告に繰り越せます。";
  @override
  String get regelFeitOudeDatumTitel =>
      "以前の制度は決まった日に終わります";
  @override
  String get regelFeitOudeDatum =>
      "売った電気を使用量から差し引く以前の制度をまだ使っていますか？ここに表示された日に、すべての人で終わります。その後は自宅で使うほうがお得です。";
  @override
  String get regelFeitMeldNaTitel =>
      "新しい太陽光パネルは登録を";
  @override
  String regelFeitMeldNa(String naam) =>
      "新しい太陽光パネルを登録してください：$naam。運転開始から4週間以内なら間に合います。";
  @override
  String get regelNetbeheerderDno =>
      "地域の送配電会社（DNO）";
  @override
  String get regelFeitMeldVoorTitel =>
      "先に届け出、それから運転";
  @override
  String regelFeitMeldVoor(String naam) =>
      "太陽光パネルは、発電を始める前に届け出てください：$naam。設置業者が行うことも多いので、確認しましょう。";
  @override
  String get regelFeitNulBtwTitel =>
      "自宅の太陽光パネルは付加価値税なし";
  @override
  String get regelFeitNulBtw =>
      "自宅に太陽光パネルを設置しますか？パネルと設置工事に付加価値税はかかりません。";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "小さな設備なら所得税なし";
  @override
  String get regelFeitKleinBelastingvrij =>
      "自宅の太陽光パネルの電気を売っていますか？小さな設備なら、その収入に所得税はかかりません。対象の大きさは出典で確認できます。";
  @override
  String get regelFeitTwintigJaarTitel =>
      "買い取りは20年間";
  @override
  String get regelFeitTwintigJaar =>
      "法律で決まった買い取りは20年間続きます。いつ終わるか調べておくと、次の方法を早めに選べます。";
  @override
  String get regelFeitUurMarktTitel =>
      "買い取り価格はその時の市場価格に連動";
  @override
  String get regelFeitUurMarkt =>
      "送配電会社と別の取り決めがない場合、売った電気の価格はその時の市場価格に連動します。晴れた時間は安くなることがあります。小さな設備には最低価格が残ります。";
  @override
  String get regelFeitOpAfstandTitel =>
      "緊急時は遠隔で出力を下げます";
  @override
  String get regelFeitOpAfstand =>
      "新しい太陽光パネルは、遠隔で出力を下げたり止めたりできる必要があります。行われるのは電力網の緊急時だけで、最後の手段です。一定の大きさ以上だけが対象の場合もあります。";
  @override
  String get regelFeitStopcontactTitel =>
      "停電のときの太陽光発電";
  @override
  String get regelFeitStopcontact =>
      "停電しましたか？多くの太陽光発電には、専用コンセントが使える自立運転機能があります。コンセントの場所と切り替え方法を、今のうちに確認しておきましょう。";
  @override
  String get regelFeitSteunTitel =>
      "自宅の太陽光パネルへの支援";
  @override
  String regelFeitSteun(String naam) =>
      "自宅の太陽光パネルに使える支援があります：$naam。注文する前に、対象になるか出典で確認してください。";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'シンプル表示';
  @override
  String get eenvoudigeWeergaveUitleg =>
      '次にすることだけを大きな文字で表示します。';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'コントラストを上げる';
  @override
  String get meerContrastUitleg =>
      'スマートフォンの設定に関係なく、文字を濃く、枠をはっきりさせます。';
  @override
  String get planAlleTijden =>
      'すべての時刻とチェック';
  @override
  String planVoorproef(int n) =>
      '家電$n台 · 開始時刻・開始ボタン・その理由';
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${datumKort(d)}（${weekdagLang(d.weekday)}）';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      '電気料金の払い方がまだ分かっていません。そのため、アプリはまだ時間を出しません。請求書を見てください。1kWhあたりの料金が2つあり、金額が違えば、安い時間帯があります。';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      '合っていますか？バッテリーにはAhと書かれていることが多いです。${ah}Ah（${volt}V）は${kwh}kWhです。';
  @override
  String get hintNachtGb =>
      'コーンウォールの消防は、洗濯機や衣類乾燥機を夜間に動かさないよう勧めています。夜は避けたいですか？';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      '車：$from〜$toに1相あたり${amps}Aで充電してください。ゆっくり充電すると、月の最大ピークが低く保てます。';
  @override
  String get ampMinVraag =>
      "車の充電電流は最低何アンペアですか？";
  @override
  String get autoTraagVerlies =>
      'ゆっくり充電すると、車の充電器での損失が少し増えます。';
  @override
  String get frTempoNoot =>
      'Tempo：アプリはまだその日の色を知りません。毎日を青の日として計算します。赤の日は高い時間帯の料金がずっと高くなります。';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => '先に答えを選んでください。';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'パネル：$dak、1枚あたり$wp'
      '${hoek == null ? '' : '、傾き$hoek°'}。';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)}設定する時間帯が変わりました。'
      '${clockChanged ? '夏時間の切り替えで、時計が1時間変わりました。' : ''}';
  @override
  String plaatsenGevonden(int n) => '見つかった地域：$n';
  @override
  String plaatsGekozen(String naam) => '選択：$naam';
  @override
  String get verhuisdZelfdePlaats => '同じ地域内で引っ越しましたか？';
  @override
  String get helpGetallenFout =>
      'アプリは今、数値を読み込めません。もう一度お試しください。うまくいかない場合は、通常のメッセージを送ってください。';
  @override
  String get checkGetallenFout => 'アプリは今、数値を読み込めません。もう一度お試しください。';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "$plaatsの時刻で表示しています。";
  @override
  String get plaatsUitlegZonder =>
      "お住まいの地域の電気料金と安い時間帯、そして天気のために使います。住所もGPSも不要です。お近くの町で十分です。";
  @override
  String vasteZonOpener(String van, String tot) =>
      '晴れの日が続きます：毎日$vanから$totまで。変わったらお知らせします。';
  @override
  String get nieuweTelefoonBackup =>
      'このスマートフォンでは自動バックアップがオフになっています。';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen日間はすべて使えます。その後も、今日いちばん日が差す時間は無料のまま。ほかの機能は、希望すれば一度だけの支払いで使えます。";
  @override
  String get welkomAuto =>
      "電気自動車にも使えます。";
  @override
  String get boilerKlokSeizoenDal =>
      "温水器：この時期は日差しが足りません。安い時間帯に沸き上げてください。";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "温水器：この時期は日差しが足りません。時間を変えても電気代は変わりません。";
  @override
  String get boilerVoetDal =>
      "冬にお湯が足りませんか？安い時間帯にもう1つ時間帯を追加してください。温水器は60°C未満に設定しないでください。";
  @override
  String get boilerVoetEenPrijs =>
      "冬にお湯が足りませんか？もう1つ時間帯を追加してください。温水器は60°C未満に設定しないでください。";
  @override
  String get anderBalkonVraag =>
      "ベランダも変わりましたか？";
  @override
  String get anderBalkonJa =>
      "はい、別の場所です";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "新しい場所：$name。ベランダ用パネルの向きや置き方も変わりましたか？その場合、影、パワコンの出力、昨年の発電量の設定が消えます。アプリがベランダ用パネルについて学んだ内容も消えます。記録と節約額はそのまま残ります。"
      : "新しい場所：$name。屋根やパネルも変わりましたか？その場合、影、パワコンの出力、昨年の発電量の設定が消えます。アプリがパネルについて学んだ内容も消えます。記録と節約額はそのまま残ります。";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => '${watts}W未満';
  @override
  String get onleesbaarBackupTekst => 'バックアップがありますか？それなら元に戻してください。';
  @override
  String get onleesbaarBackupKnop => 'バックアップを戻す';
  @override
  String allesWissenBackupMap(String map) =>
      'フォルダ「$map」のバックアップはそのまま残ります。自分で削除できます。';
  @override
  String get toegankelijkheid => 'アクセシビリティ';
  @override
  String huisVerhuisdDoor(String naam) =>
      '「$naam」が新しいコードを作りました。新しいコードをもらって、下に入力してください。';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? '家族の誰かが新しいコードを作りました。新しいコードをもらって、入力してください。'
      : '「$naam」が新しいコードを作りました。新しいコードをもらって、入力してください。';
  @override
  String get huisNieuweCodeTitel => '新しい接続コード';
  @override
  String get huisCodeInvullen => 'コードを入力';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => '今後表示しない';
  @override
  String get tegelLabel => 'いつ動かす？';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => '機械の前で';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naamは$aan頃に開始、$klaar頃に終了";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'この時期としては、今日は良い日です。';
  @override
  String get maandZonMinder =>
      'この時期としては、日差しがいつもより少なめでした。天気のせいで、あなたのせいではありません。';
  @override
  String get maandZonMeer =>
      'この時期としては、日差しがいつもより多めでした。';
  @override
  String get maandZonGewoon =>
      'この時期としては、日差しはほぼいつもどおりでした。';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "時間帯はあまり関係ありません：$van〜$totのあいだにスタート";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat：時間帯はあまり関係ありません。$van〜$totのあいだにスタート";
  @override
  String get heelGoedMoment => "とても良いタイミング";
  @override
  String get goedMoment => "良いタイミング";
  @override
  String get prijsVastZonSchatting =>
      "明日の電気料金は確定しています。日差しの量はまだ予報です。";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      '前回のバックアップ：$datum。確認済み：ファイルは読み込めます。';
  @override
  String get backupNietLeesbaar =>
      '新しいバックアップを正しく読み戻せませんでした。以前のバックアップはそのまま残ります。後でもう一度試します。';
  @override
  String verhuisInhoud(int beurten) =>
      'このファイルの記録の件数：$beurten';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'アプリが確認したすべての項目';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'まだ天気予報を取得していません。'
      : '天気予報の最終取得：$tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'アプリの前提：';
  @override
  String aannameChipHoek(int hoek) =>
      '傾き$hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '1枚あたり$watt';
  @override
  String get aannameChipsKlopt =>
      '合っています';
  @override
  String get aannameChipsHint =>
      'タップすると設定で変更できます。';
  @override
  String get snelVragen =>
      '今スタート？それとも後で？';
  @override
  String get snelVragenUitleg =>
      '別の時間にスタートしたときの太陽光の量です。';
  @override
  String snelGepland(String tijd, int pct) =>
      '予定どおり$tijdにスタートしますか？その場合、電気の${approxPercent(pct)}が自分の太陽光でまかなえます。';
  @override
  String snelNu(int pct) =>
      '今スタートしますか？その場合は${approxPercent(pct)}です。';
  @override
  String snelUiterlijk(String tijd) =>
      '後にしたいですか？遅くとも$tijdにスタートしてください。ほぼ同じくらい良いです。';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      '$duur以内にスタートする必要がありますか？その場合は$tijdにスタートしてください。${approxPercent(pct)}が自分の太陽光でまかなえます。';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      '新しい予報：開始は$nuに変更（前は$was）';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "日食（$venster）：ここでは月が太陽の最大約${percent(procent)}を隠します。その間、パネルの発電は少なくなります。";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      '今日の特別な時間';
  @override
  String get specialTitel =>
      '特別な時間（今日だけ）';
  @override
  String get specialUitleg =>
      '電力会社や送配電会社から今日についての連絡がありましたか？その時間をここに入力してください。今日はその時間を考えて計画します。明日には消えます。';
  @override
  String get specialLieverNiet =>
      'その時間は電気をなるべく使わない';
  @override
  String get specialJuist =>
      'その時間にこそ電気を使う（無料または特に安い）';
  @override
  String get specialVan =>
      '何時から？';
  @override
  String get specialTot =>
      '何時まで？';
  @override
  String get specialFout =>
      '終わりの時刻は始まりの時刻より後にしてください。';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? '今日の$from〜$toは電気を使わないように頼まれています。その時間には何も計画しません。'
      : '今日の$from〜$toは電気が無料または特に安いと入力されています。できるだけその時間を選びます。';
  @override
  String get prijsVanafKnop =>
      '日付を決めて新しい料金';
  @override
  String get prijsVanafUitleg =>
      'たとえば1月1日からの新しい契約です。過ぎた日も選べます。その日までは今の料金で、その後は新しい料金で計算します。前の年に節約した分は古い料金のまま数えます。ただし、その同じ年のその日より前に節約した分は、その日から新しい料金で数えます。';
  @override
  String get prijsVanafDag =>
      '開始日';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      '$datumから：$bedragen';
  @override
  String margeRand(int min) =>
      'コースが収まるときは、安い時間帯の始まりと終わりから$min分あけて計画します。メーターの時計は少しずれていることがあります。この$min分はアプリが独自に決めたものです。';
  @override
  String margeRandPastNiet(int min) =>
      '安い時間帯の始まりや終わりから$min分あけると、このコースは収まりません。そのため境目の近くになっています。この時刻を正確に守ってください。';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "太陽の前に木や家がありますか？パネルが何時頃まで、または何時頃から影になるかを選んでください。その時間は、太陽そのものではなく空からの光だけで計算します。アプリは、これを選んだ日を覚えておきます。ほかの月は太陽の位置が違うので、アプリが時刻を自動で計算し直します。葉を落とす木には、この計算は合いません。";
  @override
  String get terugleverGrens =>
      "パワコンが電力網へ送れる上限";
  @override
  String get terugleverGrensUitleg =>
      "空欄＝上限なし。送配電会社か施工業者がわかります。アプリは蓄電池の充電時刻にだけ使います。";
  @override
  String accuLaadPas(String tijd) =>
      "今日は蓄電池の充電を$tijd頃から始めてください。そうすれば、太陽光の発電が売電の上限を超えたときにまだ空きがあります。開始時刻を設定できない蓄電池アプリもあります。";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "明日は蓄電池の充電を$tijd頃から始めてください。そうすれば、太陽光の発電が売電の上限を超えたときにまだ空きがあります。開始時刻を設定できない蓄電池アプリもあります。";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "太陽が予報どおりなら、これで、電力網への売電上限${watt}Wを超えて失われるはずの約${kwh}kWhの太陽光を残せます。";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMomentはまだカメラを使えません。スマートフォンの設定でカメラを許可してください。または、コードを貼り付けるか入力してください。";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "ドイツとルクセンブルクでは、1kWhあたりの託送料金（Netzentgelt）もかかります。請求書に書いてあります。「$allInBelasting」に足してください。";
  @override
  String get allInEnerginet =>
      "Energinetの送電料金とシステム料金は、アプリは加えません。請求書に別に書いてあります。「$allInBelasting」に足してください。";
  @override
  String get contractNorgespris =>
      "Norgesprisを利用していますか？それなら「$contractEen」を選んでください。Norgesprisでは電気の価格は毎時間同じです。";
  @override
  String get tariefPrijzenGelijk =>
      "入力した料金が同じです。それなら時間帯で料金は変わりません。「$contractEen」を選ぶほうがよいでしょう。";
  @override
  String get blokGelijk =>
      '開始と終了が同じです。別の終了時刻を選んでください。';
  @override
  String get alNetUrenAlEr =>
      "この時間帯はすでにリストにあります。";
  @override
  String alNetUrenAfgerond(String uren) =>
      "15分単位に丸めました：$uren";
  @override
  String get blokHalf =>
      '開始時刻と終了時刻の両方を選んでください。そうしないとこの時間帯は数えられません。';
  @override
  String get prijsAndereOok =>
      'もう一方の料金も入力してください。';
  @override
  String contractLiepKop(String datum) =>
      "ご契約は$datumまででした。安い時間帯と料金はまだ合っていますか？";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "アプリが今わかっている時間別料金では、この固定料金より1kWhあたり約$verschil安くなる計算です。1日や2日では、1年全体のことはあまりわかりません。";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "アプリが今わかっている時間別料金では、この固定料金のほうが1kWhあたり約$verschil安くなる計算です。1日や2日では、1年全体のことはあまりわかりません。";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      '後で設定する場合は、アプリに出る設定を選んでください。';
  @override
  String get gisterenAlGezet => '昨夜すでにタイマーを設定した場合は、そのままで大丈夫です。';

  @override
  String meldingLaterKlaar(String tijd) =>
      '後で設定する場合は、$tijd頃に終わる設定を選んでください。';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name：明日$tijd頃に始まるようにしてください。';
  @override
  String get prijsVanafKosten =>
      '売電手数料も変わりますか？その日にご自身で変更してください。';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      '時間帯は電気代にほとんど影響しません';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'ヒートポンプが太陽の電気を自分で使います。家電に回る分はほとんど残りません。';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "なし";
  @override
  String stroomkaartGoedkoop(String tijden) => "安い時間：$tijden";
  @override
  String get stroomkaartTikHint => "時間をタップすると詳しく表示されます。";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "無料のまま：今日の安い時間帯と、料金が出たら明日の安い時間帯。";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag家電1回の運転で約${kwhDag}kWhの太陽光を使え、${isToday ? '今日' : '明日'}は約${kwhNu}kWhです。後の日が${grens}kWh以上多いときだけ「待ちましょう」と表示します。";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag家電1回の運転で約${kwhDag}kWhの太陽光を使え、${isToday ? '今日' : '明日'}は約${kwhNu}kWhです。${isToday ? '今日' : '明日'}は家電に向いた日当たりのよい時間がありませんが、その日はありそうです。";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "同じパネルの場合は、影の設定と、アプリがパネルについて学んだ内容が消えます。パネル${batterij ? 'と蓄電池' : ''}の設定はそのまま残ります。";
  @override
  String get verhuisKoppelVraag =>
      "接続した機器も一緒に引っ越しますか？";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "接続中：$namen\n\n持っていく場合は、接続を残してください。前の家に置いていきますか？その場合、アプリは読み取りをやめ、その機器のキーとパスワードをこのスマートフォンから消去します。一部だけ持っていきますか？今は残しておき、残りの機器は「$plek」で接続を解除してください。";
  @override
  String get verhuisKoppelHoud => "接続を残す";
  @override
  String get verhuisKoppelWeg => "接続を消去";
  @override
  String verhuisOokGewist(String namen) => '次の設定も消えます：$namen。';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      '「$ja」では次の設定も消えます：$namen。';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "$van〜$tot$eenheidの範囲で入力してください。";
  @override
  String get verhuisPrijzenWeg =>
      "自分で入れた電気料金と、契約についての回答も消えます。";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "このタイマーで設定できる時間は、コースの長さを超えません。その場合は、手で電源を入れる時刻をアプリがお知らせします。";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "アプリを設定し直しましたか？それなら「$bestand」を選んでください。その前のデータが入っています。";
  @override
  String get backupTelefoonKwijt =>
      "フォルダがこのスマートフォンの中にありますか？それならスマートフォンをなくしたり壊れたりすると、コピーも消えます。ときどきファイルを別の場所にも保存してください。";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "アプリはまず、今のデータのコピーをバックアップ用のフォルダに保存します。このコピーの名前には「voor-overzetten」が入ります。";
  @override
  String get verhuisKopieMislukt =>
      "コピーを作れませんでした。何も変わっていません。それでもデータを移す場合は、先に自動バックアップをオフにしてください。";
  @override
  String get backupVoorOverzetten =>
      "ファイルを移す前の状態に戻すには、名前に「voor-overzetten」が入ったファイルを選んでください。";
  @override
  String get backupGemaakt => "バックアップしました。";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "デジタルメーターがあり、セットの出力が${watts}W未満ですか？その場合は届け出は不要です。それ以外の場合は、送配電会社に届け出てください。";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "ここでは公式の上限が見つかりませんでした。アプリは最大${watts}Wのセットとして計算します。";
  @override
  String get regelStekkerMelden =>
      "セットを送配電会社に届け出てください。";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "${watts}W未満でデジタルメーターなら、届け出は不要です。${watts}W以上、または古いメーターの場合は、送配電会社に届け出てください。";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "安い時間帯の料金が本当に安いかも確認してください。多くの電力会社では同じ料金です。";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "基準電力を超えた分の託送料金";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "引っ越しましたね。送配電会社が変わったかもしれません。";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "家の電源ではなく、車をどう充電するかについての質問です。わからない場合は単相を選んでください。";
  @override
  String get ampUitleg =>
      "充電器のアプリか銘板に書いてあります。車がそれより小さい電流でしか充電できない場合は、車に合わせて選んでください。";
  @override
  String autoGemeten(String kw) =>
      "EV充電器の実測：${kw}kW。";
  @override
  String get autoGemetenOvernemen =>
      "これを使う";
  @override
  String get autoZelfUitleg =>
      "この場合、アプリは車の充電時間を表示しません。";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "そのときは充電電流を${amps}Aに設定してください。";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "アプリはまず1相・${amps}Aの充電電流で計算します。3相や別の電流なら、$whereで変更してください。"
      : "アプリはまず1相・${amps}Aの充電電流で計算します。別の電流で充電するなら、$whereで変更してください。";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      '冷蔵庫：年間消費電力量kWh（ラベルに記載）';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "合っていますか？バッテリーにはAhと書かれていることが多いです。${ah}Ahは、12Vなら${kwh12}kWh、24Vなら${kwh24}kWh、48Vなら${kwh48}kWhです。";
  @override
  String get ogOnderweg =>
      "移動中ですか？それなら「$instellingen → $grpPlaatsPanelen → $grpPlaats」で今いる場所を選んでください。パネルの向きが今も合っているかも確かめてください。";
  @override
  String ogPerDag(String kwh) =>
      "1日${kwh}kWh";
  @override
  String aannameOgVerbruik(String kwh) =>
      "大きな家電を除いた1日の決まった使用量：${kwh}kWh。";
  @override
  String aannameOgReserve(int pct) =>
      "バッテリーが使える部分の${percent(pct)}を下回ると、アプリはその日を「余裕がない」とします。これは天気予報が外れたときのための予備です。";
  @override
  String get aannameOgStart =>
      "バッテリーがどれくらい充電されているかアプリが知らない場合は、使える部分が半分あるものとして計算します。";
  @override
  String aannameOgWeg(String kwh) =>
      "留守のときは、1日${kwh}kWhで計算します。何も入れなければ、決まった使用量の4分の1です。";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "安い時間帯の料金が、高い時間帯の料金より高くなっています。合っていますか？";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      '「$doeIk」を押すと、そのヒントも数えます。';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "太陽光パネルがなく、お使いの1時間ごとの料金はこのアプリでは表示できません。その間は、アプリはすべて無料のままです。";
  @override
  String get gratisVoorJouProefAl =>
      "太陽光パネルがなく、1日中同じ電気料金です。この場合、ロックを解除するものはなく、アプリはすべて無料のままです。パネル、安い時間帯、1時間ごとに変わる料金が加わっても、新しい無料体験は始まりません。以前の無料体験がそのまま適用されます。";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "このファイルは大きすぎます。SunMomentのファイルはずっと小さいものです。前のスマートフォンで作ったファイルを選んでください。";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      '地名：GeoNames（CC BY 4.0）。家電の消費電力の推移：REFIT、University of Strathclyde（CC BY 4.0）。地点ごとの日射の年間データ：PVGIS、© 欧州連合。アプリがこれらのデータを加工しています。';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "空欄＝上限なし。送配電会社または施工業者が知っています。アプリは消費電力の大きい家電を、太陽光の発電がその上限を超える時間帯になるべく入れます。";
  @override
  String get eigenGrens =>
      "契約の最大電力";
  @override
  String get eigenGrensUitleg =>
      "空欄＝上限なし。たとえば主ブレーカーや契約アンペア（契約電力）。プランの合計が上限を超えるとアプリが知らせます。そのとき時間や充電電流が変わるのは車だけで、ほかはそのままです。kWでは：契約40Aはおよそ4kW、60Aはおよそ6kW。";
  @override
  String get eigenGrensIt =>
      "イタリアでは多くの家庭が3kWで、メーターは少なくとも10%多く使えるため、約3.3kWです。";
  @override
  String eigenGrensNotitie(String kw) =>
      "同時ではなく順番に：上限の$kwを超えにくくなります。";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "$tijd頃、プランの合計が約$kwになります。上限の$grensを超えています。1台を後にずらしてください。";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "同時に動くもの：$lijst。家のその他の使用量の見込みも足しています。";
  @override
  String get eigenGrensDeAuto => "車";
  @override
  String get eigenGrensDeBoiler => "温水器";
  @override
  String eigenGrensAuto(String pad) =>
      "その時間に車を充電していますか？充電電流（$pad）を下げるか、後で充電してください。";
  @override
  String get klaarVoor =>
      "終了時刻";
  @override
  String get klaarVoorUitleg =>
      "決まった時刻までに終わらせたいですか？アプリはその前に終わる一番よい時間を選びます。";
  @override
  String get klaarVoorGeen =>
      "時刻の指定なし";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naamを$tijdまでに終える場合：一番よい時間より自家発電の太陽光が約$kwh少なくなります。";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naamを$tijdまでに終えるのは、今日の太陽光では無理です。";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "明日は太陽光で蓄電池が満タンになりません。今夜の安い時間帯（$van〜$tot）に充電しますか？約$lo〜${hi}kWhで足ります。推定のみ：アプリは蓄電池と連携しておらず、実際の残量を知らず、何も操作しません。";
  @override
  String get accuNetDynamisch =>
      "電気料金が1時間ごとに変わる契約では、今夜電力網から蓄電池を充電するかの助言は出しません。固定の安い時間帯が必要です。";
  @override
  String get accuNetNiet =>
      "明日は太陽光で蓄電池が満タンになります。今夜は電力網からの充電は不要です。推定のみ：アプリは蓄電池と連携しておらず、実際の残量を知らず、何も操作しません。";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "明日は太陽光で蓄電池が満タンになりません。今夜の安い時間帯（$van〜$tot）に充電しますか？約$lo〜${hi}kWhで足ります。連携した蓄電池の今の残量からの推定です。アプリは何も操作しません。";
  @override
  String get accuNetNietGemeten =>
      "明日は太陽光で蓄電池が満タンになります。今夜は電力網からの充電は不要です。連携した蓄電池の今の残量からの推定です。アプリは何も操作しません。";
  @override
  String get accuZonderPanelen =>
      "パネルがない場合、蓄電池は電力網からだけ充電されます。";
  @override
  String accuNetPct(String lo, String hi) =>
      "これは蓄電池の約$lo〜$hi%です。";
  @override
  String get accuNetPiek =>
      "フルパワーではなく、その時間帯に分けてゆっくり充電してください。そうすれば充電で月間ピークが更新されません。";
  @override
  String get accuNetGrens =>
      "その時間帯に分けて、フル出力ではなくゆっくり充電しましょう。そうすれば、車や他の機器と合わせても自分の上限を超えにくくなります。";
  @override
  String get vergelijkMetPanelen =>
      "太陽光パネルがある場合、この計算は電力網から買う電気だけが対象です。";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "ここでは時間帯ごとに相殺されます。昼に売電した太陽光の電気は、夜に電気を使う分にはふつう少なく数えられます。そのため昼の自家消費のほうが得です。";
  @override
  String get regelPiekPerDag =>
      "電力網の料金の一部は、毎日の中で使用量が最も多かった15分間で決まります。その日ごとのピークが請求期間全体で合計されます。大きな機器を同時にたくさん使うと高くなります。";
  @override
  String get regelPiekAfschakelen =>
      "契約電力が決まっています。一度にそれより多く使うとメーターが電気を止め、入れ直す必要があります。大きな家電をいくつも同時に使うと止まることがあります。";
  @override
  String get piekNotitieAfschakelen =>
      "同時ではなく順番に：そうすれば契約電力を超えず、メーターが電気を止めることもありません。";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "契約の終了日";
  @override
  String get contractTotUitleg =>
      "終了日を入れますか？その約6週間前に、契約を見直すための落ち着いたカードが1枚だけ表示されます。";
  @override
  String get nietIngevuld =>
      "未入力";
  @override
  String contractEindeKop(String datum) =>
      "ご契約は$datumまでです。落ち着いて見直すのによい時期です：";
  @override
  String get contractKijkUren =>
      "安い時間帯があるか、あればどの時間か";
  @override
  String get contractKijkTerug =>
      "売電にかかる費用、または得られる収入";
  @override
  String get contractKijkSoort =>
      "固定料金か、時間ごとの料金か";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "売電を比べる";
  @override
  String get terugVergelijkUitleg =>
      "別のプランなら売電でいくらになるでしょうか。自分で見つけたプランの金額を入力してください。";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "今の売電単価は1kWhあたり$vergoedingです。";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "今の売電手数料は1kWhあたり$kostenです。";
  @override
  String get terugVergelijkJouwVast =>
      "年間の売電手数料（固定額または段階制）";
  @override
  String get terugVergelijkVergoeding =>
      "プランの売電単価（1kWhあたり）";
  @override
  String get terugVergelijkKosten =>
      "プランの売電手数料（1kWhあたり、なければ空欄）";
  @override
  String get terugVergelijkVast =>
      "プランの年間の売電手数料（固定額または段階制、なければ空欄）";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "昨年と同じだけ売電すると（${withKwh(kwh)}）、このプランのほうが年に${approx(bedrag)}多くなります。これは推定です。";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "昨年と同じだけ売電すると（${withKwh(kwh)}）、今の契約のほうが年に${approx(bedrag)}多くなります。これは推定です。";
  @override
  String get terugVergelijkNodig =>
      "プランの売電単価と昨年の売電量を入力すると、アプリが比較します。";
  @override
  String get terugVergelijkEigenNodig =>
      "まず自分の売電単価を入力してください。そうすれば比較できます。";
  @override
  String get terugVergelijkGrens =>
      "計算方法：昨年のkWh ×（売電単価 − 1kWhあたりの手数料）− 年間の手数料。その他の費用や割引は含まれません。";
  @override
  String get terugVergelijkUurprijs =>
      "売電は時間ごとの価格です。そのため、アプリは固定の売電単価と比較できません。";
  @override
  String get slimStekkerKopieer =>
      "スマートプラグ用に時刻をコピー";
  @override
  String get slimStekkerUitleg =>
      "プラグや車のアプリに貼るための普通のテキストです。何も連携・送信されません。";
  @override
  String slimStekkerAuto(String venster) =>
      "車の充電：$venster";
  @override
  String get slimStekkerGekopieerd =>
      "コピーしました。プラグや車のアプリに貼り付けてください。";
  @override
  String get machineNotitie =>
      "機械のそばのメモ";
  @override
  String get machineNotitieUitleg =>
      "機械の前で見る1行のメモです。例：「エコ40」コースを選ぶ。";
  @override
  String get systeemTitel =>
      "あなたのシステム";
  @override
  String get systeemUitleg =>
      "あとで見るために：設置した業者と保証期間の終わり。すべて空欄でかまいません。バックアップに含まれます。";
  @override
  String get systeemInstallateur =>
      "施工業者";
  @override
  String get systeemGeplaatst =>
      "設置日";
  @override
  String get systeemGarantie =>
      "保証期限";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "残量：${percent(pct)}（$moment時点）。アプリはここから計算します。";
  @override
  String get boilerOpwarmUren =>
      '加熱にかかる時間（冷えた状態から）';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "出典：MeteoSwiss（ICON-CH）、CC BY 4.0、加工あり";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "発電機：${isToday ? '今日' : '明日'}は不要です。太陽光だけでバッテリーが満充電になります。";
  @override
  String ogWeerVoor(String plaats) =>
      "天気は「$plaats」のものです。別の場所にいるときは、「$instellingen → $grpPlaatsPanelen → $grpPlaats」で場所を選んでください。";
  @override
  String panelenMeerDan(int max, String pad) =>
      "$max枚より多いですか？$max枚を選んでください。残りは「$pad」で2つ目の屋根面として追加できます。";
  @override
  String get aannamePanelenGeschat =>
      "パネルの枚数は推定です。設定時にはまだ分からなかったためです。";
  @override
  String get accuStandHuisUitleg =>
      "蓄電池またはパワコンのアプリを見て、表示されている割合を入力してください。";
  @override
  String get allInZonderNettarief =>
      "これに送配電会社の託送料金が加わります。アプリはそれも計算に入れています。";
  @override
  String frAchtUren(String duur) =>
      "フランスでは、時間帯別メーターの安い時間は1日8時間です。入力されたのは$duurです。午後などの時間帯が抜けていませんか？";
  @override
  String totaalBeurten(int runs) =>
      '自宅の太陽光で$runs回運転';
  @override
  String get hetHelePlan =>
      "プラン全体";
  @override
  String get gebruiktAanname =>
      "これは一般的な1回分の値で、アプリはこの消費量を想定しています。";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam：アプリでは1回のコースを$duurとしています。";
  @override
  String get timerAndersKop =>
      "どれにも当てはまらないとき";
  @override
  String timerAndersUitleg(String geen) =>
      "開始時刻（例：10:00に開始）しか設定できない機種なら、「$geen」を選び、その時刻をご自分で設定してください。その場合、アプリは誰かが在宅の日だけ予定を立てます。タイマーをアプリの表示ほど短く設定できないときは、その時刻にご自分でスイッチを入れてください。";
  @override
  String accuStekkerNietVol(String kwh) =>
      "コンセント式蓄電池は満充電になりません（太陽光で入るのは${approxKwh(kwh)}）。日中に使う分はパネルから直接届きます。";
  @override
  String kaartSluitenVan(String titel) =>
      "「$titel」を閉じる";
  @override
  String geteldAls(String bedrag) =>
      "1kWhあたり$bedragとして計算します。";
  @override
  String get ogGeneratorOok =>
      "陸電や走行中に充電するときも、その時間とkWをここに入力してください。";
  @override
  String get ecoDuurtLanger =>
      "ただし、時間は長くなります。";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naamを$tijdまでに終える場合：一番安い時間より高くなります。";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naamを$tijdまでに終えられる時間がありません。終了時刻を外せば、動かせる時間があります。";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      '更新されていません：このつながりの家は削除されたため、アプリはもう何も共有しません。また共有するには「$huisOntkoppelen」をタップしてください。そのあと家族にコードをもらい、「$huisHebCode」をタップしてください。';
  @override
  String get uitnodigingUitleg =>
      'このコードを新しいスマートフォンに送るか、QRコードを読み取ってもらいます。そのスマートフォンに数字が表示されたら、ここで同じ数字をタップします。それで初めて接続されます。';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      '$tijdまで有効、1台のみ。';
  @override
  String get uitnodigingGeldig =>
      'コードは1回だけ、10分間有効です。';
  @override
  String get uitnodigingMaken =>
      '招待を作成中…';
  @override
  String get uitnodigingGeenVerbinding =>
      '接続サーバーにつながりません。もう一度お試しください。';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naamが接続を求めています。そのスマートフォンに表示されている数字は？';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'スマートフォンが接続を求めています。そのスマートフォンに表示されている数字は？';
  @override
  String get uitnodigingWeigerKnop =>
      '知らないスマートフォンなので拒否';
  @override
  String get uitnodigingGeweigerd =>
      '拒否しました。何も共有されていません。';
  @override
  String get uitnodigingKlaar =>
      '接続しました。家のデータを共有しています。';
  @override
  String get uitnodigingMislukt =>
      '接続できませんでした。何も共有されていません。新しいコードを作成してください。';
  @override
  String get uitnodigingFoutGetal =>
      '数字が違いました。何も共有されていません。新しいコードを作成してください。';
  @override
  String get uitnodigingTeVeel =>
      '2台のスマートフォンがこのコードを使いました。安全のため停止しました。何も共有されていません。';
  @override
  String get uitnodigingVerlopen =>
      'このコードは期限切れです。何も共有されていません。';
  @override
  String get uitnodigingNieuw =>
      '新しいコードを作成';
  @override
  String get uitnodigingGetalTitel =>
      'すでに接続済みのスマートフォンでこの数字をタップしてください';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'すでに接続済みのスマートフォンで数字$getalをタップしてください。';
  @override
  String get uitnodigingWachten =>
      'もう1台のスマートフォンを待っています…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      '$naamを待っています…';
  @override
  String get uitnodigingAfgelopen =>
      'このコードはもう使えません。新しいコードを頼んでください。';
  @override
  String get hOntkoppeld =>
      '解除しました。このスマートフォンはもう何も共有しません。';
  @override
  String get hOntkoppeldLater =>
      '解除しました。接続が戻りしだい、サーバーも更新されます。';
  @override
  String get hTeVaakGeprobeerd =>
      'このネットワークから、この1時間につなげる操作が多すぎました。1時間後にもう一度お試しください。';
  @override
  String hTeVaakOver(int m) =>
      'このネットワークから、この1時間につなげる操作が多すぎました。$m分後にもう一度お試しください。';
  @override
  String get hScanGeenCode =>
      'このQRコードはつなげるためのコードではありません。もう1台のスマートフォンのQRコードにカメラを向けてください。';
  @override
  String get hNogSteedsOnleesbaar =>
      'まだ読み取れません。バックアップを戻すか、アプリを設定し直してください。';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "機器のキーも一緒に移す（暗号化）";
  @override
  String get backupSleutelsUitleg =>
      "新しいスマートフォンで機器をもう一度連携する必要がなくなります。キーは、あなただけが知っているパスフレーズで暗号化されてファイルに入ります。";
  @override
  String get backupSleutelsKies =>
      "パスフレーズを決めてください";
  @override
  String get backupSleutelsWaarschuwing =>
      "10文字以上にしてください。このパスフレーズがないと、キーを戻せません。私たちも手助けできません。安全な場所に書き留めてください。";
  @override
  String get backupSleutelsVeld =>
      "パスフレーズ";
  @override
  String get backupSleutelsNogEens =>
      "パスフレーズをもう一度";
  @override
  String get backupSleutelsTeKort =>
      "10文字以上にしてください。";
  @override
  String get backupSleutelsNietGelijk =>
      "2つのパスフレーズが一致しません。";
  @override
  String get backupSleutelsAan =>
      "オンにする";
  @override
  String get backupSleutelsTerugVraag =>
      "機器のキーを戻しますか？";
  @override
  String get backupSleutelsTerugUitleg =>
      "このファイルには、機器のキーが暗号化されて入っています。戻すにはパスフレーズを入力してください。スキップすると、機器をもう一度連携することになります。";
  @override
  String get backupSleutelsFout =>
      "パスフレーズが正しくありません。もう一度お試しください。";
  @override
  String get backupSleutelsOverslaan =>
      "スキップ";
  @override
  String get backupSleutelsKlaar =>
      "機器のキーを戻しました。";
  @override
  String get backupSleutelsMislukt =>
      "戻せませんでした。機器をもう一度連携してください。";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "次の連携にもう一度ログインしてください：$namen。";
  @override
  String get huisCodeLabel =>
      '接続コード。コピーまたは共有を使ってください。';
  @override
  String get backupSleutelsNietMee =>
      "今回は機器のキーをファイルに入れられませんでした。後でもう一度お試しください。";
  @override
  String get backupMetSleutels =>
      "機器のキーを含む（暗号化）";
  @override
  String get backupZonderSleutels =>
      "機器のキーなし。新しいバックアップを作成してください。";
  @override
  String get backupSleutelsTeEenvoudig =>
      "もっと異なる文字を使ってください。";
  @override
  String get backupSleutelsToon =>
      "パスフレーズを表示";
  @override
  String get backupSleutelsVerberg =>
      "パスフレーズを隠す";
  @override
  String get backupSleutelsOokHier =>
      "このスマートフォンでも一緒に移す";
  @override
  String backupSleutelsDatum(String datum) =>
      "このファイルは$datumのものです。その時のパスフレーズを使ってください。";
  @override
  String get backupSleutelsInloggen =>
      "一部の連携では、もう一度ログインを求められることがあります。";
  @override
  String get backupSleutelsUitMelding =>
      "新しいバックアップには機器のキーが入りません。古いファイルには暗号化されたまま入っています。";
  @override
  String get backupSleutelsVoorstel =>
      "下の欄には、すでに強いパスフレーズが入っています。ランダムに選んだ英単語5つです。書き留めるか、パスワード管理アプリに保存してください。自分で決めたパスフレーズを入力することもできます。";
  @override
  String get backupSleutelsAndere =>
      "別のパスフレーズ";
  @override
  String get backupSleutelsGekopieerd =>
      "パスフレーズをコピーしました。安全な場所に保管してください。";
  @override
  String get backupSleutelsTeZwak =>
      "このパスフレーズは推測されやすすぎます。関係のない単語を足して長くするか、提案されたパスフレーズを使ってください。";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "取り消されたルールの一覧は$datumに期限が切れました。アプリは引き続きこの一覧を使っていますが、新しい一覧を取得できませんでした。";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "もう一度ログイン";
  @override
  String get verhuisSleutelsInBestand =>
      "このファイルには機器のキーが暗号化されて入っています。パスフレーズを用意しておいてください。";
  @override
  String get nieuweTelefoonSleutels =>
      "機器のキーを戻す";
  @override
  String get huisMetingenDelenAan =>
      "測定値を家族と共有する";
  @override
  String get uitnodigingGastMislukt =>
      "このスマートフォンに接続を保存できませんでした。新しいコードを頼んでください。";
  @override
  String get uitnodigingWachtOvername =>
      "もう1台のスマートフォンが受け取るのを待っています…";
  @override
  String get uitnodigingNietOvergenomen =>
      "もう1台のスマートフォンが受け取りませんでした。新しいコードを作成してください。";
  @override
  String get uitnodigingGeenGetal =>
      "新しいスマートフォンに数字が表示されていませんか？その場合は「$uitnodigingWeigerKnop」をタップしてください。";
  @override
  String get uitnodigingBlijvenProberen =>
      "接続できません。試し続けています。";
  @override
  String get huisUitlegPrijs =>
      "家族のスマートフォンをつなげると、ほかの人がすでにスタートした家電がわかります。すべて暗号化されており、私たちには読めません。";
  @override
  String get huisAlleenZonPrijs =>
      "今日と昨日にスタートした家電とその時刻、「$alGedaan」が家族にも表示されます。節約できた分は自分のスマートフォンだけで数えられます。「$vandaagNiet」は家族には表示されません。";
  @override
  String get uitnodigingNieuweApp =>
      "まだSunMomentが入っていませんか？アプリをインストールし、最初の画面で「$alElders」をタップして、コードを貼り付けてください。";
  @override
  String get uitnodigingEerstApp =>
      "相手のスマートフォンにまだSunMomentが入っていませんか？先にアプリをインストールしてください。コードは10分間だけ有効です。";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "合計で約${totaal}kWp（1枚あたり$wp）";
  @override
  String get iOntkoppelenMislukt =>
      "接続を解除できませんでした。もう一度お試しください。";
  @override
  String get iOostEnWest =>
      "東向きと西向き";
  @override
  String iRichtingGeschat(String richting) =>
      "わかるまでは、最も日当たりのよい向き（$richting）で計算します。";
  @override
  String get iKwpWeetIk =>
      "合計出力（kWp）がわかる";
  @override
  String get iKwpVeld =>
      "合計出力";
  @override
  String get iKwpUitleg =>
      "見積書かパワコンのアプリに書かれています。パネルの枚数はアプリが計算します。";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat：どうしても回すなら$tijdがおすすめ";
  @override
  String get lVoorDeZon =>
      "日が出る前に。乾燥機が太陽光を使えるように。";
  @override
  String get bwZonEnPrijs =>
      "太陽光と電気料金の両方から選びました。";
  @override
  String get sJaarBedragFout =>
      "1年あたりの金額を入力してください（小数点はカンマかピリオド）。";
  @override
  String get sGetalGroterDanNul =>
      "0より大きい数を入力してください。";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "日が出ていないとき、家は夜に${avondKw}kW（あなたが入力した値）、深夜に${nachtKw}kW（アプリが決めた値）使います。${warmtepompKw == null ? '' : "ヒートポンプは日没後も数えます：約${warmtepompKw}kW。"}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "入れた電気のうち${percent(pct)}が戻るとあなたが入力しました。アプリはこの値で計算します。";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "蓄電池は最後の測定時（$tijd）$nu、最低$laag、最高$hoog。";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "アプリを開いている間に、このスマートフォンまたは家族のスマートフォンで計測しました。";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      '$aanにスタート · $klaar頃に終了';
  @override
  String akAanKlaar(String aan) =>
      '$aanにスタート · 終了';
  @override
  String get akAllesKlaar =>
      'すべて終了しました。';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMomentはGala Appsの独立したアプリです。ここに挙げたメーカーは、このアプリを作っておらず、テストも承認もしておらず、サポートもしていません。ブランド名は各所有者のもので、どの機器を読み取れるかを示すためだけに記載しています。";
  @override
  String get koppelAlleenEigen =>
      "自分の機器か、管理を任されている機器だけをつないでください。大家さんなど他の人の機器なら、先に聞いてください。パスワードやセキュリティを回避しないでください。";
  @override
  String get koppelGevorderden =>
      "上級者向け";
  @override
  String get koppelGevorderdenUitleg =>
      "これらの機器は、Modbusまたはパスワードのない別のインターフェースで読み取ります。オンにするのはあなたか施工業者です。先に注意をお読みください。";
  @override
  String get koppelOpenWaarschuwing =>
      "このインターフェースをオンにする前にお読みください。パスワードはありません。オンの間は、家のネットワークにあるどの機器でも、来客の機器や感染した機器でも、あなたの機器を読み取ることができ、操作できる場合もあります。ルーターでこの機器へのポートを開けないでください。接続を使わなくなったらインターフェースをオフに戻してください。SunMomentで接続を解除してもオフにはなりません。迷ったら？オフのままにしてください。アプリは接続なしでも使えます。";
  @override
  String get koppelOpenUit =>
      "使わなくなったら、機器のインターフェースをオフに戻してください。";
  @override
  String get koppelNieuwLabel =>
      "機器の接続は新しい機能で、まだあまりテストされていません。お使いの機器で動くかは、テストですぐにわかります。";
  @override
  String get koppelNieuwUitleg =>
      "この接続はメーカーの資料をもとに作りましたが、実機でのテスト報告による確認はまだで、下のテストでお使いの機器で動くかすぐにわかります。";
  @override
  String get koppelGarantieAlgemeen =>
      "アプリは測定値を読み取るだけで、機器に設定を送ることはありません。保証はメーカーの管轄です。迷ったら保証条件をご確認ください。";
  @override
  String get koppelGarantieMaker =>
      "アプリは読み取るだけです。迷ったら保証条件をご確認ください。";
  @override
  String get koppelGarantieBosch =>
      "アプリはゲートウェイにアクセスキーを1回だけ作成し、それ以外の設定は送りません。接続を解除しても、そのキーはゲートウェイから消えません。迷ったら保証条件をご確認ください。";
  @override
  String get koppelGarantieKostal =>
      "KOSTALは、いかなる誤用も保証の終了につながるとしています。";
  @override
  String get koppelGarantieAnker =>
      "Ankerは、不適切な使い方は保証に影響したり機器を傷めたりするおそれがあるとしています。";
  @override
  String get koppelGarantieVictron =>
      "VictronはModbus TCPを現状のまま、無償・無保証で提供しています。";
  @override
  String get koppelGarantieFritz =>
      "AVMはこのインターフェースを保証せず、予告なく変更することがあるとしています。";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrongは、このインターフェースの利用は自己責任で、SunStrongは責任を負わないとしています。";
  @override
  String get koppelGarantieHomevolt =>
      "Tibberは、このような独自の連携について安定性、サポート、互換性を保証しないとしています。";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTUは、このインターフェースの利用は自己責任で、変更されることがあるとしています。";
  @override
  String get vKoppelDruk =>
      "機器は応答していますが、今はデータを出していません。起動中かもしれません。1分後にもう一度お試しください。";
  @override
  String vKoppelCloudDruk(String merk) =>
      "$merkのサーバーがアプリに待つよう求めています。15分後にもう一度お試しください。";
  @override
  String vKoppelCloudStoring(String merk) =>
      "$merkのサーバーが今エラーを返しています。ご自身でできることはありません。あとでもう一度お試しください。";
  @override
  String get vKoppelKaartOnbekend =>
      "機器の応答がアプリの知らない形式です。ここをタップして、もう一度テストしてください。";
  @override
  String get vKoppelEcoflowHoofd =>
      "これはEcoFlowシステムのメインユニットではありません。メインユニットのIPアドレスを入力してください。";
  @override
  String get vKoppelFritzGeenMeter =>
      "FRITZ!Boxは応答していますが、今はFRITZ!Smart Energy 250が見つかりません。電源が入っていて、FRITZ!Boxに登録されていますか？";
  @override
  String get vKoppelGeenVerseMeting =>
      "機器は応答していますが、今は新しい測定値がありません。まだ測定しているか、機器のアプリで確認してください。";
  @override
  String vWaakhondTeller(int n, int van) =>
      "数えた日数：$van日中$n日。";
  @override
  String vWaakhondHoog(int pct) =>
      "パネルの発電量はアプリの予想の約${percent(pct)}です。かなり多めです。パネルの枚数と1枚あたりの出力は合っていますか？";
  @override
  String get vWaakhondGrens =>
      "電力網へ流せる量の上限が入力されています。晴れた日はこの上限でパネルの発電が抑えられることがあります。その場合、発電量が少なめでも正常です。";
  @override
  String get vCsvLeeg =>
      "まだ記録に運転がありません。そのため、共有するものはまだありません。";
  @override
  String maandMetJaar(int month, int year) =>
      '$year年$month月';
  @override
  String get perMaand =>
      '月ごと';
  @override
  String get perMaandTelefoon =>
      'このスマホで記録した運転です。';
  @override
  String perMaandEerder(String sinds) =>
      'これより古い運転は、何月だったかをアプリが覚えていません。「$sinds」には含まれています。';
  @override
  String eersteBeurt(String maand) =>
      '最初の運転：$maand';
  @override
  String get balkonOvernemen =>
      'このセットを持っています';
  @override
  String get balkonOvernemenUitleg =>
      'このセットの太陽光に合わせて、家電の時間を計画します。';
  @override
  String klokVerzetOp(String datum) =>
      '$datumに時計が1時間変わります。その日にもう一度ここを見てください。時間が変わることがあります。';
  @override
  String meldTijdTip(String tijd) =>
      '家電はたいてい$tijd頃にスタートしています。通知をその少し前にできます。';
  @override
  String meldTijdZet(String tijd) =>
      '通知を$tijdにする';
  @override
  String get nachtMeten =>
      '電力メーターで計算する';
  @override
  String get nachtMetenUitleg =>
      '寝るときと起きたときに、小数点以下までメーターを読んでください。その間は洗濯機や食器洗い機を動かさず、車も充電しないでください。数字が2つあるときは足してください。';
  @override
  String get nachtStandAvond =>
      '寝るときの数字';
  @override
  String get nachtStandOchtend =>
      '起きたときの数字';
  @override
  String get nachtUren =>
      '間の時間数';
  @override
  String nachtUitkomst(String watt) =>
      '家はそのとき約$wattを使っています。';
  @override
  String get nachtKanNiet =>
      'この数字は正しくないようです。メーターの数字と時間数をもう一度確認してください。';
  @override
  String aiStapGevolg(String echt, String best) =>
      "そのため、いちばんよい$best頃ではなく、$echt頃に始まります。";
  @override
  String aiStapPrecies(String tijd) =>
      "$tijdにタイマーをセットすると、いちばんよい時刻に始まります。";
  @override
  String aiMorgenAan(String tijd) =>
      '明日$tijdにスタートしてください。';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? '今日は動かせる時間がありません：$namen。' : '明日は動かせる時間がありません：$namen。'}$van〜$totは予定を入れない設定です。';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name：今日$tijdから、蓄電池の電気で" : "$name：明日$tijdから、蓄電池の電気で";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "いま${kw}kW余っていて、これに足ります：$namen。";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "ここの1時間ごとの料金は予測です（$tijd時点）。今はこれより新しい予測がないため、実際の料金は変わることがあります。";
  @override
  String backupLogBestand(String bestand) =>
      "以前の記録が足りませんか？それなら「$bestand」を選んでください。記録が壊れる前のファイルです。";
  @override
  String get logBeschadigd =>
      "記録の一部が壊れていて、読み取れませんでした。そのため、ここには以前の記録が足りないことがあります。これからは、いつもどおり記録を続けます。";
  @override
  String get opbrengstTitelDag =>
      "パネルの発電量を入力";
  @override
  String get opbrengstVraagDag =>
      "この日、パワコンのアプリには何kWhと表示されていますか？";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "この日の予想は$verwachtでした。大きな差があります。数字と日付は合っていますか？合っていれば、もう一度「$knop」をタップしてください。";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "今の予想は${percent(pct)}少なめです。「$vraag」へのあなたの回答によるものです。"
      : "今の予想は${percent(pct)}多めです。「$vraag」へのあなたの回答によるものです。";
  @override
  String get tipLijnLijst =>
      "暖かく晴れた日は、乾燥機を使わずに洗濯物を外に干しましょう。";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "測定した時間帯の太陽光の予想は$kwhでした。";
  @override
  String csvBereik(int dagen) =>
      "このファイルには過去$dagen日分の運転が入ります。";
  @override
  String bespaardBekend(String bedrag) =>
      "料金がわかっている回の節約額：$bedrag。";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      '決まった停電の時間';
  @override
  String get stroomuitvalHint =>
      '予定表どおりに停電しますか？時間を入力してください。';
  @override
  String get stroomuitvalUitleg =>
      'お住まいの地域は予定表どおりに停電しますか？その時間をここに入力してください。アプリはその時間と、前後15分には何も予定を入れません。予定表が変わったら、ここで変更してください。アプリは予定表を自動では取得しません。';
  @override
  String get stroomuitvalDagen =>
      '何曜日ですか？';
  @override
  String get stroomuitvalNacht =>
      '夜中の0時をまたぐ場合は、始まる曜日を選んでください。';
  @override
  String get stroomuitvalGeenDag =>
      '曜日を1つ以上選んでください。';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen：開始前に停電があります。タイマーの設定が消えることがあります。$tijd以降に設定するほうが安心です。';
  @override
  String uitvalZon(String uren) =>
      '予定表では、日差しのある時間帯に停電します（$uren）。そのため、アプリはその時間に何も予定を入れません。';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? '今日は合う時間がありません：$namen。停電の時間（$uren）には予定を入れません。'
          : '明日は合う時間がありません：$namen。停電の時間（$uren）には予定を入れません。';
  @override
  String uitvalUren(String uren) =>
      '予定表による停電：$uren。';
}
