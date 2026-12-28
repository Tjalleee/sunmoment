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

/// Brazilian Portuguese plural by the CLDR rules (plural.dart): [one] 0 and 1, also with a fraction ("0 dia", "1,5 dia"); [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.ptBR, n, one: one, other: other);

/// Português do Brasil (pt-BR). Addresses the user as "você" (often left
/// out: "Programe o timer"), with Brazilian words: celular, tela,
/// configurações, conta de luz, lava-louças, secadora, boiler, timer.
/// Amounts as in Brazil: "R$ 0,85", "2.000 W"; dates "9 de nov.";
/// quotes “…”.
class StringsPtBr extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Só tem sol nas horas em que o app não planeja nada ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Provavelmente não vai ter muito mais sol ${isToday ? 'nos próximos dias' : 'nos dias seguintes'}.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Boiler: deixe ele aquecer nos seus horários mais baratos ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Boiler: deixe ele aquecer nos horários mais baratos ($window).";
  @override
  String get boilerZonderPanelen =>
      "Boiler: deixe ele aquecer nos horários mais baratos.";
  @override
  String get boilerVoetZonderPanelen =>
      "Não regule o boiler abaixo de 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "O início mudou: a notificação ${_das(tijd)} foi cancelada.";
  @override
  String get pHerinneringMislukt =>
      "Não foi possível definir o lembrete. Tente de novo.";
  @override
  String get pHeroAllesGeregeld =>
      "Tudo certo por hoje.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Me lembrar amanhã ${_as(tijd)}";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Você vai receber uma notificação amanhã ${_as(tijd)}.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: cedo demais para o timer. Programe amanhã a partir ${_das(tijd)}.';
  @override
  String get fSpecialAlVoorbij =>
      "Esse horário de término já passou hoje. Escolha um horário mais tarde.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Com $scheme, a energia que você injeta vale mais ou menos o mesmo que a que você usa em casa. O horário importa então principalmente pelo sol, não pelo seu dinheiro. Os horários de sol continuam.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Com $scheme você recebe pela energia que injeta uma tarifa fixa mais alta do que o preço da rede. Usar em casa não economiza dinheiro, até a regra acabar.";
  @override
  String get terugleverenLevertNiets =>
      "Aqui você não recebe nada pela energia que injeta na rede. Cada kWh dos seus painéis que você usa em casa economiza o preço inteiro.";
  @override
  String get terugleverenMinder =>
      "Aqui você recebe pela energia que injeta menos do que custa a da rede. Por isso, usar em casa compensa.";
  @override
  String get terugkoopEigen =>
      "Aqui o valor pago pela energia injetada está no seu próprio contrato com o fornecedor. Informe esse valor nos seus preços ($instellingen → $stroomEnPrijs) e o app mostra quanto vale usar a sua própria energia.";
  @override
  String get regelPiekNetbedrijf =>
      "Uma parte da tarifa de rede depende de quanta energia você usa ao mesmo tempo. A distribuidora decide como isso é medido. Muitos aparelhos grandes ao mesmo tempo costumam deixá-la mais cara.";
  @override
  String get regelPiekBlokken =>
      "Uma parte da tarifa de rede depende da sua potência acordada por bloco de horário. É a média dos seus cinco quartos de hora mais altos por bloco, medidos de outubro a setembro. Acima dela, você paga um extra pelo excesso. Muitos aparelhos grandes ao mesmo tempo a deixam mais cara. Você pode pedir à distribuidora para alterar a sua potência acordada.";
  @override
  String get piekNotitieAlgemeen =>
      "Um depois do outro, não ao mesmo tempo: assim o seu consumo mais alto fica baixo, e com ele uma parte da tarifa de rede.";
  const StringsPtBr();

  /// Plural: only 1 is singular ("0 dias", "1 dia", "2 dias").
  static String _n(int n, String one, String other) =>
      _plural(n, one: '$n $one', other: '$n $other');

  @override
  String get zonnig => 'Dia de sol';
  @override
  String get wisselend => 'Sol e nuvens';
  @override
  String get weinigZon => 'Pouco sol';

  @override
  String get vandaag => 'Hoje';
  @override
  String get morgen => 'Amanhã';
  @override
  String get besteMoment => 'Sol nos seus painéis';

  @override
  String get deelKnop => 'Compartilhar com a família';
  @override
  String get deelOnderwerp => 'Plano solar do SunMoment';
  @override
  String get deelVoet =>
      'Estimativa com base na previsão do tempo, via SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${sunny ? 'Sol' : 'Sol e nuvens'} ${isToday ? 'hoje' : 'amanhã'}, '
      'melhor horário: $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: ligar agora, termina por volta ${_das(klaar)}.'
      : '$naam: começa ${_as(start)}, termina por volta ${_das(klaar)}.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'Hoje' : 'Amanhã'} não tem um bom horário para os aparelhos grandes.';
  @override
  String get geenVerwachting =>
      'Ainda não tem previsão para este dia. Volte mais tarde.';
  @override
  String get bewaarDeWas =>
      'Se não der para esperar: será energia da rede, na maior parte. Se puder, escolha o programa eco: ele gasta menos energia.';

  @override
  String weekdagKort(int weekday) =>
      const ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'segunda-feira',
        'terça-feira',
        'quarta-feira',
        'quinta-feira',
        'sexta-feira',
        'sábado',
        'domingo',
      ][weekday - 1];
  @override
  String get komendeDagen => 'Próximos dias';
  @override
  String get besteLabel => 'melhor';
  @override
  String get weekOnzeker => 'Quanto mais longe, menos certo.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Deixe a roupa para ${isTomorrow ? 'amanhã' : weekdagLang(weekday)}: '
      'nesse dia tem mais sol, por volta ${_das(venster)} '
      '(${onzeker ? 'ainda incerto' : 'estimativa'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Provavelmente não vai ter muito mais sol '
      '${isToday ? 'nos próximos dias' : 'nos dias seguintes'}. Se a roupa '
      'não puder esperar, ${isToday ? 'hoje' : 'amanhã'} por volta das '
      '$venster é a melhor chance (em parte com o seu sol).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Deixe a roupa para ${weekdagLang(weekday)}${onzeker ? ' (ainda incerto)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Melhor chance: $venster';
  @override
  String get kanaalWeek => 'Melhor dia para lavar (inverno)';
  @override
  String get kanaalWeekUitleg =>
      'Domingo à noite: o melhor dia da semana para lavar roupa, na metade mais escura do ano';
  @override
  String weekTitel(int weekday) =>
      'Melhor dia para lavar: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Mais sol por volta ${_das(venster)}. Ainda incerto: veja o app nessa manhã.';
  @override
  String get weerdata =>
      'Dados meteorológicos: Deutscher Wetterdienst (DWD), modelo mundial ICON, licença CC BY 4.0, convertidos pelo SunMoment em arquivos meteorológicos próprios (Bunny.net). No Android, às vezes como reserva via Bright Sky. Para alguns locais também DMI (HARMONIE DINI) e ECMWF (IFS open data), licença CC BY 4.0, e nos Estados Unidos NOAA (HRRR). Convertidos em energia solar pelo SunMoment. Ano solar típico por local: PVGIS, © União Europeia.';
  @override
  String get opnieuw => 'Tentar de novo';
  @override
  String get brandveilig =>
      'Por segurança, é melhor não deixar aparelhos funcionando enquanto você dorme ou está fora de casa. Use o timer só se for seguro para o seu aparelho. Tenha um detector de fumaça funcionando.';
  @override
  String get teZonnig => 'Previsão ensolarada demais';
  @override
  String get klopte => 'Mais ou menos certa';
  @override
  String get teSomber => 'Previsão sombria demais';
  @override
  String get bedanktKalibratie => 'Obrigado. A previsão vai se ajustar.';
  @override
  String get batterijNotitie =>
      'Com uma bateria residencial, o horário importa menos: a bateria já guarda o excedente.';
  @override
  String get stekkerbatterijNotitie =>
      'Com uma bateria plug-in, o horário continua valendo a pena: ao aquecer a água, a máquina de lavar roupa e a lava-louças gastam muito mais do que a bateria fornece.';
  @override
  String get capaciteitNotitie =>
      'Um de cada vez, não ao mesmo tempo: assim o pico da tarifa de capacidade (Flandres) fica baixo.';
  @override
  String get piekNotitie =>
      'Um depois do outro, não ao mesmo tempo: assim o seu pico mais alto do mês fica baixo.';
  @override
  String verouderdeData(String tijd) =>
      'Sem conexão — esta é a previsão de $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Ainda não tem previsão nova — esta é a previsão de $tijd.';
  @override
  String get taalEnWeergave => 'Idioma e aparência';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Uma direção pode ter no máximo $max painéis. Tire primeiro painéis das partes do telhado.';
  @override
  String get taalMeertalig => 'Idioma / Language';
  @override
  String get waarPanelen => 'Onde estão seus painéis?';
  @override
  String get panelenOpDak => 'No telhado';
  @override
  String get panelenDakStekker => 'Telhado + painéis plug-in';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof no telhado + $plug plug-in, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Telhado';
  @override
  String get stekkerDeel => 'Painéis plug-in';
  @override
  String deel(int n) => 'Parte $n';
  @override
  String get geenAutoBoiler => 'Sem carro nem boiler';
  @override
  String get omvormerVraag => 'Potência do seu inversor';
  @override
  String get omvormerUitleg => 'Quantos watts seu kit pode fornecer? '
      'Esse valor está no inversor ou no manual.';
  @override
  String get grpApp => 'App';
  @override
  String panelenAantal(int n) => _plural(n, one: '$n painel', other: '$n painéis');
  @override
  String get timerBereikHint =>
      'Veja até que número ele vai, por exemplo 24\u00A0h.';
  @override
  String get checkGeplandUit =>
      'Nenhuma notificação da manhã agendada: ela está desligada. Ative em '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Nenhuma notificação da manhã agendada: o celular está em um fuso '
      'horário diferente do dos seus painéis.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Última atualização automática: $tijd. Faz tempo demais: o Android '
      'está segurando o app.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: timer programado';
  @override
  String get alleenStekker => 'Só painéis plug-in';
  @override
  String get stekkerStand => 'Como eles estão instalados?';
  @override
  String get dakRechtop => 'Na vertical (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Mais tarde: $naam ${_as(tijd)}';
  @override
  String get heroAllesAan => 'Tudo ligado. O resto acontece sozinho.';
  @override
  String get statusStraks => 'Mais tarde';
  @override
  String get statusVoorbij => 'Passou';
  @override
  String boilerKlok(String from, String to) =>
      'Boiler: programe o timer para $from⁠–⁠$to. Esse horário vale para as próximas semanas.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Boiler: programe agora o timer para $from⁠–⁠$to.'
      '${clockChanged ? ' O horário mudou uma hora.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Feito';
  @override
  String get boilerKlokSeizoen =>
      'Boiler: pouco sol nestas semanas. Deixe ele aquecer durante a noite.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Sol suficiente hoje.' : 'Sol suficiente amanhã.';
  @override
  String boilerKlokDeels({required bool today}) =>
      'Algum sol para o boiler ${today ? 'hoje' : 'amanhã'}: o resto vem da rede.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      'Sobra pouco sol para o boiler ${today ? 'hoje' : 'amanhã'}: ele usa energia da rede.';
  @override
  String stapVan(int n, int total) => 'Passo $n de $total';
  @override
  String besparingKop(String amount) => 'Cerca de $amount por ano';
  @override
  String get besparingModelKort =>
      'A partir de 2027, se a máquina de lavar roupa, a lava-louças e a '
      'secadora funcionarem com a sua energia solar (família média).';
  @override
  String get besparingModelExtra =>
      'Com um boiler elétrico ou um carro elétrico, pode chegar a '
      '${money(Currency.eur, '40⁠–⁠370')} por ano.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'A máquina de lavar roupa, a lava-louças e a secadora podem, juntas, '
      'passar cerca de $kwh kWh por ano para as horas de sol. Um kWh '
      'que você consome vale cerca de $gap mais do que um que você injeta na '
      'rede.';
  @override
  String get besparingAlgemeenExtra =>
      'Com um boiler elétrico ou um carro elétrico, pode ser muito mais.';
  @override
  String get wattPerPaneelKort =>
      'Watts por painel (no seu orçamento, ex.: 430)';
  @override
  String get codeGekopieerd => 'Código copiado.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "O widget faz parte da versão completa.";
  @override
  String get beurtenVolledig =>
      "A contagem dos seus ciclos faz parte da versão completa.";
  @override
  String get autoBoilerVolledig =>
      "Carro e boiler fazem parte da versão completa.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Fim do período de teste: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Depois disso, as notificações param.";
  @override
  String get meldingenVolledig =>
      'As notificações fazem parte da versão completa.';
  @override
  String panelenNaar(bool north) => north
      ? 'Os painéis agora estão virados para o norte, como é comum neste local.'
      : 'Os painéis agora estão virados para o sul, como é comum neste local.';
  @override
  String avondmeldingAan(String hhmm) =>
      'A notificação da noite agora está ligada ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'ontem ${_as(tijd)}';

  @override
  String get wasmachine => 'Máquina de lavar';
  @override
  String get vaatwasser => 'Lava-louças';
  @override
  String get wasdroger => 'Secadora';

  @override
  String eindtijd(String tijd) => 'Programe para terminar ${_as(tijd)}';
  @override
  String startOm(String tijd) => 'Ligue ${_as(tijd)}';
  @override
  String get momentVoorbij =>
      'Tarde demais para um ciclo completo com sol.';
  @override
  String get zetNuAan => 'Ligue agora';
  @override
  String get geenApparaten =>
      'Escolha em $instellingen → $grpApparaten quais aparelhos você quer planejar.';
  @override
  String get drogerNaThuiskomst =>
      'Só planejamos a secadora quando tem alguém em casa, e pelas suas configurações não tem ninguém em casa na parte mais ensolarada do dia.';
  @override
  String get alleenAlsThuis =>
      'Só planejamos estes aparelhos quando tem alguém em casa, e pelas suas configurações não tem ninguém em casa na parte mais ensolarada do dia.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Ainda é cedo demais para o seu timer. Programe amanhã, a partir ${_das(tijd)}.'
      : 'Ainda é cedo demais para o seu timer. Programe a partir ${_das(tijd)}.';
  @override
  String get timerMorgenochtend =>
      'Ainda é cedo demais para o seu timer. Programe amanhã de manhã.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return _plural(h, one: '$h\u00A0hora', other: '$h\u00A0horas');
    // Update 1 (u1money, dim 28): CLDR "one" covers 0,5 and 1,5.
    // Review 24: a half hour in words, as NL, EL and AR do.
    if (h == 0) return 'meia hora';
    return _plural(h + 0.5, one: '$h,5\u00A0hora', other: '$h,5\u00A0horas');
  }

  @override
  String urenKort(int h) => '$h\u00A0h';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'O melhor momento para os seus aparelhos';
  @override
  String get welkomUitleg =>
      "De manhã, o app diz para quantas horas programar o timer. Se você tem painéis solares, em um dia de sol seu aparelho funciona com seu próprio sol: a energia dos seus próprios painéis. Se você tem horas baratas, o app mostra quais são.";
  @override
  String get welkomAutoBoiler => "Também funciona para o seu carro elétrico e o boiler.";
  @override
  String get besparingModel =>
      'A partir de 2027, uma família média com painéis solares economiza cerca '
      'de ${money(Currency.eur, '10⁠–⁠70')} por ano (estimativa) ao usar a máquina de lavar '
      'roupa, a lava-louças e a secadora com a sua energia solar. Com um '
      'boiler elétrico ou um carro elétrico, pode chegar a '
      '${money(Currency.eur, '40⁠–⁠370')} por ano.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'A máquina de lavar roupa, a lava-louças e a secadora podem, juntas, '
      'passar cerca de 50⁠–⁠220 kWh por ano para as horas de sol. '
      'Um kWh que você consome vale cerca de $gap mais do que um que você '
      'injeta na rede. Isso dá cerca de $perYear por ano. Com um boiler '
      'elétrico ou um carro elétrico, pode ser muito mais.';

  /// Brazil writes the symbol first: "R$ 0,85", "€ 10".
  @override
  String money(Currency cur, String amount) => switch (cur) {
        Currency.eur => '€ $amount',
        Currency.chf => 'CHF $amount',
        Currency.gbp => '£ $amount',
        Currency.dkk => 'DKK $amount',
      };
  @override
  String moneyIso(String iso, String amount) {
    // Through super, so large amounts keep their groups of three.
    final s = super.moneyIso(iso, amount);
    if (iso != 'BRL') return s;
    // Brazil groups thousands with a dot: "R\$ 14.448".
    final amountBr = s.substring(4).replaceAllMapped(
        RegExp(r'(\d)\u00A0(?=\d{3})'), (m) => '${m[1]}.');
    return 'R\$\u00A0$amountBr';
  }
  @override
  String get besparingZonderBedrag =>
      'A máquina de lavar roupa, a lava-louças e a secadora podem, juntas, '
      'passar cerca de 50⁠–⁠220 kWh por ano para as horas de sol. '
      'Quanto isso economiza depende da diferença entre o preço da sua '
      'energia e o que você recebe pela energia que injeta.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Com $scheme, a energia que você injeta é descontada da que você usa da '
      'rede. Usar o sol então economiza pouco na conta de luz, até a regra '
      'acabar.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Você ainda tem a regra antiga ($scheme)?';
  @override
  String get oudeRegelingUitleg => "Ela está fechada para sistemas novos. Ative se o seu sistema ainda faz parte dela: aí o app considera isso no cálculo.";
  @override
  String get oudeRegelingAlleenGeld =>
      'Ligado: o app não dá mais dicas de dinheiro, porque com esse regime o horário muda pouco a sua conta. As horas de sol continuam.';
  @override
  String get land => 'País';
  @override
  String get plaats => 'Cidade';
  @override
  String countryName(Country c) => switch (c) {
        Country.nl => 'Países Baixos',
        Country.be => 'Bélgica',
        Country.de => 'Alemanha',
        Country.at => 'Áustria',
        Country.ch => 'Suíça',
        Country.li => 'Liechtenstein',
        Country.lu => 'Luxemburgo',
        Country.gb => 'Reino Unido',
        Country.fr => 'França',
        Country.dk => 'Dinamarca',
        Country.world => 'Outro país',
      };

  @override
  String get stap1Titel => 'Onde estão seus painéis?';
  @override
  String get stap1Uitleg => "Para a previsão do tempo e os preços da energia da sua região. Sem endereço, sem GPS: basta uma cidade próxima.";
  @override
  String get weerdataKort =>
      'Tempo: DWD (CC BY 4.0), convertido em energia solar pelo SunMoment.';
  @override
  String get opbrengstLink =>
      'A estimativa está certa? Informe a geração de ontem';
  @override
  String get ritmeVraag => 'Com que frequência você quer uma notificação?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'Cerca de 2× por semana',
        NudgeRhythm.some => 'Cerca de 3× por semana',
        NudgeRhythm.every => 'Todos os dias de sol',
      };
  @override
  String get ritmeUitleg =>
      'O app escolhe o mais ensolarado dos próximos dias. Uma só notificação vale para todos os seus aparelhos.';
  @override
  String get meldingSub => 'Nos dias com mais sol.';
  @override
  String startRond(String tijd) => 'Começa por volta ${_das(tijd)}';
  @override
  String get thuiskomVraag => 'Que horas costuma chegar alguém em casa?';
  @override
  String get thuiskomWisselt => 'Varia';
  @override
  String get thuiskomAnderUur => 'Outro horário…';
  @override
  String get thuiskomUitleg =>
      'Assim a roupa já está lavada quando você chega, ainda com sol. A secadora só funciona quando tem alguém em casa.';
  @override
  String proefNog(int days) => _plural(days, one: 'Período de teste: falta $days dia', other: 'Período de teste: faltam $days dias');
  @override
  String proefEindigtOm(String tijd) =>
      "Período de teste: termina hoje ${_as(tijd)}";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Período de teste: termina amanhã ${_as(tijd)}";
  @override
  String get proefVoorbijTitel => 'Seu período de teste grátis terminou';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Comprar' : 'Comprar por $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Já comprou? Restaure a sua compra.";
  @override
  String get gekocht => 'Comprado. Obrigado pelo seu apoio.';
  @override
  String get koopMislukt =>
      'A compra não foi concluída. Tente de novo mais tarde.';
  @override
  String get koopWacht =>
      'Seu pagamento ainda está sendo processado. Isso pode levar um tempinho.';
  @override
  String get winkelWeg =>
      'No momento não dá para acessar a Play Store. Abra a Play Store, confira se sua conta está conectada e tente de novo.';
  @override
  String get geenAankoop =>
      "Nenhuma compra encontrada nesta conta Google. Comprou com outra conta? Escolha essa conta na Play Store e toque de novo.";
  @override
  String get huisTitel => 'Família';
  @override
  String get huisUitleg =>
      'Conecte os celulares da sua casa. O cartão da semana passa a contar os ciclos com sol de todos, e você vê o que outra pessoa já ligou. Tudo é criptografado; nós não conseguimos ler.';
  @override
  String get huisStart => 'Mostrar meu código';
  @override
  String get huisCodeUitleg =>
      'Envie este código para o outro celular e digite lá em Configurações, depois App, depois Família, depois Tenho um código. Não compartilhe com mais ninguém: quem tiver o código vê o seu local e as suas configurações e pode alterar o que vocês compartilham.';
  @override
  String get huisCodeDelen => 'Compartilhar código';
  @override
  String get huisHebCode => 'Tenho um código';
  @override
  String get huisCodeVeld => 'Código da sua família';
  @override
  String get huisCodeFout =>
      'Este código não está certo. Toque em “$huisScan” e aponte a câmera para o QR code do outro celular, ou copie o código inteiro e toque em “$huisPlakken”.';
  @override
  String get huisCodeEigen =>
      'Este é o código deste celular. Digite o código do outro celular.';
  @override
  String get huisKoppelenMislukt =>
      'Não foi possível conectar. Verifique a conexão com a internet e tente de novo.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Não há código de conexão na área de transferência. Copie o código inteiro e cole de novo.';
  @override
  String get huisBezigBijwerken =>
      'Atualizando…';
  @override
  String get huisPlakken => 'Colar';
  @override
  String get huisKoppelen => 'Conectar';
  @override
  String get huisWelGekoppeld => 'Conectado.';
  @override
  String get huisOntkoppelen => 'Desconectar';
  @override
  String get huisOntkoppelenVraag =>
      'Desconectar? Os outros celulares deixam de ver os seus ciclos. O que já chegou fica.';
  @override
  String get huisNietGekoppeld => 'Não conectado';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: código de conexão';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Ainda não conectado. Compartilhe o código com o outro celular.'
      : 'Conectado a ${_n(others, 'outro celular', 'outros celulares')}';
  @override
  String huisLaatst(String when) => 'Última atualização: $when';
  @override
  String huisBericht(String code) =>
      'Conecte o seu SunMoment ao meu: Configurações, depois App, depois Família, depois Tenho um código. Não compartilhe este código com mais ninguém.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      'Juntos: $runs× com energia solar esta semana';
  @override
  String get widgetProefVoorbij => 'Teste terminado · abra o SunMoment';
  @override
  String get volledigTitel => 'SunMoment versão completa';
  @override
  String get eenmalig => 'Pague uma vez, sem assinatura.';
  @override
  String get geenPlaatsGevonden =>
      'Nenhuma cidade encontrada. Tente uma cidade maior perto de você.';
  @override
  String get schattingBewolking =>
      'Nossa fonte de dados do tempo não mede a luz do sol aqui. Estimamos o sol pela nebulosidade, por isso é menos preciso.';
  @override
  String get aantalPanelen => 'Número de painéis';
  @override
  String veld(String label, String value) => '$label: $value';
  @override
  String get richting => 'Para onde estão virados os painéis?';
  @override
  List<String> get compass => const [
        'N',
        'NE',
        'L',
        'SE',
        'S',
        'SO',
        'O',
        'NO',
      ];
  @override
  List<String> get compassLong => const [
        'Norte',
        'Nordeste',
        'Leste',
        'Sudeste',
        'Sul',
        'Sudoeste',
        'Oeste',
        'Noroeste',
      ];
  @override
  String get tweedeKant => 'Para onde está virado o segundo lado?';
  @override
  String get meerDakvlakken => 'Painéis virados para mais de um lado';
  @override
  String get meerDakvlakkenUitleg =>
      'Por exemplo leste e oeste, ou um telhado plano e um inclinado.';
  @override
  String dakvlak(int n) => 'Parte do telhado $n';
  @override
  String get dakvlakToevoegen => 'Adicionar parte';
  @override
  String get dakvlakWeghalen => 'Remover parte';
  @override
  String get weergave => 'Aparência';
  @override
  String get themaSysteem => 'Igual ao celular';
  @override
  String get themaLicht => 'Claro';
  @override
  String get themaDonker => 'Escuro';
  @override
  String get verdelingVraag => 'Quantos painéis tem em cada lado?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: ${_n(n1, 'painel', 'painéis')} · '
      '$kant2: ${_n(n2, 'painel', 'painéis')}';
  @override
  String get soortDak => 'Tipo de telhado';
  @override
  String get dakSchuin => 'Inclinado (${approx('35°')})';
  @override
  String get dakPlat => 'Plano (${approx('12°')})';
  @override
  String get dakSteil => 'Muito inclinado (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Se você preencher este campo, o app calcula com mais precisão para os seus painéis. Quantos kWh eles geraram no ano passado? Está no app do seu inversor.';
  @override
  String get jaarOpbrengstKort => 'Geração do ano passado (opcional)';
  @override
  String get jaarOpbrengstFout =>
      'Digite o número inteiro, por exemplo 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'É um número incomum para esses painéis. Confira o número de zeros.';
  @override
  String get batterijVraag => 'Você tem uma bateria para a sua energia solar?';
  @override
  String get batterijNee => 'Não';
  @override
  String get batterijThuis => 'Bateria residencial';
  @override
  String get batterijStekker => 'Bateria plug-in';
  @override
  String get batterijStekkerUitleg => 'Tem as duas? Então escolha as duas.';
  @override
  String get stap3Titel => 'Quais aparelhos devem funcionar com energia solar?';
  @override
  String get timerVraag =>
      'Que tipo de timer tem a sua máquina de lavar?';
  @override
  String get timerVraagVaatwasser =>
      'Que tipo de timer tem a sua lava-louças?';
  @override
  String get zelfdeTimerVaatwasser =>
      'A lava-louças tem o mesmo timer que a máquina de lavar roupa';
  @override
  String get timerVraagDroger =>
      'Que tipo de timer tem a sua secadora?';
  @override
  String get zelfdeTimerDroger =>
      'A secadora tem o mesmo timer que a máquina de lavar';
  @override
  String get eigenApparaatToevoegen => 'Adicionar um aparelho seu';
  @override
  String get eigenApparaatAanpassen => 'Seu aparelho';
  @override
  String get eigenVoorbeelden => 'Escolha rápida:';
  @override
  String get eigenNaam => 'Nome';
  @override
  String get eigenNaamHint => 'Ex.: máquina de pão';
  @override
  String get eigenVermogen =>
      'Quantos watts? Veja a etiqueta do aparelho.';
  @override
  String get eigenDuur => 'Quanto tempo ele funciona?';
  @override
  String get eigenPiekDuur => 'Quanto tempo dura a parte que mais gasta?';
  @override
  String get eigenPiekVraag => 'Quando ele gasta mais energia?';
  @override
  String get eigenPiekGelijk => 'Mais ou menos o mesmo o tempo todo';
  @override
  String get eigenPiekBegin => 'Mais no começo (aquecendo)';
  @override
  String get eigenTimerVraag => 'Que tipo de timer ele tem?';
  @override
  String get eigenWegVraag => 'Pode funcionar sem ninguém em casa?';
  @override
  String get eigenNietVoor =>
      'Não serve para aquecedores, cooktops, fritadeiras ou ferros de passar: esses não devem ficar ligados sem ninguém por perto.';
  @override
  String get weghalen => 'Remover';
  @override
  String get wijzigingenBewaren => 'Salvar as alterações?';
  @override
  String get weggooien => 'Descartar';
  @override
  String get voorbeeldEbike => 'Bateria da e-bike';
  @override
  String get voorbeeldOntvochtiger => 'Desumidificador';
  @override
  String watt(int w) =>
      '${w >= 1000 ? '${w ~/ 1000}.${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0hora', other: '$h\u00A0horas');
    final ms = _plural(m, one: '$m\u00A0minuto', other: '$m\u00A0minutos');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs e $ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m\u00A0min';
    return m == 0 ? '$h\u00A0h' : '$h\u00A0h $m\u00A0min';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'Termina em … h';
  @override
  String get timerStartOver => 'Começa em … h';
  @override
  String get timerEindtijd => clockTexts('Hora de término (ex.: termina às 14:00)');
  @override
  String get timerGeen => 'Sem timer';
  @override
  String get timerBereik => 'Até quantas horas vai o seu timer?';
  @override
  String get thuisVraag =>
      'Costuma ter alguém em casa durante o dia para ligar os aparelhos?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Sim: o app escolhe para cada aparelho o horário com mais sol. Você '
          'pode ligar na mão ou usar o timer. A secadora também pode '
          'funcionar durante o dia.'
      : 'Não: a máquina de lavar roupa e a lava-louças recebem um ajuste de '
          'timer, para funcionarem no sol enquanto você está fora. A secadora '
          'espera até você estar em casa: é mais seguro ter alguém por perto '
          'enquanto ela funciona. Com a notificação da noite, você sabe na '
          'véspera como programar o timer.';
  @override
  String get infoStekkerTitel => 'O que é solar plug-in?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Solar plug-in (de varanda) são alguns painéis que você liga '
      'direto na tomada. ${general ? 'Quantos watts são permitidos varia de país para país.' : 'Juntos podem fornecer no máximo $watts watts.'}\n\n'
      'Em “$omvormerVraag”, escolha quantos watts o seu kit pode fornecer. '
      'Também tem painéis no telhado? Então isso só vale para os painéis '
      'plug-in, não para o telhado.';
  @override
  String get infoBatterijTitel => 'Bateria residencial ou bateria plug-in?';
  @override
  String get infoBatterij =>
      'Bateria residencial: uma bateria grande (muitas vezes de 5 a 15 kWh) '
      'instalada por um profissional. Guarda boa parte da sua energia solar '
      'do dia.\n\n'
      'Bateria plug-in: uma bateria menor (muitas vezes de 1 a 3 kWh) '
      'que você liga direto na tomada. Normalmente fornece no máximo '
      '800 watts. Quantos watts são permitidos varia de país para país.\n\n'
      'Você pode ter as duas. Então escolha as duas.\n\n'
      'O que muda no app? Com uma bateria residencial, o horário importa '
      'menos: a bateria já guarda o excedente. Só com uma bateria plug-in, o '
      'horário continua valendo a pena: ao aquecer a água, uma máquina de '
      'lavar gasta cerca de 2000 watts, muito mais do que a bateria fornece.\n\n'
      'Falta de energia? Uma bateria só mantém a casa funcionando se foi instalada com uma conexão de backup. Pergunte ao seu instalador.';
  @override
  String get infoThuisTitel => 'Por que esta pergunta?';
  @override
  String get infoThuis =>
      'Sua resposta muda o plano assim:\n\n'
      '• Sim: o app escolhe para cada aparelho o horário com mais sol. Você '
      'pode ligar na mão ou usar o timer.\n\n'
      '• Não: a máquina de lavar roupa e a lava-louças recebem um ajuste de '
      'timer, para funcionarem no sol enquanto você está fora. O app só '
      'planeja a secadora para quando você está em casa: é mais seguro ter '
      'alguém por perto. Com a notificação da noite, você sabe na véspera '
      'como programar o timer.\n\n'
      '• Durante o dia, a geladeira, o roteador e outros aparelhos também usam a energia solar. '
      'Assim sobra menos para a máquina de lavar roupa. '
      'Com alguém em casa, esse consumo é maior: o app conta com cerca de 400\u00A0watts; se não, 250\u00A0watts. '
      'Por isso o app planeja então com um pouco mais de cuidado.';
  @override
  String get auto2Vraag => "Você também carrega um segundo carro elétrico em casa?";
  @override
  String get auto2ThuisVraag => "Quando o segundo carro fica em casa durante o dia?";
  @override
  String get auto2Uitleg =>
      "O segundo carro recebe o sol que sobra enquanto o primeiro carrega. As horas baratas e a notificação ficam com o primeiro carro.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Segundo carro: programe a corrente de carga para $amps\u00A0A, ${_das(from)} ${_as(to)}. Cerca de $kwh\u00A0kWh do seu telhado.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Segundo carro: ele está em casa mesmo assim? Então ${_das(from)} ${_as(to)}, a $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Segundo carro: hoje sobra pouco sol depois do primeiro carro."
      : "Segundo carro: amanhã vai sobrar pouco sol depois do primeiro carro.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Carro: programe o carregador ou o app do carro para $amps\u00A0A (corrente de carga), ${_das(from)} ${_as(to)}. Cerca de $kwh\u00A0kWh do seu telhado.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler
          ? 'Carro e boiler'
          : (car ? 'Carro elétrico' : 'Boiler');
  @override
  String get autoNiet =>
      'Carro: hoje já não tem sol suficiente. Carregue quando for melhor para você.';
  @override
  String get autoVoorbij =>
      'Carro: o sol de hoje acabou. Carregue quando for melhor para você.';
  @override
  String get boilerVoet =>
      "Pouca água quente no inverno? Acrescente um segundo bloco à noite. Não regule o boiler abaixo de 60 °C.";
  @override
  String get autoVraag => 'Você carrega um carro elétrico em casa?';
  @override
  String get autoGeen => 'Não';
  @override
  String get auto1Fase => 'Sim, monofásico (1\u00A0fase)';
  @override
  String get auto3Fasen => 'Sim, trifásico (3\u00A0fases)';
  @override
  String get ampVraag =>
      "Com quantos amperes por fase seu carro carrega? Escolha o menor valor entre o carro e o carregador.";
  @override
  String get boilerVraag =>
      'Você tem um boiler com timer ou uma bomba de calor com reservatório de água quente?';
  @override
  String get boilerGeen =>
      "Não, ou não sei";
  @override
  String get boilerElektrisch => 'Boiler elétrico';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Aquecedor solar com resistência elétrica';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Bomba de calor (água quente) com programa de horário próprio";
  @override
  String get ja => 'Sim';
  @override
  String get nee => 'Não';
  @override
  String get meldingKnop => 'Me avise nos dias de sol';
  @override
  String get zonderMelding => 'Mostrar meu plano';
  @override
  String get verder => 'Próximo';
  @override
  String get terug => 'Voltar';
  @override
  String get klaar => 'Concluído';

  @override
  String get instellingen => 'Configurações';
  @override
  String get meldingen => 'Notificações';
  @override
  String get ochtendmelding => 'Notificação da manhã';
  @override
  String get tijdOchtendmelding => 'Horário da notificação da manhã';
  @override
  String get tijdAvondmelding => 'Horário da notificação da noite';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Escolha um horário a partir das 16:00. Ela some à meia-noite; depois o plano fica no app.');
  @override
  String get avondmelding => 'Notificação da noite: plano para amanhã';
  @override
  String get privacyBronnen => 'Privacidade e fontes';
  @override
  String get privacyTekst =>
      'Você não precisa de conta, e o app não nos envia nada que a gente possa ler. Só recebemos uma mensagem de feedback se você mandar.\n\nPara o tempo, o próprio celular pede uma previsão (dados de serviços meteorológicos como o alemão DWD). A previsão é para o seu próprio local, e o app combina essa previsão com os seus painéis, o seu telhado e os seus aparelhos. Em todos os países, o app pede primeiro aos nossos próprios arquivos de tempo na Bunny.net (uma empresa europeia). Para manter a sua localização privada, lá o celular baixa o tempo de uma região grande. Dela, o próprio celular escolhe a previsão para o seu local, um quadrado de cerca de 10 km. Assim ninguém sabe onde você mora, e a previsão continua local. Se os nossos arquivos de tempo falharem, um celular Android pede à Bright Sky. O app envia então a sua localização, arredondada para uma área de cerca de 10 km. Como em qualquer pedido pela internet, o serviço de tempo consultado vê o seu endereço IP.\n\nNo iPhone ou no iPad, o app pede o tempo só aos nossos próprios arquivos de tempo na Bunny.net, em todos os países.\n\nSe você não conectar a sua família, todas as suas configurações ficam no seu celular. Se você conectar a sua família, os seus próprios ciclos passam criptografados pelo nosso pequeno script na Bunny.net; nós não conseguimos ler. Se você conectar a sua família, as configurações da sua casa também vão criptografadas (como sua cidade, telhado, aparelhos e contrato), para que alguém da família possa adotá-las com um botão. Nós não conseguimos lê-las. Também é enviado qual aparelho você marcou hoje como Já feito. Isso nunca conta como economia.\n\nCom uma tarifa dinâmica, o celular também baixa da Bunny.net o arquivo de preços da sua zona de preço. Na Austrália (exceto Austrália Ocidental e Território do Norte), é o arquivo da sua região do NEM. Na Dinamarca, se você escolher sua distribuidora, ele baixa também o arquivo de tarifas dela. Sua cidade não é enviada. Em cada pedido, também no Android, o serviço vê o seu endereço IP, como em qualquer site.';
  @override
  String get privacyTekstKoppelen =>
      "Se você conectar um medidor, um inversor ou uma bateria, o celular só os lê enquanto o app está aberto: normalmente direto no seu próprio Wi-Fi, em algumas marcas pelo serviço do fabricante, com uma chave que você cria lá. Essa chave só vai para esse fabricante, não para nós. Se você também conectar a sua família, o endereço do aparelho (sem chave) e as medições dele vão criptografados.";
  @override
  String get privacyVerklaring => 'Política de privacidade completa';
  @override
  String get ossLicenties => 'Licenças de código aberto';
  @override
  String get weerdataLicentie => 'Licença dos dados meteorológicos (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'As notificações do SunMoment estão desligadas. Ative nas configurações do app.';

  @override
  String klaarRond(String tijd) =>
      'termina por volta ${_das(tijd)}, quando você chega em casa';

  @override
  String get gedaan => 'Ligado';
  @override
  String get widgetMeerApparaten => 'Mais aparelhos';
  @override
  String mijlpaal(int n) =>
      'Marco: seu $nº ciclo com a sua própria energia solar.';
  @override
  String zonweek(int n) => n == 0
      ? 'Ainda nenhum ciclo com energia solar esta semana'
      : '$n× com energia solar esta semana';
  @override
  String get huisVol =>
      'Esta família está cheia: cabem 8 celulares. Celulares antigos que não foram desconectados ainda contam por 90 dias. Não quer esperar? Toque em “$huisNieuweCode” e envie o código novo para os outros.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Não pode pagar agora? Use o SunMoment de graça.";
  @override
  String get gratisVragenTitel =>
      "Usar o SunMoment de graça";
  @override
  String get gratisVragenUitleg =>
      "Todo mundo merece usar bem o próprio sol ou as horas mais baratas, mesmo quando o dinheiro está curto por um tempo. Cada kWh da sua própria energia solar que você usa é um kWh que você não tira da rede. Por isso você também pode usar o SunMoment de graça. Você recebe tudo neste celular, sem perguntas.";
  @override
  String get gratisVragenUitleg2 =>
      "As coisas melhoraram depois? Você sempre pode comprar ou dar uma gorjeta ($instellingen → $volledigTitel). Assim você também ajuda outras pessoas que não podem pagar.";
  @override
  String get gratisVragenJa =>
      "Usar de graça";
  @override
  String get gratisGekozen =>
      "Você está usando o SunMoment de graça. Que bom ter você junto.";
  @override
  String get gratisGekozenKort =>
      "Você está usando o SunMoment de graça.";
  @override
  String get tochKopen =>
      "Comprar mesmo assim";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Você pode comprar o SunMoment agora?";
  @override
  String get gratisVraagTekst =>
      "Você já usa o SunMoment de graça há um tempo. Consegue pagar agora? Com uma compra, você ajuda o app a seguir em frente e ajuda outras pessoas que não podem pagar. Continuar de graça também tudo bem; aí nada muda.";
  @override
  String get gratisDoorgaan =>
      "Continuar de graça";
  @override
  String get nietMeerVragen =>
      "Não perguntar de novo";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Tempo: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Tempo: KNMI e serviço meteorológico alemão (DWD)";
  @override
  String get knmiBron => "Fonte: KNMI, CC BY 4.0, modificado";
  @override
  String bronBewerkt(String bron) =>
      "Fonte: $bron, modificado";
  @override
  String weerKortVan(String namen) => 'Tempo: $namen';
  @override
  String get dmiBron => "Fonte: DMI, CC BY 4.0, modificado";
  @override
  String get ecmwfBron =>
      'Este serviço se baseia em dados e produtos do European Centre for Medium-Range Weather Forecasts (ECMWF). Fonte: www.ecmwf.int, licença CC BY 4.0, modificados pelo SunMoment. O ECMWF não se responsabiliza por erros ou falhas nos dados, pela disponibilidade deles nem por danos causados pelo seu uso.';
  @override
  String get noaaBron => "Fonte: NOAA (HRRR), modificado";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Escolha sua marca";
  @override
  String get koppelMerkNietInProef =>
      "Esta marca não faz parte deste teste. O app não a lê. Desconecte-a aqui.";
  @override
  String get koppelMerkTijdelijkUit =>
      "O SunMoment desativou esta marca a distância, por enquanto. O app não lê este aparelho agora. Assim que a marca for reativada, ele continua sozinho; você não precisa fazer nada.";
  @override
  String get koppelNieuwereVersie =>
      "Estas conexões vêm de uma versão mais nova do app. Atualize o app para alterá-las.";
  @override
  String get koppelModbusWaarschuwing =>
      "Leia isto antes de ligar o Modbus. O Modbus não tem senha. Se estiver ligado, qualquer aparelho da sua rede doméstica, inclusive o de um visitante ou um aparelho infectado, pode ler seu inversor e, em muitos modelos, também mudar configurações. Escolha “somente leitura” se o seu aparelho tiver essa opção. Não abra no roteador nenhuma porta para este aparelho. Se um carregador ou um gerenciador de energia já usa Modbus, pergunte primeiro ao seu instalador. Desligue o Modbus de novo quando não usar mais a conexão: desconectar no SunMoment não faz isso. Na dúvida? Deixe desligado; o app também funciona sem conexão.";
  @override
  String get koppelModbusZelfAan =>
      "Eu ligo";
  @override
  String get koppelModbusUit =>
      "Desligue o Modbus de novo no seu aparelho quando não usar mais.";
  @override
  String get koppelTesterMededeling =>
      "Você está testando uma versão de teste. Esta marca ainda não foi testada em um aparelho real. O app só lê medições e não envia configurações. Se precisar ligar algo no seu aparelho, leia primeiro o aviso nesse passo e desligue de novo depois do teste se não quiser manter. Nunca desative uma senha para este teste. Se algo der errado ou tiver dúvidas: pare e mande um e-mail para nós. Participar é gratuito e voluntário; você pode parar a qualquer momento.";
  @override
  String get koppelVerslagUitleg =>
      "Com “Enviar relatório de teste” você envia à Gala Apps: marca, modelo, firmware, porta e medições arredondadas. Sem endereço IP e sem número de série. Também vemos o nome e o e-mail ou número de onde você envia. Usamos isso para melhorar a conexão e para registrar que uma marca funciona em um aparelho real. Apagamos sua mensagem em no máximo 12 meses; guardamos o relatório sem seu nome e endereço. Enviar é voluntário; ao enviar, você dá seu consentimento. Para revogar ou apagar: mande um e-mail para nós.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Como a sua marca chama isso?";
  @override
  String get timerMerkIntro =>
      "De manuais que lemos. Toque na sua marca.";
  @override
  String timerMerkNaam(String naam) =>
      "No manual, isso se chama “$naam”.";
  @override
  String timerMerkKies(String keuze) =>
      "Escolha no app: “$keuze”.";
  @override
  String get timerMerkStapHalf =>
      "Esta máquina se ajusta em etapas de meia hora.";
  @override
  String get timerMerkStapUur =>
      "Esta máquina se ajusta em etapas de uma hora.";
  @override
  String timerMerkMax(String uren) =>
      "Dá para programar com até $uren de antecedência.";
  @override
  String timerMerkMin(String uren) =>
      "O menor tempo é $uren.";
  @override
  String get timerMerkBron =>
      "Isso vem do manual ou da página de ajuda da marca. Outro modelo pode funcionar de outro jeito. Nesse caso, veja o manual da sua máquina.";
  @override
  String get timerHulpMerkNiet =>
      "Sua marca não está aqui? Cada marca dá um nome. Veja o manual da sua máquina.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Só quando há alguém em casa";
  @override
  String get thuisAlleenUit =>
      "Pode funcionar com o timer quando você não está em casa.";
  @override
  String get thuisAlleenAan =>
      "Assim o aparelho só é planejado quando há alguém em casa. Em um dia em que você não está, ele espera até você voltar.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: ligue logo antes de sair. Sol: ${approxPercent(pct)} (ao voltar para casa ${approxPercent(later)}). Só faça isso se for seguro para este aparelho.";
  @override
  String zodraThuis(String name) =>
      "$name: ligue assim que chegar em casa. A cada hora que passa há menos sol.";
  @override
  String get avondMaaktNietUit =>
      "Quando você chega em casa, o sol já quase sumiu. Aí tanto faz a que horas você liga algum aparelho.";
  @override
  String get eerderWegHint =>
      "Sai de casa mais cedo? Então faça a notificação chegar mais cedo.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: hoje não há ninguém em casa durante o dia."
      : "$names: amanhã não há ninguém em casa durante o dia.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Amanhã há alguém em casa e há previsão de sol."
      : "${const ['Na segunda-feira', 'Na terça-feira', 'Na quarta-feira', 'Na quinta-feira', 'Na sexta-feira', 'No sábado', 'No domingo'][weekday - 1]} há alguém em casa e há previsão de sol.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "Em “$tegel” consta que ${const ['às segundas-feiras', 'às terças-feiras', 'às quartas-feiras', 'às quintas-feiras', 'às sextas-feiras', 'aos sábados', 'aos domingos'][weekday - 1]} há alguém em casa durante o dia.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Você fica em casa no fim de semana? Informe isso em “$tegel”. Assim também planejamos a secadora nesses dias."
      : "Você fica em casa no fim de semana? Informe isso em “$tegel”. Assim, nesses dias, também planejamos o que espera alguém estar em casa.";
  @override
  String get weekendInstellen => "Definir o fim de semana";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Sua bateria plug-in fica cheia por volta ${_das(tijd)}. O que você ligar depois funciona com sol que, do contrário, iria para a rede.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Escolhido pelo app: sua bateria plug-in ${kw == null ? '' : 'carrega e descarrega até $kw kW e '}fornece energia para a casa quando ela precisa. Ela fornece sempre a mesma quantidade? Então o momento depois que ela fica cheia importa ainda mais.";
  @override
  String get accuStekkerGrootteVraag =>
      "Qual é o tamanho da sua bateria plug-in?";
  @override
  String get accuStekkerZonderGrootte =>
      "Sem o tamanho, o app não consegue dizer quando ela fica cheia. O tamanho está no app ou no manual da sua bateria.";
  @override
  String get accuStekkerHint =>
      "Informe o tamanho e o app diz quando ela fica cheia.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Calculado sem a sua bateria plug-in. Por isso não há valor aqui. Informe o tamanho em $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Com a sua bateria plug-in conta como economia o que a sua casa tira a menos da rede em comparação com o mesmo ciclo em um horário comum (início entre $van e $tot). O app calcula isso a cada meia hora, com a sua bateria.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Nos dias de sol, o seu sol e as horas baratas costumam apontar para o mesmo momento: por volta do meio-dia. Assim, este plano também ajuda você com um contrato dinâmico.";
  @override
  String voorproefGeld(String money) =>
      "Com a sua tarifa, isso vale ${approx(money)} por ano.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Com a sua tarifa, isso vale ${approx(money)} por ano a partir de $year.";
  @override
  String get voorproefZonderKosten =>
      "Você paga custos de injeção? Preencha-os e o app os leva em conta.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'Em 4 de cada 5 dias, seus painéis produziram no máximo ${percent(pct)} a mais ou a menos do que o previsto. É o que mostram ${_n(dagen, 'dia', 'dias')} que você informou.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Você carrega um carro elétrico em casa ou tem um boiler? Eles gastam muita energia. Então o app também diz os horários mais baratos para eles.'
      : boiler
      ? 'Você carrega um carro elétrico em casa ou tem um boiler? Eles gastam muita energia. Então o app também os planeja com o seu sol.'
      : 'Você carrega um carro elétrico em casa? Então o app também diz quando carregar sai mais barato.';
  @override
  String get grootTijdschakelaar =>
      'Você ajusta o horário uma vez só. Ele vale para as próximas semanas.';
  @override
  String kanAltijdBij(String group) =>
      'Você sempre pode mudar em $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Carro: dá para carregar ${_das(from)} ${_as(to)}, a $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Carregando o seu dia…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Deslize a tela para baixo para tentar de novo.";
  @override
  String get verouderdOnlineVervolg =>
      "Você não precisa fazer nada: a nova previsão chega sozinha. Até lá, o plano é menos confiável.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Não foi possível ler suas configurações";
  @override
  String get instellingenOnleesbaarTekst =>
      "O app não consegue ler suas configurações agora. Tente de novo. Não deu certo? Então configure o app de novo. Você também pode nos enviar um relatório.";
  @override
  String get opnieuwInstellen =>
      "Configurar de novo";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'A Córsega ainda não está incluída. Lá, as regras para a energia que você injeta na rede são diferentes das da França continental.';
  @override
  String get tariefBandUitleg =>
      'O app calcula a sua economia com o seu preço das horas baratas acima, não com este preço.';
  @override
  String get tariefBandLeeg =>
      'Preencha acima o seu preço das horas baratas e das caras.';
  @override
  String get tariefUurUitleg =>
      'O que você paga em média por kWh, com impostos incluídos. Ou seja, não só o que se soma ao preço de mercado.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Até $jaar, inclusive, você ainda tinha compensação de energia. O que você fez nessa época só conta para os custos de injeção."
      : "Até $jaar, inclusive, você ainda tinha compensação de energia. O que você fez nessa época não conta em dinheiro.";
  @override
  String get koopPuntAuto => "Carregar o carro nos horários mais baratos";
  @override
  String get koopPuntKlein => "Quando sua energia solar é suficiente para carregar e para pequenos aparelhos";
  @override
  String get proefNietGestartKort => "Teste grátis ainda não iniciado";
  @override
  String get proefWachtGoedkeuring =>
      "O teste grátis ainda aguarda aprovação. Esta é a conta de uma criança? Então um dos pais precisa aceitar primeiro, no próprio aparelho. Você não paga nada por ele.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "O preço de mercado fica abaixo de zero ${isToday ? "hoje" : "amanhã"} ${_das(van)} ${_as(tot)}. Mesmo assim, outro horário é mais barato, porque os custos de rede são mais altos nesse horário.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "O preço de mercado está abaixo de zero agora, ${_ateAs(tot)}. Mesmo assim, outro horário é mais barato, porque os custos de rede são mais altos nesse horário.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "Na Alemanha, o preço de mercado fica abaixo de zero ${isToday ? "hoje" : "amanhã"} $uren.";
  @override
  String get deMeestalNl => "Na Holanda, costuma ser assim também.";
  @override
  String get deMeestalBe => "Na Bélgica, costuma ser assim também.";
  @override
  String get deAdviesDynamisch =>
      "Com o seu contrato dinâmico, é melhor não injetar na rede nesse horário. Se precisar, desligue o inversor no app do inversor. Ligue os aparelhos grandes nesse horário.";
  @override
  String get deAdviesVast =>
      "Com preço fixo ou compensação, você não precisa fazer nada. Use simplesmente a sua própria energia solar.";
  @override
  String deGoedkoopst(String uren) =>
      "Pelo preço alemão, as três horas mais baratas são $uren. Costumam ser também as mais baratas para você.";
  @override
  String get deBron =>
      "Com base no preço de mercado alemão, não no seu próprio preço. Fonte: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Fonte: preço de mercado alemão, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "Na Áustria, o preço de mercado também pode ficar abaixo de zero nesse horário.";
  @override
  String get deKanOokCh =>
      "Na Suíça, o preço de mercado também pode ficar abaixo de zero nesse horário.";
  @override
  String get deKanOokCz =>
      "Na Tchéquia, o preço de mercado também pode ficar abaixo de zero nesse horário.";
  @override
  String get de51Nieuw =>
      "Sistemas mais novos podem não receber pagamento pela energia injetada nesses horários. Use ou armazene sua própria energia solar nesse período.";
  @override
  String get de51Mogelijk =>
      "Seu sistema começou a funcionar em 25 de fevereiro de 2025 ou depois? Então você pode não receber pagamento pela energia injetada nesses horários. Use ou armazene sua própria energia solar nesse período.";
  @override
  String get deNieuwVraag =>
      "Sistema ligado em 25 de fevereiro de 2025 ou depois";
  @override
  String get deNieuwUitleg =>
      "Então você pode não receber pagamento pela energia injetada nos horários com preço de mercado abaixo de zero.";
  @override
  String de60Voorstel(String watt) =>
      "Sugestão: 60% da potência, $watt. Sistemas novos sem medidor inteligente muitas vezes não podem injetar mais. Altere se no seu caso for diferente.";
  @override
  String get deVanaf2027Vraag =>
      "Sistema ligado em 1º de janeiro de 2027 ou depois";
  @override
  String get deVanaf2027Uitleg =>
      "Então muitas vezes você só pode injetar até 50% da potência, em vez de 60%.";
  @override
  String de50Voorstel(String watt) =>
      "Sugestão: 50% da potência, $watt. Sistemas ligados a partir de 2027 muitas vezes não podem injetar mais até ter um medidor inteligente com caixa de controle. Altere se no seu caso for diferente.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Sugestão: 50% da potência, $watt. Sistemas de 20\u00A0kWp ou mais ligados a partir de 2027 muitas vezes não podem injetar mais, mesmo com medidor inteligente. Altere se no seu caso for diferente.";
  @override
  String get netUrenTitel =>
      "Horários de rede baratos (§ 14a, módulo 3)";
  @override
  String get netUrenUitleg =>
      "Você tem com a sua distribuidora uma tarifa de rede variável no tempo para a bomba de calor, o carregador ou a bateria? Escolha a sua distribuidora. Se ela não estiver na lista, informe os horários baratos da tabela de preços dela.";
  @override
  String get netUrenOpRekening =>
      'Na sua conta de luz, procure “Netzbetreiber”. Pode ser uma empresa diferente do seu fornecedor de energia.';
  @override
  String get netUrenZoek =>
      'Buscar por nome ou lugar';
  @override
  String get netUrenOmgeving =>
      'Na sua região';
  @override
  String get netUrenAlle =>
      'Todas as distribuidoras';
  @override
  String netUrenVanafDag(String datum) =>
      "A partir de $datum, sua tarifa de rede depende do horário. O app então planeja nas horas mais baratas.";
  @override
  String get netUrenZelf =>
      'O app não tem os horários desta empresa. Informe-os a partir da tabela de preços.';
  @override
  String get netUrenToevoegen =>
      "Adicionar horários";
  @override
  String get netUrenGeen =>
      "Não preenchido";
  @override
  String get deAdviesEigenApp =>
      "Veja o seu próprio app de preços; se o preço lá for negativo, é melhor não injetar na rede.";
  @override
  String get gbMeterOpGmt => 'Meu medidor fica em GMT o ano todo';
  @override
  String get gbWintertijdUren =>
      "Alguns medidores ficam no horário de inverno (GMT) o ano todo. Aí, no verão, suas horas baratas começam uma hora mais tarde no relógio. Confira na sua conta ou pergunte ao seu fornecedor.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Sua bateria carrega mais devagar do que seu sol produz. Por volta ${_das(tijd)}, parte do seu sol já vai para a rede: um bom momento para seus aparelhos.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Água quente: pouco sol nestas semanas. Deixe a bomba de calor seguir o próprio programa.";
  @override
  String get warmtepompBoilerVoet =>
      "Sua bomba de calor tem um programa que de vez em quando esquenta mais a água (contra a legionela, uma bactéria)? Deixe ele ligado.";
  @override
  String get boilerBalkonDal =>
      "Boiler: seu painel de varanda é pequeno demais para o boiler. Deixe ele aquecer nos seus horários mais baratos.";
  @override
  String get boilerBalkonEenPrijs =>
      "Boiler: seu painel de varanda é pequeno demais para o boiler. O horário não muda sua conta.";
  @override
  String get boilerBalkonNacht =>
      "Boiler: seu painel de varanda é pequeno demais para o boiler. Deixe ele aquecer durante a noite.";
  @override
  String get uurEenheid => 'h';
  @override
  String get ogMeldingSchatting =>
      "É uma estimativa: o app não sabe quanto a sua bateria está carregada. Veja quanto ela está carregada e informe no app ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Sobra hoje: ${approxKwh(kwh)} para aparelhos grandes.'
      : 'Sobra amanhã: ${approxKwh(kwh)} para aparelhos grandes.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Se não der para esperar: fique de olho na bateria.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Amanhã o horário não importa';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Amanhã sua bateria quase não recebe sol.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Seu contrato diz “dinâmico”, ou o app do seu fornecedor de energia mostra um preço por hora ou por quarto de hora? Então escolha “$contractUur”.";
  @override
  String get contractUurWel =>
      "O app busca todo dia os preços por hora da sua região e diz quando seus aparelhos funcionam mais barato.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "O relógio do seu celular está errado. Ajuste a hora para automática nas configurações do celular e os horários no app ficarão certos.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'A notificação da noite não chegou ${_plural(n, one: 'uma vez', other: '$n vezes')} nos últimos dias. Muitas vezes o celular para o app para economizar bateria.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Funciona quando as notificações estão ligadas ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (relógio da máquina ainda não ajustado? Então $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Explicação: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Este número é do seu lugar anterior e aqui não conta. Quando você souber quanto seus painéis geraram aqui em um ano, preencha aqui.";
  @override
  String get wegVervangVraag =>
      "Você já planejou esta viagem. Quer substituí-la pela nova?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Não foi possível montar seu plano agora. Não é problema da sua conexão com a internet. Tente de novo.";
  @override
  String get autoNietMorgen =>
      "Carro: amanhã não vai ter sol suficiente para carregar. Carregue quando for melhor para você.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Sua bateria: amanhã à noite ${approxKwh(kwh)}${ochtend ? ', dá até de manhã' : tot == null ? '' : ', dá até ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: amanhã à noite com sua bateria, a partir ${_das(tijd)}";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Amanhã sua tarifa mais baixa vale o dia todo. O horário não importa.';
  @override
  String get frSeizoenUren =>
      'Na França, seus horários mais baratos podem mudar entre o verão e o inverno. Confira na sua conta quando a estação mudar (1º de abril e 1º de novembro).';
  @override
  String get landVraagPerioden =>
      'Sua conta mostra um preço por kWh diferente para P1, P2 e P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'hoje $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Tarifa dia e noite";
  @override
  String get tariefTijdvakken => "Tarifa por horário";
  @override
  String get tariefNachtLaag => "Tarifa noturna muito baixa";
  @override
  String get tariefMiddag => "Horas baratas ao meio-dia";
  @override
  String get tariefNetUren => "Tarifa de rede por horário";
  @override
  String get salderenNaam => "compensação de energia";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Resgatar um código';
  @override
  String get huisTeGroot =>
      'Há coisa demais para compartilhar. Por enquanto, as pessoas da sua casa não veem os novos ciclos deste celular. Tente de novo mais tarde.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "${_asCap(tijd)} você informou o nível: cerca de $kwh\u00A0kWh. A partir daí o app calcula com esse valor.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "${_asCap(tijd)} sua bateria conectada indicava cerca de $kwh\u00A0kWh. A partir daí o app calcula com esse valor.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "O melhor momento para os seus aparelhos: com seu próprio sol ou nos horários mais baratos."
          : zon
              ? "O melhor momento para os seus aparelhos: com seu próprio sol."
              : "O melhor momento para os seus aparelhos: nos horários mais baratos.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag uma lavagem pode ter ${approxKwh(kwhDag)} de sol próprio, ${isToday ? 'hoje' : 'amanhã'} ${approxKwh(kwhNu)}. ${isToday ? 'Hoje' : 'Amanhã'} não há um bom momento de sol para os seus aparelhos; nesse dia, provavelmente sim.";
  @override
  String get regelNaVensterZon =>
      "Já não cabe na parte mais ensolarada do dia. Depois, o sol ainda cobre grande parte do ciclo; quanto, está indicado acima.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Quando ligar?";
  @override
  String get inAgendaBestand =>
      "Compartilhar como arquivo de agenda";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Esta comparação sai um pouco a favor do seu próprio contrato: o app colocou esses ciclos justamente nas horas baratas dele.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Os horários são os de casa.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Os termos ou a política de privacidade mudaram. Estão em $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Compartilhar suas horas baratas (por exemplo, para imprimir)";
  @override
  String get koelkastTitel =>
      "Horas baratas para os próximos 7 dias";
  @override
  String get koelkastVoet =>
      "As horas fixas do seu contrato de energia. Via SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Faltam os preços por hora de hoje. Verifique sua internet e tente de novo.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Escolha primeiro seu país.";
  @override
  String get adStekkerTelt =>
      "Os painéis plug-in também contam.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Para a previsão do tempo da sua região. Sem endereço, sem GPS: basta uma cidade próxima.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Vai ligar um aparelho? Toque em “$timer” ou “$aan”. Assim ele conta aqui.';
  @override
  String get dagenWeerLanger =>
      'Os dias já estão ficando mais longos de novo.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Este número é dos seus painéis anteriores e agora não conta. Quando você souber quanto os painéis atuais geram em um ano, preencha aqui.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Os ciclos anteriores também contam com os seus preços de hoje. Se os preços mudarem, este valor muda junto.";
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
      'Deixe os eletrodomésticos para ${isTomorrow ? 'amanhã' : weekdagLang(weekday)}: '
      'nesse dia tem mais sol, por volta ${_das(venster)} '
      '(${onzeker ? 'ainda incerto' : 'estimativa'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Provavelmente não vai ter muito mais sol '
      '${isToday ? 'nos próximos dias' : 'nos dias seguintes'}. Se '
      'não puder esperar, ${isToday ? 'hoje' : 'amanhã'} por volta das '
      '$venster é a melhor chance (em parte com o seu sol).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Espere até ${weekdagLang(weekday)}${onzeker ? ' (ainda incerto)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Melhor dia para os seus aparelhos: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Não foi possível salvar. O celular está cheio? Libere um pouco de espaço e tente de novo.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => '${_das(van)} ${_as(tot)}';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Obrigado. A previsão continua como está.";
  @override
  String get terugbetaaldBewaard => "Suas configurações e seu registro continuam guardados.";
  @override
  String allesWissenBewaar(String knop) =>
      "Não dá para desfazer. Quer guardar seus dados? Toque primeiro em “$knop”.";
  @override
  String allesWissenHuizen(String namen) =>
      "Suas outras casas também são apagadas: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Este celular também sai da sua casa. Os outros mantêm os próprios dados.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Quer continuar recebendo notificações? Toque aqui ou abra o app. Se não, as notificações deixam de chegar sozinhas.";
  @override
  String get laatsteVoorStilLente =>
      "Depois disso, você recebe no máximo mais uma, quando o sol voltar na primavera.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "As baterias estão com ${percent(a)} e ${percent(b)}.";
  @override
  String get kanaalLopend =>
      "Ciclos em andamento";
  @override
  String get kanaalLopendUitleg =>
      "Quando um aparelho termina, enquanto funciona";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam: termina por volta ${_das(tijd)}";
  @override
  String get snelWanneerKort =>
      "Quando?";
  @override
  String get snelWanneerLang =>
      "Máquina de lavar: quando?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Configurações → Bateria → Inicialização de apps → SunMoment → desative “Gerenciar automaticamente” e ative todas as chaves.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Configurações → Apps → SunMoment → Uso da bateria do app → escolha “Sem restrições”.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Configurações → Bateria → Configurações de economia de energia → Gerenciamento de bateria de apps → SunMoment → ative “Permitir atividade em segundo plano”.',
  ];
  @override
  List<String> get hulpVivo => const [
    'Toque e segure o ícone do SunMoment → Informações do app → Bateria → Otimização da bateria → escolha “Não otimizado”.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "O que você pode fazer";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Compare seu preço com uma oferta com horários mais baratos, usando seus próprios números.";
  @override
  String get eenPrijsTipsUitleg =>
      "Como gastar menos energia, com a fonte.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Só um teste: suas configurações continuam como estão.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "O app não consegue ler este arquivo. Escolha um arquivo criado pelo SunMoment (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Domingo: melhor dia da semana para lavar";
  @override
  String get weekKeuzeUitleg =>
      "Uma notificação no domingo à noite, só quando um dia for claramente mais ensolarado.";
  @override
  String get kanaalOverzicht =>
      "Resumos";
  @override
  String get kanaalOverzichtUitleg =>
      "No domingo à noite: o melhor dia da semana para lavar. No dia 1 do mês: o seu mês anterior com energia solar.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Ontem: previsto $verwacht, real $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Ontem o app previa $verwacht. Ele não sabe quanto seus painéis realmente produziram.";
  @override
  String get recordSindsBegin =>
      "Provavelmente o dia mais ensolarado desde que você começou a usar o app.";
  @override
  String recordSinds(String datum) =>
      "Provavelmente o dia mais ensolarado desde ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Notificação quando o preço estiver baixo";
  @override
  String get prijsMeldingUitleg =>
      "No máximo uma por dia, só durante o dia.";
  @override
  String get prijsMeldingNegatief =>
      "Preço de mercado abaixo de 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Seu preço abaixo de $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Informe seu próprio preço por kWh para escolher também um limite seu.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Preço de mercado abaixo de 0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "O que você paga nesse horário depende do seu contrato.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Preço baixo: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Seu preço fica então abaixo de $grens por kWh, com seus próprios impostos e margem.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Seu celular não conseguiu guardar a chave do medidor agora. Tente de novo daqui a pouco.";
  @override
  String get nietBewaard =>
      "Seu celular não conseguiu salvar isso agora. Tente de novo daqui a pouco.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Hoje sua bateria quase não recebe sol.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Pronto: os painéis estão gerando $kw\u00A0kW agora.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Verificação: as regras do app ainda estão certas? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Verificação: quais marcas para conectar estão desativadas por enquanto? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Regras onde você mora";
  @override
  String get regelsUitleg =>
      "Estas são as regras que valem para o seu local. Em cada uma você vê a fonte e quando a verificamos.";
  @override
  String get regelsGeen =>
      "O app não tem regras próprias para o seu local. Ele calcula com o que você informa.";
  @override
  String get regelsVerouderd =>
      "Algumas regras para o seu local não são verificadas há muito tempo. Elas voltam depois de uma atualização do app.";
  @override
  String get regelBesparing =>
      "Quanto economiza um kWh do seu próprio sol";
  @override
  String get regelRegeling =>
      "Regra de injeção na rede";
  @override
  String get regelOudeRegeling =>
      "Regra antiga de injeção na rede";
  @override
  String get regelPiek =>
      "Tarifa de rede sobre o seu maior consumo";
  @override
  String get regelSpitsuren =>
      "Horários de pico na rede";
  @override
  String get regelStekker =>
      "Painéis plug-in";
  @override
  String get regelFeestdagen =>
      "Feriados com tarifa fora de ponta";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "A lista deste ano ainda não foi publicada. Até lá, o app conta um feriado como um dia útil normal.";
  @override
  String regelTarief(String naam) =>
      "Tarifa $naam";
  @override
  String regelNagekeken(String datum) =>
      "Verificado em $datum";
  @override
  String get regelStatusGeldt =>
      'Vale agora';
  @override
  String get regelStatusBesloten =>
      'Decidido, ainda não vale';
  @override
  String regelVanaf(String datum) =>
      "Vale a partir de $datum";
  @override
  String get regelKloptNiet =>
      "Não está certo?";
  @override
  String regelFeedback(String id) =>
      "A regra $id não está certa.\nO que é diferente?\nVocê conhece a fonte oficial? Coloque o link aqui:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Medido pelo seu medidor, nos horários sugeridos: $kwh do seu próprio sol.";
  @override
  String get gemetenAlleenOpen =>
      "Medido só enquanto Hoje estava aberto. A estimativa acima conta todas as horas.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Uma semana com pouco sol. Quando vier um dia de sol, você vai vê-lo aqui.";
  @override
  String stekkerMinderDan(int watts) =>
      "Aqui o seu kit precisa fornecer menos de $watts watts no total.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Seu celular não conseguiu ler a chave do seu medidor agora. Tente de novo daqui a pouco: a conexão continua do mesmo jeito.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Aqui os painéis não podem ser ligados na tomada. Só um eletricista habilitado pode conectá-los de forma fixa.";
  @override
  String get stekkerRegelsOnbekend =>
      "Não conhecemos as regras para kits solares de varanda no seu país. Quantos watts são permitidos e se você pode ligá-lo na tomada por conta própria varia de país para país. Confira as regras locais antes de ligar.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Seu Shelly tem senha? Então o app não consegue lê-lo por enquanto. Mantenha a senha ativada.";
  @override
  String get koppelStapHuawei =>
      "Peça ao seu instalador para ativar o Modbus TCP no seu dongle ou inversor Huawei. O app só lê.";
  @override
  String get koppelStapSungrow =>
      "Peça ao seu instalador para ativar o Modbus TCP no seu Sungrow WiNet-S, ou use a porta LAN do inversor. Digite aqui o endereço IP.";
  @override
  String get koppelStapOpenDtu =>
      "Deixe ativada a leitura sem senha nas configurações de segurança do OpenDTU.";
  @override
  String get koppelStapApsystems =>
      "Ative o modo local no app AP EasyPower. O app lê pela porta 8050.";
  @override
  String get koppelStapMarstek =>
      "Ative a Open API no app Marstek. Se não funcionar, pergunte ao suporte da Marstek. Digite aqui o endereço IP da sua bateria.";
  @override
  String get koppelStapHomey =>
      "Ative a API local nas configurações do seu Energy Dongle no app Homey. Lá também aparece o endereço IP. O app só lê um medidor sem criptografia, como na Holanda e na Bélgica.";
  @override
  String get koppelStapSparky =>
      "A API local fica ativa a partir do firmware 95 (Flint: 105). Você pode conferir no app Chargee: Profile → My House → Local API. O app só lê um medidor sem criptografia, como na Holanda e na Bélgica.";
  @override
  String get koppelStapSmartGateways =>
      "Conecte o gateway ao seu Wi-Fi como indica o manual da Smart Gateways. Digite aqui o endereço IP do gateway; você o encontra no seu roteador. O app lê a porta 82.";
  @override
  String get koppelStapEcoTracker =>
      "Digite aqui o endereço IP do seu EcoTracker; você o encontra no seu roteador. Sem conexão? Verifique no app everHome se Lokaler HTTP-Server está ligado.";
  @override
  String get aqKoppelStapAdres =>
      "Digite aqui o endereço IP deste aparelho; você o encontra no seu roteador. O app só lê.";
  @override
  String get aqKoppelStapGoEController =>
      "No app go-e, ative a API HTTP v2 local do seu Controller. Digite aqui o endereço IP do Controller. O app só lê a rede e os painéis.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Digite o endereço IP da sua SmartEVSE. O app lê o medidor que no menu se chama EV METER; se estiver em Disabled, não há potência para ler.";
  @override
  String aqKoppelMenu(String pad) =>
      "No menu do fabricante: $pad. Em outro idioma, o nome pode ser diferente.";
  @override
  String get koppelStapEvcc =>
      "Digite aqui o endereço IP do dispositivo em que o evcc roda; você encontra no seu roteador. O app lê do evcc sua bateria residencial, seus painéis e o que seu carregador está carregando agora, porta 7070. Ele não controla nada. Se o evcc tiver um medidor de rede, o app também lê o que ele mede.";
  @override
  String get koppelStapIammeter =>
      "Conecte seu IAMMETER ao seu Wi-Fi. Digite aqui o endereço IP; você encontra no seu roteador. O app lê apenas a potência, sem a nuvem da IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "No IoTaWatt, chame de Grid a série da sua conexão com a rede e de Solar a dos seus painéis. Ative “Allow negative values” em Grid, para que o app veja quando você injeta na rede. Seu IoTaWatt tem senha? Então o app ainda não consegue lê-lo. Mantenha a senha.";
  @override
  String get koppelStapEchonet =>
      "Digite aqui o endereço IP do seu controlador HEMS, da sua bateria residencial ou do seu inversor; você encontra no seu roteador. O app pergunta via ECHONET Lite o que seus painéis, sua bateria residencial e seu medidor estão fazendo agora. Ele não controla nada.";
  @override
  String get koppelStapAmsReader =>
      "Dê ao seu AMS reader um endereço fixo no seu roteador e digite aqui esse endereço IP. O app lê a potência direto do leitor, sem nuvem. Uma senha no leitor pode continuar ativa.";
  @override
  String get koppelShellyKanalen =>
      "Somar todos os canais";
  @override
  String get koppelShellyKanalenHulp =>
      "Seu Shelly tem mais de um canal. Juntos eles medem a casa toda? Ative esta opção. Algum canal mede só os painéis ou um aparelho? Deixe desativada.";
  @override
  String get koppelTekenOm =>
      "Inverter mais e menos";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Uma compra pertence à sua conta Apple. Quem mora com você e usa outra conta precisa comprar o app separadamente.";
  @override
  String get koopAccountGoogle =>
      "Uma compra pertence à sua conta Google. Quem mora com você e usa outra conta precisa comprar o app separadamente.";
  @override
  String get geldTerugIos =>
      "Não gostou? Você pode pedir o reembolso à Apple: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Teste ainda não iniciado · abra o SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Conectar seu medidor ou inversor (teste)';
  @override
  String get koppelProefUitleg =>
      'Novo: o app só lê, na sua própria rede Wi-Fi. Um relatório de teste nos ajuda.';
  @override
  String get koppelStuurVerslag =>
      'Enviar relatório de teste';
  @override
  String get koppelVerslagVraag =>
      'Funcionou. Quer nos ajudar? Envie o breve relatório de teste. Ele não contém endereço nem número de série.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (estimado)';
  @override
  String get heleDagUren => 'o dia todo';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Sua energia é mais barata em horários fixos. Sem o app, uma máquina costuma funcionar nessas horas baratas. Por isso não aparece um valor aqui. Informe em $instellingen → $stroomEnPrijs os preços por kWh dos seus horários; aí o app calcula o valor.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Painéis cobertos de neve";
  @override
  String get sneeuwUitleg =>
      "Hoje o app não conta com o sol. O app deixa este dia de fora quando aprende quanto seus painéis produzem.";
  @override
  String get sneeuwGezet =>
      "Painéis cobertos de neve: hoje o app não conta com o sol.";
  @override
  String get buurDelen => "Conte para um vizinho com painéis";
  @override
  String get buurTekst =>
      "O SunMoment diz quando ligar a lavadora e a lava-louças com a sua própria energia solar.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Agora sobram $kw\u00A0kW.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Semana passada: ${_plural(n, one: 'uma vez', other: '$n vezes')} com o seu próprio sol.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Medidor";
  @override
  String get koppelGroepOmvormer =>
      "Inversor";
  @override
  String get koppelGroepBatterij =>
      "Bateria";
  @override
  String get koppelBatterijViaOmvormer =>
      "Sua bateria está ligada ao inversor (por exemplo BYD)? Então conecte o inversor. Ele também mostra a bateria.";
  @override
  String get koppelIpNakijken =>
      "Confira também se o endereço IP está certo. Você encontra no roteador ou no app do aparelho.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Não responde, embora seu outro aparelho responda. Ele está ligado, ou o roteador deu outro endereço IP para ele?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Atenção: pelo relógio do próprio aparelho, esta medição é ${_das(tijd)}. Ele ainda recebe dados, e o relógio dele está certo?";
  @override
  String get koppelPoortDicht =>
      "O aparelho está lá, mas não deixa o app entrar. A conexão provavelmente ainda está desligada.";
  @override
  String get koppelNacht =>
      "Agora está escuro. Alguns inversores dormem e não respondem. Tente de novo durante o dia.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Para um medidor P1 com a nova API (v2). Toque em Testar. Depois aperte o botão do medidor P1 quando o app pedir.";
  @override
  String get koppelDrukKnop =>
      "Aperte agora rapidamente o botão do seu medidor P1. O app está esperando.";
  @override
  String get koppelKnopTeLaat =>
      "O botão não foi apertado. Toque em Testar de novo.";
  @override
  String get koppelCertFout =>
      "Este aparelho não consegue provar que é um medidor HomeWizard de verdade. O app não fala com ele.";
  @override
  String get koppelSleutelWeg =>
      "O app não pode mais ler seu medidor. Toque em Testar e aperte o botão de novo.";
  @override
  String get koppelStapKostal =>
      "Peça ao seu instalador para ativar o Modbus/SunSpec (TCP) no seu inversor KOSTAL. Digite aqui o endereço IP.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Mais sobre a compra";
  @override
  String get liveMinderZon =>
      "Agora seus painéis estão produzindo menos do que o previsto.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Seu inversor está indicando uma falha. Veja no app dele ou ligue para o seu instalador.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "O que uma bateria em casa faria?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Com uma bateria de $size\u00A0kWh: cerca de ${oneOrRange(low, high)}\u00A0kWh por dia da bateria para a sua casa, nos próximos $n dias.";
  @override
  String get batterijCheckGeen =>
      "Nos próximos dias sobra pouco sol para carregar uma bateria.";
  @override
  String get batterijCheckUitleg =>
      "Uma estimativa com a previsão do tempo e o consumo que o app considera (90% utilizável, 89% de eficiência). Não é uma recomendação de compra, nem diz nada sobre o retorno do investimento.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "A partir dos quilômetros";
  @override
  String get autoKmVeld =>
      "Quilômetros entre duas recargas";
  @override
  String get autoVerbruikVeld =>
      "Consumo do seu carro (kWh por 100\u00A0km, aparece na tela do carro)";
  @override
  String get autoTweeAutos =>
      "Dois carros em um só carregador? Some o que eles carregam juntos.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Assim é um dia (exemplo)";
  @override
  String get voorbeeldLabel =>
      "Exemplo, não é a sua casa";
  @override
  String voorbeeldDag(String from, String to) =>
      "Um dia de sol. O melhor horário para seus aparelhos é entre $from e $to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: ligue ${_as(at)}";
  @override
  String get voorbeeldUitleg =>
      "Assim é a tela Hoje. Depois de configurar, o app calcula com o seu local, painéis e aparelhos. Os valores só aparecem com os seus próprios dados.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Tomada inteligente (Shelly)";
  @override
  String get stekkerUitleg =>
      "Ligue um aparelho com uma tomada Shelly no seu próprio Wi-Fi. Só quando você aperta o botão, nunca sozinha. Não para a secadora. Deixe um aparelho funcionar só quando for seguro. Só funciona com um aparelho que, depois de uma queda de energia, continua sozinho o programa já escolhido. Teste antes.";
  @override
  String stekkerAdres(String name) =>
      "Endereço da tomada para $name";
  @override
  String get stekkerKnop =>
      "Ligar pela tomada";
  @override
  String get stekkerFout =>
      "A tomada não respondeu. Ligue o aparelho manualmente.";
  @override
  String get stekkerWachtwoord =>
      "Senha da tomada (só se você definiu uma)";
  @override
  String get stekkerFoutWachtwoord =>
      "A tomada pede uma senha, ou a senha está errada. Ligue o aparelho manualmente.";
  @override
  String get stekkerFoutGeweigerd =>
      "A tomada se recusa a ligar: ela se protegeu (potência demais, superaquecimento ou falha de tensão). O aparelho não está ligado.";
  @override
  String stekkerTimer(int minutes) =>
      "A tomada está ligada, mas um timer na tomada vai desligá-la sozinho em $minutes min. Se o seu programa demorar mais, desative esse timer no app da Shelly.";
  @override
  String get stekkerFoutHttps =>
      "Esta tomada só se comunica de forma segura (HTTPS, como as Shelly novas). O app ainda não consegue fazer isso no iPhone e no iPad. Ligue o aparelho manualmente.";
  @override
  String get stekkerFoutAnder =>
      "Neste endereço responde um dispositivo diferente do anterior. Nada foi ligado. Se for a sua tomada nova, digite o endereço de novo.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Outro inversor SunSpec";
  @override
  String get koppelStapSma =>
      "Peça ao seu instalador para ativar o Modbus no seu inversor SMA. Depois disso, o app lê sem senha. Digite aqui o endereço IP.";
  @override
  String get koppelStapSolarEdge =>
      "Peça ao seu instalador para ativar o Modbus TCP no seu inversor SolarEdge; isso só funciona com cabo de rede. Só um dispositivo pode se conectar por vez. O app tenta sozinho as portas 1502 e 502.";
  @override
  String get koppelStapSunSpec =>
      "Peça ao instalador para ativar o Modbus TCP (SunSpec). Diga que o app só lê.";
  @override
  String get koppelStapVictron =>
      "Na tela do seu Victron GX: Settings → Integrations → Modbus TCP Server → ligado. Escolha somente leitura, se puder escolher.";
  @override
  String get koppelStapZendure =>
      "No app Zendure, adicione HEMS e feche de novo. Isso liga a API local.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Pronto: a bateria está agora com ${percent(pct)}.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "A bateria fica cheia por volta ${_das(tijd)}; ligue os aparelhos depois disso.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Conectar o medidor ou o inversor";
  @override
  String get koppelIntro =>
      "Tem um medidor inteligente ou um inversor no Wi-Fi? Então o app mostra o que você está gerando de verdade agora. Só leitura, só em casa.";
  @override
  String get koppelZoeken =>
      "Procurando medidores que se anunciam no Wi-Fi…";
  @override
  String get koppelZoekOpnieuw =>
      "Procurar de novo";
  @override
  String get koppelNietsGevonden =>
      "Nenhum medidor se anuncia no Wi-Fi. A maioria das marcas não faz isso: escolha sua marca abaixo.";
  @override
  String get koppelKiesMerk =>
      "Ou escolha sua marca";
  @override
  String get koppelIpAdres =>
      "Endereço IP";
  @override
  String get koppelIpHulp =>
      "Fica no app do roteador ou na telinha do aparelho. Parece com 192.168.1.23.";
  @override
  String get koppelTest =>
      "Testar";
  @override
  String get koppelBewaar =>
      "Salvar";
  @override
  String get koppelOntkoppel =>
      "Desconectar";
  @override
  String koppelLaatstGezien(String tijd) =>
      "visto pela última vez ${_as(tijd)}";
  @override
  String get koppelNogNietGezien =>
      "ainda não visto";
  @override
  String koppelGeluktTerug(String kw) =>
      "Pronto: o medidor diz que você está injetando $kw\u00A0kW na rede agora.";
  @override
  String get koppelStapHomeAssistant =>
      "No Home Assistant, crie um token de acesso de longa duração no seu perfil → Segurança e cole abaixo. Digite o endereço IP do seu Home Assistant (porta 8123). O app lê a rede, os painéis e a bateria do jeito que o seu painel de Energia conhece. De preferência, crie um usuário separado sem permissões de administrador para isso.";
  @override
  String get koppelStapYouless =>
      "Digite o endereço IP do seu YouLess; você encontra no seu roteador. O app lê a potência direto do YouLess, sem nuvem. Ele tem senha? Então o app não consegue ler o aparelho, porque não faz login. Deixe a senha ativada.";
  @override
  String get koppelStapEsphome =>
      "Digite o endereço IP do seu SlimmeLezer ou de outro leitor P1 com ESPHome. O servidor web do ESPHome precisa estar ativado; no SlimmeLezer ele já vem ativado. O app só lê a potência.";
  @override
  String get koppelStapPowerfox =>
      "Digite o endereço IP do seu poweropti e, abaixo, o ID do dispositivo que está na etiqueta. A conexão local só funciona com o serviço pago powerfox PRO e o firmware v2.02.07 ou mais novo.";
  @override
  String get koppelStapWattwaechter =>
      "Digite o endereço IP do seu WattWächter. Você ativou a segurança da API? Então cole abaixo o token de leitura de Einstellungen → API-Sicherheit. Se ele não mostrar potência, primeiro desbloqueie o PIN do seu medidor.";
  @override
  String get koppelStapSmaMeter =>
      "Digite o endereço IP do seu SMA Energy Meter ou Sunny Home Manager. O medidor envia as medições sozinho para a sua rede; seu roteador precisa deixar o multicast passar.";
  @override
  String get koppelStapFritz =>
      "Digite o endereço IP da sua FRITZ!Box (geralmente 192.168.178.1) e um usuário da FRITZ!Box com a permissão Smart Home; de preferência, crie um usuário separado para isso. O app só lê o que o seu FRITZ!Smart Energy 250 mede.";
  @override
  String get koppelStapTasmota =>
      "Digite o endereço IP do seu dispositivo Tasmota. Para uma tomada, deixe Valor vazio. Para um leitor IR no medidor, digite o nome do seu script, por exemplo SML.Power_curr. Se houver senha web, preencha.";
  @override
  String get koppelStapGoodwe =>
      "Ative o Modbus TCP no app SEMS+; para isso, o inversor precisa estar conectado à internet. Se não funcionar, peça ao seu instalador. Digite aqui o endereço IP do seu inversor. O app só lê.";
  @override
  String get koppelStapAnker =>
      "No app Anker, ative o Modbus TCP nas configurações de terceiros (Three-Party Control). Digite aqui o endereço IP da sua Solarbank ou do seu Smart Meter. Funciona com Solarbank Max, XE e 4 E5000 Pro, não com Solarbank 1, 2 ou 3.";
  @override
  String get koppelStapPeblar =>
      "Na página web do seu Peblar, crie um token para a API local nas configurações avançadas e cole abaixo. Digite aqui o endereço IP do carregador. Firmware 1.6 ou mais novo.";
  @override
  String get koppelStapGoE =>
      "No app go-e, ative a API HTTP local v2. Digite aqui o endereço IP do seu carregador. O app só lê se o carro está carregando e com que velocidade.";
  @override
  String get koppelStapNrgkick =>
      "No app NRGkick, ative a API local. Digite aqui o endereço IP. Se você definiu um nome de usuário e uma senha para a API, preencha.";
  @override
  String get koppelStapKebaP30 =>
      "Peça ao seu instalador para ativar a interface UDP com a chave DIP DSW1.3 dentro do carregador. Digite aqui o endereço IP. Não use Modbus ao mesmo tempo.";
  @override
  String get koppelStapKebaP40 =>
      "No app KEBA eMobility, ative o Modbus TCP. Digite aqui o endereço IP do seu carregador. Não use a interface UDP ao mesmo tempo.";
  @override
  String get koppelStapCfos =>
      "Digite o endereço IP do seu cFos Power Brain. Se a página web tiver senha, preencha o usuário e a senha.";
  @override
  String get koppelStapWarp =>
      "Digite o endereço IP do seu carregador WARP. O app lê o medidor embutido; um WARP sem medidor não informa potência.";
  @override
  String get koppelStapSessy =>
      "Digite o endereço IP do seu Sessy e o nome de usuário e a senha impressos no dongle. O app lê a carga e a potência da bateria.";
  @override
  String get koppelStapSessyP1 =>
      "Digite o endereço IP do seu dongle Sessy P1 e o nome de usuário e a senha impressos no dongle. O app lê o que você puxa da rede e o que injeta nela.";
  @override
  String get koppelStapFenecon =>
      "Digite o endereço IP do seu FEMS. A interface de leitura vem com o FEMS. Você mudou a senha de convidado? Então preencha a nova abaixo.";
  @override
  String get koppelStapIndevolt =>
      "No app Indevolt, ative a interface local (HTTP). Digite aqui o endereço IP da sua bateria.";
  @override
  String get koppelStapEcoflow =>
      "Ative o Modbus TCP no seu EcoFlow STREAM, como a EcoFlow descreve. Digite aqui o endereço IP da unidade principal do seu sistema. O app só lê.";
  @override
  String get koppelStapBluetti =>
      "Ative o Modbus TCP na página web do seu BLUETTI. Digite aqui o endereço IP. O app só lê.";
  @override
  String get koppelStapBluettiMeter =>
      "Ative o Modbus TCP na página web do seu BLUETTI S Meter. Digite aqui o endereço IP. O app só lê.";
  @override
  String get koppelStapHomevolt =>
      "Peça ao suporte da Tibber para ativar a interface local do seu Homevolt. Depois digite aqui o endereço IP e a senha da página web do seu Homevolt.";
  @override
  String get koppelWaaromInstallateur =>
      "Por que pelo seu instalador?";
  @override
  String get koppelWaaromZo =>
      "Por que isso é necessário?";
  @override
  String get koppelWaaromSma =>
      "Na SMA, o Modbus vem desativado de fábrica. Só dá para ativar com um acesso de instalador, no mesmo menu das configurações de rede, que a SMA protege ainda com o código Grid Guard. Por isso quem faz é o seu instalador. Depois, o app lê sem senha.";
  @override
  String get koppelWaaromKostal =>
      "O Modbus/SunSpec fica nas configurações avançadas do seu KOSTAL. Elas não são abertas ao proprietário: entrar como instalador pede o código de serviço do instalador. Depois, o app lê sem senha.";
  @override
  String get koppelWaaromSolarEdge =>
      "O Modbus TCP vem desativado de fábrica. Ele é ativado no SolarEdge Go, o app para instaladores, no menu de comissionamento do inversor. Por isso você pede ao seu instalador.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Bom saber: um inversor SolarEdge aceita só uma conexão Modbus por vez, e só por cabo de rede. Se uma bateria residencial, um gerenciador de energia, o evcc ou outro app já usa essa conexão, só um dos dois consegue se conectar: o app ou esse sistema. O app vai dizer que não alcança o inversor. Nesse caso, conecte de preferência esse sistema (o app também lê o evcc e o Home Assistant) ou um medidor separado, por exemplo P1 ou Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "A porta 502 para Modbus TCP vem desativada de fábrica no WiNet-S, e a Sungrow recomenda ativar só o necessário. A Sungrow não diz se o proprietário pode fazer isso sozinho; o seu instalador pode.";
  @override
  String get koppelWaaromGoodwe =>
      "O Modbus TCP é ativado no app SEMS+. A GoodWe não diz se dá para fazer isso com uma conta comum de proprietário. Se você não conseguir, o seu instalador pode. O app só lê.";
  @override
  String get koppelWaaromKebaP30 =>
      "A chave DIP fica dentro do carregador. Para chegar até ela é preciso abrir a carcaça, e atrás dela há tensão da rede. É trabalho para um eletricista: não abra o carregador por conta própria.";
  @override
  String get koppelWaaromHomevolt =>
      "A interface local do Homevolt vem desativada de fábrica. Só o suporte da Tibber pode ativá-la; antes eles verificam se é possível para a sua bateria. Depois você escolhe uma senha para a página web do seu Homevolt.";
  @override
  String get koppelWaaromPowerfox =>
      "A powerfox só libera a interface local do poweropti com o serviço pago PRO. Sem PRO, o app não consegue ler o seu poweropti, nem com o ID do dispositivo certo.";
  @override
  String get koppelWaaromHomeAssistant =>
      "O app só lê. Com um token de um usuário separado sem permissões de administrador, o app não tem mais acesso do que precisa. Se quiser parar, apague esse token ou esse usuário no Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Diz ao app quanto você injeta na rede ou puxa dela agora.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Diz ao app quanto os seus painéis geram agora.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Diz ao app quanto a sua bateria está carregada.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Diz ao app se o seu carro está carregando.";
  @override
  String get koppelZoekMerk =>
      "Busque sua marca";
  @override
  String get koppelZoekGeen =>
      "Nenhuma marca encontrada.";
  @override
  String get koppelZoekViaHub =>
      "Sua marca não está na lista? Se você usa o evcc ou o Home Assistant, conecte esse: eles leem muitas outras marcas.";
  @override
  String get koppelGHomeWizardVraag =>
      "Você tem um medidor HomeWizard ou um Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "O app não consegue ler aparelhos HomeWizard diretamente. Você já lê seu HomeWizard no seu próprio Home Assistant ou evcc? Então conecte esse: o app lê seu medidor lá.";
  @override
  String get koppelGHomeWizardAndere =>
      "Ou conecte outro leitor P1 que o app conhece:";
  @override
  String get koppelKlaarToken =>
      "Tenha em mãos: o endereço IP e um token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Tenha em mãos: o endereço IP e a senha.";
  @override
  String get koppelKlaarLogin =>
      "Tenha em mãos: o endereço IP, o nome de usuário e a senha.";
  @override
  String get koppelKlaarApparaatId =>
      "Tenha em mãos: o endereço IP e o ID do dispositivo da etiqueta.";
  @override
  String get koppelVraagModbusAan =>
      "Pergunte ao seu instalador se o Modbus TCP está ativado.";
  @override
  String get koppelSolarEdgeBezet =>
      "Outro sistema já está usando a conexão Modbus? O seu SolarEdge aceita só uma por vez, e só por cabo de rede.";
  @override
  String get koppelStapKostalKsem =>
      "Na página web do seu KOSTAL Smart Energy Meter, ative “TCP Slave” para Modbus e salve as configurações. Se não conseguir, peça ao seu instalador. Digite aqui o endereço IP do seu KSEM. O app só lê. Deixe a criptografia (TLS) do Modbus desativada; o app lê na porta 502.";
  @override
  String get koppelStapNeurio =>
      "Digite o endereço IP do seu sensor Neurio ou Generac PWRview; você encontra no seu roteador. O app lê o sensor na sua própria rede, sem conta.";
  @override
  String get koppelStapSolakon =>
      "Seu Solakon ONE precisa estar na sua rede, com o Modbus TCP ativado. Digite aqui o endereço IP; você encontra no seu roteador. O app só vê a rede elétrica se houver um medidor da Solakon conectado. O app só lê.";
  @override
  String get koppelStapSunEnergyXt =>
      "No app SunEnergyXT, ative o modo local da sua bateria. Digite aqui o endereço IP da sua bateria; você encontra no app SunEnergyXT. O app só escuta e não envia nada para a bateria. Um teste pode levar até 11 segundos. Enquanto o modo local estiver ativo, o app SunEnergyXT não consegue controlar a bateria e as mudanças de estratégia pela nuvem ficam bloqueadas. Desative de novo o modo local para desfazer isso.";
  @override
  String get koppelLoginFout =>
      "O dispositivo não aceita a senha ou o token. Confira, digite de novo e toque em Testar.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Sua FRITZ!Box bloqueia o login por um tempo depois de uma senha errada. Espere alguns minutos, confira a senha e toque em Testar.";
  @override
  String get koppelFritzStrooilicht =>
      "O FRITZ!Smart Energy 250 está vendo luz externa. Confira se ele está reto e bem preso na porta óptica do medidor.";
  @override
  String get koppelFritzGeenWaarden =>
      "O FRITZ!Smart Energy 250 não está recebendo valores do seu medidor agora. Ele está na porta óptica do medidor? Tente de novo em um minuto.";
  @override
  String get koppelSolakonMeter =>
      "Medidor Solakon ou alicate amperímetro conectado";
  @override
  String get koppelStekkerVraag =>
      "O que está ligado nesta tomada? O app usa uma tomada só para painéis de varanda, nunca como sua conexão à rede.";
  @override
  String get koppelStekkerBalkon =>
      "Painéis de varanda";
  @override
  String get koppelStekkerAnders =>
      "Outra coisa";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Bom saber: enquanto o modo local estiver ativado, você não consegue mais controlar a bateria pelo app SunEnergyXT. Se você desativar o modo local de novo, volta a conseguir, mas aí este app não consegue mais ler a bateria.";
  @override
  String get koppelStapMennekes =>
      "Peça ao seu instalador para ativar no seu carregador o servidor Modbus TCP para sistemas de gerenciamento de energia. Digite aqui o endereço IP do seu carregador. Funciona com AMTRON 4You 500 e 4Business 700. O app só lê.";
  @override
  String get koppelWaaromMennekes =>
      "Segundo o guia rápido da MENNEKES, só um eletricista qualificado pode ativar o servidor Modbus TCP no carregador. Por isso você pede ao seu instalador.";
  @override
  String get koppelStapSolarAssistant =>
      "A API local do SolarAssistant precisa de uma senha local: defina em “Configuration → Configure local access”. Digite aqui o endereço IP do seu SolarAssistant e cole abaixo um token do seu SolarAssistant. O app só lê.";
  @override
  String get koppelStapSunStrong =>
      "Digite aqui o endereço IP do seu PVS5 ou PVS6; você encontra no seu roteador. Digite abaixo o número de série do seu PVS; ele está no app SunStrong Connect ou na etiqueta. É preciso firmware 2025.06 ou mais novo no PVS6, 2025.11 ou mais novo no PVS5. O app só lê.";
  @override
  String get koppelWaaromSunStrong =>
      "A SunStrong tira a senha da API local do seu PVS do número de série. O app calcula a senha sozinho a partir do número de série e nunca a mostra. Só essa senha fica neste celular, no armazenamento seguro; o número de série não.";
  @override
  String get koppelStapBosch =>
      "Funciona com o K 40 RF (MX400) da Bosch, Buderus e IVT, firmware 15.00.01 ou mais novo. Digite aqui o endereço IP do gateway; você encontra no seu roteador. Digite abaixo Login e Pass da etiqueta do gateway. Aperte ao mesmo tempo por 1 segundo os botões WLAN e Wireless do gateway (as luzes piscam em azul) e toque em Testar em até 5 minutos. O app só lê.";
  @override
  String get koppelWaaromBosch =>
      "A Bosch pede uma única vez Login e Pass da etiqueta e um aperto nos botões: assim você mostra que tem acesso ao gateway. O app usa a senha da etiqueta uma única vez para obter um token e não a guarda. Só o token fica neste celular, no armazenamento seguro.";
  @override
  String get koppelKlaarSerienummer =>
      "Tenha em mãos: o endereço IP e o número de série do seu PVS.";
  @override
  String get koppelKlaarLabel =>
      "Tenha em mãos: o endereço IP e Login e Pass da etiqueta do gateway. Você também vai apertar dois botões do gateway.";
  @override
  String get koppelSerienummer =>
      "Número de série";
  @override
  String get koppelLabelLogin =>
      "Login (etiqueta)";
  @override
  String get koppelLabelPass =>
      "Pass (etiqueta)";
  @override
  String get koppelDrukKnoppen =>
      "Aperte agora ao mesmo tempo por 1 segundo os botões WLAN e Wireless do seu gateway. O app está esperando.";
  @override
  String get koppelKnoppenTeLaat =>
      "Os botões não foram apertados. Toque em Testar de novo.";
  @override
  String get koppelCertAnders =>
      "Este aparelho mostra um certificado diferente do da primeira vez. Por isso o app não se conecta a ele. Você trocou o aparelho? Desconecte e conecte de novo.";
  @override
  String get koppelGroepWarmtepomp =>
      "Bomba de calor";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Diz ao app quanto sua bomba de calor consome agora e qual a temperatura do seu boiler.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Pronto: sua bomba de calor está consumindo $kw\u00A0kW agora.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Pronto: a água do seu boiler está a $graden\u00A0°C agora.";
  @override
  String get koppelGroepCloud =>
      "Pela internet, com sua própria chave";
  @override
  String get koppelGroepCloudUitleg =>
      "Para marcas que o app não consegue ler no seu Wi-Fi, ou quando isso não funciona. Você cria uma chave na sua conta da marca.";
  @override
  String get koppelWerktViaInternet =>
      "Funciona pela internet: o app lê o servidor da marca, não o aparelho no seu Wi-Fi.";
  @override
  String get koppelStapFoxEss =>
      "Entre no Fox ESS Cloud. No seu centro pessoal, em gerenciamento de API, gere uma chave de API. Escolha abaixo o servidor em que você entra e cole a chave. O app só lê, no máximo uma vez por minuto.";
  @override
  String get koppelStapSenec =>
      "Entre em developer.senec.com com sua conta SENEC. Assine um produto lá; assim você recebe uma chave de assinatura. Cole-a abaixo. O app só lê, no máximo uma vez por minuto.";
  @override
  String get koppelStapVictronVrm =>
      "A conexão com seu GX no Wi-Fi não funciona, ou você não está em casa? Então crie um access token no VRM e cole abaixo. O app só lê, no máximo uma vez por minuto.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Os dados vão do servidor da $merk direto para este celular, com sua própria chave. Não há nenhum servidor nosso no meio. A chave fica só neste celular, no armazenamento seguro. Quer parar? Desconecte aqui, ou apague a chave na sua conta da $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Tenha em mãos: uma chave que você cria na sua conta da $merk.";
  @override
  String get koppelCloudSleutel =>
      "Sua própria chave";
  @override
  String get koppelKiesInstallatie =>
      "Você tem mais de uma instalação no VRM. Escolha abaixo qual o app lê; ela é testada na hora.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "A chave não funciona (ou não funciona mais). Crie uma nova na sua conta da $merk, cole aqui e toque em Testar.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$nieuw vai substituir $oud. O app lê um aparelho de cada tipo.";
  @override
  String get koppelAdresKloptNiet =>
      "Este endereço não está certo. Ele se parece com 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Sua chave funciona, mas na sua conta da $merk não há nenhum sistema. Crie a chave na conta à qual sua instalação está ligada.";
  @override
  String get koppelFoxServerNakijken =>
      "Você escolheu acima o servidor em que faz login?";
  @override
  String get koppelViaInternetKort =>
      "pela internet";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "A chave foi apagada deste celular. Apague-a também na sua conta da $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "Desconectar?";
  @override
  String get koppelOntkoppelUitleg =>
      "O app para de ler e apaga a chave ou a senha deste celular. Você pode conectar de novo depois.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "O app para de ler. Você pode conectar de novo depois.";
  @override
  String get koppelToonSleutel =>
      "Mostrar texto";
  @override
  String get koppelVerbergSleutel =>
      "Ocultar texto";
  @override
  String get koppelOpslaanVraag =>
      "O teste deu certo. Quer salvar este aparelho antes de voltar?";
  @override
  String koppelGekoppeld(String label) =>
      "Conectado: $label. O app agora mostra suas medições reais.";
  @override
  String get koppelTestBezig =>
      "Testando…";
  @override
  String get koppelNietOpIphone =>
      "Esta marca ainda não funciona no iPhone. O app não a lê aqui.";
  @override
  String get koppelIntroCloud =>
      "Conecte seu medidor, inversor, bateria, carregador do carro ou bomba de calor. Então o app mostra o que você está gerando e usando de verdade agora. O app só lê: a maioria das marcas no seu Wi-Fi, algumas pela internet com sua própria chave.";
  @override
  String get koppelProefUitlegCloud =>
      "Novo: o app só lê, na sua própria rede Wi-Fi ou pela internet com sua própria chave. Um relatório de teste nos ajuda.";
  @override
  String get koppelSerienummerKort =>
      "Digite o número de série completo do seu PVS, como na etiqueta.";
  @override
  String get koppelGekoppeldKort =>
      "conectado";
  @override
  String koppelGeluktWatt(String w) =>
      "Pronto: o medidor mostra agora $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Marcas encontradas: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "O servidor da marca não está respondendo agora. Você tem internet? Tente de novo daqui a alguns minutos.";
  @override
  String get onlineApparaatCloud =>
      "Seu aparelho conectado, pelo servidor da marca";
  @override
  String get onlineStuurtSleutel =>
      "Enviado: sua própria chave para essa marca. De volta: as medições do seu aparelho.";
  @override
  String get eigenPrijsTitel =>
      "Seu próprio preço de energia";
  @override
  String get eigenPrijsNiet =>
      "Com sua própria conta Tibber";
  @override
  String get eigenPrijsUitleg =>
      "Você tem um contrato dinâmico com a Tibber? Então entre com sua própria conta Tibber. O app planeja depois com seu próprio preço a cada quinze minutos, tudo incluído. É um beta, só nas versões de teste.";
  @override
  String get eigenPrijsWaarom =>
      "Por quê?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Os preços vão da Tibber direto para este celular. Não há nenhum servidor nosso no meio. Seu login fica criptografado neste celular. Quer parar? Toque aqui em Desconectar: o app apaga então seu login e seus preços. Se você ativar o backup criptografado das chaves dos aparelhos, seu login vai no backup, criptografado com sua frase-senha. Para retirar totalmente sua permissão, faça isso na sua conta da Tibber.";
  @override
  String get eigenPrijsInloggen =>
      "Entrar na Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "Depois de entrar você chega a uma página do SunMoment. Copie o endereço dessa página e cole aqui.";
  @override
  String get eigenPrijsPlakVeld =>
      "Endereço depois de entrar";
  @override
  String get eigenPrijsKoppel =>
      "Conectar";
  @override
  String get eigenPrijsGekoppeld =>
      "Conectado. O app planeja com seu próprio preço.";
  @override
  String get eigenPrijsBron =>
      "Fonte: Tibber (seu próprio contrato)";
  @override
  String get eigenPrijsOntkoppel =>
      "Desconectar";
  @override
  String get eigenPrijsOpnieuw =>
      "Entre na Tibber de novo para continuar usando seu próprio preço.";
  @override
  String get eigenPrijsFout =>
      "Não foi possível conectar. Entre de novo e cole o novo endereço.";
  @override
  String get eigenPrijsKiesHuis =>
      "Qual casa?";
  @override
  String get eigenPrijsGeenHuis =>
      "Não há nenhuma casa na sua conta Tibber.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Seu próprio preço fica abaixo de zero ${isToday ? "hoje" : "amanhã"} ${_das(van)} ${_as(tot)}: você recebe pela energia que usar nessa hora. O que precisa funcionar de qualquer jeito: nessa hora.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Seu próprio preço está abaixo de zero agora, ${_ateAs(tot)}: você recebe pela energia que usar. O que precisa funcionar de qualquer jeito: agora.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Seus preços são conhecidos até $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Seus preços de hoje são conhecidos. Os de amanhã costumam chegar ao longo da tarde.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Seus preços de hoje e de amanhã são conhecidos.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Ainda não chegaram preços da Tibber. O app tenta de novo mais tarde.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Seu preço da Tibber está em $munt. O app ainda não aceita essa moeda, então planeja sem seu próprio preço.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Seu preço da Tibber está em $munt, mas aqui o app calcula em $hier. Por isso planeja sem seu próprio preço.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Este não é o endereço depois do login. Copie o endereço da página do SunMoment e cole aqui.";
  @override
  String get eigenPrijsGeweigerd =>
      "Você não deu permissão à Tibber. Nada foi conectado.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "A Tibber não está acessível agora. Tente de novo daqui a pouco com o mesmo endereço.";
  @override
  String get eigenPrijsPlakken =>
      "Colar";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Desconectar?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "O app apaga seu login da Tibber e seus preços neste celular. Depois volta a planejar sem seu próprio preço.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Com os preços de $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Fonte: $bron (na sua casa)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Planejar com os preços de $bron";
  @override
  String get thuisPrijsVoor =>
      "O app planeja então com estes preços, e não com os preços por hora que ele mesmo busca.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "O app lê seus preços de energia na sua própria rede Wi-Fi, direto de $bron. Eles ficam neste celular. O app usa o preço como $bron informa. Os impostos e a margem não estão incluídos? Então também faltam nos valores do app.";
  @override
  String thuisPrijsLezen(String bron) =>
      "O app está pedindo os preços a $bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron não informa preços. Configure lá primeiro seu preço de energia.";
  @override
  String thuisPrijsVast(String bron) =>
      "Em $bron o preço é igual o dia todo. Para o preço, tanto faz quando você liga alguma coisa.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron pede uma senha. Assim o app não consegue ler os preços.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron não está acessível agora. O app só consegue ler os preços em casa, na sua própria rede Wi-Fi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "O app não consegue ler a resposta de $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron informa os preços em $munt. O app não consegue planejar com essa moeda.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron informa os preços em $munt, mas aqui o app calcula em $hier. Veja se a moeda em $bron está certa.";
  @override
  String get thuisPrijsDagNiet =>
      "Os preços deste dia ainda não estão neste celular.";
  @override
  String get thuisPrijsOpen =>
      "Abra o app em casa, na sua própria rede Wi-Fi. Ele então busca os preços.";
  @override
  String get onlineEigenPrijs =>
      "Seu próprio preço de energia, na Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Enviado: seu próprio login da Tibber. De volta: seus próprios preços.";
  @override
  String get onlineViaInternet =>
      "Um aparelho que você conectou pela internet, com sua própria chave, aparece nesta lista.";
  @override
  String get koppelGroepLaadpaal =>
      "Carregador";
  @override
  String koppelGeluktLaden(String kw) =>
      "Pronto: seu carregador está carregando a $kw\u00A0kW agora.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Fica só neste celular, no armazenamento seguro.";
  @override
  String get koppelApparaatId =>
      "ID do dispositivo";
  @override
  String get koppelWachtwoord =>
      "Senha";
  @override
  String get koppelWachtwoordAlsAan =>
      "Senha (só se estiver ativada)";
  @override
  String get koppelGebruiker =>
      "Nome de usuário";
  @override
  String get koppelMeetwaarde =>
      "Valor";
  @override
  String get koppelMeetwaardeHulp =>
      "Vazio para uma tomada. Para um leitor de medidor, por exemplo SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Preencha primeiro a chave ou a senha.";
  @override
  String koppelGeluktAf(String kw) =>
      "Pronto: o medidor diz que você está puxando $kw\u00A0kW da rede agora.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Pronto: o inversor diz que os painéis estão gerando $kw\u00A0kW agora.";
  @override
  String get koppelGelukt =>
      "Pronto: o aparelho responde.";
  @override
  String get koppelStapHomeWizard =>
      "Ative a API local do medidor P1 no app HomeWizard.";
  @override
  String get koppelStapFronius =>
      "Tem um Fronius GEN24? Abra a página web do inversor, vá em Comunicação → Solar API e ative. Se não der, pergunte ao instalador.";
  @override
  String get koppelApiUit =>
      "A API local ainda está desligada.";
  @override
  String get koppelNietBereikbaar =>
      "Sem conexão. Você está em casa no seu Wi-Fi?";
  @override
  String get koppelToestemming =>
      "O app pode usar sua rede de casa? Ative Rede local em Ajustes → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Este aparelho dá uma resposta que o app não conhece. A marca que você escolheu está certa? Então envie para nós o relatório de teste abaixo.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Este dispositivo pede uma senha. O app não faz login, então não consegue lê-lo por enquanto.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Este dispositivo pede uma senha ou um token. Preencha abaixo e toque em Testar de novo.';
  @override
  String get amKoppelBezet =>
      'O dispositivo responde, mas outros apps estão lendo ele agora. Tente de novo em um minuto.';
  @override
  String get amKoppelMeterPin =>
      'Seu WattWächter ainda não recebe o valor da potência do seu medidor. Ele está na porta óptica do medidor? Se continuar sem nada, desbloqueie primeiro o PIN do medidor.';
  @override
  String get amKoppelEsphomeNamen =>
      'Seu leitor ESPHome não tem sensores com os nomes “Power Consumed” e “Power Produced”. O app só lê esses nomes, como o SlimmeLezer os tem.';
  @override
  String get amKoppelLocalNaam =>
      'Não funciona com o nome? Então digite o endereço IP; você o encontra no seu roteador.';
  @override
  String get amKoppelShellyGeenEm =>
      'Este Shelly não tem um medidor de energia que o app leia. O app lê um Shelly EM, 3EM, Pro 3EM, Pro EM ou EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'O dispositivo responde, mas agora não está recebendo dados do seu medidor. Ele está bem conectado à porta do medidor? Tente de novo em um minuto.';
  @override
  String get amKoppelHaGeenSensoren =>
      'O Home Assistant responde, mas o seu painel de Energia ainda não conhece a rede, os painéis ou a bateria. Configure-os lá e toque em Testar de novo.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'O app não encontra esse valor no seu dispositivo Tasmota. Ele fornece: $paden. Digite um deles em Valor.';
  @override
  String get koppelGeenThuisAdres =>
      "Este não é um endereço do seu Wi-Fi. O app não envia nada para lá.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Eletrodomésticos com Home Connect (beta)";
  @override
  String get hcUitleg =>
      "Para Bosch, Siemens, Neff, Gaggenau e Constructa. O app vê quando sua lavadora, secadora ou lava-louças termina.";
  @override
  String get hcWaarom =>
      "Você entra na página da Home Connect, no seu navegador. O app nunca vê sua senha. A chave fica neste celular. Só se você ativar o backup criptografado das chaves dos aparelhos ela vai no backup, criptografada com sua frase-senha. O app só liga algo quando você toca.";
  @override
  String get hcKoppel =>
      "Conectar a Home Connect";
  @override
  String get hcCodeUitleg =>
      "Entre na página da Home Connect. Ela pede um código? Então digite este código:";
  @override
  String get hcOpenPagina =>
      "Abrir a página";
  @override
  String get hcKopieerCode =>
      "Copiar o código";
  @override
  String get hcWachten =>
      "Esperando você entrar…";
  @override
  String get hcVerlopen =>
      "O código expirou. Tente de novo.";
  @override
  String get hcGeweigerd =>
      "Você não deu permissão. Nada foi conectado.";
  @override
  String get hcGekoppeld =>
      "Conectado à Home Connect.";
  @override
  String get hcGeenMachines =>
      "A Home Connect não mostra nenhuma lavadora, secadora ou lava-louças.";
  @override
  String get hcKiesMachine =>
      "Qual máquina é esta?";
  @override
  String get hcNietGekozen =>
      "Ainda não escolhida. Toque para escolher.";
  @override
  String get hcOntkoppelVraag =>
      "A chave da Home Connect sai deste celular. Suas máquinas não percebem nada. A permissão que você deu continua valendo na Home Connect até você retirá-la lá.";
  @override
  String hcKlaarOm(String tijd) =>
      "Termina ${_as(tijd)} (segundo sua máquina)";
  @override
  String hcStartOm(String tijd) =>
      "Começa ${_as(tijd)} (segundo sua máquina)";
  @override
  String hcNaAdvies(String duur) =>
      "Isso é $duur mais tarde do que o recomendado.";
  @override
  String hcVoorAdvies(String duur) =>
      "Isso é $duur antes da dica.";
  @override
  String get hcZoalsAdvies =>
      "É exatamente a dica.";
  @override
  String get hcGeenEindtijd =>
      "Sua máquina ainda não tem horário de fim.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Definir horário de fim ${_paraAs(tijd)}";
  @override
  String hcZetStarttijd(String tijd) =>
      "Definir horário de início ${_paraAs(tijd)}";
  @override
  String get hcBevestigTitel =>
      "Programar a máquina?";
  @override
  String hcBevestigEind(String tijd) =>
      "Sua máquina inicia mais tarde o programa escolhido e termina ${_as(tijd)}.";
  @override
  String hcBevestigStart(String tijd) =>
      "Sua lava-louças inicia o programa escolhido ${_as(tijd)}.";
  @override
  String get hcInstellen =>
      "Programar";
  @override
  String get hcNietVerbonden =>
      "Sua máquina não está conectada à Home Connect agora.";
  @override
  String get hcBedieningUit =>
      "Ative o controle remoto na máquina.";
  @override
  String get hcStartUit =>
      "Ative o início remoto na máquina. Ele fica ativo por cerca de 24\u00A0horas.";
  @override
  String get hcLokaalBezig =>
      "Alguém está usando os botões da máquina. Tente daqui a pouco.";
  @override
  String get hcNietKlaar =>
      "Sua máquina não está pronta para começar. Ligue-a e feche a porta.";
  @override
  String get hcGeenProgramma =>
      "Escolha primeiro um programa na máquina.";
  @override
  String get hcGelukt =>
      "Pronto. Sua máquina está programada.";
  @override
  String hcFout(String tekst) =>
      "A Home Connect informa: $tekst";
  @override
  String get hcNietBereikbaar =>
      "A Home Connect não está disponível agora. Tente mais tarde.";
  @override
  String get hcOpnieuwKoppelen =>
      "A conexão não funciona mais. Conecte a Home Connect de novo.";
  @override
  String get hcVernieuw =>
      "Ler de novo";
  @override
  String get hcStaatWacht =>
      "Sua máquina agora está esperando a hora de início.";
  @override
  String get hcStaatDraait =>
      "Sua máquina está funcionando agora.";
  @override
  String get hcGeenStarttijd =>
      "Sua máquina ainda não informa a hora de início. Veja na máquina se a hora está definida.";
  @override
  String get hcNietInAccount =>
      "Esta máquina não está mais na sua conta da Home Connect.";
  @override
  String hcVoegEerstToe(String machines) =>
      "Na Home Connect: $machines. Adicione-os primeiro aos seus aparelhos no app.";
  @override
  String get hcOpslagSlot =>
      "Não dá para ler agora o armazenamento seguro do celular. Desbloqueie o celular e tente de novo.";
  @override
  String get hcOntkoppelTitel =>
      "Desconectar?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: sua lavadora, secadora ou lava-louças (só versão de teste)";
  @override
  String get onlineStuurtHomeConnect =>
      "Enviado: sua chave da Home Connect, e o horário quando você o define.";
  @override
  String liveOver(String kw) =>
      "Agora sobram $kw\u00A0kW: bom momento para ligar alguma coisa.";
  @override
  String liveVanNet(String kw) =>
      "Agora você está puxando $kw\u00A0kW da rede.";
  @override
  String livePanelen(String kw) =>
      "Os painéis estão gerando $kw\u00A0kW agora.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Seu carro está carregando a $kw\u00A0kW agora.";
  @override
  String liveAutosLaden(String kw) =>
      "Seus carros estão carregando juntos a $kw\u00A0kW agora.";
  @override
  String get liveAutoDuurUur =>
      "Esse carregamento vem agora da rede, em uma hora cara.";
  @override
  String get liveWachtAlsHetKan =>
      "Agora seus painéis estão produzindo muito menos do que o previsto. Espere, se puder.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Medido agora: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "A bateria está com ${percent(pct)}.";
  @override
  String get liveBatterijVol =>
      "Bateria cheia: o que você ligar agora vem do sol.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Gráficos";
  @override
  String get grafiekStroom =>
      "Energia";
  @override
  String get grafiekGisteren =>
      "Ontem";
  @override
  String get grafiekZon =>
      "Sol, medido";
  @override
  String get grafiekZonVerwacht =>
      "Sol, previsto";
  @override
  String get grafiekVanNet =>
      "Da rede";
  @override
  String get grafiekNaarNet =>
      "Para a rede";
  @override
  String get grafiekHuis =>
      "Casa";
  @override
  String get grafiekHuisUitleg =>
      "A casa é calculada: rede mais sol mais bateria.";
  @override
  String get grafiekBesteUren =>
      "Melhores horas";
  @override
  String get grafiekPrijzen =>
      "Preços da energia";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Mais alto é mais caro. Você vê os valores quando informa seu próprio preço por kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Abaixo da linha, o preço fica abaixo de zero.";
  @override
  String get grafiekBatterij =>
      "Bateria";
  @override
  String get grafiekApparaten =>
      "Aparelhos";
  @override
  String get grafiekAuto =>
      "Recarga do carro";
  @override
  String get grafiekWarmtepomp =>
      "Bomba de calor";
  @override
  String get grafiekPerDag =>
      "Por dia";
  @override
  String get grafiek7Dagen =>
      "7 dias";
  @override
  String get grafiek30Dagen =>
      "30 dias";
  @override
  String get grafiekAlleenOpen =>
      "Medido enquanto o app estava aberto.";
  @override
  String get grafiekGeenMeting =>
      "Os gráficos medidos aparecem quando você conecta um medidor, um inversor ou uma bateria.";
  @override
  String get grafiekNogNiets =>
      "Ainda não há nada para mostrar.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Sol: máximo $kw ${_as(tijd)}.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Da rede $vanNet, para a rede $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Bateria agora $nu, mínimo $laag, máximo $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: máximo $kw, hoje $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Sol $zon, da rede $vanNet, para a rede $naarNet.";
  @override
  String get grafiekNu =>
      "Agora";
  @override
  String get grafiekGoedkoopsteUur =>
      "Hora mais barata";
  @override
  String get grafiekDeelsGemeten =>
      "Medido em parte";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct autoconsumido";
  @override
  String get grafiekGemiddeldPerDag =>
      "Média por dia";
  @override
  String get grafiekGemiddeld =>
      "Média";
  @override
  String get grafiekSamenVandaag =>
      "Total hoje";
  @override
  String get grafiekTotNu =>
      "Até agora";
  @override
  String get grafiekNietGemeten =>
      "Não medido";
  @override
  String get grafiekToonTabel =>
      "Ver como tabela";
  @override
  String get grafiekVerbergTabel =>
      "Ocultar tabela";
  @override
  String get grafiekKTijd =>
      "Horário";
  @override
  String get grafiekKDag =>
      "Dia";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Medido pelo seu $bron ${_as(tijd)}";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Enquanto houver compensação de energia, o horário não economiza dinheiro."
        : "Enquanto houver compensação de energia, usar a energia em casa só vale os custos de injeção: ${approx(kosten)} por kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu A partir de $vanaf, usar a energia em casa vale ${approx(later)} por kWh a mais do que injetar na rede.";
  }
  @override
  String opDag(int weekday) => const ['na segunda-feira', 'na terça-feira', 'na quarta-feira', 'na quinta-feira', 'na sexta-feira', 'no sábado', 'no domingo'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Seu celular está bloqueando as notificações do SunMoment.";
  @override
  String get betalingNogVerwerkt => "Seu pagamento ainda está sendo processado. Isso pode levar um tempinho.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Você não precisa pagar de novo. Mais tarde, toque em “$opnieuwKijken”.";
  @override
  String get opnieuwKijken => "Verificar de novo";
  @override
  String get winkelBezig => "Processando, um momento…";
  @override
  String get terugbetaaldTekst => "A versão completa está desligada: a loja não mostra mais a sua compra. Isso acontece depois de um reembolso ou quando a loja está conectada com outra conta.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Hoje o horário não importa mais.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Barato amanhã: $venster.";
  @override
  String get geenWeerbericht => "Sem previsão";
  @override
  String get geenWeerberichtTekst => "Quando voltar a funcionar, você vê o seu momento.";
  @override
  String get meldTochThuistijd => "Avisar mesmo assim, no horário de casa";
  @override
  String meldingenTijdThuis(String plaats) => "As notificações chegam no horário de $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "A partir de amanhã, sua bateria fica apertada. Melhor lavar a roupa hoje." : "A partir de amanhã, sua bateria fica apertada.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "A partir de amanhã: $woord até ${weekdagLang(weekday)}, inclusive.";
  @override
  String get zonKomtNietOp => "Nestes dias o sol não nasce aqui.";
  @override
  String get gebruikGoedkopeUren => "Aproveite os horários mais baratos.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Espere até amanhã." : "Espere até ${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Precisa ser hoje? $venster." : "Precisa ser amanhã? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen dias grátis; depois, um único pagamento se você quiser.";
  @override
  String get kiesEerstPlaats => "Escolha primeiro sua cidade.";
  @override
  String get kiesPlaatsUitLijst => "Toque na sua cidade na lista.";
  @override
  String get zonVoorbijVandaag => "O sol de hoje acabou.";
  @override
  String get zonnigsteUrenVoorbij => "As horas de mais sol de hoje já passaram.";
  @override
  String nogGratis(int days) => _plural(days, one: 'Falta $days dia grátis', other: 'Faltam $days dias grátis');
  @override
  String get weerKort => "Tempo: serviço meteorológico alemão (DWD)";
  @override
  String get prijsRedenMinstDuur => "O momento mais barato que se encaixa.";
  @override
  String get jaMeldHetMe => "Sim, me avise";
  @override
  String get eenPrijsAnders =>
      "Outro contrato? Altere aqui.";
  @override
  String get alElders => "Já usa o SunMoment em outro lugar?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Menos caro";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Você tem esta tarifa: $naam? Mais barato: $uren.";
  @override
  String get landVraagDureUren =>
      "A energia custa mais para você em horários fixos?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Amanhã, menos sol.";
  @override
  String get rekenhulpTitel => "Quanto vale sua própria energia?";
  @override
  String get rekenhulpUitleg => "Informe quanto custa um kWh da rede e quanto você recebe por um kWh que injeta. Assim você vê quanto vale um kWh do seu próprio telhado.";
  @override
  String get zelfGebruikGeenWinst => "Com a sua tarifa, consumir a própria energia não economiza dinheiro. O horário não importa.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Aqui a sua energia solar rende mais se você a injetar na rede. Por isso os seus aparelhos ficam nos horários mais baratos, não no sol.";
  @override
  String get boilerOpPrijs =>
      "Boiler: deixe ele aquecer nos horários mais baratos, não no sol. A sua energia solar rende mais se você a injetar na rede.";
  @override
  String get zonGelijkPrijsTelt =>
      "Aqui a sua energia solar rende pelo menos o mesmo se você a injetar na rede. Por isso os seus aparelhos ficam nos horários mais baratos, não no sol.";
  @override
  String get boilerOpPrijsGelijk =>
      "Boiler: deixe ele aquecer nos horários mais baratos, não no sol. A sua energia solar rende pelo menos o mesmo se você a injetar na rede.";
  @override
  String get zonAllesVerkocht =>
      "Toda a sua energia solar é vendida. O que você usa em casa vem da rede. O horário não importa para a sua conta.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Aqui a energia que você injeta na rede rende mais do que custa a da rede. Prefira ligar os seus aparelhos quando o sol não está nos seus painéis, por exemplo depois do pôr do sol${rond == null ? '' : ' (por volta ${_das(rond)})'}.";
  @override
  String get widgetNaZonsondergang => 'De preferência depois do pôr do sol';
  @override
  String autoMorgenZon(String kwh) =>
      "Amanhã o seu telhado dá ao carro cerca de $kwh\u00A0kWh. Hoje à noite, carregue só o que você precisa amanhã de manhã.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "bicicleta elétrica", 'laptop' => "notebook", 'phone' => "celular ou power bank", 'tools' => "baterias de ferramentas", 'mower' => "robô cortador de grama", _ => id };
  @override
  String get kleineApparatenVraag => "O que você gosta de carregar com energia solar?";
  @override
  String get kleineApparatenUitleg => "O Hoje mostra então quando seus painéis dão o suficiente. A potência de cada carregador é uma estimativa.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "${_dasCap(van)} ${_as(tot)} seus painéis dão o suficiente para: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Kit de varanda";
  @override
  String get salderenKlopt => "Está certo";
  @override
  String get salderenAnders => "No meu caso é diferente";
  @override
  String get salderenToch => "Quer mesmo assim usar o seu próprio sol?";
  @override
  String get salderenDagzinAan => "Mostrar o melhor momento";
  @override
  String get huisgenootVraag => "Mora com mais alguém? Conecte quem mora com você: vocês dois veem o que já está ligado.";
  @override
  String get autoThuisVraag => "Quando o carro fica em casa durante o dia?";
  @override
  String get autoAlleenWeekend => "Só no fim de semana";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Pouco sol hoje. Espere até $dag." : "Pouco sol amanhã. Espere até $dag.";
  @override
  String batterijNietGerekend(String waar) => "Calculado sem bateria residencial. Você tem uma? Adicione em $waar.";
  @override
  String salderenZin(String plaats) =>
      "Em $plaats você costuma ter compensação de energia: o que você injeta é descontado do que consome. O horário então muda pouco na sua conta.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Quando você quer ser avisado?';
  @override
  String get wanneerOchtend => 'De manhã';
  @override
  String get wanneerAvond => 'Na noite anterior';
  @override
  String get wanneerMoment => 'Na hora certa';
  @override
  String get wanneerAllebei => 'De manhã e na noite anterior';
  @override
  String get wanneerMomentUitleg => 'A notificação chega quando o aparelho deve ser ligado.';
  @override
  String get kanaalDag => 'Notificação do dia';
  @override
  String get kanaalDagUitleg => 'O melhor momento para os seus aparelhos';
  @override
  String get stilVraag => 'O app ficou em silêncio porque você não olhou. Você estava fora?';
  @override
  String get stilTerug => 'Sim, voltei';
  @override
  String get stilGeen => 'Prefiro sem notificações';
  @override
  String get ietsAnders => 'Outra coisa?';
  @override
  String get balkonsetTelt => 'Um kit solar de varanda também conta.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Pouco sol hoje. Barato: $venster.' : 'Pouco sol amanhã. Barato: $venster.';
  @override
  String get proefVoorbijGrijs => 'Seu período de teste terminou. Hoje você não perde nada: há pouco sol.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Sol $window.';
  @override
  String redenWisselend(String window) => 'Sol e nuvens: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Vai programar mais tarde? Escolha a opção que faz a máquina começar por volta ${_das(tijd)}.';
  @override
  String laatRondStarten(String tijd) => 'Programe para começar por volta ${_das(tijd)}';
  @override
  String get timerWeetNietUitleg =>
      'Você não sabe qual timer sua máquina tem. O app informa a hora em que ela deve começar.';
  @override
  String regelTimerAanname(String uren) =>
      'O app considera um timer que vai no máximo até $uren.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Mais';
  @override
  String get grpPlaatsPanelen => 'Local e painéis';
  @override
  String get grpMeldingenThuis => 'Notificações e casa';
  @override
  String get tipsTitel => 'Dicas';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Aqui você recebe pela sua energia solar mais do que custa a energia da rede. Usá-la em casa então não dá dinheiro. Por isso o app não mostra um valor.';
  @override
  String get maandBlokken =>
      'Aqui o seu preço depende de quanta energia você usa por mês, não da hora.';
  @override
  String get gratisTot24Kwh =>
      'Nesses horários, no máximo 24\u00A0kWh por dia são grátis. Acima disso você paga a tarifa mais barata dos outros horários. Confira no seu contrato.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Você ainda tem compensação de energia até $jaar. Até lá, o horário muda pouco a sua conta. Depois: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Você ainda tem compensação de energia até $jaar. Em “Valor por kWh injetado”, informe quanto o seu fornecedor de energia paga por kWh pela energia que você injeta. Isso conta a partir de $jaar. Não sabe? Deixe o campo vazio.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} usados";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Dos quais $kwh extra graças ao horário";
  @override
  String waaromGebruikt(String kwh) =>
      "Este ciclo usa $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Se ligar agora, funciona totalmente com sol."
      : pct >= 50
          ? "Se ligar agora, funciona principalmente com sol."
          : "Se ligar agora, funciona em parte com sol.";
  @override
  String get faqTitel =>
      "Perguntas frequentes";
  @override
  String get faqNietErbij =>
      "Sua pergunta não está aqui? Envie uma mensagem para nós.";
  @override
  String get faqAlleenEngels =>
      "Por enquanto, estas respostas estão em inglês.";
  @override
  String get aannameThuis =>
      "O app supõe que há alguém em casa durante o dia.";
  @override
  String kloptNietPad(String a, String b) =>
      "Não é assim? Altere em $a → $b.";
  @override
  String get perWeekAanname =>
      "São números habituais; não foi você quem informou. Não é assim? Toque em “$voorstelAanpassen”.";
  @override
  String get perWeekUitleg =>
      "Com estes números, o app escolhe para cada aparelho os dias mais ensolarados da semana. O plano de hoje não muda. Um traço (–) significa: ainda sem número, então sem sugestão semanal para esse aparelho.";
  @override
  String get tijdAanpassen =>
      "Alterar o horário";
  @override
  String get anderMoment =>
      "Ligado em outro horário";
  @override
  String get anderMomentUitleg =>
      "Escolha o horário. O app conta o sol daquele momento.";
  @override
  String dagMeesteZon(String venster) =>
      "Mais sol por volta ${_das(venster)}.";
  @override
  String get dagPlanKomt =>
      "O plano com horários chega na véspera, em “$morgen”.";
  @override
  String get zonKaartWaarom =>
      "Sem painéis, o sol não muda nada na sua conta. O app não sabe se vai chover.";
  @override
  String get plaatsGeenPostcode =>
      "Não dá para buscar por CEP. Digite o nome da sua cidade ou de uma cidade maior por perto.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: em um telhado plano, inclinados em uma estrutura. $dakPlatLiggend: os painéis ficam realmente deitados.";
  @override
  String widgetStart(String tijd) =>
      "início $tijd";
  @override
  String get eenHuisgenoot =>
      "alguém da sua casa";
  @override
  String get terugOpDieTelefoon =>
      "Só dá para desfazer naquele celular.";
  @override
  String get zelfInvullen =>
      "Não, eu mesmo preencho";
  @override
  String get proefAppleVraagt =>
      "Depois, a Apple pede para você confirmar uma compra gratuita. Você não paga nada.";
  @override
  String proefStartIosLater(int dagen) =>
      "No iPhone e no iPad você inicia o teste, com o botão “${proefStartKnop(dagen)}” em $instellingen → $volledigTitel. Nada é cobrado automaticamente.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Escreva para nós em $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Ver a versão completa";
  @override
  String get typJePlaats =>
      "Digite a sua cidade";
  @override
  String get geenGpsRegel =>
      "O app não pede sua localização. É só digitar sua cidade.";
  @override
  String get huisgenootStart =>
      "Alguém da família já usa o SunMoment? Leia ou cole o código";
  @override
  String get huisgenootStartGeen =>
      "Conexão feita. As configurações da sua família ainda não chegaram. Responda às perguntas aqui.";
  @override
  String get huisgenootStartOffline =>
      "Sem internet. Tente de novo mais tarde ou responda às perguntas por conta própria.";
  @override
  String herinnerMeOm(String tijd) =>
      "Me lembrar ${_as(tijd)}";
  @override
  String herinneringGezet(String tijd) =>
      "Você vai receber uma notificação ${_as(tijd)}.";
  @override
  String get gewoneDagLabel =>
      "Não tem previsão do tempo: este é um dia normal desta época do ano.";
  @override
  String get verwachtingTeOud =>
      "Sua última previsão tem mais de três dias, então não é mais usada.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Timer para $uren · termina por volta ${_das(tijd)}";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Timer para $uren · começa por volta ${_das(tijd)}";
  @override
  String get andersMenu =>
      "Outro horário";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Hoje não tem notificação: está certo. Num dia com sol suficiente o app volta a avisar."
          : "Hoje não tem notificação: está certo. O app volta a avisar no primeiro dia com sol suficiente. Previsto: $dag.";
  @override
  String get exportWeetJe =>
      "Sabe quanta energia você injetou na rede no ano passado? Assim o app calcula com mais precisão.";
  @override
  String get invullen =>
      "Preencher";
  @override
  String get welkomKlein =>
      "Sem conta · algumas perguntas curtas";
  @override
  String get instellingenBewaard =>
      "Suas configurações estão salvas.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Por volta desta hora há muito sol nos seus painéis. Assim este ciclo funciona ${bijnaAlles ? 'quase todo' : 'em grande parte'} com a sua própria energia.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Sinto falta de (coloque um x entre os colchetes):\n[ ] preços por hora no meu país\n[ ] carregar a bateria residencial pela rede\n[ ] outra coisa:\n";
  @override
  String get huisNogEenTelefoon =>
      "Conectar outro celular";
  @override
  String get huisWatGedeeld =>
      "O que é compartilhado?";
  @override
  String get huisTelefoonNaam =>
      "Como se chama este celular?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Só a sua família vê este nome. Por exemplo: Ana.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Conectado com: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Ainda falta fazer neste celular";
  @override
  String get nieuweTelefoonUitleg =>
      "Algumas coisas não vão no arquivo. Resolva aqui.";
  @override
  String get nieuweTelefoonHuis =>
      "A sua família estava conectada? Se ainda puder, desconecte primeiro o celular antigo. Depois conecte este celular de novo.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Conectar este celular";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "A partir de ${datumKort(eind)} você recebe menos pela energia que injeta na rede. É aí que este app mais ajuda você.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Hoje' : 'Amanhã'} $venster a energia está muito mais cara que o normal.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Hoje' : 'Amanhã'} o horário faz pouca diferença.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Entre $van e $tot, injetar na rede custa dinheiro para você. Nesse horário, use em casa o máximo que puder.";
  @override
  String get uurWilIk =>
      "Avise que você quer isso";
  @override
  String get contractCheckAuto =>
      "O carro não entra na conta. No seu caso, provavelmente é ele que faz a maior diferença.";
  @override
  String get contractCheckGroot =>
      "A bateria residencial e a bomba de calor não contam. O resultado vale só para a máquina de lavar roupa, a lava-louças e a secadora.";
  @override
  String get tariefStaatOp =>
      "Está na sua fatura anual.";
  @override
  String tariefResultaat(String gap) =>
      "Usar a energia em casa vale agora ${approx(gap)} por kWh a mais do que injetar na rede.";
  @override
  String get exportPerUur =>
      "Recebo um preço diferente a cada hora pelo que injeto na rede";
  @override
  String get exportPerUurUitleg =>
      "O app então calcula hora a hora com o preço de mercado. Ele não conhece taxas nem acréscimos do seu fornecedor: o valor é uma estimativa. Você recebe um preço fixo pelo que injeta na rede? Então deixe isto desligado.";
  @override
  String get uurTerugGeenBedrag =>
      "Você recebe um preço diferente a cada hora pelo que injeta na rede. O app só consegue calcular o valor de hoje, com os preços de hoje e o seu próprio preço por kWh. Por isso você vê aqui kWh e não um valor.";
  @override
  String somUurTerug(String gap) =>
      "Você recebe um preço diferente a cada hora pelo que injeta na rede. O app compara com um horário comum do dia: o seu próprio preço, na média do dia, menos o preço de mercado nas horas de sol, conforme o sol que houver nesse horário. Hoje dá $gap por kWh. O app não conhece as taxas do seu fornecedor pela injeção na rede.";
  @override
  String get tariefKostenHoe =>
      "Como você paga os custos de injeção na rede?";
  @override
  String get tariefKostenPerKwh =>
      "Por kWh";
  @override
  String get tariefKostenVast =>
      "Valor fixo por mês ou por faixa";
  @override
  String get tariefKostenVastUitleg =>
      "Um valor fixo o app não conta por ciclo: uma lavagem com sol não muda esse valor. Injetar menos pode, porém, levar você a uma faixa mais baixa.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "O resto (${approxKwh(kwh)}) vem da rede." : "O resto (${approxKwh(kwh)}): ${_das(from)} ${_as(to)}.";
  @override
  String get autoOp1FaseMeer =>
      "Em 1 fase vem mais do seu telhado.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Carro: ${today ? 'hoje' : 'amanhã'} sobra pouco sol. Precisa carregar mesmo assim? As horas com mais sol são ${_das(from)} ${_as(to)}.";
  @override
  String get ampMinUitleg =>
      "Não dá para baixar a corrente de carga? Escolha então a mesma de cima.";
  @override
  String get autoDeelsNet =>
      "Uma parte vem da rede.";
  @override
  String get autoZelf =>
      "Sim, meu carregador cuida disso sozinho";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Água quente: ajuste o programa de água quente da bomba de calor para $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Escolhido pelo app: em um dia com previsão, a temperatura conta. A partir de 18\u00A0°C o app não conta nada, com geada conta a potência toda e, entre os dois, uma parte.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "O carro está em casa mesmo assim? Então ${_das(from)} ${_as(to)}, a $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Sua bateria: hoje à noite ${approxKwh(kwh)}${ochtend ? ', dá até de manhã' : tot == null ? '' : ', dá até ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "Sua bateria fica cheia por volta ${_das(tijd)}. Depois, seu sol vai para a rede: é o melhor momento para seus aparelhos.";
  @override
  String get accuVangtAlles =>
      "Sua bateria não enche e absorve tudo. Nesse caso, o horário importa pouco.";
  @override
  String accuNietVol(String kwh) =>
      "Sua bateria não enche: seu sol coloca nela ${approxKwh(kwh)}. O que você liga de dia vem direto do seu telhado.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "O carro e o boiler pegam primeiro ${approxKwh(kwh)} de sol. Isso não entra na sua bateria."
          : car
              ? "O carro pega primeiro ${approxKwh(kwh)} de sol. Isso não entra na sua bateria."
              : "O boiler pega primeiro ${approxKwh(kwh)} de sol. Isso não entra na sua bateria.";
  @override
  String get omvormerGrens =>
      "Seu inversor entrega no máximo";
  @override
  String get omvormerGrensUitleg =>
      "Vazio = sem limite. A potência está no inversor ou no app dele.";
  @override
  String omvormerVeelMeer(String panels) =>
      "É muito mais do que seus painéis juntos ($panels). O número está certo? Um erro de digitação conta em todas as previsões.";
  @override
  String omvormerVeelMinder(String panels) =>
      "É muito menos do que seus painéis juntos ($panels). O número está certo? O app nunca conta com mais em um dia de sol.";
  @override
  String get basisVerbruik =>
      "Sua casa gasta sempre cerca de";
  @override
  String leegIsAanname(String v) =>
      "Vazio = $v (escolhido pelo app).";
  @override
  String get avondVerbruik =>
      "Sua casa gasta à noite cerca de";
  @override
  String get boilerVermogen =>
      "Potência do seu boiler";
  @override
  String get ogWegVerbruik =>
      "Quando estou fora, por dia";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Entre $van e $tot seu kit dá ${approx(watt)} a mais do que a casa gasta. Bom momento para: carregar ou um aparelho de até $watt.";
  @override
  String get balkonAllesZelf =>
      "O que seu kit dá hoje, a casa já gasta sozinha (geladeira, roteador). Você não precisa planejar nada.";
  @override
  String get aannamesTitel =>
      "Com o que o app faz as contas?";
  @override
  String get aannameEigen =>
      "Escolhido pelo app";
  @override
  String get aannameZelf =>
      "Preenchido";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Sua casa sem aparelhos: $thuis quando tem alguém em casa, $weg quando não tem ninguém e à noite.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Inversor: sem limite preenchido. O app faz as contas com a potência dos seus painéis." : "Inversor: no máximo $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Da energia dos seus painéis, ${percent(pct)} se perde em cabos, no inversor e na sujeira dos painéis. É o valor padrão do PVGIS (Comissão Europeia).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Boiler: $kw kW, $duur por dia.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Kit de varanda: sem potência preenchida. O app faz as contas com $watt. É o limite para kits de varanda, não a potência do seu próprio kit."
          : "Kit de varanda: no máximo $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Aqui o seu kit pode fornecer no máximo $watts watts no total.";
  @override
  String get stekkerRegelsVerschilt =>
      "Quantos watts são permitidos e se você pode ligá-lo por conta própria varia de país para país.";
  @override
  String get stekkerRegelsKnop =>
      "Ver as regras onde você mora";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Kit de varanda: sem potência preenchida. O app faz as contas com $watt${usual ? ', o tamanho comum' : ''}. Quantos watts são permitidos varia de país para país.";
  @override
  String get aannameBron =>
      "Número com fonte";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Em casa durante o dia: ${overdag == null ? 'varia de dia para dia' : overdag ? 'sim' : 'não'}.${terug == null ? '' : " De volta em casa por volta ${_das(terug)}."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "O app conta uma lavagem da lava-louças como cerca de $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "O app conta uma secagem da secadora como cerca de $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "O link não abriu. O endereço está agora na sua área de transferência.";
  @override
  String get controleTitel =>
      "Como conferir por conta própria";
  @override
  String get controleOpbrengst =>
      "Produção do dia: compare com o app do seu inversor.";
  @override
  String get controleNet =>
      "Menos injeção na rede: veja a leitura do seu medidor.";
  @override
  String get controleBesparing =>
      "Economia: é uma estimativa. Não dá para medir.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'O que você muda aqui é salvo na hora.';
  @override
  String get planVerandertVraag =>
      'Seu plano vai mudar. Continuar?';
  @override
  String get doorgaanKnop =>
      'Continuar';
  @override
  String gewijzigd(String wat) =>
      'Alterado: $wat';
  @override
  String get ongedaanGemaakt =>
      'Desfeito.';
  @override
  String get paneelMinder =>
      'Um painel a menos';
  @override
  String get paneelMeer =>
      'Um painel a mais';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: uma vez a menos por semana';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: uma vez a mais por semana';
  @override
  String get anderDakVraag =>
      'Outro telhado também?';
  @override
  String get anderDakJa =>
      'Sim, outro telhado';
  @override
  String get zelfdePanelen =>
      'Não, os mesmos painéis';
  @override
  String get vorigeInstellingenTerug =>
      'Restaurar as configurações anteriores';
  @override
  String get vorigeInstellingenUitleg =>
      'Você recebe de volta as configurações de antes de copiá-las. Isso é possível por 24 horas.';
  @override
  String get terugzetten =>
      'Restaurar';
  @override
  String get allesWissen =>
      'Apagar tudo e começar de novo';
  @override
  String get nietAllesGewist =>
      'Não foi possível apagar tudo. Tente de novo.';
  @override
  String get allesWissenUitleg =>
      'Suas configurações e sua economia neste celular serão apagadas. Sua compra continua.';
  @override
  String get wissenKnop =>
      'Apagar';
  @override
  String get nlVoorlichting =>
      'informação holandesa ao consumidor';
  @override
  String get woordenlijstTitel =>
      'Glossário';
  @override
  String get paarDagenWeg =>
      'Vou ficar fora alguns dias…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Compensação de energia',
            'A energia que você injeta é descontada da que você tira da rede.'),
        ('Custos de injeção',
            'O que o seu fornecedor cobra pela energia que você injeta na rede.'),
        ('Wp e kWp',
            'Watt-pico: o que um painel solar gera em um teste padrão com sol forte (1000\u00A0W/m², 25\u00A0°C). Ao ar livre costuma ser um pouco menos; em um dia frio e limpo, às vezes mais. 1 kWp são 1000 Wp.'),
        ('Inversor',
            'O aparelho que torna a energia dos seus painéis própria para a casa.'),
        ('Tarifa de capacidade',
            'Você também paga pelo seu consumo mais alto em um momento, não só pelo total.'),
        ('Tarifa dinâmica',
            'O preço da sua energia muda a cada hora ou a cada quarto de hora, com o preço do mercado.'),
        ('Valor por kWh injetado',
            'O que você recebe por cada kWh que injeta na rede.'),
        ('Ciclo',
            'Uma vez que um aparelho funciona, por exemplo uma lavagem.'),
        ('Seu próprio sol',
            'Energia dos seus painéis que você usa na hora em casa.'),
        ('Preço de mercado',
            'O preço da energia no mercado, sem impostos e sem os custos do seu fornecedor.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'O sol voltou';
  @override
  String get meldingenUit => 'As notificações estão desativadas';
  @override
  String get hulpTandwiel =>
      'Aqui, “Configurações” são as configurações do seu celular (a engrenagem), não as do SunMoment.';
  @override
  String get hulpLaatZien =>
      'Não deu certo? Mostre esta tela para alguém que ajude você.';
  @override
  String get hulpAndereTelefoons => 'Outros celulares';
  @override
  String get testNietGezien => 'Não viu?';
  @override
  String get watTeldeMee => 'O que foi contado';
  @override
  String get weggehaald => 'Removido';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} do seu ${balkon ? 'kit solar de varanda' : 'telhado'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} a mais do seu ${balkon ? 'kit solar de varanda' : 'próprio telhado'} graças a este horário";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Este ciclo recebe ${approxKwh(kwh)} do seu ${balkon ? 'kit solar de varanda' : 'telhado'}: ${approxPercent(pct)} do que ele gasta.";
  @override
  String waaromTijdstip(String kwh) =>
      "A diferença, ${approxKwh(kwh)}, é um extra graças ao horário. Conta como economia.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Estes ciclos usam ${approxKwh(kwh)} dos ${withKwh(over)} que sobram.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Previsto ${isToday ? 'hoje' : 'amanhã'}: ${approxKwh(kwh)} do seu kit solar de varanda";
  @override
  String get batterijNietOplost =>
      "O que a sua bateria não resolve: quando está cheia, o resto vai para a rede. Em um dia cinzento ela não enche; aí conta o sol direto. E um ciclo pesado à noite a esvazia antes da madrugada.";
  @override
  String get batterijNetLaden =>
      "O app ainda não calcula a recarga pela rede.";
  @override
  String get batterijNetLadenStand =>
      "Ela carrega pela rede à noite? Então informe de manhã quanto ela tem, em “$accuStandVraag”.";
  @override
  String get accuBruikbaarHulp =>
      "No app da sua bateria, isso costuma se chamar reserva. Reserva de ${percent(10)}? Escolha ${percent(90)}. A capacidade já é a parte utilizável? Escolha ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Mais sobre sua bateria";
  @override
  String get onlineThuisnetwerk =>
      "O app lê seus aparelhos conectados na sua própria rede doméstica, enquanto o app está aberto. Isso não passa pela internet. Por isso não aparece nesta lista.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "bateria" : "bateria ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "vazia";
  @override
  String ogTegelLaagst(int pct) =>
      "mínimo ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "por volta ${_das(tijd)}";
  @override
  String ogRendement(int pct) =>
      "Do que entra na sua bateria, volta cerca de ${percent(pct)}. O número é de um fabricante de baterias de lítio (Tesla Powerwall 3, ficha técnica 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Do que entra na sua bateria de chumbo-ácido, volta cerca de ${percent(pct)}. Esse valor vem de um estudo para o Departamento de Energia dos EUA (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Escolhido pelo app: sem sol, sua casa usa $avondKw\u00A0kW à noite e $nachtKw\u00A0kW de madrugada.${warmtepompKw == null ? '' : " Sua bomba de calor também conta depois do sol: cerca de $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Com a sua bateria residencial conta como economia o que a sua casa tira a menos da rede em comparação com o mesmo ciclo em um horário comum (início entre $van e $tot). O app calcula isso a cada meia hora, com a sua bateria.";
  @override
  String get geldBatterijOnbekend =>
      "Você tem uma bateria residencial, mas o app não sabe o tamanho. Por isso não há valor aqui. Informe o tamanho em $instellingen → $grpPlaatsPanelen → $grpDak; assim o app calcula com a sua bateria.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Não precisa";
  @override
  String timerZetVanaf(String tijd) =>
      "Programe o timer a partir ${_das(tijd)}.";
  @override
  String nuNietsMelding(String tijd) =>
      "Agora você não precisa fazer nada. ${_asCap(tijd)} você recebe uma notificação.";
  @override
  String get landGewijzigdPrijzen =>
      "País alterado. Seus preços foram apagados.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Esta tradução ainda não foi revisada. Viu um erro? Avise-nos.';
  @override
  String get nogNietNagekeken => 'ainda não revisada';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Com tudo incluído, você paga então em média $prijs por kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Com tudo incluído, você recebe dinheiro: em média $prijs por kWh.";
  @override
  String get autoNaApparaten =>
      "Comece a carregar quando os outros aparelhos terminarem, não ao mesmo tempo.";
  @override
  String get uurprijsGeenBedrag =>
      "Com preços por hora, um kWh vale algo diferente a cada hora. O app ainda não conhece esses preços para sua região. Por isso você vê kWh e não um valor.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "O seu preço durante o ciclo, com tudo incluído: em média $prijs por kWh. Num horário comum ($van–$tot) nesse dia: em média $gewoon.";
  @override
  String get tipEigenDroger =>
      "Calculado com a sua secadora (veja $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Com painéis, o app planeja com o seu próprio sol: nas horas de sol a sua energia é a mais barata. Nos dias nublados, veja no app do seu fornecedor de energia.";
  @override
  String get uurGeenLeverancier =>
      "Para as horas baratas, veja no app do seu fornecedor de energia.";
  @override
  String get uurKiesZelf =>
      "Escolher eu mesmo as horas baratas";
  @override
  String get salderenGestoptTitel =>
      "A compensação acabou";
  @override
  String get salderenGestoptTekst =>
      "A energia solar que você usa em casa agora vale mais do que a que você injeta na rede. Informe o novo valor e os custos por kWh injetado, e o valor fica certo.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Dias do seu teste em que o app tinha um plano para você: $dagen. Você ainda não marcou nenhum ciclo. Por isso nenhuma economia foi contada.";
  @override
  String get nooitVanzelf =>
      "Você não precisa fazer nada. Nada é cobrado automaticamente, nunca.";
  @override
  String get koopGratisDal =>
      "Continua grátis: os horários mais baratos de hoje.";
  @override
  String koopVia(String winkel) =>
      "Você paga uma única vez, pela $winkel. Nada se renova.";
  @override
  String get proefWinkelWeg =>
      "A App Store não está respondendo agora. Por isso o teste ainda não pode começar. Veja se você tem internet e se sua conta está conectada à App Store.";
  @override
  String get herstelNogNiets =>
      "Nenhuma compra encontrada ainda. Tente de novo em um minuto. Veja também se a conta conectada é a mesma da compra.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Quais aparelhos, e qual timer?";
  @override
  String get toonMijnPlan =>
      "Mostrar meu plano";
  @override
  String get timerKlaarOverUitleg =>
      "Você escolhe em quantas horas o programa termina.";
  @override
  String get timerStartOverUitleg =>
      "Você escolhe em quantas horas o programa começa (início adiado).";
  @override
  String get timerEindtijdUitleg =>
      "Você escolhe o horário em que o programa termina.";
  @override
  String get timerGeenUitleg =>
      "Você liga a máquina. O app diz a que horas.";
  @override
  String get timerHulpKnop =>
      "Como vejo isso na minha máquina?";
  @override
  String get timerHulpTitel =>
      "Como programo o timer?";
  @override
  List<String> get timerHulpStappen => [
        "Encha a máquina e escolha o programa.",
        "Aperte o botão com o reloginho até o número bater com o que o app diz.",
        "Aperte iniciar. A máquina espera e começa sozinha. Depois toque em “$timerGezet” no app.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Como reconhecer: você não consegue escolher menos tempo do que a duração do programa. Se você escolher 3 horas, termina em 3 horas.";
  @override
  String get timerHerkenStartOver =>
      "Como reconhecer: você consegue escolher menos tempo do que a duração do programa, por exemplo 1 hora? Então é este tipo. Se você escolher 3 horas, começa em 3 horas.";
  @override
  String get timerHulpMerk =>
      "Cada marca dá um nome: início adiado, hora de término, termina em. Ficou em dúvida? Veja o manual da sua máquina.";
  @override
  String get zoLaten =>
      "Deixar assim";
  @override
  String get geenMeldingen =>
      "Não, sem notificações";
  @override
  String get meldingenLaterAan =>
      "Você sempre pode ativar em $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Quer uma notificação sobre isso de manhã?";
  @override
  String get plaatsTypHint =>
      "Digite as primeiras letras";
  @override
  String get plaatsNietGevonden =>
      "Sua cidade não está na lista? Escolha a cidade maior mais próxima. Isso já basta.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: hoje à noite não precisa fazer nada. Programe o timer amanhã de manhã.';
  @override
  String get testMeldingKnop => 'Enviar uma notificação de teste';
  @override
  String testMeldingTitel(String titel) => 'Exemplo: $titel';
  @override
  String get testMeldingUitleg =>
      'Isto é um teste: é assim a sua notificação da manhã.';
  @override
  String get testMeldingGestuurd =>
      'Notificação de teste enviada. Não apareceu? Veja em “$hulpMelding”.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Não foi possível enviar a notificação de teste.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Em casa e fora";
  @override
  String get stilleUrenTitel =>
      "Não planejar enquanto você dorme";
  @override
  String stilleUrenTijden(String from, String to) =>
      "${_dasCap(from)} ${_as(to)}.";
  @override
  String get thuisKortIemand =>
      "Alguém em casa de dia";
  @override
  String get thuisKortWeg =>
      "Ninguém em casa de dia";
  @override
  String thuisKortVanaf(String tijd) =>
      "Em casa a partir ${_das(tijd)}";
  @override
  String get thuisKortPerDag =>
      "Diferente por dia da semana";
  @override
  String get stilleUrenAanKort =>
      "não durante o sono";
  @override
  String wegKort(String datum) =>
      "fora até $datum, inclusive";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · injeção $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · injeção $back · custos $cost";
  @override
  String warmtepompKort(String kw) =>
      "Bomba de calor: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "Na Dinamarca o app soma sozinho a tarifa de rede da sua distribuidora para cada hora. Não a coloque aqui.";
  @override
  String get allInNettariefKies =>
      "Na Dinamarca o app soma a tarifa de rede da sua distribuidora para cada hora. Escolha primeiro sua distribuidora em $instellingen → $stroomEnPrijs. Até lá você não vê valores.";
  @override
  String get meldingOplossen =>
      "Resolver";
  @override
  String get batterijVooraf =>
      "Seu celular limita o uso de bateria deste app. Uma notificação pode chegar atrasada ou não chegar. Defina o uso de bateria do app como “Sem restrições”.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Você também pode começar o teste mais tarde, quando o sol voltar.${zon ? ' Até lá, o momento mais ensolarado de hoje continua grátis.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "No seu teste de $dagen dias ainda não foi contado nenhum ciclo nem dica: teve pouco sol.";
  @override
  String proefNietsGeteld(int dagen) =>
      "No seu teste de $dagen dias ainda não foi contado nenhum ciclo nem dica.";
  @override
  String get thuisWisselt =>
      "Muda a cada dia";
  @override
  String get thuisWisseltDagen =>
      "Toque nos dias em que tem alguém em casa durante o dia.";
  @override
  String get thuisWisseltMeer =>
      "Um horário para cada dia você escolhe em $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Melhor não à noite?";
  @override
  String get nieuwTijden =>
      "O app agora escolhe os horários de início com mais precisão. Por isso eles podem ser diferentes dos habituais.";
  @override
  String get nieuwOverdagWeg =>
      "Não há ninguém em casa durante o dia? O app agora diz o que é melhor fazer antes de sair e o que fazer ao chegar em casa.";
  @override
  String get nieuwAutoZon =>
      "O seu carro agora recebe com mais frequência um horário de recarga com o seu próprio sol.";
  @override
  String get nieuwLangApparaat =>
      "Uma bomba da piscina, ou outro aparelho que funciona por horas, agora recebe as horas de mais sol.";
  @override
  String get nieuwTimerStap =>
      "O seu timer avança em etapas de 2 ou 3 horas? Agora você pode informar isso nos seus aparelhos. Assim a dica combina com o timer.";
  @override
  String get nieuwKoppelenZon =>
      "Novo: conecte o medidor, o inversor ou a bateria em casa, normalmente no seu próprio Wi-Fi. Assim o app mostra o que os painéis estão gerando de verdade agora e o que sobra.";
  @override
  String get nieuwKoppelenAccu =>
      "Novo: conecte o inversor ou a bateria, normalmente no seu próprio Wi-Fi. Assim o app mostra quão cheia a bateria está de verdade agora e o que os painéis geram.";
  @override
  String get nieuwKoppelenMeter =>
      "Novo: conecte o medidor inteligente no seu próprio Wi-Fi. Assim o app mostra o que a sua casa está puxando da rede agora. Só leitura, só em casa.";
  @override
  String get nieuwGrafieken =>
      "Novo em “$meerKnop”: $grafiekTitel. Ali você vê o que os aparelhos conectados mediram, também por dia.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Novo em “$meerKnop”: $grafiekTitel. Ali você vê os preços da energia de hoje, e os de amanhã assim que forem conhecidos.";
  @override
  String get nieuwHuisgenoten =>
      "A família agora se conecta com um convite que vale por 10 minutos. Um celular já conectado aprova o novo. Depois vocês também compartilham os aparelhos conectados e o que eles medem.";
  @override
  String get nieuwSleutels =>
      "Novo: as chaves dos aparelhos podem ir no backup, criptografadas com uma frase-senha que só você conhece. Assim você não precisa conectar de novo seus aparelhos em um celular novo.";
  @override
  String get nieuwJapan =>
      "Novo no Japão: o app agora conhece os preços da energia da JEPX para a sua região. Seu preço muda a cada hora? Então escolha “$contractUur”.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Qual é o tamanho da sua bateria residencial?";
  @override
  String get accuWeetNiet =>
      "Não sei";
  @override
  String get accuZonderGrootte =>
      "Sem o tamanho, o app não estima a noite. O tamanho está no app ou no manual da sua bateria.";
  @override
  String get accuHint =>
      "Informe o tamanho e o app estima a noite.";
  @override
  String get accuBruikbaar =>
      "Parte utilizável";
  @override
  String get accuRendement => "Eficiência de carga e descarga (da ficha técnica)";
  @override
  String get accuVermogen =>
      "Carga e descarga, até";
  @override
  String accuStandaard(String v) =>
      "Não sabe? Deixe assim: o app conta então com $v.";
  @override
  String get accuStandVraag =>
      "Quanto ela tem agora?";
  @override
  String accuStand(int pct, String tijd) =>
      "Nível: ${percent(pct)} (${_as(tijd)}). O app conta a partir daí.";
  @override
  String get accuUitlegTitel =>
      "Como o app estima sua bateria";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "O app calcula a cada meia hora.\n\nSua bateria só carrega com o sol que sua casa e os aparelhos planejados não usam, e não mais rápido do que você definiu. Sem sol, ela fornece energia para sua casa: à noite $avondKw\u00A0kW, de madrugada $nachtKw\u00A0kW (escolhido pelo app). Do que entra, volta cerca de ${percent(rt)}. Esse número é de um fabricante (Tesla Powerwall 3, ficha técnica 2023); sua bateria pode ser diferente. Se o app não sabe quanto ela tem, usa a estimativa de ontem ou, se não houver: vazia à meia-noite. Tudo é uma estimativa.";
  @override
  String accuTot(String tijd) =>
      "Dá até cerca ${_das(tijd)}.";
  @override
  String get accuTotOchtend =>
      "Dá até de manhã.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: hoje à noite com sua bateria, a partir ${_das(tijd)}";
  @override
  String accuAuto(String kwh) =>
      "Estimativa: cerca de $kwh\u00A0kWh da sua bateria. O que o carro usa, sua casa não recebe mais à noite.";
  @override
  String accuWhyStartStand(String kwh) =>
      "À meia-noite tinha cerca de $kwh\u00A0kWh: a partir do nível que você informou.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "À meia-noite tinha cerca de $kwh\u00A0kWh: a estimativa de ontem.";
  @override
  String get accuWhyStartLeeg =>
      "Não sabemos quanto ela tinha: supomos que estava vazia à meia-noite.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Sua bateria: $kwh\u00A0kWh, ${percent(pct)} utilizável, carga e descarga até $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Hoje o sol a carrega com cerca de $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Depois do sol, sua casa usa cerca de $kwh\u00A0kWh dela (geladeira, luz).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: cerca de $kwh\u00A0kWh da sua bateria.";
  @override
  String accuOverzicht(String kwh) =>
      "Da sua bateria para seus aparelhos: cerca de $kwh\u00A0kWh de sol próprio (estimativa).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Hoje fica fora do seu plano e das notificações.';
  @override
  String get alGedaanUitleg =>
      'Não conta como economia.';
  @override
  String get alGedaan =>
      'Já feito';
  @override
  String get alGedaanNietGeteld =>
      'Já feito. Não conta como economia.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: hoje não cabe. Você não quer nada planejado entre $van e $tot.'
          : '$naam: amanhã não cabe. Você não quer nada planejado entre $van e $tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: hoje não tem ninguém em casa para ligar.'
          : '$naam: amanhã não vai ter ninguém em casa para ligar.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: hoje não cabe nas horas baratas durante o dia. Ligue quando for melhor para você."
          : "$naam: amanhã não cabe nas horas baratas durante o dia. Ligue quando for melhor para você.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: hoje nenhum horário fora das horas caras.'
          : '$naam: amanhã nenhum horário fora das horas caras.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'Em 3 fases sobra pouco sol hoje: são necessários pelo menos $kw.'
          : 'Em 3 fases sobra pouco sol amanhã: são necessários pelo menos $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'Em 1 fase dá ${_das(van)} ${_as(tot)}, se o carregador ou o carro permitir.';
  @override
  String widgetKlaar(String tijd) =>
      'pronto $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: é o que pode economizar. O que economiza para você aparece em “$overzichtTitel” depois de algumas semanas.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Seu período de teste começou';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Agora o app pode ajudar de verdade. Por isso, seu período de teste grátis de $dagen dias começa hoje. Só queria experimentar? Volte às configurações de antes ($pad) em até ${_plural(proberen, one: '$proberen dia', other: '$proberen dias')} e este período de teste não conta. Isso vale uma vez.';
  @override
  String avondNachtStil(String van, String tot) =>
      'Nada é planejado entre $van e $tot. Por isso, esta notificação não chega: o app não planeja nada à noite.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      'Nada é planejado entre $van e $tot. Esta notificação só chega para uma noite barata fora desses horários.';
  @override
  String get stilleUrenAuto => 'Não vale para o carro: ele carrega sem barulho.';
  @override
  String get autoBoilerWarmtepompTitel => 'Carro, boiler e bomba de calor';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Hoje sua bomba de calor usa sozinha a energia do sol (${approx('$kw\u00A0kW')}). Sobra pouco demais para seus aparelhos.'
          : 'Amanhã sua bomba de calor usa sozinha a energia do sol (${approx('$kw\u00A0kW')}). Sobra pouco demais para seus aparelhos.')
      : 'Sua bomba de calor usa ${approx('$kw\u00A0kW')} do sol durante o dia. Os horários levam isso em conta.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Não atualizado: agora outra casa está em uso.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Esta conexão pertence a “$naam”. O app só compartilha ciclos e configurações enquanto essa casa está em uso.";
  @override
  String get huisAlleenZon =>
      "Só contam os ciclos com sol. Sua família também vê “Já feito”, só hoje. “Hoje não” fica só com você. Também vê a que horas você ligou um aparelho.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Usar as configurações do celular $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Usar as configurações do celular: $name";
  @override
  String get huisgenootVeranderd =>
      "Alguém da família mudou algo. Usar também?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Definido de outro jeito neste celular: $wat. Se usar, isto também é substituído.';
  @override
  String get huisgenootBekijken =>
      "Ver";
  @override
  String get pauzeSamenTitel =>
      "Pausa";
  @override
  String get pauzeSamenUitleg =>
      "Sem notificações por um tempo. Está fora? Então também sem plano e widget. Na última noite, a notificação do dia seguinte chega mesmo assim.";
  @override
  String get pauzeOokPlan =>
      "Também sem plano e widget (estou fora)";
  @override
  String get huisToevoegenNog =>
      "Adicionar outra casa";
  @override
  String get jeGegevens =>
      "Celular novo";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'As regras de cálculo são públicas';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Casas";
  @override
  String get huisToevoegen =>
      "Adicionar uma segunda casa";
  @override
  String get huisToevoegenUitleg =>
      "Por exemplo, uma casa de praia. Cada casa tem seu próprio local, painéis, aparelhos e registro.";
  @override
  String get huisToevoegenKnop =>
      "Adicionar";
  @override
  String get huisNaamDit =>
      "Nome desta casa";
  @override
  String get huisNaamNieuw =>
      "Nome da nova casa";
  @override
  String get huisNaamThuis =>
      "Casa";
  @override
  String get huisNaamVakantie =>
      "Casa de férias";
  @override
  String get huisNieuwStart =>
      "A nova casa começa com as mesmas configurações, sem registro. Depois escolha nas configurações ($grpPlaatsPanelen) o local e os painéis dessa casa.";
  @override
  String huisWisselMislukt(String name) =>
      "Não deu para mudar. Você continua em $name. Tente de novo mais tarde.";
  @override
  String huisWisselVraag(String name) =>
      "Mudar para $name? O app reinicia com as configurações e o registro dessa casa.";
  @override
  String get huisWisselen =>
      "Mudar";
  @override
  String get huisInGebruik =>
      "Em uso";
  @override
  String get huisHernoemen =>
      "Renomear";
  @override
  String get huisVerwijderen =>
      "Remover casa";
  @override
  String huisVerwijderVraag(String name) =>
      "Remover $name? As configurações e o registro dessa casa serão apagados. Não dá para desfazer.";
  @override
  String huisOpties(String naam) =>
      "Opções para $naam";
  @override
  String get huisAppBreed =>
      "Idioma, notificações e sua compra valem para todas as casas. A família fica ligada a uma só casa. Um arquivo para um celular novo contém todas as casas.";
  @override
  String batterijAvond(String kwh) =>
      "Estimativa: depois do sol, sua bateria fornece cerca de $kwh\u00A0kWh para a noite.";
  @override
  String get batterijWhyTitel =>
      "Como estimamos sua bateria";
  @override
  String get batterijWhyRendement =>
      "Do sol que entra, sai cerca de 89%: uma parte se perde ao carregar, outra ao descarregar. Esse número é de um fabricante (Tesla Powerwall 3, ficha técnica de 2023). Sua bateria pode ser diferente.";
  @override
  String get batterijWhyOnzeker =>
      "É uma estimativa: o sol, seu consumo real e o nível da bateria podem ser diferentes.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Bomba da piscina";
  @override
  String get ogGeneratorKnop =>
      "Gerador";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Vou deixar o gerador ligado por $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Por quanto tempo?";
  @override
  String get ogGeneratorKw =>
      "Quantos kW vão para a bateria?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Conta nesse dia como +$kwh\u00A0kWh, no momento em que a bateria está mais vazia. São os seus próprios números.";
  @override
  String ogGenerator(String kwh) =>
      "Gerador: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "Em %";
  @override
  String get ogInVolt =>
      "Em volts";
  @override
  String get ogVoltUitleg =>
      "Meça a tensão quando a bateria estiver há 6 horas sem carregar nem fornecer energia. Por exemplo, de manhã cedo, antes de o sol chegar aos painéis, com o máximo possível desligado. Com consumo, a bateria parece mais vazia do que está. A tabela é da Trojan, para baterias de chumbo-ácido abertas a 25\u00A0°C. Para AGM ou gel é uma estimativa.";
  @override
  String get inAgenda =>
      "Adicionar à agenda";
  @override
  String agendaTitel(String apparaat) =>
      "Ligar: $apparaat";
  @override
  String get agendaMislukt =>
      "Nenhuma agenda encontrada neste celular.";
  @override
  String get csvKnop =>
      "Registro como planilha (CSV)";
  @override
  String get fooiUitleg =>
      "Uma gorjeta ajuda a pagar os servidores da previsão do tempo, dos preços da energia e do compartilhamento com quem mora com você, e os custos do próprio desenvolvimento, como o GitHub. Assim o SunMoment continua sem anúncios e sem conta, e gratuito para quem não pode pagar. A gorjeta é voluntária: você não ganha nada a mais por ela.";
  @override
  String fooiKnop(String prijs) =>
      "Gorjeta $prijs";
  @override
  String get fooiDank =>
      "Obrigado pela sua gorjeta.";
  @override
  String get fooiMinder =>
      "Menos uma";
  @override
  String get fooiMeer =>
      "Mais uma";
  @override
  String get fooiAantal =>
      "Número de gorjetas";
  @override
  String get fooiAantalInPlay =>
      "Mais de uma? Escolha o número na tela de pagamento do Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Seu próprio preço por kWh";
  @override
  String get allInUitleg =>
      "Com preços por hora você paga mais do que o preço de mercado. Digite o que é somado por kWh, como aparece na sua conta ou no contrato: impostos e encargos, e a margem do seu fornecedor, ambos sem IVA. Assim você vê quanto custa cada ciclo, em centavos. Sem esses números você só vê barato e caro. Esvazie os campos para apagar seu preço.";
  @override
  String get allInBelasting =>
      "Impostos e encargos por kWh (sem IVA)";
  @override
  String get allInOpslag =>
      "Margem do fornecedor por kWh (sem IVA)";
  @override
  String get allInBtw =>
      "IVA";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Exemplo: com um preço de mercado de $beurs por kWh, você paga $prijs por kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag com o seu preço";
  @override
  String get vergelijkFormule =>
      "Calcular a média com o seu preço";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Média das $uren horas que o app conhece; cada hora conta igual. Sua conta anual é mais exata: ela conta quando você realmente usou energia.";
  @override
  String get voorproefTitel =>
      "Energia injetada por ano";
  @override
  String get voorproefVeld =>
      "kWh injetados no ano passado (da sua conta anual)";
  @override
  String voorproefTekst(String kwh) =>
      "Você injeta ${approxKwh(kwh)} na rede por ano.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Com $n× por semana com o seu sol, você injeta na rede ${approxKwh(kwh)} a menos por ano. É uma estimativa.";
  @override
  String get voorproefStaffels =>
      "Alguns fornecedores cobram custos de injeção por faixas: acima de certa quantidade de kWh você paga um valor mais alto. Seu próprio fornecedor pode dizer como funciona no seu caso.";
  @override
  String balkonTitel(int watt) =>
      "Quanto dariam $watt W na minha varanda?";
  @override
  String get balkonUitleg =>
      "Só um teste: suas configurações não mudam. O app calcula com painéis solares comuns de 430\u00A0Wp cada. Escolha abaixo a potência do seu kit.";
  @override
  String get balkonRechtop =>
      "Na vertical (no guarda-corpo da varanda)";
  @override
  String get balkonSchuin =>
      "Inclinado (no chão ou numa laje)";
  @override
  String balkonJaar(String kwh) =>
      "Num ano normal, ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Hoje, com o tempo atual: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "É isso que os painéis produzem. Você só economiza no que a casa usa naquele momento; o resto muitas vezes vai para a rede sem compensação.";
  @override
  String get balkonNietOpgeslagen =>
      "É uma estimativa em kWh. Nada foi salvo. O app calcula com uma varanda sem sombra. Se houver sombra, será menos.";
  @override
  String get stroomkaartTitel =>
      "Preço por hora";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Preço por hora. Barato: $goedkoop. Caro: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Com o seu preço: de ${approx(laag)} a ${approx(hoog)} por kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Em casa, dia a dia";
  @override
  String get weekroosterUitleg =>
      "Por exemplo, em casa na segunda e no trabalho na quarta. A secadora e os aparelhos sem timer esperam até ter alguém em casa.";
  @override
  String get weekroosterThuis =>
      "Em casa";
  @override
  String get weekroosterWegWisselt =>
      "Fora, o horário varia";
  @override
  String weekroosterWegTot(String tijd) =>
      "Fora, em casa a partir ${_das(tijd)}";
  @override
  String get weekroosterGelijk =>
      "Igual todo dia";
  @override
  String get huisInstellingenOvernemen =>
      "Usar as configurações da família";
  @override
  String get huisInstellingenVraag =>
      "Usar as configurações da sua família?";
  @override
  String get huisInstellingenUitleg =>
      "Seu local, telhado, aparelhos, timers, contrato e preços, distribuidora e carro passam a ser os do outro celular. Suas notificações, idioma, “$grpThuisWeg”, compra e conexão continuam seus.";
  @override
  String get huisInstellingenKnop =>
      "Usar";
  @override
  String get huisInstellingenKlaar =>
      "Configurações copiadas";
  @override
  String get huisInstellingenFout =>
      "Não deu certo. Tente de novo mais tarde.";
  @override
  String get huisInstellingenDelen =>
      "Sua família também recebe seu local, telhado, aparelhos, timers, contrato, preços e carro, criptografados, para poder usá-los. Isso nunca acontece sozinho. Ela também vê o nome deste celular.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Compartilhar minhas configurações com quem mora comigo";
  @override
  String wegVanTot(String van, String tot) =>
      "Fora de $van a $tot, inclusive";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Você está fora até $tot, inclusive. Até lá, sem plano e sem notificações.${offGrid ? " O app só acompanha a bateria." : ""}";
  @override
  String get wegTerug =>
      "Voltei";
  @override
  String get wegWidget =>
      "Você está fora";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Amanhã você está fora";
  @override
  String get dakPlatLiggend =>
      'Deitado na horizontal (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Telhado plano com leste e oeste? Divida em duas partes';
  @override
  String get warmtepompVraag =>
      'Bomba de calor para aquecimento';
  @override
  String warmtepompKw(String kw) =>
      'De dia no inverno: ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Uma estimativa. No inverno, uma bomba de calor também gasta energia durante o dia. Essa energia vai primeiro para a bomba de calor, então sobra menos sol para os seus aparelhos. Nos dias mais amenos o app conta menos, nos dias quentes nada. Talvez o app da sua bomba de calor mostre quanto ela gasta durante o dia. Não conte aqui a água quente. O app pergunta sobre ela no boiler.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Mais barato hoje à noite: $venster';
  @override
  String get avondmeldingNacht =>
      'Notificação da noite: noite mais barata';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "O que o app envia";
  @override
  String get privacyKopWeer =>
      "Tempo";
  @override
  String get privacyKopHuisgenoten =>
      "Família";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Sem conta. O app não nos envia nada que a gente possa ler.",
        "Só recebemos uma mensagem de feedback se você mandar.",
        "Todas as suas configurações ficam no celular, a não ser que você conecte a sua família. Com uma tarifa dinâmica, o celular também baixa da Bunny.net o arquivo de preços da sua zona de preço.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "O próprio celular pede a previsão (dados de serviços meteorológicos como o alemão DWD). Como em qualquer pedido na internet, a fonte do tempo vê o seu endereço IP.",
        "A sua previsão é feita para o seu próprio local. O celular baixa uma região grande dos nossos arquivos de tempo na Bunny.net e escolhe ele mesmo o seu local. Assim ninguém sabe onde você mora. Como em qualquer pedido na internet, a Bunny.net vê o seu endereço IP, mas não o seu local nem as suas configurações.",
        "A Bright Sky é só uma reserva: se os nossos próprios arquivos de tempo falharem, um celular Android pede o tempo à Bright Sky. A Bright Sky recebe então a sua localização, arredondada para uma área de cerca de 10 km. Não no iPhone nem no iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Só se você conectar a sua família.",
        "Aí a sua lista de qual aparelho você ligou e quando, e as configurações da sua casa (cidade, telhado, aparelhos, contrato), passam criptografadas pelo nosso pequeno script na Bunny.net. Também é enviado qual aparelho você marcou hoje como Já feito. Isso nunca conta como economia.",
        "Nós não conseguimos ler. Alguém da família só adota as suas configurações com um botão, nunca sozinho.",
      ];
  @override
  String get privacyAllesLezen =>
      "Ler tudo";
  @override
  String get beloftesKop =>
      "Promessas que você pode conferir";
  @override
  String get belofteAccount =>
      "Sem conta";
  @override
  String get belofteAccountCheck =>
      "Você não cria conta conosco nem faz login conosco.";
  @override
  String get belofteTracking =>
      "Sem rastreamento";
  @override
  String belofteTrackingCheck(String online) =>
      "Em “$online” você vê os últimos pedidos do app e para onde foram.";
  @override
  String get belofteData =>
      "Seus dados são seus";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: todos os seus dados em um só arquivo.";
  @override
  String get belofteSom =>
      "Cada economia tem a sua conta";
  @override
  String get belofteSomCheck =>
      "Toque no (i) ao lado de uma economia.";
  @override
  String get belofteOnafhankelijk =>
      "Independente";
  @override
  String get belofteOnafhankelijkCheck =>
      "Sem acordos com empresas de energia. Sem anúncios, sem assinatura.";
  @override
  String get helpVerbeterenTitel =>
      "Ajude a melhorar o SunMoment";
  @override
  String get helpVerbeterenKort =>
      "Envie alguns números que você lê antes";
  @override
  String get helpVerbeterenUitleg =>
      "O SunMoment não tem software de rastreamento. Quer ajudar? Então envie estes números. Você os vê abaixo, exatamente como vão no e-mail. Nada é enviado sozinho: você envia o e-mail e antes pode apagar o que quiser.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'aprox.\u00A0';
  @override
  String percent(Object n) => '$n%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Tudo é grátis para você";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Você não tem painéis solares e paga o mesmo preço o dia todo. Então não há nada a desbloquear: tudo no app continua grátis. Se você adicionar painéis, horários mais baratos ou preços por hora, pode iniciar aqui o teste grátis de $dagen dias quando quiser."
      : "Você não tem painéis solares e paga o mesmo preço o dia todo. Então não há nada a desbloquear: tudo no app continua grátis. Se você adicionar painéis, horários mais baratos ou preços por hora, o teste grátis de $dagen dias começa nesse momento.";
  @override
  String get koopMens =>
      "Sua compra paga as previsões do tempo e mantém o app sem anúncios e sem conta SunMoment.";
  @override
  String get vergelijkEenUitleg =>
      "Você paga o mesmo preço o dia todo. Um contrato com horários mais baratos economizaria dinheiro? Digite os preços de uma oferta que você encontrou.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Seu preço agora: $prijs por kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Preço nos horários mais baratos, tudo incluído";
  @override
  String get vergelijkDuur =>
      "Preço nos horários mais caros, tudo incluído";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Primeiro digite seu próprio preço por kWh. Depois o app pode comparar.";
  @override
  String get vergelijkEenAltijd =>
      "Com esses preços, seu próprio preço é sempre mais barato.";
  @override
  String get vergelijkUrenAltijd =>
      "Com esses preços, um contrato com horas baratas é sempre mais barato. Até o preço nos horários mais caros é menor que o seu próprio preço.";
  @override
  String vergelijkDrempel(int procent) =>
      "Os horários mais baratos só economizam se você usar mais de ${percent(procent)} da sua energia neles.";
  @override
  String get vergelijkUurUitleg =>
      "Você tem um contrato com preços por hora. Compare o que você pagou em média com um preço fixo.";
  @override
  String get vergelijkGemiddeld =>
      "Pago em média por kWh, tudo incluído (da sua conta)";
  @override
  String get vergelijkVast =>
      "Preço fixo para comparar, tudo incluído";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Com preços por hora você pagou cerca de $verschil a menos por kWh do que com este preço fixo.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Este preço fixo é cerca de $verschil por kWh mais baixo do que você pagou com preços por hora.";
  @override
  String get vergelijkGelijk =>
      "Com esses preços custa mais ou menos o mesmo.";
  @override
  String get vergelijkZonderPrijzen =>
      "Preencha os dois preços acima e o app compara.";
  @override
  String get vergelijkGrens =>
      "Aqui só conta o preço por kWh. Taxas fixas mensais e descontos não entram; compare-os por conta própria. O app não cita fornecedores.";
  @override
  String get prijzenVeranderdTitel =>
      "Seus preços mudaram?";
  @override
  String get prijzenVeranderdTekst =>
      "Os preços podem mudar, por exemplo num novo ano ou com um novo contrato. Dê uma olhada na sua última conta. Com os preços certos, os valores no app ficam certos.";
  @override
  String get prijzenNakijken =>
      "Conferir preços";
  @override
  String get prijzenKloppen =>
      "Continuam certos";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Regras e valores do seu país conferidos pela última vez em ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Energia e preço';
  @override
  String get zonnepanelenGeen =>
      'Painéis solares: nenhum';
  @override
  String get geenAuto =>
      'Sem carro';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Carro: $phases fase, $amps\u00A0A', other: 'Carro: $phases fases, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 carros';
  @override
  String get kwhPerBeurtVraag =>
      'Quanta energia gasta um ciclo?';
  @override
  String kwhStandaard(String v) =>
      'Não sabe? Deixe em $v.';
  @override
  String get drogerSoortVraag =>
      'Que tipo de secadora você tem?';
  @override
  String get drogerCondens =>
      'Secadora de condensação ou de exaustão';
  @override
  String get drogerWarmtepomp =>
      'Secadora com bomba de calor';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Uma secadora com bomba de calor gasta bem menos energia. Contamos com cerca de $kwh por ciclo. É uma estimativa: se você souber o valor exato, mude abaixo.';
  @override
  String get stilleUrenUitleg =>
      'O app não planeja nenhum ciclo nesses horários, mesmo que a energia esteja mais barata. Útil se você tem vizinhos.';
  @override
  String get stilleUrenVan =>
      'De';
  @override
  String get wakkerUrenTitel =>
      'Em que horas você não dorme?';
  @override
  String get stilleUren2Titel =>
      'Também um descanso durante o dia';
  @override
  String get stilleUrenTot =>
      'Até';
  @override
  String get resetTitel =>
      'Uma configuração foi redefinida';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Ao abrir, o app não conseguiu ler uma configuração. Ela voltou a ser como no começo. Veja nas Configurações se está tudo certo.' : 'Ao abrir, o app não conseguiu ler uma configuração em “$groep”. Ela voltou a ser como no começo. Veja ali nas Configurações se está tudo certo.';
  // r4-c
  @override
  String get crashKaartTitel => 'Algo deu errado';
  @override
  String get crashKaartTekst =>
      'Quer enviar um relatório? Primeiro você vê o que ele contém. Nada é enviado sozinho.';
  @override
  String get crashKaartKnop => 'Ver relatório';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Hoje não';
  @override
  String get vandaagNietAlle => 'Todos: hoje não';
  @override
  String get alGedaanNietOpZon => 'Já feito (sem sol)';
  @override
  String get alGedaanTeltNiet => 'Já feito, sem sol. Não conta como economia.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: hoje não ou já feito';
  @override
  String drogerMorgen(String tijd) => 'Amanhã ${_as(tijd)} a secadora cabe no sol.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'No inverno: no domingo à noite, o melhor dia da semana para lavar roupa, se houver. E em um dia de sol, uma notificação de manhã.';
  @override
  String get meldingAvondSub =>
      'Na noite antes de um dia de sol: o que deixar pronto para amanhã.';
  @override
  String meldingGemist(int n) =>
      'A notificação da manhã não chegou ${_plural(n, one: 'uma vez', other: '$n vezes')} nos últimos dias. Muitas vezes o celular para o app para economizar bateria.';
  @override
  String get balkUitlegKnop => 'O que as barras significam?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Sol e temperatura';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Hoje, mais sol entre $from e $to.'
          : 'Amanhã, mais sol entre $from e $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Hoje, pouco sol.' : 'Amanhã, pouco sol.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Até $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'até $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Vai estender a roupa no varal? O sol e o calor ajudam. O app não sabe se vai chover.';
  @override
  String somInJaar(int jaar, String som) => 'Em $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Seus dados em um só arquivo';
  @override
  String get verhuisUitleg =>
      'Coloque suas configurações e seu registro em um só arquivo. Envie para o seu próprio e-mail ou para a sua nuvem. Depois abra aqui no celular novo. O arquivo também é uma cópia dos seus dados que você pode ler.\n\nO arquivo tem a sua cidade: guarde só para você. A chave da sua família não está nele: conecte o celular novo de novo. Sua compra volta com “$herstelKnop” em $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Criar e compartilhar arquivo';
  @override
  String get verhuisOpenen =>
      'Abrir arquivo';
  @override
  String get verhuisVervangVraag =>
      'Transferir os dados?';
  @override
  String get verhuisOverzetten =>
      'Transferir';
  @override
  String get verhuisKlaar =>
      'Pronto: seus dados agora estão neste celular.';
  @override
  String get verhuisFoutGeenBestand =>
      'Este não é um arquivo do SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Este arquivo vem de uma versão mais nova do SunMoment. Atualize o app primeiro.';
  @override
  String get verhuisFoutKapot =>
      'Este arquivo está danificado. Escolha outro arquivo do SunMoment, como um backup mais antigo, ou crie um arquivo novo.';
  @override
  String get verhuisGeenDeelscherm =>
      'Compartilhar não funciona neste celular.';
  @override
  String get verhuisHuizenOntbreken =>
      "Atenção: só a casa em uso está neste arquivo.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: meus dados';
  @override
  String get verhuisNotitie =>
      'Suas configurações e seu registro do SunMoment. Abra o SunMoment no celular novo e toque em “$alElders → $verhuisStart” na primeira tela. Ou depois: $instellingen → $grpApp → $jeGegevens. Ele tem a sua cidade: guarde só para você.';
  @override
  String get verhuisStart =>
      'Celular novo ou backup? Recupere seus dados';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Sombra no painel da varanda?'
      : 'Sombra no telhado?';
  @override
  String get schaduwUitleg =>
      'Tem uma árvore ou uma casa na frente do sol? Escolha até que horas ou a partir de que horas seus painéis ficam na sombra. Nessas horas o app só conta a luz do céu, não o sol direto. A sombra muda com as estações, então isto é uma estimativa.';
  @override
  String get schaduwTot =>
      'Sombra até cerca de';
  @override
  String get schaduwVanaf =>
      'Sombra a partir de';
  @override
  String get schaduwGeen =>
      'Nenhuma';
  @override
  String ampSpoken(int amps) => _plural(amps, one: '$amps ampere', other: '$amps amperes');
  @override
  String kwhSpoken(int kwh) => _plural(kwh, one: '$kwh quilowatt-hora', other: '$kwh quilowatts-hora');
  @override
  String get autoKlaarVraag =>
      'A que horas o carro precisa estar carregado?';
  @override
  String get autoKwhVraag =>
      'Quanto você costuma carregar?';
  @override
  String get autoKwhUitleg =>
      'Aproximadamente quantos kWh uma recarga comum adiciona à bateria. Muitos carros e carregadores mostram isso depois de carregar. Se não souber, o app mostra todo o período barato.';
  @override
  String get autoKwhWeetNiet =>
      'Não sei';
  @override
  String get autoKwhAnders =>
      "Outra quantidade";
  @override
  String get autoZelfZetten =>
      'O app não começa a carregar sozinho. Coloque este horário no app do carro ou no carregador.';
  @override
  String get autoTijdMaaktNietUit =>
      "Carro: os preços quase não mudam de uma hora para outra. O horário (quase) não muda sua conta.";
  @override
  String get autoPrijzenNogNiet =>
      "Carro: os preços por hora até o horário em que o carro precisa estar carregado ainda não saíram. Costumam sair ao longo da tarde ou da noite.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'As configurações e o registro deste celular serão trocados pelos do arquivo.'
      : 'As configurações e o registro deste celular serão trocados pelos do arquivo de ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'As pessoas da sua casa vão perceber: os ciclos deste celular serão substituídos.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Só a casa $naam é substituída. As suas outras casas ficam como estão.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "As outras casas do arquivo não são adicionadas: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "As outras casas do arquivo são adicionadas: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Carro: carregue ${_das(from)} ${_as(to)}. É quando a energia é mais barata.'
          : 'Carro: carregue ${_das(from)} ${_as(to)} ($kwh\u00A0kWh). É quando a energia é mais barata.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Carro: até ${_as(to)} a energia é igualmente barata a qualquer hora. Carregue quando for melhor para você.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Carro: carregue ${_das(from)} ${_as(to)} ($kwh\u00A0kWh). As horas baratas sozinhas não bastam para isso.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Carro: ${_ateAs(to)} não dá tempo para $kwh\u00A0kWh. Carregue ${_das(from)} ${_as(to)}.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Nesse tempo cabem cerca de $fits\u00A0kWh. Quer mais? Em $waar, coloque mais tarde o horário em que o carro precisa estar carregado.';
  // top10-c
  @override
  String get feedbackZin =>
      'Esta frase está errada';
  @override
  String get feedbackZinUitleg =>
      'Tem alguma frase no app que está errada ou soa estranha? Copie abaixo e escreva como ficaria melhor. Seu idioma e os nomes das últimas telas vão junto; você os vê abaixo.';
  @override
  String get feedbackZinSjabloon =>
      'A frase no app:\n\nFica melhor assim:\n';
  @override
  String get maandDelenTip =>
      'Compartilhar como imagem';
  @override
  String get deelPlaatjeUitleg =>
      'Esta é a imagem que você compartilha. Ela não mostra nome nem cidade.';
  @override
  String get deelOpPlay =>
      'SunMoment · no Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · na App Store';
  @override
  String get weerdataKortZonder =>
      'Tempo: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'A partir de ${weekdagLang(weekday)} sua bateria fica apertada.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'A partir de ${weekdagLang(weekday)} sua bateria fica apertada. Melhor dia antes disso: ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'Um kWh custa então $at; num horário comum, $normal. Não é mais barato, então o app não conta economia aqui.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Inverno: pouco sol';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Seu kit solar de varanda recebe pouco sol até mais ou menos ${maandNaam(maand)}. Num dia de sol, você ainda vê aqui o melhor momento.'
      : 'Seus painéis recebem pouco sol até mais ou menos ${maandNaam(maand)}. Num dia de sol, você ainda vê aqui o melhor momento.';
  @override
  String netTip(String van, String tot) =>
      "Bom para a rede: entre $van e $tot, use o mínimo de energia que puder. Luz, TV e notebook não são problema.";
  @override
  String get netTipBron =>
      'Fonte: governo da Holanda (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Abre no seu navegador';
  @override
  String get nieuwTitel =>
      'Novidades';
  @override
  String get nieuwTekst =>
      "Agora você pode conectar o medidor, o inversor ou a bateria em casa, normalmente no seu próprio Wi-Fi. Assim você vê o que está acontecendo de verdade agora, também em gráficos em “$meerKnop”.";
  @override
  String get onlineTitel =>
      'O que o app fez na internet?';
  @override
  String get onlineUitleg =>
      'As últimas 50 vezes que o app baixou ou enviou algo pela internet. Esta lista fica no seu celular. Aparece “Falhou”? É normal se você ficou um tempo sem internet. O app tenta de novo mais tarde. Bunny.net e Bright Sky são os servidores de onde o app baixa o tempo e os preços. Não estão nesta lista: compras, gorjetas e avaliações. O celular cuida disso sozinho com o Google Play ou a App Store.';
  @override
  String get onlineLeeg =>
      'Nada ainda.';
  @override
  String get onlineWissen =>
      "Limpar a lista";
  @override
  String get onlineVaakGelezen =>
      "O que o app lê na internet a cada minuto, como um aparelho pela internet, aparece aqui só nas últimas 10 vezes.";
  @override
  String get onlineWeerBestanden =>
      'Tempo (arquivos de tempo próprios, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Tempo (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Preços de energia (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Tarifa de rede (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Enviado: uma área grande ao redor da sua cidade (mais ou menos do tamanho de um país). Não onde você mora.';
  @override
  String get onlineStuurtPlaats =>
      'Enviado: sua cidade, arredondada para cerca de 10\u00A0km, e a data';
  @override
  String get onlineStuurtZone =>
      'Enviado: sua zona de preço e a data';
  @override
  String get onlineStuurtNetbedrijf =>
      'Enviado: sua distribuidora';
  @override
  String get onlineStuurtNiets =>
      'Enviado: nada sobre você';
  @override
  String get onlineStuurtHuis =>
      'Enviado: um código aleatório da sua casa e outro deste celular (não o seu número de telefone), e um número de verificação. O resto vai criptografado.';
  @override
  String get onlineGelukt =>
      'Concluído';
  @override
  String get onlineNietNieuw =>
      'Concluído, nada novo';
  @override
  String get onlineMislukt =>
      'Falhou';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Custos de injeção por kWh';
  @override
  String get tariefKostenVraag =>
      'Quanto você paga por kWh que injeta na rede? Se não paga nada, deixe em branco.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'É mais do que o seu preço da energia. Você quis dizer $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Enquanto você tiver compensação de energia, cada kWh dos seus painéis que você usa em casa economiza os custos de injeção: cerca de $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Enquanto você tiver compensação de energia, escolher o horário economiza pouco. Você paga custos de injeção? Informe em “Seu preço da energia”.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Com a sua tarifa, cada kWh dos seus painéis que você usa em casa economiza agora $now (custos de injeção), e a partir de $fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Com sua tarifa: comprar energia custa $prijs por kWh, injetar na rede rende $terug e custa $kosten. Cada kWh dos seus painéis que você usa em casa economiza, então, $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Enquanto você tiver compensação de energia, o que você injeta é descontado do que consome. Mas os custos de injeção são cobrados sobre tudo o que você injeta. Cada kWh dos seus painéis que você usa em casa economiza, então, $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Custos de injeção: o valor que você informou, da sua fatura anual ou tabela de preços.';
  @override
  String get waarom =>
      'Por quê?';
  @override
  String get waaromMoment =>
      'Por que este horário?';
  @override
  String waaromVan(String naam) =>
      '$naam: por que este horário?';
  @override
  String get zoRekenenWe =>
      'Como calculamos';
  @override
  String get bronnenKop =>
      'Fontes';
  @override
  String get weerBronHint => 'Mostra a fonte da previsão do tempo';
  @override
  String get alleBronnen =>
      'Todas as fontes';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'Num horário comum (início entre $van e $tot) é, em média, ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'O app compara horários de início de meia em meia hora e escolhe o início em que o sol cobre melhor os ciclos.';
  @override
  String get regelNaWas =>
      'A secadora só liga quando a lavadora termina.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Já não cabe na parte mais ensolarada do dia. Depois, o sol ainda cobre ${approxPercent(pct)}; a partir de ${percent(min)} o app planeja mesmo assim.';
  @override
  String get regelNaElkaar =>
      'Dois aparelhos nunca esquentam ao mesmo tempo: o próximo começa depois que o anterior esquentou.';
  @override
  String regelTimerPast(String uren) =>
      'Seu timer alcança no máximo $uren à frente; este horário está dentro.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Seu timer alcança no máximo $uren à frente. Por isso você programa a partir ${_das(tijd)}.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Você disse que de dia tem alguém em casa.'
      : 'Você disse que de dia não tem ninguém em casa. Então o timer inicia o ciclo, e a secadora só funciona com alguém em casa.';
  @override
  String regelThuiskomst(String tijd) =>
      'Você chega em casa por volta ${_das(tijd)}: o ciclo acaba bem nessa hora.';
  @override
  String get regelOffGrid =>
      'Off-grid: o app só planeja o que sua bateria e seu inversor aguentam.';
  @override
  String waaromSchatting(String tijd) =>
      'Estimativa pela previsão do tempo ${_das(tijd)}. Quanto mais longe, menos certa.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'No melhor horário, seus painéis dão só ${approxKwh(kwh)} a mais de sol próprio do que num horário comum. Abaixo de $grens\u00A0kWh o app não indica horário.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag uma lavagem pode ter ${approxKwh(kwhDag)} de sol próprio, ${isToday ? 'hoje' : 'amanhã'} ${approxKwh(kwhNu)}. O app só diz “deixe” quando um dia seguinte dá pelo menos $grens\u00A0kWh a mais.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Com sua tarifa: comprar energia custa $prijs por kWh, injetar na rede rende $terug. Cada kWh dos seus painéis que você usa em casa economiza, então, $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Você não informou sua tarifa. O app usa a estimativa para o seu país: um kWh dos seus painéis que você usa em casa economiza $bereik. Usamos o valor mais baixo: $laag.';
  @override
  String get bronSchatting =>
      'Estimativa para o seu país: pesquisa própria da SunMoment sobre preços de energia e compensação da energia injetada (outubro–novembro 2026).';
  @override
  String get somNietGeteld =>
      'Não contado: o resto do seu consumo, nem o que uma bateria residencial faz.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Só contam os ciclos marcados com “$aan” ou “$timer”.';
  @override
  String somBeurten(int n, String kwh) => _plural(n, one: '$n ciclo: no total ${approxKwh(kwh)} de sol próprio a mais.', other: '$n ciclos: no total ${approxKwh(kwh)} de sol próprio a mais.');
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Horário comum ($van–$tot): em média $prijs por kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Seu hábito ($uren): em média $prijs por kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam no horário previsto: em média $prijs por kWh.';
  @override
  String get somPrijzenEigen =>
      'Preços: os que você informou.';
  @override
  String somPrijzenVast(String bron) =>
      'Preços: os preços fixos destes horários ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Hoje" : "Amanhã"} ${_das(van)} ${_as(tot)} o preço pode ficar abaixo de zero. É uma estimativa, então não é certo. O que precisa funcionar de qualquer jeito: nessa hora.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "O preço pode estar abaixo de zero agora, ${_ateAs(tot)}. É uma estimativa, então não é certo. O que precisa funcionar de qualquer jeito: agora.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Entre $van e $tot o preço pode ficar abaixo de zero: injetar na rede pode custar dinheiro para você. Nesse horário, use em casa o máximo que puder.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Preço estimado durante o ciclo: em média $prijs por kWh, provavelmente entre $lo e $hi. Num horário comum ($van–$tot) nesse dia: em média $gewoon. Uma estimativa, não o preço de mercado.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Preço de mercado durante o ciclo: em média $prijs por kWh. Num horário comum ($van–$tot) nesse dia: em média $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Com a tarifa de rede da sua distribuidora, sem impostos nem a margem do fornecedor.'
      : 'Sem impostos, tarifas de rede nem a margem do fornecedor.';
  @override
  String regelWakker(String van, String tot) =>
      'O que você liga na mão, e a secadora, o app só planeja entre $van e $tot.';
  @override
  String get regelGoedkoopst =>
      'O app escolhe o horário mais barato ainda possível.';
  @override
  String get somGoedkoopBeurt =>
      'Em cada ciclo olhamos a diferença de preço: o preço de comparação menos o preço naquele momento. Essa diferença vezes os kWh do ciclo é a sua economia. Contamos com os seus preços do momento em que você marcou.';
  @override
  String get somTip =>
      'Por dica: os kWh da fonte × o seu preço.';
  @override
  String somMetUren(String som) =>
      'Com suas horas baratas: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Com um só preço: $som';
  @override
  String somOpZon(String som) =>
      'Com sol próprio: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Horários baratos e dicas: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Sol: ${approxKwh(zon)}. Consumo fixo: ${approxKwh(vast)}. Ciclos previstos: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Bateria: ${approxKwh(begin)} no início do dia, ${approxKwh(eind)} no fim.';
  @override
  String ogSomKrap(String reserve) =>
      'Apertado significa: a bateria termina o dia abaixo de ${approxKwh(reserve)}, ou esvazia. É quanto o próprio app guarda como reserva.';
  @override
  String get taalLandWijzig => 'Alterar';
  @override
  String get beveiligingMail =>
      'Problema de segurança? Mande um e-mail para a gente.';
  @override
  String get meldingAanzetten => 'Ativar';
  @override
  String get urenOntbreken =>
      'Escolha ainda quais horas são mais baratas. Até lá, o app conta com um só preço.';
  @override
  String urenVerlopen(String naam) =>
      'O app não tem certeza de que os seus horários ($naam) ainda estão certos. Atualize o app ou informe as suas horas baratas. Até lá, o app conta com um só preço.';
  @override
  String get urenKiezen =>
      'Escolher as horas mais baratas';
  @override
  String get uurprijzenNogNiet =>
      "Os preços por hora deste dia ainda não chegaram. Os de amanhã costumam chegar ao longo da tarde ou da noite.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Não há conexão, por isso os preços por hora deste dia não chegaram.";
  @override
  String dektMetZon(int pct) => 'O sol cobre ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} sol';
  @override
  String morgenTijd(String tijd) => 'amanhã $tijd';
  @override
  String startMorgenRond(String tijd) => 'Começa amanhã por volta ${_das(tijd)}';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Sua distribuidora fica no leste da Dinamarca (DK2) e sua cidade no oeste (DK1). O app usa os preços da sua distribuidora.'
      : 'Sua distribuidora fica no oeste da Dinamarca (DK1) e sua cidade no leste (DK2). O app usa os preços da sua distribuidora.';
  @override
  String get teWeinigZonKort =>
      'Seus painéis vão gerar pouca energia para seus aparelhos.';
  @override
  String get huisOnder16 =>
      'Você tem menos de 16 anos? Pergunte primeiro à sua mãe ou ao seu pai.';
  @override
  String get huisQrUitleg =>
      'Estão lado a lado? Leia este código com o outro celular: Tenho um código, depois Ler o código.';
  @override
  String get huisQrLabel =>
      'Código como QR code. Escaneie com o outro celular';
  @override
  String get huisScan =>
      'Ler o código';
  @override
  String get huisScanUitleg =>
      'Aponte a câmera para o QR code do outro celular.';
  @override
  String get huisGeenCamera =>
      'A câmera não funciona aqui. Cole ou digite o código.';
  @override
  String get kwhWatIs =>
      'O que é kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh é uma quantidade de energia elétrica. O app conta uma lavagem como cerca de $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Quanto mais longa a barra, mais sol nesse dia.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Seus painéis vão gerar pouca energia para seus aparelhos ${isToday ? 'hoje' : 'amanhã'}. Ligue-os quando for melhor para você.';
  @override
  String get zonVergelijk =>
      clockTexts('Comparado com um horário comum entre 07:00 e 22:00: só conta como economia a energia extra do seu próprio sol.');
  @override
  String get checkMeldingKlaar => 'A próxima notificação está agendada';
  @override
  String get checkMeldingGeen =>
      'No momento, nenhuma notificação agendada. É normal se não houver um bom momento chegando, ou se não for um dos seus dias de notificação.';
  @override
  String get checkGeplandGeenPanelen =>
      'Nenhuma notificação da manhã agendada. É normal se hoje não houver mais uma hora barata, ou se hoje não for um dos seus dias de notificação.';
  @override
  String proefStartKort(int dagen) =>
      'O teste começa quando você toca no botão e dura $dagen dias.';
  @override
  String get plaatsVraag =>
      'Onde você mora?';
  @override
  String get apparatenVraag =>
      'Quais eletrodomésticos você usa?';
  @override
  String get meldingGoedkoop =>
      'Me envie uma notificação sobre as horas baratas';
  @override
  String get ogOpHetNet =>
      'Conectado à rede';
  @override
  String get koopGeeftJe =>
      'Compre uma vez e tenha:';
  @override
  String get netbedrijfGeen =>
      'Nenhuma distribuidora com este nome.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Comparado com o seu hábito: o preço médio ${_das(uren)} desse dia.';
  @override
  String planScheeltGewoonte(String money) =>
      'Comparado com o seu hábito, este plano economiza cerca de $money para você';
  @override
  String get netbedrijfVraag =>
      'Sua distribuidora';
  @override
  String get netbedrijfHint =>
      'O nome está na sua conta de luz.';
  @override
  String get netbedrijfZoek =>
      'Buscar';
  @override
  String get netbedrijfNietGeladen =>
      'Não foi possível carregar a lista. Verifique a conexão com a internet e tente de novo.';
  @override
  String get contractCheckTitel =>
      'Seu contrato combina com você?';
  @override
  String get contractCheckKanNiet =>
      'Seu contrato combina com você? Para este contrato, o app ainda não consegue calcular isso.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Ciclos no mês passado: $beurten. Com as suas horas baratas custaram ${approx(eigen)}, com um preço só ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Ciclos desde $sinds: $beurten. Com as suas horas baratas custaram ${approx(eigen)}, com um preço só ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Ciclos no mês passado: $beurten de $nodig. A verificação do contrato aparece a partir de $nodig ciclos.';
  @override
  String get contractCheckPast =>
      'Para esses aparelhos, seu contrato combina com você.';
  @override
  String get contractCheckNiet =>
      'Para esses aparelhos, um preço só teria saído mais barato.';
  @override
  String get contractCheckScope =>
      'Só para a máquina de lavar, a lava-louças e a secadora. O resto da sua energia não conta.';
  @override
  String get prijsEenVergelijk =>
      'Um preço só o dia todo (para comparar)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Notificação quando ficar barato';
  @override
  String get nuGoedkoopUitleg =>
      'Quando começam as horas baratas e você ainda não marcou que sua máquina está ligada.';
  @override
  String get nuGoedkoopTitel =>
      'Barato agora';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Bom momento para: $apparaten. Barato até $tot.';
  @override
  String proefStartTitel(int dagen) =>
      'Experimente o SunMoment grátis por $dagen dias';
  @override
  String proefStartUitleg(int dagen) =>
      'O teste começa quando você toca no botão e dura $dagen dias. Depois, só o horário com mais sol de hoje continua grátis.';
  @override
  String get proefStartDicht =>
      'Depois do teste, isto fecha até você comprar:';
  @override
  String proefStartPrijs(String prijs) =>
      'A versão completa custa $prijs, em um só pagamento. Sem assinatura.';
  @override
  String proefStartKnop(int dagen) =>
      'Começar $dagen dias grátis';
  @override
  String proefGestart(int dagen) =>
      'Seu teste começou: tudo fica aberto por $dagen dias.';
  @override
  String proefUitlegVast(int dagen) =>
      'O teste dura $dagen dias a partir do dia em que você começou.';
  @override
  String get winkelWegIos =>
      'No momento não dá para acessar a App Store. Abra a App Store, confira se sua conta está conectada e tente de novo.';
  @override
  String get geenAankoopIos =>
      'Nenhuma compra encontrada nesta Conta Apple.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Última atualização automática: $tijd. Abra o SunMoment de vez em quando para as notificações continuarem certas.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'A notificação ${_das(tijd)} ainda não chegou.';
  @override
  String get hulpIntroIos =>
      'Assim as notificações continuam chegando:';
  @override
  List<String> get hulpStappenIos => const [
        'Abra o SunMoment de vez em quando. Assim o app prepara as notificações dos próximos dias.',
        'Confira se as notificações estão ativadas: Ajustes → Notificações → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Ative a Atualização em 2º Plano: Ajustes → Geral → Atualização em 2º Plano → SunMoment. O Modo Pouca Energia pausa esse recurso.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Toque e segure um espaço vazio na Tela de Início. Depois adicione o widget do SunMoment.';
  @override
  String get vooruitTitel =>
      'Talvez sol hoje';
  @override
  String get vooruitTekst =>
      'A previsão do tempo está velha. Abra o SunMoment para ver o plano de hoje.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'No seu período de teste: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten ciclo', other: '$beurten ciclos'),
        if (tips > 0) _plural(tips, one: '$tips dica', other: '$tips dicas'),
      ].join(' e ')}, ${approxKwh(kwh)} usados${geld == null ? '' : '. Isso economizou cerca de $geld para você.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      _plural(beurten, one: 'Falta ${approx(beurten)} ciclo para recuperar $prijs.', other: 'Faltam ${approx(beurten)} ciclos para recuperar $prijs.');
  @override
  String proefAlTerug(String prijs) =>
      'Pela estimativa, já é mais do que os $prijs que o SunMoment custa.';
  @override
  String get terugverdiendTitel =>
      'O SunMoment já se pagou (estimativa)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Desde que você começou, ele fez você economizar ${approx(bespaard)}. O SunMoment custou $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Como funciona: o app escolhe os dias mais ensolarados, cerca de 2 ou 3 por semana, ${timer ? 'e diz para quantas horas programar o timer' : 'e diz a que horas ligar o aparelho'}. Dia nublado? Então ele diz se vale a pena esperar.${knop ? ' Toque em “${timer ? timerGezet : gedaan}” quando fizer; não precisa lembrar de mais nada.' : ''}'
      : 'Como funciona: todo dia você vê o que pode fazer hoje para economizar. Toque no botão quando fizer isso: assim o app conta quanto você economiza.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Mais barato hoje' : 'Mais barato amanhã'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'O horário não importa';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Bateria esta noite ${approxPercent(pct)}' : 'Bateria amanhã à noite ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Com o seu preço de energia, o horário não importa. Por isso o app não envia notificações.';
  @override
  String get ritmeElkeDag => 'Todos os dias';
  @override
  String get panelenOngeveer => 'Mais ou menos quantos painéis?';
  @override
  String panelenGeschat(String panelen) =>
      'O app conta então com $panelen. O plano é uma estimativa.';
  @override
  String get meerDetails => 'Mais detalhes';
  @override
  String get meesteZon => 'mais sol';
  @override
  String get panelenVraag =>
      'Você tem painéis solares?';
  @override
  String get contractVraag =>
      'Como você paga a energia?';
  @override
  String get contractEen =>
      'O mesmo preço o dia todo';
  @override
  String get contractVast =>
      'Mais barata em horas fixas';
  @override
  String get contractUur =>
      'Um preço diferente a cada hora ou quarto de hora';
  @override
  String get contractHint =>
      'Olhe sua conta de luz. Dois ou mais preços diferentes por kWh: mais barata em horas fixas. Um preço, ou duas vezes o mesmo preço: o mesmo preço o dia todo.';
  @override
  String get contractDk =>
      clockTexts('Quase todas as distribuidoras cobram mais das 17:00 às 21:00. O app leva isso em conta.');
  @override
  String get contractUurGeen =>
      "O app não consegue mostrar os preços por hora da sua região. Veja no app do seu fornecedor de energia.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Por enquanto o app não mostra mais os preços por hora aqui: não podemos mais usar esses preços. Veja no app do seu fornecedor de energia.";
  @override
  String get welkeUren =>
      'Que horas são mais baratas?';
  @override
  String get eigenUren =>
      'As minhas horas';
  @override
  String get goedkoopVan =>
      'Mais barato das';
  @override
  String get goedkoopTot =>
      'às';
  @override
  String get weekendGoedkoop =>
      'Mais barato o fim de semana todo';
  @override
  String get extraBlok =>
      'Mais um período barato';
  @override
  String get weekendEigenUren =>
      'Outros horários mais baratos no fim de semana';
  @override
  String get seizoenEigenUren =>
      'Outros horários mais baratos no verão ou no inverno';
  @override
  String get seizoenUitleg =>
      'Escolha os meses com outros horários. Nos outros meses valem os horários acima.';
  @override
  String get seizoenMaanden =>
      'Em quais meses?';
  @override
  String get seizoenGeenMaand =>
      'Escolha pelo menos um mês. Sem um mês, esses horários nunca valem.';
  @override
  String get seizoenWeekendVoorrang =>
      'No fim de semana vale o que você escolheu para o fim de semana, também nesses meses.';
  @override
  String get nlVoorstel =>
      'Normalmente é assim. Em algumas regiões é diferente: veja seu contrato.';
  @override
  String get prijzenVraag =>
      'Quanto custa um kWh? Pode deixar em branco.';
  @override
  String get bandLaag =>
      'Grátis ou muito barato';
  @override
  String get bandDal =>
      'Horas baratas';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Uma parte do programa roda nas horas baratas ($tijd).";
  @override
  String get bandMidden =>
      'Horas normais';
  @override
  String get bandPiek =>
      'Horas caras';
  @override
  String get prijsPerKwh =>
      'Preço por kWh';
  @override
  String get geenGoedkoopMoment =>
      'Hoje não cabe mais nenhuma hora barata.';
  @override
  String get heleDagGoedkoop =>
      'Hoje sua tarifa mais baixa vale o dia todo. O horário não importa.';
  @override
  String get eenPrijs =>
      'Você paga o mesmo preço o dia todo. Então o horário não importa.';
  @override
  String get prijsUitnodiging =>
      'Informe seus preços e veja quanto economiza.';
  @override
  String get prijzenInvullen =>
      'Informar preços';
  @override
  String get goedkoopTitel =>
      'Horas baratas e dicas';
  @override
  String get goedkoopUitleg =>
      clockTexts('Comparado com o preço médio das 07:00 às 22:00 desse dia.');
  @override
  String get tipKop =>
      'Dica';
  @override
  String get tipWas30 =>
      'Lave a 30 °C em vez de 40 °C. Assim você gasta só de um terço à metade da energia.';
  @override
  String get tipWasEco =>
      'Escolha o programa eco 40-60. Ele gasta em média 25% menos energia que o programa de algodão.';
  @override
  String get tipWasVol =>
      'Lave sempre com o tambor cheio.';
  @override
  String get tipVaatEco =>
      'Coloque a lava-louças no eco. Economiza mais de 25% de energia.';
  @override
  String get tipVaatVol =>
      'Ligue a lava-louças só quando estiver completamente cheia. Assim ela funciona menos vezes: sempre cheia em vez de três quartos cheia economiza quase 20% de energia.';
  @override
  String get tipVoorspoelen =>
      'Não enxágue a louça antes com água quente.';
  @override
  String get tipLijn =>
      'Hoje está ensolarado. Estenda a roupa no varal em vez de usar a secadora.';
  @override
  String get tipWarmtepomp =>
      'Uma secadora com bomba de calor gasta cerca de 70% menos energia que uma comum.';
  @override
  String get doeIk =>
      'Eu faço isso';
  @override
  String get nietVoorMij =>
      'Não é para mim';
  @override
  String get tipGeteld =>
      'Contado';
  @override
  String contractHintLand(String naam) =>
      'Na conta se chama: $naam.';
  @override
  String bron(String b) =>
      'Fonte: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} nas horas baratas';
  @override
  String tipScheelt(String x) =>
      'Economiza ${approx(x)} a cada vez.';
  @override
  String goedkoopWeek(int n) =>
      'Esta semana $n× nas horas baratas';
  @override
  String tipsAantal(int n) =>
      'Dicas seguidas: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Mais barato: $uren${weekend ? ', o fim de semana todo' : ''}${zondag ? ', o domingo todo' : ''}${feestdagen ? ' e nos feriados' : ''}';
  @override
  String get huisNieuweCode =>
      'Criar um novo código de conexão';
  @override
  String get huisNieuweCodeVraag =>
      'Faça isso se alguém tiver o código e não deveria ver os seus ciclos, por exemplo em um celular antigo. Depois, este celular só usa o novo código. Peça aos outros da família que digitem logo o novo código uma vez: até lá, quem tiver o código antigo ainda pode ver o que eles compartilham.';
  @override
  String get huisNieuweCodeKnop =>
      'Criar novo código';
  @override
  String get huisNieuweCodeGemaakt =>
      'Novo código criado. Envie para os outros da família.';
  @override
  String get huisVerhuisd =>
      'Alguém da sua família criou um novo código. Peça o novo código e digite abaixo.';
  @override
  String get huisOpnieuwKoppelen =>
      'Depois de restaurar um backup, este celular não está mais conectado. Conecte-o de novo.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Notificação agendada ${_paraAs(tijd)}.',
        DayNote.sent => 'Notificação enviada ${_as(tijd)}.',
        DayNote.heldBack => 'A notificação ${_das(tijd)} ainda não chegou: o Android está segurando.',
        DayNote.off => 'Sem notificação: a notificação da manhã está desligada.',
        DayNote.quiet => 'Sem notificação: as notificações estão pausadas.',
        DayNote.noForecast => 'Sem notificação: ainda não havia previsão.',
        DayNote.trialOver => 'Sem notificação: o período de teste terminou.',
        DayNote.trialNotStarted => 'Sem notificação: o período de teste ainda não começou.',
        DayNote.otherZone => 'Sem notificação: o celular estava em outro fuso horário.',
        DayNote.noGoodMoment => 'Sem notificação: nenhum bom momento com sol.',
        DayNote.rhythm => 'Sem notificação: não é um dos seus dias mais ensolarados.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Sem notificação: o mesmo sol dos dias anteriores, em que você já recebeu uma.',
        DayNote.notRun => 'Sem notificação: o app não conseguiu planejar.',
      };
  @override
  String get meldingPerDag => 'Dia a dia';
  @override
  String get checkAllesGoed => 'Neste celular está tudo pronto para a notificação.';
  @override
  String get fixMeldingen => 'Ativar notificações';
  @override
  String get fixBatterij => 'Abrir ajuste de bateria';
  @override
  String fixUitleg(String merk) => 'Ajuda para $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} da sua energia solar';
  @override
  String planScheelt(String money) => 'Este plano economiza cerca de $money para você';
  @override
  String get overzichtTitel =>
      "Sua economia";
  @override
  String get dezeWeek => 'Esta semana';
  @override
  String get dezeMaand => 'Este mês';
  @override
  String get sindsBegin => 'Desde o início';
  @override
  String waardVanaf(String money, int year) =>
      'Quando a compensação de energia acabar ($year), a mesma quantidade de sol próprio vale ${approx(money)}. O que você fizer até lá continua na compensação de energia.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Estimativa: quanto cada ciclo gasta, mais ou menos. Dinheiro: a energia extra do seu próprio sol, vezes quanto um kWh dela vale a mais do que um injetado na rede.'
      : 'Estimativa: quanto cada ciclo gasta, mais ou menos.';
  @override
  String get overzichtSamen =>
      'A semana e o mês contam toda a família. Desde o início: só os seus ciclos.';
  @override
  String get voorwaarden => 'Termos';
  @override
  String get koopGeldTerug =>
      "Não gostou? Em até 14 dias após a compra, devolvemos seu dinheiro.";
  @override
  String get ogVraag =>
      "Sem ligação com a rede elétrica (casa, cabana, barco, motorhome)";
  @override
  String get ogVraagUitleg =>
      'Para uma cabana, barco, motorhome ou casa só com painéis e bateria. O app conta então em kWh e bateria, não em dinheiro.';
  @override
  String get ogTitel =>
      'Off-grid e bateria';
  @override
  String ogKort(String kwh, int pct) =>
      'Bateria $kwh\u00A0kWh, ${percent(pct)} utilizável';
  @override
  String get ogBatterijKwh =>
      'Qual é o tamanho da sua bateria?';
  @override
  String get ogBatterijKwhHint =>
      'Volts × Ah ÷ 1000. Por exemplo 12\u00A0V × 200\u00A0Ah = 2,4 kWh.';
  @override
  String get ogSoort =>
      'Tipo de bateria';
  @override
  String get ogLithium =>
      'Lítio (LiFePO4)';
  @override
  String get ogLood =>
      'Chumbo-ácido, AGM ou gel';
  @override
  String ogBruikbaar(int pct) =>
      'Usa no máximo ${percent(pct)} da bateria';
  @override
  String get ogBruikbaarUitleg =>
      'Uma bateria de chumbo dura muito menos se a descarregar abaixo de metade. Também se desgasta se ficar muito tempo sem carregar por completo. Por isso, carregue até o fim de vez em quando.';
  @override
  String get ogVerbruik =>
      'Consumo por dia sem os aparelhos grandes';
  @override
  String get ogVerbruikUitleg =>
      'Geladeira, luzes, bomba, carregamentos e o próprio inversor. Não a máquina de lavar: essa o app planeja.';
  @override
  String get ogSchatten =>
      'Me ajude a estimar';
  @override
  String ogApparaat(int n) =>
      'Aparelho $n';
  @override
  String get ogWatt =>
      'Watts';
  @override
  String get ogUren =>
      'Horas por dia';
  @override
  String ogSchatting(String kwh) =>
      'No total ${approxKwh(kwh)} por dia';
  @override
  String get ogOmvormer =>
      'Quantos watts pode dar o seu inversor?';
  @override
  String get ogOmvormerUitleg =>
      'Está na placa de identificação. Deixe vazio se não souber.';
  @override
  String get ogWaarschuw =>
      'Me avisar na noite anterior a um dia apertado';
  @override
  String get ogKaartTitel =>
      'Sua bateria';
  @override
  String ogNu(int pct) =>
      'Agora ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Esta noite ${approxPercent(pct)}' : 'Amanhã à noite ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Sobra hoje: ${approxKwh(kwh)} para a roupa.' : 'Sobra amanhã: ${approxKwh(kwh)} para a roupa.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Hoje chega para o consumo fixo, sobra pouco para aparelhos grandes.' : 'Amanhã chega para o consumo fixo, sobra pouco para aparelhos grandes.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Hoje falta energia: economize ou planeje o gerador.' : 'Amanhã falta energia: economize ou planeje o gerador.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'A partir de ${weekdagLang(weekday)} fica apertado. Melhor lavar a roupa antes.';
  @override
  String get ogGeschat =>
      'Estimativa: o app não sabe quanto a sua bateria está carregada.';
  @override
  String get ogStandKnop =>
      'Quanto tem agora?';
  @override
  String get ogStandVraag =>
      'Quanto tem agora a sua bateria?';
  @override
  String get ogStandUitleg =>
      'Veja no monitor da bateria ou no inversor.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Hoje não cabe na bateria: $names.' : 'Amanhã não cabe na bateria: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Potente demais para o seu inversor: $names.';
  @override
  String get ogKoudeWas =>
      "Uma lavagem a frio não esquenta a água e precisa de muito menos energia.";
  @override
  String get ogMeldingTitel =>
      'Amanhã fica apertado';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Sua bateria deve ficar vazia amanhã por volta ${_das(tijd)}. Economize ou planeje o gerador.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Sua bateria deve ficar vazia amanhã. Economize ou planeje o gerador.' : 'Sua bateria cai amanhã para ${approxPercent(pct)}. Economize.';
  @override
  String get prijsKop => 'Tarifa dinâmica';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Horário mais barato${nacht ? ' (esta noite)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'A energia está cara ${isToday ? 'hoje' : 'amanhã'} $venster.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "O preço de mercado fica abaixo de zero ${isToday ? "hoje" : "amanhã"} ${_das(van)} ${_as(tot)}. A energia então é a mais barata do dia. O que precisa funcionar de qualquer jeito: nessa hora.";
  @override
  String prijsNegatiefNu(String tot) =>
      "O preço de mercado está abaixo de zero agora, ${_ateAs(tot)}. A energia agora é a mais barata do dia. O que precisa funcionar de qualquer jeito: agora.";
  @override
  String get prijsBron =>
      'Preços de mercado (tarifa dinâmica): Energinet (www.energidataservice.dk), CC BY 4.0. O app os ordena por dia.';
  @override
  String get schattingLabel =>
      "Estimativa";
  @override
  String get schattingLabelUitleg =>
      "Estimativa, não o preço de mercado. Toque para ver a explicação.";
  @override
  String get schattingUitlegTitel =>
      "É assim que fazemos esta estimativa";
  @override
  String get schattingKopEigen =>
      "Um cálculo nosso";
  @override
  String get schattingKopHoe =>
      "Como calculamos";
  @override
  String get schattingKopGoed =>
      "Quão boa é a estimativa?";
  @override
  String get schattingKopBronnen =>
      "Fontes";
  @override
  String get schattingKopNiet =>
      "O que não usamos";
  @override
  String get schattingEigen =>
      "Os preços por hora no app são uma estimativa feita pela SunMoment. Não é o preço real de mercado, e o preço real pode ser diferente. Por isso, com uma estimativa, você não vê um valor do que um kWh custa para você.";
  @override
  String get schattingMethodeNu =>
      "O mercado de energia publica todo dia os preços por hora de amanhã. O app não tem esses preços para o seu país, então nós mesmos os calculamos. Partimos dos preços de mercado de países vizinhos, como a Energinet os publica com uma licença aberta, e os ajustamos com previsões de vento, sol e consumo de energia na Alemanha e na Dinamarca.";
  @override
  String get schattingMethodeVooruit =>
      "Para os dias que ainda não têm preço, calculamos com antecedência. Olhamos só os preços reais dos últimos dias nessa área, e o dia e a hora. Aqui não usamos previsões do tempo. Quanto mais longe, menos certo.";
  @override
  String schattingFout(String cent) =>
      "Em média, a estimativa ficou cerca de $cent centavos por kWh longe do preço real.";
  @override
  String schattingTop3(int n) =>
      "Olhando as 3 horas mais baratas de um dia, a estimativa acertou em média $n de cada 10.";
  @override
  String schattingBand(int n) =>
      "Às vezes você vê uma faixa: “provavelmente entre … e …”. Em $n de cada 10 casos o preço real ficou dentro dessa faixa.";
  @override
  String get schattingNietTeMeten =>
      "Não conseguimos medir isso para o seu próprio país, porque não temos o preço real. Por isso medimos em áreas parecidas onde conhecemos o preço real. No seu país a estimativa pode errar mais.";
  @override
  String get schattingAchterafGemeten =>
      "Medimos isso comparando depois a estimativa com o preço real.";
  @override
  String schattingGemetenOp(String waar) =>
      "Medido em: $waar.";
  @override
  String get schattingZekerHoog =>
      "Confiabilidade: alta.";
  @override
  String get schattingZekerMiddel =>
      "Confiabilidade: média. Use a estimativa como orientação, não como promessa.";
  @override
  String get schattingZekerLaag =>
      "Confiabilidade: baixa. Use a estimativa só como orientação aproximada.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Estes números foram atualizados em $datum.";
  @override
  String get schattingBronnenUitleg =>
      "A estimativa é trabalho nosso, feito a partir de dados abertos. Nós modificamos esses dados. Os autores desses dados não fizeram nem aprovaram a estimativa.";
  @override
  String get schattingNiet =>
      "Nada sobre você é enviado: o app só baixa o arquivo da sua zona de preço, que é igual para todos lá. Como em qualquer solicitação, o servidor vê o seu endereço IP (veja a política de privacidade). Não usamos dados pagos do mercado de energia, só dados abertos com licença ou com permissão por escrito.";
  @override
  String get schattingTwijfel =>
      "Ficou em dúvida? Veja o app do seu fornecedor: lá está o seu preço real.";
  @override
  String get schattingWebsite =>
      "Mais explicações no nosso site";
  @override
  String get schattingNietBeschikbaar =>
      "No momento não há estimativa do preço por hora para a sua área. O app então não usa preços por hora.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "Em áreas parecidas com a sua, a estimativa ficou em média cerca de $cent centavos por kWh longe do preço de mercado real.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Quais horas vão ser exatamente as mais baratas é difícil dizer com alguns dias de antecedência. Das 3 horas mais baratas de um dia, a estimativa acertou em média só $n de cada 10, mais ou menos tanto quanto olhar simplesmente a semana anterior. A estimativa diz principalmente se um dia vai ser barato ou caro.";
  @override
  String get schattingAchtervoegsel =>
      " (estimativa)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Os preços por hora na Nova Zelândia só chegam no próprio dia, normalmente ao longo da manhã.";
  @override
  String get prijsBronNz =>
      "Preços por hora na Nova Zelândia: previsão da Electricity Authority, CC BY 4.0. O app os ordena por dia.";
  @override
  String prijsBronPse(String dag) =>
      "Preços por hora na Polônia: RCE da PSE S.A. (raporty.pse.pl), obtidos em $dag. O app processou os dados e os ordena por dia.";
  @override
  String get prijsOntarioRpp =>
      "A maioria das casas em Ontário paga uma tarifa fixa por horário. Escolha isto só se o seu preço de energia acompanhar o mercado a cada hora.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Provavelmente barato${nacht ? ' (esta noite)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "O preço no atacado previsto fica abaixo de zero ${isToday ? "hoje" : "amanhã"} ${_das(van)} ${_as(tot)}. A energia então provavelmente é a mais barata do dia. O que precisa funcionar de qualquer jeito: nessa hora.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "O preço no atacado previsto está abaixo de zero agora, ${_ateAs(tot)}. A energia agora provavelmente é a mais barata do dia. O que precisa funcionar de qualquer jeito: agora.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Preço no atacado previsto durante o ciclo: em média $prijs por kWh. Num horário comum ($van–$tot) nesse dia: em média $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Preço no atacado previsto abaixo de 0: $venster";
  @override
  String get prijsBronIeso =>
      "Preços por hora em Ontário: IESO. © Independent Electricity System Operator; veja os termos de uso em www.ieso.ca. O app os ordena por dia.";
  @override
  String get prijsSchattingBron =>
      'Preços por hora estimados: uma estimativa nossa, não o preço da bolsa. Feita a partir dos preços de bolsa de países vizinhos (Fonte: Energinet, www.energidataservice.dk) e de previsões alemãs (Fonte: Bundesnetzagentur | SMARD.de), CC BY 4.0, modificados. O preço real pode ser diferente.';
  @override
  String get prijsBronAemo =>
      'Preços de mercado (tarifa dinâmica) na Austrália. Fonte: AEMO. O app os ordena por dia.';
  @override
  String tariefBedoelJe(String amount) =>
      'É demais para 1 kWh. Você quis dizer $amount?';
  @override
  String get tariefTitel =>
      'Seu preço da energia';
  @override
  String get tariefPrijsKort =>
      'Preço por kWh';
  @override
  String get tariefPrijsVraag =>
      'Quanto você paga por kWh? Com impostos e taxas. Está na sua conta de luz.';
  @override
  String get tariefTerugKort =>
      'Valor por kWh injetado';
  @override
  String get tariefTerugVraag =>
      'Quanto você recebe por cada kWh que injeta na rede? Se não recebe nada, digite 0.';
  @override
  String get tariefSaldeerVraag =>
      'Tenho compensação de energia (GD) / meu medidor gira para trás';
  @override
  String get tariefSaldeerUitleg =>
      'A energia que você injeta é descontada da que você usa da rede.';
  @override
  String get tariefSaldeerTot =>
      'Até o fim de que ano?';
  @override
  String get tariefWeetNiet =>
      'Não sei';
  @override
  String get btwFout =>
      "Digite uma porcentagem de 0 a 50, por exemplo 25 ou 9,5.";
  @override
  String get tariefFout =>
      'Digite um valor por kWh, com vírgula ou ponto.';
  @override
  String tariefSchatting(String gap) =>
      'Estimativa para o seu país: um kWh dos seus painéis que você usa em casa vale cerca de $gap a mais do que um injetado.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Você recebe algum pagamento pela energia injetada na rede? Então digite sua própria tarifa.';
  @override
  String get tariefUitnodiging =>
      'Digite o seu preço da energia para ver quanto você economiza.';
  @override
  String get tariefInvullen =>
      'Digitar preço';
  @override
  String get metJouwTarief =>
      'com a sua tarifa';
  @override
  String get tariefSaldeert =>
      'Enquanto você tiver compensação de energia, escolher o horário economiza pouco na conta de luz.';
  @override
  String get tariefGeenVerschil =>
      'Com a sua tarifa, usar a energia não vale mais do que injetar. Escolher o horário então rende pouco.';
  @override
  String maandBespaard(String money) =>
      'Isso economizou ${approx(money)} para você';
  @override
  String get tariefWissen =>
      'Limpar';
  @override
  String maandNaam(int month) => const [
        'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho',
        'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
      ][month - 1];
  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} com energia solar';
  }

  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Juntos: ' : ''}$runs× com energia solar, '
      'em ${_n(days, 'dia', 'dias')}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Cerca de $kwh\u00A0kWh usados em um bom horário (estimativa)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Juntos: ' : ''}$runs× com energia solar esta semana, '
      'em ${_n(days, 'dia', 'dias')}';
  @override
  String get kaartSluiten => 'Fechar';
  @override
  String datumKort(DateTime d) => '${d.day} de ${const [
        'jan.', 'fev.', 'mar.', 'abr.', 'mai.', 'jun.', 'jul.', 'ago.',
        'set.', 'out.', 'nov.', 'dez.'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday).toLowerCase()}., ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 dias';
  @override
  String get pauzeWeek => '1 semana';
  @override
  String get pauze2Weken => '2 semanas';
  @override
  String get pauzeDatum => 'Escolher uma data…';
  @override
  String pauzeTot(String datum) => 'Pausado até $datum, inclusive';
  @override
  String pauzeKort(String datum) => 'pausado até $datum, inclusive';
  @override
  String pauzeVandaag(String datum) => 'Notificações pausadas até $datum, inclusive';
  @override
  String pauzeCheck(String datum) =>
      'Suas notificações estão pausadas até $datum, inclusive.';
  @override
  String get pauzeWeerAan => 'Ativar de novo';
  @override
  String get snelMorgenKort => 'Amanhã';
  @override
  String get snelMorgenLang => 'Plano de amanhã';
  @override
  String get snelDelenKort => 'Enviar';
  @override
  String get snelDelenLang => 'Compartilhar o plano';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Seu kit solar de varanda não tinha tanto sol desde ${d.day} de ${maandNaam(d.month)}.'
      : 'Seu telhado não tinha tanto sol desde ${d.day} de ${maandNaam(d.month)}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Seu kit solar de varanda não tinha tanto sol fazia $maanden meses.'
      : 'Seu telhado não tinha tanto sol fazia $maanden meses.';
  @override
  String get perWeekKop => 'Por semana';
  @override
  String get perWeekGeleerd => 'É quantas vezes você ligou.';
  @override
  String get kloptGisteren => 'Ontem deu certo?';
  @override
  String get weetJePrecies => 'Sabe o valor exato? Digite os kWh';
  @override
  String get nietPerWeek => 'nunca';
  @override
  String zetTimerOp(String uren) => 'Programe $uren no timer';
  @override
  String klaarRondZin(String tijd) => 'Termina por volta ${_das(tijd)}.';
  @override
  String startZelfRond(String tijd) => 'Começa automaticamente por volta ${_das(tijd)}.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Programe ${_plural(n, one: 'o timer', other: 'os timers')} '
      '${vanaf == null ? 'amanhã de manhã' : 'amanhã, a partir ${_das(vanaf)}'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Seu plano para ${isToday ? 'hoje' : 'amanhã'}';
  @override
  String get kiesEerstTimer => 'Escolha primeiro o seu timer';
  @override
  String voorstelLabel(String namen) => 'sugestão: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Salvo. Mais ${_n(n, 'dia', 'dias')} e a previsão se ajusta aos seus painéis.';
  @override
  String get opbrengstLeert =>
      'Salvo. A previsão se ajusta aos seus painéis.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'O app agora conta com ${percent(pct)} ${lager ? 'menos' : 'mais'}. Aprendeu isso com ${_n(dagen, 'dia', 'dias')} que você informou.';
  // begin il
  @override
  String get ilTitel =>
      'Aprender com seu inversor';
  @override
  String get ilUitleg =>
      'À noite, o app lê quanta energia seus painéis geraram naquele dia. Assim a previsão se ajusta cada vez melhor ao seu telhado. O aparelho precisa medir todos os seus painéis.';
  @override
  String get ilWacht =>
      'Ainda não há nenhum dia completo medido. Abra o app duas noites seguidas, depois do pôr do sol e em casa.';
  @override
  String ilControle(int n) =>
      'Dias medidos: $n de 5. Depois disso, o app aprende com eles.';
  @override
  String ilAnders(String paneel) =>
      'A medição está muito longe do que o app prevê. Por isso o app não aprende com ela. O aparelho mede todos os seus painéis? Seus dados em “$paneel” estão certos?';
  @override
  String ilLeert(int n) =>
      'O app está aprendendo com seus painéis. Dias medidos: $n.';
  @override
  String get ilWeg =>
      'Os dias medidos foram apagados. O que você informou fica.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'O app agora conta com ${percent(pct)} ${lager ? 'menos' : 'mais'}. Aprendeu isso com sua produção medida.';
  @override
  String get ilFactorGoed =>
      'A previsão bate com sua produção medida.';
  @override
  String ilMarge(int pct) =>
      'Em 4 de cada 5 dias, seus painéis produziram no máximo ${percent(pct)} a mais ou a menos do que o previsto.';
  @override
  String ilWaakhond(String titel) =>
      '“$titel” está ligado? Então também conta o que o próprio app mede. O que você informa tem prioridade.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'A previsão bate com o que você informou (${_n(dagen, 'dia', 'dias')}).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Aproveite ${isToday ? 'hoje' : 'amanhã'}: depois vêm provavelmente '
      '${switch (n) { 2 => 'dois', 3 => 'três', _ => 'alguns' }} dias com muito menos sol.';
  @override
  String get grijsNa => ' Depois, menos sol.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Por semana: $lijst.${geleerd ? ' É quantas vezes você ligou.' : ''}';
  @override
  String get voorstelAanpassen => 'Ajustar';
  @override
  String get hoeVaakPerWeek =>
      'Quantas vezes por semana você usa cada aparelho?';
  @override
  String get geenVoorstel => 'Sem sugestão';
  @override
  String heroTimerNu(String namen) => 'Programe o timer agora: $namen';
  @override
  String heroAanNu(String namen) => 'Ligue agora: $namen';
  @override
  String get statusTimerNu => 'Programar timer';
  @override
  String get statusAanNu => 'Ligar agora';
  @override
  String get timerGezet => 'Timer programado';
  @override
  String timerGezetRond(String tijd) =>
      'Timer programado · começa por volta ${_das(tijd)}';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => 'Timer programado: $apparaat';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Previsto ${isToday ? 'hoje' : 'amanhã'}: ${approxKwh(kwh)} do seu telhado';
  @override
  String get koopGratis => 'Continua grátis: o horário com mais sol de hoje.';
  @override
  String get koopOok => 'Compre uma vez e tenha também:';
  @override
  List<String> get koopPunten => const [
        'Seu plano com os ajustes do timer',
        'Notificações',
        'Amanhã e os próximos dias',
        'O widget',
        'Carro e boiler',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat: funcionando';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Registrado.'
          : '${actieAangezet(apparaat)}. Registrado.';
  @override
  String aangezetOm(String tijd) => 'Ligado ${_as(tijd)}';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => 'Funcionando: $apparaat';
  @override
  String get opbrengstFout => 'Digite um número, por exemplo 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Ontem o app previa $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "Isso é mais do que seus painéis podem gerar em um dia. Está escrito Wh? Então divida por 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Os horários são os de $plaats. As notificações ficam pausadas enquanto o celular estiver em outro fuso horário.';
  @override
  String zonweekBespaard(String money) => 'Economizado desde o início: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'A partir de $year, isso economiza cerca de $money para você';
  @override
  String get waakhond => 'Vigia da produção';
  @override
  String get waakhondUnknown =>
      'Ainda não tem dados suficientes. Informe de vez em quando a produção do dia, e o app confere se os seus painéis produzem o que deveriam.';
  @override
  String waakhondHealthy(int pct) =>
      'Seus painéis produzem cerca de ${percent(pct)} do que o app espera. Parece estar tudo certo.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Seus painéis produzem cerca de ${percent(pct)} do que o app espera: um pouco menos do que o normal. Fique de olho (sombra, sujeira?).';
  @override
  String waakhondCheck(int pct) =>
      'Faz algum tempo que os seus painéis produzem só cerca de ${percent(pct)} do que o app espera. Verifique o sistema: veja o app do inversor e ligue para o instalador enquanto a garantia vale.';
  @override
  String get voerOpbrengstIn => 'Informar a produção de ontem';
  @override
  String get opbrengstVraag =>
      'Quantos kWh o app do inversor mostrou para ontem?';
  @override
  String get opbrengstVeld => 'Produção de ontem';
  @override
  String get waakhondUitlegTitel => 'O que o vigia faz?';
  @override
  String get waakhondUitleg =>
      'Todo dia, o app calcula quanta energia os seus painéis deveriam produzir.\n\nDe vez em quando, informe o que o app do inversor mostra. O vigia então compara esses dois números. Só contam os dias com sol suficiente.\n\nQuando você tiver informado pelo menos 5 desses dias, o vigia compara a média dos últimos dias informados (no máximo 20) com o que era esperado. Você vê o resultado aqui, na tela Hoje. Se estiver claramente baixo demais, algo pode estar errado: um inversor que falha muito, um painel com defeito, sujeira ou sombra nova.\n\nO app também usa o que você informa para ajustar a previsão. Os dias recentes contam mais.\n\nSe você não informar nada, o vigia não faz nada.';
  @override
  String get begrepen => 'Entendi';
  @override
  String get opslaan => 'Salvar';
  @override
  String get annuleren => 'Cancelar';
  @override
  String get opbrengstBedankt => 'Salvo. O vigia está de olho.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Hoje' : 'Amanhã';
    final dayLower = isToday ? 'hoje' : 'amanhã';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day ${approxPercent(pct)} menos por causa do calor no kit solar de varanda (estimativa).'
          : '$day ${approxPercent(pct)} menos por causa do calor no telhado (estimativa).',
      ExplanationKind.heavyClouds =>
        'Nuvens carregadas $dayLower: seus painéis produzem pouco.',
      ExplanationKind.mixedClouds =>
        '$day provavelmente com sol e nuvens: o sol vai e volta.',
      ExplanationKind.evenGrey =>
        '$day provavelmente cinza uniforme (neblina ou uma camada fina de nuvens): seus painéis geram menos o dia todo.',
      ExplanationKind.clearCool =>
        'Céu limpo e temperatura amena: condições ótimas para os seus painéis.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: céu limpo, mas nesta época do ano o sol está baixo demais para o seu kit solar de varanda.'
          : '$day: céu limpo, mas nesta época do ano o sol está baixo demais para o seu telhado.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Sol hoje' : 'Sol e nuvens'}: $window';
  @override
  String get tikVoorPlan => ' Toque para ver o plano completo.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Sol amanhã' : 'Sol e nuvens amanhã'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: programe $uren no timer hoje à noite. Assim termina amanhã por volta ${_das(tijd)}.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: programe $uren no timer hoje à noite. Assim começa amanhã por volta ${_das(tijd)}.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: programe hoje à noite o horário de término ${_paraAs(tijd)}.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: ligue amanhã ${_as(tijd)}.';
  @override
  String avondTeVer(String name) =>
      '$name: cedo demais para o timer. Programe amanhã de manhã.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: cedo demais para o timer. Programe a partir ${_das(tijd)}.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Pouco sol hoje' : 'Pouco sol amanhã';
  @override
  String get widgetOud => 'Abra o SunMoment para um novo plano';
  @override
  // X7 (ronde 5): "ontem às 05:15" (gisterenOm) has its own "às": not
  // "atualizado às ontem às 05:15" on the widget after midnight.
  String widgetBijgewerkt(String tijd) =>
      _isClock(tijd) ? 'atualizado ${_as(tijd)}' : 'atualizado $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'atualizado ${opDag(weekday)} ${_as(tijd)}';
  @override
  String get widgetPinTitel => 'Coloque o SunMoment na tela inicial';
  @override
  String get widgetPinUitleg => 'Veja o plano de hoje sem abrir o app.';
  @override
  String get widgetPinKnop => 'Adicionar widget';
  @override
  String get nietNu => 'Agora não';

  @override
  String get feedbackTitel => 'Feedback e ajuda';
  @override
  String get feedbackRij => 'Envie uma mensagem para nós';
  @override
  String feedbackNaar(String email) => 'Nosso e-mail: $email';
  @override
  String get feedbackUitleg =>
      'Algo não está certo, ou você tem uma ideia? Sua mensagem vai pelo seu próprio app de e-mail ou de mensagens. Pode escrever em português.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
        FeedbackKind.fout => 'Algo está errado',
        FeedbackKind.zin => feedbackZin,
        FeedbackKind.idee => 'Ideia',
        FeedbackKind.melding => 'A notificação não chega',
        FeedbackKind.anders => 'Outro assunto',
      };
  @override
  String get feedbackBericht => 'Sua mensagem';
  @override
  String get feedbackTechInfo => 'Incluir informações técnicas';
  @override
  String get feedbackTechUitleg =>
      'Ajuda a resolver problemas. Sem nome nem endereço, mas com o seu local e as suas configurações: abaixo você vê exatamente o que vai junto. Mas o seu app de e-mail envia o seu endereço de e-mail.';
  @override
  String get feedbackVersturen => 'Enviar';
  @override
  String get feedbackKopieer => 'Copiar';
  @override
  String get feedbackGekopieerd =>
      'Copiado. Cole em um e-mail ou em uma mensagem.';
  @override
  String get feedbackGeenApp =>
      'Nenhum app para enviar foi encontrado. O texto foi copiado; cole em um e-mail ou em uma mensagem.';
  @override
  String get feedbackGeenAppVraag =>
      'Nenhum app encontrado para enviar. Copiar o texto para você colar em um e-mail ou mensagem?';
  @override
  String get techInfoKop => 'Informações técnicas (você pode apagar)';
  @override
  String get beoordeel => 'Avaliar o SunMoment';
  @override
  String get checkTitel => 'Verificar notificações';
  @override
  String checkToestemming(bool ok) => ok
      ? 'As notificações do SunMoment estão ativadas'
      : 'As notificações do SunMoment estão desativadas';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'A categoria “$naam” está ativada'
      : 'A categoria “$naam” está desativada no Android';
  @override
  String get checkBatterijOfStop =>
      "A economia de bateria pode bloquear a notificação. Ou você forçou a parada do SunMoment nas configurações do celular? Então as notificações previstas somem até você abrir o app de novo.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Bateria: sem restrições'
      : 'A economia de bateria pode bloquear a notificação';
  @override
  String checkGepland(bool ok) => ok
      ? 'A próxima notificação da manhã está agendada'
      : 'Nenhuma notificação da manhã agendada. É normal com pouco sol, ou quando não é um dos seus dias com mais sol.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'O app ainda não se atualizou sozinho. Isso acontece em até um dia.'
      : 'Última atualização automática: $tijd';
  @override
  String get openAppInstellingen => 'Abrir configurações do app';

  @override
  String weetjesTitel(Country c) => 'Bom saber';

  static const _umDeCadaVez = (
    'Ligue os aparelhos um de cada vez',
    'A máquina de lavar roupa e a lava-louças gastam mais energia enquanto aquecem a água. Uma de cada vez, mais desse consumo cabe na sua energia solar.',
  );
  static const _bateriaContas = (
    'Bateria residencial: faça as contas primeiro',
    'Uma bateria muitas vezes leva muitos anos para se pagar. Faça as contas com o seu próprio consumo.',
  );
  static const _secarComAlguem = (
    'Use a secadora só com alguém em casa',
    'Especialistas em segurança recomendam não usar a secadora quando não tem ninguém em casa. Coloque um detector de fumaça no cômodo onde ela fica.',
  );

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
        Country.nl => const [
            (
              'A compensação acaba de uma vez em 1º de janeiro de 2027',
              'Não tem redução gradual. A partir daí, a energia que você consome vale muito mais do que a que você injeta na rede.',
            ),
            (
              'Um contrato fixo normalmente não mantém a compensação',
              'A partir de 2027 você paga imposto sobre a energia e IVA sobre toda a energia da rede, também com contrato fixo. Só se o seu contrato prometer literalmente a compensação pode ser diferente. Leia o contrato.',
            ),
            (
              'A partir de 2027: consumir vale cerca de € 0,22⁠–⁠0,30 por kWh',
              'Injetar na rede quase não rende nada líquido na maioria dos contratos fixos: de 0 a 3 centavos por kWh.',
            ),
            (
              'Não desligue os seus painéis',
              'Com um contrato fixo, não compensa. Só com um contrato dinâmico, com preços negativos, pode fazer sentido.',
            ),
            (
              'Uma bateria residencial normalmente (ainda) não compensa',
              'Muitas vezes ela dura cerca de 10 anos, mas recuperar o investimento pode levar 15 anos ou mais. Não tem subsídio.',
            ),
            _umDeCadaVez,
            // Weetjes editor (Netherlands), research of 27 November 2026:
            // sources in weetjes_bronnen.dart.
            (
              'A rede fica mais carregada das 16:00 às 21:00',
              'O governo pede para usar menos energia nesse horário. Luz, notebook, TV e cozinhar não são problema.',
            ),
            (
              'Painéis no seu telhado: em geral sem licença',
              'Os painéis precisam ter a mesma inclinação do telhado. Às vezes é preciso licença, por exemplo se o plano local não permitir. A sua prefeitura sabe.',
            ),
            (
              'Registre os seus painéis solares',
              'É obrigatório por lei e é feito em energieleveren.nl. A distribuidora precisa dessa informação.',
            ),
            (
              'Registre também a sua bateria',
              'A sua bateria está ligada à rede e tem potência de 0,8\u00A0kW ou mais? Então registre por conta própria em energieleveren.nl.',
            ),
            (
              'Painéis solares na sua casa: imposto de 0%',
              'A instalação também fica sem IVA. Painéis com várias funções, como os PVT, os coletores solares ou os painéis em janelas, têm IVA de 21%.',
            ),
            (
              'IVA sobre a energia injetada: em geral nada a fazer',
              'Quem injeta energia na rede é oficialmente contribuinte de IVA. Sem número de IVA e com no máximo 15.000 watts-pico de painéis, você não precisa fazer nada.',
            ),
            (
              'Maio é o mês com mais sol',
              'Em maio o sol brilha em média 223 horas na Holanda, mais do que em qualquer outro mês.',
            ),
            (
              'Em dezembro, dez vezes menos sol do que em junho',
              'Ao longo de um dia inteiro, a radiação solar em dezembro é só um décimo da de junho. No inverno os seus painéis geram muito menos.',
            ),
            (
              'Na costa oeste é onde há mais sol',
              'Também nas ilhas Frísias ocidentais. Com vento do mar, a água fria faz com que se formem menos cúmulos.',
            ),
            (
              'No verão o sol é mais forte por volta da uma e meia',
              'Não ao meio-dia: na Holanda, no verão, o sol fica mais alto por volta da uma e meia. É aí que ele é mais forte.',
            ),
            (
              'Em 2025 a energia teve preço negativo por 581 horas',
              'Foi na bolsa de energia, cerca de 7% do ano. A causa: mais energia solar e eólica do que o necessário, em dias de sol e vento na primavera e no verão.',
            ),
            (
              'Lava-louças: escolha o programa eco',
              'Demora mais, mas gasta mais de 25% menos energia do que o programa normal. Ligar sempre cheia em vez de três quartos economiza ainda quase 20%.',
            ),
          ],
        Country.be => const [
            (
              'Injetar na rede rende pouco',
              'Você recebe só alguns centavos por kWh que injeta na rede. A energia da rede custa facilmente 25 centavos ou mais. Consumir a sua própria energia solar é o que mais economiza.',
            ),
            (
              'Tarifa de capacidade: evite picos grandes',
              'Todo mês, a distribuidora mede o quarto de hora em que você puxa mais energia da rede. Você paga pela média desses picos mensais em 12 meses, no mínimo 2,5 kW. Ligue os aparelhos um de cada vez, não ao mesmo tempo.',
            ),
            (
              'Horas baratas da rede das 11:00 às 17:00',
              'Desde 2026, a tarifa bi-horária tem horas baratas todos os dias das 11:00 às 17:00, além da noite. Isso coincide com as horas de sol.',
            ),
            (
              'Sistemas antigos: medidor girando para trás até 2030',
              'Os sistemas de até 10\u00A0kW de antes de 2024 mantêm isso até o fim de 2030, também com medidor digital. Para eles, escolher o horário rende pouco por enquanto. Os sistemas mais novos ou maiores não têm isso.',
            ),
            (
              'Painéis plug-in: fique abaixo de 800 W',
              'Abaixo de 800 W, com medidor digital, você não precisa registrar. Com um medidor antigo, você tem que avisar a Fluvius em até 30 dias.',
            ),
            (
              'Veja o seu consumo no Mijn Fluvius',
              'Com um medidor digital, você vê ali, a cada 15 minutos, o que usa da rede e o que injeta.',
            ),
            (
              'Bruxelas: novas tarifas de rede em 2028 e 2030',
              'A partir de 1º de janeiro de 2028, parte da tarifa de rede depende da potência disponível na sua casa, não do horário de uso. A partir de 1º de janeiro de 2030 há três blocos: ponta 17:00\u2060–\u206022:00, dia 07:00\u2060–\u206017:00, noite 22:00\u2060–\u206007:00.',
            ),
            (
              'A tarifa noturna exclusiva acaba em 1º de janeiro de 2028',
              'Então acaba de vez a tarifa noturna exclusiva para o boiler ou o aquecimento por acumulação, e também o sinal que os liga. Até lá, a rede liga esse boiler: ele não precisa de timer.',
            ),
            _bateriaContas,
            (
              'Use a secadora quando estiver em casa',
              'Os bombeiros recomendam isso. Tenha um detector de fumaça funcionando.',
            ),
            // Belgium editor, research of 27 November 2026.
            (
              'Julho é o mês mais ensolarado, não junho',
              'Em junho os dias são mais longos, mas é em julho que o sol brilha mais, em média. É o que mede o instituto meteorológico belga (KMI) em Uccle.',
            ),
            (
              'Contrato dinâmico: um preço a cada 15\u00A0minutos',
              'Com um contrato dinâmico, o preço da sua energia muda a cada quarto de hora. Os preços de amanhã são divulgados um dia antes. Você precisa de um medidor digital.',
            ),
            (
              'Aquecedor com bomba de calor: água quente solar',
              'Um aquecedor de água com bomba de calor gasta muito menos energia do que um elétrico comum. Deixe ele aquecer a água quando os painéis produzem, perto do meio-dia.',
            ),
            (
              'Injetar na rede não conta para o seu pico',
              'Na tarifa de capacidade só conta a energia que você tira da rede. Se os seus painéis injetarem muita energia, o seu pico não aumenta.',
            ),
            (
              'Tarifas de rede 2027: cerca de €\u00A0498 por ano',
              'Em 2027, uma família média em Flandres paga cerca de €\u00A0498 de tarifas de rede pela energia, com imposto. São €\u00A035 a mais do que em 2026.',
            ),
            (
              'Um medidor digital para todos até julho de 2029',
              'Até 1º\u00A0de julho de 2029, todos os medidores antigos de Flandres precisam ser trocados por um medidor digital.',
            ),
            (
              'O Stroomvoorspeller mostra o sol e o vento',
              'Este site do governo flamengo estima a cada hora quanta energia vem do sol e do vento, também por município. Há também uma previsão para amanhã.',
            ),
            (
              'Tarif Impact: três preços por dia',
              'Com um medidor digital você pode pedir ao seu fornecedor a tarif Impact. A rede custa menos das 01:00 às 07:00 e das 11:00 às 17:00, e mais das 17:00 às 22:00.',
            ),
            (
              'O fim de semana também tem horas caras',
              'Desde 2026 o fim de semana não é mais todo barato na tarifa dia/noite. Também no sábado e no domingo a energia custa mais das 07:00 às 11:00 e das 17:00 às 22:00.',
            ),
            (
              'Medidor digital: grátis, para todos até o fim de 2029',
              'Trocar um medidor antigo por um digital é grátis. Até 31\u00A0de dezembro de 2029, todos os medidores da Valônia devem ser digitais.',
            ),
            (
              'Bruxelas: medidor inteligente a pedido, sem custo extra',
              'Cada família de Bruxelas pode pedir à Sibelga que instale um medidor inteligente sem custo extra. Você só paga por uma nova ligação ou por um medidor a mais.',
            ),
            (
              'Bruxelas: o fim de semana todo em tarifa baixa',
              'Com um medidor dia/noite em Bruxelas você paga a tarifa baixa à noite, o fim de semana todo e nos feriados oficiais. A tarifa alta só vale nos dias úteis, durante o dia.',
            ),
          ],
        Country.de => const [
            (
              'Consumir a sua própria energia é o que mais compensa',
              'Os novos sistemas pequenos recebem cerca de 7,7 centavos por cada kWh enviado para a rede (2026). A energia da rede custa em média cerca de 37 centavos. Por isso, cada kWh que você consome vale muito mais.',
            ),
            (
              'Lei dos picos solares: use energia ao meio-dia',
              'Desde 25 de fevereiro de 2025, os novos sistemas sem medidor inteligente só podem enviar para a rede até 60% da sua potência de pico. Com medidor inteligente, não tem remuneração quando os preços na bolsa estão negativos.',
            ),
            (
              'Solar de varanda: a energia injetada quase não rende',
              'Os sistemas de varanda podem ter até 800 W de inversor e 2000 W de painéis. Registre no Marktstammdatenregister. A energia que vai para a rede quase nunca é paga.',
            ),
            _umDeCadaVez,
            (
              'Bateria residencial: faça as contas primeiro',
              'Uma bateria não compensa em todas as casas. Depende do preço da energia, do que você recebe pela injeção e de quanta energia você gasta à noite.',
            ),
            (
              'Use a secadora só com alguém em casa',
              'A Stiftung Warentest recomenda não deixar a secadora funcionando sem ninguém olhando, por exemplo quando você sai de casa. Coloque um detector de fumaça no cômodo onde ela fica.',
            ),
            (
              'Carregador ou bomba de calor: a rede pode limitá-lo',
              'A distribuidora pode limitar a potência de novos carregadores, bombas de calor e baterias, mas nunca desligá-los. Uma tarifa de rede mais barata por horário só existe com um desses aparelhos. Ela vale então para toda a energia do mesmo medidor.',
            ),
            // Weetjes editor for Germany, research of 27 November 2026.
            (
              'Sem imposto sobre valor agregado nos painéis e na bateria',
              'Você não paga IVA (imposto sobre valor agregado) por painéis solares na sua casa ou perto dela. Vale também para o inversor, a instalação e uma bateria residencial.',
            ),
            (
              'Inquilino ou condômino: você pode pedir painéis de varanda',
              'O proprietário deve, em princípio, permitir painéis de varanda; uma aparência diferente não basta para dizer não, decidiu o Tribunal Federal de Justiça. Num condomínio, os proprietários também devem permitir, mas decidem como.',
            ),
            (
              'Sem imposto de renda sobre sua energia solar',
              'O que painéis de até 30 kWp numa casa unifamiliar rendem é isento de imposto de renda. Também o pagamento pela energia que você envia para a rede.',
            ),
            (
              'Todo fornecedor precisa oferecer uma tarifa dinâmica',
              'Desde 2025, todo fornecedor de energia precisa oferecer uma tarifa dinâmica. Para isso você precisa de um medidor inteligente. Você pode pedir um; um valor único de até 100 euros é considerado razoável.',
            ),
            (
              'O preço na bolsa muda a cada quarto de hora',
              'Desde outubro de 2025, a bolsa de energia define um preço para cada quarto de hora. As ofertas para o dia seguinte precisam chegar até as 12:00, então à tarde os preços de amanhã já são conhecidos.',
            ),
            (
              '573 horas com preço negativo',
              'Em 2025, o preço da energia na bolsa ficou negativo durante 573 horas, mais do que em 2024 (457 horas). Com uma tarifa dinâmica, essas horas são o momento mais barato para lavar roupa.',
            ),
            (
              'Muito menos sol no inverno',
              'Em junho e julho caem em média mais de 160 kWh de luz solar em cada metro quadrado; em dezembro, menos de 20 kWh. Seus painéis produzem muito menos no inverno.',
            ),
            (
              'Dias frios e ensolarados são bons para os painéis',
              'Os painéis solares funcionam melhor quando está frio. Um dia limpo e frio gera por isso bastante energia.',
            ),
            (
              'Uma lavagem curta não economiza energia',
              'Um programa curto economiza tempo, não energia. A temperatura conta muito mais do que a duração. Para roupa comum, escolha o programa Eco.',
            ),
            (
              'Lava-louças: não enxágue antes',
              'Uma lava-louças cheia no programa Eco gasta menos do que lavar à mão. Não enxágue a louça antes, principalmente não com água quente.',
            ),
            (
              '2025: ano recorde de energia solar',
              'Em 2025, 16% da energia produzida na Alemanha veio de painéis solares: 70,1 bilhões de kWh. É o valor mais alto em um ano inteiro desde o início da contagem, em 2018.',
            ),
            (
              'Compartilhar sua energia solar',
              'Desde 1º de junho de 2026, sua distribuidora precisa permitir compartilhar a energia do seu sistema com outras pessoas na área da rede dela (energy sharing). O resto da energia elas continuam comprando de um fornecedor.',
            ),
          ],
        Country.at => const [
            (
              'O autoconsumo costuma valer mais',
              'Muitos fornecedores pagam só cerca de 2⁠–⁠6 centavos por cada kWh injetado (2026). A OeMAG paga o preço de mercado, definido de novo todo mês. A energia da rede custa muito mais.',
            ),
            (
              'Instalações novas: injeção limitável a 70%',
              'Em instalações novas ou ampliadas, a distribuidora pode limitar a injeção a 70% da potência dos painéis. Uma casa injeta assim só cerca de 2% a menos por ano. No meio do dia com sol, consuma mais a sua energia.',
            ),
            _umDeCadaVez,
            (
              'Bateria residencial: faça as contas primeiro',
              'Uma bateria muitas vezes leva muitos anos para se pagar. Alguns estados dão subsídio, por exemplo o Burgenland. Faça as contas com o seu próprio consumo.',
            ),
            _secarComAlguem,
            (
              'Verão: rede mais barata das 10:00 às 16:00',
              'De 1º de abril a 30 de setembro, a tarifa de rede por kWh fica 20% mais baixa todo dia das 10:00 às 16:00 (2026). Esse horário volta em 2027. Você precisa de um medidor inteligente que meça o consumo a cada quarto de hora.',
            ),
            // Austria weetjes editor, 27 November 2026 (sources in
            // weetjes_bronnen.dart).
            (
              'Compartilhar energia solar sem criar associação',
              'Com a nova lei de eletricidade (ElWG), você pode compartilhar energia solar também por um contrato entre pessoas (P2P). Não é mais preciso criar uma associação. Vocês combinam o preço, que pode até ser de graça.',
            ),
            (
              'Comunidade de energia: menos taxas na energia compartilhada',
              'Numa comunidade de energia renovável (EEG), a energia compartilhada não paga imposto sobre a eletricidade nem a contribuição para renováveis. Na zona local ou regional, a tarifa de rede também é menor.',
            ),
            (
              'Um pico curto ao ligar não conta sozinho',
              'Para o novo preço do seu maior pico vale a média de um quarto de hora inteiro. Alguns minutos de muita potência ao ligar um aparelho não deixam esse quarto de hora caro sozinhos.',
            ),
            (
              'Desde outubro de 2027: rede mais barata em noites de inverno',
              'De 1º de outubro a 31 de março, a tarifa de rede será menor toda noite das 23:00 às 05:00, pela primeira vez em outubro de 2027. A distribuidora precisa conseguir ler seu medidor inteligente a cada quarto de hora.',
            ),
            (
              'Medição a cada 15 minutos: muitas vezes você ativa',
              'Para a tarifa de rede mais barata no verão, você precisa de um medidor inteligente que meça a cada quarto de hora. Em geral, você pode ativar isso no portal do cliente.',
            ),
            (
              'Um contrato dinâmico não serve para todos',
              'Com um contrato dinâmico, o preço muda a cada hora ou até a cada quarto de hora, e você só fica sabendo dos preços no dia anterior. Se você usa energia mais cedo de manhã e à noite, segundo o ministério uma tarifa fixa provavelmente é melhor.',
            ),
            (
              'Tarifa social: 6 centavos de euro por kWh de energia',
              'Se você é isento da taxa ORF (não como estudante), paga só 6 centavos de euro por kWh pela energia, até 2.900 kWh por ano. Rede, impostos e taxas vêm à parte.',
            ),
            (
              'Bomba de calor: até € 5.000 de subsídio em 2027',
              'Se você trocar um aquecimento a óleo, gás, carvão ou aquecedores elétricos de acumulação por uma bomba de calor, recebe até € 5.000 em 2027, enquanto houver verba. Peça antes de encomendar: serviço feito antes não conta.',
            ),
            (
              'O sol varia muito de uma região para outra',
              'Em Neusiedl am See o sol brilha em média cerca de 2.100 horas por ano; em Krimml, só cerca de 1.360 horas. A energia solar que você gera depende muito de onde você mora.',
            ),
            (
              'Cerca de 11 GW de painéis solares',
              'No fim de 2025, a Áustria tinha cerca de 11 GW de painéis solares. Só em 2025 entraram cerca de 1,8 GW.',
            ),
            (
              'Mais carros elétricos do que a gasolina e diesel juntos',
              'Em outubro de 2026 foram emplacados na Áustria 8.434 carros elétricos novos. Pelo segundo mês seguido, foram mais do que os carros novos a gasolina e diesel juntos.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Solar plug-in: menos de 800 W',
              'Abaixo de 800 watts você não precisa de contrato de acesso à rede. Avise a distribuidora duas semanas antes de ligar.',
            ),
            (
              'A partir de 2027: seu quarto de hora mais alto vai contar',
              'A partir de 2027, a distribuidora também cobra pelo seu quarto de hora mais alto do mês. A data de início varia conforme a área de rede. No máximo em 1º de julho de 2028 vale para todos. Ligue os aparelhos grandes um depois do outro: assim o pico fica baixo.',
            ),
          ],
        Country.ch => const [
            (
              'Consumir a sua própria energia rende cerca de 15⁠–⁠20 Rp a mais por kWh do que injetá-la',
              'Em 2026, a energia da rede custa cerca de 27,7 Rp por kWh (mediana). A energia solar injetada rende 6⁠–⁠13 Rp, conforme a sua distribuidora.',
            ),
            (
              'Consumir a sua própria energia é o que mais compensa',
              'A partir de 1º de janeiro de 2027, a energia da rede custa cerca de 26,5 Rp por kWh (mediana). A energia injetada rende muito menos, então consumi-la economiza mais.',
            ),
            (
              "Muitas distribuidoras: injeção de no máximo 70%",
              "Muitas distribuidoras (como a CKW e a WWZ) só deixam instalações novas e as que têm um inversor novo injetar até 70% da potência dos painéis. Desde 1º de janeiro de 2026, a lei permite que elas cortem assim no máximo 3% da produção anual. No meio do dia com sol, consuma mais a sua energia.",
            ),
            (
              'A partir de 2027, a injeção pode ser paga a preço de mercado',
              'A partir de 1º de janeiro de 2027, a sua distribuidora pode pagar o preço do momento em que você injeta. Ao meio-dia, com sol, esse preço muitas vezes é baixo. Os sistemas pequenos mantêm um mínimo legal.',
            ),
            (
              'Confira a sua tarifa noturna e do meio-dia',
              'Muitas distribuidoras estão acabando com a tarifa noturna barata. Algumas agora deixam o meio-dia mais barato. Veja a sua tabela de tarifas antes de ligar máquinas à noite.',
            ),
            (
              'Solar plug-in: até 600 W',
              'Os pequenos sistemas solares plug-in são permitidos até 600 watts. Avise a distribuidora antes de ligar.',
            ),
            _umDeCadaVez,
            _bateriaContas,
            _secarComAlguem,
            // Switzerland weetjes editor, research of 27 November 2026:
            // sources in data/weetjes_bronnen.dart.
            (
              "Dividir energia solar com vizinhos: 40% a menos de rede",
              "Desde 1º de janeiro de 2026 você pode formar com vizinhos da mesma área de rede uma comunidade elétrica local (LEG). Pela energia solar dividida você paga 40% a menos de tarifa de rede, ou 20% se ela precisar passar por um transformador.",
            ),
            (
              "Sistemas pequenos: pelo menos 6 Rp por kWh",
              "Sistemas abaixo de 30 kW recebem por lei pelo menos 6 Rp por kWh pela energia solar injetada. Se o preço de mercado for mais baixo, a distribuidora paga a diferença a cada trimestre.",
            ),
            (
              "Painéis bem inclinados: um bônus",
              "Seus painéis têm pelo menos 75 graus de inclinação, como numa fachada? Então a Pronovo soma um bônus ao subsídio único: 400 CHF por kW se estiverem integrados à fachada, 200 CHF por kW se estiverem montados nela.",
            ),
            (
              "Subsídio único a partir de 2 kW",
              "O subsídio único da Pronovo é só para sistemas de pelo menos 2 kW em local fixo. Um painel pequeno plug-in não tem direito.",
            ),
            (
              "2027: energia e rede custam quase o mesmo",
              "Em 2027 uma casa típica paga cerca de 11,35 Rp por kWh pela energia e 10,94 Rp pela rede (mediana). A tarifa do seu município está em strompreis.elcom.admin.ch.",
            ),
            (
              "Tarifas de rede dinâmicas já são permitidas",
              "Desde 2026 a distribuidora pode cobrar uma tarifa de rede dinâmica que premia o consumo quando a rede está tranquila. Se for a tarifa padrão dela, também precisa oferecer uma tarifa sem parte dinâmica.",
            ),
            (
              "Máquina de lavar: cerca de 10% da sua energia",
              "Uma máquina de lavar roupa gasta em média cerca de 10% da energia de uma casa. Escolha o programa eco a 20\u2060–\u206030 graus: demora mais, mas o programa rápido gasta muito mais energia e água.",
            ),
            (
              "A lava-louças vence a lavagem à mão",
              "Uma lava-louças moderna gasta metade da água e um quarto a menos de energia do que lavar a mesma louça à mão. Ligue só quando estiver cheia e não enxágue antes.",
            ),
            (
              "A energia solar cobre quase 14% do consumo",
              "Em 2025 os painéis solares na Suíça produziram 7948 GWh. São 13,7% de toda a energia elétrica consumida no país naquele ano.",
            ),
            (
              "Em abril a energia solar valia só 2,3 Rp",
              "Em abril de 2026 a energia solar valia no mercado, em média, só 2,3 Rp por kWh (sem impostos). A energia da rede custa mais de dez vezes isso. Na primavera, usar a sua compensa ainda mais.",
            ),
            (
              "Veja quanto sol bate no seu telhado",
              "No sonnendach.ch o governo federal mostra para cada telhado quanta energia elétrica e calor ele pode gerar. Também há uma versão para fachadas.",
            ),
            (
              "Um carro fica parado 23 horas por dia",
              "Segundo a EnergieSchweiz, um carro fica parado em média 23 horas por dia. Então muitas vezes dá tempo de carregar um carro elétrico com sol.",
            ),
          ],
        Country.li => const [
            (
              'Pergunte quanto você recebe pela energia injetada',
              'Compare o que você recebe pela energia injetada com o preço da sua energia. Se a energia da rede custar mais, consumir a sua é o que mais economiza.',
            ),
            _umDeCadaVez,
            _bateriaContas,
            _secarComAlguem,
            (
              'A partir de 2027: conta o seu quarto de hora mais alto',
              'A partir de 1º de janeiro de 2027, com a Liechtensteinische Kraftwerke (LKW) você paga também pelo quarto de hora do mês em que usa mais energia ao mesmo tempo: 2,10 CHF por kW. Das 17:00 às 22:00 cada kWh custa 2,10 Rp a mais.',
            ),
            // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
            (
              'Injeção: o preço da bolsa a cada quarto de hora',
              'Na remuneração a preço de mercado da LKW, a energia injetada recebe o preço da bolsa de cada quarto de hora, mas nunca menos que zero. Nas tardes de sol esse preço costuma ser baixo: aí consumir a sua compensa mais.',
            ),
            (
              '303 horas com preço abaixo de zero',
              'Em 2025 o preço na bolsa de energia ficou abaixo de zero por 303 horas. Com tantos painéis solares, isso acontece cada vez mais. O mais baixo foi em 11 de maio entre 13:00 e 14:00.',
            ),
            (
              'A rede custa menos no verão',
              'Em 2027 a rede da LKW custa 6,70 Rp por kWh de 1º de abril a 30 de setembro. De outubro a março são 8,80 Rp por kWh (sem impostos).',
            ),
            (
              'LKWfree: a partir de 2027, um preço por quarto de hora',
              'A partir de 2027 a tarifa dinâmica LKWfree segue o preço da bolsa de cada quarto de hora, mais 1,40 Rp por kWh. Você vê os preços de amanhã um dia antes.',
            ),
            (
              'Outra tarifa? Só em 1º de janeiro ou 1º de julho',
              'Na LKW você só pode trocar de tarifa em 1º de janeiro ou 1º de julho. Avise com dois meses de antecedência: para 1º de julho, até o fim de abril.',
            ),
            (
              'Painéis solares: 650 CHF por kWp do governo',
              'Em um telhado existente o governo dá 650 CHF por kWp, ou seja 6500 CHF por 10 kWp. O município costuma somar até o mesmo valor. Pergunte no seu município.',
            ),
            (
              'Subsídio? Primeiro a aprovação, depois a obra',
              'Só comece os painéis solares ou a bomba de calor depois que o subsídio for aprovado. Se começar antes, você perde o direito ao subsídio.',
            ),
            (
              'Aquecedor de água com bomba de calor: 750 CHF de subsídio',
              'Para um aquecedor de água com bomba de calor, o governo dá 750 CHF. Só um aquecedor por moradia recebe o subsídio.',
            ),
            (
              'Um em cada três prédios gera energia solar',
              'No fim de 2025 o Liechtenstein tinha 3852 sistemas solares, com 87,1 MWp no total. Assim, cerca de um terço dos prédios gera sua própria energia solar.',
            ),
            (
              'Lave a 20 graus',
              'Roupa pouco suja fica bem limpa a 20 graus, diz a LKW. Isso economiza até 70% de energia em relação a lavar a 60 graus.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Solar plug-in: até 600 W',
              'Os pequenos sistemas solares plug-in são permitidos até 600 watts. Registre o seu na LKW. A LKW adapta o seu medidor de graça.',
            ),
          ],
        Country.lu => const [
            (
              'Injetar ou consumir?',
              'Veja quanto você recebe pela energia injetada e compare com o preço da sua energia. Se a energia da rede custar mais, consumir a sua é o que mais compensa.',
            ),
            _umDeCadaVez,
            _bateriaContas,
            _secarComAlguem,
            // Weetjes editor Luxembourg (27 November 2026): sources in
            // data/weetjes_bronnen.dart.
            (
              'Pagamento fixo para sistemas a partir de 2027',
              'Se o seu sistema de até 10 kWp começar a injetar na rede em 2027, o pagamento fixo é de 0,1293 euro por kWh. De 10 a 30 kWp, é de 0,1215 euro.',
            ),
            (
              'Klimabonus ou pagamento fixo',
              'Se você receber o Klimabonus para painéis solares novos, abre mão de um pagamento fixo pela energia injetada na rede. O excedente você ainda pode vender a preço de mercado.',
            ),
            (
              'Klimabonus descontado na nota',
              'A partir de 1º de janeiro de 2027, o Klimabonus para painéis solares novos, com ou sem bateria, pode ser descontado direto na nota. A empresa tem que repassar o valor total a você como desconto.',
            ),
            (
              'Bateria residencial: até 2.250 euros de Klimabonus',
              'Por uma bateria residencial junto aos seus painéis solares você recebe o Klimabonus. Ela precisa ter pelo menos 2 kWh; a partir de 9 kWh você recebe o máximo de 2.250 euros.',
            ),
            (
              'Bomba de calor: Klimabonus maior até o fim de junho de 2027',
              'Se você encomendar uma bomba de calor para uma casa existente até 30 de junho de 2027, o Klimabonus é maior. A nota precisa então ser emitida até 31 de dezembro de 2028.',
            ),
            (
              'Seu medidor inteligente mede a cada quinze minutos',
              'O medidor Smarty da Creos registra seu consumo de energia a cada quinze minutos. Ele tem uma entrada para uma tela separada ou um sistema de casa inteligente.',
            ),
            (
              'Julho: seis vezes mais sol que dezembro',
              'Segundo a MeteoLux, em julho o sol brilha em média cerca de seis vezes mais tempo do que em dezembro. Então seus painéis geram muito menos no inverno.',
            ),
            (
              'O sol é a maior fonte de energia elétrica',
              'Em 2025, 34% da energia elétrica gerada em Luxemburgo veio do sol. Pela primeira vez, a solar passou a eólica.',
            ),
            (
              'Sistema antigo? Mude para o autoconsumo sem custo',
              'Seu sistema mais antigo injeta toda a energia na rede? Você pode passar a usá-la sem custo extra. Para isso, fale com a sua distribuidora.',
            ),
            (
              'Secadora: escolha “pronto para passar”',
              'O programa “pronto para passar” gasta menos energia que “pronto para o armário”. Melhor ainda: seque a roupa ao ar livre e centrifugue bem antes.',
            ),
            (
              'Ajuda no preço da energia também em 2027',
              'O governo combinou continuar pagando 4 centavos de euro por kWh (com IVA) do seu preço da energia em 2027. Vale para casas que consomem menos de 25.000 kWh por ano.',
            ),
            (
              'Custos de rede: atenção à potência',
              'Desde 1º de janeiro de 2025, cada casa tem uma potência de referência. Se você usa mais energia ao mesmo tempo, essa parte a mais custa mais por kWh. Para a maioria das casas, por enquanto faz pouca diferença. Ajuda ligar os aparelhos um depois do outro.',
            ),
          ],
        Country.gb => const [
            (
              'Sua energia solar vale mais do que exportar',
              'Cada unidade (kWh) que você consome economiza cerca de 33p com o teto de preços de janeiro⁠–⁠março de 2027. A maioria das tarifas de exportação paga entre 3p e 15p por unidade.',
            ),
            (
              'Veja quanto a sua tarifa de exportação paga',
              'Os grandes fornecedores têm que pagar mais de 0p por cada unidade que você exporta. Alguns pagam só cerca de 3p; as tarifas para os próprios clientes muitas vezes pagam de 12p a 15p. O seu fornecedor de exportação não precisa ser o seu fornecedor de energia.',
            ),
            (
              'Feed-in Tariff antiga? Cada unidade que você consome conta',
              'Com uma Feed-in Tariff antiga e sem medidor de exportação, a sua exportação normalmente conta como metade do que os painéis produzem. Consumir mais em casa não diminui esse pagamento.',
            ),
            (
              'O solar plug-in é permitido desde 27 de agosto de 2026',
              'Na Inglaterra, na Escócia e no País de Gales você pode usar um kit plug-in aprovado de até 800 W por casa. Compre um kit completo. Na Irlanda do Norte ainda não é permitido.',
            ),
            (
              'Sem IVA na energia até 31 de março de 2027',
              'Não tem IVA na energia residencial de 1º de outubro de 2026 a 31 de março de 2027. Painéis solares e baterias instalados por um instalador também têm IVA de 0% até lá.',
            ),
            (
              'Irlanda do Norte: consumir é o que mais compensa',
              'A Power NI cobra cerca de 34p por unidade com IVA desde julho de 2026. Pela exportação ela paga 11,88p por unidade de 1º de outubro de 2026 a 30 de setembro de 2027, uma vez por ano.',
            ),
            (
              'Carro elétrico: o carregador pode começar mais tarde',
              'Os novos carregadores de casa evitam por padrão os horários de maior demanda nos dias úteis. Você pode mudar isso. Eles também podem começar até meia hora depois do horário definido. A recarga pode começar depois da hora mostrada.',
            ),
            (
              'Use a secadora só com alguém em casa',
              'Os bombeiros da Cornualha recomendam nunca deixar a máquina de lavar roupa ou a secadora funcionando à noite ou sem ninguém olhando. Os bombeiros de Londres recomendam limpar o filtro da secadora depois de cada uso.',
            ),
            (
              'Secadora com bomba de calor? Veja o recall',
              'Os bombeiros de Londres pedem para parar de usar certas secadoras com bomba de calor da Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona e Montpellier. Verifique a sua e mande ajustá-la.',
            ),
            // GB weetjes editor (27 November 2026): ten sourced facts,
            // see weetjes_bronnen.dart.
            (
              'Economy 7: as horas baratas costumam ser à noite',
              'Com o Economy 7 você tem sete horas mais baratas toda noite, geralmente das 00:00 às 07:00. As horas exatas dependem do fornecedor e do medidor. Confira a sua conta.',
            ),
            (
              'A energia é mais cara no começo da noite',
              'No mercado atacadista, a energia costuma ser mais cara no pico da noite e mais barata de madrugada. A Ofgem indica das 16:00 às 19:00 como o pico da noite.',
            ),
            (
              'Ganhe por usar menos energia no horário de pico',
              'Com o Demand Flexibility Service da NESO, que opera o sistema elétrico, o seu fornecedor pode recompensar você por usar menos energia no horário de pico. Você precisa de um medidor inteligente. Não participar não custa nada.',
            ),
            (
              'Quão limpa é a sua energia? Veja dias antes',
              'A NESO prevê para cada região da Grã-Bretanha quão limpa é a energia, com mais de quatro dias de antecedência, em carbonintensity.org.uk. Ligue os aparelhos quando a energia estiver mais limpa.',
            ),
            (
              'Início programado: no máximo um dia antes',
              'Por lei, o início programado de uma lavadora, lava e seca ou lava-louças nova não pode ser programado com mais de um dia de antecedência. Então programe no máximo na véspera das horas de sol.',
            ),
            (
              'Painel plug-in na Inglaterra: não em madeira',
              'Sem licença de obra, um kit solar plug-in na Inglaterra não pode ser preso em parede, varanda, cerca ou portão de madeira, nem em revestimento de madeira. Escolha um lugar que não seja de madeira.',
            ),
            (
              'Sem imposto de renda sobre a energia solar que você vende',
              'Você não paga imposto de renda pela energia que vende dos painéis da sua casa. A condição: você não pretende gerar muito mais energia do que a sua casa usa.',
            ),
            (
              'Shetland: maio tem mais sol que junho',
              'Em Lerwick, nas Shetland, o sol brilha em média cerca de 192 horas em maio, mais que em junho (148 horas). Em dezembro são só cerca de 21 horas.',
            ),
            (
              'Irlanda do Norte: o Economy 7 muda com o relógio',
              'Na Power NI as sete horas baratas vão das 01:00 às 08:00 no horário de inverno e das 02:00 às 09:00 no horário de verão. Elas mudam quando o relógio muda.',
            ),
            (
              'Irlanda do Norte: maio é o mês mais ensolarado',
              'Na Irlanda do Norte o sol brilha mais em maio e menos em dezembro. Julho e agosto costumam ter menos sol do que você imagina, com mais nuvens e vento oeste.',
            ),
          ],
        Country.fr => const [
            (
              'Sua energia solar vale cerca de € 0,19 por kWh',
              'A energia da rede custa cerca de € 0,20 por kWh (tarif Bleu Base desde 1º de agosto de 2026). Os novos sistemas (desde 5 de junho de 2026) recebem só € 0,011 por cada kWh enviado para a rede.',
            ),
            (
              'Acabou o prêmio solar para novos sistemas',
              'Desde 5 de junho de 2026, os novos sistemas não recebem mais a “prime à l’autoconsommation”, e o pagamento da injeção caiu para € 0,011 por kWh. Os contratos mais antigos mantêm a sua tarifa por 20 anos.',
            ),
            (
              'As horas baratas estão passando para a tarde',
              'A Enedis está passando parte das “heures creuses” para a tarde, conforme a estação do ano. Veja a sua conta de luz: os seus horários podem ter mudado.',
            ),
            (
              'Kit solar plug-in: avise a Enedis primeiro',
              'Um kit solar plug-and-play tem que ser declarado à Enedis com o acordo gratuito CACSI. A energia que você envia para a rede não é paga. Por isso, ligue as máquinas enquanto o kit produz.',
            ),
            (
              'Tempo: guarde o sol para os dias vermelhos',
              'Com a opção Tempo, a energia no horário de pico nos 22 dias vermelhos custa mais de € 0,70 por kWh. Num dia vermelho, use as máquinas com energia solar ou nas horas baratas (cerca de € 0,16 por kWh), ou espere um dia azul.',
            ),
            (
              'Use a secadora só quando estiver em casa',
              'Um bombeiro recomenda não usar a secadora quando você está fora ou dormindo. Limpe o filtro de fiapos depois de cada uso. Toda casa precisa de um detector de fumaça.',
            ),
            // French weetjes editor (research of 27 November 2026).
            (
              'Painéis no telhado? Primeiro a prefeitura',
              'Para instalar painéis solares em um telhado, você primeiro entrega uma “déclaration préalable” na mairie. Com o processo completo, a prefeitura tem 1 mês para responder. Sem resposta no prazo, em geral é um sim.',
            ),
            (
              'IVA de 5,5% em pequenos sistemas solares',
              'Painéis de até 9 kW em uma moradia têm IVA de 5,5% em vez de 20%. O instalador precisa ser certificado e a energia deve ser usada no local. Uma bateria não está incluída.',
            ),
            (
              'Até 3 kWp: sem imposto sobre a energia vendida',
              'O dinheiro da energia de um sistema de até 3 kWp é isento de imposto de renda e de contribuições sociais. Vale para vender tudo ou só o excedente, se o sistema não for para o seu trabalho.',
            ),
            (
              'Tempo: a cor de amanhã às 10:30',
              'Todo dia às 10:30, a RTE publica a cor Tempo do dia seguinte. Assim você sabe a tempo se é melhor ligar a máquina de lavar hoje ou amanhã.',
            ),
            (
              '24 e 31 de dezembro nunca são vermelhos',
              'Desde 1º de novembro de 2026, 24 e 31 de dezembro não podem mais ser dias Tempo vermelhos. Ainda podem ser azuis ou brancos.',
            ),
            (
              'Sempre pelo menos 5 horas baratas à noite',
              'Mesmo com horas baratas à tarde, você mantém pelo menos 5 horas baratas seguidas à noite, entre 23:00 e 07:00.',
            ),
            (
              'Aquecedor de água com timer? Ajuste por conta própria',
              'Um aquecedor de água ligado ao medidor segue sozinho as novas horas baratas. Se você usa um timer manual, lembre de mudar quando as suas horas mudarem.',
            ),
            (
              'A tarifa regulada muda em fevereiro e agosto',
              'A tarifa Bleu muda duas vezes por ano, em fevereiro e em agosto. Veja então se deslocar o consumo ainda economiza o mesmo.',
            ),
            (
              'Ao meio-dia a energia às vezes custa menos que nada',
              'Em 2025, o preço no atacado foi negativo por 513 horas, principalmente ao meio-dia de abril a agosto. Com preço fixo, você não vê isso na sua conta.',
            ),
            (
              'O sul tem quase o dobro de sol',
              'Brest e Rouen têm cerca de 1.500 horas de sol por ano, Marselha cerca de 2.800. Quanto mais ao sul você mora, mais energia seus painéis produzem.',
            ),
            (
              'EcoWatt: a previsão do tempo da energia',
              'O EcoWatt, da RTE e da ADEME, mostra o quanto a rede está carregada. Verde: sem alerta. Laranja: a rede está apertada. Vermelho: muito apertada, e haverá cortes se o consumo não cair.',
            ),
            (
              'Bateria em casa: raramente compensa na França',
              'Segundo o photovoltaique.info, uma bateria para a sua própria energia solar raramente compensa na França, porque custa caro. Prefira ligar seus aparelhos quando o sol brilha.',
            ),
          ],
        Country.dk => const [
            (
              'Consumir a sua energia solar ainda compensa mais do que vender',
              'O excedente é pago ao preço de mercado por hora, muitas vezes só cerca de 20 øre por kWh ao meio-dia na primavera. Comprar energia custa muito mais, porque se somam as tarifas de rede e o IVA.',
            ),
            (
              'Evite 17:00⁠–⁠21:00 no inverno',
              'De 1º de outubro a 31 de março, a maioria das distribuidoras cobra a tarifa mais alta das 17:00 às 21:00. Na Radius, no inverno de 2026\u2060–\u206027, são cerca de 100 øre por kWh, contra cerca de 11 øre à noite.',
            ),
            (
              'O imposto sobre a energia é quase zero em 2026 e 2027',
              'A elafgift é cerca de 1 øre por kWh de 1º de janeiro de 2026 a 31 de dezembro de 2027. Antes era cerca de 90 øre. A energia está mais barata, então passar o consumo para as horas de sol economiza um pouco menos.',
            ),
            (
              'Painéis de varanda: não numa tomada comum',
              'Na Dinamarca, os painéis solares não podem ser ligados com um plugue e uma tomada comuns. Os painéis de varanda só são permitidos se um eletricista autorizado ligar como um sistema normal.',
            ),
            (
              'Secadora: detector de fumaça e filtro limpo',
              'Segundo a Bolius, um detector de fumaça funcionando pode salvar vidas num incêndio: teste-o com frequência. Limpe o filtro de fiapos da secadora depois de cada uso.',
            ),
            (
              'A tarifa de rede muda ao longo do dia',
              'Segundo a Forbrugerrådet Tænk, a tarifa de rede muda ao longo do dia, com preço fixo ou variável. No inverno ela costuma ser mais alta das 17:00 às 21:00. Passe o que puder para as horas mais baratas.',
            ),
            // Denmark weetjes editor (27 November 2026): researched facts with official sources.
            (
              'Não desligue o freezer nos horários caros',
              'A agência dinamarquesa de energia diz: não desligue o freezer para economizar umas coroas. Os alimentos duram menos, e depois o freezer gasta mais energia para esfriar de novo.',
            ),
            (
              'Um programa eco longo gasta menos',
              'Um programa curto da lava-louças muitas vezes gasta mais energia do que um programa eco longo, diz a Sparenergi. Escolha o eco e deixe funcionar com calma enquanto faz sol.',
            ),
            (
              'O início programado quase não custa nada',
              'Uma máquina de lavar esperando a hora de início gasta só alguns watts, diz a Sparenergi. Começar mais tarde vale a pena mesmo com preço fixo por kWh: o transporte da energia é mais barato à noite.',
            ),
            (
              'Mais sol perto do Kattegat e em Bornholm',
              'Na Dinamarca o sol brilha em média cerca de 1.669 horas por ano (1991–2020). A região do Kattegat e Bornholm têm mais sol, o centro da Jutlândia menos.',
            ),
            (
              'Em junho, cinco vezes mais sol que em dezembro',
              'Normalmente o sol brilha cerca de 227 horas em junho e só cerca de 43 horas em dezembro (DMI, 1991–2020). Por isso, no inverno os painéis geram muito menos.',
            ),
            (
              'Os painéis funcionam mesmo sem sol visível',
              'A Dinamarca não é o país com mais horas de sol. Mesmo assim, a energia solar funciona bem lá, diz a Energistyrelsen: o sol não precisa estar visível para os painéis gerarem energia.',
            ),
            (
              'O primeiro parque eólico no mar do mundo',
              'O primeiro parque eólico no mar do mundo é dinamarquês: Vindeby, perto de Lolland, de 1991. Hoje mais de 40% da eletricidade dinamarquesa vem do vento.',
            ),
            (
              'Cerca de 175.000 sistemas solares',
              'Em 30 de setembro de 2026, a Dinamarca tinha 175.455 sistemas solares ligados à rede, no total cerca de 5.468\u00A0MW.',
            ),
            (
              'Um em cada quatro carros é elétrico',
              'No fim de outubro de 2026, a Dinamarca tinha 741.200 carros elétricos: 24,9% de todos os carros. Quase 9 em cada 10 são de famílias.',
            ),
            (
              'Carro numa tomada: no máximo 6\u00A0A',
              'Uma tomada dinamarquesa comum só aguenta 6\u00A0A por muito tempo, diz a Sikkerhedsstyrelsen. Melhor: um circuito de recarga com DR próprio, feito por um eletricista autorizado (Bolius).',
            ),
            (
              'Dedução pela instalação de painéis ou bomba de calor',
              'A mão de obra para painéis solares (também com bateria) ou uma bomba de calor conta para o håndværkerfradrag: até 9.200\u00A0kr. por pessoa em 2027 (9.000\u00A0kr. em 2026). O material não conta, e não pague em dinheiro.',
            ),
            (
              'Vender energia solar: isento até 7.000\u00A0kr.',
              'A energia dos seus painéis que você usa em casa é isenta de imposto. Se vender mais de 7.000\u00A0kr. por ano, em geral 60% da parte acima conta como renda (Skattestyrelsen).',
            ),
          ],
        Country.world => const [
            (
              'Consumir a sua energia solar muitas vezes compensa mais',
              'Veja quanto você recebe pela energia que injeta e quanto paga pela energia da rede. Comprar custa mais? Então use a sua própria energia quando tiver sol.',
            ),
            (
              'As regras variam de país para país',
              'Compensação de energia (net metering), pagamento da injeção, painéis plug-in e tarifas de rede variam por país e às vezes por região. Pergunte à distribuidora ou ao fornecedor de energia o que vale para você.',
            ),
            (
              'Painéis plug-in: veja as regras primeiro',
              'Em alguns países você pode ligar painéis pequenos numa tomada. Em outros, só um eletricista pode ligar.',
            ),
            (
              'Secadora: só quando você estiver em casa',
              'Use a secadora só quando houver alguém acordado em casa. Limpe o filtro de fiapos depois de cada uso. Tenha um detector de fumaça funcionando.',
            ),
            (
              'A previsão pode ser menos precisa aqui',
              'Aqui a previsão vem de um modelo meteorológico, não de medições próximas. Uma nuvem pode chegar antes ou depois do que o modelo mostra. Olhe também para o céu.',
            ),
            // World weetjes of 27 November 2026 (world weetjes editor),
            // sources in weetjes_bronnen.dart.
            (
              'Hemisfério Sul: verão perto de dezembro',
              'Você mora ao sul do equador? Aí o verão chega perto de dezembro e o inverno perto de junho. Os meses mais ensolarados ficam perto do Ano-Novo.',
            ),
            (
              'Em janeiro a Terra está mais perto do sol',
              'Mesmo assim, no norte é inverno. As estações vêm da inclinação da Terra, não da distância até o sol.',
            ),
            (
              'O meio-dia solar muda ao longo do ano',
              'O momento em que o sol está mais alto se chama meio-dia solar. Ele muda ao longo do ano, então não cai todo dia no mesmo horário do relógio.',
            ),
            (
              'Painéis solares gostam do frio',
              'As células solares em geral funcionam melhor em temperaturas baixas. Um dia de sol e fresco é bom para os seus painéis.',
            ),
            (
              'Lavar roupa: quase toda a energia esquenta água',
              'Cerca de 90% da energia de uma máquina de lavar vai para esquentar água. Uma lavagem mais fria gasta muito menos energia.',
            ),
            (
              'Lava-louças: cheia e sem pré-enxágue',
              'Uma lava-louças gasta mais ou menos a mesma energia e água meio cheia ou cheia. Enxaguar antes gasta mais água e energia: só tire os restos.',
            ),
            (
              'Secadora com bomba de calor: muito menos energia',
              'Uma secadora com bomba de calor usa cerca de 70% menos energia do que uma secadora comum.',
            ),
            (
              'A primeira célula solar prática é de 1954',
              'Pesquisadores da Bell Telephone nos Estados Unidos criaram em 1954 a primeira célula solar realmente útil. Seus painéis partem daí.',
            ),
            (
              'Em 2025 o solar passou o eólico',
              'Em 2025 os painéis solares geraram pela primeira vez no mundo mais energia do que as turbinas eólicas: 2.778 TWh, 30% a mais do que em 2024.',
            ),
            (
              'Quase em todo lugar 3 a 5 kWh por dia',
              '93% das pessoas vivem em um país onde 1 kWp de painéis gera em média 3 a 5 kWh por dia. Em países ensolarados a geração muitas vezes muda pouco ao longo do ano.',
            ),
            (
              'Espanha: o fim de semana inteiro é fora de ponta',
              'Na tarifa espanhola 2.0TD, sábado, domingo e feriados nacionais de data fixa são horário fora de ponta o dia todo. Nos dias úteis a energia é mais cara das 10:00 às 14:00 e das 18:00 às 22:00 (Ceuta e Melilla: uma hora depois).',
            ),
            (
              'Ontário: energia muito barata à noite',
              'Na tarifa Ultra-Low Overnight em Ontário (Canadá), a energia custa 3,7 centavos por kWh toda noite das 23:00 às 07:00. Nos dias úteis das 16:00 às 21:00 custa 37,7 centavos. Preços em centavos canadenses, definidos pela OEB a partir de 1º de novembro de 2026.',
            ),
            (
              'Estados Unidos: acabou o crédito fiscal solar',
              'Nos Estados Unidos, o crédito fiscal federal de 30% não vale para painéis solares nem baterias residenciais que entraram em operação depois de 31 de dezembro de 2025.',
            ),
            (
              'Eclipse solar total em 2 de agosto de 2027',
              'Em 2 de agosto de 2027 o sol fica totalmente coberto por até 6 minutos e 23 segundos, entre outros no Marrocos, na Espanha, no Egito e na Arábia Saudita. Seus painéis geram então bem menos por um tempo.',
            ),
          ],
      };

  @override
  String get hulpMelding => 'A notificação não chega?';
  @override
  String get hulpIntro =>
      'O Android limita os apps que você não abre faz algum tempo. '
      'Assim as notificações continuam chegando:';
  @override
  String get hulpAlleTelefoons => 'Todos os celulares';
  @override
  List<String> get hulpAlleStappen => const [
        'Abra o SunMoment de vez em quando: assim o app continua “ativo” para o Android.',
        'Configurações → Apps → SunMoment → Bateria → escolha “Sem restrições”, ou desative “Pausar atividade no app se não for usado”.',
        'Confira se as notificações estão ativadas: Configurações → Apps → SunMoment → Notificações.',
      ];
  @override
  List<String> get hulpSamsung => const [
        'Configurações → Bateria → Limites de uso em segundo plano → tire o SunMoment de “Apps em suspensão” e “Apps em suspensão profunda”.',
      ];
  @override
  List<String> get hulpXiaomi => const [
        'Configurações → Apps → SunMoment → Economia de bateria → “Sem restrições”.',
        'Ative o “Início automático” para o SunMoment.',
      ];
  @override
  List<String> get hulpOnePlus => const [
        'Configurações → Bateria → Avançado → desative a otimização para o SunMoment.',
        'Ative o “Início automático” para o SunMoment.',
      ];
  @override
  String get hulpSlot =>
      'Ainda sem notificação? Então abra o app: você sempre vê o plano mais recente.';
  @override
  String get grpPlaats => 'Local';
  @override
  String get grpDak => "Painéis e bateria";
  @override
  String get grpApparaten => 'Aparelhos';
  @override
  String get grpHulp => 'Ajuda e informações';
  @override
  String get gekochtKort => 'Comprado';
  @override
  String get gratisHierKort => 'Grátis neste celular';
  @override
  String get gratisHier =>
      'O Google Play não pode vender este app no seu celular, então aqui é tudo grátis.';
  @override
  String get geenApparatenKort => 'Ainda sem aparelhos';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Desativadas'
          : [
              if (ochtend != null) 'manhã $ochtend',
              if (avond != null) 'noite $avond'
            ].join(' · ');
  @override
  String get nuLabel => 'agora';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'sol',
        DayVerdict.wisselend => 'sol e nuvens',
        DayVerdict.weinigZon => 'pouco sol',
      };
  @override
  String get programmaDuurVraag =>
      'Quanto tempo dura o programa que você costuma escolher? (aparece no visor)';
  @override
  String get programmaDuurEco =>
      'Um programa eco costuma durar de 3 a 4\u00A0horas.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      'Não tem mais horas de sol ${isToday ? 'hoje' : 'amanhã'} para: $names.';
  @override
  String get timerStapVraag =>
      "Em que etapas o timer avança?";
  @override
  String timerStapHint(String uur) =>
      "Primeiro de meia em meia hora e depois de hora em hora? Escolha “$uur”.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Acima de $grens o timer desta máquina avança de hora em hora. Nas etapas, escolha “$uur”.";
  @override
  String timerMerkStapVan(String uren) =>
      "Esta máquina se ajusta em etapas de $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "O máximo varia conforme o modelo.";
  @override
  String get timerLetOpKop =>
      "A máquina está fazendo outra coisa?";
  @override
  String get timerLetOpStart =>
      "A contagem não começa? Veja se a porta está bem fechada e se você apertou iniciar.";
  @override
  String get timerLetOpMeteen =>
      "Começa na hora? O tempo escolhido é menor que o programa. Escolha um tempo maior.";
  @override
  String get timerLetOpUit =>
      "Você desligou a máquina ou faltou luz? O timer costuma se perder. Programe de novo.";
  @override
  String get timerLetOpSlot =>
      "Os botões não respondem? A trava para crianças pode estar ligada. Em geral, ela sai segurando o botão do cadeado por alguns segundos.";
  @override
  String get timerLetOpWasmiddel =>
      "A roupa vai esperar muito? Prefira sabão em pó ao líquido.";
  @override
  String get accuVeilig =>
      "Carregue a bateria de bicicleta, patinete ou moto só quando houver alguém acordado em casa. Tire da tomada quando estiver cheia.";
  @override
  String get voorbeeldAirco =>
      "Ar portátil";
  @override
  String get voorbeeldBroodbakmachine =>
      "Máquina de pão";
  @override
  String get voorbeeldStep =>
      "Patinete elétrico";
  @override
  String get voorbeeldScooter =>
      "Moto elétrica";
  @override
  String get voorbeeldSlowcooker =>
      "Slow cooker";
  @override
  String get voorbeeldWasDroog =>
      "Lava e seca";
  @override
  String get timerMerkStopUit =>
      "Quer cancelar? Desligue a máquina.";
  @override
  String get timerMerkStopNul =>
      "Quer cancelar? Aperte o botão do timer até não aparecer nenhum tempo.";
  @override
  String get timerMerkStopPauze =>
      "Quer cancelar? Aperte primeiro início/pausa e depois zere o tempo.";
  @override
  String get timerMerkStopStart =>
      "Quer cancelar? Segure o botão de início por alguns segundos.";
  @override
  String get timerMerkStopTimer =>
      "Quer cancelar? Segure o botão do timer por alguns segundos.";
  @override
  String get timerMerkStopProgramma =>
      "Quer cancelar? Escolha outro programa.";
  @override
  String get timerMerkStopMeteen =>
      "Se depois você apertar mais uma vez o botão do timer, o programa começa na hora.";
  @override
  String get timerMerkStroomWeg =>
      "Faltou luz ou a máquina saiu da tomada? O timer se perdeu. Programe de novo.";
  @override
  String get timerMerkStroomKlok =>
      "Faltou luz? Acerte de novo o relógio e o timer.";
  @override
  String get timerMerkStroomBlijft =>
      "O relógio continua funcionando quando falta luz.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Não coloque um timer de tomada nem outro interruptor entre a tomada e esta máquina. O manual proíbe.";
  @override
  String get timerMerkTeKort =>
      "O tempo é mais curto que o programa? Então ela começa na hora.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: com etapas de $stap no timer, não cabe nas horas de sol. Você pode ligar o aparelho na mão ${_as(tijd)}.";
  @override
  String get timerMerkVensterStart =>
      "Você escolhe no relógio só um horário de início. Copie o do app.";
  @override
  String get timerMerkVensterUren =>
      "Você escolhe no relógio um horário de início e depois um número de horas. Conte as horas do início ao fim no app.";
  @override
  String get timerMerkStopKnop =>
      "Quer cancelar? Aperte o botão do timer mais uma vez.";
  @override
  String get timerMerkSlotOpen =>
      "O carregador está bloqueado? Então a recarga não começa. Desbloqueie primeiro.";
  @override
  String get timerMerkLaadklep =>
      "Conecte o cabo e tranque o carro. Depois aperte, em até um minuto, o botão na tampa de recarga. Só então o carro espera.";
  @override
  String get timerMerkVenster =>
      "Você escolhe no relógio um horário de início e um de fim. Copie os do app.";
  @override
  String get timerLetOpSchakelklok =>
      "Não ligue a lavadora, a secadora ou a lava-louças em um timer de tomada ou em uma tomada inteligente. Muitos fabricantes proíbem. Use o timer da própria máquina.";
  @override
  String timerMerkFout(String modellen) =>
      "Você tem a $modellen, fabricada de agosto a novembro de 2024? Por um defeito, ela pode começar na hora. O fabricante conserta de graça.";
  @override
  String get timerMerkStap10 =>
      "Esta máquina se ajusta em etapas de dez minutos.";
  @override
  String get timerMerkEenSchema =>
      "Seu carregador também tem uma programação? Ative só uma delas, senão o carro pode não carregar.";
  @override
  String get apparaatRijstkoker =>
      "Panela de arroz";
  @override
  String get apparaatAirco =>
      "Ar-condicionado";
  @override
  String get timerMerkAlle =>
      "Tudo";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0h';
    return h == 0 ? '½\u00A0h' : '$h½\u00A0h';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days, one: 'Teste: falta $days dia', other: 'Teste: faltam $days dias')
      : 'Seu período de teste grátis está quase acabando';
  @override
  String get ongedaanMaken => 'Desfazer';
  @override
  String get apparatenKiezen => 'Escolher aparelhos';
  @override
  String get kiesMinstensEen => 'Escolha pelo menos um aparelho.';
  @override
  String get apparaatWeg => 'Aparelho removido.';
  @override
  String get naamNodig => 'Preencha um nome primeiro';
  @override
  String get prijzenWissen => 'Apagar preços';
  @override
  String get ogBatterijPerDag => 'Bateria por dia';
  @override
  String get nachtMagWel => 'À noite tudo bem';
  @override
  String get faqNietGevonden => 'Nenhuma pergunta encontrada.';
  @override
  String get faqZoeken => 'Buscar nas perguntas';
  @override
  String get accuInvullen => 'Preencher bateria residencial';
  @override
  String get feedbackEerstBericht => 'Escreva sua mensagem primeiro';
  @override
  String get widgetHandmatig =>
      'Não funcionou? Toque e segure na tela inicial e escolha Widgets → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Não antes ${_das(tijd)}: a notificação da noite é sobre amanhã.';
  @override
  String get huisNietBijgewerkt =>
      'Ainda não atualizado. Tente de novo mais tarde.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Sem conexão com a internet. Os dados da família serão atualizados assim que houver conexão de novo.';
  @override
  String get aiSyncHalf =>
      'O que os outros da família fizeram já chegou. O que este celular fez vai junto na próxima vez.';
  @override
  String get aiWachttijdVoorbij =>
      'O tempo de espera acabou. Tente de novo agora.';
  @override
  String get aiNieuweCodeLater =>
      'Os outros celulares ficam sabendo assim que houver conexão de novo.';
  @override
  String get huisNuBijwerken => 'Atualizar agora';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Backup automático';
  @override
  String get backupUitleg =>
      'O app guarda sozinho uma cópia dos seus dados em uma pasta que você escolhe, por exemplo Documentos ou o cartão SD. Isso acontece quando você abre o app: uma vez por semana e, depois de uma mudança, no máximo uma vez por dia. As 2 cópias mais recentes ficam guardadas. Antes de você abrir um arquivo, o app também guarda uma cópia lá. Ela fica até você apagar. Você não precisa de conta e o app não envia nada para nós. A pasta está só neste celular? Então você perde a cópia se o celular sumir ou quebrar. Por isso, prefira o cartão SD, ou copie os arquivos de vez em quando para outro lugar.';
  @override
  String backupMap(String map) => 'Pasta: $map';
  @override
  String backupLaatste(String datum) => 'Último backup: $datum';
  @override
  String get backupNogGeen =>
      'Nenhum backup ainda.';
  @override
  String get backupNu =>
      'Fazer backup agora';
  @override
  String get backupAndereMap =>
      'Escolher outra pasta';
  @override
  String get backupGeenToegang =>
      'O app não consegue mais acessar a pasta. Escolha a pasta de novo.';
  @override
  String get backupMislukt =>
      'O último backup não deu certo. O app vai tentar de novo mais tarde.';
  @override
  String get backupNietNodig =>
      "Nenhum backup novo foi feito agora. O último continua na sua pasta.";
  @override
  String get backupNuNiet =>
      "Nenhum backup foi feito agora. Tente de novo mais tarde.";
  @override
  String get backupTerugzetten =>
      'Restaurar? Toque em “$verhuisOpenen” e escolha o arquivo mais recente dessa pasta.';
  @override
  String get backupIphone =>
      'No iPhone ou iPad, seus dados estão no backup do próprio aparelho (iCloud ou computador), se ele estiver ativado.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Hoje vai ter alguém em casa"
      : "Amanhã vai ter alguém em casa";
  @override
  String nogEenWas(String van, String tot) =>
      "Tem mais roupa para lavar? Ligue entre $van e $tot e essa lavagem também funciona principalmente com sol.";
  @override
  String nogTeKomen(String kwh) => "Ainda por vir: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Também é bom: ligar ${_as(tijd)}";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Uma tradução melhor? Conte para nós';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Um kWh dos seus painéis que você usa em casa vale cerca de $bedrag a mais que um kWh que você injeta na rede.";
  @override
  String get regelWaardeSchatting =>
      "É uma estimativa cautelosa. Nós mesmos a calculamos com a fonte abaixo.";
  @override
  String regelTotEnMet(String datum) =>
      "Vale até $datum, inclusive";
  @override
  String get regelAlleenOnderzoek =>
      "Não encontramos uma fonte oficial. Isto vem da nossa própria pesquisa.";
  @override
  String get regelSalderenUitleg =>
      "Você pode descontar a energia que injeta na rede da energia que consome da rede.";
  @override
  String get regelIedereenSaldeert =>
      "Aqui, todos que têm painéis solares têm compensação de energia.";
  @override
  String get regelPiekKwartier =>
      "Uma parte da tarifa de rede depende do quarto de hora com o seu maior consumo do mês. Muitos aparelhos grandes ao mesmo tempo a deixam mais cara.";
  @override
  String get regelPiekVermogen =>
      "Você usa mais energia ao mesmo tempo do que a sua potência de referência? Então essa parte extra custa mais por kWh. Para a maioria das casas, por enquanto isso muda pouco.";
  @override
  String regelStekkerTot(int watts) =>
      "Um kit de painéis plug-in pode fornecer no máximo $watts watts no total.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Só para quem ainda tem a regra antiga: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Fim da compensação de energia";
  @override
  String get regelFeitSalderen =>
      "Não existe mais compensação de energia. Você paga imposto sobre energia e IVA sobre toda a energia que consome da rede. A energia que você injeta não é mais descontada.";
  @override
  String get regelFeitMinimumTitel =>
      "Pagamento mínimo pela energia injetada";
  @override
  String get regelFeitMinimum =>
      "Você tem um só fornecedor para consumo e injeção, e uma ligação residencial normal? Então recebe pela energia injetada pelo menos metade do preço que combinou pela energia (sem imposto sobre energia nem IVA). Essa regra vale em 2027, 2028 e 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Custos de injeção";
  @override
  String get regelFeitKosten =>
      "Seu fornecedor cobra pela energia que você injeta na rede? A partir de 2027, esses custos aparecem por kWh na sua conta. Seu contrato diz como o fornecedor os calcula.";
  @override
  String get regelFeitBatterijTitel =>
      "Imposto sobre energia em dobro com bateria";
  @override
  String get regelFeitBatterij =>
      "Você tem uma bateria residencial? A partir de 2027, seu fornecedor pode evitar que você pague duas vezes o imposto sobre energia pela energia que armazena e depois injeta na rede. Ele não é obrigado a fazer isso. Pergunte ao seu fornecedor.";
  @override
  String get regelFeitTijdTitel =>
      "Plano com preços por horário";
  @override
  String get regelFeitTijd =>
      "Os grandes fornecedores precisam oferecer um plano cujo preço muda com o horário do dia, se você tiver um medidor inteligente. Peça ao seu fornecedor.";
  @override
  String get regelFeitOverschotTitel =>
      "Excedente compensado todo mês";
  @override
  String get regelFeitOverschot =>
      "Com a compensação simplificada, a energia que você injeta é compensada todo mês e nunca vale mais do que a energia que você tira da rede nesse mês. O que sobra é perdido.";
  @override
  String get regelFeitNegatiefTitel =>
      "Sem pagamento com preços negativos";
  @override
  String get regelFeitNegatief =>
      "Painéis solares mais novos podem não receber pagamento pela energia injetada enquanto o preço de mercado estiver abaixo de zero. Use sua própria energia solar nesses momentos, por exemplo para a máquina de lavar.";
  @override
  String get regelFeitExportgrensTitel =>
      "No máximo 60% injetado na rede";
  @override
  String get regelFeitExportgrens =>
      "Até instalar um medidor inteligente, painéis de antes de 2027 com tarifa de injeção podem ficar limitados a injetar 60% da potência. O resto se perde: no meio do dia, quando há sol, use mais em casa, por exemplo no carro, no boiler ou na bateria.";
  @override
  String get regelFeitExportHelftTitel =>
      "Painéis a partir de 2027: injetar até 50%";
  @override
  String get regelFeitExportHelft =>
      "Painéis que começam a funcionar em 2027 ou depois podem ficar limitados a injetar 50% da potência até ter um medidor inteligente com caixa de controle. A partir de 20\u00A0kWp, o limite pode continuar depois disso. Até 2\u00A0kWp, ele não vale. No meio do dia, quando há sol, use o resto em casa.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Tarifa de rede conforme o horário";
  @override
  String get regelFeitNettariefTijd =>
      "Com uma bomba de calor, um carregador ou uma bateria que a distribuidora pode controlar (§ 14a) e um medidor inteligente, você pode escolher uma tarifa de rede que muda com o horário. A sua distribuidora define os horários todo ano.";
  @override
  String get regelFeitExportVastTitel =>
      "Um pouco mais pela energia injetada, por nove anos";
  @override
  String get regelFeitExportVast =>
      "Clientes da PG&E e da SCE que pedirem a conexão de painéis novos antes do fim de 2027 recebem, por nove anos, créditos um pouco maiores pela energia que injetam na rede.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Problemas com a sua empresa de energia?";
  @override
  String regelFeitHulp(String naam) =>
      "Reclame primeiro com a empresa. Não resolveu? $naam ajuda você de graça.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "O subsídio para bateria em casa está caindo";
  @override
  String get regelFeitAccusubsidie =>
      "O subsídio do governo para uma bateria em casa cai por etapas. Vale o dia em que a bateria é instalada, não o dia do pedido.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Sem imposto sobre a energia injetada";
  @override
  String get regelFeitBelastingvrij =>
      "Você não paga imposto de renda sobre o que recebe pela energia que injeta na rede a partir de casa, até um limite por ano.";
  @override
  String get regelFeitKortingWegTitel =>
      "Fim do desconto no imposto por injetar energia";
  @override
  String get regelFeitKortingWeg =>
      "Pela energia injetada desde 2026 não há mais desconto no imposto. Por isso, usar a sua própria energia solar vale mais do que antes.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "O preço fixo termina depois de 10 anos";
  @override
  String get regelFeitTienJaarPrijs =>
      "Você recebe um preço fixo pela sua energia solar por 10 anos. Depois, escolha um novo comprador ou use mais em casa. Sem um novo contrato, você não recebe nada.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "O sistema antigo dura 10 anos";
  @override
  String get regelFeitTienJaarOud =>
      "Você ainda tem o sistema antigo, em que a energia injetada é descontada do seu consumo? Ele termina 10 anos depois que os painéis começaram a funcionar. Veja essa data. Depois, compensa mais usar a energia solar em casa.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Subsídio para painéis solares em casa";
  @override
  String get regelFeitSubsidiePanelen =>
      "Você pode receber um subsídio do governo para painéis solares na sua casa. Peça no site oficial, PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Agora sem imposto (IVA) em painéis e baterias";
  @override
  String get regelFeitGeenBtw =>
      "Vai instalar painéis solares ou uma bateria em casa? Agora você não paga IVA. Depois será de 5%. Se comprar sem instalação, você paga IVA.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Um extra por injetar no horário de pico";
  @override
  String get regelFeitPiekVergoeding =>
      "As distribuidoras precisam pagar pela energia que as casas injetam no horário de pico. Pergunte à sua empresa de energia quais são os horários e quanto você recebe.";
  @override
  String get regelFeitUurprijsTitel =>
      "Escolher preços por hora";
  @override
  String get regelFeitUurprijs =>
      "Você ainda recebe um preço mensal pela energia injetada? Pode pedir preços por hora à sua empresa de energia. Assim, uma parte maior do saldo que sobrar pode ser paga a você. Não dá para voltar ao preço mensal.";
  @override
  String get regelFeitAftrekTitel =>
      "Dedução no imposto para painéis de 2026";
  @override
  String get regelFeitAftrek =>
      "Você instalou e pagou painéis solares em casa em 2026? Pode deduzir uma parte no imposto de renda. Informe na declaração de 2026 e guarde as notas fiscais.";
  @override
  String get regelFeitDelenTitel =>
      "Compartilhar energia solar";
  @override
  String get regelFeitDelen =>
      "A energia solar que você não usa pode ser compartilhada pela rede com outros endereços, como os de parentes ou vizinhos. Antes é preciso registrar. As regras estão na fonte.";
  @override
  String get regelFeitVerlooptTitel =>
      "Seus créditos vencem";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Os créditos pela energia injetada valem por $maanden meses. Depois disso, não são mais descontados da conta. Use-os a tempo.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Use os créditos em outra casa";
  @override
  String get regelFeitAnderHuis =>
      "Sobraram créditos da energia injetada? Você também pode usá-los em outra casa no seu nome, com a mesma distribuidora ou empresa de energia. Informe-se.";
  @override
  String get regelFeitPerMaandTitel =>
      "Compensação mês a mês";
  @override
  String get regelFeitPerMaand =>
      "A energia injetada só é compensada com a que você puxa da rede no mesmo mês. Por isso, nos meses de sol, use o máximo que puder em casa.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Registre seus painéis solares";
  @override
  String get regelFeitAanmelden =>
      "Painéis solares ligados à rede precisam ser registrados na Eskom ou no seu município. Você recebe a energia diretamente da Eskom? Então, por enquanto, o registro é gratuito para sistemas de até 50 kVA.";
  @override
  String get regelFeitContractTitel =>
      "Quer dinheiro pela sua energia? Faça um contrato";
  @override
  String get regelFeitContract =>
      "Você só recebe dinheiro pela energia injetada se tiver um contrato com um comprador. Sem contrato, sua energia vai para a rede de graça.";
  @override
  String get regelFeitHelftTitel =>
      "Venda até a metade";
  @override
  String get regelFeitHelft =>
      "Normalmente você pode vender para a rede até a metade da energia do seu telhado. Como família, não precisa abrir uma empresa para isso.";
  @override
  String get regelFeitKortingOverTitel =>
      "Sobrou crédito fiscal de anos anteriores?";
  @override
  String get regelFeitKortingOver =>
      "Não há mais crédito fiscal federal para painéis solares instalados depois de 2025. Sobrou parte de um crédito anterior? Você pode passá-la para a próxima declaração.";
  @override
  String get regelFeitOudeDatumTitel =>
      "O sistema antigo termina em uma data fixa";
  @override
  String get regelFeitOudeDatum =>
      "Você ainda tem o sistema antigo, em que a energia injetada é descontada do seu consumo? Ele termina para todos na data que aparece aqui. Depois, compensa mais usar a energia solar em casa.";
  @override
  String get regelFeitMeldNaTitel =>
      "Painéis solares novos? Faça o registro";
  @override
  String regelFeitMeldNa(String naam) =>
      "Registre os painéis solares novos: $naam. Se você fizer isso em até quatro semanas após o início, está no prazo.";
  @override
  String get regelNetbeheerderDno =>
      "na distribuidora de energia da sua região (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Primeiro registrar, depois ligar";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Registre os painéis solares antes que eles gerem energia: $naam. Muitas vezes a empresa instaladora faz isso. Pergunte.";
  @override
  String get regelFeitNulBtwTitel =>
      "Sem IVA nos painéis solares em casa";
  @override
  String get regelFeitNulBtw =>
      "Vai instalar painéis solares na sua casa? Você não paga IVA pelos painéis nem pela instalação.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Sistema pequeno? Sem imposto de renda";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Você vende energia dos painéis solares da sua própria casa? Com um sistema pequeno, você não paga imposto de renda sobre isso. A fonte informa até que tamanho.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "O pagamento dura 20 anos";
  @override
  String get regelFeitTwintigJaar =>
      "O pagamento previsto em lei pela energia injetada dura 20 anos. Veja quando o seu termina. Assim, você pode escolher outra opção a tempo.";
  @override
  String get regelFeitUurMarktTitel =>
      "O pagamento segue o preço do momento";
  @override
  String get regelFeitUurMarkt =>
      "Não tem outro acordo com a distribuidora? Então o pagamento pela energia injetada segue o preço de mercado daquele momento. Nas horas de sol ele pode ser baixo. Sistemas pequenos mantêm um pagamento mínimo.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Painéis reduzidos a distância em emergências";
  @override
  String get regelFeitOpAfstand =>
      "Deve ser possível reduzir ou desligar a distância os painéis solares novos. Isso só acontece em uma emergência na rede, como último recurso. Às vezes, só vale a partir de certo tamanho.";
  @override
  String get regelFeitStopcontactTitel =>
      "Energia solar quando falta luz";
  @override
  String get regelFeitStopcontact =>
      "Faltou luz? Muitos sistemas solares têm um modo de emergência com tomada própria. Veja já onde fica essa tomada e como ligar esse modo.";
  @override
  String get regelFeitSteunTitel =>
      "Apoio para painéis solares em casa";
  @override
  String regelFeitSteun(String naam) =>
      "Há um apoio para painéis solares na sua casa: $naam. Veja na fonte se você pode receber. Faça isso antes de encomendar.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Visualização simples';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Mostra só o que você precisa fazer agora, com letras grandes.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Mais contraste';
  @override
  String get meerContrastUitleg =>
      'Texto mais escuro e contornos mais nítidos, mesmo que o celular não peça.';
  @override
  String get planAlleTijden =>
      'Todos os horários e marcar';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Horário de início, botão e por quê', other: '$n aparelhos · horários de início, botões e por quê');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)}, ${d.day} de ${maandNaam(d.month)}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'O app ainda não sabe como você paga a energia. Por isso ainda não dá um horário. Veja sua conta: se ela tiver dois preços diferentes por kWh, você tem horários mais baratos.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Está certo? Na bateria costuma vir escrito Ah. $ah\u00A0Ah a $volt\u00A0V são $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Os bombeiros da Cornualha não recomendam deixar a lavadora ou a secadora funcionando à noite. Melhor não à noite?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Carro: carregue ${_das(from)} ${_as(to)} a $amps\u00A0A por fase. Carregar devagar mantém baixo o seu maior pico do mês.';
  @override
  String get ampMinVraag =>
      "Qual é a corrente de carga mais baixa do seu carro?";
  @override
  String get autoTraagVerlies =>
      'Carregar devagar perde um pouco mais de energia no carregador do carro.';
  @override
  String get frTempoNoot =>
      'Tempo: o app ainda não conhece a cor do dia. Ele conta cada dia como um dia azul. Nos dias vermelhos, os horários caros custam muito mais.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Escolha primeiro uma resposta.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Painéis: $dak, $wp por painel'
      '${hoek == null ? '' : ', inclinação $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Os horários mudaram.'
      '${clockChanged ? ' O horário mudou uma hora.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Cidades encontradas: $n';
  @override
  String plaatsGekozen(String naam) => 'Escolhida: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Mudou de casa na mesma cidade?';
  @override
  String get helpGetallenFout =>
      'O app não consegue ler os números agora. Tente de novo. Não deu certo? Mande uma mensagem normal para nós.';
  @override
  String get checkGetallenFout => 'O app não consegue ler os números agora. Tente de novo.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Horários no horário de $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "Para os preços da energia e as horas baratas da sua região, e para a previsão do tempo. Sem endereço, sem GPS: basta uma cidade próxima.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Dias de sol: todo dia entre $van e $tot. Avisamos se isso mudar.';
  @override
  String get nieuweTelefoonBackup =>
      'O backup automático está desligado neste celular.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen dias com tudo liberado. Depois, o horário com mais sol de hoje continua grátis; pelo resto você paga uma única vez, se quiser.";
  @override
  String get welkomAuto =>
      "Também funciona para o seu carro elétrico.";
  @override
  String get boilerKlokSeizoenDal =>
      "Boiler: pouco sol nestas semanas. Deixe ele aquecer nos seus horários mais baratos.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Boiler: pouco sol nestas semanas. O horário não muda sua conta.";
  @override
  String get boilerVoetDal =>
      "Pouca água quente no inverno? Acrescente um segundo bloco nos seus horários mais baratos. Não regule o boiler abaixo de 60 °C.";
  @override
  String get boilerVoetEenPrijs =>
      "Pouca água quente no inverno? Acrescente um segundo bloco. Não regule o boiler abaixo de 60 °C.";
  @override
  String get anderBalkonVraag =>
      "Outra varanda também?";
  @override
  String get anderBalkonJa =>
      "Sim, outro lugar";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Seu novo local: $name. Seu kit de varanda agora está montado de outro jeito? Então o app apaga a sombra, a potência do seu inversor e a produção do ano passado. O que o app aprendeu sobre seu kit de varanda também some. Seu registro e sua economia continuam."
      : "Seu novo local: $name. Outro telhado ou outros painéis? Então o app apaga a sombra, a potência do seu inversor e a produção do ano passado. O que o app aprendeu sobre seus painéis também some. Seu registro e sua economia continuam.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'menos de $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Você tem um backup? Então restaure.';
  @override
  String get onleesbaarBackupKnop => 'Restaurar o backup';
  @override
  String allesWissenBackupMap(String map) =>
      'Seus backups na pasta “$map” continuam lá. Você pode apagá-los.';
  @override
  String get toegankelijkheid => 'Acessibilidade';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam criou um novo código. Peça o novo código a $naam e digite abaixo.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Alguém da sua família criou um novo código. Peça o novo código e digite.'
      : '$naam criou um novo código. Peça o novo código a $naam e digite.';
  @override
  String get huisNieuweCodeTitel => 'Novo código de conexão';
  @override
  String get huisCodeInvullen => 'Digitar código';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Não mostrar de novo';
  @override
  String get tegelLabel => 'Quando ligar?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Perto da máquina';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam: começa por volta ${_das(aan)}, termina por volta ${_das(klaar)}";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Para esta época do ano, hoje é um bom dia.';
  @override
  String get maandZonMinder =>
      'Teve menos sol do que o normal para esta época do ano. Foi o tempo, não você.';
  @override
  String get maandZonMeer =>
      'Teve mais sol do que o normal para esta época do ano.';
  @override
  String get maandZonGewoon =>
      'Teve mais ou menos o sol normal para esta época do ano.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "O horário importa pouco: ligar entre $van e $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: o horário importa pouco, ligar entre $van e $tot";
  @override
  String get heelGoedMoment => "Momento muito bom";
  @override
  String get goedMoment => "Momento bom";
  @override
  String get prijsVastZonSchatting =>
      "Os preços de amanhã já estão definidos. Quanto sol vai ter ainda é uma estimativa.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Último backup: ${datumEind(datum)} Verificado: o arquivo pode ser lido.';
  @override
  String get backupNietLeesbaar =>
      'Não foi possível ler o novo backup de volta direito. Seus backups anteriores continuam guardados. O app vai tentar de novo mais tarde.';
  @override
  String verhuisInhoud(int beurten) =>
      'Entradas no registro deste arquivo: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Tudo o que o app verificou';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Nenhuma previsão baixada ainda.'
      : 'Previsão baixada pela última vez: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'O app supõe:';
  @override
  String aannameChipHoek(int hoek) =>
      'inclinação $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt por painel';
  @override
  String get aannameChipsKlopt =>
      'Está certo';
  @override
  String get aannameChipsHint =>
      'Toque para mudar em Configurações.';
  @override
  String get snelVragen =>
      'Agora ou mais tarde?';
  @override
  String get snelVragenUitleg =>
      'Quanto sol você tem se começar em outro horário.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Vai começar ${_as(tijd)}, como planejado? Então ${approxPercent(pct)} da energia vem do seu próprio sol.';
  @override
  String snelNu(int pct) =>
      'Vai começar agora? Então são ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Prefere mais tarde? Então comece no máximo ${_as(tijd)}. É quase tão bom.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Precisa ser dentro de $duur? Então comece ${_as(tijd)}. Assim ${approxPercent(pct)} vem do seu próprio sol.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Nova previsão: agora começa ${_as(nu)} (antes $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Eclipse solar $venster: aqui a lua cobre até cerca de ${percent(procent)} do sol. Seus painéis vão gerar menos energia nesse período.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Horas especiais hoje';
  @override
  String get specialTitel =>
      'Horas especiais, só hoje';
  @override
  String get specialUitleg =>
      'Sua distribuidora mandou uma mensagem sobre hoje? Coloque as horas aqui. Hoje o app planeja em volta delas. Amanhã elas somem.';
  @override
  String get specialLieverNiet =>
      'Melhor não usar energia nessa hora';
  @override
  String get specialJuist =>
      'Usar energia justamente nessa hora (grátis ou bem barata)';
  @override
  String get specialVan =>
      'A partir de que horas?';
  @override
  String get specialTot =>
      'Até que horas?';
  @override
  String get specialFout =>
      'A hora de fim precisa ser depois da hora de início.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Você pediu para não usar energia hoje ${_das(from)} ${_as(to)}. O app não planeja nada nessa hora.'
      : 'Você informou que hoje a energia é grátis ou bem barata ${_das(from)} ${_as(to)}. O app escolhe essas horas quando dá.';
  @override
  String get prijsVanafKnop =>
      'Novo preço a partir de uma data';
  @override
  String get prijsVanafUitleg =>
      'Por exemplo, um contrato novo a partir de 1º de janeiro. O dia também pode já ter passado. Até esse dia o app calcula com seu preço atual, depois com o novo. O que você economizou em anos anteriores continua com o preço antigo. Mas o que você economizou nesse ano antes desse dia passa a contar com o preço novo.';
  @override
  String get prijsVanafDag =>
      'A partir de';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'A partir de $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'O app fica a $min minutos do início e do fim das horas baratas, se o programa ainda couber. O relógio do seu medidor pode estar um pouco errado. Esses $min minutos são uma escolha do próprio app.';
  @override
  String margeRandPastNiet(int min) =>
      'Com $min minutos de distância do início ou do fim das horas baratas, este programa não cabe. Por isso ele fica perto do limite. Siga este horário com exatidão.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Tem uma árvore ou uma casa na frente do sol? Escolha até que horas ou a partir de que horas seus painéis ficam na sombra. Nessas horas o app só conta a luz do céu, não o sol direto. O app lembra o dia em que você faz essa escolha. Em outros meses o sol fica em outro lugar; então o app calcula a hora sozinho. Uma árvore que perde as folhas não segue essa regra.";
  @override
  String get terugleverGrens =>
      "Seu inversor pode injetar no máximo";
  @override
  String get terugleverGrensUitleg =>
      "Vazio = sem limite. Sua distribuidora ou seu instalador sabe. O app só usa isso para a hora de carga da sua bateria.";
  @override
  String accuLaadPas(String tijd) =>
      "Deixe sua bateria carregar hoje só a partir ${_das(tijd)}. Assim ela ainda tem espaço quando seu sol passar do seu limite. Nem todo app de bateria deixa definir um horário de início.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Deixe sua bateria carregar amanhã só a partir ${_das(tijd)}. Assim ela ainda tem espaço quando seu sol passar do seu limite. Nem todo app de bateria deixa definir um horário de início.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Se o sol vier como previsto, assim você guarda cerca de $kwh\u00A0kWh de sol que, de outro modo, se perderiam acima do seu limite de injeção de $watt\u00A0W.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "O SunMoment ainda não pode usar a câmera. Ative a câmera nas configurações do celular. Ou cole ou digite o código.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "Na Alemanha e em Luxemburgo você também paga uma tarifa de rede por kWh (Netzentgelt). Ela está na sua conta. Some-a a “$allInBelasting”.";
  @override
  String get allInEnerginet =>
      "O app não soma a tarifa de rede nem a tarifa de sistema da Energinet. Elas aparecem à parte na sua conta. Some-as a “$allInBelasting”.";
  @override
  String get contractNorgespris =>
      "Você tem Norgespris? Então escolha “$contractEen”. Com Norgespris o preço da energia é igual em todas as horas.";
  @override
  String get tariefPrijzenGelijk =>
      "Seus preços são iguais. Então o horário não muda nada na sua conta. Melhor escolher “$contractEen”.";
  @override
  String get blokGelijk =>
      'O início e o fim são iguais. Escolha outro horário de fim.';
  @override
  String get alNetUrenAlEr =>
      "Esses horários já estão na lista.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Arredondado para quartos de hora: $uren.";
  @override
  String get blokHalf =>
      'Escolha um horário de início e um de fim. Senão, este bloco não conta.';
  @override
  String get prijsAndereOok =>
      'Informe também o outro preço.';
  @override
  String contractLiepKop(String datum) =>
      "Seu contrato ia até $datum. Seus horários baratos e seu preço ainda estão certos?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Com os preços por hora que o app conhece agora, você pagaria cerca de $verschil a menos por kWh do que com este preço fixo. Um ou dois dias dizem pouco sobre um ano inteiro.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Com os preços por hora que o app conhece agora, este preço fixo seria cerca de $verschil por kWh mais baixo. Um ou dois dias dizem pouco sobre um ano inteiro.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Vai programar mais tarde? O app mostra então a opção certa.';
  @override
  String get gisterenAlGezet => 'Já programou o timer ontem à noite? Deixe como está.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Vai programar mais tarde? Escolha a opção que faz a máquina terminar por volta ${_das(tijd)}.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: programe para começar amanhã por volta ${_das(tijd)}.';
  @override
  String get prijsVanafKosten =>
      'Os custos de injeção também mudam? Altere-os nesse dia.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'O horário muda pouco na sua conta';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Sua bomba de calor usa sozinha a energia do sol. Sobra pouco demais para seus aparelhos.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "nenhuma";
  @override
  String stroomkaartGoedkoop(String tijden) => "Barato: $tijden";
  @override
  String get stroomkaartTikHint => "Toque em uma hora para ver mais.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Continua grátis: os horários mais baratos de hoje e, assim que os preços saírem, os de amanhã.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag um ciclo de um aparelho pode ter ${approxKwh(kwhDag)} de sol próprio, ${isToday ? 'hoje' : 'amanhã'} ${approxKwh(kwhNu)}. O app só diz “deixe” quando um dia seguinte dá pelo menos $grens\u00A0kWh a mais.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag um ciclo de um aparelho pode ter ${approxKwh(kwhDag)} de sol próprio, ${isToday ? 'hoje' : 'amanhã'} ${approxKwh(kwhNu)}. ${isToday ? 'Hoje' : 'Amanhã'} não há um bom momento de sol para os seus aparelhos; nesse dia, provavelmente sim.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Os mesmos painéis? Então o app apaga a sombra e o que aprendeu sobre seus painéis. Seus painéis${batterij ? ' e sua bateria' : ''} continuam.";
  @override
  String get verhuisKoppelVraag =>
      "Os aparelhos conectados vão com você?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Conectados: $namen.\n\nSe você vai levá-los, mantenha as conexões. Eles ficam para trás? Então o app para de ler e apaga as chaves e senhas deles deste celular. Vai levar só alguns? Mantenha por enquanto e desconecte os outros em “$plek”.";
  @override
  String get verhuisKoppelHoud => "Manter as conexões";
  @override
  String get verhuisKoppelWeg => "Apagar as conexões";
  @override
  String verhuisOokGewist(String namen) => 'Também se apaga: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Com “$ja” também se apaga: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Escolha um número entre $van e $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Seus preços de energia e suas respostas sobre o contrato também são apagados.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Este timer não vai além da duração do programa. O app então mostra um horário para você ligar o aparelho.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Você configurou o app de novo? Então escolha “$bestand”. Nele estão seus dados de antes.";
  @override
  String get backupTelefoonKwijt =>
      "A pasta está neste celular? Então a cópia some se o celular for perdido ou quebrar. De vez em quando, guarde o arquivo também em outro lugar.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Primeiro, o app salva uma cópia dos seus dados atuais na sua pasta de backup. Essa cópia tem “voor-overzetten” no nome.";
  @override
  String get verhuisKopieMislukt =>
      "Não deu para fazer a cópia. Nada mudou. Quer transferir os dados mesmo assim? Desligue primeiro o backup automático.";
  @override
  String get backupVoorOverzetten =>
      "Quer voltar a como estava antes de transferir um arquivo? Escolha o arquivo com “voor-overzetten” no nome.";
  @override
  String get backupGemaakt => "Backup feito.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Você tem um medidor digital e seu kit fornece menos de $watts watts? Então não precisa registrá-lo. Em todos os outros casos, registre-o com a distribuidora.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Não encontramos aqui um limite oficial. O app conta com kits de até $watts watts.";
  @override
  String get regelStekkerMelden =>
      "Informe seu kit à sua distribuidora de energia.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Abaixo de $watts watts e com um medidor digital, você não precisa informar seu kit. A partir de $watts watts, ou com um medidor antigo, informe-o à sua distribuidora de energia.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Veja também se as horas baratas custam mesmo menos. Muitos fornecedores cobram o mesmo valor.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Tarifa de rede acima da sua potência de referência";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Você se mudou. Sua distribuidora pode ser outra agora.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "O que conta é como seu carro carrega, não a ligação da sua casa. Não sabe? Escolha 1 fase. Um carregador de casa em 220 V, também numa ligação bifásica, conta como 1 fase.";
  @override
  String get ampUitleg =>
      "Isso está no app ou na etiqueta do seu carregador. Se o carro carrega com menos corrente, escolha o que o carro aceita.";
  @override
  String autoGemeten(String kw) =>
      "Medido pelo seu carregador: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Usar";
  @override
  String get autoZelfUitleg =>
      "Então o app não mostra horários de carga para o seu carro.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Ajuste então a corrente de carga para $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "O app calcula por enquanto com 1 fase e $amps\u00A0A de corrente de carga. Você tem 3 fases ou outra corrente? Então altere isso em $where."
      : "O app calcula por enquanto com 1 fase e $amps\u00A0A de corrente de carga. Você carrega com outra corrente? Altere isso em $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Geladeira: kWh por ano (kWh/mês da etiqueta × 12)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Está certo? Na bateria costuma vir escrito Ah. $ah\u00A0Ah são ${withKwh(kwh12)} a 12\u00A0V, ${withKwh(kwh24)} a 24\u00A0V ou ${withKwh(kwh48)} a 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Está viajando? Então escolha em $instellingen → $grpPlaatsPanelen → $grpPlaats onde você está agora. Veja também se a direção dos seus painéis ainda está certa.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} por dia";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Consumo fixo por dia, sem os aparelhos grandes: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Sua bateria cai abaixo de ${percent(pct)} da parte utilizável? Então o app diz que o dia está apertado. É a sua reserva, caso a previsão do tempo erre.";
  @override
  String get aannameOgStart =>
      "O app não sabe quanto sua bateria está cheia? Então ele calcula como se a parte utilizável estivesse pela metade.";
  @override
  String aannameOgWeg(String kwh) =>
      "Está fora? Então o app conta ${withKwh(kwh)} por dia. Se você não preencher nada, é um quarto do seu consumo fixo.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "O preço nos horários mais baratos está mais alto do que nos horários mais caros. Está certo?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Uma dica conta assim que você toca em “$doeIk”.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Você não tem painéis solares e o app não consegue mostrar seus preços por hora. Enquanto for assim, tudo no app continua grátis.";
  @override
  String get gratisVoorJouProefAl =>
      "Você não tem painéis solares e paga o mesmo preço o dia todo. Então não há nada a desbloquear: tudo no app continua grátis. Se você adicionar painéis, horários mais baratos ou preços por hora, não começa um novo teste grátis. Seu teste anterior continua valendo.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Este arquivo é grande demais. Um arquivo do SunMoment é bem menor. Escolha o arquivo criado no celular antigo.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Localidades: GeoNames (CC BY 4.0). Curvas de consumo dos aparelhos: REFIT, University of Strathclyde (CC BY 4.0). Ano solar por localidade: PVGIS, © União Europeia. O app modificou esses dados.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Vazio = sem limite. Sua distribuidora ou seu instalador sabe. O app coloca então os aparelhos pesados de preferência nas horas em que seu sol passa desse limite.";
  @override
  String get eigenGrens =>
      "Potência máxima da sua ligação";
  @override
  String get eigenGrensUitleg =>
      "Vazio = sem limite. Por exemplo seu disjuntor geral ou a potência do seu contrato. O app avisa quando seu plano ao todo passa do limite. Só o carro recebe então outro horário ou uma corrente de carga menor; o resto fica igual. Em kW: 3 × 25\u00A0A são cerca de 17 kW, 1 × 40\u00A0A cerca de 9 kW.";
  @override
  String get eigenGrensIt =>
      "Na Itália, a maioria das casas tem 3\u00A0kW; o medidor permite pelo menos 10% a mais, cerca de 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Um depois do outro, não ao mesmo tempo: isso ajuda a ficar abaixo do seu limite de $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Por volta ${_das(tijd)} seu plano consome ao todo cerca de $kw. É mais que seu limite de $grens. Ligue um aparelho mais tarde.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Ao mesmo tempo: $lijst. O app soma uma estimativa do que o resto da casa usa.";
  @override
  String get eigenGrensDeAuto => "o carro";
  @override
  String get eigenGrensDeBoiler => "o boiler";
  @override
  String eigenGrensAuto(String pad) =>
      "O carro está carregando nessa hora? Escolha uma corrente de carga menor ($pad) ou carregue mais tarde.";
  @override
  String get klaarVoor =>
      "Pronto antes de";
  @override
  String get klaarVoorUitleg =>
      "Precisa terminar a tempo? Então o app escolhe o melhor momento que termina antes.";
  @override
  String get klaarVoorGeen =>
      "Sem horário fixo";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam, para terminar antes ${_das(tijd)}: cerca de $kwh menos de sol próprio do que no melhor momento.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam, para terminar antes ${_das(tijd)}: hoje não cabe no seu sol.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Amanhã o sol não vai encher sua bateria. Quer carregá-la esta noite nas horas baratas ($van–$tot)? Então bastam cerca de $lo a $hi\u00A0kWh. Apenas uma estimativa: o app não está conectado à sua bateria, não sabe o nível real e não controla nada.";
  @override
  String get accuNetDynamisch =>
      "Com preços que mudam a cada hora, o app não aconselha sobre carregar a bateria da rede esta noite: precisa de horários baratos fixos.";
  @override
  String get accuNetNiet =>
      "Amanhã o sol enche sua bateria. Então não é preciso carregá-la da rede esta noite. Apenas uma estimativa: o app não está conectado à sua bateria, não sabe o nível real e não controla nada.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Amanhã o sol não vai encher sua bateria. Quer carregá-la esta noite nas horas baratas ($van–$tot)? Então bastam cerca de $lo a $hi\u00A0kWh. Uma estimativa a partir do nível atual da sua bateria conectada. O app não controla nada.";
  @override
  String get accuNetNietGemeten =>
      "Amanhã o sol enche sua bateria. Então não é preciso carregá-la da rede esta noite. Uma estimativa a partir do nível atual da sua bateria conectada. O app não controla nada.";
  @override
  String get accuZonderPanelen =>
      "Sem painéis, sua bateria só carrega pela rede.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Isso é cerca de $lo a $hi% da sua bateria.";
  @override
  String get accuNetPiek =>
      "Carregue devagar, distribuído por essas horas, não na potência máxima: assim o carregamento não cria um novo pico mensal.";
  @override
  String get accuNetGrens =>
      "Carregue devagar, distribuído por essas horas, não na potência máxima: assim sua casa, com o carro e outros aparelhos, fica mais facilmente abaixo do seu próprio limite.";
  @override
  String get vergelijkMetPanelen =>
      "Com painéis, esta conta trata só da energia que você tira da rede.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Aqui a compensação é feita por horário: a energia solar que você injeta de dia costuma valer menos se você consumir à noite. Por isso, usar em casa durante o dia compensa.";
  @override
  String get regelPiekPerDag =>
      "Uma parte da tarifa de rede depende do quarto de hora com o seu maior consumo de cada dia. Esses picos diários são somados em toda a conta. Muitos aparelhos grandes ao mesmo tempo a deixam mais cara.";
  @override
  String get regelPiekAfschakelen =>
      "Você tem uma potência contratada. Se usar mais ao mesmo tempo, o medidor corta a energia e você precisa religá-la. Muitos aparelhos grandes ao mesmo tempo podem fazê-lo desarmar.";
  @override
  String get piekNotitieAfschakelen =>
      "Um depois do outro, não ao mesmo tempo: assim você fica abaixo da sua potência contratada e o medidor não corta a energia.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Contrato até";
  @override
  String get contractTotUitleg =>
      "Quer informar a data de fim? Umas seis semanas antes você recebe um único cartão, tranquilo, para rever o contrato.";
  @override
  String get nietIngevuld =>
      "Não preenchido";
  @override
  String contractEindeKop(String datum) =>
      "Seu contrato vai até $datum. Um bom momento para rever com calma:";
  @override
  String get contractKijkUren =>
      "se tem horários mais baratos, e quais";
  @override
  String get contractKijkTerug =>
      "quanto custa ou rende a energia que você injeta";
  @override
  String get contractKijkSoort =>
      "um preço fixo ou um preço por hora";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Comparar a injeção";
  @override
  String get terugVergelijkUitleg =>
      "Quanto você ganharia injetando na rede com outra oferta? Digite os valores de uma oferta que você encontrou.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Seu valor atual: $vergoeding por kWh injetado.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Seus custos de injeção atuais: $kosten por kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Seus custos de injeção por ano (valor fixo ou por faixa)";
  @override
  String get terugVergelijkVergoeding =>
      "Valor da oferta por kWh injetado";
  @override
  String get terugVergelijkKosten =>
      "Custos de injeção da oferta por kWh (nenhum: deixe vazio)";
  @override
  String get terugVergelijkVast =>
      "Custos de injeção da oferta por ano, valor fixo ou por faixa (nenhum: deixe vazio)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Se você injetar tanto quanto no ano passado (${withKwh(kwh)}), esta oferta rende ${approx(bedrag)} a mais por ano. É uma estimativa.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Se você injetar tanto quanto no ano passado (${withKwh(kwh)}), seu contrato atual rende ${approx(bedrag)} a mais por ano. É uma estimativa.";
  @override
  String get terugVergelijkNodig =>
      "Digite o valor da oferta e os kWh injetados no ano passado. Depois o app compara.";
  @override
  String get terugVergelijkEigenNodig =>
      "Primeiro digite seu próprio valor por kWh injetado. Depois o app pode comparar.";
  @override
  String get terugVergelijkGrens =>
      "Como calculamos: seus kWh do ano passado vezes o valor menos os custos por kWh, menos os custos por ano. Outros custos e descontos não entram.";
  @override
  String get terugVergelijkUurprijs =>
      "Você recebe o preço de cada hora pelo que injeta. Por isso, o app não consegue comparar a injeção com um valor fixo.";
  @override
  String get slimStekkerKopieer =>
      "Copiar horários para uma tomada inteligente";
  @override
  String get slimStekkerUitleg =>
      "Texto simples para o app da tomada ou do carro. Nada é conectado nem enviado.";
  @override
  String slimStekkerAuto(String venster) =>
      "Carregar o carro: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Copiado. Cole no app da tomada ou do carro.";
  @override
  String get machineNotitie =>
      "Nota junto à máquina";
  @override
  String get machineNotitieUitleg =>
      "Uma linha que você vê quando está perto da máquina, por exemplo: escolher o programa Eco 40.";
  @override
  String get systeemTitel =>
      "Seu sistema";
  @override
  String get systeemUitleg =>
      "Para depois: quem instalou e até quando vale a garantia. Tudo pode ficar vazio. Vai no seu backup.";
  @override
  String get systeemInstallateur =>
      "Instalador";
  @override
  String get systeemGeplaatst =>
      "Instalado em";
  @override
  String get systeemGarantie =>
      "Garantia até";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Nível: ${percent(pct)} ($moment). O app conta a partir daí.";
  @override
  String get boilerOpwarmUren =>
      'Tempo de aquecimento (com a água fria)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Fonte: MeteoSwiss (ICON-CH), CC BY 4.0, modificado";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Gerador: ${isToday ? 'hoje' : 'amanhã'} não é necessário. O sol enche a bateria de qualquer jeito.";
  @override
  String ogWeerVoor(String plaats) =>
      "A previsão do tempo é para $plaats. Está em outro lugar? Escolha o local ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Mais de $max? Escolha $max. Em $pad você adiciona o resto como uma segunda parte do telhado.";
  @override
  String get aannamePanelenGeschat =>
      "O número de painéis é uma estimativa: na configuração você ainda não sabia.";
  @override
  String get accuStandHuisUitleg =>
      "Veja no app da bateria ou do inversor. Digite a porcentagem que aparece lá.";
  @override
  String get allInZonderNettarief =>
      "A isso se soma a tarifa de rede da sua distribuidora. O app a inclui.";
  @override
  String frAchtUren(String duur) =>
      "Na França, um medidor com horário fora de ponta tem 8 horas baratas por dia. Você informou $duur. Falta algum bloco, por exemplo à tarde?";
  @override
  String totaalBeurten(int runs) =>
      '$runs× com energia solar';
  @override
  String get hetHelePlan =>
      "O plano completo";
  @override
  String get gebruiktAanname =>
      "É um ciclo comum: o app considera esse consumo.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: para o app, um programa dura $duur.";
  @override
  String get timerAndersKop =>
      "Não se encaixa bem?";
  @override
  String timerAndersUitleg(String geen) =>
      "Sua máquina só permite escolher um horário de início, como início às 10:00? Então escolha “$geen” e ajuste esse horário por conta própria. O app só planeja nos dias em que há alguém em casa. Seu timer não vai tão curto quanto o app diz? Então ligue a máquina na hora.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Sua bateria plug-in não enche: seu sol coloca nela ${approxKwh(kwh)}. O que você liga de dia vem direto dos seus painéis.";
  @override
  String kaartSluitenVan(String titel) =>
      "Fechar: $titel";
  @override
  String geteldAls(String bedrag) =>
      "Contado como $bedrag por kWh.";
  @override
  String get ogGeneratorOok =>
      "Você carrega na tomada do cais ou rodando? Informe aqui essas horas e kW.";
  @override
  String get ecoDuurtLanger =>
      "Mas demora mais.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam, para terminar antes ${_das(tijd)}: custa mais do que no horário mais barato.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam, para terminar antes ${_das(tijd)}: não cabe. Sem esse horário de término, haveria um horário.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Não atualizado: a casa desta conexão foi excluída, então o app não compartilha mais nada. Para compartilhar de novo, toque em “$huisOntkoppelen”. Depois peça o código para a outra pessoa da casa e toque em “$huisHebCode”.';
  @override
  String get uitnodigingUitleg =>
      'Envie este código para o celular novo ou deixe que ele leia o QR code. Esse celular mostra então um número; toque aqui no mesmo número. Só então ele fica conectado.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Válido até $tijd, para um celular.';
  @override
  String get uitnodigingGeldig =>
      'O código funciona uma vez, por 10 minutos.';
  @override
  String get uitnodigingMaken =>
      'Criando o convite…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Sem conexão com o servidor de conexão. Tente de novo.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam quer se conectar. Qual número aparece nesse celular?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Um celular quer se conectar. Qual número aparece nesse celular?';
  @override
  String get uitnodigingWeigerKnop =>
      'Não conheço, recusar';
  @override
  String get uitnodigingGeweigerd =>
      'Recusado. Nada foi compartilhado.';
  @override
  String get uitnodigingKlaar =>
      'Conectado. Agora vocês compartilham os dados da casa.';
  @override
  String get uitnodigingMislukt =>
      'Não deu para conectar. Nada foi compartilhado; crie um código novo.';
  @override
  String get uitnodigingFoutGetal =>
      'Esse número estava errado. Nada foi compartilhado; crie um código novo.';
  @override
  String get uitnodigingTeVeel =>
      'Dois celulares usaram este código. Por segurança ele foi parado; nada foi compartilhado.';
  @override
  String get uitnodigingVerlopen =>
      'Este código expirou. Nada foi compartilhado.';
  @override
  String get uitnodigingNieuw =>
      'Criar um código novo';
  @override
  String get uitnodigingGetalTitel =>
      'Toque neste número no celular que já está conectado';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Toque no número $getal no celular que já está conectado.';
  @override
  String get uitnodigingWachten =>
      'Esperando o outro celular…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Esperando $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Este código não funciona mais. Peça um novo.';
  @override
  String get hOntkoppeld =>
      'Desconectado. Este celular não compartilha mais nada.';
  @override
  String get hOntkoppeldLater =>
      'Desconectado. O servidor será atualizado assim que houver conexão de novo.';
  @override
  String get hTeVaakGeprobeerd =>
      'Tentativas demais de conexão a partir desta rede na última hora. Tente de novo daqui a uma hora.';
  @override
  String hTeVaakOver(int m) =>
      'Tentativas demais de conexão a partir desta rede na última hora. Tente de novo daqui a ${_plural(m, one: '1 minuto', other: '$m minutos')}.';
  @override
  String get hScanGeenCode =>
      'Este QR code não é um código de conexão. Aponte a câmera para o QR code do outro celular.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Continua ilegível. Restaure o backup ou configure o app de novo.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Levar também as chaves dos aparelhos (criptografadas)";
  @override
  String get backupSleutelsUitleg =>
      "Assim você não precisa conectar de novo seus aparelhos em um celular novo. As chaves vão criptografadas no seu arquivo, com uma frase-senha que só você conhece.";
  @override
  String get backupSleutelsKies =>
      "Escolha uma frase-senha";
  @override
  String get backupSleutelsWaarschuwing =>
      "Use pelo menos 10 caracteres. Sem essa frase-senha você não consegue restaurar as chaves. Não podemos ajudar com isso. Anote em um lugar seguro.";
  @override
  String get backupSleutelsVeld =>
      "Frase-senha";
  @override
  String get backupSleutelsNogEens =>
      "Frase-senha de novo";
  @override
  String get backupSleutelsTeKort =>
      "Use pelo menos 10 caracteres.";
  @override
  String get backupSleutelsNietGelijk =>
      "As duas frases-senha não são iguais.";
  @override
  String get backupSleutelsAan =>
      "Ativar";
  @override
  String get backupSleutelsTerugVraag =>
      "Restaurar as chaves dos aparelhos?";
  @override
  String get backupSleutelsTerugUitleg =>
      "Este arquivo tem as chaves dos seus aparelhos, criptografadas. Digite sua frase-senha para restaurá-las. Vai pular esta etapa? Então você conecta seus aparelhos de novo.";
  @override
  String get backupSleutelsFout =>
      "Essa frase-senha não está certa. Tente de novo.";
  @override
  String get backupSleutelsOverslaan =>
      "Pular";
  @override
  String get backupSleutelsKlaar =>
      "As chaves dos seus aparelhos foram restauradas.";
  @override
  String get backupSleutelsMislukt =>
      "Não deu para restaurar. Conecte seus aparelhos de novo.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Entre de novo nestas conexões: $namen.";
  @override
  String get huisCodeLabel =>
      'Código de conexão. Use Copiar ou Compartilhar.';
  @override
  String get backupSleutelsNietMee =>
      "As chaves dos seus aparelhos não puderam ir no arquivo desta vez. Tente mais tarde.";
  @override
  String get backupMetSleutels =>
      "Com as chaves dos seus aparelhos, criptografadas.";
  @override
  String get backupZonderSleutels =>
      "Sem chaves dos aparelhos. Faça um backup novo.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Use mais caracteres diferentes.";
  @override
  String get backupSleutelsToon =>
      "Mostrar a frase-senha";
  @override
  String get backupSleutelsVerberg =>
      "Ocultar a frase-senha";
  @override
  String get backupSleutelsOokHier =>
      "Levar também neste celular";
  @override
  String backupSleutelsDatum(String datum) =>
      "Este arquivo é de ${datumEind(datum)} Use a frase-senha que você tinha na época.";
  @override
  String get backupSleutelsInloggen =>
      "Algumas conexões ainda podem pedir que você entre de novo.";
  @override
  String get backupSleutelsUitMelding =>
      "Os backups novos não têm mais as chaves dos aparelhos. Os arquivos mais antigos ainda têm, criptografadas.";
  @override
  String get backupSleutelsVoorstel =>
      "Os campos abaixo já trazem uma frase-senha forte para você: cinco palavras em inglês escolhidas ao acaso. Anote-a ou guarde-a no seu gerenciador de senhas. Você também pode digitar a sua.";
  @override
  String get backupSleutelsAndere =>
      "Outra frase-senha";
  @override
  String get backupSleutelsGekopieerd =>
      "Frase-senha copiada. Guarde-a em um lugar seguro.";
  @override
  String get backupSleutelsTeZwak =>
      "Esta frase-senha é fácil demais de adivinhar. Deixe-a mais longa com palavras que não tenham relação entre si, ou use a sugerida.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "A lista de regras retiradas expirou em $datum. O app ainda a usa, mas não conseguiu obter uma mais recente.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Entrar de novo";
  @override
  String get verhuisSleutelsInBestand =>
      "Este arquivo tem as chaves dos seus aparelhos, criptografadas. Tenha sua frase-senha à mão.";
  @override
  String get nieuweTelefoonSleutels =>
      "Restaurar as chaves dos aparelhos";
  @override
  String get huisMetingenDelenAan =>
      "Compartilhar minhas medições com quem mora comigo";
  @override
  String get uitnodigingGastMislukt =>
      "Este celular não conseguiu salvar a conexão. Peça um código novo.";
  @override
  String get uitnodigingWachtOvername =>
      "Esperando o outro celular receber…";
  @override
  String get uitnodigingNietOvergenomen =>
      "O outro celular não recebeu. Crie um código novo.";
  @override
  String get uitnodigingGeenGetal =>
      "Não vê nenhum número no celular novo? Então toque em “$uitnodigingWeigerKnop”.";
  @override
  String get uitnodigingBlijvenProberen =>
      "Sem conexão. Continuamos tentando.";
  @override
  String get huisUitlegPrijs =>
      "Conecte os celulares da sua casa. Assim, você vê o que outra pessoa já ligou. Tudo é criptografado; nós não conseguimos ler.";
  @override
  String get huisAlleenZonPrijs =>
      "Sua família vê o que você ligou hoje ou ontem e a que horas, e também “$alGedaan”. O que você economiza conta só no seu próprio celular. “$vandaagNiet” fica só com você.";
  @override
  String get uitnodigingNieuweApp =>
      "Ainda não tem o SunMoment no celular? Instale o app, toque em “$alElders” na primeira tela e cole o código.";
  @override
  String get uitnodigingEerstApp =>
      "O outro celular ainda não tem o SunMoment? Instale o app nele primeiro. O código só funciona por 10 minutos.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "No total cerca de $totaal\u00A0kWp ($wp por painel)";
  @override
  String get iOntkoppelenMislukt =>
      "Não foi possível desconectar. Tente de novo.";
  @override
  String get iOostEnWest =>
      "Leste e oeste";
  @override
  String iRichtingGeschat(String richting) =>
      "Até você saber, o app calcula com o lado mais ensolarado: $richting.";
  @override
  String get iKwpWeetIk =>
      "Sei a potência total (kWp)";
  @override
  String get iKwpVeld =>
      "Potência total";
  @override
  String get iKwpUitleg =>
      "Está no orçamento ou no app do inversor. O app calcula o número de painéis.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: se precisar, de preferência ${_as(tijd)}";
  @override
  String get lVoorDeZon =>
      "Antes do sol, para a secadora aproveitar o sol.";
  @override
  String get bwZonEnPrijs =>
      "Escolhido pelo sol e pelo preço da energia.";
  @override
  String get sJaarBedragFout =>
      "Digite um valor por ano, com vírgula ou ponto.";
  @override
  String get sGetalGroterDanNul =>
      "Digite um número maior que 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Sem sol, sua casa usa $avondKw\u00A0kW à noite (seu próprio número) e $nachtKw\u00A0kW de madrugada (escolhido pelo app).${warmtepompKw == null ? '' : " Sua bomba de calor também conta depois do sol: cerca de $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Você informou que do que entra volta a sair ${percent(pct)}. O app calcula com esse número.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Bateria $nu na última medição ($tijd), mínimo $laag, máximo $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Medido enquanto o app estava aberto, aqui ou no celular de alguém da família.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Ligado ${_as(aan)} · termina por volta ${_das(klaar)}';
  @override
  String akAanKlaar(String aan) =>
      'Ligado ${_as(aan)} · terminou';
  @override
  String get akAllesKlaar =>
      'Tudo terminado.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "O SunMoment é um app independente da Gala Apps. Os fabricantes citados não fizeram, testaram nem aprovaram o app e não dão suporte a ele. As marcas pertencem aos seus donos e só aparecem aqui para dizer qual aparelho você pode ler.";
  @override
  String get koppelAlleenEigen =>
      "Conecte apenas um aparelho que seja seu ou que você possa administrar. Se for do proprietário do imóvel ou de outra pessoa, pergunte antes. Nunca contorne uma senha ou outra proteção.";
  @override
  String get koppelGevorderden =>
      "Para usuários avançados";
  @override
  String get koppelGevorderdenUitleg =>
      "Estes aparelhos são lidos por Modbus ou outra interface sem senha. Você ou seu instalador a liga. Leia primeiro o aviso.";
  @override
  String get koppelOpenWaarschuwing =>
      "Leia isto antes de ligar esta interface. Ela não tem senha. Enquanto estiver ligada, qualquer aparelho da sua rede doméstica, inclusive o de um visitante ou um aparelho infectado, pode ler seu aparelho e às vezes também controlá-lo. Não abra no roteador nenhuma porta para este aparelho. Desligue a interface de novo quando não usar mais a conexão: desconectar no SunMoment não faz isso. Na dúvida? Deixe desligada; o app também funciona sem conexão.";
  @override
  String get koppelOpenUit =>
      "Desligue a interface do seu aparelho de novo quando não usar mais.";
  @override
  String get koppelNieuwLabel =>
      "Conectar aparelhos é novo e ainda foi pouco testado. O teste mostra na hora se funciona para você.";
  @override
  String get koppelNieuwUitleg =>
      "Esta conexão foi feita segundo a documentação do fabricante, mas ainda não foi confirmada por um relatório de teste de um aparelho real; o teste abaixo mostra na hora se funciona para você.";
  @override
  String get koppelGarantieAlgemeen =>
      "O app só lê medições e não envia configurações para seu aparelho. A garantia é com o fabricante; na dúvida, veja suas condições de garantia.";
  @override
  String get koppelGarantieMaker =>
      "O app só lê; na dúvida, veja suas condições de garantia.";
  @override
  String get koppelGarantieBosch =>
      "O app cria uma única vez uma chave de acesso no seu gateway e não envia outras configurações. Desconectar não remove essa chave do gateway. Na dúvida, veja suas condições de garantia.";
  @override
  String get koppelGarantieKostal =>
      "A KOSTAL escreve que qualquer uso indevido encerra a garantia.";
  @override
  String get koppelGarantieAnker =>
      "A Anker escreve que o uso indevido pode afetar a garantia ou danificar o aparelho.";
  @override
  String get koppelGarantieVictron =>
      "A Victron oferece o Modbus TCP como está, de graça e sem garantia.";
  @override
  String get koppelGarantieFritz =>
      "A AVM não dá garantia sobre esta interface e pode mudá-la sem aviso.";
  @override
  String get koppelGarantieSunStrong =>
      "A SunStrong escreve que você usa esta interface por sua conta e risco e que a SunStrong não assume nenhuma responsabilidade.";
  @override
  String get koppelGarantieHomevolt =>
      "A Tibber escreve que não garante estabilidade, suporte nem compatibilidade para integrações como esta.";
  @override
  String get koppelGarantieOpenDtu =>
      "O OpenDTU escreve que você usa esta interface por sua conta e risco e que ela pode mudar.";
  @override
  String get vKoppelDruk =>
      "O dispositivo responde, mas agora não está enviando dados. Talvez ele esteja ligando. Tente de novo em um minuto.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "O servidor da $merk pede que o app espere. Tente de novo em quinze minutos.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "O servidor da $merk está dando erro agora. Não há nada que você possa fazer. Tente de novo mais tarde.";
  @override
  String get vKoppelKaartOnbekend =>
      "O dispositivo dá uma resposta que o app não conhece. Toque aqui para testar de novo.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Esta não é a unidade principal do seu sistema EcoFlow. Digite o endereço IP da unidade principal.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Sua FRITZ!Box responde, mas agora não vê nenhum FRITZ!Smart Energy 250. Ele está ligado e registrado na sua FRITZ!Box?";
  @override
  String get vKoppelGeenVerseMeting =>
      "O dispositivo responde, mas agora não tem uma medição recente. Veja no app do dispositivo se ele ainda está medindo.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Dias contados: $n de $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Seus painéis produzem cerca de ${percent(pct)} do que o app espera. Isso é alto demais para ser normal. O número de painéis e a potência por painel estão certos?";
  @override
  String get vWaakhondGrens =>
      "Você informou um limite para o que pode injetar na rede. Em dias de sol, esse limite pode segurar seus painéis. Aí uma produção menor é normal.";
  @override
  String get vCsvLeeg =>
      "Ainda não há ciclos no seu registro. Por isso, ainda não há nada para compartilhar.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} de $year';
  @override
  String get perMaand =>
      'Mês a mês';
  @override
  String get perMaandTelefoon =>
      'Estes são os ciclos deste celular.';
  @override
  String perMaandEerder(String sinds) =>
      'O app não sabe mais o mês dos ciclos mais antigos. Eles contam em “$sinds”.';
  @override
  String eersteBeurt(String maand) =>
      'Primeiro ciclo: $maand';
  @override
  String get balkonOvernemen =>
      'Eu tenho este kit';
  @override
  String get balkonOvernemenUitleg =>
      'O app passa a planejar seus aparelhos com o sol deste kit.';
  @override
  String klokVerzetOp(String datum) =>
      'Em $datum o relógio muda uma hora. Olhe aqui de novo nesse dia: o horário pode ser outro.';
  @override
  String meldTijdTip(String tijd) =>
      'Você costuma ligar os aparelhos por volta ${_das(tijd)}. A notificação pode chegar pouco antes.';
  @override
  String meldTijdZet(String tijd) =>
      'Pôr a notificação ${_as(tijd)}';
  @override
  String get nachtMeten =>
      'Calcular com o medidor de luz';
  @override
  String get nachtMetenUitleg =>
      'Leia o medidor ao se deitar e ao se levantar, com as casas decimais. Nessas horas não use a lavadora nem a lava-louças e não carregue o carro. Há duas leituras? Some as duas.';
  @override
  String get nachtStandAvond =>
      'Leitura ao se deitar';
  @override
  String get nachtStandOchtend =>
      'Leitura ao se levantar';
  @override
  String get nachtUren =>
      'Horas entre as duas';
  @override
  String nachtUitkomst(String watt) =>
      'Sua casa gasta então cerca de $watt.';
  @override
  String get nachtKanNiet =>
      'Isso não pode estar certo. Confira as leituras e as horas.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Por isso ela começa por volta ${_das(echt)} e não no melhor momento, por volta ${_das(best)}.";
  @override
  String aiStapPrecies(String tijd) =>
      "Se você fizer o ajuste ${_as(tijd)}, ela começa no melhor momento.";
  @override
  String aiMorgenAan(String tijd) =>
      'Ligue amanhã ${_as(tijd)}.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Hoje não há nenhum momento para: $namen.' : 'Amanhã não há nenhum momento para: $namen.'} Você não quer nada planejado entre $van e $tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: hoje com sua bateria, a partir ${_das(tijd)}" : "$name: amanhã com sua bateria, a partir ${_das(tijd)}";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Agora sobram $kw\u00A0kW, o suficiente para: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Os preços por hora aqui são uma previsão (última atualização: $tijd). No momento não há nenhuma mais recente, por isso os preços podem ser diferentes.";
  @override
  String backupLogBestand(String bestand) =>
      "Faltam entradas mais antigas? Então escolha “$bestand”. Ele é de antes de o registro ficar danificado.";
  @override
  String get logBeschadigd =>
      "Uma parte do seu registro estava danificada e não pôde ser lida. Por isso, podem faltar aqui entradas mais antigas. A partir de agora, o app continua contando normalmente.";
  @override
  String get opbrengstTitelDag =>
      "Informar a produção dos seus painéis";
  @override
  String get opbrengstVraagDag =>
      "Quantos kWh o app do inversor mostra para este dia?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Nesse dia, o app previa $verwacht. É uma grande diferença. O número e o dia estão certos? Então toque mais uma vez em “$knop”.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "O app agora prevê ${percent(pct)} a menos. Isso vem das suas respostas a “$vraag”."
      : "O app agora prevê ${percent(pct)} a mais. Isso vem das suas respostas a “$vraag”.";
  @override
  String get tipLijnLijst =>
      "Em um dia quente e com sol, estenda a roupa lá fora em vez de usar a secadora.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "Nas horas medidas, o app previa $kwh de sol.";
  @override
  String csvBereik(int dagen) =>
      "O arquivo contém os seus ciclos dos últimos $dagen dias.";
  @override
  String bespaardBekend(String bedrag) =>
      "Economizado nos ciclos com preço conhecido: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Horários fixos sem energia';
  @override
  String get stroomuitvalHint =>
      'A energia é cortada em horários programados? Informe quais.';
  @override
  String get stroomuitvalUitleg =>
      'Na sua casa a energia é cortada em horários programados? Informe esses horários aqui. O app não planeja nada neles, nem nos quinze minutos antes e depois. A programação mudou? Altere aqui, porque o app não busca isso sozinho.';
  @override
  String get stroomuitvalDagen =>
      'Em quais dias?';
  @override
  String get stroomuitvalNacht =>
      'Passa da meia-noite? Então escolha o dia em que começa.';
  @override
  String get stroomuitvalGeenDag =>
      'Escolha pelo menos um dia.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: a energia cai antes do início. O timer pode perder a configuração. É melhor ajustar depois das $tijd.';
  @override
  String uitvalZon(String uren) =>
      'Pela programação, a energia é cortada nas horas de sol ($uren). Por isso o app não planeja nada nesse período.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Hoje não há momento para: $namen. O app não planeja nada nos seus horários sem energia ($uren).'
          : 'Amanhã não há momento para: $namen. O app não planeja nada nos seus horários sem energia ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Sem energia pela programação: $uren.';
}

/// "às 13:00" but "à 01:00": one o'clock takes the singular article.
bool _one(String t) => t.startsWith('01:') || t.startsWith('1:');
String _as(String t) => _one(t) ? 'à $t' : 'às $t';
String _das(String t) => _one(t) ? 'da $t' : 'das $t';
String _dasCap(String t) => _one(t) ? 'Da $t' : 'Das $t';
String _ateAs(String t) => _one(t) ? 'até a $t' : 'até as $t';
String _asCap(String t) => _one(t) ? 'À $t' : 'Às $t';
String _paraAs(String t) => _one(t) ? 'para a $t' : 'para as $t';

/// X7: [t] is a bare clock time ("05:15"), not a phrase that brings
/// its own preposition ("ontem às 05:15").
bool _isClock(String t) =>
    t.isNotEmpty && t.codeUnitAt(0) >= 0x30 && t.codeUnitAt(0) <= 0x39;
